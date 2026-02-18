;; containers-bought-vs-containers-used-ratio
;; Tracks the Pinterest-to-DoorDash conversion rate
;; Monitors meal prep container purchases versus actual usage

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-amount (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-containers (err u104))
(define-constant err-calculation-error (err u105))

;; Data Variables
(define-data-var total-containers-bought uint u0)
(define-data-var total-containers-used uint u0)
(define-data-var total-users uint u0)
(define-data-var global-waste-index uint u0)

;; Data Maps
(define-map user-container-data
  principal
  {
    containers-purchased: uint,
    containers-used: uint,
    total-spent: uint,
    purchase-count: uint,
    usage-count: uint,
    last-purchase-block: uint,
    last-usage-block: uint,
    efficiency-score: uint
  }
)

(define-map purchase-history
  { user: principal, purchase-id: uint }
  {
    amount: uint,
    cost: uint,
    block-height: uint,
    used-count: uint
  }
)

(define-map user-purchase-counter
  principal
  uint
)

(define-map usage-sessions
  { user: principal, session-id: uint }
  {
    containers-used: uint,
    block-height: uint,
    meal-type: (string-ascii 50)
  }
)

(define-map user-session-counter
  principal
  uint
)

;; Private Functions
(define-private (calculate-efficiency (purchased uint) (used uint))
  (if (is-eq purchased u0)
    u0
    (/ (* used u100) purchased)
  )
)

(define-private (calculate-waste-index (purchased uint) (used uint))
  (if (is-eq purchased u0)
    u0
    (* (- purchased used) u10)
  )
)

(define-private (get-user-purchase-id (user principal))
  (default-to u0 (map-get? user-purchase-counter user))
)

(define-private (get-user-session-id (user principal))
  (default-to u0 (map-get? user-session-counter user))
)

(define-private (increment-purchase-id (user principal))
  (let ((current-id (get-user-purchase-id user)))
    (map-set user-purchase-counter user (+ current-id u1))
    (+ current-id u1)
  )
)

(define-private (increment-session-id (user principal))
  (let ((current-id (get-user-session-id user)))
    (map-set user-session-counter user (+ current-id u1))
    (+ current-id u1)
  )
)

;; Public Functions

;; Record a container purchase
(define-public (record-container-purchase (amount uint) (cost uint))
  (let
    (
      (user tx-sender)
      (current-data (default-to
        {
          containers-purchased: u0,
          containers-used: u0,
          total-spent: u0,
          purchase-count: u0,
          usage-count: u0,
          last-purchase-block: u0,
          last-usage-block: u0,
          efficiency-score: u0
        }
        (map-get? user-container-data user)
      ))
      (purchase-id (increment-purchase-id user))
      (new-purchased (+ (get containers-purchased current-data) amount))
      (new-spent (+ (get total-spent current-data) cost))
      (new-purchase-count (+ (get purchase-count current-data) u1))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> cost u0) err-invalid-amount)
    
    ;; Update purchase history
    (map-set purchase-history
      { user: user, purchase-id: purchase-id }
      {
        amount: amount,
        cost: cost,
        block-height: stacks-block-height,
        used-count: u0
      }
    )
    
    ;; Update user data
    (map-set user-container-data user
      (merge current-data {
        containers-purchased: new-purchased,
        total-spent: new-spent,
        purchase-count: new-purchase-count,
        last-purchase-block: stacks-block-height,
        efficiency-score: (calculate-efficiency new-purchased (get containers-used current-data))
      })
    )
    
    ;; Update global stats
    (var-set total-containers-bought (+ (var-get total-containers-bought) amount))
    (if (is-eq (get purchase-count current-data) u0)
      (var-set total-users (+ (var-get total-users) u1))
      true
    )
    
    (ok purchase-id)
  )
)

;; Record container usage
(define-public (record-container-usage (amount uint))
  (let
    (
      (user tx-sender)
      (current-data (unwrap! (map-get? user-container-data user) err-not-found))
      (session-id (increment-session-id user))
      (new-used (+ (get containers-used current-data) amount))
      (new-usage-count (+ (get usage-count current-data) u1))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= new-used (get containers-purchased current-data)) err-insufficient-containers)
    
    ;; Record usage session
    (map-set usage-sessions
      { user: user, session-id: session-id }
      {
        containers-used: amount,
        block-height: stacks-block-height,
        meal-type: "meal-prep"
      }
    )
    
    ;; Update user data
    (map-set user-container-data user
      (merge current-data {
        containers-used: new-used,
        usage-count: new-usage-count,
        last-usage-block: stacks-block-height,
        efficiency-score: (calculate-efficiency (get containers-purchased current-data) new-used)
      })
    )
    
    ;; Update global stats
    (var-set total-containers-used (+ (var-get total-containers-used) amount))
    (var-set global-waste-index 
      (calculate-waste-index (var-get total-containers-bought) (var-get total-containers-used))
    )
    
    (ok session-id)
  )
)

;; Update meal type for a usage session
(define-public (update-meal-type (session-id uint) (meal-type (string-ascii 50)))
  (let
    (
      (user tx-sender)
      (session-data (unwrap! (map-get? usage-sessions { user: user, session-id: session-id }) err-not-found))
    )
    (map-set usage-sessions
      { user: user, session-id: session-id }
      (merge session-data { meal-type: meal-type })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get user container statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-container-data user)
)

;; Get user's efficiency ratio
(define-read-only (get-efficiency-ratio (user principal))
  (match (map-get? user-container-data user)
    data-found (ok (get efficiency-score data-found))
    err-not-found
  )
)

;; Get purchase details
(define-read-only (get-purchase-details (user principal) (purchase-id uint))
  (map-get? purchase-history { user: user, purchase-id: purchase-id })
)

;; Get usage session details
(define-read-only (get-session-details (user principal) (session-id uint))
  (map-get? usage-sessions { user: user, session-id: session-id })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-containers-bought: (var-get total-containers-bought),
    total-containers-used: (var-get total-containers-used),
    total-users: (var-get total-users),
    global-waste-index: (var-get global-waste-index),
    global-efficiency: (calculate-efficiency 
      (var-get total-containers-bought) 
      (var-get total-containers-used)
    )
  })
)

;; Calculate user waste amount
(define-read-only (get-user-waste (user principal))
  (match (map-get? user-container-data user)
    data-found
      (ok (- (get containers-purchased data-found) (get containers-used data-found)))
    err-not-found
  )
)

;; Get user purchase count
(define-read-only (get-purchase-count (user principal))
  (match (map-get? user-container-data user)
    data-found (ok (get purchase-count data-found))
    err-not-found
  )
)

;; Get user total spending
(define-read-only (get-total-spent (user principal))
  (match (map-get? user-container-data user)
    data-found (ok (get total-spent data-found))
    err-not-found
  )
)

;; Calculate cost per used container
(define-read-only (get-cost-per-use (user principal))
  (match (map-get? user-container-data user)
    data-found
      (let
        (
          (used (get containers-used data-found))
          (spent (get total-spent data-found))
        )
        (if (is-eq used u0)
          (ok u0)
          (ok (/ spent used))
        )
      )
    err-not-found
  )
)
