# BikeShare Protocol Smart Contract

A decentralized peer-to-peer bicycle rental network built on the Stacks blockchain. This smart contract enables bicycle owners to monetize their assets through time-based rentals while providing users with accessible, blockchain-secured bicycle access across multiple cities.

## Overview

The BikeShare Protocol creates a trustless marketplace for bicycle rentals with automated payment processing, location verification, and comprehensive fleet management capabilities. All transactions are recorded immutably on the blockchain, ensuring transparency and security for both bicycle owners and renters.

## Core Features

### For Bicycle Owners
- Register bicycles into the rental inventory
- Set custom hourly rental rates
- Track fleet performance and revenue
- Mark bicycles as under maintenance
- Reposition bicycles between docking stations
- Monitor active and completed rentals

### For Renters
- Browse available bicycles by city and location
- Rent bicycles for flexible durations (15 minutes to 24 hours)
- Automated payment processing
- Location-based pickup and dropoff tracking
- Rental history and spending analytics

### For Administrators
- Create and configure cities
- Deploy docking station infrastructure
- Set platform fees and base rates
- Pause platform operations for maintenance
- Adjust city-specific pricing

## Technical Specifications

### Constants and Limits

**Rental Duration**
- Minimum: 15 minutes
- Maximum: 1,440 minutes (24 hours)

**Financial Parameters**
- Base hourly rate: 1,000,000 microSTX (1 STX)
- Security deposit: 5,000,000 microSTX (5 STX)
- Maximum hourly rate: 1,000,000,000 microSTX (1,000 STX)
- Maximum platform fee: 50%

**Geographic and Capacity**
- Maximum coordinate value: 360,000 (for latitude/longitude storage)
- Station bicycle capacity: 1,000 bicycles per station

### Data Structures

**Bicycle Registry**
Each bicycle is registered with:
- Owner address
- Bicycle type (e.g., "mountain", "road", "electric")
- City name and docking station ID
- Geographic coordinates (latitude/longitude)
- Hourly rental price
- Availability and maintenance status
- Lifetime rental count
- Registration block height

**Rental Ledger**
Each rental transaction records:
- Bicycle ID and renter address
- Rental start and end blocks
- Planned duration in minutes
- Total rental cost and security deposit
- Rental status (active/completed)
- Pickup and dropoff coordinates

**City Configuration**
Each city maintains:
- Active status flag
- Bicycle and station counts
- City-specific base rate
- Platform fee percentage

**Docking Stations**
Each station tracks:
- City location and station name
- Geographic coordinates
- Total capacity and occupied slots
- Operational status

**User Profiles**
Renter profiles include:
- Completed rental count
- Lifetime spending
- Active rental ID
- Trust score (reputation metric)
- Most recent rental reference

**Owner Earnings**
Owner accounts track:
- Fleet size (number of registered bicycles)
- Total revenue earned
- Number of active rentals

## Public Functions

### Administrative Functions

#### create-city
```clarity
(create-city (city (string-ascii 30)) (rate uint) (fee uint))
```
Creates a new city in the platform with specified base rate and platform fee.

**Parameters:**
- city: City name (max 30 characters)
- rate: Base hourly rate in microSTX
- fee: Platform fee percentage (0-50)

**Access:** Contract administrator only

#### create-docking-station
```clarity
(create-docking-station (station-id uint) (city (string-ascii 30)) 
                        (name (string-ascii 50)) (lat uint) (lon uint) 
                        (max-bikes uint))
```
Deploys a new docking station within an existing city.

**Parameters:**
- station-id: Unique station identifier
- city: City name where station is located
- name: Station label (max 50 characters)
- lat: Latitude coordinate
- lon: Longitude coordinate
- max-bikes: Maximum bicycle capacity

**Access:** Contract administrator only

#### toggle-platform-pause
```clarity
(toggle-platform-pause)
```
Halts or resumes all platform operations for maintenance.

**Access:** Contract administrator only

#### modify-city-base-rate
```clarity
(modify-city-base-rate (city (string-ascii 30)) (new-rate uint))
```
Updates the base rental rate for a specific city.

**Access:** Contract administrator only

### Owner Functions

#### register-bicycle
```clarity
(register-bicycle (bike-type (string-ascii 20)) (city (string-ascii 30))
                  (station-id uint) (lat uint) (lon uint) (price uint))
```
Registers a bicycle into the rental inventory.

**Parameters:**
- bike-type: Bicycle category (e.g., "mountain", "electric")
- city: City where bicycle is located
- station-id: Initial docking station
- lat: Latitude coordinate
- lon: Longitude coordinate
- price: Hourly rental rate in microSTX

**Returns:** New bicycle ID

#### update-maintenance-status
```clarity
(update-maintenance-status (bicycle-id uint))
```
Toggles maintenance status for a bicycle, making it unavailable or available for rent.

**Access:** Bicycle owner only

#### reposition-bicycle
```clarity
(reposition-bicycle (bicycle-id uint) (new-lat uint) 
                    (new-lon uint) (new-station-id uint))
```
Moves a bicycle to a different station and updates its coordinates.

**Access:** Bicycle owner only
**Requirement:** Bicycle must be available (not currently rented)

### Renter Functions

#### begin-rental
```clarity
(begin-rental (bicycle-id uint) (duration uint) 
              (pickup-lat uint) (pickup-lon uint))
```
Initiates a new rental session with payment verification.

**Parameters:**
- bicycle-id: ID of bicycle to rent
- duration: Rental duration in minutes (15-1440)
- pickup-lat: Pickup latitude coordinate
- pickup-lon: Pickup longitude coordinate

**Returns:** New rental ID

**Payment:** Charges rental fee plus security deposit

#### complete-rental
```clarity
(complete-rental (rental-id uint) (dropoff-lat uint) (dropoff-lon uint))
```
Finalizes a rental with dropoff coordinates and payment settlement.

**Parameters:**
- rental-id: Active rental identifier
- dropoff-lat: Dropoff latitude coordinate
- dropoff-lon: Dropoff longitude coordinate

**Access:** Original renter only

## Read-Only Functions

### Data Retrieval

#### fetch-bicycle-details
```clarity
(fetch-bicycle-details (bicycle-id uint))
```
Retrieves complete information for a specific bicycle.

#### fetch-rental-details
```clarity
(fetch-rental-details (rental-id uint))
```
Retrieves complete rental transaction record.

#### fetch-city-configuration
```clarity
(fetch-city-configuration (city (string-ascii 30)))
```
Retrieves city operational settings and statistics.

#### fetch-station-details
```clarity
(fetch-station-details (station-id uint))
```
Retrieves docking station information and current capacity.

#### fetch-renter-profile
```clarity
(fetch-renter-profile (user principal))
```
Retrieves user rental history and reputation metrics.

#### fetch-owner-earnings
```clarity
(fetch-owner-earnings (owner principal))
```
Retrieves owner earnings and fleet statistics.

### Calculations and Validation

#### compute-rental-fee
```clarity
(compute-rental-fee (bicycle-id uint) (duration-minutes uint))
```
Calculates total rental cost based on duration and bicycle's hourly rate.

#### are-coordinates-valid
```clarity
(are-coordinates-valid (lat uint) (lon uint))
```
Verifies that latitude and longitude are within valid geographic range.

#### fetch-platform-metrics
```clarity
(fetch-platform-metrics)
```
Returns aggregated platform-wide operational metrics including total bicycles, rentals, and system status.

## Error Codes

### Authorization Errors
- ERR-UNAUTHORIZED-ACCESS (100): Caller lacks required permissions
- ERR-OWNER-PERMISSION-REQUIRED (101): Action requires bicycle ownership

### Bicycle Errors
- ERR-BICYCLE-NOT-FOUND (102): Bicycle ID does not exist
- ERR-BICYCLE-UNAVAILABLE (103): Bicycle is not available for rent
- ERR-BICYCLE-CURRENTLY-RENTED (104): Bicycle is in active rental
- ERR-BICYCLE-ALREADY-REGISTERED (105): Bicycle ID already exists

### Payment Errors
- ERR-INSUFFICIENT-PAYMENT-AMOUNT (106): Payment below required amount
- ERR-INSUFFICIENT-USER-BALANCE (107): User lacks sufficient funds
- ERR-PAYMENT-TRANSFER-FAILED (108): Payment transaction failed

### Rental Errors
- ERR-RENTAL-RECORD-NOT-FOUND (109): Rental ID does not exist
- ERR-RENTAL-NOT-CURRENTLY-ACTIVE (110): Rental is not in active status
- ERR-RENTAL-PERIOD-EXPIRED (111): Rental duration has exceeded limit
- ERR-INVALID-RENTAL-DURATION (112): Duration outside valid range

### Geographic Errors
- ERR-CITY-NOT-REGISTERED (113): City does not exist in system
- ERR-STATION-NOT-FOUND (114): Station ID does not exist
- ERR-INVALID-GEOGRAPHIC-COORDINATES (115): Coordinates outside valid range

### System Errors
- ERR-SYSTEM-MAINTENANCE-MODE (116): Platform is paused
- ERR-INVALID-INPUT-PARAMETERS (117): Input validation failed
- ERR-INVALID-BICYCLE-CATEGORY (118): Bicycle type is invalid

## Usage Examples

### Setting Up a New City

```clarity
;; Administrator creates a city with 1 STX base rate and 10% platform fee
(contract-call? .bikeshare create-city "San Francisco" u1000000 u10)

;; Create a docking station in the city
(contract-call? .bikeshare create-docking-station 
    u1 
    "San Francisco" 
    "Market Street Station" 
    u37774900  ;; latitude * 1000
    u122419400 ;; longitude * 1000
    u50)       ;; capacity of 50 bikes
```

### Registering a Bicycle

```clarity
;; Owner registers a mountain bike at 2 STX per hour
(contract-call? .bikeshare register-bicycle 
    "mountain" 
    "San Francisco" 
    u1         ;; station-id
    u37774900  ;; latitude
    u122419400 ;; longitude
    u2000000)  ;; 2 STX per hour
```

### Renting a Bicycle

```clarity
;; Renter starts a 2-hour (120 minute) rental
(contract-call? .bikeshare begin-rental 
    u1         ;; bicycle-id
    u120       ;; 120 minutes
    u37774900  ;; pickup latitude
    u122419400) ;; pickup longitude

;; Complete the rental at a different location
(contract-call? .bikeshare complete-rental 
    u1         ;; rental-id
    u37780000  ;; dropoff latitude
    u122425000) ;; dropoff longitude
```

## Security Considerations

### Access Control
- Administrative functions restricted to contract deployer
- Bicycle management functions require ownership verification
- Rental completion restricted to original renter

### Payment Security
- Security deposits held during active rentals
- Automatic payment calculation prevents manipulation
- Payment transfer failures revert entire transaction

### Data Integrity
- All location data validated before storage
- Rental durations enforced within acceptable bounds
- Station capacity tracking prevents overbooking
- Maintenance mode prevents state changes during operations