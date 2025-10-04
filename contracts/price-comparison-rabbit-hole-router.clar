;; Title: Price Comparison Rabbit Hole Router
;; Description: Opens 47 tabs of competitor sites, ensuring comprehensive decision-making paralysis
;; Author: Online Shopping Cart Abandonment Specialist
;; Version: 1.0.0

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-PRODUCT (err u101))
(define-constant ERR-PRODUCT-NOT-FOUND (err u102))
(define-constant ERR-SITE-LIMIT-EXCEEDED (err u103))
(define-constant ERR-COMPARISON-FAILED (err u104))
(define-constant ERR-PARALYSIS-INCOMPLETE (err u105))

;; Comparison site limits and thresholds
(define-constant MAX-COMPARISON-SITES u47)  ;; The magic number for perfect paralysis
(define-constant MIN-PRICE-DIFFERENCE u100)  ;; Minimum price difference to cause confusion
(define-constant PARALYSIS-THRESHOLD u5)  ;; Number of comparisons needed for paralysis
(define-constant MAX-TAB-DEPTH u10)  ;; Maximum recursive comparison depth

;; Site categories for comprehensive comparison
(define-constant CATEGORY-GENERAL u1)
(define-constant CATEGORY-SPECIALTY u2)
(define-constant CATEGORY-DISCOUNT u3)
(define-constant CATEGORY-LUXURY u4)
(define-constant CATEGORY-AUCTION u5)

;; Data Variables
(define-data-var total-comparisons-generated uint u0)
(define-data-var total-paralysis-events uint u0)
(define-data-var average-tabs-opened uint u0)
(define-data-var contract-enabled bool true)
(define-data-var paralysis-success-rate uint u0)

;; Data Maps
(define-map comparison-products
  { user: principal, product-id: uint }
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    base-price: uint,
    brand: (string-ascii 50),
    model: (string-ascii 50),
    features: (list 10 (string-ascii 50))
  }
)

(define-map comparison-sites
  { site-id: uint }
  {
    name: (string-ascii 50),
    url: (string-ascii 200),
    category: uint,
    reliability-score: uint,  ;; 1-100 scale
    price-variance: uint,     ;; How much prices vary from base
    loading-time: uint,       ;; Simulated loading time
    tab-spawn-rate: uint      ;; How many additional tabs this site opens
  }
)

(define-map user-comparison-sessions
  { user: principal, session-id: uint }
  {
    product-id: uint,
    sites-visited: (list 47 uint),
    prices-found: (list 47 uint),
    tabs-opened: uint,
    comparison-depth: uint,
    paralysis-achieved: bool,
    session-start: uint,
    session-duration: uint
  }
)

(define-map user-paralysis-stats
  { user: principal }
  {
    total-sessions: uint,
    successful-paralysis: uint,
    average-tabs-per-session: uint,
    longest-session: uint,
    decision-avoidance-score: uint
  }
)

(define-map price-variations
  { product-id: uint, site-id: uint }
  {
    original-price: uint,
    displayed-price: uint,
    discount-percentage: uint,
    shipping-cost: uint,
    total-cost: uint,
    availability: bool,
    delivery-time: uint
  }
)

;; Public Functions

;; Add product for comparison routing
(define-public (add-comparison-product (product-id uint)
                                      (name (string-ascii 100))
                                      (category (string-ascii 50))
                                      (base-price uint)
                                      (brand (string-ascii 50))
                                      (model (string-ascii 50))
                                      (features (list 10 (string-ascii 50))))
  (begin
    (asserts! (var-get contract-enabled) ERR-UNAUTHORIZED)
    (asserts! (> base-price u0) ERR-INVALID-PRODUCT)
    (asserts! (> (len name) u0) ERR-INVALID-PRODUCT)
    
    (map-set comparison-products
      { user: tx-sender, product-id: product-id }
      {
        name: name,
        category: category,
        base-price: base-price,
        brand: brand,
        model: model,
        features: features
      }
    )
    (ok product-id)
  )
)

;; Initialize comparison sites (would be called by admin)
(define-public (add-comparison-site (site-id uint)
                                   (name (string-ascii 50))
                                   (url (string-ascii 200))
                                   (category uint)
                                   (reliability-score uint)
                                   (price-variance uint)
                                   (loading-time uint)
                                   (tab-spawn-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= reliability-score u100) ERR-INVALID-PRODUCT)
    (asserts! (<= price-variance u100) ERR-INVALID-PRODUCT)
    
    (map-set comparison-sites
      { site-id: site-id }
      {
        name: name,
        url: url,
        category: category,
        reliability-score: reliability-score,
        price-variance: price-variance,
        loading-time: loading-time,
        tab-spawn-rate: tab-spawn-rate
      }
    )
    (ok site-id)
  )
)

;; Start price comparison rabbit hole - the main function
(define-public (start-comparison-rabbit-hole (product-id uint) (session-id uint))
  (let (
    (product-data (unwrap! (map-get? comparison-products { user: tx-sender, product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
    (sites-to-visit (generate-site-list (get category product-data)))
    (initial-tabs u1)
  )
    (begin
      ;; Initialize the comparison session
      (map-set user-comparison-sessions
        { user: tx-sender, session-id: session-id }
        {
          product-id: product-id,
          sites-visited: sites-to-visit,
          prices-found: (list),
          tabs-opened: initial-tabs,
          comparison-depth: u0,
          paralysis-achieved: false,
          session-start: stacks-block-height,
          session-duration: u0
        }
      )
      
      ;; Start the recursive tab opening process
      (let ((tab-explosion-result (simulate-tab-explosion product-data sites-to-visit)))
        (begin
          ;; Update session with results
          (update-comparison-session session-id tab-explosion-result)
          
          ;; Check if paralysis achieved
          (let ((paralysis-achieved (>= (get tabs-opened tab-explosion-result) PARALYSIS-THRESHOLD)))
            (begin
              (if paralysis-achieved
                (var-set total-paralysis-events (+ (var-get total-paralysis-events) u1))
                true
              )
              
              ;; Update global statistics
              (var-set total-comparisons-generated (+ (var-get total-comparisons-generated) u1))
              
              (ok {
                tabs-opened: (get tabs-opened tab-explosion-result),
                sites-visited: (len (get sites-visited tab-explosion-result)),
                paralysis-achieved: paralysis-achieved,
                estimated-decision-delay: (* (get tabs-opened tab-explosion-result) u10),
                abandonment-probability: (calculate-abandonment-probability (get tabs-opened tab-explosion-result))
              })
            )
          )
        )
      )
    )
  )
)

;; Record decision outcome after comparison session
(define-public (record-decision-outcome (session-id uint) 
                                       (decision-made bool)
                                       (time-spent uint)
                                       (purchased bool))
  (let (
    (session-data (unwrap! (map-get? user-comparison-sessions { user: tx-sender, session-id: session-id }) ERR-PRODUCT-NOT-FOUND))
    (current-stats (default-to
      { total-sessions: u0, successful-paralysis: u0, average-tabs-per-session: u0, longest-session: u0, decision-avoidance-score: u0 }
      (map-get? user-paralysis-stats { user: tx-sender })))
  )
    (begin
      ;; Update session with final outcome
      (map-set user-comparison-sessions
        { user: tx-sender, session-id: session-id }
        (merge session-data { session-duration: time-spent })
      )
      
      ;; Update user's paralysis statistics
      (update-paralysis-stats current-stats session-data decision-made time-spent)
      
      (ok {
        message: "Decision outcome recorded",
        paralysis-effectiveness: (if decision-made "Low - decision made" "High - decision avoided"),
        recommended-tabs: (if purchased u0 (+ (get tabs-opened session-data) u10))
      })
    )
  )
)

;; Simulate additional tab explosion during comparison
(define-public (trigger-tab-explosion (session-id uint) (additional-sites uint))
  (let (
    (session-data (unwrap! (map-get? user-comparison-sessions { user: tx-sender, session-id: session-id }) ERR-PRODUCT-NOT-FOUND))
    (current-tabs (get tabs-opened session-data))
    (new-tabs (+ current-tabs additional-sites))
  )
    (begin
      (asserts! (<= new-tabs MAX-COMPARISON-SITES) ERR-SITE-LIMIT-EXCEEDED)
      
      ;; Update session with additional tabs
      (map-set user-comparison-sessions
        { user: tx-sender, session-id: session-id }
        (merge session-data { tabs-opened: new-tabs, comparison-depth: (+ (get comparison-depth session-data) u1) })
      )
      
      (ok {
        new-tab-count: new-tabs,
        paralysis-level: (calculate-paralysis-level new-tabs),
        recommendation: (if (>= new-tabs (* PARALYSIS-THRESHOLD u3)) "Perfect decision paralysis achieved!" "Need more tabs for optimal confusion")
      })
    )
  )
)

;; Read-only Functions

;; Generate list of sites to visit based on product category
(define-read-only (generate-site-list (category (string-ascii 50)))
  ;; Simplified - returns first 47 site IDs
  ;; In real implementation, would filter by category
  (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20
        u21 u22 u23 u24 u25 u26 u27 u28 u29 u30 u31 u32 u33 u34 u35 u36 u37 u38 u39 u40
        u41 u42 u43 u44 u45 u46 u47)
)

;; Simulate tab explosion and price comparison chaos
(define-read-only (simulate-tab-explosion (product { name: (string-ascii 100), category: (string-ascii 50), base-price: uint, brand: (string-ascii 50), model: (string-ascii 50), features: (list 10 (string-ascii 50)) })
                                         (sites (list 47 uint)))
  {
    sites-visited: sites,
    prices-found: (generate-price-variations (get base-price product) (len sites)),
    tabs-opened: (+ (len sites) u47),  ;; Simplified calculation: base sites plus additional tabs
    comparison-depth: (if (<= (/ (len sites) u5) MAX-TAB-DEPTH) (/ (len sites) u5) MAX-TAB-DEPTH)
  }
)

;; Calculate how many tabs a site spawns
(define-read-only (calculate-tab-spawn (site-id uint))
  ;; Simplified calculation - each site spawns 1-3 additional tabs
  (+ u1 (mod site-id u3))
)

;; Generate price variations for confusion
(define-read-only (generate-price-variations (base-price uint) (num-sites uint))
  ;; Simplified - generates list of varied prices
  (list 
    (calculate-varied-price base-price u1) (calculate-varied-price base-price u2) (calculate-varied-price base-price u3)
    (calculate-varied-price base-price u4) (calculate-varied-price base-price u5) (calculate-varied-price base-price u6)
    (calculate-varied-price base-price u7) (calculate-varied-price base-price u8) (calculate-varied-price base-price u9)
    (calculate-varied-price base-price u10) (calculate-varied-price base-price u11) (calculate-varied-price base-price u12)
    (calculate-varied-price base-price u13) (calculate-varied-price base-price u14) (calculate-varied-price base-price u15)
    (calculate-varied-price base-price u16) (calculate-varied-price base-price u17) (calculate-varied-price base-price u18)
    (calculate-varied-price base-price u19) (calculate-varied-price base-price u20) (calculate-varied-price base-price u21)
    (calculate-varied-price base-price u22) (calculate-varied-price base-price u23) (calculate-varied-price base-price u24)
    (calculate-varied-price base-price u25) (calculate-varied-price base-price u26) (calculate-varied-price base-price u27)
    (calculate-varied-price base-price u28) (calculate-varied-price base-price u29) (calculate-varied-price base-price u30)
    (calculate-varied-price base-price u31) (calculate-varied-price base-price u32) (calculate-varied-price base-price u33)
    (calculate-varied-price base-price u34) (calculate-varied-price base-price u35) (calculate-varied-price base-price u36)
    (calculate-varied-price base-price u37) (calculate-varied-price base-price u38) (calculate-varied-price base-price u39)
    (calculate-varied-price base-price u40) (calculate-varied-price base-price u41) (calculate-varied-price base-price u42)
    (calculate-varied-price base-price u43) (calculate-varied-price base-price u44) (calculate-varied-price base-price u45)
    (calculate-varied-price base-price u46) (calculate-varied-price base-price u47)
  )
)

;; Calculate varied price for confusion
(define-read-only (calculate-varied-price (base-price uint) (variation-factor uint))
  (let (
    (variance (mod (* base-price variation-factor) u1000))  ;; Create price variance
    (is-higher (is-eq (mod variation-factor u2) u0))  ;; Alternate higher/lower
  )
    (if is-higher
        (+ base-price variance)
        (if (> base-price variance)
            (- base-price variance)
            base-price
        )
    )
  )
)

;; Calculate abandonment probability based on tabs opened
(define-read-only (calculate-abandonment-probability (tabs-opened uint))
  (let (
    (base-probability u20)  ;; 20% base abandonment rate
    (tab-factor (* tabs-opened u2))  ;; Each tab adds 2% abandonment probability
    (total-probability (+ base-probability tab-factor))
  )
    (if (<= total-probability u95) total-probability u95)  ;; Cap at 95% probability
  )
)

;; Calculate current paralysis level
(define-read-only (calculate-paralysis-level (tabs-opened uint))
  (if (>= tabs-opened (* PARALYSIS-THRESHOLD u4))
      "EXTREME PARALYSIS"
      (if (>= tabs-opened (* PARALYSIS-THRESHOLD u2))
          "HIGH PARALYSIS"
          (if (>= tabs-opened PARALYSIS-THRESHOLD)
              "MODERATE PARALYSIS"
              "INSUFFICIENT PARALYSIS"
          )
      )
  )
)

;; Get user's comparison session
(define-read-only (get-comparison-session (user principal) (session-id uint))
  (map-get? user-comparison-sessions { user: user, session-id: session-id })
)

;; Get user's paralysis statistics
(define-read-only (get-user-paralysis-stats (user principal))
  (map-get? user-paralysis-stats { user: user })
)

;; Get comparison site information
(define-read-only (get-comparison-site (site-id uint))
  (map-get? comparison-sites { site-id: site-id })
)

;; Get global paralysis success rate
(define-read-only (get-paralysis-success-rate)
  (if (is-eq (var-get total-comparisons-generated) u0)
      u0
      (/ (* (var-get total-paralysis-events) u100) (var-get total-comparisons-generated))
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

;; Update paralysis threshold
(define-public (update-paralysis-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> new-threshold u0) ERR-INVALID-PRODUCT)
    ;; Note: In a real implementation, this would update the constant
    ;; For now, just return success
    (ok new-threshold)
  )
)

;; Private Functions

;; Update comparison session with results
(define-private (update-comparison-session (session-id uint) (results { sites-visited: (list 47 uint), prices-found: (list 47 uint), tabs-opened: uint, comparison-depth: uint }))
  (let (
    (current-session (unwrap-panic (map-get? user-comparison-sessions { user: tx-sender, session-id: session-id })))
  )
    (map-set user-comparison-sessions
      { user: tx-sender, session-id: session-id }
      {
        product-id: (get product-id current-session),
        sites-visited: (get sites-visited results),
        prices-found: (get prices-found results),
        tabs-opened: (get tabs-opened results),
        comparison-depth: (get comparison-depth results),
        paralysis-achieved: (>= (get tabs-opened results) PARALYSIS-THRESHOLD),
        session-start: (get session-start current-session),
        session-duration: (get session-duration current-session)
      }
    )
  )
)

;; Update user's paralysis statistics
(define-private (update-paralysis-stats (current-stats { total-sessions: uint, successful-paralysis: uint, average-tabs-per-session: uint, longest-session: uint, decision-avoidance-score: uint })
                                       (session-data { product-id: uint, sites-visited: (list 47 uint), prices-found: (list 47 uint), tabs-opened: uint, comparison-depth: uint, paralysis-achieved: bool, session-start: uint, session-duration: uint })
                                       (decision-made bool)
                                       (time-spent uint))
  (let (
    (new-total-sessions (+ (get total-sessions current-stats) u1))
    (new-successful-paralysis (if (and (get paralysis-achieved session-data) (not decision-made))
                                  (+ (get successful-paralysis current-stats) u1)
                                  (get successful-paralysis current-stats)))
    (new-average-tabs (/ (+ (* (get average-tabs-per-session current-stats) (get total-sessions current-stats))
                           (get tabs-opened session-data))
                        new-total-sessions))
  )
    (map-set user-paralysis-stats
      { user: tx-sender }
      {
        total-sessions: new-total-sessions,
        successful-paralysis: new-successful-paralysis,
        average-tabs-per-session: new-average-tabs,
        longest-session: (if (>= (get longest-session current-stats) time-spent) (get longest-session current-stats) time-spent),
        decision-avoidance-score: (if decision-made
                                     (if (>= (get decision-avoidance-score current-stats) u5) (- (get decision-avoidance-score current-stats) u5) u0)
                                     (+ (get decision-avoidance-score current-stats) u10))
      }
    )
  )
)

;; title: price-comparison-rabbit-hole-router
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

