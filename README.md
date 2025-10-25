# SoundChain

A decentralized platform for community-driven music ranking with shared listening primitives built on the Stacks blockchain using Clarity smart contracts.

## Overview

SoundChain enables music communities to discover, rank, and share music through decentralized coordination. The platform features track submission, community voting, shared listening sessions, and a reputation system that rewards active participation.

## Features

### Track Management
- Submit music tracks with artist, title, and URI metadata
- Community-driven ranking through upvotes and downvotes
- Track listening history and analytics
- Reputation-gated submissions to maintain quality

### Voting System
- One vote per user per track (upvote or downvote)
- Transparent vote tracking on-chain
- Reputation rewards for quality submissions
- Automatic score calculation based on community votes

### Listening Sessions
- Create shared listening experiences for any track
- Host and join active listening sessions
- Track session participants on-chain
- Reputation rewards for social listening engagement

### Reputation System
- Earn reputation through platform participation
- Reputation points for:
  - Submitting tracks: 5 points
  - Receiving upvotes on submissions: 2 points per upvote
  - Joining listening sessions: 1 point
  - Hosting listening sessions: 1 point per participant
  - Recording listens: 1 point
- Minimum reputation threshold (10 points) for track submissions

## Technical Specifications

### Blockchain
- **Network**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Data Structures

#### Track
```clarity
{
  artist: (string-ascii 100),
  title: (string-ascii 100),
  uri: (string-utf8 256),
  submitter: principal,
  upvotes: uint,
  downvotes: uint,
  total-listens: uint,
  timestamp: uint
}
```

#### Listening Session
```clarity
{
  host: principal,
  track-id: uint,
  participants: (list 100 principal),
  active: bool,
  created-at: uint
}
```

#### User Reputation
```clarity
{
  reputation: uint
}
```

### Error Codes
- `u100`: Owner only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Unauthorized operation
- `u104`: Invalid input parameters
- `u105`: User already voted on track
- `u106`: Listening session not active
- `u107`: Insufficient reputation

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) - For blockchain interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SoundChain
```

2. Navigate to the contract directory:
```bash
cd SoundChain_contract
```

3. Check contract validity:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

5. Open Clarinet console for local testing:
```bash
clarinet console
```

## Usage Examples

### Submit a Track

```clarity
(contract-call? .SoundChain submit-track
  "Artist Name"
  "Track Title"
  "ipfs://QmXxxxxxxxxxxxxx")
```

Returns the track ID if successful.

### Vote on a Track

Upvote a track:
```clarity
(contract-call? .SoundChain vote-track u1 true)
```

Downvote a track:
```clarity
(contract-call? .SoundChain vote-track u1 false)
```

### Create a Listening Session

```clarity
(contract-call? .SoundChain create-listening-session u1)
```

Returns the session ID if successful.

### Join a Listening Session

```clarity
(contract-call? .SoundChain join-session u1)
```

### Record a Listen

```clarity
(contract-call? .SoundChain record-listen u1)
```

### End a Listening Session (Host Only)

```clarity
(contract-call? .SoundChain end-session u1)
```

### Query Track Information

```clarity
(contract-call? .SoundChain get-track u1)
```

### Get User Reputation

```clarity
(contract-call? .SoundChain get-user-reputation 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Get Track Score

```clarity
(contract-call? .SoundChain get-track-score u1)
```

### Check Session Participation

```clarity
(contract-call? .SoundChain is-session-participant u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### submit-track
```clarity
(define-public (submit-track (artist (string-ascii 100)) (title (string-ascii 100)) (uri (string-utf8 256))))
```
Submits a new track to the platform. Requires minimum reputation of 10 points (except for first submission). Awards 5 reputation points to submitter.

**Parameters:**
- `artist`: Artist name (max 100 ASCII characters)
- `title`: Track title (max 100 ASCII characters)
- `uri`: Track URI, e.g., IPFS hash (max 256 UTF-8 characters)

**Returns:** `(ok uint)` with track ID on success

#### vote-track
```clarity
(define-public (vote-track (track-id uint) (upvote bool)))
```
Vote on a track. Each user can only vote once per track. Upvotes award 2 reputation points to the track submitter.

**Parameters:**
- `track-id`: ID of the track to vote on
- `upvote`: true for upvote, false for downvote

**Returns:** `(ok bool)` on success

#### create-listening-session
```clarity
(define-public (create-listening-session (track-id uint)))
```
Creates a shared listening session for a track. The creator becomes the host and first participant.

**Parameters:**
- `track-id`: ID of the track for the listening session

**Returns:** `(ok uint)` with session ID on success

#### join-session
```clarity
(define-public (join-session (session-id uint)))
```
Join an active listening session. Awards 1 reputation point to both the participant and the host.

**Parameters:**
- `session-id`: ID of the session to join

**Returns:** `(ok bool)` on success

#### end-session
```clarity
(define-public (end-session (session-id uint)))
```
Ends a listening session. Only the session host can end the session.

**Parameters:**
- `session-id`: ID of the session to end

**Returns:** `(ok bool)` on success

#### record-listen
```clarity
(define-public (record-listen (track-id uint)))
```
Records a listen for a track, updating both user listen history and track total listens. Awards 1 reputation point.

**Parameters:**
- `track-id`: ID of the track listened to

**Returns:** `(ok bool)` on success

### Read-Only Functions

#### get-track
```clarity
(define-read-only (get-track (track-id uint)))
```
Retrieves complete track information.

**Returns:** Track data structure or none

#### get-user-reputation
```clarity
(define-read-only (get-user-reputation (user principal)))
```
Gets the reputation score for a user.

**Returns:** `uint` reputation score (0 if user has no reputation)

#### get-user-vote
```clarity
(define-read-only (get-user-vote (track-id uint) (user principal)))
```
Checks if and how a user voted on a track.

**Returns:** Vote data or none

#### get-session
```clarity
(define-read-only (get-session (session-id uint)))
```
Retrieves listening session details.

**Returns:** Session data structure or none

#### get-user-listen-history
```clarity
(define-read-only (get-user-listen-history (user principal) (track-id uint)))
```
Gets a user's listening history for a specific track.

**Returns:** Listen history data or none

#### get-track-score
```clarity
(define-read-only (get-track-score (track-id uint)))
```
Calculates the track score (upvotes minus downvotes).

**Returns:** `(ok int)` with score on success

#### get-total-tracks
```clarity
(define-read-only (get-total-tracks))
```
Returns the total number of tracks submitted to the platform.

**Returns:** `(ok uint)` with total track count

#### get-total-sessions
```clarity
(define-read-only (get-total-sessions))
```
Returns the total number of listening sessions created.

**Returns:** `(ok uint)` with total session count

#### is-session-participant
```clarity
(define-read-only (is-session-participant (session-id uint) (user principal)))
```
Checks if a user has joined a specific session.

**Returns:** `bool` true if user is a participant

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `SoundChain_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment and note the contract address

### Mainnet Deployment

1. Review and test thoroughly on testnet before mainnet deployment

2. Configure mainnet settings in `SoundChain_contract/settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Local Development

Use Clarinet's local console for development and testing:

```bash
clarinet console
```

Example interaction in console:
```clarity
(contract-call? .SoundChain submit-track "The Beatles" "Hey Jude" "ipfs://Qm...")
(contract-call? .SoundChain vote-track u1 true)
(contract-call? .SoundChain get-track u1)
```

## Security Notes

### Access Control
- Track submissions require minimum reputation after first submission
- Only session hosts can end their sessions
- Voting is limited to one vote per user per track

### Input Validation
- All string inputs are length-restricted to prevent excessive storage
- Track IDs and session IDs are validated before operations
- Empty strings are rejected for track metadata

### State Management
- Votes are immutable once cast (prevents vote changing)
- Session participation is tracked to prevent duplicate joins
- Reputation scores can only increase, never decrease

### Considerations
- No mechanism to remove inappropriate content (consider governance)
- Reputation is permanent and cannot be reset
- Maximum 100 participants per listening session (list constraint)
- URI validation is minimal (relies on application layer)

### Best Practices
- Validate URIs point to legitimate content before submission
- Consider implementing content moderation governance
- Monitor reputation distribution to prevent gaming
- Test all functions thoroughly on testnet before mainnet deployment
- Keep track of gas costs for operations with many participants

### Audit Status
This contract has not undergone a professional security audit. Users should exercise caution and conduct their own due diligence before interacting with deployed instances.

## License

Please refer to the repository license file for licensing information.

## Contributing

Contributions are welcome. Please ensure all code follows Clarity best practices and includes appropriate tests.

## Support

For questions, issues, or feature requests, please open an issue in the repository.
