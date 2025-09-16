# Digital Learning Content Marketplace Smart Contract

A blockchain-powered educational platform that enables content creators to publish and monetize digital learning materials while providing students with secure, time-limited access to educational resources through transparent payment processing and automated access management.

## Overview

This smart contract creates a decentralized marketplace for educational content where creators can publish learning materials and students can purchase time-limited access to them. The platform handles payment distribution between creators and the platform while maintaining transparent access records on the blockchain.

## Features

### For Content Creators
- Publish educational content with metadata (title, description, price, category)
- Update existing content information
- Receive payments automatically when content is purchased
- Deactivate content from the marketplace
- Track content portfolio and earnings

### For Students
- Browse and purchase educational content
- Time-limited access to purchased materials (approximately 6 months)
- Renew access to previously purchased content
- View personal content library
- Transparent purchase history

### Platform Features
- Automated fee collection and distribution
- Content access period management
- Comprehensive validation and error handling
- Emergency administrative functions

## Technical Specifications

### Constants
- **Maximum content items per creator**: 100
- **Content access period**: 90,000 blocks (approximately 6 months)
- **Maximum platform fee**: 25%
- **Default platform fee**: 2.5%

### Error Codes
- `ERR-OWNER-ONLY (100)`: Operation restricted to contract owner
- `ERR-NOT-FOUND (101)`: Requested resource does not exist
- `ERR-ALREADY-EXISTS (102)`: Resource already exists
- `ERR-ACCESS-DENIED (103)`: Insufficient permissions
- `ERR-INSUFFICIENT-BALANCE (104)`: Insufficient STX balance
- `ERR-INVALID-AMOUNT (105)`: Invalid amount specified
- `ERR-CONTENT-DISABLED (106)`: Content is deactivated
- `ERR-INVALID-PARAMETERS (107)`: Invalid input parameters

## Data Structures

### Content Catalog
Each content item stores:
- Creator address
- Title (max 100 ASCII characters)
- Description (max 500 UTF-8 characters)
- Price in micro-STX
- Category (max 50 ASCII characters)
- Creation timestamp
- Active status

### Access Records
Each purchase records:
- Student address
- Content ID
- Purchase timestamp
- Expiration timestamp

## Public Functions

### Content Management

#### `create-content`
```clarity
(create-content title description price-ustx category)
```
Creates new educational content in the marketplace.

**Parameters:**
- `title`: Content title (1-100 ASCII characters)
- `description`: Content description (1-500 UTF-8 characters)
- `price-ustx`: Price in micro-STX (must be > 0)
- `category`: Content category (1-50 ASCII characters)

**Returns:** Content ID of newly created content

#### `update-content-info`
```clarity
(update-content-info content-id new-title new-description new-price new-category)
```
Updates existing content information. Only callable by content creator.

#### `deactivate-content`
```clarity
(deactivate-content content-id)
```
Deactivates content from marketplace. Callable by creator or contract owner.

### Purchase Functions

#### `buy-content`
```clarity
(buy-content content-id)
```
Purchases content and grants time-limited access. Automatically handles payment distribution.

**Payment Distribution:**
- Creator receives: `price - platform_fee`
- Platform receives: `price * platform_fee_rate / 10000`

#### `renew-content-access`
```clarity
(renew-content-access content-id)
```
Extends access period for previously purchased content.

### Administrative Functions

#### `set-platform-fee-rate`
```clarity
(set-platform-fee-rate new-fee-rate)
```
Updates platform fee percentage. Owner-only function.
- Fee rate in basis points (250 = 2.5%)
- Maximum allowed: 2500 (25%)

#### `withdraw-contract-funds`
```clarity
(withdraw-contract-funds withdrawal-amount)
```
Emergency function for contract maintenance. Owner-only.

## Read-Only Functions

### Content Information
- `fetch-content-info(content-id)`: Get complete content details
- `check-content-availability(content-id)`: Check if content is active
- `fetch-creator-portfolio(creator)`: Get all content by creator

### Access Management
- `check-student-ownership(student, content-id)`: Verify purchase
- `check-access-validity(student, content-id)`: Verify active access
- `fetch-purchase-details(student, content-id)`: Get purchase information
- `fetch-student-library(student)`: Get student's content library

## Usage Examples

### Creating Content
```clarity
;; Create a programming course
(contract-call? .marketplace create-content 
  "Advanced Smart Contract Development" 
  "Learn to build secure and efficient smart contracts on Stacks blockchain"
  u1000000  ;; 1 STX
  "Programming")
```

### Purchasing Content
```clarity
;; Buy content with ID 1
(contract-call? .marketplace buy-content u1)
```

### Checking Access
```clarity
;; Check if student has valid access to content
(contract-call? .marketplace check-access-validity 'ST1234... u1)
```

## Security Features

### Input Validation
- All string inputs are length-validated
- Numeric inputs are range-checked
- Content IDs are verified for existence

### Access Control
- Content updates restricted to creators
- Administrative functions restricted to owner
- Purchase validation prevents duplicate purchases

### Financial Security
- Atomic payment processing
- Balance verification before transfers
- Platform fee caps prevent excessive fees

## Deployment Considerations

### Prerequisites
- Stacks blockchain environment
- Sufficient STX for contract deployment
- Clear understanding of fee structure

### Configuration
1. Deploy contract to Stacks blockchain
2. Set initial platform fee rate (default: 2.5%)
3. Fund contract owner account for gas fees
4. Configure monitoring for platform operations

### Monitoring
- Track content creation and purchases
- Monitor fee collection and distribution
- Watch for expired access renewals
- Verify contract balance for emergency withdrawals

## Development and Testing

### Local Development
1. Set up Clarinet development environment
2. Run unit tests for all public functions
3. Test error conditions and edge cases
4. Validate fee calculations and distributions

### Testing Scenarios
- Content creation with various parameters
- Purchase flows with insufficient funds
- Access validation after expiration
- Platform fee updates and limits
- Emergency withdrawal procedures

## Support and Maintenance

### Regular Maintenance
- Monitor platform fee collection
- Review content creator activity
- Validate access period calculations
- Emergency fund management

### Upgrades
This contract is immutable once deployed. Future versions would require:
- New contract deployment
- Data migration procedures
- User notification and transition planning