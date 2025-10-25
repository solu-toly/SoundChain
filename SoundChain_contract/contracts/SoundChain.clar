;; title: SoundChain
;; version: 1.0.0
;; summary: Community-driven music ranking with shared listening primitives
;; description: A decentralized platform for ranking music tracks through community engagement,
;; including features for track submission, voting, listening sessions, and reputation building.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-session-not-active (err u106))
(define-constant err-insufficient-reputation (err u107))

;; Minimum reputation required to submit tracks
(define-constant min-reputation-to-submit u10)

;; data vars
;;
(define-data-var next-track-id uint u1)
(define-data-var next-session-id uint u1)

;; data maps
;;

;; Track data structure
(define-map tracks
  { track-id: uint }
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
)

;; User reputation scores
(define-map user-reputation
  { user: principal }
  { reputation: uint }
)

;; Track votes by user
(define-map track-votes
  { track-id: uint, voter: principal }
  { vote-type: bool } ;; true = upvote, false = downvote
)

;; Listening sessions
(define-map listening-sessions
  { session-id: uint }
  {
    host: principal,
    track-id: uint,
    participants: (list 100 principal),
    active: bool,
    created-at: uint
  }
)

;; Session participation tracking
(define-map session-participants
  { session-id: uint, participant: principal }
  { joined: bool }
)

;; User listening history
(define-map user-listens
  { user: principal, track-id: uint }
  { listen-count: uint, last-listened: uint }
)

;; public functions
;;

;; Submit a new track to the platform
(define-public (submit-track (artist (string-ascii 100)) (title (string-ascii 100)) (uri (string-utf8 256)))
  (let
    (
      (track-id (var-get next-track-id))
      (user-rep (get-user-reputation tx-sender))
    )
    ;; Check if user has minimum reputation (except for first submissions)
    (asserts! (or (is-eq user-rep u0) (>= user-rep min-reputation-to-submit)) err-insufficient-reputation)

    ;; Validate inputs
    (asserts! (and (> (len artist) u0) (> (len title) u0) (> (len uri) u0)) err-invalid-input)

    ;; Create track
    (map-set tracks
      { track-id: track-id }
      {
        artist: artist,
        title: title,
        uri: uri,
        submitter: tx-sender,
        upvotes: u0,
        downvotes: u0,
        total-listens: u0,
        timestamp: stacks-block-height
      }
    )

    ;; Increment track ID
    (var-set next-track-id (+ track-id u1))

    ;; Award reputation for submission
    (unwrap-panic (update-reputation tx-sender u5))

    (ok track-id)
  )
)

;; Vote on a track (true = upvote, false = downvote)
(define-public (vote-track (track-id uint) (upvote bool))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
      (existing-vote (map-get? track-votes { track-id: track-id, voter: tx-sender }))
    )
    ;; Check if user already voted
    (asserts! (is-none existing-vote) err-already-voted)

    ;; Record vote
    (map-set track-votes
      { track-id: track-id, voter: tx-sender }
      { vote-type: upvote }
    )

    ;; Update track vote counts
    (map-set tracks
      { track-id: track-id }
      (merge track {
        upvotes: (if upvote (+ (get upvotes track) u1) (get upvotes track)),
        downvotes: (if upvote (get downvotes track) (+ (get downvotes track) u1))
      })
    )

    ;; Award reputation to track submitter for upvotes
    (if upvote
      (update-reputation (get submitter track) u2)
      (ok true)
    )
  )
)

;; Create a shared listening session
(define-public (create-listening-session (track-id uint))
  (let
    (
      (session-id (var-get next-session-id))
      (track (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
    )
    ;; Create session
    (map-set listening-sessions
      { session-id: session-id }
      {
        host: tx-sender,
        track-id: track-id,
        participants: (list tx-sender),
        active: true,
        created-at: stacks-block-height
      }
    )

    ;; Mark host as participant
    (map-set session-participants
      { session-id: session-id, participant: tx-sender }
      { joined: true }
    )

    ;; Increment session ID
    (var-set next-session-id (+ session-id u1))

    (ok session-id)
  )
)

;; Join a listening session
(define-public (join-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? listening-sessions { session-id: session-id }) err-not-found))
      (already-joined (map-get? session-participants { session-id: session-id, participant: tx-sender }))
    )
    ;; Check if session is active
    (asserts! (get active session) err-session-not-active)

    ;; Check if user already joined
    (asserts! (is-none already-joined) err-already-exists)

    ;; Add participant
    (map-set session-participants
      { session-id: session-id, participant: tx-sender }
      { joined: true }
    )

    ;; Update session participants list
    (map-set listening-sessions
      { session-id: session-id }
      (merge session {
        participants: (unwrap-panic (as-max-len? (append (get participants session) tx-sender) u100))
      })
    )

    ;; Award reputation for social listening
    (unwrap-panic (update-reputation tx-sender u1))
    (unwrap-panic (update-reputation (get host session) u1))

    (ok true)
  )
)

;; End a listening session
(define-public (end-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? listening-sessions { session-id: session-id }) err-not-found))
    )
    ;; Only host can end session
    (asserts! (is-eq tx-sender (get host session)) err-unauthorized)

    ;; Mark session as inactive
    (map-set listening-sessions
      { session-id: session-id }
      (merge session { active: false })
    )

    (ok true)
  )
)

;; Record a listen for a track
(define-public (record-listen (track-id uint))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) err-not-found))
      (user-listen (default-to { listen-count: u0, last-listened: u0 }
        (map-get? user-listens { user: tx-sender, track-id: track-id })))
    )
    ;; Update user listen history
    (map-set user-listens
      { user: tx-sender, track-id: track-id }
      {
        listen-count: (+ (get listen-count user-listen) u1),
        last-listened: stacks-block-height
      }
    )

    ;; Update track total listens
    (map-set tracks
      { track-id: track-id }
      (merge track {
        total-listens: (+ (get total-listens track) u1)
      })
    )

    ;; Award small reputation boost for listening
    (unwrap-panic (update-reputation tx-sender u1))

    (ok true)
  )
)

;; read only functions
;;

;; Get track details
(define-read-only (get-track (track-id uint))
  (map-get? tracks { track-id: track-id })
)

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
  (default-to u0 (get reputation (map-get? user-reputation { user: user })))
)

;; Get track vote by user
(define-read-only (get-user-vote (track-id uint) (user principal))
  (map-get? track-votes { track-id: track-id, voter: user })
)

;; Get listening session details
(define-read-only (get-session (session-id uint))
  (map-get? listening-sessions { session-id: session-id })
)

;; Get user's listen history for a track
(define-read-only (get-user-listen-history (user principal) (track-id uint))
  (map-get? user-listens { user: user, track-id: track-id })
)

;; Get track score (upvotes - downvotes)
(define-read-only (get-track-score (track-id uint))
  (match (map-get? tracks { track-id: track-id })
    track (ok (- (get upvotes track) (get downvotes track)))
    err-not-found
  )
)

;; Get total number of tracks
(define-read-only (get-total-tracks)
  (ok (- (var-get next-track-id) u1))
)

;; Get total number of sessions
(define-read-only (get-total-sessions)
  (ok (- (var-get next-session-id) u1))
)

;; Check if user has joined a session
(define-read-only (is-session-participant (session-id uint) (user principal))
  (is-some (map-get? session-participants { session-id: session-id, participant: user }))
)

;; private functions
;;

;; Update user reputation
(define-private (update-reputation (user principal) (points uint))
  (let
    (
      (current-rep (get-user-reputation user))
    )
    (map-set user-reputation
      { user: user }
      { reputation: (+ current-rep points) }
    )
    (ok true)
  )
)
