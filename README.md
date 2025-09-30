# 🏭 Micro-Factory Crowdfunding

A decentralized crowdfunding platform for small-scale, local 3D-printing hubs with transparent on-chain profit-sharing built on the Stacks blockchain.

## 🎯 Overview

This smart contract enables investors to fund micro-factories (3D-printing hubs) and receive proportional profit distributions based on their investment share. All transactions and profit-sharing are transparent and executed on-chain.

## ✨ Features

- 🚀 **Create Factories**: Factory owners can create crowdfunding campaigns with customizable goals and profit-share percentages
- 💰 **Invest in Factories**: Investors can fund promising micro-factories with STX tokens
- 📊 **Transparent Profit Sharing**: Automated profit distribution based on investment proportions
- ⏱️ **Time-Based Funding**: Configurable funding deadlines for each factory
- 🔄 **Refund Mechanism**: Investors can withdraw funds if funding goals aren't met by deadline
- 🏆 **Claim Profits**: Investors claim their share of factory profits anytime
- 🔒 **Secure & Trustless**: All logic executed on-chain with no intermediaries

## 📋 Contract Functions

### Public Functions

#### `create-factory`
```clarity
(create-factory (name (string-ascii 50)) (funding-goal uint) (profit-share-percentage uint) (funding-duration uint))
```
Creates a new micro-factory crowdfunding campaign.
- **name**: Factory name (max 50 characters)
- **funding-goal**: Target amount in microSTX
- **profit-share-percentage**: Percentage of profits to share (0-100)
- **funding-duration**: Funding period in blocks
- **Returns**: Factory ID

#### `invest`
```clarity
(invest (factory-id uint) (amount uint))
```
Invest STX tokens in a factory campaign.
- **factory-id**: Target factory ID
- **amount**: Investment amount in microSTX
- **Returns**: Success boolean

#### `withdraw-investment`
```clarity
(withdraw-investment (factory-id uint))
```
Withdraw investment if funding goal wasn't met by deadline.
- **factory-id**: Target factory ID
- **Returns**: Success boolean

#### `deposit-profits`
```clarity
(deposit-profits (factory-id uint) (amount uint))
```
Factory owner deposits profits for distribution to investors.
- **factory-id**: Factory ID
- **amount**: Profit amount in microSTX
- **Returns**: Success boolean

#### `claim-profits`
```clarity
(claim-profits (factory-id uint))
```
Investors claim their proportional share of factory profits.
- **factory-id**: Factory ID
- **Returns**: Success boolean

#### `close-factory`
```clarity
(close-factory (factory-id uint))
```
Factory owner closes the factory (prevents new investments).
- **factory-id**: Factory ID
- **Returns**: Success boolean

### Read-Only Functions

#### `get-factory`
Returns complete factory information.

#### `get-investment`
Returns investor's investment details for a specific factory.

#### `get-investor-count`
Returns total number of investors for a factory.

#### `calculate-investor-share`
Calculates investor's ownership percentage (in basis points, 10000 = 100%).

#### `calculate-claimable-profits`
Returns amount of profits available for an investor to claim.

## 🚀 Usage Example

### 1️⃣ Create a Factory
```clarity
(contract-call? .Micro-Factory-Crowdfunding create-factory 
  "Downtown 3D Hub" 
  u100000000 
  u75 
  u1440)
```
Creates a factory with 100 STX goal, 75% profit share, 1440 blocks (~10 days) deadline.

### 2️⃣ Invest in Factory
```clarity
(contract-call? .Micro-Factory-Crowdfunding invest u0 u25000000)
```
Invests 25 STX in factory ID 0.

### 3️⃣ Deposit Profits (Factory Owner)
```clarity
(contract-call? .Micro-Factory-Crowdfunding deposit-profits u0 u50000000)
```
Factory owner deposits 50 STX in profits.

### 4️⃣ Claim Profits (Investor)
```clarity
(contract-call? .Micro-Factory-Crowdfunding claim-profits u0)
```
Investor claims their proportional share of profits.

### 5️⃣ Withdraw Investment (If Funding Failed)
```clarity
(contract-call? .Micro-Factory-Crowdfunding withdraw-investment u0)
```
Withdraw investment after deadline if funding goal wasn't reached.

## 🛠️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed

### Setup
```bash
git clone <repository-url>
cd Micro-Factory-Crowdfunding
clarinet check
```

### Testing
```bash
clarinet test
```

## 📊 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Only factory owner can perform this action |
| u101 | err-not-found | Factory not found or inactive |
| u102 | err-already-exists | Resource already exists |
| u103 | err-invalid-amount | Invalid amount specified |
| u104 | err-funding-complete | Funding goal already reached |
| u105 | err-funding-incomplete | Funding goal not yet reached |
| u106 | err-no-investment | No investment found for this investor |
| u107 | err-already-withdrawn | Investment already withdrawn |
| u108 | err-cannot-withdraw | Cannot withdraw (funding succeeded) |
| u109 | err-no-profits | No profits available to claim |
| u110 | err-invalid-params | Invalid parameters provided |

## 🔐 Security Considerations

- Factory owners cannot access investor funds directly
- Profit distribution is proportional and automated
- Investors can only withdraw if funding fails by deadline
- All state changes are atomic and verifiable on-chain

## 📄 License

MIT

## 🤝 Contributing

Contributions welcome! Please open an issue or submit a pull request.

---

**Built with ❤️ on Stacks blockchain**
