;; title: ride-credit-mint
;; version: 1.0.0
;; summary: Mints and manages transportation ride tokens for campus transit system
;; description: This contract handles the creation, distribution, and management of ride credits.
;;              Administrators can mint tokens, users can purchase credits, transfer them,
;;              and check balances. The system maintains total supply tracking and ensures
;;              proper authorization for minting operations.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-TRANSFER-FAILED (err u103))
(define-constant ERR-MINT-FAILED (err u104))
(define-constant ERR-ALREADY-INITIALIZED (err u105))
(define-constant ERR-NOT-INITIALIZED (err u106))
(define-constant CREDIT-PRICE u1000000) ;; 1 STX per credit in micro-STX

;; Data Variables
(define-data-var total-supply uint u0)
(define-data-var contract-initialized bool false)
(define-data-var admin principal CONTRACT-OWNER)
(define-data-var credits-minted uint u0)
(define-data-var total-transfers uint u0)

;; Data Maps
(define-map credit-balances
  principal
  uint
)

(define-map authorized-minters
  principal
  bool
)

(define-map user-purchase-history
  principal
  {
    total-purchased: uint,
    last-purchase-block: uint
  }
)

(define-map transfer-records
  uint
  {
    from: principal,
    to: principal,
    amount: uint,
    block-height: uint
  }
)

;; Private Functions

(define-private (add-to-balance (user principal) (amount uint))
  (begin
    (map-set credit-balances user 
      (+ (default-to u0 (map-get? credit-balances user)) amount)
    )
    true
  )
)

(define-private (subtract-from-balance (user principal) (amount uint))
  (let
    (
      (current-balance (default-to u0 (map-get? credit-balances user)))
    )
    (if (>= current-balance amount)
      (begin
        (map-set credit-balances user (- current-balance amount))
        (ok true)
      )
      ERR-INSUFFICIENT-BALANCE
    )
  )
)

(define-private (record-transfer (from principal) (to principal) (amount uint))
  (let
    (
      (transfer-id (var-get total-transfers))
    )
    (map-set transfer-records transfer-id
      {
        from: from,
        to: to,
        amount: amount,
        block-height: stacks-block-height
      }
    )
    (var-set total-transfers (+ transfer-id u1))
    transfer-id
  )
)

;; Public Functions

(define-public (initialize)
  (begin
    (asserts! (not (var-get contract-initialized)) ERR-ALREADY-INITIALIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-initialized true)
    (map-set authorized-minters CONTRACT-OWNER true)
    (ok true)
  )
)

(define-public (add-authorized-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (map-set authorized-minters minter true)
    (ok true)
  )
)

(define-public (remove-authorized-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (map-set authorized-minters minter false)
    (ok true)
  )
)

(define-public (mint-credits (recipient principal) (amount uint))
  (begin
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (default-to false (map-get? authorized-minters tx-sender)) ERR-NOT-AUTHORIZED)
    
    (add-to-balance recipient amount)
    (var-set total-supply (+ (var-get total-supply) amount))
    (var-set credits-minted (+ (var-get credits-minted) amount))
    (ok amount)
  )
)

(define-public (purchase-credits (amount uint))
  (let
    (
      (cost (* amount CREDIT-PRICE))
      (current-history (default-to 
        { total-purchased: u0, last-purchase-block: u0 }
        (map-get? user-purchase-history tx-sender)
      ))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer STX payment to contract
    (try! (stx-transfer? cost tx-sender (as-contract tx-sender)))
    
    ;; Add credits to user balance
    (add-to-balance tx-sender amount)
    
    ;; Update purchase history
    (map-set user-purchase-history tx-sender
      {
        total-purchased: (+ (get total-purchased current-history) amount),
        last-purchase-block: stacks-block-height
      }
    )
    
    (var-set total-supply (+ (var-get total-supply) amount))
    (ok amount)
  )
)

(define-public (transfer-credits (recipient principal) (amount uint))
  (begin
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (not (is-eq tx-sender recipient)) ERR-INVALID-AMOUNT)
    
    ;; Subtract from sender
    (try! (subtract-from-balance tx-sender amount))
    
    ;; Add to recipient
    (add-to-balance recipient amount)
    
    ;; Record the transfer
    (record-transfer tx-sender recipient amount)
    
    (ok true)
  )
)

(define-public (burn-credits (amount uint))
  (begin
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Subtract from sender
    (try! (subtract-from-balance tx-sender amount))
    
    ;; Reduce total supply
    (var-set total-supply (- (var-get total-supply) amount))
    
    (ok amount)
  )
)

;; Read-Only Functions

(define-read-only (get-balance (user principal))
  (ok (default-to u0 (map-get? credit-balances user)))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-credit-price)
  (ok CREDIT-PRICE)
)

(define-read-only (is-authorized-minter (minter principal))
  (ok (default-to false (map-get? authorized-minters minter)))
)

(define-read-only (get-purchase-history (user principal))
  (ok (map-get? user-purchase-history user))
)

(define-read-only (get-transfer-record (transfer-id uint))
  (ok (map-get? transfer-records transfer-id))
)

(define-read-only (get-total-transfers)
  (ok (var-get total-transfers))
)

(define-read-only (get-credits-minted)
  (ok (var-get credits-minted))
)

(define-read-only (is-initialized)
  (ok (var-get contract-initialized))
)

(define-read-only (get-admin)
  (ok (var-get admin))
)

