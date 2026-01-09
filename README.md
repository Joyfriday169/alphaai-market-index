## Overview

AlphaAI is a blockchain-based AI Market Index system that provides predictive DeFi trading insights. This smart contract creates a decentralized market index that aggregates trading data, generates AI-powered predictions, and enables users to stake on market movements for potential rewards.

## Features

- **Market Index Creation**: Create and manage market indices for various DeFi trading pairs
- **Prediction Engine**: Submit and track AI-generated market predictions
- **Staking Mechanism**: Users can stake STX tokens on predictions they believe will be accurate
- **Reward Distribution**: Automatic rewards for accurate predictions and successful stakers
- **Market Analytics**: Track historical performance and prediction accuracy
- **Liquidity Management**: Pool management for staking rewards and prediction payouts

## Smart Contract Components

### Core Functionality

1. **Market Index Management**
   - Create new market indices
   - Update market data and prices
   - Track historical performance

2. **AI Prediction System**
   - Submit market predictions with confidence scores
   - Time-bounded prediction windows
   - Prediction validation and settlement

3. **Staking & Rewards**
   - Stake STX on market predictions
   - Proportional reward distribution
   - Penalty system for inaccurate predictions

4. **Governance**
   - Admin controls for system parameters
   - Fee management
   - Emergency pause functionality

## Data Structures

- **Market Index**: Contains asset pair, current price, historical data, and performance metrics
- **Prediction**: AI-generated forecast with confidence score, time window, and staking data
- **Stake**: User position on specific prediction with amount and timestamp
- **Reward Pool**: Manages distribution of rewards to accurate predictors and stakers

## Usage

### For Market Creators
1. Submit market index with initial data
2. Provide regular price updates
3. Earn fees from prediction activity

### For AI Predictors
1. Submit market predictions with confidence scores
2. Lock collateral for prediction validity
3. Earn rewards for accurate predictions

### For Stakers
1. Analyze available predictions
2. Stake STX on preferred predictions
3. Claim rewards when predictions prove accurate

## Technical Specifications

- **Language**: Clarity Smart Contract Language
- **Blockchain**: Stacks (STX)
- **Token Standard**: SIP-010 compatible
- **Minimum Stake**: 10 STX
- **Prediction Window**: 1-168 hours (1 week maximum)
- **Settlement Period**: 24 hours after prediction end time

## Security Features

- Input validation and bounds checking
- Access controls for administrative functions
- Protection against common DeFi vulnerabilities
- Time-locked withdrawals for large stakes
- Emergency pause functionality

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js for testing
- STX tokens for testing

### Installation
```bash
git clone <repository-url>
cd alphaai-market-index
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contract Functions

### Public Functions
- `create-market-index`: Create a new market index
- `submit-prediction`: Submit AI prediction for a market
- `stake-on-prediction`: Stake STX tokens on a prediction
- `update-market-data`: Update market index with new price data
- `settle-prediction`: Resolve prediction and distribute rewards
- `claim-rewards`: Claim staking rewards
- `withdraw-stake`: Withdraw staked tokens after settlement

### Read-Only Functions
- `get-market-index`: Retrieve market index data
- `get-prediction`: Get prediction details
- `get-stake-info`: View staking information
- `get-user-balance`: Check user reward balance
- `get-market-performance`: Historical performance metrics

## License

MIT License - see LICENSE file for details

## Contributing

Please read CONTRIBUTING.md for details on our code of conduct and the process for submitting pull requests.