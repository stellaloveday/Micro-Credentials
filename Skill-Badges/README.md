# Decentralized Micro-Credential Platform

A blockchain-based smart contract system for issuing, verifying, and managing micro-credentials for skills and competencies on the Stacks network.

## Overview

This smart contract provides a decentralized platform for managing micro-credentials, allowing authorized issuers to create verifiable digital certificates for various skills and competencies. The system ensures transparency, immutability, and trust in the credentialing process while maintaining proper access controls and validation mechanisms.

## Features

### Core Functionality
- **Credential Issuance**: Authorized issuers can create micro-credentials for recipients
- **Verification System**: Public verification of credential validity and authenticity
- **Issuer Management**: Registration and management of authorized credential issuers
- **Lifecycle Management**: Support for credential expiration and revocation
- **Revenue Tracking**: Built-in platform fee system with revenue analytics

### Security Features
- Comprehensive error handling with specific error codes
- Authorization checks for sensitive operations
- Input validation for all credential data
- Status tracking (Active, Expired, Revoked)
- Owner-only administrative functions

## Contract Structure

### Data Maps
- `credentials`: Stores comprehensive credential information
- `authorized-issuers`: Registry of authorized credential issuers
- `user-credentials`: Links credentials to their owners

### Key Constants
- `PLATFORM-FEE`: 1,000,000 microSTX fee for credential issuance
- `STATUS-ACTIVE`: Active credential status (1)
- `STATUS-EXPIRED`: Expired credential status (2)
- `STATUS-REVOKED`: Revoked credential status (3)

## Public Functions

### Issuer Management

#### `register-issuer`
Registers a new credential issuer on the platform.

**Parameters:**
- `name` (string-ascii 100): Name of the issuer organization

**Returns:** 
- `(ok bool)` on success
- Error codes: `ERR-ISSUER-ALREADY-REGISTERED`, `ERR-INVALID-CREDENTIAL-DATA`

#### `deactivate-issuer` (Admin Only)
Deactivates an existing issuer account.

**Parameters:**
- `issuer` (principal): Principal of the issuer to deactivate

**Access:** Contract owner only

### Credential Operations

#### `issue-credential`
Issues a new micro-credential to a recipient.

**Parameters:**
- `recipient` (principal): Credential recipient's principal
- `skill-name` (string-ascii 100): Name of the skill being certified
- `skill-category` (string-ascii 50): Category classification of the skill
- `competency-level` (uint): Competency level (1-5 scale)
- `duration-days` (uint): Validity period in days (1-3650)
- `metadata-hash` (string-ascii 64): Hash of additional credential metadata

**Requirements:**
- Caller must be a registered and active issuer
- Platform fee must be paid (1,000,000 microSTX)
- All input parameters must be valid

**Returns:** 
- `(ok uint)` with credential ID on success
- Various error codes for validation failures

#### `verify-credential`
Verifies a credential's validity and increments verification counter.

**Parameters:**
- `credential-id` (uint): ID of the credential to verify

**Returns:** 
- `(ok tuple)` with credential details if valid
- Error codes for invalid, expired, or revoked credentials

#### `revoke-credential`
Revokes an active credential.

**Parameters:**
- `credential-id` (uint): ID of the credential to revoke

**Access:** Original issuer or contract owner only

### Administrative Functions

#### `update-issuer-reputation` (Admin Only)
Updates an issuer's reputation score.

**Parameters:**
- `issuer` (principal): Issuer's principal
- `new-score` (uint): New reputation score (0-1000)

**Access:** Contract owner only

## Read-Only Functions

### `get-credential`
Retrieves complete credential information.

**Parameters:**
- `credential-id` (uint): Credential ID

**Returns:** Full credential data tuple or none

### `owns-credential`
Checks if a user owns a specific credential.

**Parameters:**
- `user` (principal): User's principal
- `credential-id` (uint): Credential ID

**Returns:** Boolean indicating ownership

### `get-issuer-info`
Retrieves issuer information and statistics.

**Parameters:**
- `issuer` (principal): Issuer's principal

**Returns:** Issuer data tuple or none

### `check-credential-validity`
Checks credential validity without incrementing verification counter.

**Parameters:**
- `credential-id` (uint): Credential ID

**Returns:** Boolean indicating validity

### `get-credential-count`
Returns the total number of credentials issued.

### `get-platform-revenue`
Returns total platform revenue collected.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-UNAUTHORIZED-ACCESS | Unauthorized access to protected function |
| 101 | ERR-CREDENTIAL-NOT-FOUND | Requested credential does not exist |
| 102 | ERR-CREDENTIAL-ALREADY-EXISTS | Credential already exists |
| 103 | ERR-INVALID-CREDENTIAL-DATA | Invalid credential data provided |
| 104 | ERR-CREDENTIAL-EXPIRED | Credential has expired |
| 105 | ERR-ISSUER-NOT-AUTHORIZED | Issuer is not authorized |
| 106 | ERR-CREDENTIAL-REVOKED | Credential has been revoked |
| 107 | ERR-INVALID-DURATION | Invalid duration specified |
| 108 | ERR-INSUFFICIENT-PAYMENT | Insufficient payment for operation |
| 109 | ERR-ISSUER-ALREADY-REGISTERED | Issuer already registered |
| 110 | ERR-ISSUER-NOT-REGISTERED | Issuer not registered |

## Usage Examples

### Registering as an Issuer
```clarity
(contract-call? .micro-credentials register-issuer "Tech University")
```

### Issuing a Credential
```clarity
(contract-call? .micro-credentials issue-credential
  'SP1ABCDEFGHIJKLMNOPQRSTUVWXYZ123456789
  "JavaScript Programming"
  "Web Development"
  u3
  u365
  "abc123def456hash789")
```

### Verifying a Credential
```clarity
(contract-call? .micro-credentials verify-credential u1)
```

### Checking Credential Validity
```clarity
(contract-call? .micro-credentials check-credential-validity u1)
```

## Platform Economics

- **Issuance Fee**: 1,000,000 microSTX per credential
- **Revenue Model**: Platform fees collected from credential issuance
- **Free Operations**: Verification and read operations are free

## Security Considerations

- All sensitive operations require proper authorization
- Credential data is validated before storage
- Time-based checks prevent usage of expired credentials
- Revocation mechanism allows for credential invalidation
- Reputation system helps maintain issuer quality

## Development and Deployment

### Prerequisites
- Stacks blockchain development environment
- Clarity smart contract knowledge
- STX tokens for deployment and testing

### Testing
Ensure comprehensive testing of:
- Issuer registration and management
- Credential issuance with various parameters
- Verification workflows
- Error handling scenarios
- Administrative functions

### Deployment Considerations
- Set appropriate platform fees based on network economics
- Ensure contract owner account security
- Consider upgradeability patterns for future enhancements