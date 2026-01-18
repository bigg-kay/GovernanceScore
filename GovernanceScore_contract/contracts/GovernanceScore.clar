;; title: GovernanceScore
;; version: 1.0.0
;; summary: DAO governance reputation contract
;; description: Measures voting participation rates, proposal quality, and community impact with quadratic scoring mechanics

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INVALID-PROPOSAL (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u105))
(define-constant ERR-VOTING-CLOSED (err u106))
(define-constant ERR-INVALID-SCORE (err u107))
(define-constant ERR-SELF-ENDORSEMENT (err u108))
(define-constant ERR-ALREADY-ENDORSED (err u109))

;; Scoring weights (in basis points, 10000 = 100%)
(define-constant VOTING-WEIGHT u4000)      ;; 40% weight for voting participation
(define-constant PROPOSAL-WEIGHT u3500)    ;; 35% weight for proposal quality
(define-constant IMPACT-WEIGHT u2500)      ;; 25% weight for community impact

;; Quadratic scoring parameters
(define-constant QUADRATIC-BASE u100)
(define-constant MAX-SCORE u10000)

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var total-members uint u0)
(define-data-var total-proposals uint u0)
(define-data-var total-votes-cast uint u0)

;; data maps

;; Member registration and base data
(define-map members principal
  {
    registered-at: uint,
    is-active: bool
  }
)

;; Member governance scores
(define-map member-scores principal
  {
    voting-score: uint,           ;; Based on participation rate
    proposal-score: uint,         ;; Based on proposal quality
    impact-score: uint,           ;; Based on community endorsements
    total-votes: uint,            ;; Total votes cast by member
    total-proposals: uint,        ;; Total proposals submitted
    proposals-passed: uint,       ;; Proposals that passed
    endorsements-received: uint,  ;; Community endorsements received
    last-activity: uint           ;; Last activity block
  }
)

;; Proposal data
(define-map proposals uint
  {
    proposer: principal,
    title: (string-ascii 100),
    created-at: uint,
    voting-ends: uint,
    votes-for: uint,
    votes-against: uint,
    status: (string-ascii 20),    ;; "active", "passed", "rejected", "executed"
    quality-score: uint           ;; Aggregate quality score from voters
  }
)

;; Track votes per proposal per member
(define-map proposal-votes {proposal-id: uint, voter: principal}
  {
    vote: bool,                   ;; true = for, false = against
    quality-rating: uint,         ;; 1-5 rating of proposal quality
    voted-at: uint
  }
)

;; Track endorsements between members
(define-map endorsements {endorser: principal, endorsed: principal} bool)

;; public functions

;; Register a new member in the governance system
(define-public (register-member)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? members caller)) ERR-ALREADY-REGISTERED)

    (map-set members caller {
      registered-at: stacks-block-height,
      is-active: true
    })

    (map-set member-scores caller {
      voting-score: u0,
      proposal-score: u0,
      impact-score: u0,
      total-votes: u0,
      total-proposals: u0,
      proposals-passed: u0,
      endorsements-received: u0,
      last-activity: stacks-block-height
    })

    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (voting-duration uint))
  (let
    (
      (caller tx-sender)
      (proposal-id (var-get proposal-nonce))
      (member-data (unwrap! (map-get? members caller) ERR-NOT-REGISTERED))
      (current-scores (unwrap! (map-get? member-scores caller) ERR-NOT-REGISTERED))
    )
    (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)

    (map-set proposals proposal-id {
      proposer: caller,
      title: title,
      created-at: stacks-block-height,
      voting-ends: (+ stacks-block-height voting-duration),
      votes-for: u0,
      votes-against: u0,
      status: "active",
      quality-score: u0
    })

    ;; Update member's proposal count
    (map-set member-scores caller (merge current-scores {
      total-proposals: (+ (get total-proposals current-scores) u1),
      last-activity: stacks-block-height
    }))

    (var-set proposal-nonce (+ proposal-id u1))
    (var-set total-proposals (+ (var-get total-proposals) u1))

    (ok proposal-id)
  )
)

;; Vote on a proposal with quality rating
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool) (quality-rating uint))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (member-data (unwrap! (map-get? members caller) ERR-NOT-REGISTERED))
      (current-scores (unwrap! (map-get? member-scores caller) ERR-NOT-REGISTERED))
    )
    (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status proposal) "active") ERR-VOTING-CLOSED)
    (asserts! (<= stacks-block-height (get voting-ends proposal)) ERR-VOTING-CLOSED)
    (asserts! (is-none (map-get? proposal-votes {proposal-id: proposal-id, voter: caller})) ERR-ALREADY-VOTED)
    (asserts! (and (>= quality-rating u1) (<= quality-rating u5)) ERR-INVALID-SCORE)

    ;; Record the vote
    (map-set proposal-votes {proposal-id: proposal-id, voter: caller} {
      vote: vote-for,
      quality-rating: quality-rating,
      voted-at: stacks-block-height
    })

    ;; Update proposal vote counts and quality score
    (map-set proposals proposal-id (merge proposal {
      votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
      votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1)),
      quality-score: (+ (get quality-score proposal) quality-rating)
    }))

    ;; Update voter's scores using quadratic calculation
    (let
      (
        (new-vote-count (+ (get total-votes current-scores) u1))
        (new-voting-score (calculate-quadratic-score new-vote-count))
      )
      (map-set member-scores caller (merge current-scores {
        voting-score: new-voting-score,
        total-votes: new-vote-count,
        last-activity: stacks-block-height
      }))
    )

    (var-set total-votes-cast (+ (var-get total-votes-cast) u1))
    (ok true)
  )
)

;; Finalize a proposal after voting ends
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (proposer (get proposer proposal))
      (proposer-scores (unwrap! (map-get? member-scores proposer) ERR-NOT-REGISTERED))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (passed (> (get votes-for proposal) (get votes-against proposal)))
    )
    (asserts! (is-eq (get status proposal) "active") ERR-VOTING-CLOSED)
    (asserts! (> stacks-block-height (get voting-ends proposal)) ERR-NOT-AUTHORIZED)

    ;; Update proposal status
    (map-set proposals proposal-id (merge proposal {
      status: (if passed "passed" "rejected")
    }))

    ;; Update proposer's scores based on proposal outcome
    (let
      (
        (new-passed-count (if passed (+ (get proposals-passed proposer-scores) u1) (get proposals-passed proposer-scores)))
        (avg-quality (if (> total-votes u0) (/ (get quality-score proposal) total-votes) u0))
        (new-proposal-score (calculate-proposal-quality-score
          (get total-proposals proposer-scores)
          new-passed-count
          avg-quality
        ))
      )
      (map-set member-scores proposer (merge proposer-scores {
        proposals-passed: new-passed-count,
        proposal-score: new-proposal-score,
        last-activity: stacks-block-height
      }))
    )

    (ok passed)
  )
)

;; Endorse another member for community impact
(define-public (endorse-member (member principal))
  (let
    (
      (caller tx-sender)
      (caller-data (unwrap! (map-get? members caller) ERR-NOT-REGISTERED))
      (target-data (unwrap! (map-get? members member) ERR-NOT-REGISTERED))
      (target-scores (unwrap! (map-get? member-scores member) ERR-NOT-REGISTERED))
    )
    (asserts! (get is-active caller-data) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active target-data) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq caller member)) ERR-SELF-ENDORSEMENT)
    (asserts! (is-none (map-get? endorsements {endorser: caller, endorsed: member})) ERR-ALREADY-ENDORSED)

    ;; Record endorsement
    (map-set endorsements {endorser: caller, endorsed: member} true)

    ;; Update target's impact score using quadratic calculation
    (let
      (
        (new-endorsement-count (+ (get endorsements-received target-scores) u1))
        (new-impact-score (calculate-quadratic-score new-endorsement-count))
      )
      (map-set member-scores member (merge target-scores {
        endorsements-received: new-endorsement-count,
        impact-score: new-impact-score,
        last-activity: stacks-block-height
      }))
    )

    (ok true)
  )
)

;; Deactivate a member (admin only)
(define-public (deactivate-member (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) ERR-NOT-REGISTERED))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set members member (merge member-data {
      is-active: false
    }))

    (ok true)
  )
)

;; Reactivate a member (admin only)
(define-public (reactivate-member (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) ERR-NOT-REGISTERED))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set members member (merge member-data {
      is-active: true
    }))

    (ok true)
  )
)

;; read only functions

;; Get member registration info
(define-read-only (get-member (member principal))
  (map-get? members member)
)

;; Get member's governance scores
(define-read-only (get-member-scores (member principal))
  (map-get? member-scores member)
)

;; Calculate total governance score for a member
(define-read-only (get-total-score (member principal))
  (match (map-get? member-scores member)
    scores
    (let
      (
        (voting-component (/ (* (get voting-score scores) VOTING-WEIGHT) u10000))
        (proposal-component (/ (* (get proposal-score scores) PROPOSAL-WEIGHT) u10000))
        (impact-component (/ (* (get impact-score scores) IMPACT-WEIGHT) u10000))
      )
      (ok (+ voting-component (+ proposal-component impact-component)))
    )
    ERR-NOT-REGISTERED
  )
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes {proposal-id: proposal-id, voter: voter})
)

;; Check if one member has endorsed another
(define-read-only (has-endorsed (endorser principal) (endorsed principal))
  (default-to false (map-get? endorsements {endorser: endorser, endorsed: endorsed}))
)

;; Get global statistics
(define-read-only (get-global-stats)
  {
    total-members: (var-get total-members),
    total-proposals: (var-get total-proposals),
    total-votes-cast: (var-get total-votes-cast),
    current-proposal-nonce: (var-get proposal-nonce)
  }
)

;; Check if member is registered and active
(define-read-only (is-active-member (member principal))
  (match (map-get? members member)
    member-data (get is-active member-data)
    false
  )
)

;; Get member's participation rate
(define-read-only (get-participation-rate (member principal))
  (let
    (
      (total-props (var-get total-proposals))
    )
    (match (map-get? member-scores member)
      scores
      (if (> total-props u0)
        (ok (/ (* (get total-votes scores) u10000) total-props))
        (ok u0)
      )
      ERR-NOT-REGISTERED
    )
  )
)

;; Get member's proposal success rate
(define-read-only (get-proposal-success-rate (member principal))
  (match (map-get? member-scores member)
    scores
    (let
      (
        (total (get total-proposals scores))
        (passed (get proposals-passed scores))
      )
      (if (> total u0)
        (ok (/ (* passed u10000) total))
        (ok u0)
      )
    )
    ERR-NOT-REGISTERED
  )
)

;; private functions

;; Calculate quadratic score: sqrt(n) * base
;; Uses built-in sqrti function for integer square root
(define-private (calculate-quadratic-score (n uint))
  (let
    (
      (sqrt-n (sqrti n))
      (raw-score (* sqrt-n QUADRATIC-BASE))
    )
    (if (> raw-score MAX-SCORE)
      MAX-SCORE
      raw-score
    )
  )
)

;; Calculate proposal quality score based on pass rate and community ratings
(define-private (calculate-proposal-quality-score (proposal-count uint) (passed-count uint) (avg-quality uint))
  (if (is-eq proposal-count u0)
    u0
    (let
      (
        ;; Pass rate component (0-5000)
        (pass-rate (/ (* passed-count u5000) proposal-count))
        ;; Quality component (0-5000), avg-quality is 1-5, scaled to 0-5000
        (quality-component (* avg-quality u1000))
        ;; Combined score
        (combined (+ pass-rate quality-component))
      )
      (if (> combined MAX-SCORE)
        MAX-SCORE
        combined
      )
    )
  )
)
