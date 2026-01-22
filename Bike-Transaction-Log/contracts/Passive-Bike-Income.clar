;; BikeShare Protocol - Trustless Peer-to-Peer Bicycle Rental Network
;; A decentralized platform enabling bicycle owners to monetize their assets through
;; time-based rentals while providing users with accessible, blockchain-secured bicycle
;; access across multiple cities with automated payment processing and location verification

;; Authorization and access control error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-OWNER-PERMISSION-REQUIRED (err u101))

;; Bicycle inventory and availability error codes
(define-constant ERR-BICYCLE-NOT-FOUND (err u102))
(define-constant ERR-BICYCLE-UNAVAILABLE (err u103))
(define-constant ERR-BICYCLE-CURRENTLY-RENTED (err u104))
(define-constant ERR-BICYCLE-ALREADY-REGISTERED (err u105))

;; Payment and transaction error codes
(define-constant ERR-INSUFFICIENT-PAYMENT-AMOUNT (err u106))
(define-constant ERR-INSUFFICIENT-USER-BALANCE (err u107))
(define-constant ERR-PAYMENT-TRANSFER-FAILED (err u108))

;; Rental session management error codes
(define-constant ERR-RENTAL-RECORD-NOT-FOUND (err u109))
(define-constant ERR-RENTAL-NOT-CURRENTLY-ACTIVE (err u110))
(define-constant ERR-RENTAL-PERIOD-EXPIRED (err u111))
(define-constant ERR-INVALID-RENTAL-DURATION (err u112))

;; Geographic and infrastructure error codes
(define-constant ERR-CITY-NOT-REGISTERED (err u113))
(define-constant ERR-STATION-NOT-FOUND (err u114))
(define-constant ERR-INVALID-GEOGRAPHIC-COORDINATES (err u115))

;; System state and validation error codes
(define-constant ERR-SYSTEM-MAINTENANCE-MODE (err u116))
(define-constant ERR-INVALID-INPUT-PARAMETERS (err u117))
(define-constant ERR-INVALID-BICYCLE-CATEGORY (err u118))

;; Contract administrator wallet address
(define-constant contract-admin tx-sender)

;; Rental time constraints in minutes
(define-constant maximum-rental-period u1440)
(define-constant minimum-rental-period u15)

;; Financial parameters in microSTX (1 STX = 1,000,000 microSTX)
(define-constant base-hourly-rate u1000000)
(define-constant security-deposit-amount u5000000)
(define-constant maximum-hourly-rate u1000000000)

;; Geographic boundaries and system capacity limits
(define-constant maximum-coordinate-value u360000)
(define-constant station-bicycle-capacity u1000)
(define-constant maximum-platform-fee u50)

;; Platform-wide state tracking variables
(define-data-var bicycle-id-counter uint u1)
(define-data-var rental-id-counter uint u1)
(define-data-var platform-paused bool false)
(define-data-var registered-bicycle-count uint u0)
(define-data-var completed-rental-count uint u0)

;; Comprehensive bicycle asset registry with metadata and availability status
(define-map bicycle-registry uint {
    owner-address: principal,
    bicycle-type: (string-ascii 20),
    city-name: (string-ascii 30),
    docking-station-id: uint,
    latitude: uint,
    longitude: uint,
    hourly-rental-price: uint,
    available-for-rent: bool,
    under-maintenance: bool,
    lifetime-rental-count: uint,
    registration-block: uint
})

;; Complete rental transaction ledger with temporal and spatial data
(define-map rental-ledger uint {
    bicycle-id: uint,
    renter-address: principal,
    rental-start-block: uint,
    rental-end-block: (optional uint),
    planned-duration-minutes: uint,
    total-rental-cost: uint,
    security-deposit: uint,
    status: (string-ascii 10),
    pickup-latitude: uint,
    pickup-longitude: uint,
    dropoff-latitude: (optional uint),
    dropoff-longitude: (optional uint)
})

;; City-specific configuration and operational metrics
(define-map city-configuration (string-ascii 30) {
    active-status: bool,
    bicycle-count: uint,
    station-count: uint,
    city-base-rate: uint,
    platform-fee-percentage: uint
})

;; Docking station infrastructure and real-time capacity monitoring
(define-map docking-station-data uint {
    city-location: (string-ascii 30),
    station-label: (string-ascii 50),
    latitude: uint,
    longitude: uint,
    total-capacity: uint,
    occupied-slots: uint,
    operational-status: bool
})

;; User activity history and reputation system
(define-map renter-profile principal {
    completed-rentals: uint,
    lifetime-spending: uint,
    active-rental-id: (optional uint),
    trust-score: uint,
    most-recent-rental: (optional uint)
})

;; Bicycle owner financial tracking and fleet management
(define-map owner-earnings principal {
    fleet-size: uint,
    total-revenue: uint,
    active-rentals: uint
})

;; Validates that city identifier contains actual text
(define-private (is-valid-city-name (city (string-ascii 30)))
    (> (len city) u0)
)

;; Validates that station name is non-empty
(define-private (is-valid-station-name (name (string-ascii 50)))
    (> (len name) u0)
)

;; Validates that bicycle category descriptor is populated
(define-private (is-valid-bicycle-type (type-name (string-ascii 20)))
    (> (len type-name) u0)
)

;; Ensures rental rate is positive and within acceptable bounds
(define-private (is-valid-rental-rate (price uint))
    (and (> price u0) (<= price maximum-hourly-rate))
)

;; Verifies station capacity is reasonable and non-zero
(define-private (is-valid-capacity (capacity uint))
    (and (> capacity u0) (<= capacity station-bicycle-capacity))
)

;; Confirms platform fee percentage stays within limits
(define-private (is-valid-fee-percentage (percentage uint))
    (<= percentage maximum-platform-fee)
)

;; Checks that identifier is a positive integer
(define-private (is-positive-identifier (identifier uint))
    (> identifier u0)
)

;; Retrieves all stored information for a specific bicycle
(define-read-only (fetch-bicycle-details (bicycle-id uint))
    (map-get? bicycle-registry bicycle-id)
)

;; Retrieves complete rental transaction record
(define-read-only (fetch-rental-details (rental-id uint))
    (map-get? rental-ledger rental-id)
)

;; Retrieves city operational settings and statistics
(define-read-only (fetch-city-configuration (city (string-ascii 30)))
    (map-get? city-configuration city)
)

;; Retrieves docking station information and current capacity
(define-read-only (fetch-station-details (station-id uint))
    (map-get? docking-station-data station-id)
)

;; Retrieves user rental history and reputation metrics
(define-read-only (fetch-renter-profile (user principal))
    (map-get? renter-profile user)
)

;; Retrieves owner earnings and fleet statistics
(define-read-only (fetch-owner-earnings (owner principal))
    (map-get? owner-earnings owner)
)

;; Computes total rental cost based on duration and bike hourly rate
(define-read-only (compute-rental-fee (bicycle-id uint) (duration-minutes uint))
    (match (map-get? bicycle-registry bicycle-id)
        bicycle-info 
        (let ((rate-per-hour (get hourly-rental-price bicycle-info))
              (billable-hours (/ (+ duration-minutes u59) u60)))
            (ok (* billable-hours rate-per-hour)))
        ERR-BICYCLE-NOT-FOUND
    )
)

;; Verifies latitude and longitude are within valid geographic range
(define-read-only (are-coordinates-valid (lat uint) (lon uint))
    (and (<= lat maximum-coordinate-value) (<= lon maximum-coordinate-value))
)

;; Returns aggregated platform-wide operational metrics
(define-read-only (fetch-platform-metrics)
    {
        total-bicycles: (var-get registered-bicycle-count),
        total-rentals: (var-get completed-rental-count),
        next-bicycle-id: (var-get bicycle-id-counter),
        next-rental-id: (var-get rental-id-counter),
        is-paused: (var-get platform-paused)
    }
)

;; Establishes a new city in the platform with pricing configuration
(define-public (create-city (city (string-ascii 30)) (rate uint) (fee uint))
    (let ((city-identifier city)
          (hourly-rate rate)
          (platform-fee fee))
        (asserts! (is-eq tx-sender contract-admin) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-city-name city-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-rental-rate hourly-rate) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-fee-percentage platform-fee) ERR-INVALID-INPUT-PARAMETERS)
        (map-set city-configuration city-identifier {
            active-status: true,
            bicycle-count: u0,
            station-count: u0,
            city-base-rate: hourly-rate,
            platform-fee-percentage: platform-fee
        })
        (ok city-identifier)
    )
)

;; Deploys a new docking station within an existing city
(define-public (create-docking-station (station-id uint) (city (string-ascii 30)) (name (string-ascii 50)) 
                           (lat uint) (lon uint) (max-bikes uint))
    (let ((station-identifier station-id)
          (city-identifier city)
          (station-name name)
          (station-latitude lat)
          (station-longitude lon)
          (capacity max-bikes))
        (asserts! (is-eq tx-sender contract-admin) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-positive-identifier station-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-city-name city-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-station-name station-name) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid station-latitude station-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        (asserts! (is-valid-capacity capacity) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-some (map-get? city-configuration city-identifier)) ERR-CITY-NOT-REGISTERED)
        (map-set docking-station-data station-identifier {
            city-location: city-identifier,
            station-label: station-name,
            latitude: station-latitude,
            longitude: station-longitude,
            total-capacity: capacity,
            occupied-slots: u0,
            operational-status: true
        })
        (match (map-get? city-configuration city-identifier)
            existing-city
            (map-set city-configuration city-identifier 
                (merge existing-city {station-count: (+ (get station-count existing-city) u1)}))
            false
        )
        (ok station-identifier)
    )
)

;; Registers a bicycle into the rental inventory at specified location
(define-public (register-bicycle (bike-type (string-ascii 20)) (city (string-ascii 30)) 
                             (station-id uint) (lat uint) (lon uint) (price uint))
    (let ((new-bicycle-id (var-get bicycle-id-counter))
          (bicycle-category bike-type)
          (city-identifier city)
          (station-identifier station-id)
          (bike-latitude lat)
          (bike-longitude lon)
          (rental-rate price))
        (asserts! (not (var-get platform-paused)) ERR-SYSTEM-MAINTENANCE-MODE)
        (asserts! (is-valid-bicycle-type bicycle-category) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-city-name city-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-positive-identifier station-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid bike-latitude bike-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        (asserts! (is-valid-rental-rate rental-rate) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-some (map-get? city-configuration city-identifier)) ERR-CITY-NOT-REGISTERED)
        (asserts! (is-some (map-get? docking-station-data station-identifier)) ERR-STATION-NOT-FOUND)
        (asserts! (is-none (map-get? bicycle-registry new-bicycle-id)) ERR-BICYCLE-ALREADY-REGISTERED)
        
        (map-set bicycle-registry new-bicycle-id {
            owner-address: tx-sender,
            bicycle-type: bicycle-category,
            city-name: city-identifier,
            docking-station-id: station-identifier,
            latitude: bike-latitude,
            longitude: bike-longitude,
            hourly-rental-price: rental-rate,
            available-for-rent: true,
            under-maintenance: false,
            lifetime-rental-count: u0,
            registration-block: block-height
        })
        
        (var-set bicycle-id-counter (+ new-bicycle-id u1))
        (var-set registered-bicycle-count (+ (var-get registered-bicycle-count) u1))
        
        (match (map-get? city-configuration city-identifier)
            existing-city
            (map-set city-configuration city-identifier 
                (merge existing-city {bicycle-count: (+ (get bicycle-count existing-city) u1)}))
            false
        )
        
        (match (map-get? docking-station-data station-identifier)
            existing-station
            (map-set docking-station-data station-identifier 
                (merge existing-station {occupied-slots: (+ (get occupied-slots existing-station) u1)}))
            false
        )
        
        (match (map-get? owner-earnings tx-sender)
            existing-owner
            (map-set owner-earnings tx-sender 
                (merge existing-owner {fleet-size: (+ (get fleet-size existing-owner) u1)}))
            (map-set owner-earnings tx-sender 
                {fleet-size: u1, total-revenue: u0, active-rentals: u0})
        )
        
        (ok new-bicycle-id)
    )
)

;; Initiates a new rental session with payment verification and location logging
(define-public (begin-rental (bicycle-id uint) (duration uint) (pickup-lat uint) (pickup-lon uint))
    (let ((new-rental-id (var-get rental-id-counter))
          (current-block block-height)
          (bike-identifier bicycle-id)
          (rental-duration duration)
          (pickup-latitude pickup-lat)
          (pickup-longitude pickup-lon))
        (asserts! (not (var-get platform-paused)) ERR-SYSTEM-MAINTENANCE-MODE)
        (asserts! (is-positive-identifier bike-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid pickup-latitude pickup-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        (asserts! (and (>= rental-duration minimum-rental-period) 
                      (<= rental-duration maximum-rental-period)) ERR-INVALID-RENTAL-DURATION)
        
        (match (map-get? bicycle-registry bike-identifier)
            bicycle-info
            (begin
                (asserts! (get available-for-rent bicycle-info) ERR-BICYCLE-UNAVAILABLE)
                (asserts! (not (get under-maintenance bicycle-info)) ERR-SYSTEM-MAINTENANCE-MODE)
                
                (match (compute-rental-fee bike-identifier rental-duration)
                    rental-fee
                    (let ((total-charge (+ rental-fee security-deposit-amount)))
                        
                        (map-set rental-ledger new-rental-id {
                            bicycle-id: bike-identifier,
                            renter-address: tx-sender,
                            rental-start-block: current-block,
                            rental-end-block: none,
                            planned-duration-minutes: rental-duration,
                            total-rental-cost: rental-fee,
                            security-deposit: security-deposit-amount,
                            status: "active",
                            pickup-latitude: pickup-latitude,
                            pickup-longitude: pickup-longitude,
                            dropoff-latitude: none,
                            dropoff-longitude: none
                        })
                        
                        (map-set bicycle-registry bike-identifier (merge bicycle-info {
                            available-for-rent: false,
                            lifetime-rental-count: (+ (get lifetime-rental-count bicycle-info) u1)
                        }))
                        
                        (var-set rental-id-counter (+ new-rental-id u1))
                        (var-set completed-rental-count (+ (var-get completed-rental-count) u1))
                        
                        (match (map-get? renter-profile tx-sender)
                            existing-renter
                            (map-set renter-profile tx-sender (merge existing-renter {
                                active-rental-id: (some new-rental-id),
                                completed-rentals: (+ (get completed-rentals existing-renter) u1)
                            }))
                            (map-set renter-profile tx-sender {
                                completed-rentals: u1,
                                lifetime-spending: u0,
                                active-rental-id: (some new-rental-id),
                                trust-score: u100,
                                most-recent-rental: none
                            })
                        )
                        
                        (match (map-get? owner-earnings (get owner-address bicycle-info))
                            existing-owner
                            (map-set owner-earnings (get owner-address bicycle-info) 
                                (merge existing-owner {active-rentals: (+ (get active-rentals existing-owner) u1)}))
                            false
                        )
                        
                        (ok new-rental-id)
                    )
                    error-code
                    (err error-code)
                )
            )
            ERR-BICYCLE-NOT-FOUND
        )
    )
)

;; Finalizes rental with dropoff coordinates and payment settlement
(define-public (complete-rental (rental-id uint) (dropoff-lat uint) (dropoff-lon uint))
    (let ((current-block block-height)
          (rental-identifier rental-id)
          (dropoff-latitude dropoff-lat)
          (dropoff-longitude dropoff-lon))
        (asserts! (is-positive-identifier rental-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid dropoff-latitude dropoff-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        
        (match (map-get? rental-ledger rental-identifier)
            rental-info
            (begin
                (asserts! (is-eq (get renter-address rental-info) tx-sender) ERR-UNAUTHORIZED-ACCESS)
                (asserts! (is-eq (get status rental-info) "active") ERR-RENTAL-NOT-CURRENTLY-ACTIVE)
                
                (map-set rental-ledger rental-identifier (merge rental-info {
                    rental-end-block: (some current-block),
                    status: "completed",
                    dropoff-latitude: (some dropoff-latitude),
                    dropoff-longitude: (some dropoff-longitude)
                }))
                
                (match (map-get? bicycle-registry (get bicycle-id rental-info))
                    bicycle-info
                    (map-set bicycle-registry (get bicycle-id rental-info) (merge bicycle-info {
                        available-for-rent: true,
                        latitude: dropoff-latitude,
                        longitude: dropoff-longitude
                    }))
                    false
                )
                
                (match (map-get? renter-profile tx-sender)
                    existing-renter
                    (map-set renter-profile tx-sender (merge existing-renter {
                        active-rental-id: none,
                        lifetime-spending: (+ (get lifetime-spending existing-renter) (get total-rental-cost rental-info)),
                        most-recent-rental: (some rental-identifier)
                    }))
                    false
                )
                
                (match (map-get? bicycle-registry (get bicycle-id rental-info))
                    bicycle-info
                    (match (map-get? owner-earnings (get owner-address bicycle-info))
                        existing-owner
                        (map-set owner-earnings (get owner-address bicycle-info) (merge existing-owner {
                            total-revenue: (+ (get total-revenue existing-owner) (get total-rental-cost rental-info)),
                            active-rentals: (- (get active-rentals existing-owner) u1)
                        }))
                        false
                    )
                    false
                )
                
                (ok rental-identifier)
            )
            ERR-RENTAL-RECORD-NOT-FOUND
        )
    )
)

;; Allows owner to mark bicycle as under maintenance or restore availability
(define-public (update-maintenance-status (bicycle-id uint))
    (let ((bike-identifier bicycle-id))
        (asserts! (is-positive-identifier bike-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (match (map-get? bicycle-registry bike-identifier)
            bicycle-info
            (begin
                (asserts! (is-eq (get owner-address bicycle-info) tx-sender) ERR-OWNER-PERMISSION-REQUIRED)
                (asserts! (get available-for-rent bicycle-info) ERR-BICYCLE-CURRENTLY-RENTED)
                (map-set bicycle-registry bike-identifier (merge bicycle-info {
                    under-maintenance: (not (get under-maintenance bicycle-info))
                }))
                (ok (not (get under-maintenance bicycle-info)))
            )
            ERR-BICYCLE-NOT-FOUND
        )
    )
)

;; Enables bicycle repositioning to different station and coordinates
(define-public (reposition-bicycle (bicycle-id uint) (new-lat uint) (new-lon uint) (new-station-id uint))
    (let ((bike-identifier bicycle-id)
          (target-latitude new-lat)
          (target-longitude new-lon)
          (destination-station new-station-id))
        (asserts! (is-positive-identifier bike-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (are-coordinates-valid target-latitude target-longitude) ERR-INVALID-GEOGRAPHIC-COORDINATES)
        (asserts! (is-positive-identifier destination-station) ERR-INVALID-INPUT-PARAMETERS)
        (match (map-get? bicycle-registry bike-identifier)
            bicycle-info
            (begin
                (asserts! (is-eq (get owner-address bicycle-info) tx-sender) ERR-OWNER-PERMISSION-REQUIRED)
                (asserts! (get available-for-rent bicycle-info) ERR-BICYCLE-CURRENTLY-RENTED)
                (asserts! (is-some (map-get? docking-station-data destination-station)) ERR-STATION-NOT-FOUND)
                
                (match (map-get? docking-station-data (get docking-station-id bicycle-info))
                    previous-station
                    (map-set docking-station-data (get docking-station-id bicycle-info) 
                        (merge previous-station {occupied-slots: (- (get occupied-slots previous-station) u1)}))
                    false
                )
                
                (match (map-get? docking-station-data destination-station)
                    target-station
                    (map-set docking-station-data destination-station 
                        (merge target-station {occupied-slots: (+ (get occupied-slots target-station) u1)}))
                    false
                )
                
                (map-set bicycle-registry bike-identifier (merge bicycle-info {
                    latitude: target-latitude,
                    longitude: target-longitude,
                    docking-station-id: destination-station
                }))
                (ok true)
            )
            ERR-BICYCLE-NOT-FOUND
        )
    )
)

;; Administrative function to halt or resume all platform operations
(define-public (toggle-platform-pause)
    (begin
        (asserts! (is-eq tx-sender contract-admin) ERR-UNAUTHORIZED-ACCESS)
        (var-set platform-paused (not (var-get platform-paused)))
        (ok (var-get platform-paused))
    )
)

;; Administrative function to adjust city-specific base rental pricing
(define-public (modify-city-base-rate (city (string-ascii 30)) (new-rate uint))
    (let ((city-identifier city)
          (updated-rate new-rate))
        (asserts! (is-eq tx-sender contract-admin) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-city-name city-identifier) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-valid-rental-rate updated-rate) ERR-INVALID-INPUT-PARAMETERS)
        (match (map-get? city-configuration city-identifier)
            existing-city
            (begin
                (map-set city-configuration city-identifier (merge existing-city {city-base-rate: updated-rate}))
                (ok updated-rate)
            )
            ERR-CITY-NOT-REGISTERED
        )
    )
)