## Overview
This PR introduces a decentralized notary service that enables permissionless access through an auction-based system, providing competitive pricing and transparent workflows for document notarization on the Stacks blockchain.

## Changes Made

### notary-auction Contract
A comprehensive auction engine with 353 lines of Clarity code implementing:

**Auction Management**
- Auction creation with document hashes and descriptions
- Configurable duration (10 blocks min, ~10 days max)
- Minimum bid enforcement (0.5 STX)
- Status tracking (active, settled, completed, cancelled)
- User auction history tracking (max 50)

**Bidding System**
- Competitive bid submission with delivery time estimates
- Minimum bid validation
- Bid amount transfer to escrow
- Bid count tracking per auction
- Withdrawal mechanism for non-winning bids

**Settlement Process**
- Creator-controlled winner selection
- Post-auction settlement enforcement
- Winning bid recording
- Auction status transitions
- Validation checks for settlement eligibility

**Notarization Fulfillment**
- Winner-only submission rights
- Document and signature hash storage
- Timestamp verification
- Platform fee deduction (2%)
- Automatic payment to notary upon completion

**Notary Provider System**
- Registration functionality
- Performance statistics tracking
- Reputation scoring (increases with completions)
- Total earnings accumulation
- Activity status management

**Withdrawal & Cancellation**
- Non-winning bidders can reclaim funds
- Creators can cancel auctions without bids
- Duplicate withdrawal prevention
- Proper refund handling

## Key Features
- **Auction-Based**: Competitive bidding drives fair pricing
- **Permissionless**: Anyone can create auctions or bid
- **Transparent**: All bids and settlements on-chain
- **Automated Payment**: Winner paid upon notarization submission
- **Reputation System**: Notaries build track records
- **Verification**: On-chain proof of notarization with document hashes

## Technical Details
- No cross-contract calls or traits used
- 11 error constants for comprehensive error handling
- Uses `stacks-block-height` for time-based logic
- Proper escrow with `as-contract` for STX transfers
- List management for user auction tracking
- Match expressions for optional value handling
- Platform fee system (2% default)
- Nested let bindings for complex logic

## Testing
Contract passes `clarinet check` with only informational warnings about unchecked data (expected for user inputs like document hashes and descriptions).

## Impact
Enables a competitive marketplace for notarization services, reducing costs through auction mechanics while maintaining trustless verification and transparent service delivery.
