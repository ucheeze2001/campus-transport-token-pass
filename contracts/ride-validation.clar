;; title: ride-validation
;; version: 1.0.0
;; summary: Validates ride usage and deducts credits from user accounts
;; description: This contract manages the validation of transportation rides and ensures
;;              proper deduction of credits. It prevents double-spending through ride tracking,
;;              maintains ride history, and provides various validation mechanisms for different
;;              route types and pricing tiers.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INSUFFICIENT-CREDITS (err u201))
(define-constant ERR-INVALID-RIDE (err u202))
(define-constant ERR-RIDE-ALREADY-USED (err u203))
(define-constant ERR-INVALID-ROUTE (err u204))
(define-constant ERR-VALIDATOR-NOT-REGISTERED (err u205))
(define-constant ERR-NOT-INITIALIZED (err u206))
(define-constant ERR-ALREADY-INITIALIZED (err u207))
(define-constant DEFAULT-RIDE-COST u1)

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var admin principal CONTRACT-OWNER)
(define-data-var total-rides-validated uint u0)
(define-data-var total-credits-spent uint u0)
(define-data-var validation-enabled bool true)

;; Data Maps
(define-map user-credits
  principal
  uint
)

(define-map authorized-validators
  principal
  {
    registered: bool,
    validations-performed: uint
  }
)

(define-map ride-history
  { user: principal, ride-id: uint }
  {
    route-id: uint,
    credits-used: uint,
    validator: principal,
    block-height: uint,
    timestamp: uint
  }
)

(define-map user-ride-count
  principal
  uint
)

(define-map route-pricing
  uint
  {
    cost: uint,
    route-name: (string-ascii 50),
    active: bool
  }
)

(define-map ride-validation-status
  { user: principal, ride-id: uint }
  bool
)

(define-map daily-ride-stats
  { user: principal, day: uint }
  {
    rides-taken: uint,
    credits-spent: uint
  }
)

;; Private Functions

(define-private (get-user-credits (user principal))
  (default-to u0 (map-get? user-credits user))
)

(define-private (deduct-credits (user principal) (amount uint))
  (let
    (
      (current-balance (get-user-credits user))
    )
    (if (>= current-balance amount)
      (begin
        (map-set user-credits user (- current-balance amount))
        (ok true)
      )
      ERR-INSUFFICIENT-CREDITS
    )
  )
)

(define-private (increment-ride-count (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-ride-count user)))
    )
    (map-set user-ride-count user (+ current-count u1))
    (+ current-count u1)
  )
)

(define-private (get-route-cost (route-id uint))
  (match (map-get? route-pricing route-id)
    route-data (if (get active route-data)
                  (ok (get cost route-data))
                  (ok DEFAULT-RIDE-COST))
    (ok DEFAULT-RIDE-COST)
  )
)

(define-private (update-daily-stats (user principal) (credits uint))
  (let
    (
      (day (/ stacks-block-height u144)) ;; Approximate daily blocks
      (current-stats (default-to 
        { rides-taken: u0, credits-spent: u0 }
        (map-get? daily-ride-stats { user: user, day: day })
      ))
    )
    (map-set daily-ride-stats { user: user, day: day }
      {
        rides-taken: (+ (get rides-taken current-stats) u1),
        credits-spent: (+ (get credits-spent current-stats) credits)
      }
    )
    true
  )
)

;; Public Functions

(define-public (initialize)
  (begin
    (asserts! (not (var-get contract-initialized)) ERR-ALREADY-INITIALIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-initialized true)
    (map-set authorized-validators CONTRACT-OWNER { registered: true, validations-performed: u0 })
    (ok true)
  )
)

(define-public (register-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (map-set authorized-validators validator 
      { registered: true, validations-performed: u0 }
    )
    (ok true)
  )
)

(define-public (unregister-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (match (map-get? authorized-validators validator)
      validator-data (begin
        (map-set authorized-validators validator 
          { registered: false, validations-performed: (get validations-performed validator-data) }
        )
        (ok true)
      )
      ERR-VALIDATOR-NOT-REGISTERED
    )
  )
)

(define-public (add-credits (user principal) (amount uint))
  (let
    (
      (current-balance (get-user-credits user))
    )
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (map-set user-credits user (+ current-balance amount))
    (ok true)
  )
)

(define-public (set-route-pricing (route-id uint) (cost uint) (route-name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (map-set route-pricing route-id
      {
        cost: cost,
        route-name: route-name,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (deactivate-route (route-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (match (map-get? route-pricing route-id)
      route-data (begin
        (map-set route-pricing route-id
          {
            cost: (get cost route-data),
            route-name: (get route-name route-data),
            active: false
          }
        )
        (ok true)
      )
      ERR-INVALID-ROUTE
    )
  )
)

(define-public (validate-ride (user principal) (route-id uint))
  (let
    (
      (validator-info (map-get? authorized-validators tx-sender))
      (ride-id (default-to u0 (map-get? user-ride-count user)))
      (ride-cost-result (get-route-cost route-id))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (var-get validation-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (is-some validator-info) ERR-VALIDATOR-NOT-REGISTERED)
    (asserts! (get registered (unwrap-panic validator-info)) ERR-VALIDATOR-NOT-REGISTERED)
    
    (match (map-get? ride-validation-status { user: user, ride-id: ride-id })
      already-used ERR-RIDE-ALREADY-USED
      (let
        (
          (ride-cost (unwrap! ride-cost-result ERR-INVALID-ROUTE))
        )
        ;; Deduct credits from user
        (try! (deduct-credits user ride-cost))
        
        ;; Record ride in history
        (map-set ride-history { user: user, ride-id: ride-id }
          {
            route-id: route-id,
            credits-used: ride-cost,
            validator: tx-sender,
            block-height: stacks-block-height,
            timestamp: stacks-block-height
          }
        )
        
        ;; Mark ride as used
        (map-set ride-validation-status { user: user, ride-id: ride-id } true)
        
        ;; Increment counters
        (increment-ride-count user)
        (var-set total-rides-validated (+ (var-get total-rides-validated) u1))
        (var-set total-credits-spent (+ (var-get total-credits-spent) ride-cost))
        
        ;; Update validator stats
        (map-set authorized-validators tx-sender
          {
            registered: true,
            validations-performed: (+ (get validations-performed (unwrap-panic validator-info)) u1)
          }
        )
        
        ;; Update daily stats
        (update-daily-stats user ride-cost)
        
        (ok ride-id)
      )
    )
  )
)

(define-public (toggle-validation (enabled bool))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (var-set validation-enabled enabled)
    (ok enabled)
  )
)

;; Read-Only Functions

(define-read-only (get-credits (user principal))
  (ok (get-user-credits user))
)

(define-read-only (get-ride-history (user principal) (ride-id uint))
  (ok (map-get? ride-history { user: user, ride-id: ride-id }))
)

(define-read-only (get-user-total-rides (user principal))
  (ok (default-to u0 (map-get? user-ride-count user)))
)

(define-read-only (get-route-info (route-id uint))
  (ok (map-get? route-pricing route-id))
)

(define-read-only (is-validator (validator principal))
  (match (map-get? authorized-validators validator)
    validator-data (ok (get registered validator-data))
    (ok false)
  )
)

(define-read-only (get-validator-stats (validator principal))
  (ok (map-get? authorized-validators validator))
)

(define-read-only (get-total-rides-validated)
  (ok (var-get total-rides-validated))
)

(define-read-only (get-total-credits-spent)
  (ok (var-get total-credits-spent))
)

(define-read-only (is-ride-used (user principal) (ride-id uint))
  (ok (default-to false (map-get? ride-validation-status { user: user, ride-id: ride-id })))
)

(define-read-only (get-daily-stats (user principal) (day uint))
  (ok (map-get? daily-ride-stats { user: user, day: day }))
)

(define-read-only (is-validation-enabled)
  (ok (var-get validation-enabled))
)

(define-read-only (is-initialized)
  (ok (var-get contract-initialized))
)

