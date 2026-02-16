# DeepBlue

A decentralized platform for trading derivatives based on deep-sea exploration missions and marine technology performance metrics. Built on the Stacks blockchain using Clarity smart contracts.

## Overview

DeepBlue enables ocean exploration operators to create and fund deep-sea missions while allowing participants to trade derivatives that predict mission outcomes. The platform incentivizes marine technology advancement through a reputation-based scoring system and provides transparent, decentralized funding mechanisms for ocean exploration projects.

## Features

### Mission Management
- Create exploration missions with target depth goals and funding requirements
- Fund missions through decentralized crowdfunding
- Record mission results including actual depth reached and discoveries made
- Automatic success/failure determination based on target achievement (90% threshold)
- Mission duration tracking with block-height-based expiry

### Derivatives Trading
- Create derivative contracts predicting mission outcomes
- Three derivative types:
  - **Depth derivatives**: Predict the actual depth reached
  - **Discovery derivatives**: Predict number of discoveries
  - **Success derivatives**: Binary outcome on mission completion
- Purchase derivative shares with STX tokens
- Automatic settlement after mission completion
- Payout calculation based on prediction accuracy

### Reputation System
- Technology advancement scores for mission operators
- Track total missions, successful missions, and aggregate performance
- Reputation score increases with successful missions
- Cumulative depth and discovery tracking
- Success rate calculation

### Economic Model
- 2% platform fee on successful mission funding
- Strike-price-based derivative trading
- Accuracy-based bonus payouts for derivative holders
- Funds held in escrow until mission completion

## Technical Specifications

### Blockchain
- **Platform**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3

### Depth Parameters
- **Minimum depth**: 1,000 meters (1 km)
- **Maximum depth**: 11,000 meters (Mariana Trench depth)

### Contract Components
- **Mission tracking**: Comprehensive mission lifecycle management
- **Funding pools**: Decentralized crowdfunding with funder records
- **Derivative markets**: Prediction markets for mission outcomes
- **Position management**: Track derivative holdings and entry prices
- **Tech scoring**: Operator reputation and performance metrics

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Stacks Wallet](https://www.hiro.so/wallet) - For testnet/mainnet interactions
- Node.js 14+ (for tooling)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/DeepBlue.git
cd DeepBlue
```

2. Install Clarinet (if not already installed):
```bash
# macOS/Linux
curl -L https://github.com/hirosystems/clarinet/releases/latest/download/clarinet-linux-x64.tar.gz | tar xz
chmod +x clarinet
sudo mv clarinet /usr/local/bin/

# Or use Homebrew on macOS
brew install clarinet
```

3. Navigate to the contract directory:
```bash
cd DeepBlue_contract
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Mission

```clarity
;; Create a deep-sea exploration mission
;; Parameters: name, target-depth (meters), funding-goal (microSTX), duration (blocks)
(contract-call? .DeepBlue create-mission
    "Mariana Trench Expedition"
    u10900
    u1000000000
    u1000)
```

### Funding a Mission

```clarity
;; Fund mission with ID 0 with 100 STX
(contract-call? .DeepBlue fund-mission u0 u100000000)
```

### Completing a Mission

```clarity
;; Complete mission and record results
;; Parameters: mission-id, actual-depth (meters), discoveries (count)
(contract-call? .DeepBlue complete-mission u0 u10850 u5)
```

### Creating a Derivative

```clarity
;; Create a depth prediction derivative
;; Parameters: mission-id, type, predicted-value, strike-price, expiry-blocks
(contract-call? .DeepBlue create-derivative
    u0
    "depth"
    u10800
    u1000000
    u500)
```

### Buying Derivative Shares

```clarity
;; Buy 10 shares of derivative ID 0
(contract-call? .DeepBlue buy-derivative u0 u10)
```

### Settling and Claiming

```clarity
;; Settle derivative after mission completion
(contract-call? .DeepBlue settle-derivative u0)

;; Claim payout
(contract-call? .DeepBlue claim-derivative-payout u0)
```

### Querying Information

```clarity
;; Get mission details
(contract-call? .DeepBlue get-mission u0)

;; Get operator's tech score
(contract-call? .DeepBlue get-tech-score 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get success rate
(contract-call? .DeepBlue get-success-rate 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get derivative position
(contract-call? .DeepBlue get-derivative-position u0 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### create-mission
```clarity
(create-mission (name (string-ascii 64)) (target-depth uint) (funding-goal uint) (duration uint))
```
Creates a new ocean exploration mission.
- **name**: Mission identifier (max 64 characters)
- **target-depth**: Target depth in meters (1,000 - 11,000)
- **funding-goal**: Required funding in microSTX
- **duration**: Mission duration in blocks
- **Returns**: Mission ID (uint)

#### fund-mission
```clarity
(fund-mission (mission-id uint) (amount uint))
```
Contribute STX to fund a mission.
- **mission-id**: ID of the mission to fund
- **amount**: Amount in microSTX to contribute
- **Returns**: Boolean success indicator

#### complete-mission
```clarity
(complete-mission (mission-id uint) (actual-depth uint) (discoveries uint))
```
Record mission completion results (operator only).
- **mission-id**: ID of the mission
- **actual-depth**: Actual depth reached in meters
- **discoveries**: Number of discoveries made
- **Returns**: Boolean success indicator

#### create-derivative
```clarity
(create-derivative (mission-id uint) (derivative-type (string-ascii 20))
                   (predicted-value uint) (strike-price uint) (expiry-blocks uint))
```
Create a derivative contract for mission outcome prediction.
- **mission-id**: Associated mission ID
- **derivative-type**: "depth", "discovery", or "success"
- **predicted-value**: Predicted outcome value
- **strike-price**: Price per share in microSTX
- **expiry-blocks**: Blocks until expiry
- **Returns**: Derivative ID (uint)

#### buy-derivative
```clarity
(buy-derivative (derivative-id uint) (shares uint))
```
Purchase shares of a derivative.
- **derivative-id**: ID of the derivative
- **shares**: Number of shares to purchase
- **Returns**: Boolean success indicator

#### settle-derivative
```clarity
(settle-derivative (derivative-id uint))
```
Settle a derivative after mission completion.
- **derivative-id**: ID of the derivative to settle
- **Returns**: Settlement value (uint)

#### claim-derivative-payout
```clarity
(claim-derivative-payout (derivative-id uint))
```
Claim payout from a settled derivative.
- **derivative-id**: ID of the derivative
- **Returns**: Payout amount (uint)

### Read-Only Functions

#### get-mission
```clarity
(get-mission (mission-id uint))
```
Retrieve mission details.

#### get-mission-funding
```clarity
(get-mission-funding (mission-id uint) (funder principal))
```
Get funding amount contributed by a specific funder.

#### get-derivative
```clarity
(get-derivative (derivative-id uint))
```
Retrieve derivative details.

#### get-derivative-position
```clarity
(get-derivative-position (derivative-id uint) (holder principal))
```
Get holder's position in a derivative.

#### get-tech-score
```clarity
(get-tech-score (operator principal))
```
Retrieve operator's technology advancement score.

#### get-mission-nonce
```clarity
(get-mission-nonce)
```
Get current mission counter.

#### get-derivative-nonce
```clarity
(get-derivative-nonce)
```
Get current derivative counter.

#### get-success-rate
```clarity
(get-success-rate (operator principal))
```
Calculate operator's mission success rate as a percentage.

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings:
```bash
cd DeepBlue_contract
cat settings/Testnet.toml
```

2. Generate a testnet account:
```bash
clarinet accounts get deployer
```

3. Fund your testnet account:
   - Visit the [Stacks Testnet Faucet](https://explorer.stacks.co/sandbox/faucet?chain=testnet)
   - Enter your testnet address

4. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings:
```bash
cat settings/Mainnet.toml
```

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan:
```bash
cat deployments/default.mainnet-plan.yaml
```

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Verification

After deployment, verify the contract:

```bash
# Get contract info
clarinet console

# In the console
(contract-call? .DeepBlue get-mission-nonce)
```

## Security Notes

### Audit Status
This contract has not been professionally audited. Use at your own risk.

### Security Considerations

1. **Access Control**
   - Mission completion restricted to mission operator only
   - No admin functions for emergency pause or upgrade
   - Contract owner has no special privileges after deployment

2. **Fund Security**
   - Funds held in contract escrow until mission completion
   - Automatic fund release on successful mission completion
   - 2% platform fee deducted from payouts
   - No withdrawal mechanism for failed missions (funds locked)

3. **Economic Risks**
   - Derivative payouts calculated with accuracy bonus formula
   - Risk of insufficient pool funds if accuracy calculations overflow
   - No slippage protection on derivative purchases
   - Fixed strike prices may not reflect market dynamics

4. **Known Limitations**
   - No refund mechanism for mission funders if mission fails
   - Mission operators can self-report results without verification
   - Derivative settlement relies on operator-provided data
   - No oracle integration for external verification
   - Block height-based expiry may not align with real-world timing

5. **Best Practices**
   - Verify mission operator reputation before funding
   - Start with small investment amounts
   - Understand derivative payout mechanics before purchasing
   - Monitor block height for derivative expiry
   - Check mission status before buying derivatives

### Potential Vulnerabilities

- **Oracle Problem**: Mission results self-reported by operators without external verification
- **Failed Mission Funds**: No mechanism to return funds to funders if mission fails
- **Payout Calculation**: Integer division in accuracy percentage may lead to rounding issues
- **Reentrancy**: Protected by Clarity's design, but test thoroughly in production scenarios
- **Front-running**: Public mempool may allow front-running on derivative purchases

### Recommendations

1. Conduct professional security audit before mainnet deployment
2. Implement oracle integration for verifiable mission results
3. Add refund mechanism for failed missions
4. Consider time-weighted average pricing for derivatives
5. Add emergency pause functionality for critical issues
6. Implement gradual decentralization with governance mechanism
7. Add comprehensive test suite covering edge cases
8. Consider implementing slippage protection

## Development Roadmap

### Phase 1 (Current)
- Basic mission creation and funding
- Derivative trading functionality
- Reputation system

### Phase 2 (Planned)
- Oracle integration for mission verification
- Automated market maker for derivatives
- Governance token and DAO structure

### Phase 3 (Future)
- Multi-chain deployment
- NFT certificates for mission participation
- Partnership integrations with marine research institutions

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Disclaimer

This software is provided "as is" without warranty of any kind. The developers are not responsible for any losses incurred through the use of this smart contract. Always conduct your own research and risk assessment before interacting with any blockchain application.

## Contact

For questions, issues, or collaboration inquiries:
- GitHub Issues: [Create an issue](https://github.com/yourusername/DeepBlue/issues)
- Documentation: [Project Wiki](https://github.com/yourusername/DeepBlue/wiki)

## Acknowledgments

Built with Clarity on the Stacks blockchain. Inspired by the need for decentralized funding mechanisms for ocean exploration and marine technology advancement.
