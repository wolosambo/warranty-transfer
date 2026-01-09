;; Warranty Transfer System for Second-Hand Goods
;; This contract manages transferable warranties for used products

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-WARRANTY-NOT-FOUND (err u101))
(define-constant ERR-WARRANTY-EXPIRED (err u102))
(define-constant ERR-WARRANTY-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-TRANSFER (err u104))
(define-constant ERR-CLAIM-NOT-FOUND (err u105))
(define-constant ERR-WARRANTY-VOIDED (err u106))
(define-constant ERR-ALREADY-ADMINISTRATOR (err u107))
(define-constant ERR-NOT-ADMINISTRATOR (err u108))
(define-constant ERR-INVALID-EXPIRATION (err u109))
(define-constant ERR-CLAIM-ALREADY-PROCESSED (err u110))
(define-constant ERR-NOT-WARRANTY-HOLDER (err u111))

;; Warranty status types
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-EXPIRED u2)
(define-constant STATUS-VOIDED u3)
(define-constant STATUS-TRANSFERRED u4)

;; Claim status types
(define-constant CLAIM-PENDING u1)
(define-constant CLAIM-APPROVED u2)
(define-constant CLAIM-REJECTED u3)

;; Data Variables
(define-data-var warranty-nonce uint u0)
(define-data-var claim-nonce uint u0)

;; Data Maps

;; Administrators who can register warranties and process claims
(define-map administrators principal bool)

;; Main warranty registry
(define-map warranties
  uint
  {
    product-name: (string-ascii 100),
    product-serial: (string-ascii 50),
    manufacturer: (string-ascii 100),
    current-holder: principal,
    original-holder: principal,
    issue-date: uint,
    expiration-date: uint,
    coverage-description: (string-ascii 500),
    status: uint,
    transfer-count: uint
  }
)

;; Map serial numbers to warranty IDs for lookup
(define-map serial-to-warranty (string-ascii 50) uint)

;; Pending warranty transfers
(define-map pending-transfers
  uint
  {
    from: principal,
    to: principal,
    initiated-at: uint
  }
)

;; Transfer history for audit trail
(define-map transfer-history
  { warranty-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    transferred-at: uint
  }
)

;; Warranty claims
(define-map claims
  uint
  {
    warranty-id: uint,
    claimant: principal,
    filed-at: uint,
    description: (string-ascii 500),
    requested-resolution: (string-ascii 200),
    status: uint,
    processed-by: (optional principal),
    resolution-notes: (optional (string-ascii 500))
  }
)

;; Map warranty IDs to list of claim IDs
(define-map warranty-claims uint (list 50 uint))

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-administrator)
  (default-to false (map-get? administrators tx-sender))
)

(define-private (is-warranty-active (warranty-id uint))
  (match (map-get? warranties warranty-id)
    warranty
      (and
        (is-eq (get status warranty) STATUS-ACTIVE)
        (> (get expiration-date warranty) stacks-block-height)
      )
    false
  )
)

(define-private (is-warranty-holder (warranty-id uint) (holder principal))
  (match (map-get? warranties warranty-id)
    warranty (is-eq (get current-holder warranty) holder)
    false
  )
)

;; Read-only Functions

(define-read-only (get-warranty-info (warranty-id uint))
  (ok (map-get? warranties warranty-id))
)

(define-read-only (get-warranty-by-serial (serial (string-ascii 50)))
  (match (map-get? serial-to-warranty serial)
    warranty-id (ok (map-get? warranties warranty-id))
    (err ERR-WARRANTY-NOT-FOUND)
  )
)

(define-read-only (check-warranty-status (warranty-id uint))
  (match (map-get? warranties warranty-id)
    warranty
      (if (is-eq (get status warranty) STATUS-VOIDED)
        (ok STATUS-VOIDED)
        (if (> stacks-block-height (get expiration-date warranty))
          (ok STATUS-EXPIRED)
          (ok STATUS-ACTIVE)
        )
      )
    (err ERR-WARRANTY-NOT-FOUND)
  )
)

(define-read-only (get-claim-info (claim-id uint))
  (ok (map-get? claims claim-id))
)

(define-read-only (get-pending-transfer (warranty-id uint))
  (ok (map-get? pending-transfers warranty-id))
)

(define-read-only (get-transfer-history (warranty-id uint) (transfer-index uint))
  (ok (map-get? transfer-history { warranty-id: warranty-id, transfer-index: transfer-index }))
)

(define-read-only (is-admin (account principal))
  (ok (default-to false (map-get? administrators account)))
)

(define-read-only (get-warranty-claims (warranty-id uint))
  (ok (default-to (list) (map-get? warranty-claims warranty-id)))
)

;; Public Functions

;; Administrator Management

(define-public (add-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (not (default-to false (map-get? administrators admin))) ERR-ALREADY-ADMINISTRATOR)
    (ok (map-set administrators admin true))
  )
)

(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (default-to false (map-get? administrators admin)) ERR-NOT-ADMINISTRATOR)
    (ok (map-delete administrators admin))
  )
)

;; Warranty Registration

(define-public (register-warranty
  (product-name (string-ascii 100))
  (product-serial (string-ascii 50))
  (manufacturer (string-ascii 100))
  (holder principal)
  (duration uint)
  (coverage-description (string-ascii 500))
)
  (let
    (
      (warranty-id (+ (var-get warranty-nonce) u1))
      (expiration (+ stacks-block-height duration))
    )
    (asserts! (is-administrator) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? serial-to-warranty product-serial)) ERR-WARRANTY-ALREADY-EXISTS)
    (asserts! (> duration u0) ERR-INVALID-EXPIRATION)
    
    (map-set warranties warranty-id {
      product-name: product-name,
      product-serial: product-serial,
      manufacturer: manufacturer,
      current-holder: holder,
      original-holder: holder,
      issue-date: stacks-block-height,
      expiration-date: expiration,
      coverage-description: coverage-description,
      status: STATUS-ACTIVE,
      transfer-count: u0
    })
    
    (map-set serial-to-warranty product-serial warranty-id)
    (var-set warranty-nonce warranty-id)
    (ok warranty-id)
  )
)

;; Warranty Transfer Functions

(define-public (transfer-warranty (warranty-id uint) (recipient principal))
  (let
    (
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
    )
    (asserts! (is-warranty-holder warranty-id tx-sender) ERR-NOT-WARRANTY-HOLDER)
    (asserts! (is-warranty-active warranty-id) ERR-WARRANTY-EXPIRED)
    (asserts! (not (is-eq tx-sender recipient)) ERR-INVALID-TRANSFER)
    
    (map-set pending-transfers warranty-id {
      from: tx-sender,
      to: recipient,
      initiated-at: stacks-block-height
    })
    
    (ok true)
  )
)

(define-public (accept-warranty-transfer (warranty-id uint))
  (let
    (
      (transfer (unwrap! (map-get? pending-transfers warranty-id) ERR-INVALID-TRANSFER))
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
      (transfer-count (get transfer-count warranty))
    )
    (asserts! (is-eq tx-sender (get to transfer)) ERR-NOT-AUTHORIZED)
    (asserts! (is-warranty-active warranty-id) ERR-WARRANTY-EXPIRED)
    
    ;; Record transfer history
    (map-set transfer-history
      { warranty-id: warranty-id, transfer-index: transfer-count }
      {
        from: (get from transfer),
        to: tx-sender,
        transferred-at: stacks-block-height
      }
    )
    
    ;; Update warranty with new holder
    (map-set warranties warranty-id
      (merge warranty {
        current-holder: tx-sender,
        transfer-count: (+ transfer-count u1)
      })
    )
    
    ;; Clear pending transfer
    (map-delete pending-transfers warranty-id)
    
    (ok true)
  )
)

(define-public (cancel-transfer (warranty-id uint))
  (let
    (
      (transfer (unwrap! (map-get? pending-transfers warranty-id) ERR-INVALID-TRANSFER))
    )
    (asserts! (is-eq tx-sender (get from transfer)) ERR-NOT-AUTHORIZED)
    (ok (map-delete pending-transfers warranty-id))
  )
)

;; Warranty Management

(define-public (void-warranty (warranty-id uint))
  (let
    (
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
    )
    (asserts! (or (is-contract-owner) (is-administrator)) ERR-NOT-AUTHORIZED)
    
    (ok (map-set warranties warranty-id
      (merge warranty { status: STATUS-VOIDED })
    ))
  )
)

(define-public (extend-warranty (warranty-id uint) (additional-duration uint))
  (let
    (
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
      (current-expiration (get expiration-date warranty))
    )
    (asserts! (is-administrator) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status warranty) STATUS-ACTIVE) ERR-WARRANTY-VOIDED)
    (asserts! (> additional-duration u0) ERR-INVALID-EXPIRATION)
    
    (ok (map-set warranties warranty-id
      (merge warranty {
        expiration-date: (+ current-expiration additional-duration)
      })
    ))
  )
)

;; Claim Management

(define-public (file-claim
  (warranty-id uint)
  (description (string-ascii 500))
  (requested-resolution (string-ascii 200))
)
  (let
    (
      (claim-id (+ (var-get claim-nonce) u1))
      (warranty (unwrap! (map-get? warranties warranty-id) ERR-WARRANTY-NOT-FOUND))
      (existing-claims (default-to (list) (map-get? warranty-claims warranty-id)))
    )
    (asserts! (is-warranty-holder warranty-id tx-sender) ERR-NOT-WARRANTY-HOLDER)
    (asserts! (is-warranty-active warranty-id) ERR-WARRANTY-EXPIRED)
    
    (map-set claims claim-id {
      warranty-id: warranty-id,
      claimant: tx-sender,
      filed-at: stacks-block-height,
      description: description,
      requested-resolution: requested-resolution,
      status: CLAIM-PENDING,
      processed-by: none,
      resolution-notes: none
    })
    
    (map-set warranty-claims warranty-id (unwrap-panic (as-max-len? (append existing-claims claim-id) u50)))
    (var-set claim-nonce claim-id)
    
    (ok claim-id)
  )
)

(define-public (process-claim
  (claim-id uint)
  (approve bool)
  (resolution-notes (string-ascii 500))
)
  (let
    (
      (claim (unwrap! (map-get? claims claim-id) ERR-CLAIM-NOT-FOUND))
    )
    (asserts! (is-administrator) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status claim) CLAIM-PENDING) ERR-CLAIM-ALREADY-PROCESSED)
    
    (ok (map-set claims claim-id
      (merge claim {
        status: (if approve CLAIM-APPROVED CLAIM-REJECTED),
        processed-by: (some tx-sender),
        resolution-notes: (some resolution-notes)
      })
    ))
  )
)

;; title: warranty-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

