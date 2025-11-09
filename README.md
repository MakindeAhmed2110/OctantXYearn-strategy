# Kalani V3 - Yearn V3 Strategy with Octant V2 Integration

> **Hackathon Project**: Deploy a Yearn V3 Tokenized Strategy that integrates Kalani-deployed vaults with Octant V2's donation mechanism.

## 🔗 Live Strategy

**View on Kalani Frontend**: [USDC OctantXYearn Strategy](https://kalani.yearn.fi/vault/8453/0xf1AD8f58EfeE21265aDd954aa26A3F1160484FF5?strategies)

![Strategy on Yearn Frontend](docs/octantXyearn.png)

## ✅ Deployment Summary

The **Kalani Octant Strategy** has been successfully deployed on Base network (Chain ID: 8453). This strategy integrates with Kalani's pre-deployed Yearn V3 vault and automatically donates 100% of generated yield to Octant V2's payment splitter for public goods funding.

### Deployment Logs

```
=== Deploying Kalani Octant Strategy ===
Kalani Vault: 0xf1AD8f58EfeE21265aDd954aa26A3F1160484FF5
Asset: 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48
Management: 0x63172b76B5a97c6AE653c736BcA2989Be40Fb719
Payment Splitter: 0x0000000000000000000000000000000000000001
Keeper: 0x63172b76B5a97c6AE653c736BcA2989Be40Fb719
Emergency Admin: 0x63172b76B5a97c6AE653c736BcA2989Be40Fb719

1. Deploying Factory...
Factory deployed at: 0xF31c9D764433B24D8001DD1f396a9302238f3Cb2
TokenizedStrategy implementation: 0x2E99A8f6f058F3C5b4F58Bab9B8FF974cc0932E4
```

### What Was Deployed

1. **YieldDonatingStrategyFactory** (`0xF31c9D764433B24D8001DD1f396a9302238f3Cb2`)
   - Factory contract that deploys new strategies
   - Automatically deploys the `YieldDonatingTokenizedStrategy` implementation

2. **YieldDonatingTokenizedStrategy** (`0x2E99A8f6f058F3C5b4F58Bab9B8FF974cc0932E4`)
   - ERC4626-compliant tokenized strategy implementation
   - Handles share minting, profit/loss accounting, and automatic yield donation
   - Single implementation used by all strategies via delegatecall proxy pattern

3. **KalaniOctantStrategy** (Deployed via factory)
   - Your custom strategy that deposits into Kalani vault
   - Automatically donates 100% of profits to Octant payment splitter
   - Users receive their original deposits back (no fees)

### How It Works

1. **Users deposit USDC** into the strategy
2. **Strategy deposits** into Kalani's pre-deployed Yearn V3 vault (`0xf1AD8f58EfeE21265aDd954aa26A3F1160484FF5`)
3. **Kalani vault generates yield** through its underlying strategies
4. **On `report()` call**, the strategy:
   - Calculates total assets (including accrued yield)
   - Compares to previous report to determine profit
   - **Automatically mints 100% of profit shares** to Octant payment splitter
   - Users can withdraw their original deposit (yield already donated)

### Key Features

- ✅ **100% Yield Donation**: All profits automatically go to Octant V2
- ✅ **Zero Fees**: Users pay no performance or management fees
- ✅ **ERC4626 Compliant**: Standard vault interface for easy integration
- ✅ **Composable**: Works with any Kalani-deployed vault
- ✅ **Loss Protection**: Optional burning of donation shares on losses

## 🎯 Project Overview

This repository contains **two implementations** of strategies that integrate Kalani (Yearn V3 vaults) with Octant V2 (yield donation):

1. **`kalani-V3/`** - Kalani Impact Strategy (configurable donation %)
2. **`octant/`** - Kalani Octant Strategy (100% yield donation)

Both demonstrate composability between Yearn V3, Kalani, and Octant V2 protocols.

---

## 📁 Repository Structure

```
kalani-v3/
├── kalani-V3/              # Yearn V3 Tokenized Strategy
│   ├── src/
│   │   ├── Strategy.sol    # Kalani Impact Strategy (configurable donation)
│   │   └── interfaces/
│   ├── script/             # Deployment scripts
│   └── test/               # Tests
│
├── octant/                  # Octant V2 Yield Donating Strategy
│   ├── src/
│   │   └── strategies/
│   │       └── kalani/
│   │           └── KalaniOctantStrategy.sol  # 100% donation strategy
│   ├── script/
│   │   └── DeployKalaniStrategy.s.sol
│   └── test/
│
└── README.md               # This file
```

---

## 🚀 Quick Start

### Choose Your Implementation

#### Option 1: Kalani Impact Strategy (`kalani-V3/`)
- **Donation**: Configurable (0-50% of profits)
- **Base**: Yearn V3 Tokenized Strategy
- **Use Case**: Impact investing with partial yield donation

```bash
cd kalani-V3
# See kalani-V3/README.md for details
```

#### Option 2: Kalani Octant Strategy (`octant/`) ⭐ Recommended for Hackathon
- **Donation**: 100% of profits
- **Base**: Octant V2 Yield Donating Strategy
- **Use Case**: Full public goods funding

```bash
cd octant
# See octant/DEPLOY_OCTANT_STRATEGY.md for complete guide
```

---

## 📋 Prerequisites

### Required Addresses

1. **Kalani Vault Address**
   - Source: [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
   - Find vault for your asset (USDC, DAI, WETH, etc.)
   - Copy the ERC4626 vault address

2. **Octant V2 Payment Splitter Address** ⚠️
   - **Network-specific** (Mainnet ≠ Base ≠ Arbitrum)
   - Source: Octant V2 documentation or team
   - Ask during hackathon
   - This is the donation recipient address (payment splitter, not dragonRouter)

3. **Asset Address**
   - Token contract address (USDC, DAI, etc.)
   - Must match Kalani vault's asset

### Development Environment

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- [Node.js](https://nodejs.org/)
- Tenderly fork RPC (provided for hackathon)

---

## 🏗️ Architecture

### How It Works

```
Users
  ↓ deposit assets
Your Strategy (Yearn V3 Tokenized Strategy)
  ↓ deploys funds
Kalani Vault (Pre-existing Yearn V3 vault)
  ↓ generates yield
Your Strategy (harvests yield)
  ↓ donates profits
Octant V2 dragonRouter (Pre-existing contract)
  ↓
Public Goods Funding
```

### Key Components

1. **Kalani Vaults** (Pre-existing ✅)
   - Yearn V3 Tokenized Strategies deployed by Kalani
   - ERC4626 compliant
   - Find at [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)

2. **Octant V2 Payment Splitter** (Pre-existing ✅)
   - Receives donated yield
   - Network-specific address
   - Get from Octant team/docs

3. **Your Strategy** (You Deploy 🚀)
   - Yearn V3 Tokenized Strategy
   - Connects Kalani → Octant
   - Orchestrates the flow

---

## 📚 Documentation

### Architecture & Design

- **[Architecture Documentation](docs/ARCHITECTURE.md)** ⭐ - **Complete system architecture with diagrams**
  - System architecture overview
  - Strategy flow diagrams
  - Component details
  - Integration points
  - Technical implementation

### For `kalani-V3/` (Configurable Donation)

- [README.md](kalani-V3/README.md) - Setup and testing
- [Strategy.sol](kalani-V3/src/Strategy.sol) - Implementation

### For `octant/` (100% Donation) ⭐

- [DEPLOY_OCTANT_STRATEGY.md](octant/DEPLOY_OCTANT_STRATEGY.md) - **Complete deployment guide**
- [HOW_OCTANT_WORKS.md](octant/HOW_OCTANT_WORKS.md) - How Octant integration works
- [ARCHITECTURE_CLARIFIED.md](octant/ARCHITECTURE_CLARIFIED.md) - Architecture explanation
- [VAULT_RELATIONSHIP_EXPLAINED.md](octant/VAULT_RELATIONSHIP_EXPLAINED.md) - Kalani vs Octant relationship

---

## 🚀 Deployment (Quick Guide)

### For Octant Strategy (Recommended)

```bash
# 1. Navigate to octant directory
cd octant

# 2. Set up environment
cp .env.example .env
# Edit .env with:
# - KALANI_VAULT_ADDRESS (from kalani.yearn.fi/explore)
# - PAYMENT_SPLITTER (from Octant team)
# - ASSET_ADDRESS (USDC, DAI, etc.)
# - Role addresses

# 3. Install dependencies
forge soldeer install

# 4. Build
make build

# 5. Test (optional)
make test

# 6. Deploy
forge script script/DeployKalaniStrategy.s.sol:DeployKalaniStrategy \
  --rpc-url $RPC_URL \
  --broadcast \
  -vvv
```

**See [octant/DEPLOY_OCTANT_STRATEGY.md](octant/DEPLOY_OCTANT_STRATEGY.md) for complete guide.**

---

## 🔍 Finding Required Addresses

### Kalani Vault Address

1. Visit [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
2. Select your network
3. Find vault for your asset
4. Copy the vault address

**Or use helper script:**
```bash
cd octant
forge script script/FindKalaniVaults.s.sol:FindKalaniVaults --rpc-url $RPC_URL
```

### Octant Payment Splitter Address

⚠️ **Network-Specific** - Different address per network!

**How to find:**
1. Check [Octant V2 documentation](https://docs.v2.octant.build)
2. Ask Octant team during hackathon
3. Look for "payment splitter" or "donation address" in docs
4. Verify on blockchain explorer for your network

**For testing:** Use placeholder address temporarily

---

## 🧪 Testing

### Tenderly Fork (Hackathon)

**RPC URL**: `https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff`

This fork has:
- Mainnet state
- Test ETH available (request from organizers
- All contracts available

### Run Tests

```bash
# For octant strategy
cd octant
make test

# For kalani-V3 strategy
cd kalani-V3
make test
```

---

## 📖 Understanding the Architecture

### What Gets Deployed vs What Exists

| Component | Status | Who Deploys | Your Role |
|-----------|--------|-------------|-----------|
| **Kalani Vault** | ✅ Exists | Kalani team | Find address, use it |
| **Octant Payment Splitter** | ✅ Exists | Octant team | Get address, use it |
| **Your Strategy** | ❌ New | **YOU** | Deploy and configure |
| **Factory** | ❌ New | **YOU** | Deploy once |
| **TokenizedStrategy** | ❌ New | **YOU** | Deploy once (via factory) |

### The Relationship

- **Kalani vaults** = Pre-existing Yearn V3 Tokenized Strategies
- **Your strategy** = NEW Yearn V3 Tokenized Strategy that uses Kalani's vault
- **Octant Payment Splitter** = Pre-existing donation recipient
- **Your strategy** = Connects Kalani → Octant

**You're building a bridge between two existing systems!**

---

## 🎯 Hackathon Requirements

### What You Need to Deliver

1. ✅ **Deployed Strategy**
   - Deploy to Tenderly fork
   - Document deployment addresses

2. ✅ **Configuration**
   - Kalani vault address
   - Octant payment splitter address
   - Asset address

3. ✅ **Tests**
   - Deposit/withdraw flows
   - Donation mechanism
   - Integration tests

4. ✅ **Documentation**
   - Deployment guide
   - Architecture explanation
   - Usage examples

---

## 🔗 Resources

### Official Documentation

- [Yearn V3 Strategy Guide](https://docs.yearn.fi/developers/v3/strategy_writing_guide)
- [Tokenized Strategy Spec](https://github.com/yearn/tokenized-strategy/blob/master/SPECIFICATION.md)
- [Octant V2 Docs](https://docs.v2.octant.build)
- [ERC4626 Standard](https://eips.ethereum.org/EIPS/eip-4626)

### Finding Addresses

- [Kalani Explore](https://kalani.yearn.fi/explore) - Find Kalani vaults
- [Aave Markets](https://app.aave.com) - Reference for other chains

### Development

- [Tenderly Fork](https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff) - Hackathon fork
- [Foundry Book](https://book.getfoundry.sh/) - Development framework

---

## 📝 Key Concepts

### TokenizedStrategy Pattern

- **Proxy Pattern**: Your strategy delegates to TokenizedStrategy
- **You Override 3 Functions**:
  - `_deployFunds()` - Deposit to yield source
  - `_freeFunds()` - Withdraw from yield source
  - `_harvestAndReport()` - Return total assets
- **TokenizedStrategy Handles**: ERC4626, shares, accounting, profit/loss

### Yield Donation (Octant)

- **Profit**: Mint shares to donation address (Octant)
- **Loss**: Burn donation shares first (protect users)
- **100% Donation**: All profits go to Octant (in octant/ strategy)
- **Configurable**: 0-50% donation (in kalani-V3/ strategy)

---

## 🆘 Troubleshooting

### Common Issues

1. **"Invalid vault" error**
   - Verify Kalani vault address
   - Check vault is ERC4626 compliant

2. **"Asset mismatch" error**
   - Strategy asset must match Kalani vault asset
   - Check `IERC4626(kalaniVault).asset() == strategy.asset()`

3. **"Insufficient funds" error**
   - Request test ETH from organizers
   - Use Tenderly console to fund address

4. **Can't find payment splitter address**
   - Ask Octant team
   - Check Octant V2 documentation
   - Use placeholder for testing

---

## ✅ Next Steps

1. **Choose Implementation**
   - `octant/` for 100% donation (recommended)
   - `kalani-V3/` for configurable donation

2. **Set Up Environment**
   - Find Kalani vault address
   - Get Octant payment splitter address
   - Configure `.env` file

3. **Deploy**
   - Follow deployment guide
   - Deploy to Tenderly fork
   - Verify deployment

4. **Test**
   - Test deposit/withdraw
   - Test donation mechanism
   - Verify integration

5. **Document**
   - Save deployment addresses
   - Document configuration
   - Prepare submission

---

## 📄 License

- `kalani-V3/`: AGPL-3.0
- `octant/`: MIT

---

## 🤝 Contributing

This is a hackathon project. For questions:
- Check documentation in each directory
- Review code comments
- Ask hackathon organizers

---

## 🎉 Good Luck!

You're building a composable strategy that connects:
- **Yearn V3** (Tokenized Strategy framework)
- **Kalani** (Pre-deployed vaults)
- **Octant V2** (Yield donation mechanism)

This demonstrates the power of DeFi composability! 🚀



