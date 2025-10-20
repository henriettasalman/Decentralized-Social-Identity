;; Decentralized Social Identity Contract
;; A robust system for managing digital identities with verification and reputation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-verified (err u105))
(define-constant err-insufficient-reputation (err u106))
(define-constant max-string-length u500)
(define-constant max-url-length u256)
(define-constant max-location-length u100)
(define-constant max-username-length u50)

;; Data Variables
(define-data-var min-reputation-threshold int 0)
(define-data-var verification-fee uint u1000000)
(define-data-var total-identities uint u0)

;; Data Maps
(define-map identities 
  principal 
  {
    username: (string-ascii 50),
    bio: (string-utf8 500),
    created-at: uint,
    verified: bool,
    reputation: int,
    followers: uint,
    following: uint
  }
)

(define-map username-registry (string-ascii 50) principal)

(define-map verification-requests 
  principal 
  {
    requested-at: uint,
    status: (string-ascii 20)
  }
)

(define-map social-connections 
  {follower: principal, following: principal} 
  {connected-at: uint, active: bool}
)

(define-map endorsements 
  {endorser: principal, endorsed: principal} 
  {timestamp: uint, weight: int}
)

(define-map identity-metadata 
  principal 
  {
    avatar-url: (string-utf8 256),
    website: (string-utf8 256),
    location: (string-utf8 100)
  }
)

;; Private validation functions
(define-private (is-valid-bio (bio (string-utf8 500)))
  (and (>= (len bio) u0) (<= (len bio) max-string-length))
)

(define-private (is-valid-url (url (string-utf8 256)))
  (and (>= (len url) u0) (<= (len url) max-url-length))
)

(define-private (is-valid-location (location (string-utf8 100)))
  (and (>= (len location) u0) (<= (len location) max-location-length))
)

(define-private (is-valid-username (username (string-ascii 50)))
  (and (> (len username) u0) (<= (len username) max-username-length))
)

;; Read-only functions
(define-read-only (get-identity (user principal))
  (ok (map-get? identities user))
)

(define-read-only (get-username-owner (username (string-ascii 50)))
  (ok (map-get? username-registry username))
)

(define-read-only (is-verified (user principal))
  (match (map-get? identities user)
    identity (ok (get verified identity))
    (ok false))
)

(define-read-only (get-reputation (user principal))
  (match (map-get? identities user)
    identity (ok (get reputation identity))
    (ok 0))
)

(define-read-only (is-following (follower principal) (following principal))
  (match (map-get? social-connections {follower: follower, following: following})
    connection (ok (get active connection))
    (ok false))
)

(define-read-only (get-metadata (user principal))
  (ok (map-get? identity-metadata user))
)

(define-read-only (get-total-identities)
  (ok (var-get total-identities))
)

(define-read-only (get-verification-fee)
  (ok (var-get verification-fee))
)

(define-read-only (get-verification-request (user principal))
  (ok (map-get? verification-requests user))
)

(define-read-only (get-min-reputation-threshold)
  (ok (var-get min-reputation-threshold))
)

;; Public functions
(define-public (register-identity (username (string-ascii 50)) (bio (string-utf8 500)))
  (let ((existing-user (map-get? identities tx-sender))
        (existing-username (map-get? username-registry username)))
    (asserts! (is-none existing-user) err-already-exists)
    (asserts! (is-none existing-username) err-already-exists)
    (asserts! (is-valid-username username) err-invalid-input)
    (asserts! (is-valid-bio bio) err-invalid-input)
    (map-set identities tx-sender {
      username: username,
      bio: bio,
      created-at: block-height,
      verified: false,
      reputation: 0,
      followers: u0,
      following: u0
    })
    (map-set username-registry username tx-sender)
    (var-set total-identities (+ (var-get total-identities) u1))
    (ok true)
  )
)

(define-public (update-profile (bio (string-utf8 500)))
  (let ((identity (unwrap! (map-get? identities tx-sender) err-not-found)))
    (asserts! (is-valid-bio bio) err-invalid-input)
    (map-set identities tx-sender (merge identity {bio: bio}))
    (ok true)
  )
)

(define-public (update-metadata (avatar (string-utf8 256)) (website (string-utf8 256)) (location (string-utf8 100)))
  (begin
    (asserts! (is-some (map-get? identities tx-sender)) err-not-found)
    (asserts! (is-valid-url avatar) err-invalid-input)
    (asserts! (is-valid-url website) err-invalid-input)
    (asserts! (is-valid-location location) err-invalid-input)
    (map-set identity-metadata tx-sender {
      avatar-url: avatar,
      website: website,
      location: location
    })
    (ok true)
  )
)

(define-public (request-verification)
  (let ((identity (unwrap! (map-get? identities tx-sender) err-not-found)))
    (asserts! (not (get verified identity)) err-already-exists)
    (try! (stx-transfer? (var-get verification-fee) tx-sender contract-owner))
    (map-set verification-requests tx-sender {
      requested-at: block-height,
      status: "pending"
    })
    (ok true)
  )
)

(define-public (verify-identity (user principal))
  (let ((identity (unwrap! (map-get? identities user) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get verified identity)) err-already-exists)
    (map-set identities user (merge identity {verified: true}))
    (map-set verification-requests user {
      requested-at: block-height,
      status: "approved"
    })
    (ok true)
  )
)

(define-public (follow (user-to-follow principal))
  (let ((follower-identity (unwrap! (map-get? identities tx-sender) err-not-found))
        (following-identity (unwrap! (map-get? identities user-to-follow) err-not-found)))
    (asserts! (not (is-eq tx-sender user-to-follow)) err-invalid-input)
    (map-set social-connections 
      {follower: tx-sender, following: user-to-follow}
      {connected-at: block-height, active: true}
    )
    (map-set identities tx-sender 
      (merge follower-identity {following: (+ (get following follower-identity) u1)}))
    (map-set identities user-to-follow 
      (merge following-identity {followers: (+ (get followers following-identity) u1)}))
    (ok true)
  )
)

(define-public (unfollow (user-to-unfollow principal))
  (let ((follower-identity (unwrap! (map-get? identities tx-sender) err-not-found))
        (following-identity (unwrap! (map-get? identities user-to-unfollow) err-not-found))
        (connection (unwrap! (map-get? social-connections 
          {follower: tx-sender, following: user-to-unfollow}) err-not-found)))
    (asserts! (get active connection) err-not-found)
    (asserts! (is-some (map-get? identities user-to-unfollow)) err-not-found)
    (map-set social-connections 
      {follower: tx-sender, following: user-to-unfollow}
      (merge connection {active: false})
    )
    (map-set identities tx-sender 
      (merge follower-identity {following: (- (get following follower-identity) u1)}))
    (map-set identities user-to-unfollow 
      (merge following-identity {followers: (- (get followers following-identity) u1)}))
    (ok true)
  )
)

(define-public (endorse (user principal) (weight int))
  (let ((endorser-identity (unwrap! (map-get? identities tx-sender) err-not-found))
        (endorsed-identity (unwrap! (map-get? identities user) err-not-found)))
    (asserts! (get verified endorser-identity) err-not-verified)
    (asserts! (not (is-eq tx-sender user)) err-invalid-input)
    (asserts! (and (>= weight 1) (<= weight 5)) err-invalid-input)
    (asserts! (is-some (map-get? identities user)) err-not-found)
    (map-set endorsements 
      {endorser: tx-sender, endorsed: user}
      {timestamp: block-height, weight: weight}
    )
    (map-set identities user 
      (merge endorsed-identity {reputation: (+ (get reputation endorsed-identity) weight)}))
    (ok true)
  )
)

(define-public (revoke-endorsement (user principal))
  (let ((endorsed-identity (unwrap! (map-get? identities user) err-not-found))
        (endorsement (unwrap! (map-get? endorsements 
          {endorser: tx-sender, endorsed: user}) err-not-found)))
    (asserts! (is-some (map-get? identities user)) err-not-found)
    (map-delete endorsements {endorser: tx-sender, endorsed: user})
    (map-set identities user 
      (merge endorsed-identity {reputation: (- (get reputation endorsed-identity) (get weight endorsement))}))
    (ok true)
  )
)

(define-public (reject-verification (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? verification-requests user)) err-not-found)
    (asserts! (is-some (map-get? identities user)) err-not-found)
    (map-set verification-requests user {
      requested-at: block-height,
      status: "rejected"
    })
    (ok true)
  )
)

;; Admin functions
(define-public (set-verification-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-fee u0) err-invalid-input)
    (var-set verification-fee new-fee)
    (ok true)
  )
)

(define-public (set-reputation-threshold (threshold int))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= threshold 0) err-invalid-input)
    (var-set min-reputation-threshold threshold)
    (ok true)
  )
)

(define-public (remove-identity (user principal))
  (let ((identity (unwrap! (map-get? identities user) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? identities user)) err-not-found)
    (map-delete identities user)
    (map-delete username-registry (get username identity))
    (map-delete identity-metadata user)
    (var-set total-identities (- (var-get total-identities) u1))
    (ok true)
  )
)