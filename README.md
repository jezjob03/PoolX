
## Overview

PoolX enables users to create and participate in shared investment pools, similar to index funds, where multiple investors can pool their resources together for collective investment opportunities. Each pool operates as an autonomous entity with transparent rules and profit-sharing mechanisms.

## Key Features

### Investment Pool Management
- **Create Pools**: Users can create investment pools with custom parameters
- **Join Pools**: Investors can contribute STX tokens to existing pools
- **Pool Governance**: Basic voting mechanism for pool decisions
- **Profit Distribution**: Automatic profit sharing based on contribution ratios

### Core Functionality
- **Minimum Investment Thresholds**: Pools can set minimum contribution amounts
- **Pool Caps**: Maximum pool size limits to maintain manageable pool sizes
- **Withdrawal System**: Investors can withdraw their proportional share
- **Pool Status Tracking**: Active, closed, or completed pool states
- **Fee Structure**: Platform fees and pool management fees

### Security Features
- **Admin Controls**: Pool creators have administrative privileges
- **Emergency Withdrawals**: Safety mechanism for fund recovery
- **Investment Tracking**: Complete audit trail of all transactions
- **Access Control**: Proper authorization for all critical functions

## Smart Contract Architecture

The system consists of a single main contract (`pool-x.clar`) that handles:

1. **Pool Creation and Management**
   - Pool initialization with custom parameters
   - Pool metadata and configuration storage
   - Pool lifecycle management

2. **Investment Operations**
   - User contributions and withdrawals
   - Profit calculations and distributions
   - Balance tracking and updates

3. **Governance and Administration**
   - Pool admin functions
   - Platform-wide administrative controls
   - Emergency operations

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Token Standard**: Native STX
- **Testing Framework**: Clarinet
- **Minimum Stacks Version**: 2.1

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Stacks wallet for mainnet deployment

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd PoolX

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Deployment
```bash
# Deploy to devnet
clarinet deploy --devnet

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Creating a Pool
```clarity
(contract-call? .pool-x create-pool 
  u1000000 ;; minimum investment (1 STX)
  u100000000 ;; pool cap (100 STX)
  "Tech Investment Pool")
```

### Joining a Pool
```clarity
(contract-call? .pool-x contribute-to-pool 
  u1 ;; pool id
  u5000000) ;; contribution amount (5 STX)
```

### Withdrawing from Pool
```clarity
(contract-call? .pool-x withdraw-from-pool u1) ;; pool id
```

## Pool Economics

- **Platform Fee**: 1% on all contributions
- **Pool Management Fee**: 0.5% on profits (configurable by pool creator)
- **Minimum Contribution**: Set per pool (default 1 STX)
- **Withdrawal**: Available anytime with proportional profit sharing

## Security Considerations

- All functions include proper authorization checks
- Pool funds are held in the smart contract
- Emergency withdrawal mechanisms in place
- No external dependencies to minimize attack vectors

## Development Roadmap

### Phase 1 (Current)
- [x] Basic pool creation and management
- [x] STX contributions and withdrawals
- [x] Profit distribution mechanism
- [x] Administrative controls

### Phase 2 (Future)
- [ ] Multi-token support
- [ ] Advanced governance features
- [ ] Pool performance analytics
- [ ] Integration with DeFi protocols

### Phase 3 (Future)
- [ ] Cross-chain capabilities
- [ ] Automated investment strategies
- [ ] NFT-based pool membership
- [ ] Advanced risk management tools

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests for any improvements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

This is experimental software. Use at your own risk. Always do your own research before investing.

## Contact

For questions and support, please open an issue on GitHub or contact the development team.