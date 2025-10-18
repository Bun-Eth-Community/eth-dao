# DAO Implementation Documentation

This document describes the complete DAO implementation adapted from the blockchain developer bootcamp with additional features and improvements.

## Table of Contents

1. [Overview](#overview)
2. [Contracts](#contracts)
3. [Features Implemented](#features-implemented)
4. [Deployment](#deployment)
5. [Frontend Integration](#frontend-integration)
6. [Testing](#testing)
7. [OpenZeppelin Governor (Bonus)](#openzeppelin-governor-bonus)

## Overview

This project implements a fully functional DAO (Decentralized Autonomous Organization) with governance capabilities, allowing token holders to create, vote on, and execute proposals for fund distribution.

### Architecture

The DAO system consists of three main implementations:

1. **DAO.sol** - ETH-based DAO with up/down voting
2. **DAO_USDC.sol** - ERC-20 token-based DAO (e.g., USDC)
3. **DAOGovernor.sol** - OpenZeppelin Governor-based implementation (Bonus)

## Contracts

### 1. Token.sol

**Location:** `packages/contracts/src/Token.sol`

A custom ERC-20 token used for governance voting power.

**Key Features:**
- Standard ERC-20 functionality
- 18 decimals
- Transfer, approve, and transferFrom capabilities

**Deployment:**
```solidity
Token token = new Token("DAO Token", "DAOT", 1_000_000);
```

### 2. DAO.sol

**Location:** `packages/contracts/src/DAO.sol`

Main DAO contract that handles proposals and voting using ETH for payouts.

**Key Features:**
- ✅ **Upvote and Downvote**: Token holders can vote FOR or AGAINST proposals
- ✅ **Required Descriptions**: All proposals must include a description
- ✅ **Quorum System**: Proposals must reach quorum to be finalized
- ✅ **Vote Tracking**: Users cannot vote twice on the same proposal
- ✅ **ETH Treasury**: DAO holds and distributes ETH

**Functions:**
- `createProposal(string name, string description, uint256 amount, address payable recipient)` - Create a new proposal
- `vote(uint256 proposalId)` - Vote in favor of a proposal
- `downvote(uint256 proposalId)` - Vote against a proposal
- `finalizeProposal(uint256 proposalId)` - Execute a proposal that has reached quorum
- `hasVoted(address voter, uint256 proposalId)` - Check if a user has voted

**Events:**
- `Propose(uint256 id, uint256 amount, address recipient, address creator)`
- `Vote(uint256 id, address investor)`
- `Downvote(uint256 id, address investor)`
- `Finalize(uint256 id)`

### 3. DAO_USDC.sol

**Location:** `packages/contracts/src/DAO_USDC.sol`

DAO variant that uses ERC-20 tokens (like USDC) for treasury and payouts instead of ETH.

**Key Features:**
- Same voting mechanism as DAO.sol
- Uses ERC-20 tokens for payments
- Compatible with any ERC-20 token (USDC, DAI, etc.)

**Additional Functions:**
- `getPaymentTokenBalance(address account)` - Get ERC-20 balance of an account
- `getDAOBalance()` - Get DAO's ERC-20 token balance

### 4. MockUSDC.sol

**Location:** `packages/contracts/src/MockUSDC.sol`

Mock USDC token for testing purposes, mimicking the real USDC with 6 decimals.

### 5. GovernanceToken.sol (Bonus)

**Location:** `packages/contracts/src/GovernanceToken.sol`

OpenZeppelin-based governance token with voting capabilities.

**Key Features:**
- ERC20Votes for delegation
- ERC20Permit for gasless approvals
- Checkpoint-based voting power tracking

### 6. DAOGovernor.sol (Bonus)

**Location:** `packages/contracts/src/DAOGovernor.sol`

Full OpenZeppelin Governor implementation with timelock security.

**Key Features:**
- Modular governance using OpenZeppelin's battle-tested contracts
- Support for For/Against/Abstain voting
- Timelock for execution delays (2 days minimum)
- Quorum based on percentage of total supply
- Configurable voting delay and voting period

**Modules Used:**
- `Governor` - Core governance logic
- `GovernorSettings` - Configurable parameters
- `GovernorCountingSimple` - Simple vote counting
- `GovernorVotes` - Vote weight from token
- `GovernorVotesQuorumFraction` - Quorum as percentage
- `GovernorTimelockControl` - Timelock integration

## Features Implemented

### ✅ 1. Upvoting and Downvoting

Token holders can now vote both FOR and AGAINST proposals:

```solidity
// Vote in favor
function vote(uint256 _id) external onlyInvestor {
    proposal.votes += int256(token.balanceOf(msg.sender));
}

// Vote against
function downvote(uint256 _id) external onlyInvestor {
    proposal.votes -= int256(token.balanceOf(msg.sender));
}
```

### ✅ 2. Required Description

All proposals must include a non-empty description:

```solidity
require(bytes(_description).length > 0, "description required");
```

### ✅ 3. Quorum Display

The frontend displays:
- Current quorum requirement
- Total votes for each proposal
- Progress bar showing votes/quorum ratio

### ✅ 4. Hide Vote Button

Vote buttons are automatically hidden if the user has already voted:

```tsx
const { data: hasVoted } = useReadContract({
    functionName: 'hasVoted',
    args: [userAddress, proposal.id]
});

{!hasVoted && <Button>Vote</Button>}
```

### ✅ 5. Recipient Balance Display

Proposals table shows the current ETH balance of the recipient address:

```tsx
const { data: recipientBalance } = useBalance({
    address: proposal.recipient,
});
```

### ✅ 6. ERC-20 Treasury (USDC)

DAO_USDC contract allows the DAO to custody and distribute ERC-20 tokens instead of ETH:

```solidity
// Check DAO's USDC balance
require(paymentToken.balanceOf(address(this)) >= proposal.amount);

// Transfer USDC to recipient
paymentToken.transfer(proposal.recipient, proposal.amount);
```

## Deployment

### Deploy ETH-based DAO

```bash
PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 \
forge script script/DeployDAO.s.sol:DeployDAOScript \
    --rpc-url http://localhost:3002 \
    --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 \
    --broadcast \
    --legacy
```

**Deployed Contracts:**
- Token: `0x610178dA211FEF7D417bC0e6FeD39F05609AD788`
- DAO: `0xB7f8BC63BbcaD18155201308C8f3540b07f84F5e`
- DAO_USDC: `0x9A676e781A523b5d0C0e43731313A708CB607508`
- MockUSDC: `0x0DCd1Bf9A1b36cE34237eEaFef220932846BCD82`

### Deploy OpenZeppelin Governor

```bash
forge script script/DeployGovernor.s.sol:DeployGovernorScript \
    --rpc-url http://localhost:3002 \
    --broadcast
```

## Frontend Integration

### DAO Page

**Location:** `apps/web/src/app/dao/page.tsx`

The DAO interface provides:
- Wallet connection
- DAO statistics (token balance, quorum, treasury, proposals)
- Tabbed navigation between Proposals and Create Proposal

### Components

#### 1. DAOInfo Component

**Location:** `apps/web/src/components/dao/dao-info.tsx`

Displays key DAO metrics:
- User's token balance
- Quorum requirement
- DAO treasury balance
- Total number of proposals

#### 2. CreateProposal Component

**Location:** `apps/web/src/components/dao/create-proposal.tsx`

Form for creating new proposals:
- Proposal name
- Description (required)
- Amount in ETH
- Recipient address

#### 3. ProposalsList Component

**Location:** `apps/web/src/components/dao/proposals-list.tsx`

Displays all proposals with:
- Proposal details (name, description, amount, recipient)
- **Recipient balance** display
- Vote count and progress bar
- Status badges (In Progress, Ready to Finalize, Approved)
- Vote/Downvote buttons (hidden if already voted)
- Finalize button (shown when quorum reached)

### Using the Frontend

1. **Navigate to DAO page:** `http://localhost:3000/dao`
2. **Connect wallet:** Click "Connect Wallet"
3. **View proposals:** See all active and completed proposals
4. **Create proposal:** Switch to "Create Proposal" tab
5. **Vote:** Click Vote or Downvote on any proposal (once per proposal)
6. **Finalize:** Click Finalize when a proposal reaches quorum

## Testing

### Run All Tests

```bash
forge test
```

### Run DAO-specific Tests

```bash
forge test --match-contract "DAO"
```

### Test Coverage

**DAO.t.sol** covers:
- Deployment and initialization
- Proposal creation with required description
- Upvoting and downvoting
- Vote restrictions (no double voting)
- Proposal finalization
- Quorum enforcement
- Vote cancellation scenarios

**DAO_USDC.t.sol** covers:
- All DAO.sol functionality
- ERC-20 token payments
- Balance checking functions
- USDC transfers

**Test Results:**
```
Ran 21 tests: 21 passed, 0 failed
```

## OpenZeppelin Governor (Bonus)

### Architecture

The OpenZeppelin implementation provides enterprise-grade governance:

```
GovernanceToken (ERC20Votes)
        ↓
    DAOGovernor
        ↓
  TimelockController
        ↓
    Execution
```

### Workflow

1. **Delegate voting power:**
   ```solidity
   token.delegate(myAddress);
   ```

2. **Create proposal:**
   ```solidity
   governor.propose(
       targets,      // Array of addresses to call
       values,       // Array of ETH values
       calldatas,    // Array of function call data
       description   // Proposal description
   );
   ```

3. **Vote during voting period:**
   ```solidity
   governor.castVote(proposalId, support); // 0=Against, 1=For, 2=Abstain
   ```

4. **Queue successful proposal:**
   ```solidity
   governor.queue(targets, values, calldatas, descriptionHash);
   ```

5. **Execute after timelock:**
   ```solidity
   governor.execute(targets, values, calldatas, descriptionHash);
   ```

### Key Parameters

- **Voting Delay:** 1 block (~12 seconds)
- **Voting Period:** 50,400 blocks (~7 days)
- **Quorum:** 4% of total supply
- **Timelock Delay:** 2 days

### Advantages over Custom DAO

1. **Security:** Battle-tested by OpenZeppelin
2. **Standardization:** Compatible with governance UIs (Tally, Snapshot)
3. **Flexibility:** Modular design allows easy customization
4. **Timelock:** Prevents immediate malicious execution
5. **Vote Types:** Support for For/Against/Abstain
6. **Delegation:** Token holders can delegate voting power
7. **Upgradability:** Easy to add new governance modules

## Contract Addresses (Local Network)

### Custom DAO Implementation
- **Token:** `0x610178dA211FEF7D417bC0e6FeD39F05609AD788`
- **DAO (ETH):** `0xB7f8BC63BbcaD18155201308C8f3540b07f84F5e`
- **DAO_USDC:** `0x9A676e781A523b5d0C0e43731313A708CB607508`
- **MockUSDC:** `0x0DCd1Bf9A1b36cE34237eEaFef220932846BCD82`

### OpenZeppelin Implementation
Deploy using `DeployGovernor.s.sol` script for addresses.

## Summary of Improvements

Compared to the reference implementation, this DAO includes:

1. ✅ Downvoting capability
2. ✅ Required descriptions on all proposals
3. ✅ Quorum display in UI
4. ✅ Hide vote button after voting
5. ✅ Recipient balance display
6. ✅ ERC-20 treasury support (DAO_USDC)
7. ✅ OpenZeppelin Governor implementation
8. ✅ Comprehensive test suite (21 tests)
9. ✅ Modern Next.js frontend with TypeScript
10. ✅ Wagmi v2 integration
11. ✅ RainbowKit wallet connection
12. ✅ Foundry deployment scripts
13. ✅ Type-safe contract interactions

## Next Steps

1. **Distribute tokens:** Transfer DAO tokens to potential voters
2. **Create proposals:** Use the frontend to create funding proposals
3. **Vote:** Token holders vote on active proposals
4. **Finalize:** Execute proposals that reach quorum
5. **Monitor:** Track treasury balance and proposal outcomes

## Resources

- [OpenZeppelin Governor Documentation](https://docs.openzeppelin.com/contracts/4.x/governance)
- [Foundry Book](https://book.getfoundry.sh/)
- [Wagmi Documentation](https://wagmi.sh/)
- [RainbowKit Documentation](https://www.rainbowkit.com/)
