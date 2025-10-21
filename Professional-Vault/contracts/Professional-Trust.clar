;; Decentralized Workforce Registry
;; A blockchain-based system for managing verified professional profiles with decentralized reputation tracking
;; Enables trustless verification of skills, roles, and work history for freelance and remote workers

;; Error constants for access control and validation
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PROFILE-NOT-FOUND (err u101))
(define-constant ERR-PROFILE-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-PROFESSIONAL-ROLE (err u103))
(define-constant ERR-INVALID-METADATA-FORMAT (err u104))
(define-constant ERR-INVALID-INPUT (err u105))
(define-constant ERR-EMPTY-FIELD (err u106))

;; Contract administration constant
(define-constant contract-administrator tx-sender)

;; Global state variables for profile management
(define-data-var profile-identifier-counter uint u1)
(define-data-var registry-operations-paused bool false)

;; Professional role validation registry
(define-map recognized-professional-roles
  { role-name: (string-ascii 50) }
  { role-is-active: bool }
)

;; Core talent profile data structure
(define-map workforce-member-profiles
  { profile-identifier: uint }
  {
    member-wallet: principal,
    profile-metadata-location: (string-ascii 256),
    initial-registration-height: uint,
    profile-last-modified-height: uint,
    profile-status-active: bool,
    trust-score: uint,
    assignments-total-count: uint,
    assignments-successfully-completed: uint
  }
)

;; Reverse lookup: wallet address to profile identifier
(define-map wallet-to-profile-mapping
  { member-wallet: principal }
  { profile-identifier: uint }
)

;; Role-specific credential verification records
(define-map professional-credential-records
  { member-wallet: principal, verified-role: (string-ascii 50) }
  {
    credential-verified: bool,
    credential-issuer: principal,
    credential-issued-at-height: uint,
    credential-metadata-uri: (string-ascii 256)
  }
)

;; Reputation modification history tracking
(define-map trust-score-modification-log
  { member-wallet: principal, modification-sequence-id: uint }
  {
    score-delta: int,
    modification-justification: (string-ascii 100),
    modification-author: principal,
    modification-block-height: uint
  }
)

;; Counter for tracking reputation updates per member
(define-map trust-score-modification-counters
  { member-wallet: principal }
  { total-modifications: uint }
)

;; Registry of authorized credential issuers
(define-map credential-issuer-registry
  { issuer-wallet: principal }
  { issuer-is-authorized: bool, authorized-role-list: (list 10 (string-ascii 50)) }
)

;; Initialize the recognized professional roles in the system
(map-set recognized-professional-roles { role-name: "developer" } { role-is-active: true })
(map-set recognized-professional-roles { role-name: "designer" } { role-is-active: true })
(map-set recognized-professional-roles { role-name: "project-manager" } { role-is-active: true })
(map-set recognized-professional-roles { role-name: "marketing" } { role-is-active: true })
(map-set recognized-professional-roles { role-name: "content-writer" } { role-is-active: true })
(map-set recognized-professional-roles { role-name: "data-analyst" } { role-is-active: true })

;; Event emission functions for blockchain transparency
(define-private (broadcast-registration-event (profile-id uint) (member-address principal))
  (print { event: "workforce-member-registered", profile-identifier: profile-id, member-wallet: member-address })
)

(define-private (broadcast-profile-update-event (profile-id uint) (member-address principal))
  (print { event: "workforce-profile-updated", profile-identifier: profile-id, member-wallet: member-address })
)

(define-private (broadcast-credential-verified-event (member-address principal) (verified-role (string-ascii 50)))
  (print { event: "professional-credential-verified", member-wallet: member-address, verified-role: verified-role })
)

;; Query functions for retrieving profile data
(define-read-only (fetch-profile-by-identifier (profile-id uint))
  (map-get? workforce-member-profiles { profile-identifier: profile-id })
)

(define-read-only (fetch-profile-identifier-for-wallet (member-address principal))
  (map-get? wallet-to-profile-mapping { member-wallet: member-address })
)

(define-read-only (fetch-complete-profile-by-wallet (member-address principal))
  (match (map-get? wallet-to-profile-mapping { member-wallet: member-address })
    mapping-record (map-get? workforce-member-profiles { profile-identifier: (get profile-identifier mapping-record) })
    none
  )
)

(define-read-only (fetch-member-trust-score (member-address principal))
  (match (fetch-complete-profile-by-wallet member-address)
    profile-data (some (get trust-score profile-data))
    none
  )
)

(define-read-only (check-role-credential-status (member-address principal) (role-to-check (string-ascii 50)))
  (match (map-get? professional-credential-records { member-wallet: member-address, verified-role: role-to-check })
    credential-data (get credential-verified credential-data)
    false
  )
)

(define-read-only (fetch-credential-details (member-address principal) (role-to-check (string-ascii 50)))
  (map-get? professional-credential-records { member-wallet: member-address, verified-role: role-to-check })
)

(define-read-only (validate-professional-role (role-to-validate (string-ascii 50)))
  (match (map-get? recognized-professional-roles { role-name: role-to-validate })
    role-data (get role-is-active role-data)
    false
  )
)

(define-read-only (check-issuer-authorization-status (issuer-address principal))
  (match (map-get? credential-issuer-registry { issuer-wallet: issuer-address })
    issuer-data (get issuer-is-authorized issuer-data)
    false
  )
)

;; Public transaction functions for workforce member operations
(define-public (create-workforce-profile (metadata-location (string-ascii 256)))
  (let
    (
      (transaction-sender tx-sender)
      (new-profile-id (var-get profile-identifier-counter))
      (current-block-height stacks-block-height)
    )
    (asserts! (not (var-get registry-operations-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-none (map-get? wallet-to-profile-mapping { member-wallet: transaction-sender })) ERR-PROFILE-ALREADY-REGISTERED)
    (asserts! (> (len metadata-location) u0) ERR-INVALID-METADATA-FORMAT)
    (map-set workforce-member-profiles
      { profile-identifier: new-profile-id }
      {
        member-wallet: transaction-sender,
        profile-metadata-location: metadata-location,
        initial-registration-height: current-block-height,
        profile-last-modified-height: current-block-height,
        profile-status-active: true,
        trust-score: u100,
        assignments-total-count: u0,
        assignments-successfully-completed: u0
      }
    )
    (map-set wallet-to-profile-mapping
      { member-wallet: transaction-sender }
      { profile-identifier: new-profile-id }
    )
    (var-set profile-identifier-counter (+ new-profile-id u1))
    (broadcast-registration-event new-profile-id transaction-sender)
    (ok new-profile-id)
  )
)

(define-public (modify-profile-metadata (profile-id uint) (updated-metadata-location (string-ascii 256)))
  (let
    (
      (transaction-sender tx-sender)
      (current-block-height stacks-block-height)
    )
    (asserts! (not (var-get registry-operations-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> (len updated-metadata-location) u0) ERR-INVALID-METADATA-FORMAT)
    (asserts! (> profile-id u0) ERR-INVALID-INPUT)
    (match (map-get? workforce-member-profiles { profile-identifier: profile-id })
      existing-profile
      (begin
        (asserts! (is-eq transaction-sender (get member-wallet existing-profile)) ERR-UNAUTHORIZED-ACCESS)
        (map-set workforce-member-profiles
          { profile-identifier: profile-id }
          (merge existing-profile {
            profile-metadata-location: updated-metadata-location,
            profile-last-modified-height: current-block-height
          })
        )
        (broadcast-profile-update-event profile-id transaction-sender)
        (ok true)
      )
      ERR-PROFILE-NOT-FOUND
    )
  )
)

(define-public (issue-professional-credential (recipient-address principal) (credential-role (string-ascii 50)) (credential-metadata (string-ascii 256)))
  (let
    (
      (transaction-sender tx-sender)
      (current-block-height stacks-block-height)
    )
    (asserts! (not (var-get registry-operations-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (or (is-eq transaction-sender contract-administrator) (check-issuer-authorization-status transaction-sender)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-professional-role credential-role) ERR-INVALID-PROFESSIONAL-ROLE)
    (asserts! (> (len credential-role) u0) ERR-EMPTY-FIELD)
    (asserts! (> (len credential-metadata) u0) ERR-INVALID-METADATA-FORMAT)
    (asserts! (is-some (fetch-complete-profile-by-wallet recipient-address)) ERR-PROFILE-NOT-FOUND)
    (map-set professional-credential-records
      { member-wallet: recipient-address, verified-role: credential-role }
      {
        credential-verified: true,
        credential-issuer: transaction-sender,
        credential-issued-at-height: current-block-height,
        credential-metadata-uri: credential-metadata
      }
    )
    (broadcast-credential-verified-event recipient-address credential-role)
    (ok true)
  )
)

(define-public (adjust-member-trust-score (target-member-address principal) (score-adjustment int) (adjustment-reason (string-ascii 100)))
  (let
    (
      (transaction-sender tx-sender)
      (current-block-height stacks-block-height)
    )
    (asserts! (not (var-get registry-operations-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (or (is-eq transaction-sender contract-administrator) (check-issuer-authorization-status transaction-sender)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> (len adjustment-reason) u0) ERR-EMPTY-FIELD)
    (asserts! (is-standard target-member-address) ERR-INVALID-INPUT)
    (match (fetch-complete-profile-by-wallet target-member-address)
      member-profile
      (let
        (
          (existing-trust-score (get trust-score member-profile))
          (calculated-new-score (if (>= (+ (to-int existing-trust-score) score-adjustment) 0)
                       (to-uint (+ (to-int existing-trust-score) score-adjustment))
                       u0))
          (modification-sequence (default-to u0 (get total-modifications (map-get? trust-score-modification-counters { member-wallet: target-member-address }))))
        )
        (match (fetch-profile-identifier-for-wallet target-member-address)
          profile-mapping
          (begin
            (map-set workforce-member-profiles
              { profile-identifier: (get profile-identifier profile-mapping) }
              (merge member-profile { trust-score: calculated-new-score })
            )
            (map-set trust-score-modification-log
              { member-wallet: target-member-address, modification-sequence-id: modification-sequence }
              {
                score-delta: score-adjustment,
                modification-justification: adjustment-reason,
                modification-author: transaction-sender,
                modification-block-height: current-block-height
              }
            )
            (map-set trust-score-modification-counters
              { member-wallet: target-member-address }
              { total-modifications: (+ modification-sequence u1) }
            )
            (ok calculated-new-score)
          )
          ERR-PROFILE-NOT-FOUND
        )
      )
      ERR-PROFILE-NOT-FOUND
    )
  )
)

;; Administrative functions for contract governance
(define-public (authorize-credential-issuer (new-issuer-address principal) (permitted-roles (list 10 (string-ascii 50))))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> (len permitted-roles) u0) ERR-EMPTY-FIELD)
    (asserts! (is-standard new-issuer-address) ERR-INVALID-INPUT)
    (map-set credential-issuer-registry
      { issuer-wallet: new-issuer-address }
      { issuer-is-authorized: true, authorized-role-list: permitted-roles }
    )
    (ok true)
  )
)

(define-public (revoke-credential-issuer-authorization (issuer-to-remove principal))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-standard issuer-to-remove) ERR-INVALID-INPUT)
    (asserts! (is-some (map-get? credential-issuer-registry { issuer-wallet: issuer-to-remove })) ERR-PROFILE-NOT-FOUND)
    (map-delete credential-issuer-registry { issuer-wallet: issuer-to-remove })
    (ok true)
  )
)

(define-public (register-new-professional-role (new-role-name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> (len new-role-name) u0) ERR-EMPTY-FIELD)
    (map-set recognized-professional-roles { role-name: new-role-name } { role-is-active: true })
    (ok true)
  )
)

(define-public (toggle-registry-operations (should-pause bool))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (var-set registry-operations-paused should-pause)
    (ok true)
  )
)

(define-public (suspend-member-profile (target-member-address principal))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-standard target-member-address) ERR-INVALID-INPUT)
    (match (fetch-complete-profile-by-wallet target-member-address)
      member-profile
      (match (fetch-profile-identifier-for-wallet target-member-address)
        profile-mapping
        (begin
          (map-set workforce-member-profiles
            { profile-identifier: (get profile-identifier profile-mapping) }
            (merge member-profile { profile-status-active: false })
          )
          (ok true)
        )
        ERR-PROFILE-NOT-FOUND
      )
      ERR-PROFILE-NOT-FOUND
    )
  )
)