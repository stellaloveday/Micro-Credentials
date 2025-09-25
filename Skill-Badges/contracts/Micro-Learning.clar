;; Decentralized Micro-Credential Platform Smart Contract
;; This contract manages the issuance, verification, and lifecycle of micro-credentials for skills

;; Error constants for comprehensive error handling
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u101))
(define-constant ERR-CREDENTIAL-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-CREDENTIAL-DATA (err u103))
(define-constant ERR-CREDENTIAL-EXPIRED (err u104))
(define-constant ERR-ISSUER-NOT-AUTHORIZED (err u105))
(define-constant ERR-CREDENTIAL-REVOKED (err u106))
(define-constant ERR-INVALID-DURATION (err u107))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u108))
(define-constant ERR-ISSUER-ALREADY-REGISTERED (err u109))
(define-constant ERR-ISSUER-NOT-REGISTERED (err u110))
(define-constant ERR-INVALID-PRINCIPAL (err u111))
(define-constant ERR-INVALID-ID (err u112))

;; Contract owner for administrative functions
(define-constant CONTRACT-OWNER tx-sender)

;; Platform fee for credential issuance (in microSTX)
(define-constant PLATFORM-FEE u1000000)

;; Credential status constants for tracking lifecycle
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-EXPIRED u2)
(define-constant STATUS-REVOKED u3)

;; Maximum values for validation
(define-constant MAX-CREDENTIAL-ID u999999999)
(define-constant MAX-REPUTATION-SCORE u1000)

;; Data structure for storing comprehensive credential information
(define-map credentials
  { credential-id: uint }
  {
    recipient: principal,
    issuer: principal,
    skill-name: (string-ascii 100),
    skill-category: (string-ascii 50),
    competency-level: uint,
    issue-date: uint,
    expiry-date: uint,
    metadata-hash: (string-ascii 64),
    status: uint,
    verification-count: uint
  }
)

;; Registry for authorized credential issuers
(define-map authorized-issuers
  { issuer: principal }
  {
    name: (string-ascii 100),
    registration-date: uint,
    issued-count: uint,
    reputation-score: uint,
    is-active: bool
  }
)

;; Mapping to track credentials owned by each user
(define-map user-credentials
  { user: principal, credential-id: uint }
  { owned: bool }
)

;; Global counter for generating unique credential IDs
(define-data-var credential-counter uint u0)

;; Platform revenue tracking
(define-data-var total-revenue uint u0)

;; Helper function to validate principal is not contract address
(define-private (is-valid-principal (address principal))
  (not (is-eq address CONTRACT-OWNER))
)

;; Helper function to validate credential ID range
(define-private (is-valid-credential-id (credential-id uint))
  (and (> credential-id u0) (<= credential-id MAX-CREDENTIAL-ID))
)

;; Function to register a new credential issuer with validation
(define-public (register-issuer (name (string-ascii 100)))
  (let
    (
      (issuer tx-sender)
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    ;; Validate issuer principal
    (asserts! (is-valid-principal issuer) ERR-INVALID-PRINCIPAL)
    
    ;; Check if issuer is already registered
    (asserts! (is-none (map-get? authorized-issuers { issuer: issuer })) ERR-ISSUER-ALREADY-REGISTERED)
    
    ;; Validate issuer name is not empty
    (asserts! (> (len name) u0) ERR-INVALID-CREDENTIAL-DATA)
    
    ;; Register the issuer with initial values
    (ok (map-set authorized-issuers
      { issuer: issuer }
      {
        name: name,
        registration-date: current-time,
        issued-count: u0,
        reputation-score: u100,
        is-active: true
      }
    ))
  )
)

;; Function to issue a new micro-credential with comprehensive validation
(define-public (issue-credential 
  (recipient principal)
  (skill-name (string-ascii 100))
  (skill-category (string-ascii 50))
  (competency-level uint)
  (duration-days uint)
  (metadata-hash (string-ascii 64))
)
  (let
    (
      (issuer tx-sender)
      (credential-id (+ (var-get credential-counter) u1))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
      (expiry-date (+ current-time (* duration-days u86400)))
      (issuer-data (map-get? authorized-issuers { issuer: issuer }))
    )
    ;; Validate recipient principal
    (asserts! (is-standard recipient) ERR-INVALID-PRINCIPAL)
    
    ;; Validate credential ID is in valid range
    (asserts! (is-valid-credential-id credential-id) ERR-INVALID-ID)
    
    ;; Verify issuer is authorized and active
    (asserts! (is-some issuer-data) ERR-ISSUER-NOT-REGISTERED)
    (asserts! (get is-active (unwrap-panic issuer-data)) ERR-ISSUER-NOT-AUTHORIZED)
    
    ;; Validate input parameters
    (asserts! (> (len skill-name) u0) ERR-INVALID-CREDENTIAL-DATA)
    (asserts! (> (len skill-category) u0) ERR-INVALID-CREDENTIAL-DATA)
    (asserts! (and (>= competency-level u1) (<= competency-level u5)) ERR-INVALID-CREDENTIAL-DATA)
    (asserts! (and (>= duration-days u1) (<= duration-days u3650)) ERR-INVALID-DURATION)
    (asserts! (> (len metadata-hash) u0) ERR-INVALID-CREDENTIAL-DATA)
    
    ;; Check for sufficient payment
    (asserts! (>= (stx-get-balance tx-sender) PLATFORM-FEE) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Transfer platform fee
    (try! (stx-transfer? PLATFORM-FEE tx-sender CONTRACT-OWNER))
    
    ;; Create the credential
    (map-set credentials
      { credential-id: credential-id }
      {
        recipient: recipient,
        issuer: issuer,
        skill-name: skill-name,
        skill-category: skill-category,
        competency-level: competency-level,
        issue-date: current-time,
        expiry-date: expiry-date,
        metadata-hash: metadata-hash,
        status: STATUS-ACTIVE,
        verification-count: u0
      }
    )
    
    ;; Link credential to recipient
    (map-set user-credentials
      { user: recipient, credential-id: credential-id }
      { owned: true }
    )
    
    ;; Update issuer statistics
    (map-set authorized-issuers
      { issuer: issuer }
      (merge (unwrap-panic issuer-data)
        { issued-count: (+ (get issued-count (unwrap-panic issuer-data)) u1) }
      )
    )
    
    ;; Update global counters
    (var-set credential-counter credential-id)
    (var-set total-revenue (+ (var-get total-revenue) PLATFORM-FEE))
    
    (ok credential-id)
  )
)

;; Function to verify a credential with comprehensive checks and tracking
(define-public (verify-credential (credential-id uint))
  (let
    (
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    ;; Validate credential ID is in valid range
    (asserts! (is-valid-credential-id credential-id) ERR-INVALID-ID)
    
    (let
      (
        (credential-data (map-get? credentials { credential-id: credential-id }))
      )
      ;; Check if credential exists
      (asserts! (is-some credential-data) ERR-CREDENTIAL-NOT-FOUND)
      
      (let
        (
          (credential (unwrap-panic credential-data))
        )
        ;; Check credential status and expiry
        (asserts! (is-eq (get status credential) STATUS-ACTIVE) ERR-CREDENTIAL-REVOKED)
        (asserts! (< current-time (get expiry-date credential)) ERR-CREDENTIAL-EXPIRED)
        
        ;; Increment verification counter
        (map-set credentials
          { credential-id: credential-id }
          (merge credential
            { verification-count: (+ (get verification-count credential) u1) }
          )
        )
        
        ;; Return verification result with credential details
        (ok {
          is-valid: true,
          recipient: (get recipient credential),
          issuer: (get issuer credential),
          skill-name: (get skill-name credential),
          competency-level: (get competency-level credential),
          issue-date: (get issue-date credential),
          expiry-date: (get expiry-date credential)
        })
      )
    )
  )
)

;; Function to revoke a credential (only by issuer or contract owner)
(define-public (revoke-credential (credential-id uint))
  (begin
    ;; Validate credential ID is in valid range
    (asserts! (is-valid-credential-id credential-id) ERR-INVALID-ID)
    
    (let
      (
        (credential-data (map-get? credentials { credential-id: credential-id }))
      )
      ;; Check if credential exists
      (asserts! (is-some credential-data) ERR-CREDENTIAL-NOT-FOUND)
      
      (let
        (
          (credential (unwrap-panic credential-data))
        )
        ;; Authorize revocation (issuer or contract owner only)
        (asserts! (or 
          (is-eq tx-sender (get issuer credential))
          (is-eq tx-sender CONTRACT-OWNER)
        ) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Check if credential is currently active
        (asserts! (is-eq (get status credential) STATUS-ACTIVE) ERR-CREDENTIAL-REVOKED)
        
        ;; Update credential status to revoked
        (ok (map-set credentials
          { credential-id: credential-id }
          (merge credential { status: STATUS-REVOKED })
        ))
      )
    )
  )
)

;; Function to get detailed credential information
(define-read-only (get-credential (credential-id uint))
  (if (is-valid-credential-id credential-id)
    (map-get? credentials { credential-id: credential-id })
    none
  )
)

;; Function to check if a user owns a specific credential
(define-read-only (owns-credential (user principal) (credential-id uint))
  (if (and (is-standard user) (is-valid-credential-id credential-id))
    (default-to false 
      (get owned (map-get? user-credentials { user: user, credential-id: credential-id }))
    )
    false
  )
)

;; Function to get issuer information and statistics
(define-read-only (get-issuer-info (issuer principal))
  (if (is-standard issuer)
    (map-get? authorized-issuers { issuer: issuer })
    none
  )
)

;; Function to get current credential counter for tracking total credentials
(define-read-only (get-credential-count)
  (var-get credential-counter)
)

;; Function to get platform revenue statistics
(define-read-only (get-platform-revenue)
  (var-get total-revenue)
)

;; Function to check credential validity without incrementing verification count
(define-read-only (check-credential-validity (credential-id uint))
  (if (is-valid-credential-id credential-id)
    (let
      (
        (credential-data (map-get? credentials { credential-id: credential-id }))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
      )
      (match credential-data
        credential
        (and
          (is-eq (get status credential) STATUS-ACTIVE)
          (< current-time (get expiry-date credential))
        )
        false
      )
    )
    false
  )
)

;; Administrative function to deactivate an issuer (contract owner only)
(define-public (deactivate-issuer (issuer principal))
  (begin
    ;; Only contract owner can deactivate issuers
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate issuer principal
    (asserts! (is-standard issuer) ERR-INVALID-PRINCIPAL)
    
    (let
      (
        (issuer-data (map-get? authorized-issuers { issuer: issuer }))
      )
      ;; Check if issuer exists
      (asserts! (is-some issuer-data) ERR-ISSUER-NOT-REGISTERED)
      
      ;; Deactivate the issuer
      (ok (map-set authorized-issuers
        { issuer: issuer }
        (merge (unwrap-panic issuer-data) { is-active: false })
      ))
    )
  )
)

;; Function to update issuer reputation score (contract owner only)
(define-public (update-issuer-reputation (issuer principal) (new-score uint))
  (begin
    ;; Only contract owner can update reputation
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate issuer principal
    (asserts! (is-standard issuer) ERR-INVALID-PRINCIPAL)
    
    ;; Validate reputation score range (0-1000)
    (asserts! (<= new-score MAX-REPUTATION-SCORE) ERR-INVALID-CREDENTIAL-DATA)
    
    (let
      (
        (issuer-data (map-get? authorized-issuers { issuer: issuer }))
      )
      ;; Check if issuer exists
      (asserts! (is-some issuer-data) ERR-ISSUER-NOT-REGISTERED)
      
      ;; Update reputation score
      (ok (map-set authorized-issuers
        { issuer: issuer }
        (merge (unwrap-panic issuer-data) { reputation-score: new-score })
      ))
    )
  )
)