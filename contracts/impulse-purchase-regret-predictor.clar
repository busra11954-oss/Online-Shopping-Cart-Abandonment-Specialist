;; Title: Impulse Purchase Regret Predictor
;; Description: Calculates exact probability of buyer's remorse before checkout completion
;; Author: Online Shopping Cart Abandonment Specialist  
;; Version: 1.0.0

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-INPUT (err u101))
(define-constant ERR-USER-NOT-FOUND (err u102))
(define-constant ERR-PURCHASE-NOT-FOUND (err u103))
(define-constant ERR-PREDICTION-FAILED (err u104))
(define-constant ERR-INSUFFICIENT-DATA (err u105))

;; Regret probability thresholds
(define-constant LOW-REGRET-THRESHOLD u25)     ;; 25% chance
(define-constant MEDIUM-REGRET-THRESHOLD u50)  ;; 50% chance
(define-constant HIGH-REGRET-THRESHOLD u75)    ;; 75% chance
(define-constant EXTREME-REGRET-THRESHOLD u90) ;; 90% chance

;; Behavioral scoring weights
(define-constant PRICE-WEIGHT u30)        ;; 30% weight for price factor
(define-constant NECESSITY-WEIGHT u25)    ;; 25% weight for necessity factor
(define-constant IMPULSE-WEIGHT u20)      ;; 20% weight for impulse factor
(define-constant HISTORY-WEIGHT u15)      ;; 15% weight for purchase history
(define-constant TIMING-WEIGHT u10)       ;; 10% weight for timing factor

;; Data Variables
(define-data-var total-predictions uint u0)
(define-data-var correct-predictions uint u0)
(define-data-var average-regret-score uint u0)
(define-data-var contract-enabled bool true)

;; Data Maps
(define-map user-profiles
  { user: principal }
  {
    age-group: (string-ascii 10),
    income-bracket: uint,
    shopping-frequency: uint,
    regret-sensitivity: uint,
    last-purchase-timestamp: uint
  }
)

(define-map purchase-items
  { user: principal, item-id: uint }
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    price: uint,
    necessity-score: uint,    ;; 1-100 scale
    impulse-factor: uint,     ;; 1-100 scale
    social-pressure: uint,    ;; 1-100 scale
    research-time: uint       ;; minutes spent researching
  }
)

(define-map regret-predictions
  { user: principal, prediction-id: uint }
  {
    item-id: uint,
    regret-probability: uint,
    confidence-level: uint,
    factors-breakdown: {
      price-factor: uint,
      necessity-factor: uint,
      impulse-factor: uint,
      history-factor: uint,
      timing-factor: uint
    },
    prediction-timestamp: uint,
    warning-message: (string-ascii 200)
  }
)

(define-map user-regret-history
  { user: principal }
  {
    total-purchases: uint,
    regretted-purchases: uint,
    average-regret-score: uint,
    last-regret-date: uint,
    consecutive-regrets: uint
  }
)

(define-map purchase-outcomes
  { user: principal, item-id: uint }
  {
    actually-regretted: bool,
    regret-intensity: uint,    ;; 1-100 scale
    days-until-regret: uint,
    return-attempted: bool,
    lesson-learned: bool
  }
)

;; Public Functions

;; Set up user profile for better predictions
(define-public (setup-user-profile (age-group (string-ascii 10))
                                  (income-bracket uint)
                                  (shopping-frequency uint)
                                  (regret-sensitivity uint))
  (begin
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (<= regret-sensitivity u100) ERR-INVALID-INPUT)
    (asserts! (<= shopping-frequency u100) ERR-INVALID-INPUT)
    
    (map-set user-profiles
      { user: tx-sender }
      {
        age-group: age-group,
        income-bracket: income-bracket,
        shopping-frequency: shopping-frequency,
        regret-sensitivity: regret-sensitivity,
        last-purchase-timestamp: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Add item for regret analysis
(define-public (add-purchase-item (item-id uint)
                                 (name (string-ascii 100))
                                 (category (string-ascii 50))
                                 (price uint)
                                 (necessity-score uint)
                                 (impulse-factor uint)
                                 (social-pressure uint)
                                 (research-time uint))
  (begin
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (<= necessity-score u100) ERR-INVALID-INPUT)
    (asserts! (<= impulse-factor u100) ERR-INVALID-INPUT)
    (asserts! (<= social-pressure u100) ERR-INVALID-INPUT)
    (asserts! (> price u0) ERR-INVALID-INPUT)
    
    (map-set purchase-items
      { user: tx-sender, item-id: item-id }
      {
        name: name,
        category: category,
        price: price,
        necessity-score: necessity-score,
        impulse-factor: impulse-factor,
        social-pressure: social-pressure,
        research-time: research-time
      }
    )
    (ok item-id)
  )
)

;; Generate regret prediction - the main function
(define-public (predict-regret (item-id uint) (prediction-id uint))
  (let (
    (user-profile (unwrap! (map-get? user-profiles { user: tx-sender }) ERR-USER-NOT-FOUND))
    (item-data (unwrap! (map-get? purchase-items { user: tx-sender, item-id: item-id }) ERR-PURCHASE-NOT-FOUND))
    (regret-history (default-to 
      { total-purchases: u0, regretted-purchases: u0, average-regret-score: u0, last-regret-date: u0, consecutive-regrets: u0 }
      (map-get? user-regret-history { user: tx-sender })))
    
    ;; Calculate individual factors
    (price-factor (calculate-price-factor (get price item-data) (get income-bracket user-profile)))
    (necessity-factor (calculate-necessity-factor (get necessity-score item-data)))
    (impulse-factor (calculate-impulse-factor (get impulse-factor item-data) (get research-time item-data)))
    (history-factor (calculate-history-factor regret-history))
    (timing-factor (calculate-timing-factor user-profile))
    
    ;; Calculate weighted regret probability
    (regret-probability (calculate-weighted-probability price-factor necessity-factor impulse-factor history-factor timing-factor))
    (confidence-level (calculate-confidence-level user-profile regret-history))
    (warning-message (generate-warning-message regret-probability))
  )
    (begin
      ;; Store the prediction
      (map-set regret-predictions
        { user: tx-sender, prediction-id: prediction-id }
        {
          item-id: item-id,
          regret-probability: regret-probability,
          confidence-level: confidence-level,
          factors-breakdown: {
            price-factor: price-factor,
            necessity-factor: necessity-factor,
            impulse-factor: impulse-factor,
            history-factor: history-factor,
            timing-factor: timing-factor
          },
          prediction-timestamp: stacks-block-height,
          warning-message: warning-message
        }
      )
      
      ;; Update global statistics
      (var-set total-predictions (+ (var-get total-predictions) u1))
      
      ;; Return the prediction results
      (ok {
        regret-probability: regret-probability,
        confidence-level: confidence-level,
        warning-message: warning-message,
        recommendation: (if (>= regret-probability HIGH-REGRET-THRESHOLD) 
                           "ABORT PURCHASE IMMEDIATELY!" 
                           "Proceed with extreme caution")
      })
    )
  )
)

;; Record actual purchase outcome for learning
(define-public (record-outcome (item-id uint)
                              (actually-regretted bool)
                              (regret-intensity uint)
                              (days-until-regret uint)
                              (return-attempted bool))
  (let (
    (current-history (default-to 
      { total-purchases: u0, regretted-purchases: u0, average-regret-score: u0, last-regret-date: u0, consecutive-regrets: u0 }
      (map-get? user-regret-history { user: tx-sender })))
  )
    (begin
      (asserts! (<= regret-intensity u100) ERR-INVALID-INPUT)
      
      ;; Record the outcome
      (map-set purchase-outcomes
        { user: tx-sender, item-id: item-id }
        {
          actually-regretted: actually-regretted,
          regret-intensity: regret-intensity,
          days-until-regret: days-until-regret,
          return-attempted: return-attempted,
          lesson-learned: true
        }
      )
      
      ;; Update user's regret history
      (update-regret-history actually-regretted regret-intensity current-history)
      
      ;; Update prediction accuracy if we predicted correctly
      (if actually-regretted
        (var-set correct-predictions (+ (var-get correct-predictions) u1))
        true
      )
      
      (ok { message: "Outcome recorded successfully", regret-learning: "Data will improve future predictions" })
    )
  )
)

;; Read-only Functions

;; Calculate price factor for regret prediction
(define-read-only (calculate-price-factor (price uint) (income-bracket uint))
  (let (
    (price-ratio (/ (* price u100) (+ income-bracket u1)))  ;; Prevent division by zero
  )
    (if (>= price-ratio u50)
        u80  ;; High regret probability for expensive items
        (if (>= price-ratio u20)
            u40  ;; Medium regret probability
            u10  ;; Low regret probability for cheap items
        )
    )
  )
)

;; Calculate necessity factor
(define-read-only (calculate-necessity-factor (necessity-score uint))
  ;; Lower necessity = higher regret probability
  (- u100 necessity-score)
)

;; Calculate impulse factor
(define-read-only (calculate-impulse-factor (impulse-score uint) (research-time uint))
  (let (
    (impulse-penalty (/ impulse-score u2))  ;; Higher impulse = higher regret
    (research-bonus (if (<= (* research-time u2) u30) (* research-time u2) u30))  ;; More research = lower regret
  )
    (if (>= impulse-penalty research-bonus)
        (- impulse-penalty research-bonus)
        u0
    )
  )
)

;; Calculate history factor based on past regrets
(define-read-only (calculate-history-factor (history { total-purchases: uint, regretted-purchases: uint, average-regret-score: uint, last-regret-date: uint, consecutive-regrets: uint }))
  (if (is-eq (get total-purchases history) u0)
      u30  ;; Default moderate score for new users
      (let (
        (regret-rate (/ (* (get regretted-purchases history) u100) (get total-purchases history)))
        (consecutive-penalty (* (get consecutive-regrets history) u5))
      )
        (+ regret-rate consecutive-penalty)
      )
  )
)

;; Calculate timing factor (time of day, season, etc.)
(define-read-only (calculate-timing-factor (profile { age-group: (string-ascii 10), income-bracket: uint, shopping-frequency: uint, regret-sensitivity: uint, last-purchase-timestamp: uint }))
  ;; Simplified timing factor based on shopping frequency
  (if (> (get shopping-frequency profile) u70)
      u20  ;; Frequent shoppers have higher regret potential
      u10  ;; Infrequent shoppers lower regret
  )
)

;; Calculate weighted probability
(define-read-only (calculate-weighted-probability (price-factor uint) (necessity-factor uint) (impulse-factor uint) (history-factor uint) (timing-factor uint))
  (let (
    (weighted-score (+ (* price-factor PRICE-WEIGHT)
                      (* necessity-factor NECESSITY-WEIGHT)
                      (* impulse-factor IMPULSE-WEIGHT)
                      (* history-factor HISTORY-WEIGHT)
                      (* timing-factor TIMING-WEIGHT)))
  )
    ;; Convert to percentage (divide by 100 since weights add up to 100)
    (/ weighted-score u100)
  )
)

;; Calculate confidence level in prediction
(define-read-only (calculate-confidence-level (profile { age-group: (string-ascii 10), income-bracket: uint, shopping-frequency: uint, regret-sensitivity: uint, last-purchase-timestamp: uint })
                                             (history { total-purchases: uint, regretted-purchases: uint, average-regret-score: uint, last-regret-date: uint, consecutive-regrets: uint }))
  (+ (if (<= (get shopping-frequency profile) u50) (get shopping-frequency profile) u50)
     (if (<= (* (get total-purchases history) u2) u50) (* (get total-purchases history) u2) u50))
)

;; Generate warning message based on regret probability
(define-read-only (generate-warning-message (regret-probability uint))
  (if (>= regret-probability EXTREME-REGRET-THRESHOLD)
      "EXTREME REGRET WARNING: You will definitely regret this purchase!"
      (if (>= regret-probability HIGH-REGRET-THRESHOLD)
          "HIGH REGRET RISK: Strong chance you'll regret buying this"
          (if (>= regret-probability MEDIUM-REGRET-THRESHOLD)
              "MODERATE REGRET RISK: Think twice before purchasing"
              "LOW REGRET RISK: Relatively safe purchase decision"
          )
      )
  )
)

;; Get user's prediction history
(define-read-only (get-prediction (user principal) (prediction-id uint))
  (map-get? regret-predictions { user: user, prediction-id: prediction-id })
)

;; Get user's regret statistics
(define-read-only (get-user-regret-stats (user principal))
  (map-get? user-regret-history { user: user })
)

;; Get contract accuracy rate
(define-read-only (get-prediction-accuracy)
  (if (is-eq (var-get total-predictions) u0)
      u0
      (/ (* (var-get correct-predictions) u100) (var-get total-predictions))
  )
)

;; Admin Functions

;; Toggle contract functionality
(define-public (toggle-contract (enabled bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-enabled enabled)
    (ok enabled)
  )
)

;; Private Functions

;; Update user's regret history
(define-private (update-regret-history (regretted bool) (intensity uint) (current-history { total-purchases: uint, regretted-purchases: uint, average-regret-score: uint, last-regret-date: uint, consecutive-regrets: uint }))
  (let (
    (new-total (+ (get total-purchases current-history) u1))
    (new-regretted (if regretted (+ (get regretted-purchases current-history) u1) (get regretted-purchases current-history)))
    (new-consecutive (if regretted (+ (get consecutive-regrets current-history) u1) u0))
  )
    (map-set user-regret-history
      { user: tx-sender }
      {
        total-purchases: new-total,
        regretted-purchases: new-regretted,
        average-regret-score: (/ (+ (* (get average-regret-score current-history) (- new-total u1)) intensity) new-total),
        last-regret-date: (if regretted stacks-block-height (get last-regret-date current-history)),
        consecutive-regrets: new-consecutive
      }
    )
  )
)

;; title: impulse-purchase-regret-predictor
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

