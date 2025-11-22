# CrisisDAO

Emergency response governance contract enabling rapid decision-making during crises through time-weighted voting and expedited execution for disaster coordination.

## Overview

CrisisDAO is a Clarity smart contract built for the Stacks blockchain that provides a specialized governance framework designed for emergency and crisis situations. The contract enables rapid decision-making through severity-based voting periods, time-weighted voting power, and expedited execution mechanisms for critical proposals.

## Features

### Time-Weighted Voting
- Members who have been part of the DAO longer receive increased voting power
- Vote weight multipliers:
  - 1.5x for long-term members (>10,000 blocks / ~69 days)
  - 1.25x for medium-term members (>1,440 blocks / ~10 days)
  - 1.0x for new members

### Severity-Based Voting Periods
The contract implements four crisis severity levels with corresponding voting durations:
- **Critical (Level 4)**: 24 blocks (~4 hours)
- **High (Level 3)**: 144 blocks (~1 day)
- **Medium (Level 2)**: 720 blocks (~5 days)
- **Low (Level 1)**: 1,440 blocks (~10 days)

### Expedited Execution
- Proposals reaching 75% approval can be executed immediately
- Bypasses standard waiting periods for urgent crisis response
- Requires supermajority consensus to activate

### Flexible Governance Parameters
- Configurable minimum quorum (default: 30%)
- Adjustable expedited execution threshold (default: 75%)
- Member weight management for balanced voting power

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: CrisisDAO
- **Version**: 1.0.0

### Contract Architecture

#### Data Structures

**Members Map**
```clarity
{
  weight: uint,
  joined-at: uint,
  active: bool
}
```

**Proposals Map**
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-utf8 500),
  severity: uint,
  created-at: uint,
  expires-at: uint,
  executed: bool,
  votes-for: uint,
  votes-against: uint,
  total-weight: uint
}
```

**Votes Map**
```clarity
{
  support: bool,
  weight: uint,
  voted-at: uint
}
```

### Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Member already voted
- `u103`: Proposal expired
- `u104`: Proposal not passed
- `u105`: Proposal already executed
- `u106`: Not a DAO member
- `u107`: Invalid parameters
- `u108`: Proposal not expired

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js (v14 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CrisisDAO
```

2. Navigate to the contract directory:
```bash
cd CrisisDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Adding Members

Only the contract owner can add members with specified voting weights:

```clarity
(contract-call? .CrisisDAO add-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### Creating a Crisis Proposal

Any active member can create a proposal with a severity level:

```clarity
(contract-call? .CrisisDAO create-proposal
  "Emergency Resource Allocation"
  u"Allocate emergency funds for disaster relief in affected region"
  u4)  ;; Critical severity
```

### Voting on Proposals

Active members vote with time-weighted voting power:

```clarity
(contract-call? .CrisisDAO vote u0 true)  ;; Vote 'yes' on proposal #0
```

### Executing Proposals

Execute a proposal that has passed or reached expedited threshold:

```clarity
(contract-call? .CrisisDAO execute-proposal u0)
```

### Querying Proposal Status

Check the current status of a proposal:

```clarity
(contract-call? .CrisisDAO get-proposal-status u0)
```

Returns:
```clarity
{
  active: bool,
  executed: bool,
  passed: bool,
  quorum-reached: bool,
  expedited: bool
}
```

## Contract Functions Documentation

### Public Functions

#### Member Management

**add-member**
```clarity
(define-public (add-member (member principal) (weight uint)))
```
Adds a new member to the DAO with specified voting weight.
- **Access**: Owner only
- **Parameters**:
  - `member`: Principal address of new member
  - `weight`: Voting weight (must be > 0)
- **Returns**: `(ok bool)`

**remove-member**
```clarity
(define-public (remove-member (member principal)))
```
Deactivates a member from the DAO.
- **Access**: Owner only
- **Parameters**: `member` - Principal address to remove
- **Returns**: `(ok bool)`

**update-member-weight**
```clarity
(define-public (update-member-weight (member principal) (new-weight uint)))
```
Updates the voting weight of an existing member.
- **Access**: Owner only
- **Parameters**:
  - `member`: Principal address
  - `new-weight`: New voting weight
- **Returns**: `(ok bool)`

#### Proposal Management

**create-proposal**
```clarity
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-utf8 500))
  (severity uint)))
```
Creates a new crisis proposal.
- **Access**: Active members only
- **Parameters**:
  - `title`: Proposal title (max 100 ASCII characters)
  - `description`: Detailed description (max 500 UTF-8 characters)
  - `severity`: Crisis severity level (1-4)
- **Returns**: `(ok uint)` - Proposal ID

**vote**
```clarity
(define-public (vote (proposal-id uint) (support bool)))
```
Cast a vote on an active proposal.
- **Access**: Active members only
- **Parameters**:
  - `proposal-id`: ID of the proposal
  - `support`: true for yes, false for no
- **Returns**: `(ok bool)`
- **Restrictions**: One vote per member per proposal

**execute-proposal**
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a passed proposal.
- **Access**: Any user
- **Parameters**: `proposal-id` - ID of proposal to execute
- **Requirements**:
  - Proposal reached expedited threshold, OR
  - Voting period ended and proposal passed
- **Returns**: `(ok bool)`

#### Governance Configuration

**update-quorum**
```clarity
(define-public (update-quorum (new-quorum uint)))
```
Updates the minimum quorum percentage.
- **Access**: Owner only
- **Parameters**: `new-quorum` - Percentage (10-100)
- **Returns**: `(ok bool)`

**update-expedited-threshold**
```clarity
(define-public (update-expedited-threshold (new-threshold uint)))
```
Updates the expedited execution threshold.
- **Access**: Owner only
- **Parameters**: `new-threshold` - Percentage (50-100)
- **Returns**: `(ok bool)`

### Read-Only Functions

**get-member**
```clarity
(define-read-only (get-member (member principal)))
```
Retrieves member information.
- **Returns**: `(optional member-data)`

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves proposal information.
- **Returns**: `(optional proposal-data)`

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Retrieves vote information for a specific voter on a proposal.
- **Returns**: `(optional vote-data)`

**is-proposal-active**
```clarity
(define-read-only (is-proposal-active (proposal-id uint)))
```
Checks if a proposal is currently accepting votes.
- **Returns**: `bool`

**can-execute**
```clarity
(define-read-only (can-execute (proposal-id uint)))
```
Checks if a proposal can be executed.
- **Returns**: `bool`

**get-proposal-status**
```clarity
(define-read-only (get-proposal-status (proposal-id uint)))
```
Retrieves comprehensive status information for a proposal.
- **Returns**: `(response status-object err)`

**get-governance-params**
```clarity
(define-read-only (get-governance-params))
```
Retrieves current governance parameters.
- **Returns**:
```clarity
{
  min-quorum: uint,
  expedited-threshold: uint,
  total-proposals: uint
}
```

## Deployment Guide

### Development Environment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract
```

3. Test contract functions in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `CrisisDAO_contract/settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment:
```bash
clarinet deployments check -p testnet
```

### Mainnet Deployment

1. Update mainnet configuration in `CrisisDAO_contract/settings/Mainnet.toml`

2. Ensure thorough testing has been completed on testnet

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Verify contract deployment on Stacks explorer

### Post-Deployment Steps

1. **Initialize Members**: Add initial DAO members with appropriate weights
2. **Set Parameters**: Configure quorum and expedited thresholds if defaults are not suitable
3. **Documentation**: Provide member onboarding documentation
4. **Monitoring**: Set up monitoring for proposal creation and execution events

## Security Notes

### Access Control
- Only the contract owner can add/remove members and update governance parameters
- Member status is strictly enforced for proposal creation and voting
- Double-voting is prevented through vote tracking mechanism

### Voting Integrity
- Time-weighted voting prevents last-minute member additions from manipulating votes
- Votes are immutable once cast
- Vote weights are calculated at the time of voting, not execution

### Execution Safety
- Proposals can only be executed once
- Execution requires either:
  - Expedited threshold (75% approval) for immediate action, OR
  - Standard quorum (30%) + majority + expired voting period
- Expired proposals cannot receive new votes

### Known Limitations

1. **Member List**: The `get-all-active-members` function uses a placeholder implementation. In production, maintain an explicit list of active members for accurate total weight calculation.

2. **Vote Weight Snapshots**: Total weight is calculated at proposal creation time. Adding members after proposal creation does not affect the total weight denominator.

3. **No Vote Delegation**: Members must vote directly; vote delegation is not supported.

4. **Irreversible Execution**: Once executed, proposals cannot be reversed. Ensure proper review before execution.

### Best Practices

1. **Member Vetting**: Carefully verify and vet members before adding them to the DAO
2. **Appropriate Severity Levels**: Use severity levels appropriately to balance urgency with deliberation time
3. **Regular Parameter Review**: Periodically review and adjust quorum and expedited thresholds based on DAO growth
4. **Testing**: Thoroughly test proposals on testnet before mainnet deployment
5. **Emergency Procedures**: Establish off-chain communication channels for critical coordination

### Audit Recommendations

Before mainnet deployment, consider:
- Formal security audit by Clarity smart contract auditors
- Comprehensive unit and integration testing
- Stress testing with various member configurations
- Edge case validation for vote weight calculations
- Review of governance parameter boundaries

## Development

### Running Tests

```bash
clarinet test
```

### Type Checking

```bash
clarinet check
```

### Code Analysis

```bash
clarinet analyze
```

## License

This project is provided as-is for emergency response coordination purposes.

## Contributing

Contributions to improve the contract security, functionality, or documentation are welcome. Please ensure all changes include appropriate tests and documentation updates.

## Support

For issues, questions, or discussions about CrisisDAO, please open an issue in the repository.
