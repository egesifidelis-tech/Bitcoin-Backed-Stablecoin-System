# 🪙 Bitcoin-Backed Stablecoin System

A decentralized stablecoin system built on the Stacks blockchain that enables users to mint USD-pegged stablecoins by depositing STX as collateral. The system features over-collateralized vaults, automated liquidation mechanisms, and oracle-based price feeds.

## ✨ Features

- **🏦 Vault Management**: Create and manage collateralized debt positions
- **💰 Collateral Operations**: Deposit and withdraw STX as collateral
- **🎯 Stablecoin Minting**: Mint BTC-Stable tokens against your collateral
- **🔥 Debt Repayment**: Burn stablecoins to reduce vault debt
- **⚡ Liquidation System**: Automated liquidation for undercollateralized vaults
- **📊 Oracle Integration**: Dynamic BTC price feeds for accurate collateral valuation
- **💸 Stability Fees**: Automatic accrual of stability fees over time
- **🛡️ Health Monitoring**: Real-time vault health ratio tracking

## 📋 System Parameters

- **Collateral Ratio**: 150% (minimum collateral required)
- **Liquidation Ratio**: 120% (threshold for liquidation)
- **Liquidation Penalty**: 10% (incentive for liquidators)
- **Stability Fee Rate**: 0.02% per block
- **Default BTC Price**: $40,000 (updatable via oracle)

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet with STX for testing

### Installation

```bash
git clone <repository-url>
cd Bitcoin-Backed-Stablecoin-System
npm install
```

### Testing

```bash
clarinet check
npm test
```

## 📖 Usage Guide

### 1️⃣ Create a Vault

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System create-vault)
```

Returns a unique vault ID for your collateralized position.

### 2️⃣ Deposit Collateral

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System deposit-collateral u1 u1000000)
```

Deposit STX tokens as collateral into your vault (amounts in micro-STX).

### 3️⃣ Mint Stablecoin

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System mint-stablecoin u1 u100)
```

Mint BTC-Stable tokens against your collateral. The system ensures you maintain the minimum collateral ratio.

### 4️⃣ Check Vault Health

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System get-vault-health u1)
```

Monitor your vault's health ratio. Values below 120 are at risk of liquidation.

### 5️⃣ Repay Debt

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System burn-stablecoin u1 u50)
```

Burn stablecoins to reduce your vault's debt.

### 6️⃣ Withdraw Collateral

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System withdraw-collateral u1 u500000)
```

Withdraw excess collateral while maintaining the minimum collateral ratio.

### 7️⃣ Liquidate Undercollateralized Vaults

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System liquidate-vault u2)
```

Liquidators can liquidate vaults below the 120% threshold and earn a 10% penalty reward.

## 🔧 Administrative Functions

### Set Oracle Address

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System set-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Only the contract owner can set the oracle address.

### Update BTC Price

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System update-btc-price u45000)
```

Only the designated oracle can update the BTC price feed.

## 📊 Read-Only Functions

### Get Vault Information

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System get-vault u1)
```

### Get User's Vault ID

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System get-user-vault 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Get Current BTC Price

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System get-btc-price)
```

### Get Total System Metrics

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System get-total-collateral)
(contract-call? .Bitcoin-Backed-Stablecoin-System get-total-debt)
```

### Check Token Balance

```clarity
(contract-call? .Bitcoin-Backed-Stablecoin-System get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## ⚠️ Error Codes

- `u100`: Owner only operation
- `u101`: Insufficient collateral
- `u102`: Vault not found
- `u103`: Insufficient balance
- `u104`: Invalid amount
- `u105`: Vault undercollateralized
- `u106`: Liquidation not allowed
- `u107`: Oracle not set
- `u108`: Invalid price
- `u109`: Vault already exists

## 🔒 Security Considerations

- Always maintain collateral ratio above 150% to avoid liquidation risk
- Monitor your vault health regularly, especially during price volatility
- Stability fees accrue over time and increase your debt
- Liquidations are irreversible once executed
- Only one vault per user is allowed

## 🏗️ Architecture

### Core Components

1. **Fungible Token**: BTC-Stable stablecoin implementation
2. **Vault System**: Manages collateralized debt positions
3. **Oracle Integration**: Price feed mechanism for collateral valuation
4. **Liquidation Engine**: Automated liquidation for risky positions
5. **Fee Mechanism**: Stability fee calculation and accrual

### Data Structures

- **Vaults Map**: Stores vault data (owner, collateral, debt, status)
- **User Vaults Map**: Maps users to their vault IDs
- **Liquidation History**: Records all liquidation events

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure they pass
5. Submit a pull request

## 📄 License

This project is open source and available under the MIT License.

## 🔗 Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Blockchain](https://www.stacks.co/)

## 📞 Support

For questions, issues, or feature requests, please open an issue on GitHub.

---

**Built with ❤️ on Stacks**

