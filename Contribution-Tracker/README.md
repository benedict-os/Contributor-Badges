# Badge Issuance Smart Contract

A Clarity smart contract for tracking contributions and issuing tiered badge NFTs on the Stacks blockchain.

## Overview

This contract implements a contribution tracking and badge issuance system where users earn badges based on their contribution levels. Badges are issued as NFTs with different tiers based on contribution thresholds.

## Features

- Contribution tracking for multiple users
- Tiered badge system with five levels
- Badge issuance as NFTs with metadata
- Self-service badge claiming
- Authorized issuer management
- Contribution history tracking
- Badge type management

## Badge Tiers

The contract defines five badge tiers based on contribution thresholds:

- Bronze: 10+ contributions
- Silver: 50+ contributions
- Gold: 100+ contributions
- Platinum: 250+ contributions
- Diamond: 500+ contributions

## Data Structures

### Contributors Map
Tracks user contribution data:
- total-contributions: Total contribution count
- last-contribution-block: Block height of last contribution
- active: User active status

### Badges Map
Stores badge information:
- owner: Badge owner principal
- badge-type: Badge category identifier
- tier: Calculated tier level (0-5)
- issued-at-block: Block height when issued
- contribution-count: Contributions at time of issuance
- metadata-uri: URI to badge metadata

### User Badges Map
Links users to their claimed badges:
- badge-id: Unique badge identifier
- claimed: Claim status

### Badge Types Map
Defines badge categories:
- active: Whether badge type is currently active
- total-issued: Number of badges issued for this type
- min-contributions: Minimum contributions required

### Contribution History Map
Records individual contribution events:
- amount: Contribution amount
- timestamp: Block height of contribution
- contribution-type: Type/category of contribution

## Public Functions

### initialize-badge-type
Creates a new badge type with minimum contribution requirement.

Parameters:
- badge-type: ASCII string identifier (max 20 chars)
- min-contributions: Minimum contributions required

Returns: OK on success

Restrictions: Contract owner only

### record-contribution
Records a contribution for a user.

Parameters:
- user: Principal address of contributor
- amount: Contribution amount
- contribution-type: Type description (max 50 chars)

Returns: New total contribution count

Restrictions: Authorized issuers only

### issue-badge
Issues a badge to a recipient.

Parameters:
- recipient: Principal address to receive badge
- badge-type: Type of badge to issue
- metadata-uri: URI to badge metadata (max 256 chars)

Returns: New badge ID

Restrictions: Authorized issuers only

Requirements:
- Recipient must have sufficient contributions
- Badge type must be active
- User must not have already claimed this badge type

### claim-badge
Allows users to self-claim eligible badges.

Parameters:
- badge-type: Type of badge to claim
- metadata-uri: URI to badge metadata

Returns: New badge ID

Requirements:
- User must have sufficient contributions
- Badge type must be active
- User must not have already claimed this badge type

### add-authorized-issuer
Grants badge issuance authorization to a principal.

Parameters:
- issuer: Principal to authorize

Returns: OK on success

Restrictions: Contract owner only

### remove-authorized-issuer
Revokes badge issuance authorization.

Parameters:
- issuer: Principal to deauthorize

Returns: OK on success

Restrictions: Contract owner only

### deactivate-badge-type
Disables a badge type from being issued.

Parameters:
- badge-type: Badge type to deactivate

Returns: OK on success

Restrictions: Contract owner only

### update-badge-metadata
Updates the metadata URI for an owned badge.

Parameters:
- badge-id: ID of badge to update
- new-metadata-uri: New metadata URI

Returns: OK on success

Restrictions: Badge owner only

### deactivate-contributor
Disables a contributor account.

Parameters:
- user: Principal to deactivate

Returns: OK on success

Restrictions: Contract owner only

### reactivate-contributor
Re-enables a contributor account.

Parameters:
- user: Principal to reactivate

Returns: OK on success

Restrictions: Contract owner only

## Read-Only Functions

### get-contributor-info
Retrieves contributor data for a user.

Parameters:
- user: Principal address

Returns: Contributor data structure

### get-badge-info
Retrieves badge information by ID.

Parameters:
- badge-id: Badge identifier

Returns: Badge data structure or none

### get-user-badge
Retrieves user's badge for a specific type.

Parameters:
- user: Principal address
- badge-type: Badge type identifier

Returns: User badge data or none

### get-badge-type-info
Retrieves badge type configuration.

Parameters:
- badge-type: Badge type identifier

Returns: Badge type data or none

### get-total-contributions
Returns total contributions across all users.

Returns: Total contribution count

### get-total-badges-issued
Returns total number of badges issued.

Returns: Total badge count

### calculate-tier
Calculates tier level for a contribution count.

Parameters:
- contributions: Contribution count

Returns: Tier level (0-5)

### is-authorized-issuer
Checks if a principal is authorized to issue badges.

Parameters:
- user: Principal to check

Returns: Boolean authorization status

### get-contribution-history
Retrieves a specific contribution record.

Parameters:
- user: Principal address
- index: Contribution index

Returns: Contribution record or none

### get-user-contribution-count
Returns the number of contribution records for a user.

Parameters:
- user: Principal address

Returns: Count of contribution records

### can-claim-badge
Checks if a user is eligible to claim a badge type.

Parameters:
- user: Principal address
- badge-type: Badge type identifier

Returns: Boolean eligibility status

## Error Codes

- u100: ERR-NOT-AUTHORIZED - Caller lacks required authorization
- u101: ERR-BADGE-NOT-FOUND - Badge ID does not exist
- u102: ERR-ALREADY-CLAIMED - User has already claimed this badge type
- u103: ERR-INSUFFICIENT-CONTRIBUTIONS - User lacks required contributions
- u104: ERR-INVALID-BADGE-TYPE - Badge type does not exist or is inactive
- u105: ERR-BADGE-ALREADY-EXISTS - Badge type already initialized
- u106: ERR-INVALID-AMOUNT - Amount must be greater than zero
- u107: ERR-USER-NOT-FOUND - User has no contribution record
- u108: ERR-INVALID-TIER - Tier value out of valid range
- u109: ERR-INVALID-PRINCIPAL - Invalid or restricted principal address
- u110: ERR-INVALID-STRING - String is empty or invalid
- u111: ERR-ISSUER-NOT-FOUND - Issuer not in authorized list