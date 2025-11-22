# Parallel Notary

A decentralized notary service enabling permissionless access and programmable workflows through an auction-based system on the Stacks blockchain.

## Overview

Parallel Notary provides a trustless infrastructure for document notarization and verification through a competitive auction mechanism. The notary-auction contract handles bid submissions, settlement processing, and notarization services with transparent on-chain records.

## Features

- **Auction-Based System**: Competitive bidding for notarization services
- **Permissionless Access**: Anyone can request notarization without authorization
- **Automated Settlement**: Smart contract-based bid settlement and winner selection
- **Document Registry**: Immutable records of notarized documents
- **Verification System**: On-chain proof of notarization with timestamps
- **Bid Management**: Submit, track, and settle bids transparently
- **Notary Provider Network**: Multiple notaries can participate in auctions

## Smart Contracts

### notary-auction

The core auction engine that handles:
- Auction creation and management
- Bid submission and tracking
- Automated settlement processing
- Winner selection and notification
- Notarization request fulfillment
- Document hash storage and verification
- Payment distribution

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd parallel-notary

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Architecture

The notary auction system follows a competitive lifecycle:

1. **Auction Creation**: Users create auctions for document notarization with requirements
2. **Bid Submission**: Notary providers submit bids with pricing and timelines
3. **Auction Period**: Open window for competitive bidding
4. **Settlement**: Automatic selection of winning bid based on criteria
5. **Notarization**: Winner fulfills notarization and records proof on-chain
6. **Payment**: Funds distributed to winning notary upon completion

## Use Cases

- Legal document notarization
- Contract verification and timestamping
- Identity verification services
- Academic credential validation
- Intellectual property registration
- Business agreement authentication
- Real estate transaction verification
- Digital signature validation

## Key Features

### For Document Owners
- Create auctions with specific requirements
- Competitive pricing through auction mechanism
- Transparent bid comparison
- Guaranteed notarization from winning bidder
- Immutable proof of notarization

### For Notary Providers
- Participate in open auctions
- Set competitive pricing
- Build reputation through completed notarizations
- Direct payment upon service completion
- Transparent marketplace

### For the Ecosystem
- On-chain verification of all notarizations
- Auction history and statistics
- Notary performance tracking
- Platform fee management
- Dispute resolution records

## Security Considerations

- All bids are publicly visible for transparency
- Funds held in escrow until service completion
- Automated settlement prevents manipulation
- Document hashes stored (not actual documents)
- Timestamp validation for auction periods
- Authorization checks for all state changes

## Testing

The project includes comprehensive test coverage for all contract functions:

```bash
# Run all tests
npm test

# Run specific test file
npm test tests/notary-auction.test.ts
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see LICENSE file for details

## Contact

For questions and support, please open an issue in the repository.
