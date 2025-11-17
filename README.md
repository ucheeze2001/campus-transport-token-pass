# Campus Transport Token Pass

A blockchain-based transportation pass system for students and staff using tokenized ride credits built on the Stacks blockchain with Clarity smart contracts.

## Overview

The Campus Transport Token Pass system revolutionizes campus transportation management by implementing a decentralized, transparent, and efficient token-based system. Students and staff can purchase, manage, and use ride credits for various campus transportation services including buses, shuttles, and other mobility options.

## Features

### Ride Credit Management
- **Minting System**: Authorized administrators can mint transportation tokens for distribution
- **Credit Purchase**: Students and staff can purchase ride credits using STX
- **Balance Tracking**: Real-time tracking of available ride credits per user
- **Transfer Capability**: Users can transfer credits between accounts

### Ride Validation
- **Usage Validation**: Secure validation of ride usage at entry points
- **Automatic Deduction**: Credits are automatically deducted upon successful ride validation
- **Anti-Double-Spend**: Built-in protection against duplicate ride validation
- **Audit Trail**: Complete transaction history for transparency and accountability

## Smart Contracts

### 1. ride-credit-mint
Manages the minting and distribution of transportation tokens:
- Mints new ride credits
- Manages credit balances
- Handles credit transfers
- Controls supply and distribution

### 2. ride-validation
Validates ride usage and manages credit deduction:
- Validates ride requests
- Deducts credits from user balances
- Prevents fraudulent usage
- Maintains ride history logs

## Use Cases

- **Daily Commutes**: Students use credits for daily bus/shuttle rides
- **Flexible Pricing**: Different credit costs for different routes or services
- **Budget Management**: Students can monitor and manage transportation expenses
- **Institutional Control**: Universities maintain oversight while providing autonomy
- **Sustainability Tracking**: Monitor transportation usage patterns for environmental planning

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Network**: Deployable to Testnet/Mainnet

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Stacks wallet

### Installation

```bash
# Clone the repository
git clone https://github.com/ucheeze2001/campus-transport-token-pass.git

# Navigate to project directory
cd campus-transport-token-pass

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test
```

## Contract Architecture

```
campus-transport-token-pass/
├── contracts/
│   ├── ride-credit-mint.clar
│   └── ride-validation.clar
├── tests/
│   ├── ride-credit-mint.test.ts
│   └── ride-validation.test.ts
└── settings/
    ├── Devnet.toml
    ├── Testnet.toml
    └── Mainnet.toml
```

## Security Considerations

- **Access Control**: Only authorized administrators can mint credits
- **Balance Verification**: All transactions verify sufficient balance
- **Validation Security**: Ride validation requires proper authentication
- **No Reentrancy**: Contracts are designed to prevent reentrancy attacks
- **Immutable Records**: All transactions are permanently recorded on-chain

## Roadmap

- [x] Core minting functionality
- [x] Basic validation system
- [ ] Multi-route pricing tiers
- [ ] Subscription-based passes
- [ ] Mobile app integration
- [ ] Real-time analytics dashboard
- [ ] Integration with campus ID systems

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License

## Contact

For questions or support, please open an issue in the GitHub repository.

## Acknowledgments

Built with Clarity and Clarinet for the Stacks blockchain ecosystem.
