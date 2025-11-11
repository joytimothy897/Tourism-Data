;; Tourism Experience Analytics Platform Smart Contract
;; A comprehensive blockchain solution for tourism operators to manage visitor experiences,
;; track real-time capacity and occupancy, collect ratings and reviews, operate loyalty programs,
;; and generate actionable business intelligence through automated analytics and reporting.

;; Error constants for validation and access control
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-DESTINATION-DATA (err u101))
(define-constant ERR-INVALID-VISITOR-DATA (err u102))
(define-constant ERR-RATING-OUT-OF-RANGE (err u103))
(define-constant ERR-DUPLICATE-ENTRY (err u104))
(define-constant ERR-NOT-FOUND (err u105))
(define-constant ERR-INVALID-NUMBER (err u106))
(define-constant ERR-CAPACITY-EXCEEDED (err u107))

;; Platform configuration constants
(define-constant platform-owner tx-sender)
(define-constant maximum-destinations-allowed u100)
(define-constant maximum-entry-fee-limit u1000000)
(define-constant maximum-visit-duration-blocks u86400)
(define-constant loyalty-reward-high-rating u10)
(define-constant loyalty-reward-standard-rating u5)
(define-constant blockchain-blocks-per-day u144)
(define-constant minimum-rating-for-bonus u3)

;; Platform-wide state tracking variables
(define-data-var cumulative-visitor-count uint u0)
(define-data-var cumulative-destination-count uint u0)
(define-data-var cumulative-platform-revenue uint u0)
(define-data-var operational-destination-list (list 100 uint) (list))
(define-data-var destination-id-counter uint u1)
(define-data-var visit-record-id-counter uint u1)

;; Tourism destination data structure with comprehensive metrics
(define-map tourism-destinations
  { destination-identifier: uint }
  {
    destination-name: (string-ascii 100),
    destination-category: (string-ascii 50),
    geographical-location: (string-ascii 100),
    visitor-entry-fee: uint,
    maximum-visitor-capacity: uint,
    current-visitor-occupancy: uint,
    cumulative-visit-count: uint,
    cumulative-destination-revenue: uint,
    average-visitor-rating: uint,
    total-rating-submissions: uint,
    operational-status: bool,
    registration-timestamp: uint
  }
)

;; Visitor profile tracking with behavioral analytics
(define-map visitor-account-profiles
  { visitor-wallet-address: principal }
  {
    total-visit-count: uint,
    total-expenditure-amount: uint,
    preferred-destination-categories: (list 5 (string-ascii 50)),
    most-recent-visit-timestamp: uint,
    accumulated-loyalty-points: uint,
    account-verification-status: bool
  }
)

;; Individual visit transaction records
(define-map visitor-experience-records
  { visit-transaction-id: uint }
  {
    visitor-wallet-address: principal,
    visited-destination-identifier: uint,
    visit-checkin-timestamp: uint,
    visit-duration-blocks: uint,
    payment-amount-received: uint,
    visitor-rating-score: uint,
    visitor-written-review: (optional (string-ascii 500))
  }
)

;; Daily performance analytics by destination
(define-map destination-daily-analytics
  { analytics-date-identifier: uint, destination-identifier: uint }
  {
    daily-visitor-count: uint,
    daily-revenue-amount: uint,
    average-visit-duration: uint,
    average-daily-rating: uint
  }
)

;; Monthly aggregated business reports
(define-map destination-monthly-reports
  { report-year: uint, report-month: uint, destination-identifier: uint }
  {
    monthly-total-visitors: uint,
    monthly-total-revenue: uint,
    monthly-average-rating: uint,
    peak-traffic-day: uint
  }
)

;; Validates text fields have appropriate length for destination names and locations
(define-private (is-valid-long-text (text-content (string-ascii 100)))
  (and (> (len text-content) u0) (<= (len text-content) u100))
)

;; Validates category text has appropriate length
(define-private (is-valid-category-text (category-content (string-ascii 50)))
  (and (> (len category-content) u0) (<= (len category-content) u50))
)

;; Validates review text has appropriate length
(define-private (is-valid-review-text (review-content (string-ascii 500)))
  (and (> (len review-content) u0) (<= (len review-content) u500))
)

;; Safely calculates average with division-by-zero protection
(define-private (calculate-safe-average (sum-value uint) (count-value uint))
  (if (is-eq count-value u0)
    u0
    (/ sum-value count-value)
  )
)

;; Converts block height to day number for date-based analytics
(define-private (convert-block-to-day-number (current-block uint))
  (/ current-block blockchain-blocks-per-day)
)

;; Adds destination to operational tracking list
(define-private (add-to-operational-list (destination-identifier uint))
  (let ((current-operational-list (var-get operational-destination-list)))
    (match (as-max-len? (append current-operational-list destination-identifier) u100)
      updated-operational-list (begin (var-set operational-destination-list updated-operational-list) true)
      false
    )
  )
)

;; Deactivates specified destination using fold iteration
(define-private (deactivate-destination-by-id (destination-identifier uint) (operation-status bool))
  (begin
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record
      (map-set tourism-destinations
        { destination-identifier: destination-identifier }
        (merge destination-record { operational-status: false })
      )
      false
    )
    operation-status
  )
)

;; Reactivates specified destination using fold iteration
(define-private (reactivate-destination-by-id (destination-identifier uint) (operation-status bool))
  (begin
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record
      (map-set tourism-destinations
        { destination-identifier: destination-identifier }
        (merge destination-record { operational-status: true })
      )
      false
    )
    operation-status
  )
)

;; Registers new tourism destination with comprehensive validation
(define-public (register-tourism-destination 
  (destination-name (string-ascii 100))
  (destination-category (string-ascii 50))
  (geographical-location (string-ascii 100))
  (visitor-entry-fee uint)
  (maximum-visitor-capacity uint))
  (let ((new-destination-identifier (var-get destination-id-counter)))
    (asserts! (is-eq tx-sender platform-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-long-text destination-name) ERR-INVALID-DESTINATION-DATA)
    (asserts! (is-valid-category-text destination-category) ERR-INVALID-DESTINATION-DATA)
    (asserts! (is-valid-long-text geographical-location) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> maximum-visitor-capacity u0) ERR-INVALID-NUMBER)
    (asserts! (<= visitor-entry-fee maximum-entry-fee-limit) ERR-INVALID-NUMBER)
    (map-set tourism-destinations
      { destination-identifier: new-destination-identifier }
      {
        destination-name: destination-name,
        destination-category: destination-category,
        geographical-location: geographical-location,
        visitor-entry-fee: visitor-entry-fee,
        maximum-visitor-capacity: maximum-visitor-capacity,
        current-visitor-occupancy: u0,
        cumulative-visit-count: u0,
        cumulative-destination-revenue: u0,
        average-visitor-rating: u0,
        total-rating-submissions: u0,
        operational-status: true,
        registration-timestamp: burn-block-height
      }
    )
    (var-set destination-id-counter (+ new-destination-identifier u1))
    (var-set cumulative-destination-count (+ (var-get cumulative-destination-count) u1))
    (add-to-operational-list new-destination-identifier)
    (ok new-destination-identifier)
  )
)

;; Records visitor experience with automatic analytics updates
(define-public (log-visitor-experience 
  (destination-identifier uint)
  (visit-duration-blocks uint)
  (visitor-rating-score uint)
  (visitor-written-review (optional (string-ascii 500))))
  (let (
    (new-visit-transaction-id (var-get visit-record-id-counter))
    (current-block-timestamp burn-block-height)
    (current-day-number (convert-block-to-day-number current-block-timestamp))
    (destination-record (unwrap! (map-get? tourism-destinations { destination-identifier: destination-identifier }) ERR-INVALID-DESTINATION-DATA))
    (visitor-profile (default-to 
      { total-visit-count: u0, total-expenditure-amount: u0, preferred-destination-categories: (list), most-recent-visit-timestamp: u0, accumulated-loyalty-points: u0, account-verification-status: false }
      (map-get? visitor-account-profiles { visitor-wallet-address: tx-sender })
    ))
    (transaction-payment-amount (get visitor-entry-fee destination-record))
  )
    (asserts! (get operational-status destination-record) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= visitor-rating-score u5) ERR-RATING-OUT-OF-RANGE)
    (asserts! (> visitor-rating-score u0) ERR-RATING-OUT-OF-RANGE)
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= visit-duration-blocks maximum-visit-duration-blocks) ERR-INVALID-NUMBER)
    (asserts! (< (get current-visitor-occupancy destination-record) (get maximum-visitor-capacity destination-record)) ERR-CAPACITY-EXCEEDED)
    (asserts! (match visitor-written-review
      review-content (is-valid-review-text review-content)
      true
    ) ERR-INVALID-DESTINATION-DATA)
    (map-set visitor-experience-records
      { visit-transaction-id: new-visit-transaction-id }
      {
        visitor-wallet-address: tx-sender,
        visited-destination-identifier: destination-identifier,
        visit-checkin-timestamp: current-block-timestamp,
        visit-duration-blocks: visit-duration-blocks,
        payment-amount-received: transaction-payment-amount,
        visitor-rating-score: visitor-rating-score,
        visitor-written-review: visitor-written-review
      }
    )
    (map-set tourism-destinations
      { destination-identifier: destination-identifier }
      (merge destination-record {
        current-visitor-occupancy: (+ (get current-visitor-occupancy destination-record) u1),
        cumulative-visit-count: (+ (get cumulative-visit-count destination-record) u1),
        cumulative-destination-revenue: (+ (get cumulative-destination-revenue destination-record) transaction-payment-amount),
        average-visitor-rating: (calculate-safe-average 
          (+ (* (get average-visitor-rating destination-record) (get total-rating-submissions destination-record)) visitor-rating-score)
          (+ (get total-rating-submissions destination-record) u1)
        ),
        total-rating-submissions: (+ (get total-rating-submissions destination-record) u1)
      })
    )
    (map-set visitor-account-profiles
      { visitor-wallet-address: tx-sender }
      (merge visitor-profile {
        total-visit-count: (+ (get total-visit-count visitor-profile) u1),
        total-expenditure-amount: (+ (get total-expenditure-amount visitor-profile) transaction-payment-amount),
        most-recent-visit-timestamp: current-block-timestamp,
        accumulated-loyalty-points: (+ (get accumulated-loyalty-points visitor-profile) 
          (if (> visitor-rating-score minimum-rating-for-bonus) loyalty-reward-high-rating loyalty-reward-standard-rating))
      })
    )
    (let ((daily-analytics-record (default-to 
      { daily-visitor-count: u0, daily-revenue-amount: u0, average-visit-duration: u0, average-daily-rating: u0 }
      (map-get? destination-daily-analytics { analytics-date-identifier: current-day-number, destination-identifier: destination-identifier })
    )))
      (map-set destination-daily-analytics
        { analytics-date-identifier: current-day-number, destination-identifier: destination-identifier }
        {
          daily-visitor-count: (+ (get daily-visitor-count daily-analytics-record) u1),
          daily-revenue-amount: (+ (get daily-revenue-amount daily-analytics-record) transaction-payment-amount),
          average-visit-duration: (calculate-safe-average 
            (+ (* (get average-visit-duration daily-analytics-record) (get daily-visitor-count daily-analytics-record)) visit-duration-blocks)
            (+ (get daily-visitor-count daily-analytics-record) u1)
          ),
          average-daily-rating: (calculate-safe-average 
            (+ (* (get average-daily-rating daily-analytics-record) (get daily-visitor-count daily-analytics-record)) visitor-rating-score)
            (+ (get daily-visitor-count daily-analytics-record) u1)
          )
        }
      )
    )
    (var-set visit-record-id-counter (+ new-visit-transaction-id u1))
    (var-set cumulative-visitor-count (+ (var-get cumulative-visitor-count) u1))
    (var-set cumulative-platform-revenue (+ (var-get cumulative-platform-revenue) transaction-payment-amount))
    (ok new-visit-transaction-id)
  )
)

;; Processes visitor checkout and updates occupancy tracking
(define-public (process-visitor-checkout (destination-identifier uint))
  (let ((destination-record (unwrap! (map-get? tourism-destinations { destination-identifier: destination-identifier }) ERR-INVALID-DESTINATION-DATA)))
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> (get current-visitor-occupancy destination-record) u0) ERR-NOT-FOUND)
    (map-set tourism-destinations
      { destination-identifier: destination-identifier }
      (merge destination-record {
        current-visitor-occupancy: (- (get current-visitor-occupancy destination-record) u1)
      })
    )
    (ok true)
  )
)

;; Updates destination operational status
(define-public (update-destination-operational-status (destination-identifier uint) (new-operational-status bool))
  (let ((destination-record (unwrap! (map-get? tourism-destinations { destination-identifier: destination-identifier }) ERR-INVALID-DESTINATION-DATA)))
    (asserts! (is-eq tx-sender platform-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (map-set tourism-destinations
      { destination-identifier: destination-identifier }
      (merge destination-record { operational-status: new-operational-status })
    )
    (ok true)
  )
)

;; Grants verification status to visitor account
(define-public (grant-visitor-verification (visitor-wallet-address principal))
  (let ((visitor-profile (unwrap! (map-get? visitor-account-profiles { visitor-wallet-address: visitor-wallet-address }) ERR-INVALID-VISITOR-DATA)))
    (asserts! (is-eq tx-sender platform-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (is-eq visitor-wallet-address platform-owner)) ERR-INVALID-VISITOR-DATA)
    (map-set visitor-account-profiles
      { visitor-wallet-address: visitor-wallet-address }
      (merge visitor-profile { account-verification-status: true })
    )
    (ok true)
  )
)

;; Emergency deactivation of all operational destinations
(define-public (emergency-shutdown-all-destinations)
  (begin
    (asserts! (is-eq tx-sender platform-owner) ERR-UNAUTHORIZED-ACCESS)
    (fold deactivate-destination-by-id (var-get operational-destination-list) true)
    (ok true)
  )
)

;; Emergency reactivation of all destinations
(define-public (emergency-reactivate-all-destinations)
  (begin
    (asserts! (is-eq tx-sender platform-owner) ERR-UNAUTHORIZED-ACCESS)
    (fold reactivate-destination-by-id (var-get operational-destination-list) true)
    (ok true)
  )
)

;; Retrieves complete destination information and metrics
(define-read-only (fetch-destination-details (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (ok (map-get? tourism-destinations { destination-identifier: destination-identifier }))
  )
)

;; Retrieves visitor account profile and statistics
(define-read-only (fetch-visitor-account-profile (visitor-wallet-address principal))
  (map-get? visitor-account-profiles { visitor-wallet-address: visitor-wallet-address })
)

;; Retrieves specific visit transaction record
(define-read-only (fetch-visit-transaction-record (visit-transaction-id uint))
  (begin
    (asserts! (> visit-transaction-id u0) ERR-NOT-FOUND)
    (ok (map-get? visitor-experience-records { visit-transaction-id: visit-transaction-id }))
  )
)

;; Retrieves daily performance analytics for destination
(define-read-only (fetch-daily-performance-metrics (analytics-date-identifier uint) (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> analytics-date-identifier u0) ERR-INVALID-NUMBER)
    (ok (map-get? destination-daily-analytics { analytics-date-identifier: analytics-date-identifier, destination-identifier: destination-identifier }))
  )
)

;; Retrieves monthly business intelligence report
(define-read-only (fetch-monthly-business-report (report-year uint) (report-month uint) (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> report-year u2020) ERR-INVALID-NUMBER)
    (asserts! (and (> report-month u0) (<= report-month u12)) ERR-INVALID-NUMBER)
    (ok (map-get? destination-monthly-reports { report-year: report-year, report-month: report-month, destination-identifier: destination-identifier }))
  )
)

;; Retrieves platform-wide aggregate statistics
(define-read-only (fetch-platform-aggregate-statistics)
  {
    cumulative-visitor-count: (var-get cumulative-visitor-count),
    cumulative-destination-count: (var-get cumulative-destination-count),
    cumulative-platform-revenue: (var-get cumulative-platform-revenue),
    visit-record-id-counter: (var-get visit-record-id-counter),
    destination-id-counter: (var-get destination-id-counter)
  }
)

;; Calculates current occupancy percentage for destination
(define-read-only (calculate-occupancy-percentage (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record (ok (/ (* (get current-visitor-occupancy destination-record) u100) (get maximum-visitor-capacity destination-record)))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Determines visitor loyalty membership tier
(define-read-only (determine-visitor-loyalty-tier (visitor-wallet-address principal))
  (match (map-get? visitor-account-profiles { visitor-wallet-address: visitor-wallet-address })
    visitor-profile 
    (let ((loyalty-points (get accumulated-loyalty-points visitor-profile)))
      (ok (if (>= loyalty-points u100)
        "platinum"
        (if (>= loyalty-points u50)
          "gold"
          (if (>= loyalty-points u20)
            "silver"
            "bronze"
          )
        )
      ))
    )
    ERR-INVALID-VISITOR-DATA
  )
)

;; Calculates weighted popularity score for destination ranking
(define-read-only (calculate-destination-popularity-score (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record 
      (let (
        (visit-count-weight (* (get cumulative-visit-count destination-record) u3))
        (rating-score-weight (* (get average-visitor-rating destination-record) u2))
        (revenue-weight (/ (get cumulative-destination-revenue destination-record) u1000))
      )
        (ok (+ visit-count-weight rating-score-weight revenue-weight))
      )
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Retrieves total visit count for specified destination
(define-read-only (fetch-destination-visit-count (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record (ok (get cumulative-visit-count destination-record))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Generates comprehensive business intelligence report for destination
(define-read-only (generate-comprehensive-business-report (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record
      (ok {
        destination-record: destination-record,
        occupancy-percentage: (unwrap-panic (calculate-occupancy-percentage destination-identifier)),
        popularity-score: (unwrap-panic (calculate-destination-popularity-score destination-identifier)),
        average-revenue-per-visit: (if (> (get cumulative-visit-count destination-record) u0)
          (/ (get cumulative-destination-revenue destination-record) (get cumulative-visit-count destination-record))
          u0
        )
      })
      ERR-INVALID-DESTINATION-DATA
    )
  )
)