;; title: CaregiverFunds
;; version: 1.0.0
;; summary: Multi-signature wallet for elderly care requiring family and caregiver approval
;; description: This contract manages a multi-sig wallet where family members and caregivers
;; must approve transactions before funds can be released for elderly care expenses.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-signer (err u102))
(define-constant err-not-signer (err u103))
(define-constant err-invalid-threshold (err u104))
(define-constant err-transaction-not-found (err u105))
(define-constant err-already-approved (err u106))
(define-constant err-insufficient-approvals (err u107))
(define-constant err-already-executed (err u108))
(define-constant err-transaction-failed (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-insufficient-balance (err u111))

;; data vars
(define-data-var approval-threshold uint u2)
(define-data-var transaction-nonce uint u0)
(define-data-var signer-count uint u1)

;; data maps
;; Track authorized signers (family members and caregivers)
(define-map signers principal bool)

;; Track pending transactions
(define-map transactions
    uint
    {
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        executed: bool,
        approval-count: uint,
        created-by: principal,
        created-at: uint
    }
)

;; Track who approved which transaction
(define-map transaction-approvals
    { tx-id: uint, signer: principal }
    bool
)

;; Initialize contract owner as first signer
(map-set signers contract-owner true)

;; private functions

;; Check if caller is a valid signer
(define-private (is-signer (account principal))
    (default-to false (map-get? signers account))
)

;; Check if transaction has enough approvals
(define-private (has-sufficient-approvals (tx-id uint))
    (match (map-get? transactions tx-id)
        transaction (>= (get approval-count transaction) (var-get approval-threshold))
        false
    )
)

;; public functions

;; Add a new signer (family member or caregiver)
(define-public (add-signer (new-signer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-signer new-signer)) err-already-signer)
        (map-set signers new-signer true)
        (var-set signer-count (+ (var-get signer-count) u1))
        (ok true)
    )
)

;; Remove a signer
(define-public (remove-signer (signer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-signer signer) err-not-signer)
        (asserts! (not (is-eq signer contract-owner)) err-owner-only)
        (map-delete signers signer)
        (var-set signer-count (- (var-get signer-count) u1))
        (ok true)
    )
)

;; Update the approval threshold
(define-public (set-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (> new-threshold u0) (<= new-threshold (var-get signer-count))) err-invalid-threshold)
        (var-set approval-threshold new-threshold)
        (ok true)
    )
)

;; Deposit STX into the wallet
(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)

;; Propose a new transaction (payment for care services)
(define-public (propose-transaction (recipient principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (tx-id (var-get transaction-nonce))
            (contract-balance (stx-get-balance (as-contract tx-sender)))
        )
        (asserts! (is-signer tx-sender) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount contract-balance) err-insufficient-balance)

        ;; Create the transaction
        (map-set transactions tx-id {
            recipient: recipient,
            amount: amount,
            description: description,
            executed: false,
            approval-count: u0,
            created-by: tx-sender,
            created-at: block-height
        })

        ;; Increment nonce for next transaction
        (var-set transaction-nonce (+ tx-id u1))

        (ok tx-id)
    )
)

;; Approve a pending transaction
(define-public (approve-transaction (tx-id uint))
    (let
        (
            (transaction (unwrap! (map-get? transactions tx-id) err-transaction-not-found))
            (approval-key { tx-id: tx-id, signer: tx-sender })
        )
        (asserts! (is-signer tx-sender) err-not-authorized)
        (asserts! (not (get executed transaction)) err-already-executed)
        (asserts! (is-none (map-get? transaction-approvals approval-key)) err-already-approved)

        ;; Record the approval
        (map-set transaction-approvals approval-key true)

        ;; Increment approval count
        (map-set transactions tx-id
            (merge transaction { approval-count: (+ (get approval-count transaction) u1) })
        )

        (ok true)
    )
)

;; Execute a transaction after sufficient approvals
(define-public (execute-transaction (tx-id uint))
    (let
        (
            (transaction (unwrap! (map-get? transactions tx-id) err-transaction-not-found))
        )
        (asserts! (is-signer tx-sender) err-not-authorized)
        (asserts! (not (get executed transaction)) err-already-executed)
        (asserts! (has-sufficient-approvals tx-id) err-insufficient-approvals)

        ;; Mark as executed
        (map-set transactions tx-id (merge transaction { executed: true }))

        ;; Transfer the funds
        (match (as-contract (stx-transfer? (get amount transaction) tx-sender (get recipient transaction)))
            success (ok true)
            error err-transaction-failed
        )
    )
)

;; Revoke approval (before execution)
(define-public (revoke-approval (tx-id uint))
    (let
        (
            (transaction (unwrap! (map-get? transactions tx-id) err-transaction-not-found))
            (approval-key { tx-id: tx-id, signer: tx-sender })
        )
        (asserts! (is-signer tx-sender) err-not-authorized)
        (asserts! (not (get executed transaction)) err-already-executed)
        (asserts! (is-some (map-get? transaction-approvals approval-key)) err-not-authorized)

        ;; Remove the approval
        (map-delete transaction-approvals approval-key)

        ;; Decrement approval count
        (map-set transactions tx-id
            (merge transaction { approval-count: (- (get approval-count transaction) u1) })
        )

        (ok true)
    )
)

;; read only functions

;; Check if an address is a signer
(define-read-only (is-authorized-signer (account principal))
    (ok (is-signer account))
)

;; Get transaction details
(define-read-only (get-transaction (tx-id uint))
    (ok (map-get? transactions tx-id))
)

;; Check if a signer has approved a transaction
(define-read-only (has-approved (tx-id uint) (signer principal))
    (ok (default-to false (map-get? transaction-approvals { tx-id: tx-id, signer: signer })))
)

;; Get current approval threshold
(define-read-only (get-approval-threshold)
    (ok (var-get approval-threshold))
)

;; Get total number of signers
(define-read-only (get-signer-count)
    (ok (var-get signer-count))
)

;; Get contract balance
(define-read-only (get-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)

;; Get current transaction nonce
(define-read-only (get-transaction-nonce)
    (ok (var-get transaction-nonce))
)

;; Get contract owner
(define-read-only (get-owner)
    (ok contract-owner)
)
