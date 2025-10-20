# LastStack

A decentralized last-man-standing gambling protocol built on the Stacks blockchain. Players join pools by paying an entry fee, and the last player to join before a hidden block-height deadline wins the entire pot.

## Overview

LastStack implements a simple yet engaging gaming mechanism where timing is everything. Pool creators set hidden deadlines based on block heights, and players compete to be the final entrant before time runs out. The winner takes all accumulated entry fees, creating high-stakes competition with transparent, on-chain settlement.

## Features

- **Pool-Based Competition**: Multiple concurrent pools with different tiers and entry fees
- **Hidden Deadlines**: Block-height based deadlines that create suspense and strategic gameplay
- **Winner-Takes-All**: The last player to join before the deadline claims the entire pot
- **Transparent Tracking**: All pool data, participants, and prizes are stored on-chain
- **Flexible Tiers**: Support for different pool categories (bronze, silver, gold, etc.)
- **Secure Prize Claims**: Only verified winners can claim prizes after deadline expiration
- **Administrative Controls**: Pool creators can deactivate pools if needed

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Version**: 1.0.0
- **Network**: Compatible with Stacks mainnet and testnet

### Contract Architecture

The LastStack contract uses three primary data structures:

1. **pools**: Maps pool IDs to pool metadata including tier, entry fee, deadline, total pot, last entrant, and status
2. **pool-participants**: Tracks individual participant entries and join timestamps
3. **participant-pools**: Enables reverse lookups to check if a participant has joined a specific pool

## Installation

### Prerequisites

- Node.js v18 or higher
- Clarinet CLI tool
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd LastStack
```

2. Install dependencies:
```bash
cd LastStack_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage and cost reporting:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Pool

Only the contract owner can create new pools. Pools require a tier name, entry fee (in microSTX), and a block-height deadline.

```clarity
;; Create a bronze tier pool with 1000 microSTX entry fee, ending at block 150000
(contract-call? .LastStack create-pool "bronze" u1000 u150000)
```

### Joining a Pool

Any user can join an active pool before its deadline by paying the entry fee.

```clarity
;; Join pool with ID 0
(contract-call? .LastStack join-pool u0)
```

**Requirements:**
- Pool must be active
- Current block height must be less than the deadline
- User must have sufficient STX balance for the entry fee

### Claiming Prize

After the deadline passes, the last entrant can claim the entire pot.

```clarity
;; Claim prize from pool 0
(contract-call? .LastStack claim-prize u0)
```

**Requirements:**
- Current block height must be at or past the deadline
- Prize must not have been claimed already
- Caller must be the last entrant (winner)

### Reading Pool Information

```clarity
;; Get pool details
(contract-call? .LastStack get-pool u0)

;; Get participant information
(contract-call? .LastStack get-participant-info u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if a participant has joined
(contract-call? .LastStack has-participant-joined u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get the deadline for a pool
(contract-call? .LastStack get-pool-deadline u0)

;; Get the current winner (last entrant)
(contract-call? .LastStack get-last-entrant u0)

;; Get total number of pools created
(contract-call? .LastStack get-pool-count)
```

## Contract Functions Documentation

### Public Functions

#### create-pool

Creates a new gambling pool.

**Parameters:**
- `tier` (string-ascii 20): Pool tier/category name
- `entry-fee` (uint): Cost to join the pool in microSTX
- `deadline` (uint): Block height when the pool closes

**Returns:** `(response uint uint)` - Pool ID on success

**Access:** Contract owner only

**Errors:**
- `u100`: Caller is not the contract owner
- `u104`: Entry fee must be greater than 0
- `u109`: Deadline must be in the future

---

#### join-pool

Join an existing pool by paying the entry fee.

**Parameters:**
- `pool-id` (uint): ID of the pool to join

**Returns:** `(response bool uint)` - True on success

**Access:** Public

**Errors:**
- `u101`: Pool not found
- `u102`: Pool is inactive
- `u103`: Pool deadline has passed

**Side Effects:**
- Transfers entry fee from caller to contract
- Updates pool's total pot
- Records caller as last entrant
- Updates participant tracking data

---

#### claim-prize

Claim the prize pot after winning a pool.

**Parameters:**
- `pool-id` (uint): ID of the pool to claim from

**Returns:** `(response bool uint)` - True on success

**Access:** Winner only

**Errors:**
- `u101`: Pool not found
- `u102`: Pool deadline has not passed yet
- `u105`: No winner exists
- `u106`: Prize already claimed
- `u107`: Caller is not the winner

**Side Effects:**
- Transfers entire pot to winner
- Marks pool as claimed

---

#### deactivate-pool

Deactivate a pool to prevent new entries.

**Parameters:**
- `pool-id` (uint): ID of the pool to deactivate

**Returns:** `(response bool uint)` - True on success

**Access:** Contract owner only

**Errors:**
- `u100`: Caller is not the contract owner
- `u101`: Pool not found

---

### Read-Only Functions

#### get-pool

Retrieve complete pool data.

**Parameters:**
- `pool-id` (uint): Pool identifier

**Returns:** `(optional {...})` - Pool data or none

---

#### get-participant-info

Get information about a specific participant in a pool.

**Parameters:**
- `pool-id` (uint): Pool identifier
- `participant` (principal): Participant address

**Returns:** `(optional {joined-at: uint, entry-count: uint})` - Participant data or none

---

#### has-participant-joined

Check if a participant has joined a specific pool.

**Parameters:**
- `pool-id` (uint): Pool identifier
- `participant` (principal): Participant address

**Returns:** `bool` - True if participant has joined

---

#### get-pool-deadline

Get the deadline block height for a pool.

**Parameters:**
- `pool-id` (uint): Pool identifier

**Returns:** `(optional uint)` - Deadline block height or none

---

#### get-last-entrant

Get the current winner (last person to join).

**Parameters:**
- `pool-id` (uint): Pool identifier

**Returns:** `(optional principal)` - Winner address or none

---

#### get-pool-count

Get the total number of pools created.

**Parameters:** None

**Returns:** `uint` - Total pool count

---

## Deployment Guide

### Local Deployment (Testnet)

1. Start a local Stacks node using Clarinet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Prepare your Stacks wallet with sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks Explorer

### Post-Deployment

After deployment, note the contract principal address. Users will interact with the contract using this address:

```clarity
;; Example contract call format
(contract-call? 'SP000000000000000000002Q6VF78.LastStack join-pool u0)
```

## Security Notes

### Auditing Status

This contract has not undergone a formal security audit. Use at your own risk.

### Known Considerations

1. **Deadline Visibility**: While deadlines are intended to be "hidden," all blockchain data is public. Sophisticated users can query the contract to discover deadlines in advance.

2. **MEV/Front-Running**: Players can monitor the mempool and submit transactions with higher fees to ensure they become the last entrant, especially as the deadline approaches.

3. **Block Timing**: Stacks block times average ~10 minutes but can vary. Players should account for this variability when attempting to time their entries.

4. **Entry Fee Limits**: There are no maximum entry fee limits. Pool creators should set reasonable fees to encourage participation.

5. **No Refund Mechanism**: Once a player joins a pool, entry fees cannot be refunded, even if the pool is deactivated.

6. **Winner Responsibility**: Winners must manually call `claim-prize` to receive their winnings. There is no automatic distribution.

7. **Contract Owner Powers**: The contract owner can create pools and deactivate them but cannot access pool funds or modify deadlines after creation.

### Best Practices for Users

- Always verify pool parameters before joining
- Check the current block height relative to the deadline
- Ensure you have sufficient STX balance plus transaction fees
- Claim prizes promptly after winning to avoid confusion
- Be aware that multiple entries to the same pool are allowed

### Best Practices for Pool Creators

- Set reasonable entry fees to encourage participation
- Choose deadlines far enough in the future to allow player discovery
- Use clear, descriptive tier names
- Monitor pool activity and deactivate if issues arise
- Consider the game theory implications of visible deadlines

## Gas Costs

Approximate transaction costs (actual costs may vary):

- **create-pool**: ~0.002 STX
- **join-pool**: ~0.003 STX + entry fee
- **claim-prize**: ~0.003 STX
- **deactivate-pool**: ~0.002 STX
- **Read-only functions**: Free

## Development

### Project Structure

```
LastStack/
├── LastStack_contract/
│   ├── contracts/
│   │   └── LastStack.clar       # Main contract
│   ├── tests/                   # Test files
│   ├── package.json             # Node dependencies
│   └── tsconfig.json            # TypeScript config
└── README.md                    # This file
```

### Testing

The project uses Vitest with the Clarinet SDK for testing:

```bash
# Run all tests
npm test

# Run tests with coverage
npm run test:report

# Watch mode (auto-runs on file changes)
npm run test:watch
```

### Contributing

Contributions are welcome! Please ensure:

1. All tests pass before submitting PRs
2. New features include corresponding tests
3. Code follows existing style conventions
4. Documentation is updated for any API changes

## License

ISC

## Support

For issues, questions, or contributions, please open an issue on the project repository.

---

**Disclaimer**: This is experimental software. LastStack involves real cryptocurrency and gambling mechanics. Users should understand the risks and comply with local regulations regarding online gambling. The developers are not responsible for any financial losses.
