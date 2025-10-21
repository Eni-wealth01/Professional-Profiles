# Decentralized Workforce Registry

## Overview

The Decentralized Workforce Registry is a blockchain-based smart contract system for managing verified professional profiles with decentralized reputation tracking. Built on the Stacks blockchain using Clarity, this contract enables trustless verification of skills, roles, and work history for freelance and remote workers.

## Features

- Decentralized professional profile registration and management
- Role-based credential verification system
- Reputation scoring with transparent modification history
- Authorized credential issuer management
- Professional role validation registry
- Immutable audit trail for all profile and credential changes
- Administrative controls for system governance

## Contract Architecture

### Data Structures

#### Core Maps

**workforce-member-profiles**
- Stores comprehensive profile information for each registered member
- Indexed by profile identifier
- Contains: wallet address, metadata location, registration and modification timestamps, activity status, trust score, and assignment statistics

**wallet-to-profile-mapping**
- Enables reverse lookup from wallet address to profile identifier
- Prevents duplicate profile creation

**professional-credential-records**
- Tracks verified credentials for specific professional roles
- Indexed by wallet address and role name
- Includes: verification status, issuer information, issuance timestamp, and metadata URI

**trust-score-modification-log**
- Maintains complete history of reputation score changes
- Indexed by wallet address and sequence ID
- Records: score delta, justification, author, and block height

**credential-issuer-registry**
- Manages authorized entities that can issue credentials
- Stores authorization status and permitted role list

**recognized-professional-roles**
- Registry of valid professional roles in the system
- Controls which roles can be verified

### State Variables

- `profile-identifier-counter`: Tracks the next available profile ID
- `registry-operations-paused`: Emergency pause mechanism
- `contract-administrator`: Immutable administrator address (set to deployer)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| u101 | ERR-PROFILE-NOT-FOUND | Profile does not exist |
| u102 | ERR-PROFILE-ALREADY-REGISTERED | Wallet already has a profile |
| u103 | ERR-INVALID-PROFESSIONAL-ROLE | Role is not recognized |
| u104 | ERR-INVALID-METADATA-FORMAT | Invalid metadata format |
| u105 | ERR-INVALID-INPUT | Invalid input parameter |
| u106 | ERR-EMPTY-FIELD | Required field is empty |

## Functions

### Read-Only Functions

**fetch-profile-by-identifier**
```clarity
(fetch-profile-by-identifier (profile-id uint))
```
Retrieves a profile by its unique identifier.

**fetch-profile-identifier-for-wallet**
```clarity
(fetch-profile-identifier-for-wallet (member-address principal))
```
Returns the profile ID associated with a wallet address.

**fetch-complete-profile-by-wallet**
```clarity
(fetch-complete-profile-by-wallet (member-address principal))
```
Retrieves complete profile information using wallet address.

**fetch-member-trust-score**
```clarity
(fetch-member-trust-score (member-address principal))
```
Returns the trust score for a specific member.

**check-role-credential-status**
```clarity
(check-role-credential-status (member-address principal) (role-to-check (string-ascii 50)))
```
Checks if a member has a verified credential for a specific role.

**fetch-credential-details**
```clarity
(fetch-credential-details (member-address principal) (role-to-check (string-ascii 50)))
```
Returns detailed credential information for a member and role.

**validate-professional-role**
```clarity
(validate-professional-role (role-to-validate (string-ascii 50)))
```
Checks if a professional role is recognized by the system.

**check-issuer-authorization-status**
```clarity
(check-issuer-authorization-status (issuer-address principal))
```
Verifies if an address is an authorized credential issuer.

### Public Functions

#### Member Operations

**create-workforce-profile**
```clarity
(create-workforce-profile (metadata-location (string-ascii 256)))
```
Creates a new workforce member profile. Each wallet can only create one profile. Initial trust score is set to 100.

**modify-profile-metadata**
```clarity
(modify-profile-metadata (profile-id uint) (updated-metadata-location (string-ascii 256)))
```
Updates the metadata location for an existing profile. Only the profile owner can modify their profile.

#### Credential Management

**issue-professional-credential**
```clarity
(issue-professional-credential (recipient-address principal) (credential-role (string-ascii 50)) (credential-metadata (string-ascii 256)))
```
Issues a verified credential to a member. Caller must be either the contract administrator or an authorized issuer. The role must be recognized and the recipient must have an active profile.

**adjust-member-trust-score**
```clarity
(adjust-member-trust-score (target-member-address principal) (score-adjustment int) (adjustment-reason (string-ascii 100)))
```
Adjusts a member's trust score. Caller must be administrator or authorized issuer. Negative adjustments cannot reduce score below 0. All adjustments are logged with justification.

#### Administrative Functions

**authorize-credential-issuer**
```clarity
(authorize-credential-issuer (new-issuer-address principal) (permitted-roles (list 10 (string-ascii 50))))
```
Authorizes a new credential issuer with specific role permissions. Only callable by contract administrator.

**revoke-credential-issuer-authorization**
```clarity
(revoke-credential-issuer-authorization (issuer-to-remove principal))
```
Removes authorization from a credential issuer. Only callable by contract administrator.

**register-new-professional-role**
```clarity
(register-new-professional-role (new-role-name (string-ascii 50)))
```
Adds a new professional role to the recognized roles registry. Only callable by contract administrator.

**toggle-registry-operations**
```clarity
(toggle-registry-operations (should-pause bool))
```
Enables or disables registry operations for emergency situations. Only callable by contract administrator.

**suspend-member-profile**
```clarity
(suspend-member-profile (target-member-address principal))
```
Suspends a member profile, setting its active status to false. Only callable by contract administrator.

## Pre-Initialized Professional Roles

The contract initializes with the following recognized professional roles:
- developer
- designer
- project-manager
- marketing
- content-writer
- data-analyst

Additional roles can be added by the contract administrator using `register-new-professional-role`.

## Events

The contract emits events for key operations:

- **workforce-member-registered**: Emitted when a new profile is created
- **workforce-profile-updated**: Emitted when profile metadata is modified
- **professional-credential-verified**: Emitted when a credential is issued