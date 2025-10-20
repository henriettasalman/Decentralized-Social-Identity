# Decentralized Social Identity Smart Contract

A robust Clarity smart contract for managing decentralized social identities on the Stacks blockchain. This contract enables users to create verified digital identities, build social connections, and establish reputation through community endorsements.

## Features

### 🆔 Identity Management
- **Register Unique Identities**: Create a profile with a unique username and bio
- **Update Profiles**: Modify bio and personal information anytime
- **Rich Metadata**: Add avatar URLs, website links, and location information
- **Username Registry**: Ensures username uniqueness across the platform

### ✅ Verification System
- **Request Verification**: Users can apply for verified status by paying a fee
- **Admin Approval**: Contract owner reviews and approves/rejects verification requests
- **Verification Status Tracking**: View pending, approved, or rejected requests
- **Fee-Based Model**: Configurable verification fee (default: 1 STX)

### 👥 Social Connections
- **Follow/Unfollow**: Build your social network by following other users
- **Connection Tracking**: Automatic follower and following count updates
- **Connection History**: Timestamps for all social connections
- **Active Status**: Track active vs inactive connections

### ⭐ Reputation System
- **Peer Endorsements**: Verified users can endorse others with weighted scores (1-5)
- **Cumulative Reputation**: Build reputation through community endorsements
- **Revoke Endorsements**: Remove previously given endorsements
- **Verification Requirement**: Only verified users can endorse others

### 🛡️ Security Features
- **Input Validation**: All user inputs validated for length and format
- **Authorization Checks**: Owner-only functions for admin operations
- **Duplicate Prevention**: Prevents duplicate usernames and identities
- **Error Handling**: Comprehensive error codes for all failure scenarios

## Contract Functions

### Read-Only Functions

```clarity
(get-identity (user principal))
```
Returns complete identity information for a user.

```clarity
(get-username-owner (username string-ascii))
```
Returns the principal associated with a username.

```clarity
(is-verified (user principal))
```
Checks if a user has verified status.

```clarity
(get-reputation (user principal))
```
Returns the reputation score of a user.

```clarity
(is-following (follower principal) (following principal))
```
Checks if a follower-following relationship exists.

```clarity
(get-metadata (user principal))
```
Returns avatar, website, and location metadata.

```clarity
(get-total-identities)
```
Returns the total number of registered identities.

```clarity
(get-verification-fee)
```
Returns the current verification fee in microSTX.

### Public Functions

#### Identity Operations

```clarity
(register-identity (username string-ascii) (bio string-utf8))
```
Register a new identity with a unique username and bio.

```clarity
(update-profile (bio string-utf8))
```
Update your profile bio.

```clarity
(update-metadata (avatar string-utf8) (website string-utf8) (location string-utf8))
```
Update profile metadata including avatar URL, website, and location.

#### Verification

```clarity
(request-verification)
```
Submit a verification request (requires fee payment).

```clarity
(verify-identity (user principal))
```
**Admin only** - Approve a verification request.

```clarity
(reject-verification (user principal))
```
**Admin only** - Reject a verification request.

#### Social Connections

```clarity
(follow (user-to-follow principal))
```
Follow another user.

```clarity
(unfollow (user-to-unfollow principal))
```
Unfollow a previously followed user.

#### Reputation

```clarity
(endorse (user principal) (weight int))
```
Endorse a user with a weight between 1-5 (verified users only).

```clarity
(revoke-endorsement (user principal))
```
Remove a previously given endorsement.

#### Admin Functions

```clarity
(set-verification-fee (new-fee uint))
```
**Admin only** - Update the verification fee.

```clarity
(set-reputation-threshold (threshold int))
```
**Admin only** - Set minimum reputation threshold.

```clarity
(remove-identity (user principal))
```
**Admin only** - Remove a user's identity from the system.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-found` | Identity or resource not found |
| u102 | `err-already-exists` | Identity or username already exists |
| u103 | `err-unauthorized` | User not authorized for this action |
| u104 | `err-invalid-input` | Input validation failed |
| u105 | `err-not-verified` | User must be verified for this action |
| u106 | `err-insufficient-reputation` | User lacks required reputation |

## Data Structures

### Identity
```clarity
{
  username: (string-ascii 50),
  bio: (string-utf8 500),
  created-at: uint,
  verified: bool,
  reputation: int,
  followers: uint,
  following: uint
}
```

### Identity Metadata
```clarity
{
  avatar-url: (string-utf8 256),
  website: (string-utf8 256),
  location: (string-utf8 100)
}
```

### Social Connection
```clarity
{
  connected-at: uint,
  active: bool
}
```

### Endorsement
```clarity
{
  timestamp: uint,
  weight: int
}
```

## Usage Example

```clarity
;; Register a new identity
(contract-call? .social-identity register-identity "alice" u"Blockchain enthusiast")

;; Update metadata
(contract-call? .social-identity update-metadata 
  u"https://example.com/avatar.jpg" 
  u"https://alice.com" 
  u"New York, USA")

;; Follow another user
(contract-call? .social-identity follow 'SP2ABC...)

;; Request verification
(contract-call? .social-identity request-verification)

;; Endorse a user (after being verified)
(contract-call? .social-identity endorse 'SP2ABC... 5)
```

## Deployment

1. Deploy the contract to Stacks blockchain
2. The deploying address becomes the contract owner
3. Configure verification fee using `set-verification-fee`
4. Set reputation threshold using `set-reputation-threshold`

## Security Considerations

- All user inputs are validated before processing
- Only verified users can endorse others
- Admin functions are restricted to contract owner
- Username uniqueness is enforced
- STX transfer for verification fee is atomic
