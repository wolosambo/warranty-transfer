A blockchain-based solution for managing transferable warranties on second-hand goods, enabling seamless ownership changes and claim verification.

## Overview

This smart contract system allows manufacturers, retailers, and consumers to register, transfer, and manage warranties for used products. When a product changes hands, the warranty automatically transfers to the new owner, maintaining full verifiable history on-chain.

## Core Functionality

### Warranty Registration
- Manufacturers and authorized dealers can register warranties for products
- Each warranty includes product details, duration, coverage terms, and unique identifiers
- Supports multiple warranty types (manufacturer, extended, third-party)

### Ownership Transfer
- Current warranty holders can transfer warranties to new owners
- Transfer requires verification from both parties
- Full ownership history maintained on-chain
- Automatic validation of warranty status before transfer

### Claim Management
- Warranty holders can file claims against active warranties
- Claims include description, requested resolution, and supporting data
- Administrators can approve or reject claims with reasoning
- Resolution tracking for transparency

### Warranty Validation
- Real-time warranty status checks (active, expired, voided)
- Verification of claim eligibility
- Product authenticity validation through serial numbers

## Technical Architecture

### Data Structures

**Warranties**: Maps unique warranty IDs to warranty details including product information, coverage period, current owner, and status.

**Claims**: Tracks all warranty claims with timestamps, descriptions, status, and resolutions.

**Product Registry**: Links serial numbers to warranty IDs for authenticity verification.

**Transfer History**: Records complete ownership chain for audit purposes.

### Access Control

- **Contract Owner**: Can void warranties and manage administrators
- **Administrators**: Can register warranties and process claims
- **Warranty Holders**: Can transfer warranties and file claims
- **Public**: Can verify warranty status and view basic product information

## Usage

### For Manufacturers/Dealers

1. Register as administrator
2. Register new warranties with product details
3. Monitor claim activity
4. Process warranty claims

### For Consumers

1. Verify warranty exists for purchased product
2. Accept transferred warranty from seller
3. File claims when needed
4. Transfer warranty when selling product

### For Buyers of Used Goods

1. Request warranty transfer from seller
2. Verify warranty status before purchase
3. Confirm warranty coverage terms
4. Maintain warranty through ownership

## Contract Functions

### Administrative
- `register-warranty`: Create new warranty entry
- `add-administrator`: Grant admin privileges
- `remove-administrator`: Revoke admin privileges
- `void-warranty`: Invalidate warranty

### Warranty Management
- `transfer-warranty`: Initiate ownership transfer
- `accept-warranty-transfer`: Complete ownership transfer
- `extend-warranty`: Add time to existing warranty
- `update-warranty-status`: Modify warranty state

### Claims
- `file-claim`: Submit warranty claim
- `process-claim`: Approve or reject claim
- `update-claim-status`: Modify claim state

### Verification
- `get-warranty-info`: Retrieve warranty details
- `get-warranty-by-serial`: Look up warranty by product serial
- `check-warranty-status`: Validate if warranty is active
- `get-claim-info`: View claim details
- `get-transfer-history`: View ownership chain

## Security Features

- Principal-based authentication
- Role-based access control
- Transfer verification requirements
- Immutable audit trail
- Warranty expiration enforcement
- Administrator management by contract owner

## Benefits

**For Sellers**: Increase resale value by including transferable warranty

**For Buyers**: Purchase used goods with confidence knowing warranty coverage continues

**For Manufacturers**: Track product lifecycle and maintain customer relationships

**For Market**: Increase liquidity in second-hand markets through warranty transferability

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to devnet
clarinet integrate
```

## Project Structure

```
warranty-transfer/
├── contracts/
│   └── warranty-registry.clar
├── tests/
├── settings/
├── Clarinet.toml
└── package.json
```

## License

MIT
