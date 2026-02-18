;; wilted-vegetables-guilt-quantifier
;; Calculates emotional cost of forgotten produce drawer contents
;; Tracks vegetable purchases and disposal to quantify waste

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-input (err u201))
(define-constant err-not-found (err u202))
(define-constant err-already-disposed (err u203))
(define-constant err-invalid-weight (err u204))
(define-constant err-string-too-long (err u205))

;; Guilt multipliers (higher = more guilt)
(define-constant guilt-multiplier-low u5)
(define-constant guilt-multiplier-medium u10)
(define-constant guilt-multiplier-high u20)
(define-constant days-threshold-low u3)
(define-constant days-threshold-medium u7)

;; Data Variables
(define-data-var total-vegetables-purchased uint u0)
(define-data-var total-vegetables-wasted uint u0)
(define-data-var total-guilt-points uint u0)
(define-data-var total-waste-cost uint u0)
(define-data-var active-users uint u0)

;; Data Maps
(define-map user-vegetable-stats
  principal
  {
    total-purchased: uint,
    total-wasted: uint,
    total-cost: uint,
    waste-cost: uint,
    guilt-index: uint,
    purchase-events: uint,
    disposal-events: uint,
    last-purchase-block: uint,
    last-disposal-block: uint
  }
)

(define-map vegetable-purchases
  { user: principal, purchase-id: uint }
  {
    vegetable-name: (string-ascii 50),
    weight-grams: uint,
    cost: uint,
    purchase-block: uint,
    is-disposed: bool,
    disposal-block: uint,
    disposal-weight: uint
  }
)

(define-map user-purchase-id-counter
  principal
  uint
)

(define-map vegetable-type-stats
  (string-ascii 50)
  {
    total-purchased: uint,
    total-wasted: uint,
    waste-percentage: uint
  }
)

(define-map guilt-entries
  { user: principal, entry-id: uint }
  {
    vegetable-name: (string-ascii 50),
    guilt-points: uint,
    waste-amount: uint,
    block-height: uint,
    days-until-disposal: uint
  }
)

(define-map user-guilt-counter
  principal
  uint
)

;; Private Functions
(define-private (calculate-guilt-points (cost uint) (days uint))
  (let
    (
      (multiplier (if (<= days days-threshold-low)
                    guilt-multiplier-high
                    (if (<= days days-threshold-medium)
                      guilt-multiplier-medium
                      guilt-multiplier-low)))
    )
    (* cost multiplier)
  )
)

(define-private (calculate-days-passed (start-block uint) (end-block uint))
  (/ (- end-block start-block) u144) ;; Assuming ~144 blocks per day
)

(define-private (get-next-purchase-id (user principal))
  (let ((current-id (default-to u0 (map-get? user-purchase-id-counter user))))
    (begin
      (map-set user-purchase-id-counter user (+ current-id u1))
      (+ current-id u1)
    )
  )
)

(define-private (get-next-guilt-id (user principal))
  (let ((current-id (default-to u0 (map-get? user-guilt-counter user))))
    (begin
      (map-set user-guilt-counter user (+ current-id u1))
      (+ current-id u1)
    )
  )
)

(define-private (update-vegetable-type-stats (veg-name (string-ascii 50)) (weight uint) (wasted uint))
  (let
    (
      (current-stats (default-to
        { total-purchased: u0, total-wasted: u0, waste-percentage: u0 }
        (map-get? vegetable-type-stats veg-name)
      ))
      (new-purchased (+ (get total-purchased current-stats) weight))
      (new-wasted (+ (get total-wasted current-stats) wasted))
    )
    (map-set vegetable-type-stats veg-name
      {
        total-purchased: new-purchased,
        total-wasted: new-wasted,
        waste-percentage: (if (is-eq new-purchased u0)
          u0
          (/ (* new-wasted u100) new-purchased)
        )
      }
    )
  )
)

;; Public Functions

;; Record a vegetable purchase
(define-public (record-vegetable-purchase 
  (vegetable-name (string-ascii 50))
  (weight-grams uint)
  (cost uint)
)
  (let
    (
      (user tx-sender)
      (purchase-id (get-next-purchase-id user))
      (current-stats (default-to
        {
          total-purchased: u0,
          total-wasted: u0,
          total-cost: u0,
          waste-cost: u0,
          guilt-index: u0,
          purchase-events: u0,
          disposal-events: u0,
          last-purchase-block: u0,
          last-disposal-block: u0
        }
        (map-get? user-vegetable-stats user)
      ))
    )
    (asserts! (> weight-grams u0) err-invalid-weight)
    (asserts! (> cost u0) err-invalid-input)
    (asserts! (> (len vegetable-name) u0) err-string-too-long)
    
    ;; Record purchase
    (map-set vegetable-purchases
      { user: user, purchase-id: purchase-id }
      {
        vegetable-name: vegetable-name,
        weight-grams: weight-grams,
        cost: cost,
        purchase-block: stacks-block-height,
        is-disposed: false,
        disposal-block: u0,
        disposal-weight: u0
      }
    )
    
    ;; Update user stats
    (map-set user-vegetable-stats user
      (merge current-stats {
        total-purchased: (+ (get total-purchased current-stats) weight-grams),
        total-cost: (+ (get total-cost current-stats) cost),
        purchase-events: (+ (get purchase-events current-stats) u1),
        last-purchase-block: stacks-block-height
      })
    )
    
    ;; Update global stats
    (var-set total-vegetables-purchased (+ (var-get total-vegetables-purchased) weight-grams))
    (if (is-eq (get purchase-events current-stats) u0)
      (var-set active-users (+ (var-get active-users) u1))
      true
    )
    
    ;; Update vegetable type stats
    (update-vegetable-type-stats vegetable-name weight-grams u0)
    
    (ok purchase-id)
  )
)

;; Record vegetable disposal (waste)
(define-public (record-vegetable-disposal 
  (purchase-id uint)
  (disposal-weight uint)
)
  (let
    (
      (user tx-sender)
      (purchase (unwrap! (map-get? vegetable-purchases { user: user, purchase-id: purchase-id }) err-not-found))
      (current-stats (unwrap! (map-get? user-vegetable-stats user) err-not-found))
      (days-passed (calculate-days-passed (get purchase-block purchase) stacks-block-height))
      (guilt-points (calculate-guilt-points (get cost purchase) days-passed))
      (guilt-id (get-next-guilt-id user))
    )
    (asserts! (not (get is-disposed purchase)) err-already-disposed)
    (asserts! (> disposal-weight u0) err-invalid-weight)
    (asserts! (<= disposal-weight (get weight-grams purchase)) err-invalid-weight)
    
    ;; Update purchase record
    (map-set vegetable-purchases
      { user: user, purchase-id: purchase-id }
      (merge purchase {
        is-disposed: true,
        disposal-block: stacks-block-height,
        disposal-weight: disposal-weight
      })
    )
    
    ;; Record guilt entry
    (map-set guilt-entries
      { user: user, entry-id: guilt-id }
      {
        vegetable-name: (get vegetable-name purchase),
        guilt-points: guilt-points,
        waste-amount: disposal-weight,
        block-height: stacks-block-height,
        days-until-disposal: days-passed
      }
    )
    
    ;; Update user stats
    (map-set user-vegetable-stats user
      (merge current-stats {
        total-wasted: (+ (get total-wasted current-stats) disposal-weight),
        waste-cost: (+ (get waste-cost current-stats) (get cost purchase)),
        guilt-index: (+ (get guilt-index current-stats) guilt-points),
        disposal-events: (+ (get disposal-events current-stats) u1),
        last-disposal-block: stacks-block-height
      })
    )
    
    ;; Update global stats
    (var-set total-vegetables-wasted (+ (var-get total-vegetables-wasted) disposal-weight))
    (var-set total-waste-cost (+ (var-get total-waste-cost) (get cost purchase)))
    (var-set total-guilt-points (+ (var-get total-guilt-points) guilt-points))
    
    ;; Update vegetable type stats
    (update-vegetable-type-stats (get vegetable-name purchase) u0 disposal-weight)
    
    (ok guilt-id)
  )
)

;; Mark vegetable as fully consumed (no waste)
(define-public (mark-vegetable-consumed (purchase-id uint))
  (let
    (
      (user tx-sender)
      (purchase (unwrap! (map-get? vegetable-purchases { user: user, purchase-id: purchase-id }) err-not-found))
    )
    (asserts! (not (get is-disposed purchase)) err-already-disposed)
    
    ;; Update purchase as consumed (0 waste)
    (map-set vegetable-purchases
      { user: user, purchase-id: purchase-id }
      (merge purchase {
        is-disposed: true,
        disposal-block: stacks-block-height,
        disposal-weight: u0
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-vegetable-stats user)
)

;; Get purchase details
(define-read-only (get-purchase-details (user principal) (purchase-id uint))
  (map-get? vegetable-purchases { user: user, purchase-id: purchase-id })
)

;; Get guilt entry details
(define-read-only (get-guilt-entry (user principal) (entry-id uint))
  (map-get? guilt-entries { user: user, entry-id: entry-id })
)

;; Get vegetable type statistics
(define-read-only (get-vegetable-stats (vegetable-name (string-ascii 50)))
  (map-get? vegetable-type-stats vegetable-name)
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-vegetables-purchased: (var-get total-vegetables-purchased),
    total-vegetables-wasted: (var-get total-vegetables-wasted),
    total-guilt-points: (var-get total-guilt-points),
    total-waste-cost: (var-get total-waste-cost),
    active-users: (var-get active-users),
    global-waste-percentage: (if (is-eq (var-get total-vegetables-purchased) u0)
      u0
      (/ (* (var-get total-vegetables-wasted) u100) (var-get total-vegetables-purchased))
    )
  })
)

;; Calculate user's guilt index
(define-read-only (get-user-guilt-index (user principal))
  (match (map-get? user-vegetable-stats user)
    stats (ok (get guilt-index stats))
    err-not-found
  )
)

;; Calculate user's waste percentage
(define-read-only (get-user-waste-percentage (user principal))
  (match (map-get? user-vegetable-stats user)
    stats
      (let
        (
          (purchased (get total-purchased stats))
          (wasted (get total-wasted stats))
        )
        (if (is-eq purchased u0)
          (ok u0)
          (ok (/ (* wasted u100) purchased))
        )
      )
    err-not-found
  )
)

;; Get user's financial waste
(define-read-only (get-user-financial-waste (user principal))
  (match (map-get? user-vegetable-stats user)
    stats (ok (get waste-cost stats))
    err-not-found
  )
)

;; Calculate efficiency score (inverse of waste)
(define-read-only (get-user-efficiency-score (user principal))
  (match (map-get? user-vegetable-stats user)
    stats
      (let
        (
          (purchased (get total-purchased stats))
          (wasted (get total-wasted stats))
        )
        (if (is-eq purchased u0)
          (ok u100)
          (ok (- u100 (/ (* wasted u100) purchased)))
        )
      )
    err-not-found
  )
)

;; Get total purchase count for user
(define-read-only (get-user-purchase-count (user principal))
  (match (map-get? user-vegetable-stats user)
    stats (ok (get purchase-events stats))
    err-not-found
  )
)

;; Get total disposal count for user
(define-read-only (get-user-disposal-count (user principal))
  (match (map-get? user-vegetable-stats user)
    stats (ok (get disposal-events stats))
    err-not-found
  )
)
