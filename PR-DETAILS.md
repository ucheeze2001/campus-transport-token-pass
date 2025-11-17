## Overview

This PR introduces the core smart contracts for the Campus Transport Token Pass system, a blockchain-based solution for managing transportation credits on campus.

## Changes

### New Contracts

**ride-credit-mint.clar** (249 lines)
- Complete token lifecycle management system
- Minting functionality with authorization controls
- Credit purchase mechanism with STX payment integration
- Transfer system with complete audit trail
- Burn capability for deflationary mechanics
- Purchase history tracking per user
- 10 public functions, 10 read-only functions, 3 private helpers

**ride-validation.clar** (336 lines)
- Ride validation with credit deduction
- Multi-route pricing support with configurable costs
- Anti-double-spend protection through ride tracking
- Validator registration and management system
- Daily usage statistics per user
- Complete ride history logs
- 8 public functions, 11 read-only functions, 4 private helpers

## Features Implemented

### Credit Management
- Administrator-controlled minting
- User credit purchases with STX
- Peer-to-peer credit transfers
- Balance tracking and queries
- Credit burning mechanism

### Ride Validation
- Secure ride validation by authorized validators
- Route-based pricing tiers
- Duplicate ride prevention
- Real-time balance verification
- Comprehensive audit trails

### Security
- Role-based access control (admin, minters, validators)
- Balance verification before deductions
- Initialization guards to prevent double-init
- Authorization checks on all admin functions
- Immutable transaction records

### Data Tracking
- Per-user purchase history
- Complete transfer records
- Daily ride statistics
- Total supply monitoring
- Per-validator performance metrics

## Technical Details

- **Language**: Clarity
- **Lines of Code**: 585 total
- **Error Handling**: 13 unique error codes
- **Data Maps**: 13 maps across both contracts
- **Dependencies**: None (no cross-contract calls or traits)

## Testing

All contracts pass `clarinet check` with proper syntax validation.

## Next Steps

- Add comprehensive unit tests
- Deploy to testnet for integration testing
- Implement frontend integration
- Add multi-signature admin controls
- Consider adding subscription-based passes
