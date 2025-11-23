# ReserveProof - Bitcoin Reserves Attestation System

## Overview

ReserveProof is a transparent, immutable smart contract built on the Stacks blockchain that enables central banks, sovereign wealth funds, and other authorized financial institutions to publicly attest to their Bitcoin reserves. The system provides a verifiable proof-of-reserves mechanism with comprehensive auditing capabilities.

## Features

### Core Functionality

- **Reserve Attestation**: Authorized entities can submit cryptographic proofs of their Bitcoin holdings
- **Immutable Record**: All attestations are permanently stored on the blockchain
- **Public Verification**: Anyone can verify current and historical reserve data
- **Global Tracking**: Aggregate statistics for total Bitcoin reserves across all entities

### Advanced Features

1. **Independent Auditor System**
   - Third-party auditors can verify attestations
   - Reputation scoring for auditors
   - Complete audit trail with cryptographic report hashes

2. **Historical Snapshots**
   - Automatic tracking of all reserve changes
   - Percentage change calculations
   - Full historical data accessible for each entity

3. **Alert System**
   - Automatic alerts for significant reserve changes
   - Configurable threshold (default: 10% change)
   - Alert acknowledgment workflow

4. **Delegation Management**
   - Entities can delegate attestation authority
   - Configurable permission levels
   - Easy revocation of delegation rights

5. **Rate Limiting**
   - Cooldown period between attestations (default: 144 blocks, approximately 24 hours)
   - Prevents spam and ensures data quality

## Architecture

### Data Structures

#### Authorized Entities
```clarity
{
  name: string-ascii 100,
  entity-type: string-ascii 50,
  country: string-ascii 50,
  active: bool,
  verification-level: uint,
  joined-at: uint
}
```

#### Reserve Attestations
```clarity
{
  entity: principal,
  btc-amount: uint,
  btc-address: string-ascii 64,
  proof-hash: buff 32,
  timestamp: uint,
  block-height: uint,
  verified: bool,
  auditor: optional principal,
  notes: string-ascii 256
}
```

#### Auditors
```clarity
{
  auditor-id: uint,
  name: string-ascii 100,
  active: bool,
  audits-completed: uint,
  reputation-score: uint
}
```

## Usage Guide

### For Contract Owner

#### Add Authorized Entity
```clarity
(contract-call? .reserve-proof add-authorized-entity
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "Federal Reserve Bank"
  "Central Bank"
  "United States"
  u5)
```

#### Add Auditor
```clarity
(contract-call? .reserve-proof add-auditor
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
  "PwC Blockchain Audit")
```

#### Update Alert Threshold
```clarity
(contract-call? .reserve-proof set-alert-threshold u15)
```

#### Set Attestation Interval
```clarity
(contract-call? .reserve-proof set-attestation-interval u288)
```

### For Authorized Entities

#### Submit Reserve Attestation
```clarity
(contract-call? .reserve-proof attest-reserves
  u100000000  ;; BTC amount in satoshis
  "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  "Q3 2024 Reserve Attestation")
```

#### Delegate Attestation Authority
```clarity
(contract-call? .reserve-proof delegate-attestor
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
  u1)
```

#### Revoke Delegation
```clarity
(contract-call? .reserve-proof revoke-delegation
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

### For Auditors

#### Verify Attestation
```clarity
(contract-call? .reserve-proof verify-attestation
  u1  ;; attestation-id
  true  ;; verified status
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890)
```

### Public Read Functions

#### Get Entity Information
```clarity
(contract-call? .reserve-proof get-entity-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Current Reserves
```clarity
(contract-call? .reserve-proof get-current-reserves 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Specific Attestation
```clarity
(contract-call? .reserve-proof get-attestation u1)
```

#### Get Global Reserve Total
```clarity
(contract-call? .reserve-proof get-global-reserves)
```

#### Get Historical Snapshot
```clarity
(contract-call? .reserve-proof get-entity-snapshot
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u5)
```

#### Get Alert Details
```clarity
(contract-call? .reserve-proof get-alert u1)
```

## Error Codes

- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Invalid amount (must be greater than 0)
- `u103`: Entity not found
- `u104`: Auditor not found
- `u105`: Invalid rating (must be 0-100)
- `u106`: Already verified
- `u107`: Cooldown period active
- `u108`: Invalid threshold (must be 0-100)

## Security Considerations

### Access Control
- Only the contract owner can add/remove entities and auditors
- Only authorized entities can submit attestations
- Only registered auditors can verify attestations
- Delegation system provides controlled sub-authority

### Data Integrity
- All attestations are immutable once recorded
- Cryptographic proof hashes ensure data authenticity
- Audit trails provide complete verification history

### Rate Limiting
- Cooldown period prevents attestation spam
- Configurable intervals allow flexibility

### Alert System
- Automatic detection of significant reserve changes
- Helps identify potential issues or discrepancies

## Deployment

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX tokens

### Steps

1. Clone the repository
```bash
git clone <repository-url>
cd reserve-proof
```

2. Run tests
```bash
clarinet test
```

3. Check contract syntax
```bash
clarinet check
```

4. Deploy to testnet
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

5. Deploy to mainnet
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Testing

The contract includes comprehensive test coverage for:
- Entity management
- Attestation submission
- Auditor verification
- Delegation system
- Alert generation
- Historical snapshots

Run tests with:
```bash
npm install
npm test
```

## Use Cases

### Central Banks
- Transparent proof of Bitcoin reserves
- Public verification of holdings
- Historical tracking for regulatory compliance

### Sovereign Wealth Funds
- Portfolio transparency
- Stakeholder confidence
- Audit trail for governance

### Financial Institutions
- Reserve backing verification
- Customer trust building
- Regulatory reporting

## Roadmap

Future enhancements may include:
- Multi-signature attestation requirements
- Integration with Bitcoin proof-of-reserves protocols
- Advanced analytics dashboard
- Cross-chain verification
- Automated compliance reporting

## License

This smart contract is provided as-is for public use. Please review and audit thoroughly before deployment in production environments.

## Support

For issues, questions, or contributions, please open an issue in the repository or contact the development team.

## Disclaimer

This smart contract is provided for transparency and attestation purposes only. It does not constitute financial advice, and users should conduct their own due diligence. The contract owner and developers are not responsible for any losses or damages resulting from the use of this system.