# Urban Mobility Share Platform

## Overview

A decentralized peer-to-peer bicycle rental marketplace built on the Stacks blockchain. This smart contract enables bike owners to list their bicycles for rent and users to rent them across multiple cities with automated payment processing and location tracking.

## Features

- Decentralized bicycle rental marketplace
- Multi-city support with customizable rates
- Station-based bicycle docking infrastructure
- Automated payment processing with security deposits
- Geographic location tracking (latitude/longitude)
- Maintenance status management
- Comprehensive rental history tracking
- Owner earnings and user activity statistics
- Platform-wide pause functionality for emergency maintenance

## Contract Constants

### Platform Parameters

- Maximum rental period: 1440 minutes (24 hours)
- Minimum rental period: 15 minutes
- Standard hourly rate: 1,000,000 micro-STX
- Security deposit: 5,000,000 micro-STX
- Maximum coordinate value: 360,000 (for lat/long validation)
- Maximum hourly rate: 1,000,000,000 micro-STX
- Maximum station capacity: 1,000 bicycles
- Maximum city fee: 50%

### Error Codes

**Authorization Errors**
- ERR-UNAUTHORIZED-ACCESS (100): Unauthorized access attempt
- ERR-OWNER-PERMISSION-REQUIRED (101): Owner permission required

**Bicycle Errors**
- ERR-BICYCLE-NOT-FOUND (102): Bicycle ID not found
- ERR-BICYCLE-UNAVAILABLE (103): Bicycle is unavailable
- ERR-BICYCLE-CURRENTLY-RENTED (104): Bicycle is currently rented
- ERR-BICYCLE-ALREADY-REGISTERED (105): Bicycle already registered

**Payment Errors**
- ERR-INSUFFICIENT-PAYMENT-AMOUNT (106): Insufficient payment
- ERR-INSUFFICIENT-USER-BALANCE (107): Insufficient user balance
- ERR-PAYMENT-TRANSFER-FAILED (108): Payment transfer failed

**Rental Errors**
- ERR-RENTAL-RECORD-NOT-FOUND (109): Rental record not found
- ERR-RENTAL-NOT-CURRENTLY-ACTIVE (110): Rental not active
- ERR-RENTAL-PERIOD-EXPIRED (111): Rental period expired
- ERR-INVALID-RENTAL-DURATION (112): Invalid rental duration

**Infrastructure Errors**
- ERR-CITY-NOT-REGISTERED (113): City not registered
- ERR-STATION-NOT-FOUND (114): Station not found
- ERR-INVALID-GEOGRAPHIC-COORDINATES (115): Invalid coordinates

**System Errors**
- ERR-SYSTEM-MAINTENANCE-MODE (116): System in maintenance mode
- ERR-INVALID-INPUT-PARAMETERS (117): Invalid input parameters
- ERR-INVALID-BICYCLE-CATEGORY (118): Invalid bicycle category

## Data Structures

### Bicycle Registry

Stores comprehensive information about each registered bicycle:
- Bicycle owner (principal)
- Category type (string, max 20 chars)
- Operating city (string, max 30 chars)
- Current station ID
- Geographic coordinates (latitude/longitude)
- Rental rate per hour
- Availability status
- Maintenance status
- Lifetime rental count
- Registration block height

### Rental Transaction Records

Complete trip information for each rental:
- Rented bicycle ID
- Renting user (principal)
- Rental start/end blocks
- Planned duration in minutes
- Calculated total cost
- Security deposit held
- Transaction status
- Pickup and dropoff coordinates

### City Operations Registry

Configuration for each registered city:
- Active status
- Registered bicycle count
- Registered station count
- Base rental rate
- Platform fee percentage

### Station Infrastructure Map

Docking station details:
- Parent city
- Station display name
- Geographic coordinates
- Maximum bicycle capacity
- Current bicycle count
- Operational status

### User Activity Statistics

Tracks user behavior:
- Lifetime rental count
- Lifetime expenditure
- Active rental ID
- Reputation score
- Most recent rental ID

### Owner Financial Statistics

Tracks bicycle owner metrics:
- Owned bicycle count
- Lifetime earnings
- Currently rented bicycle count

## Public Functions

### Administrative Functions

**register-new-city**
```clarity
(register-new-city (city-name (string-ascii 30)) (base-rate uint) (fee-percentage uint))
```
Registers a new city in the platform with base rental rates and fee structure. Admin only.

**create-docking-station**
```clarity
(create-docking-station (station-id uint) (city-name (string-ascii 30)) (station-name (string-ascii 50)) 
                        (latitude uint) (longitude uint) (capacity uint))
```
Creates a new bicycle docking station within a registered city. Admin only.

**adjust-city-rental-rate**
```clarity
(adjust-city-rental-rate (city-name (string-ascii 30)) (new-base-rate uint))
```
Updates the base rental rate for a specific city. Admin only.

**toggle-platform-operational-status**
```clarity
(toggle-platform-operational-status)
```
Pauses or resumes all platform operations. Admin only.

### Bicycle Owner Functions

**register-bicycle-for-rental**
```clarity
(register-bicycle-for-rental (bicycle-category (string-ascii 20)) (city-name (string-ascii 30)) 
                             (station-id uint) (latitude uint) (longitude uint) (hourly-rate uint))
```
Registers a new bicycle for rental with location and pricing details.

**toggle-bicycle-maintenance-status**
```clarity
(toggle-bicycle-maintenance-status (bicycle-id uint))
```
Toggles maintenance status to manage bicycle availability.

**relocate-bicycle-to-station**
```clarity
(relocate-bicycle-to-station (bicycle-id uint) (new-latitude uint) (new-longitude uint) (new-station-id uint))
```
Updates bicycle location and station assignment for repositioning.

### Renter Functions

**initiate-bicycle-rental**
```clarity
(initiate-bicycle-rental (bicycle-id uint) (duration-minutes uint) (pickup-latitude uint) (pickup-longitude uint))
```
Starts a bicycle rental transaction with payment and location tracking.

**complete-bicycle-rental**
```clarity
(complete-bicycle-rental (rental-id uint) (dropoff-latitude uint) (dropoff-longitude uint))
```
Completes an active rental with final location and payment settlement.

## Read-Only Functions

**get-bicycle-details**
```clarity
(get-bicycle-details (bicycle-id uint))
```
Retrieves complete bicycle information by ID.

**get-rental-transaction-details**
```clarity
(get-rental-transaction-details (rental-id uint))
```
Retrieves complete rental transaction details.

**get-city-operational-info**
```clarity
(get-city-operational-info (city-name (string-ascii 30)))
```
Retrieves city operational configuration and statistics.

**get-station-infrastructure-info**
```clarity
(get-station-infrastructure-info (station-id uint))
```
Retrieves station infrastructure details and capacity.

**get-user-activity-metrics**
```clarity
(get-user-activity-metrics (user-principal principal))
```
Retrieves user rental history and reputation metrics.

**get-owner-financial-metrics**
```clarity
(get-owner-financial-metrics (owner-principal principal))
```
Retrieves bicycle owner earnings and portfolio statistics.

**calculate-total-rental-cost**
```clarity
(calculate-total-rental-cost (bicycle-id uint) (duration-in-minutes uint))
```
Calculates total rental cost based on duration and bicycle hourly rate.

**are-coordinates-valid**
```clarity
(are-coordinates-valid (latitude-value uint) (longitude-value uint))
```
Validates that geographic coordinates are within acceptable range.

**get-platform-statistics**
```clarity
(get-platform-statistics)
```
Returns comprehensive platform statistics and operational metrics.

## Usage Flow

### For Platform Administrators

1. Register cities using `register-new-city`
2. Create docking stations with `create-docking-station`
3. Adjust rates as needed with `adjust-city-rental-rate`
4. Toggle platform status during emergencies with `toggle-platform-operational-status`

### For Bicycle Owners

1. Register bicycles using `register-bicycle-for-rental`
2. Manage maintenance status with `toggle-bicycle-maintenance-status`
3. Relocate bicycles as needed with `relocate-bicycle-to-station`
4. Monitor earnings via `get-owner-financial-metrics`

### For Renters

1. Browse available bicycles using `get-bicycle-details`
2. Check rental costs with `calculate-total-rental-cost`
3. Initiate rentals using `initiate-bicycle-rental`
4. Complete rentals with `complete-bicycle-rental`
5. Track rental history via `get-user-activity-metrics`

## Security Considerations

- All administrative functions require platform administrator authorization
- Bicycle modifications require owner permission
- Rental completion requires renter authorization
- Geographic coordinates are validated before acceptance
- Platform can be paused during emergencies
- Security deposits protect against misuse