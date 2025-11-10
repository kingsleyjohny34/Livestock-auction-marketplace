# Livestock Auction Marketplace

## Overview

The Livestock Auction Marketplace is a blockchain-based platform designed to facilitate transparent and secure live animal auctions. Built on the Stacks blockchain using Clarity smart contracts, this system ensures proper veterinary health verification, streamlined sales processing, transportation coordination, and strict adherence to animal welfare standards.

## Problem Statement

Traditional livestock auctions face several challenges:
- Lack of transparency in bidding processes
- Difficulty in verifying health certificates and veterinary records
- Complex coordination between buyers, sellers, and transporters
- Manual tracking of animal welfare compliance
- Disputes over sale terms and conditions
- Inefficient payment processing

## Solution

Our decentralized marketplace addresses these challenges by providing:
- **Transparent Auctions**: Immutable blockchain records of all bids and transactions
- **Health Certificate Verification**: On-chain validation of veterinary documentation
- **Smart Contract Escrow**: Automated payment processing upon delivery confirmation
- **Transportation Coordination**: Integrated logistics tracking and coordination
- **Welfare Compliance**: Built-in enforcement of animal welfare standards
- **Dispute Resolution**: Clear audit trail for resolving conflicts

## Features

### Core Functionality

1. **Auction Management**
   - Create and list livestock for auction
   - Set reserve prices and auction durations
   - Real-time bidding with automatic winner determination
   - Multi-animal batch auction support

2. **Health Certificate Verification**
   - Upload and store veterinary health certificates
   - Verify certificate authenticity and validity
   - Track vaccination records and health status
   - Alert system for expired or invalid certificates

3. **Sales Processing**
   - Automated escrow payment holding
   - Secure fund transfer upon delivery confirmation
   - Transaction fee calculation and distribution
   - Sale history and receipt generation

4. **Transportation Coordination**
   - Register approved transporters
   - Schedule pickup and delivery
   - Track shipment status
   - Delivery confirmation mechanism

5. **Animal Welfare Standards**
   - Enforce minimum care requirements
   - Track transport conditions and duration
   - Report violations and non-compliance
   - Welfare scoring system

## Architecture

### Smart Contracts

#### livestock-auction-coordinator
The main contract that orchestrates all auction operations, including:
- Auction lifecycle management
- Bid processing and validation
- Payment escrow and release
- Health certificate verification
- Transportation coordination
- Welfare compliance tracking

### Data Structures

- **Livestock**: Animal details, owner, health status, welfare score
- **Auctions**: Auction parameters, current bid, status, start/end time
- **Health Certificates**: Certificate ID, issuer, validity, verification status
- **Bids**: Bidder, amount, timestamp, auction reference
- **Transportation**: Transporter, pickup/delivery details, status
- **Welfare Records**: Inspection data, compliance score, violations

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Clarinet test suite

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js (v16 or higher)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/kingsleyjohny34/Livestock-auction-marketplace.git

# Navigate to project directory
cd Livestock-auction-marketplace

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

### Project Structure

```
Livestock-auction-marketplace/
├── contracts/
│   └── livestock-auction-coordinator.clar
├── tests/
│   └── livestock-auction-coordinator_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Usage

### Creating an Auction

```clarity
(contract-call? .livestock-auction-coordinator create-auction
  u1  ;; livestock-id
  u1000000  ;; reserve-price in micro-STX
  u144  ;; duration in blocks (~24 hours)
)
```

### Placing a Bid

```clarity
(contract-call? .livestock-auction-coordinator place-bid
  u1  ;; auction-id
  u1500000  ;; bid-amount in micro-STX
)
```

### Verifying Health Certificate

```clarity
(contract-call? .livestock-auction-coordinator verify-health-certificate
  u1  ;; livestock-id
  "CERT-2024-12345"  ;; certificate-id
  u52560  ;; validity in blocks (~1 year)
)
```

### Coordinating Transportation

```clarity
(contract-call? .livestock-auction-coordinator schedule-transport
  u1  ;; sale-id
  'SP123...  ;; transporter-principal
  u10  ;; estimated-duration in blocks
)
```

## Security Considerations

- All financial transactions use escrow mechanism
- Only authorized veterinarians can issue certificates
- Transporter registration requires validation
- Welfare violations trigger automatic alerts
- Time-locked auction periods prevent manipulation
- Multi-signature support for high-value transactions

## Compliance & Standards

This platform adheres to:
- USDA animal transport regulations
- State-specific livestock sale requirements
- Veterinary health certificate standards
- Animal welfare act provisions
- Food safety modernization act guidelines

## Roadmap

### Phase 1 (Current)
- ✅ Core auction functionality
- ✅ Health certificate verification
- ✅ Basic transportation coordination
- ✅ Welfare compliance tracking

### Phase 2 (Planned)
- [ ] Mobile application integration
- [ ] Real-time video auction streaming
- [ ] AI-powered health assessment
- [ ] Insurance integration
- [ ] Multi-chain support

### Phase 3 (Future)
- [ ] DAO governance implementation
- [ ] Stablecoin payment options
- [ ] International shipping coordination
- [ ] Carbon footprint tracking
- [ ] Breeding history NFTs

## Contributing

We welcome contributions! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Testing

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/livestock-auction-coordinator_test.ts

# Check contract syntax
clarinet check
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact: kingsleyjohny34@gmail.com
- Documentation: [Link to docs]

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarity language documentation and community
- Agricultural industry experts for domain guidance
- Animal welfare organizations for compliance standards

## Disclaimer

This platform facilitates livestock auctions but does not replace professional veterinary services or legal compliance requirements. Users are responsible for adhering to all local, state, and federal regulations governing livestock sales and transportation.

---

**Built with ❤️ for the agricultural community**
