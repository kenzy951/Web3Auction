# Web3Auction

An advanced decentralized auction platform built on the Stacks blockchain, enabling secure and transparent auctions for digital assets with competitive bidding mechanisms.

## Overview

Web3Auction revolutionizes digital asset auctions by providing a trustless, transparent, and efficient platform where creators can auction their digital assets directly to bidders without intermediaries. The platform features automated bid management, flexible auction parameters, and transparent fee structures.

## Features

### Core Functionality
- **Asset Auction Creation**: Create auctions with customizable duration and starting prices
- **Competitive Bidding**: Real-time bidding system with automatic highest bid tracking
- **Auction Management**: Early termination and cancellation capabilities for auction creators
- **Transparent Fee Structure**: Clear platform fees with basis point calculations

### Security Features
- **Principal-based Authentication**: Secure transaction verification using Stacks principals
- **Input Validation**: Comprehensive validation for all auction parameters
- **Error Handling**: Detailed error codes for transparent debugging and user feedback
- **Access Control**: Role-based permissions for auction creators and platform administrators

### Smart Contract Architecture
- **Optimized Storage**: Efficient data structures using Clarity maps
- **Gas Optimization**: Minimal computational overhead for all operations
- **Modular Design**: Clean separation of concerns for maintainability

## Contract Functions

### Read-Only Functions
- `get-auction-details(auction-id)` - Retrieve complete auction information
- `get-bid-details(auction-id, bidder)` - Get specific bid details
- `auction-exists(auction-id)` - Check if auction exists
- `is-auction-active(auction-id)` - Verify auction active status
- `has-auction-ended(auction-id)` - Check if auction has concluded
- `calculate-platform-fee(amount)` - Calculate fee for given amount

### Public Functions
- `create-auction()` - Create new auction with asset details
- `place-bid()` - Submit bid on active auction
- `end-auction-early()` - Terminate auction before end block (creator only)
- `cancel-auction()` - Cancel auction with no bids (creator only)
- `update-platform-fee()` - Modify platform fee (admin only)

## Data Structures

### Auction Registry
```clarity
{
  creator: principal,
  asset-name: string-ascii,
  asset-description: string-ascii,
  asset-uri: string-ascii,
  start-block: uint,
  end-block: uint,
  starting-price: uint,
  highest-bid: uint,
  highest-bidder: optional principal,
  is-active: bool,
  is-claimed: bool
}
```

### Bid Registry
```clarity
{
  amount: uint,
  block-height: uint
}
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-unauthorized | Unauthorized access attempt |
| u101 | err-auction-exists | Auction already exists |
| u102 | err-auction-not-found | Auction does not exist |
| u103 | err-auction-ended | Auction has already ended |
| u104 | err-auction-not-ended | Auction is still active |
| u105 | err-bid-too-low | Bid amount insufficient |
| u106 | err-not-highest-bidder | User is not the highest bidder |
| u107 | err-not-auction-creator | User is not the auction creator |
| u108 | err-asset-already-claimed | Asset has been claimed |
| u109 | err-invalid-auction-duration | Invalid auction duration |
| u110 | err-invalid-starting-price | Invalid starting price |
| u111 | err-not-contract-owner | User is not contract owner |
| u112 | err-auction-not-active | Auction is not active |

## Platform Economics

- **Platform Fee**: 5% (500 basis points) default, configurable up to 10%
- **Fee Calculation**: Transparent basis point system for precise fee computation
- **Seller Proceeds**: Automatic calculation of net proceeds after platform fees

## Getting Started

### Prerequisites
- Stacks blockchain development environment
- Clarinet CLI tool for testing and deployment
- Basic understanding of Clarity smart contracts

### Installation
1. Clone the repository
2. Install dependencies using Clarinet
3. Run tests to verify contract functionality
4. Deploy to Stacks testnet for initial testing

### Usage Example
```clarity
;; Create an auction
(contract-call? .chainbidder create-auction 
  "Digital Art #1" 
  "Unique digital artwork by renowned artist" 
  "https://example.com/asset/1" 
  u1000    ;; Duration in blocks
  u100     ;; Starting price
)

;; Place a bid
(contract-call? .chainbidder place-bid u1 u150)
```

## Testing

The contract includes comprehensive test coverage for:
- Auction creation and validation
- Bidding mechanics and validation
- Permission controls and access restrictions
- Edge cases and error conditions
- Fee calculations and transfers

## Security Considerations

- All functions include proper input validation
- Access controls prevent unauthorized operations
- Error handling provides clear feedback without exposing sensitive information
- Platform fee limits prevent excessive charges

## Contributing

We welcome contributions to improve ChainBidder. Please:
1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Submit a pull request with detailed description
