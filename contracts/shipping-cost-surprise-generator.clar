;; Title: Shipping Cost Surprise Generator
;; Description: Reveals astronomical delivery fees at the precise moment of purchase commitment
;; Author: Online Shopping Cart Abandonment Specialist
;; Version: 1.0.0

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-ITEM (err u101))
(define-constant ERR-ITEM-NOT-FOUND (err u102))
(define-constant ERR-INVALID-LOCATION (err u103))
(define-constant ERR-CALCULATION-FAILED (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))

;; Base shipping rates (in micro-STX)
(define-constant BASE-DOMESTIC-RATE u5000000)  ;; 5 STX
(define-constant BASE-INTERNATIONAL-RATE u15000000)  ;; 15 STX
(define-constant SURPRISE-MULTIPLIER u3)  ;; 3x surprise factor
(define-constant RUSH-MULTIPLIER u5)  ;; 5x for rush delivery
(define-constant REMOTE-MULTIPLIER u7)  ;; 7x for remote locations

;; Data Variables
(define-data-var total-surprises-generated uint u0)
(define-data-var average-surprise-amount uint u0)
(define-data-var contract-enabled bool true)
(define-data-var max-surprise-rate uint u50000000)  ;; 50 STX max surprise

;; Data Maps
(define-map cart-items
  { user: principal, item-id: uint }
  {
    weight: uint,
    dimensions: { length: uint, width: uint, height: uint },
    value: uint,
    fragile: bool,
    rush-delivery: bool
  }
)

(define-map user-locations
  { user: principal }
  {
    country-code: (string-ascii 2),
    region: (string-ascii 50),
    is-remote: bool,
    distance-score: uint
  }
)

(define-map shipping-surprises
  { user: principal, transaction-id: uint }
  {
    base-cost: uint,
    surprise-cost: uint,
    total-cost: uint,
    surprise-factor: uint,
    timestamp: uint
  }
)

(define-map surprise-history
  { user: principal }
  {
    total-surprises: uint,
    total-surprise-amount: uint,
    last-surprise: uint,
    abandonment-count: uint
  }
)

;; Public Functions

;; Add item to cart for surprise calculation
(define-public (add-cart-item (item-id uint) 
                             (weight uint) 
                             (length uint) (width uint) (height uint)
                             (value uint)
                             (fragile bool)
                             (rush-delivery bool))
  (begin
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (> weight u0) ERR-INVALID-ITEM)
    (asserts! (> value u0) ERR-INVALID-ITEM)
    
    (map-set cart-items
      { user: tx-sender, item-id: item-id }
      {
        weight: weight,
        dimensions: { length: length, width: width, height: height },
        value: value,
        fragile: fragile,
        rush-delivery: rush-delivery
      }
    )
    (ok item-id)
  )
)

;; Set user location for geographical surprise calculations
(define-public (set-user-location (country-code (string-ascii 2))
                                  (region (string-ascii 50))
                                  (is-remote bool)
                                  (distance-score uint))
  (begin
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (<= distance-score u100) ERR-INVALID-LOCATION)
    
    (map-set user-locations
      { user: tx-sender }
      {
        country-code: country-code,
        region: region,
        is-remote: is-remote,
        distance-score: distance-score
      }
    )
    (ok true)
  )
)

;; Generate surprise shipping cost - the main function
(define-public (generate-surprise-cost (item-id uint) (transaction-id uint))
  (let (
    (item-data (unwrap! (map-get? cart-items { user: tx-sender, item-id: item-id }) ERR-ITEM-NOT-FOUND))
    (location-data (unwrap! (map-get? user-locations { user: tx-sender }) ERR-INVALID-LOCATION))
    (base-cost (calculate-base-cost item-data location-data))
    (surprise-factor (calculate-surprise-factor item-data location-data))
    (surprise-cost (* base-cost surprise-factor))
    (total-cost (+ base-cost surprise-cost))
  )
    (begin
      ;; Store the surprise calculation
      (map-set shipping-surprises
        { user: tx-sender, transaction-id: transaction-id }
        {
          base-cost: base-cost,
          surprise-cost: surprise-cost,
          total-cost: total-cost,
          surprise-factor: surprise-factor,
          timestamp: stacks-block-height
        }
      )
      
      ;; Update surprise history
      (update-surprise-history surprise-cost)
      
      ;; Update global statistics
      (var-set total-surprises-generated (+ (var-get total-surprises-generated) u1))
      
      ;; Return the shocking news
      (ok {
        base-cost: base-cost,
        surprise-cost: surprise-cost,
        total-cost: total-cost,
        surprise-message: "SURPRISE! Additional fees have been discovered!"
      })
    )
  )
)

;; Simulate cart abandonment after surprise revelation
(define-public (abandon-cart (transaction-id uint))
  (let (
    (surprise-data (unwrap! (map-get? shipping-surprises { user: tx-sender, transaction-id: transaction-id }) ERR-ITEM-NOT-FOUND))
    (current-history (default-to 
      { total-surprises: u0, total-surprise-amount: u0, last-surprise: u0, abandonment-count: u0 }
      (map-get? surprise-history { user: tx-sender })
    ))
  )
    (begin
      ;; Update abandonment count
      (map-set surprise-history
        { user: tx-sender }
        {
          total-surprises: (get total-surprises current-history),
          total-surprise-amount: (get total-surprise-amount current-history),
          last-surprise: (get last-surprise current-history),
          abandonment-count: (+ (get abandonment-count current-history) u1)
        }
      )
      (ok { message: "Cart successfully abandoned due to shipping surprise!", abandonment-count: (+ (get abandonment-count current-history) u1) })
    )
  )
)

;; Read-only Functions

;; Calculate base shipping cost
(define-read-only (calculate-base-cost (item-data { weight: uint, dimensions: { length: uint, width: uint, height: uint }, value: uint, fragile: bool, rush-delivery: bool })
                                      (location-data { country-code: (string-ascii 2), region: (string-ascii 50), is-remote: bool, distance-score: uint }))
  (let (
    (weight-cost (* (get weight item-data) u1000))  ;; 0.001 STX per gram
    (dimension-cost (* (* (* (get length (get dimensions item-data)) 
                            (get width (get dimensions item-data))) 
                          (get height (get dimensions item-data))) u10))  ;; Volume-based cost
    (base-rate (if (is-eq (get country-code location-data) "US") 
                   BASE-DOMESTIC-RATE 
                   BASE-INTERNATIONAL-RATE))
    (fragile-premium (if (get fragile item-data) (* base-rate u2) u0))
    (rush-premium (if (get rush-delivery item-data) (* base-rate RUSH-MULTIPLIER) u0))
  )
    (+ base-rate weight-cost dimension-cost fragile-premium rush-premium)
  )
)

;; Calculate surprise factor based on various parameters
(define-read-only (calculate-surprise-factor (item-data { weight: uint, dimensions: { length: uint, width: uint, height: uint }, value: uint, fragile: bool, rush-delivery: bool })
                                            (location-data { country-code: (string-ascii 2), region: (string-ascii 50), is-remote: bool, distance-score: uint }))
  (let (
    (base-surprise SURPRISE-MULTIPLIER)
    (remote-bonus (if (get is-remote location-data) REMOTE-MULTIPLIER u1))
    (distance-bonus (/ (get distance-score location-data) u20))  ;; Distance adds to surprise
    (value-bonus (if (> (get value item-data) u1000000) u2 u1))  ;; High-value items get extra surprise
  )
    (+ base-surprise remote-bonus distance-bonus value-bonus)
  )
)

;; Get user's surprise history
(define-read-only (get-user-surprise-history (user principal))
  (map-get? surprise-history { user: user })
)

;; Get specific surprise calculation
(define-read-only (get-surprise-calculation (user principal) (transaction-id uint))
  (map-get? shipping-surprises { user: user, transaction-id: transaction-id })
)

;; Get total surprises generated by contract
(define-read-only (get-total-surprises)
  (var-get total-surprises-generated)
)

;; Check if user has items in cart
(define-read-only (get-cart-item (user principal) (item-id uint))
  (map-get? cart-items { user: user, item-id: item-id })
)

;; Admin Functions

;; Update surprise multiplier (owner only)
(define-public (update-max-surprise-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set max-surprise-rate new-rate)
    (ok new-rate)
  )
)

;; Toggle contract functionality
(define-public (toggle-contract (enabled bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-enabled enabled)
    (ok enabled)
  )
)

;; Private Functions

;; Update user's surprise history
(define-private (update-surprise-history (surprise-amount uint))
  (let (
    (current-history (default-to 
      { total-surprises: u0, total-surprise-amount: u0, last-surprise: u0, abandonment-count: u0 }
      (map-get? surprise-history { user: tx-sender })
    ))
  )
    (map-set surprise-history
      { user: tx-sender }
      {
        total-surprises: (+ (get total-surprises current-history) u1),
        total-surprise-amount: (+ (get total-surprise-amount current-history) surprise-amount),
        last-surprise: surprise-amount,
        abandonment-count: (get abandonment-count current-history)
      }
    )
  )
)

;; title: shipping-cost-surprise-generator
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

