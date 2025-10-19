;; Urban Mobility Share Platform Smart Contract
;; A decentralized peer-to-peer bicycle rental marketplace enabling bike owners to list their bikes
;; and users to rent them across multiple cities with automated payment processing and location tracking

;; Authorization and permission error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-OWNER-PERMISSION-REQUIRED (err u101))

;; Bike and rental operation error codes
(define-constant ERR-BICYCLE-NOT-FOUND (err u102))
(define-constant ERR-BICYCLE-UNAVAILABLE (err u103))
(define-constant ERR-BICYCLE-CURRENTLY-RENTED (err u104))
(define-constant ERR-BICYCLE-ALREADY-REGISTERED (err u105))

;; Payment and financial error codes
(define-constant ERR-INSUFFICIENT-PAYMENT-AMOUNT (err u106))
(define-constant ERR-INSUFFICIENT-USER-BALANCE (err u107))
(define-constant ERR-PAYMENT-TRANSFER-FAILED (err u108))

;; Rental management error codes
(define-constant ERR-RENTAL-RECORD-NOT-FOUND (err u109))
(define-constant ERR-RENTAL-NOT-CURRENTLY-ACTIVE (err u110))
(define-constant ERR-RENTAL-PERIOD-EXPIRED (err u111))
(define-constant ERR-INVALID-RENTAL-DURATION (err u112))

;; Location and infrastructure error codes
(define-constant ERR-CITY-NOT-REGISTERED (err u113))
(define-constant ERR-STATION-NOT-FOUND (err u114))
(define-constant ERR-INVALID-GEOGRAPHIC-COORDINATES (err u115))

;; System state error codes
(define-constant ERR-SYSTEM-MAINTENANCE-MODE (err u116))
(define-constant ERR-INVALID-INPUT-PARAMETERS (err u117))
(define-constant ERR-INVALID-BICYCLE-CATEGORY (err u118))

;; Platform operational parameters
(define-constant platform-administrator tx-sender)
(define-constant maximum-rental-period-minutes u1440)
(define-constant minimum-rental-period-minutes u15)
(define-constant standard-hourly-rate-microstx u1000000)
(define-constant security-deposit-amount-microstx u5000000)
(define-constant maximum-coordinate-value u360000)
(define-constant maximum-hourly-rate-microstx u1000000000)
(define-constant maximum-station-bicycle-capacity u1000)
(define-constant maximum-city-fee-percent u50)

;; Global system state tracking variables
(define-data-var next-available-bicycle-id uint u1)
(define-data-var next-available-rental-id uint u1)
(define-data-var platform-paused-status bool false)
(define-data-var total-registered-bicycles uint u0)
(define-data-var total-completed-rentals uint u0)

;; Bicycle inventory data structure storing all bike information
(define-map bicycle-registry uint {
    bicycle-owner: principal,
    category-type: (string-ascii 20),
    operating-city: (string-ascii 30),
    current-station-id: uint,
    geographic-latitude: uint,
    geographic-longitude: uint,
    rental-rate-per-hour: uint,
    currently-available: bool,
    under-maintenance: bool,
    lifetime-rental-count: uint,
    registration-block-height: uint
})

;; Rental transaction records with complete trip information
(define-map rental-transaction-records uint {
    rented-bicycle-id: uint,
    renting-user: principal,
    rental-start-block: uint,
    rental-end-block: (optional uint),
    planned-duration-minutes: uint,
    calculated-total-cost: uint,
    security-deposit-held: uint,
    transaction-status: (string-ascii 10),
    pickup-latitude: uint,
    pickup-longitude: uint,
    dropoff-latitude: (optional uint),
    dropoff-longitude: (optional uint)
})

;; City infrastructure and operational configuration
(define-map city-operations-registry (string-ascii 30) {
    city-active-status: bool,
    registered-bicycle-count: uint,
    registered-station-count: uint,
    city-base-rental-rate: uint,
    city-platform-fee-percent: uint
})

;; Bicycle docking station infrastructure mapping
(define-map station-infrastructure-map uint {
    parent-city: (string-ascii 30),
    station-display-name: (string-ascii 50),
    station-latitude: uint,
    station-longitude: uint,
    maximum-bicycle-capacity: uint,
    current-bicycle-count: uint,
    station-operational-status: bool
})

;; User activity and behavior tracking
(define-map user-activity-statistics principal {
    lifetime-rental-count: uint,
    lifetime-expenditure-microstx: uint,
    active-rental-id: (optional uint),
    user-reputation-score: uint,
    most-recent-rental-id: (optional uint)
})

;; Bicycle owner financial and operational statistics
(define-map owner-financial-statistics principal {
    owned-bicycle-count: uint,
    lifetime-earnings-microstx: uint,
    currently-rented-bicycle-count: uint
})

;; Validates that city name is not empty
(define-private (is-valid-city-name (city-name (string-ascii 30)))
    (> (len city-name) u0)
)

;; Validates that station name is not empty
(define-private (is-valid-station-name (station-name (string-ascii 50)))
    (> (len station-name) u0)
)

;; Validates that bicycle category type is not empty
(define-private (is-valid-bicycle-category (category (string-ascii 20)))
    (> (len category) u0)
)

;; Validates rental rate is within acceptable bounds
(define-private (is-valid-rental-rate (rate-amount uint))
    (and (> rate-amount u0) (<= rate-amount maximum-hourly-rate-microstx))
)

;; Validates station capacity is within limits
(define-private (is-valid-station-capacity (capacity-value uint))
    (and (> capacity-value u0) (<= capacity-value maximum-station-bicycle-capacity))
)

;; Validates city fee percentage is within maximum threshold
(define-private (is-valid-fee-percentage (fee-percent uint))
    (<= fee-percent maximum-city-fee-percent)
)

;; Validates that identifier is a positive non-zero value
(define-private (is-valid-identifier (identifier-value uint))
    (> identifier-value u0)
)

;; Retrieves complete bicycle information by unique identifier
(define-read-only (get-bicycle-details (bicycle-id uint))
    (map-get? bicycle-registry bicycle-id)
)

;; Retrieves complete rental transaction details by rental identifier
(define-read-only (get-rental-transaction-details (rental-id uint))
    (map-get? rental-transaction-records rental-id)
)

;; Retrieves city operational configuration and statistics
(define-read-only (get-city-operational-info (city-name (string-ascii 30)))
    (map-get? city-operations-registry city-name)
)

;; Retrieves station infrastructure details and capacity
(define-read-only (get-station-infrastructure-info (station-id uint))
    (map-get? station-infrastructure-map station-id)
)

;; Retrieves user rental history and reputation metrics
(define-read-only (get-user-activity-metrics (user-principal principal))
    (map-get? user-activity-statistics user-principal)
)

;; Retrieves bicycle owner earnings and portfolio statistics
(define-read-only (get-owner-financial-metrics (owner-principal principal))
    (map-get? owner-financial-statistics owner-principal)
)

;; Calculates total rental cost based on duration and bicycle hourly rate
(define-read-only (calculate-total-rental-cost (bicycle-id uint) (duration-in-minutes uint))
    (match (map-get? bicycle-registry bicycle-id)
        bicycle-record 
        (let ((hourly-rate-microstx (get rental-rate-per-hour bicycle-record))
              (billable-hours (/ (+ duration-in-minutes u59) u60)))
            (ok (* billable-hours hourly-rate-microstx)))
        ERR-BICYCLE-NOT-FOUND
    )
)

;; Validates geographic coordinates are within acceptable global range
(define-read-only (are-coordinates-valid (latitude-value uint) (longitude-value uint))
    (and (<= latitude-value maximum-coordinate-value) (<= longitude-value maximum-coordinate-value))
)

;; Returns comprehensive platform statistics and operational metrics
(define-read-only (get-platform-statistics)
    {
        total-bicycles: (var-get total-registered-bicycles),
        total-rentals: (var-get total-completed-rentals),
        next-bike-id: (var-get next-available-bicycle-id),
        next-rental-id: (var-get next-available-rental-id),
        platform-paused: (var-get platform-paused-status)
    }
)

;; Registers a new city in the platform with base rates and fee structure
(define-public (register-new-city (city-name (string-ascii 30)) (base-rate uint) (fee-percentage uint))
    (let ((validated-city city-name)
          (validated-rate base-rate)
          (validated-fee fee-percentage))
        (asserts! (is-eq tx-sender platform-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-city-name validated-city) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-rental-rate validated-rate) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-fee-percentage validated-fee) ERR-INVALID-INPUT-PARAMETERS)
        (map-set city-operations-registry validated-city {
            city-active-status: true,
            registered-bicycle-count: u0,
            registered-station-count: u0,
            city-base-rental-rate: validated-rate,
            city-platform-fee-percent: validated-fee
        })
        (ok validated-city)
    )
)

;; Creates a new bicycle docking station within a registered city
(define-public (create-docking-station (station-id uint) (city-name (string-ascii 30)) (station-name (string-ascii 50)) 
                           (latitude uint) (longitude uint) (capacity uint))
    (let ((validated-station-id station-id)
          (validated-city city-name)
          (validated-name station-name)
          (validated-latitude latitude)
          (validated-longitude longitude)
          (validated-capacity capacity))
        (asserts! (is-eq tx-sender platform-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-identifier validated-station-id) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-city-name validated-city) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-station-name validated-name) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid validated-latitude validated-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        (asserts! (is-valid-station-capacity validated-capacity) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-some (map-get? city-operations-registry validated-city)) ERR-CITY-NOT-REGISTERED)
        (map-set station-infrastructure-map validated-station-id {
            parent-city: validated-city,
            station-display-name: validated-name,
            station-latitude: validated-latitude,
            station-longitude: validated-longitude,
            maximum-bicycle-capacity: validated-capacity,
            current-bicycle-count: u0,
            station-operational-status: true
        })
        (match (map-get? city-operations-registry validated-city)
            city-record
            (map-set city-operations-registry validated-city 
                (merge city-record {registered-station-count: (+ (get registered-station-count city-record) u1)}))
            false
        )
        (ok validated-station-id)
    )
)

;; Registers a new bicycle for rental with location and pricing details
(define-public (register-bicycle-for-rental (bicycle-category (string-ascii 20)) (city-name (string-ascii 30)) 
                             (station-id uint) (latitude uint) (longitude uint) (hourly-rate uint))
    (let ((bicycle-id (var-get next-available-bicycle-id))
          (validated-category bicycle-category)
          (validated-city city-name)
          (validated-station-id station-id)
          (validated-latitude latitude)
          (validated-longitude longitude)
          (validated-hourly-rate hourly-rate))
        (asserts! (not (var-get platform-paused-status)) ERR-SYSTEM-MAINTENANCE-MODE)
        (asserts! (is-valid-bicycle-category validated-category) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-city-name validated-city) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-identifier validated-station-id) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid validated-latitude validated-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        (asserts! (is-valid-rental-rate validated-hourly-rate) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-some (map-get? city-operations-registry validated-city)) ERR-CITY-NOT-REGISTERED)
        (asserts! (is-some (map-get? station-infrastructure-map validated-station-id)) ERR-STATION-NOT-FOUND)
        (asserts! (is-none (map-get? bicycle-registry bicycle-id)) ERR-BICYCLE-ALREADY-REGISTERED)
        
        (map-set bicycle-registry bicycle-id {
            bicycle-owner: tx-sender,
            category-type: validated-category,
            operating-city: validated-city,
            current-station-id: validated-station-id,
            geographic-latitude: validated-latitude,
            geographic-longitude: validated-longitude,
            rental-rate-per-hour: validated-hourly-rate,
            currently-available: true,
            under-maintenance: false,
            lifetime-rental-count: u0,
            registration-block-height: block-height
        })
        
        (var-set next-available-bicycle-id (+ bicycle-id u1))
        (var-set total-registered-bicycles (+ (var-get total-registered-bicycles) u1))
        
        (match (map-get? city-operations-registry validated-city)
            city-record
            (map-set city-operations-registry validated-city 
                (merge city-record {registered-bicycle-count: (+ (get registered-bicycle-count city-record) u1)}))
            false
        )
        
        (match (map-get? station-infrastructure-map validated-station-id)
            station-record
            (map-set station-infrastructure-map validated-station-id 
                (merge station-record {current-bicycle-count: (+ (get current-bicycle-count station-record) u1)}))
            false
        )
        
        (match (map-get? owner-financial-statistics tx-sender)
            existing-stats
            (map-set owner-financial-statistics tx-sender 
                (merge existing-stats {owned-bicycle-count: (+ (get owned-bicycle-count existing-stats) u1)}))
            (map-set owner-financial-statistics tx-sender 
                {owned-bicycle-count: u1, lifetime-earnings-microstx: u0, currently-rented-bicycle-count: u0})
        )
        
        (ok bicycle-id)
    )
)

;; Initiates a bicycle rental transaction with payment and location tracking
(define-public (initiate-bicycle-rental (bicycle-id uint) (duration-minutes uint) (pickup-latitude uint) (pickup-longitude uint))
    (let ((rental-id (var-get next-available-rental-id))
          (current-block block-height)
          (validated-bicycle-id bicycle-id)
          (validated-duration duration-minutes)
          (validated-pickup-latitude pickup-latitude)
          (validated-pickup-longitude pickup-longitude))
        (asserts! (not (var-get platform-paused-status)) ERR-SYSTEM-MAINTENANCE-MODE)
        (asserts! (is-valid-identifier validated-bicycle-id) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid validated-pickup-latitude validated-pickup-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        (asserts! (and (>= validated-duration minimum-rental-period-minutes) 
                      (<= validated-duration maximum-rental-period-minutes)) ERR-INVALID-RENTAL-DURATION)
        
        (match (map-get? bicycle-registry validated-bicycle-id)
            bicycle-record
            (begin
                (asserts! (get currently-available bicycle-record) ERR-BICYCLE-UNAVAILABLE)
                (asserts! (not (get under-maintenance bicycle-record)) ERR-SYSTEM-MAINTENANCE-MODE)
                
                (match (calculate-total-rental-cost validated-bicycle-id validated-duration)
                    rental-cost
                    (let ((total-payment-required (+ rental-cost security-deposit-amount-microstx)))
                        
                        (map-set rental-transaction-records rental-id {
                            rented-bicycle-id: validated-bicycle-id,
                            renting-user: tx-sender,
                            rental-start-block: current-block,
                            rental-end-block: none,
                            planned-duration-minutes: validated-duration,
                            calculated-total-cost: rental-cost,
                            security-deposit-held: security-deposit-amount-microstx,
                            transaction-status: "active",
                            pickup-latitude: validated-pickup-latitude,
                            pickup-longitude: validated-pickup-longitude,
                            dropoff-latitude: none,
                            dropoff-longitude: none
                        })
                        
                        (map-set bicycle-registry validated-bicycle-id (merge bicycle-record {
                            currently-available: false,
                            lifetime-rental-count: (+ (get lifetime-rental-count bicycle-record) u1)
                        }))
                        
                        (var-set next-available-rental-id (+ rental-id u1))
                        (var-set total-completed-rentals (+ (var-get total-completed-rentals) u1))
                        
                        (match (map-get? user-activity-statistics tx-sender)
                            existing-stats
                            (map-set user-activity-statistics tx-sender (merge existing-stats {
                                active-rental-id: (some rental-id),
                                lifetime-rental-count: (+ (get lifetime-rental-count existing-stats) u1)
                            }))
                            (map-set user-activity-statistics tx-sender {
                                lifetime-rental-count: u1,
                                lifetime-expenditure-microstx: u0,
                                active-rental-id: (some rental-id),
                                user-reputation-score: u100,
                                most-recent-rental-id: none
                            })
                        )
                        
                        (match (map-get? owner-financial-statistics (get bicycle-owner bicycle-record))
                            owner-stats
                            (map-set owner-financial-statistics (get bicycle-owner bicycle-record) 
                                (merge owner-stats {currently-rented-bicycle-count: (+ (get currently-rented-bicycle-count owner-stats) u1)}))
                            false
                        )
                        
                        (ok rental-id)
                    )
                    error-code
                    (err error-code)
                )
            )
            ERR-BICYCLE-NOT-FOUND
        )
    )
)

;; Completes an active rental transaction with final location and payment settlement
(define-public (complete-bicycle-rental (rental-id uint) (dropoff-latitude uint) (dropoff-longitude uint))
    (let ((current-block block-height)
          (validated-rental-id rental-id)
          (validated-dropoff-latitude dropoff-latitude)
          (validated-dropoff-longitude dropoff-longitude))
        (asserts! (is-valid-identifier validated-rental-id) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid validated-dropoff-latitude validated-dropoff-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        
        (match (map-get? rental-transaction-records validated-rental-id)
            rental-record
            (begin
                (asserts! (is-eq (get renting-user rental-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
                (asserts! (is-eq (get transaction-status rental-record) "active") ERR-RENTAL-NOT-CURRENTLY-ACTIVE)
                
                (map-set rental-transaction-records validated-rental-id (merge rental-record {
                    rental-end-block: (some current-block),
                    transaction-status: "completed",
                    dropoff-latitude: (some validated-dropoff-latitude),
                    dropoff-longitude: (some validated-dropoff-longitude)
                }))
                
                (match (map-get? bicycle-registry (get rented-bicycle-id rental-record))
                    bicycle-record
                    (map-set bicycle-registry (get rented-bicycle-id rental-record) (merge bicycle-record {
                        currently-available: true,
                        geographic-latitude: validated-dropoff-latitude,
                        geographic-longitude: validated-dropoff-longitude
                    }))
                    false
                )
                
                (match (map-get? user-activity-statistics tx-sender)
                    user-stats
                    (map-set user-activity-statistics tx-sender (merge user-stats {
                        active-rental-id: none,
                        lifetime-expenditure-microstx: (+ (get lifetime-expenditure-microstx user-stats) (get calculated-total-cost rental-record)),
                        most-recent-rental-id: (some validated-rental-id)
                    }))
                    false
                )
                
                (match (map-get? bicycle-registry (get rented-bicycle-id rental-record))
                    bicycle-record
                    (match (map-get? owner-financial-statistics (get bicycle-owner bicycle-record))
                        owner-stats
                        (map-set owner-financial-statistics (get bicycle-owner bicycle-record) (merge owner-stats {
                            lifetime-earnings-microstx: (+ (get lifetime-earnings-microstx owner-stats) (get calculated-total-cost rental-record)),
                            currently-rented-bicycle-count: (- (get currently-rented-bicycle-count owner-stats) u1)
                        }))
                        false
                    )
                    false
                )
                
                (ok validated-rental-id)
            )
            ERR-RENTAL-RECORD-NOT-FOUND
        )
    )
)

;; Toggles maintenance status for bicycle owner to manage bike availability
(define-public (toggle-bicycle-maintenance-status (bicycle-id uint))
    (let ((validated-bicycle-id bicycle-id))
        (asserts! (is-valid-identifier validated-bicycle-id) ERR-INVALID-INPUT-PARAMETERS)
        (match (map-get? bicycle-registry validated-bicycle-id)
            bicycle-record
            (begin
                (asserts! (is-eq (get bicycle-owner bicycle-record) tx-sender) ERR-OWNER-PERMISSION-REQUIRED)
                (asserts! (get currently-available bicycle-record) ERR-BICYCLE-CURRENTLY-RENTED)
                (map-set bicycle-registry validated-bicycle-id (merge bicycle-record {
                    under-maintenance: (not (get under-maintenance bicycle-record))
                }))
                (ok (not (get under-maintenance bicycle-record)))
            )
            ERR-BICYCLE-NOT-FOUND
        )
    )
)

;; Updates bicycle geographic location and station assignment for repositioning
(define-public (relocate-bicycle-to-station (bicycle-id uint) (new-latitude uint) (new-longitude uint) (new-station-id uint))
    (let ((validated-bicycle-id bicycle-id)
          (validated-new-latitude new-latitude)
          (validated-new-longitude new-longitude)
          (validated-new-station-id new-station-id))
        (asserts! (is-valid-identifier validated-bicycle-id) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid validated-new-latitude validated-new-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        (asserts! (is-valid-identifier validated-new-station-id) ERR-INVALID-INPUT-PARAMETERS)
        (match (map-get? bicycle-registry validated-bicycle-id)
            bicycle-record
            (begin
                (asserts! (is-eq (get bicycle-owner bicycle-record) tx-sender) ERR-OWNER-PERMISSION-REQUIRED)
                (asserts! (get currently-available bicycle-record) ERR-BICYCLE-CURRENTLY-RENTED)
                (asserts! (is-some (map-get? station-infrastructure-map validated-new-station-id)) ERR-STATION-NOT-FOUND)
                
                (match (map-get? station-infrastructure-map (get current-station-id bicycle-record))
                    previous-station
                    (map-set station-infrastructure-map (get current-station-id bicycle-record) 
                        (merge previous-station {current-bicycle-count: (- (get current-bicycle-count previous-station) u1)}))
                    false
                )
                
                (match (map-get? station-infrastructure-map validated-new-station-id)
                    destination-station
                    (map-set station-infrastructure-map validated-new-station-id 
                        (merge destination-station {current-bicycle-count: (+ (get current-bicycle-count destination-station) u1)}))
                    false
                )
                
                (map-set bicycle-registry validated-bicycle-id (merge bicycle-record {
                    geographic-latitude: validated-new-latitude,
                    geographic-longitude: validated-new-longitude,
                    current-station-id: validated-new-station-id
                }))
                (ok true)
            )
            ERR-BICYCLE-NOT-FOUND
        )
    )
)

;; Administrative control to pause or resume platform operations during emergencies
(define-public (toggle-platform-operational-status)
    (begin
        (asserts! (is-eq tx-sender platform-administrator) ERR-UNAUTHORIZED-ACCESS)
        (var-set platform-paused-status (not (var-get platform-paused-status)))
        (ok (var-get platform-paused-status))
    )
)

;; Administrative function to adjust city base rental rates for market conditions
(define-public (adjust-city-rental-rate (city-name (string-ascii 30)) (new-base-rate uint))
    (let ((validated-city city-name)
          (validated-rate new-base-rate))
        (asserts! (is-eq tx-sender platform-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-city-name validated-city) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-rental-rate validated-rate) ERR-INVALID-INPUT-PARAMETERS)
        (match (map-get? city-operations-registry validated-city)
            city-record
            (begin
                (map-set city-operations-registry validated-city (merge city-record {city-base-rental-rate: validated-rate}))
                (ok validated-rate)
            )
            ERR-CITY-NOT-REGISTERED
        )
    )
)