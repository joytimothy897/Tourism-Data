# Tourism Experience Analytics Platform Smart Contract

## Overview

A comprehensive blockchain-based solution for tourism operators to manage visitor experiences, track real-time capacity and occupancy, collect ratings and reviews, operate loyalty programs, and generate actionable business intelligence through automated analytics and reporting.

## Features

### Core Functionality
- Tourism destination registration and management
- Real-time visitor check-in and check-out tracking
- Capacity and occupancy monitoring
- Rating and review collection system
- Automated loyalty rewards program
- Daily and monthly analytics generation
- Comprehensive business intelligence reporting

### Analytics Capabilities
- Daily performance metrics per destination
- Monthly aggregated business reports
- Platform-wide statistics tracking
- Occupancy percentage calculations
- Destination popularity scoring
- Revenue per visit analysis

## Contract Architecture

### Data Structures

#### Tourism Destinations
Stores comprehensive information about each registered destination including:
- Destination name, category, and location
- Entry fees and capacity limits
- Current occupancy and cumulative visits
- Revenue tracking and rating averages
- Operational status and registration timestamp

#### Visitor Profiles
Tracks individual visitor behavior and engagement:
- Total visit count and expenditure
- Preferred destination categories
- Most recent visit timestamp
- Accumulated loyalty points
- Account verification status

#### Visit Records
Individual transaction records containing:
- Visitor wallet address
- Destination identifier
- Check-in timestamp and duration
- Payment amount and rating score
- Optional written review

#### Analytics Maps
- Daily performance analytics by destination
- Monthly aggregated reports with peak traffic data

## Public Functions

### Administrative Functions

#### register-tourism-destination
Registers a new tourism destination with the platform.

Parameters:
- destination-name (string-ascii 100)
- destination-category (string-ascii 50)
- geographical-location (string-ascii 100)
- visitor-entry-fee (uint)
- maximum-visitor-capacity (uint)

Returns: Destination identifier (uint)

Restrictions: Platform owner only

#### update-destination-operational-status
Updates whether a destination is accepting visitors.

Parameters:
- destination-identifier (uint)
- new-operational-status (bool)

Returns: Success boolean

Restrictions: Platform owner only

#### grant-visitor-verification
Grants verified status to a visitor account.

Parameters:
- visitor-wallet-address (principal)

Returns: Success boolean

Restrictions: Platform owner only

#### emergency-shutdown-all-destinations
Immediately deactivates all operational destinations.

Returns: Success boolean

Restrictions: Platform owner only

#### emergency-reactivate-all-destinations
Reactivates all destinations after emergency shutdown.

Returns: Success boolean

Restrictions: Platform owner only

### Visitor Functions

#### log-visitor-experience
Records a visitor experience with automatic analytics updates.

Parameters:
- destination-identifier (uint)
- visit-duration-blocks (uint)
- visitor-rating-score (uint, 1-5)
- visitor-written-review (optional string-ascii 500)

Returns: Visit transaction identifier (uint)

Features:
- Validates destination operational status and capacity
- Processes entry fee payment
- Updates destination metrics automatically
- Awards loyalty points based on rating
- Updates daily analytics in real-time

#### process-visitor-checkout
Processes visitor departure and updates occupancy.

Parameters:
- destination-identifier (uint)

Returns: Success boolean

## Read-Only Functions

### Data Retrieval

#### fetch-destination-details
Retrieves complete destination information and metrics.

Parameters:
- destination-identifier (uint)

Returns: Destination record or none

#### fetch-visitor-account-profile
Retrieves visitor account profile and statistics.

Parameters:
- visitor-wallet-address (principal)

Returns: Visitor profile or none

#### fetch-visit-transaction-record
Retrieves specific visit transaction details.

Parameters:
- visit-transaction-id (uint)

Returns: Visit record or none

#### fetch-daily-performance-metrics
Retrieves daily performance analytics for a destination.

Parameters:
- analytics-date-identifier (uint)
- destination-identifier (uint)

Returns: Daily analytics record or none

#### fetch-monthly-business-report
Retrieves monthly business intelligence report.

Parameters:
- report-year (uint)
- report-month (uint, 1-12)
- destination-identifier (uint)

Returns: Monthly report or none

#### fetch-platform-aggregate-statistics
Retrieves platform-wide aggregate statistics.

Returns: Object containing cumulative counts and revenue

### Analytics Functions

#### calculate-occupancy-percentage
Calculates current occupancy as a percentage of capacity.

Parameters:
- destination-identifier (uint)

Returns: Occupancy percentage (uint)

#### determine-visitor-loyalty-tier
Determines visitor loyalty membership tier based on points.

Parameters:
- visitor-wallet-address (principal)

Returns: Tier string (bronze, silver, gold, platinum)

Tiers:
- Bronze: 0-19 points
- Silver: 20-49 points
- Gold: 50-99 points
- Platinum: 100+ points

#### calculate-destination-popularity-score
Calculates weighted popularity score for destination ranking.

Parameters:
- destination-identifier (uint)

Returns: Popularity score (uint)

Formula: (visits × 3) + (rating × 2) + (revenue ÷ 1000)

#### fetch-destination-visit-count
Retrieves total visit count for specified destination.

Parameters:
- destination-identifier (uint)

Returns: Visit count (uint)

#### generate-comprehensive-business-report
Generates comprehensive business intelligence report.

Parameters:
- destination-identifier (uint)

Returns: Object containing destination record, occupancy, popularity score, and average revenue per visit

## Constants and Configuration

### Platform Limits
- Maximum destinations: 100
- Maximum entry fee: 1,000,000 units
- Maximum visit duration: 86,400 blocks
- Blocks per day: 144

### Loyalty Rewards
- High rating bonus (4-5 stars): 10 points
- Standard rating bonus (1-3 stars): 5 points
- Minimum rating for bonus: 3 stars

### Error Codes
- ERR-UNAUTHORIZED-ACCESS (100): Operation requires platform owner privileges
- ERR-INVALID-DESTINATION-DATA (101): Destination data validation failed
- ERR-INVALID-VISITOR-DATA (102): Visitor data validation failed
- ERR-RATING-OUT-OF-RANGE (103): Rating must be between 1 and 5
- ERR-DUPLICATE-ENTRY (104): Entry already exists
- ERR-NOT-FOUND (105): Requested resource not found
- ERR-INVALID-NUMBER (106): Numeric validation failed
- ERR-CAPACITY-EXCEEDED (107): Destination at maximum capacity

## Usage Examples

### Registering a Destination
```clarity
(contract-call? .tourism-platform register-tourism-destination
  "Grand Canyon Viewpoint"
  "Natural Wonder"
  "Arizona, USA"
  u50000
  u500)
```

### Logging a Visit
```clarity
(contract-call? .tourism-platform log-visitor-experience
  u1
  u144
  u5
  (some "Amazing experience! Breathtaking views."))
```

### Checking Destination Status
```clarity
(contract-call? .tourism-platform fetch-destination-details u1)
```

### Viewing Visitor Profile
```clarity
(contract-call? .tourism-platform fetch-visitor-account-profile tx-sender)
```

### Generating Business Report
```clarity
(contract-call? .tourism-platform generate-comprehensive-business-report u1)
```

## Security Features

- Access control for administrative functions
- Input validation for all parameters
- Capacity enforcement to prevent overbooking
- Safe arithmetic operations with overflow protection
- Emergency shutdown capabilities

## Analytics and Reporting

The platform automatically maintains:
- Real-time occupancy tracking
- Daily visitor counts and revenue
- Average visit duration and ratings
- Monthly aggregated performance metrics
- Platform-wide cumulative statistics

All analytics are updated automatically when visitors log experiences, providing operators with immediate insights into their business performance.