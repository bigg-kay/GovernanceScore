# GovernanceScore

A DAO governance reputation smart contract built on the Stacks blockchain that measures voting participation rates, proposal quality, and community impact using quadratic scoring mechanics.

## Overview

GovernanceScore provides a comprehensive reputation system for decentralized autonomous organizations (DAOs). The contract tracks member contributions across three key dimensions and combines them into a weighted total score that reflects overall governance participation and quality.

## Features

### Quadratic Scoring Mechanics
- Implements diminishing returns through square root calculations
- Prevents score manipulation by large stakeholders
- Maximum score cap of 10,000 points per category

### Three-Dimensional Reputation System
- **Voting Participation (40%)**: Tracks voting activity with quadratic weighting
- **Proposal Quality (35%)**: Measures proposal success rate and community quality ratings
- **Community Impact (25%)**: Peer endorsement system with quadratic scoring

### Proposal Management
- Create proposals with customizable voting duration
- Vote with quality ratings (1-5 scale)
- Automatic proposal finalization after voting period ends

### Member Management
- Self-registration for new members
- Admin-controlled activation/deactivation
- Activity tracking with block height timestamps

## Technical Specifications

| Specification | Details |
|---------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Max Score | 10,000 |
| Quadratic Base | 100 |

### Scoring Weights (Basis Points)

| Component | Weight | Percentage |
|-----------|--------|------------|
| Voting Participation | 4,000 | 40% |
| Proposal Quality | 3,500 | 35% |
| Community Impact | 2,500 | 25% |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission |
| u101 | ERR-ALREADY-REGISTERED | Member already exists |
| u102 | ERR-NOT-REGISTERED | Member not found |
| u103 | ERR-INVALID-PROPOSAL | Invalid proposal data |
| u104 | ERR-ALREADY-VOTED | Duplicate vote attempt |
| u105 | ERR-PROPOSAL-NOT-FOUND | Proposal does not exist |
| u106 | ERR-VOTING-CLOSED | Voting period has ended |
| u107 | ERR-INVALID-SCORE | Quality rating out of range |
| u108 | ERR-SELF-ENDORSEMENT | Cannot endorse yourself |
| u109 | ERR-ALREADY-ENDORSED | Duplicate endorsement attempt |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- Node.js v16 or higher (for testing)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/GovernanceScore.git
cd GovernanceScore
```

2. Install dependencies:
```bash
cd GovernanceScore_contract
npm install
```

3. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Register as a Member

```clarity
(contract-call? .GovernanceScore register-member)
```

### Create a Proposal

```clarity
;; Create a proposal with 144 blocks (~24 hours) voting duration
(contract-call? .GovernanceScore create-proposal "Increase treasury allocation" u144)
```

### Vote on a Proposal

```clarity
;; Vote in favor with quality rating of 4
(contract-call? .GovernanceScore vote-on-proposal u0 true u4)

;; Vote against with quality rating of 2
(contract-call? .GovernanceScore vote-on-proposal u1 false u2)
```

### Finalize a Proposal

```clarity
;; Finalize after voting period ends
(contract-call? .GovernanceScore finalize-proposal u0)
```

### Endorse Another Member

```clarity
(contract-call? .GovernanceScore endorse-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Query Member Scores

```clarity
;; Get total weighted score
(contract-call? .GovernanceScore get-total-score 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get detailed score breakdown
(contract-call? .GovernanceScore get-member-scores 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get participation rate (in basis points)
(contract-call? .GovernanceScore get-participation-rate 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `register-member`
Registers the caller as a new DAO member.

**Parameters**: None

**Returns**: `(ok true)` on success

**Errors**: `ERR-ALREADY-REGISTERED`

---

#### `create-proposal`
Creates a new governance proposal.

**Parameters**:
- `title` (string-ascii 100): Proposal title
- `voting-duration` (uint): Number of blocks for voting period

**Returns**: `(ok proposal-id)` with the new proposal ID

**Errors**: `ERR-NOT-REGISTERED`, `ERR-NOT-AUTHORIZED`

---

#### `vote-on-proposal`
Casts a vote on an active proposal with a quality rating.

**Parameters**:
- `proposal-id` (uint): Target proposal ID
- `vote-for` (bool): True for yes, false for no
- `quality-rating` (uint): Rating from 1-5 for proposal quality

**Returns**: `(ok true)` on success

**Errors**: `ERR-NOT-REGISTERED`, `ERR-NOT-AUTHORIZED`, `ERR-PROPOSAL-NOT-FOUND`, `ERR-VOTING-CLOSED`, `ERR-ALREADY-VOTED`, `ERR-INVALID-SCORE`

---

#### `finalize-proposal`
Finalizes a proposal after the voting period ends.

**Parameters**:
- `proposal-id` (uint): Target proposal ID

**Returns**: `(ok bool)` where bool indicates if proposal passed

**Errors**: `ERR-PROPOSAL-NOT-FOUND`, `ERR-VOTING-CLOSED`, `ERR-NOT-AUTHORIZED`

---

#### `endorse-member`
Endorses another member to boost their community impact score.

**Parameters**:
- `member` (principal): Address of member to endorse

**Returns**: `(ok true)` on success

**Errors**: `ERR-NOT-REGISTERED`, `ERR-NOT-AUTHORIZED`, `ERR-SELF-ENDORSEMENT`, `ERR-ALREADY-ENDORSED`

---

#### `deactivate-member`
Deactivates a member (admin only).

**Parameters**:
- `member` (principal): Address of member to deactivate

**Returns**: `(ok true)` on success

**Errors**: `ERR-NOT-REGISTERED`, `ERR-NOT-AUTHORIZED`

---

#### `reactivate-member`
Reactivates a previously deactivated member (admin only).

**Parameters**:
- `member` (principal): Address of member to reactivate

**Returns**: `(ok true)` on success

**Errors**: `ERR-NOT-REGISTERED`, `ERR-NOT-AUTHORIZED`

### Read-Only Functions

#### `get-member`
Returns member registration data.

**Parameters**: `member` (principal)

**Returns**: `{registered-at: uint, is-active: bool}` or `none`

---

#### `get-member-scores`
Returns detailed score breakdown for a member.

**Parameters**: `member` (principal)

**Returns**: Score object with voting-score, proposal-score, impact-score, total-votes, total-proposals, proposals-passed, endorsements-received, last-activity

---

#### `get-total-score`
Calculates the weighted total governance score.

**Parameters**: `member` (principal)

**Returns**: `(ok uint)` weighted score or `ERR-NOT-REGISTERED`

---

#### `get-proposal`
Returns proposal details.

**Parameters**: `proposal-id` (uint)

**Returns**: Proposal object or `none`

---

#### `get-vote`
Returns vote details for a specific voter on a proposal.

**Parameters**: `proposal-id` (uint), `voter` (principal)

**Returns**: Vote object or `none`

---

#### `has-endorsed`
Checks if one member has endorsed another.

**Parameters**: `endorser` (principal), `endorsed` (principal)

**Returns**: `bool`

---

#### `get-global-stats`
Returns global DAO statistics.

**Returns**: `{total-members, total-proposals, total-votes-cast, current-proposal-nonce}`

---

#### `is-active-member`
Checks if a member is registered and active.

**Parameters**: `member` (principal)

**Returns**: `bool`

---

#### `get-participation-rate`
Returns member's voting participation rate in basis points.

**Parameters**: `member` (principal)

**Returns**: `(ok uint)` rate (0-10000) or `ERR-NOT-REGISTERED`

---

#### `get-proposal-success-rate`
Returns member's proposal success rate in basis points.

**Parameters**: `member` (principal)

**Returns**: `(ok uint)` rate (0-10000) or `ERR-NOT-REGISTERED`

## Deployment Guide

### Local Development

1. Start a local Clarinet console:
```bash
cd GovernanceScore_contract
clarinet console
```

2. Test contract functions interactively in the REPL.

### Testnet Deployment

1. Configure your deployment wallet in `settings/Devnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Apply deployment (requires STX for transaction fees):
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Testing

Run the test suite:

```bash
cd GovernanceScore_contract
npm test
```

Run tests with coverage:

```bash
npm run test:coverage
```

## Security Notes

### Access Control
- Contract owner is set at deployment time and cannot be changed
- Only the contract owner can deactivate/reactivate members
- Members must be registered and active to participate in governance

### Anti-Gaming Measures
- **Quadratic Scoring**: Diminishing returns prevent vote/endorsement farming
- **Self-Endorsement Prevention**: Members cannot endorse themselves
- **Single Vote Per Proposal**: Each member can only vote once per proposal
- **Single Endorsement Per Pair**: Each member can only endorse another member once

### Input Validation
- Quality ratings are validated to be between 1-5
- Proposal titles are limited to 100 ASCII characters
- All principal lookups are verified before operations

### Timing Controls
- Votes are only accepted during the active voting period
- Proposals can only be finalized after the voting period ends
- Block height is used for all timestamp operations (manipulation-resistant)

### Score Caps
- All scores are capped at 10,000 to prevent overflow issues
- Basis point calculations ensure precision in weight distribution

## Project Structure

```
GovernanceScore/
├── README.md
├── .gitignore
└── GovernanceScore_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── vitest.config.js
    ├── contracts/
    │   └── GovernanceScore.clar
    ├── settings/
    │   └── [deployment configurations]
    └── tests/
        └── [test files]
```

## License

This project is open source. See LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests to ensure they pass
5. Submit a pull request

## Support

For questions or issues, please open a GitHub issue.
