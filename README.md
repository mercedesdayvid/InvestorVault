# InvestorVault

A decentralized investor voting protocol built on the Stacks blockchain that tokenizes shareholder rights with delegation support and on-chain vote aggregation for collective decision-making.

## Overview

InvestorVault is a Clarity smart contract that enables decentralized governance for organizations by implementing a shareholder voting system. The protocol allows shareholders to create proposals, vote on decisions, delegate voting power, and participate in collective decision-making processes with transparent on-chain vote aggregation.

## Features

- **Tokenized Shareholder Rights**: SIP-010 compliant fungible token representing shareholder ownership
- **Proposal Management**: Create and manage proposals with customizable voting periods
- **Democratic Voting**: Cast votes weighted by shareholder token holdings
- **Vote Delegation**: Delegate voting power to trusted representatives
- **Flexible Governance Parameters**: Configurable quorum and approval thresholds
- **Automated Proposal Finalization**: Transparent vote tallying and proposal status resolution
- **On-Chain Vote Aggregation**: Complete voting history stored immutably on-chain
- **Multi-Shareholder Initialization**: Distribute initial shares to multiple stakeholders

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity v3
- **Token Standard**: SIP-010 Fungible Token

### Governance Parameters
- **Default Quorum**: 50% of total voting power must participate
- **Default Approval Threshold**: 66% of votes cast must approve
- **Proposal States**: Active, Passed, Rejected, Expired

### Contract Components

#### Data Structures

**Shareholder Token**
- Fungible token tracking ownership shares
- Transferable and delegatable voting rights

**Shareholders Map**
```clarity
{
  shares: uint,
  delegated-to: (optional principal),
  voting-power: uint
}
```

**Proposals Map**
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  votes-for: uint,
  votes-against: uint,
  start-block: uint,
  end-block: uint,
  status: uint,
  total-voting-power: uint
}
```

**Votes Map**
```clarity
{
  proposal-id: uint,
  voter: principal
} -> {
  vote: bool,
  voting-power: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (optional) - For blockchain interactions

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InvestorVault
```

2. Navigate to the contract directory:
```bash
cd InvestorVault_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run contract tests (if available):
```bash
clarinet test
```

## Usage Examples

### Initializing the Contract

The contract owner must initialize the contract with initial shareholders:

```clarity
(contract-call? .InvestorVault initialize
  (list
    { shareholder: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, shares: u1000 }
    { shareholder: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG, shares: u500 }
    { shareholder: 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC, shares: u500 }
  )
)
```

### Issuing Additional Shares

The contract owner can issue new shares to existing or new shareholders:

```clarity
(contract-call? .InvestorVault issue-shares
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u250
)
```

### Creating a Proposal

Any shareholder can create a proposal with a specified voting duration (in blocks):

```clarity
(contract-call? .InvestorVault create-proposal
  "Budget Allocation Q1 2024"
  "Proposal to allocate 100,000 USD to marketing and product development for Q1 2024. Marketing: 60%, Development: 40%."
  u1440  ;; Voting period: ~10 days (144 blocks/day)
)
```

### Casting a Vote

Shareholders vote on proposals using their voting power:

```clarity
;; Vote in favor
(contract-call? .InvestorVault cast-vote u1 true)

;; Vote against
(contract-call? .InvestorVault cast-vote u1 false)
```

### Delegating Voting Power

Shareholders can delegate their voting power to another address:

```clarity
(contract-call? .InvestorVault delegate-votes
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
)
```

### Revoking Delegation

Reclaim delegated voting power:

```clarity
(contract-call? .InvestorVault revoke-delegation)
```

### Finalizing a Proposal

After the voting period ends, anyone can finalize the proposal:

```clarity
(contract-call? .InvestorVault finalize-proposal u1)
```

### Querying Contract State

**Get shareholder information:**
```clarity
(contract-call? .InvestorVault get-shareholder
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

**Get proposal details:**
```clarity
(contract-call? .InvestorVault get-proposal u1)
```

**Get proposal results:**
```clarity
(contract-call? .InvestorVault get-proposal-results u1)
```

**Get voting power:**
```clarity
(contract-call? .InvestorVault get-voting-power
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

**Get governance parameters:**
```clarity
(contract-call? .InvestorVault get-governance-params)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
```clarity
(initialize (initial-shareholders (list 50 { shareholder: principal, shares: uint })))
```
Initializes the contract with initial shareholder distribution. Can only be called once by the contract owner.

**Parameters:**
- `initial-shareholders`: List of up to 50 shareholders with their respective share allocations

**Returns:** `(response uint uint)`

**Errors:**
- `u100`: Not contract owner
- `u111`: Contract already initialized

---

#### `issue-shares`
```clarity
(issue-shares (recipient principal) (amount uint))
```
Issues new shares to a recipient. Only callable by contract owner.

**Parameters:**
- `recipient`: Address to receive shares
- `amount`: Number of shares to issue

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u106`: Invalid share amount

---

#### `create-proposal`
```clarity
(create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (duration uint))
```
Creates a new governance proposal. Callable by any shareholder.

**Parameters:**
- `title`: Proposal title (max 100 characters)
- `description`: Proposal description (max 500 characters)
- `duration`: Voting period duration in blocks

**Returns:** `(response uint uint)` - Returns proposal ID

**Errors:**
- `u101`: Not a shareholder
- `u110`: Invalid proposal parameters

---

#### `delegate-votes`
```clarity
(delegate-votes (delegate principal))
```
Delegates voting power to another shareholder.

**Parameters:**
- `delegate`: Address to delegate voting power to

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Not a shareholder
- `u108`: Cannot delegate to self
- `u109`: Delegation would create a loop

---

#### `revoke-delegation`
```clarity
(revoke-delegation)
```
Revokes delegation and reclaims voting power.

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Not a shareholder
- `u112`: No active delegation to revoke

---

#### `cast-vote`
```clarity
(cast-vote (proposal-id uint) (vote-for bool))
```
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id`: ID of the proposal
- `vote-for`: true for approval, false for rejection

**Returns:** `(response bool uint)`

**Errors:**
- `u102`: Proposal not found
- `u103`: Proposal expired
- `u104`: Proposal not active
- `u105`: Already voted
- `u101`: Not a shareholder

---

#### `finalize-proposal`
```clarity
(finalize-proposal (proposal-id uint))
```
Finalizes a proposal after voting period ends. Determines final status based on quorum and approval thresholds.

**Parameters:**
- `proposal-id`: ID of the proposal to finalize

**Returns:** `(response uint uint)` - Returns final proposal status

**Errors:**
- `u102`: Proposal not found
- `u104`: Proposal not active
- `u113`: Voting period not ended

---

#### `update-quorum`
```clarity
(update-quorum (new-quorum uint))
```
Updates the quorum percentage. Only callable by contract owner.

**Parameters:**
- `new-quorum`: New quorum percentage (1-100)

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u114`: Invalid quorum value

---

#### `update-approval-threshold`
```clarity
(update-approval-threshold (new-threshold uint))
```
Updates the approval threshold. Only callable by contract owner.

**Parameters:**
- `new-threshold`: New approval percentage (51-100)

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u115`: Invalid threshold value

---

### Read-Only Functions

#### `get-shareholder`
Returns shareholder information including shares, delegation status, and voting power.

#### `get-proposal`
Returns complete proposal details including vote counts and status.

#### `get-vote`
Returns voting information for a specific voter on a proposal.

#### `get-total-shares`
Returns the total number of shares issued.

#### `get-proposal-count`
Returns the total number of proposals created.

#### `get-governance-params`
Returns current quorum and approval threshold values.

#### `is-proposal-passed`
Checks if a proposal has passed.

#### `get-voting-power`
Returns the current voting power of an address.

#### `get-proposal-results`
Returns detailed voting results including percentages and status.

## Deployment Guide

### Local Development (Clarinet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and test contracts in the REPL environment.

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml` or using environment variables.

2. Deploy to testnet:
```bash
clarinet deployments apply --network testnet
```

3. Verify deployment:
```bash
stacks-cli get-contract-info <contract-address> InvestorVault
```

### Mainnet Deployment

1. Ensure thorough testing on testnet and security audits are complete.

2. Configure mainnet deployment parameters in `Clarinet.toml`.

3. Deploy to mainnet:
```bash
clarinet deployments apply --network mainnet
```

4. Initialize the contract immediately after deployment:
```bash
stacks-cli call-contract <contract-address> InvestorVault initialize \
  --network mainnet \
  --fee 10000
```

## Security Notes

### Access Control
- **Contract Owner**: Only the contract owner can initialize the contract, issue shares, and modify governance parameters
- **Shareholder Verification**: All voting and delegation functions verify shareholder status before execution
- **One-Time Initialization**: Contract can only be initialized once to prevent share manipulation

### Voting Integrity
- **Double Voting Prevention**: Each address can only vote once per proposal
- **Voting Power Snapshot**: Voting power is captured at proposal creation to prevent manipulation
- **Block Height Validation**: Proposals enforce start and end block heights for voting periods

### Delegation Safety
- **Self-Delegation Prevention**: Users cannot delegate to themselves
- **Delegation Loop Detection**: Basic protection against circular delegation chains
- **Atomic Delegation**: Delegation transfers voting power atomically

### Best Practices

1. **Audit Before Deployment**: Conduct thorough security audits before mainnet deployment
2. **Test Governance Parameters**: Verify quorum and threshold values suit your organization
3. **Monitor Proposal Activity**: Track proposal creation and voting patterns
4. **Secure Owner Keys**: Contract owner private keys must be secured (consider multi-sig)
5. **Regular Parameter Review**: Periodically review and adjust governance parameters
6. **Transparent Communication**: Announce proposals off-chain to ensure shareholder awareness
7. **Vote Duration Planning**: Set appropriate voting durations (consider timezone distribution)

### Known Limitations

- **No Vote Modification**: Once cast, votes cannot be changed
- **Shares During Voting**: New shares issued during voting don't affect existing proposals
- **Delegation Complexity**: Multiple delegation levels are not fully supported
- **Proposal Cancellation**: No mechanism to cancel proposals once created
- **Storage Limits**: Proposal title (100 chars) and description (500 chars) have strict limits

### Error Codes Reference

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Only contract owner can execute |
| u101 | err-not-shareholder | Address is not a shareholder |
| u102 | err-proposal-not-found | Proposal ID does not exist |
| u103 | err-proposal-expired | Proposal voting period ended |
| u104 | err-proposal-not-active | Proposal is not in active state |
| u105 | err-already-voted | Address already voted on proposal |
| u106 | err-invalid-shares | Invalid share amount |
| u107 | err-insufficient-shares | Insufficient shares for operation |
| u108 | err-self-delegation | Cannot delegate to self |
| u109 | err-delegation-loop | Delegation creates a loop |
| u110 | err-invalid-proposal | Invalid proposal parameters |
| u111 | - | Contract already initialized |
| u112 | - | No delegation to revoke |
| u113 | - | Voting period not ended |
| u114 | - | Invalid quorum value |
| u115 | - | Invalid threshold value |

## Contributing

Contributions are welcome! Please ensure:
- Code follows Clarity best practices
- All functions include comprehensive comments
- Security considerations are documented
- Test coverage for new features

## License

This project is provided as-is for educational and commercial use. Please review and audit thoroughly before production deployment.

## Support

For questions, issues, or feature requests, please open an issue in the project repository.
