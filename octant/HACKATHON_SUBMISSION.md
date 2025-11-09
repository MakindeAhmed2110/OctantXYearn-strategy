# Kalani Octant Strategy - Hackathon Submission

## 🎯 Project Overview

**Kalani Octant Strategy** is a Yearn V3 Tokenized Strategy that integrates Kalani-deployed Yearn V3 vaults with Octant V2's donation mechanism. It demonstrates composability between Yearn V3, Kalani, and Octant V2.

## ✨ Key Features

- ✅ **100% Yield Donation**: All profits automatically donated to Octant V2
- ✅ **ERC4626 Compliant**: Works with any ERC4626-compatible vault
- ✅ **Yearn V3 Compatible**: Full integration with Yearn V3 Tokenized Strategy standard
- ✅ **Kalani Integration**: Deposits into Kalani-deployed Yearn V3 vaults
- ✅ **Zero Fees**: Users pay no performance fees
- ✅ **Loss Protection**: Optional burning of Octant shares on losses

## 🏗️ Architecture

```
Users → KalaniOctantStrategy → Kalani Vault (ERC4626) → Yield
                                    ↓
                        100% Profits → Octant dragonRouter
```

### How TokenizedStrategy Works

1. **Proxy Pattern**: Strategy uses delegatecall to TokenizedStrategy for ERC4626 logic
2. **You Only Override 3 Functions**:
   - `_deployFunds()`: Deposit to Kalani vault
   - `_freeFunds()`: Withdraw from Kalani vault
   - `_harvestAndReport()`: Return total assets
3. **TokenizedStrategy Handles**: ERC4626 compliance, shares, accounting, profit/loss

## 📁 Project Structure

```
octant/
├── src/
│   ├── strategies/
│   │   └── kalani/
│   │       └── KalaniOctantStrategy.sol  # Main strategy
│   ├── interfaces/
│   └── test/
│       └── kalani/
│           └── KalaniOperationTest.t.sol  # Tests
├── script/
│   ├── DeployKalaniStrategy.s.sol  # Deployment script
│   └── FindKalaniVaults.s.sol  # Helper to find vaults
├── DEPLOYMENT_GUIDE.md  # Detailed deployment instructions
└── .env.example  # Environment template
```

## 🚀 Quick Start

### 1. Find Kalani Vault

Visit [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore):
- Select network (Mainnet, Base, Arbitrum, etc.)
- Find vault for your asset (USDC, DAI, WETH)
- Copy vault address

### 2. Set Up Environment

```bash
cp .env.example .env
# Edit .env with your configuration
```

### 3. Deploy

```bash
# Build
make build

# Deploy to Tenderly fork
forge script script/DeployKalaniStrategy.s.sol:DeployKalaniStrategy \
  --rpc-url https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff \
  --broadcast \
  -vvv
```

### 4. Test

```bash
# Run tests
make test

# Or specific tests
make test-contract contract=KalaniOperationTest
```

## 📋 Deployment Checklist

- [ ] Find Kalani vault address at kalani.yearn.fi/explore
- [ ] Set up .env file with all required addresses
- [ ] Get test ETH on Tenderly fork (request from organizers)
- [ ] Deploy factory and strategy
- [ ] Verify deployment addresses
- [ ] Test deposit/withdraw
- [ ] Test report() to verify donation
- [ ] Document deployment addresses

## 🔗 Integration Points

### Kalani Vault
- **Source**: [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
- **Requirement**: ERC4626 compliant
- **Asset**: Must match strategy asset

### Octant V2
- **dragonRouter**: Receives minted profit shares
- **Integration**: Automatic via YieldDonatingTokenizedStrategy

### Yearn V3
- **TokenizedStrategy**: ERC4626 implementation
- **BaseStrategy**: Abstract contract to inherit
- **Factory**: Deployment pattern

## 📊 How It Works

### Deposit Flow
1. User calls `deposit(amount)`
2. TokenizedStrategy handles ERC4626 logic
3. Calls `_deployFunds()` → Deposits to Kalani vault
4. User receives shares

### Yield Generation
1. Kalani vault generates yield (accrues in exchange rate)
2. `convertToAssets()` increases over time

### Report Flow
1. Keeper calls `report()`
2. `_harvestAndReport()` calculates total assets
3. TokenizedStrategy compares to previous report
4. **On Profit**: Mints shares to Octant dragonRouter (100%)
5. **On Loss**: Burns Octant shares (if enabled)

### Withdrawal Flow
1. User calls `redeem(shares)`
2. TokenizedStrategy handles ERC4626 logic
3. Calls `_freeFunds()` → Withdraws from Kalani vault
4. User receives original deposit (yield already donated)

## 🧪 Testing

### Test Coverage
- ✅ Strategy deployment
- ✅ Deposit/withdraw flows
- ✅ Kalani vault integration
- ✅ Profit donation mechanism
- ✅ Loss protection (if enabled)
- ✅ Edge cases

### Run Tests
```bash
# All tests
make test

# Kalani-specific
make test-contract contract=KalaniOperationTest

# With traces
make trace
```

## 📝 Deployment Addresses

### Tenderly Fork (Hackathon)
- **Network**: Ethereum Mainnet Fork
- **RPC**: `https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff`
- **Factory**: `[Deploy to get address]`
- **Strategy**: `[Deploy to get address]`

## 🔒 Security Considerations

- ✅ Permissionless deposits/withdrawals
- ✅ Only keeper/management can call `report()`
- ✅ Emergency admin can shutdown strategy
- ✅ Loss protection via share burning (optional)
- ✅ Immutable Kalani vault (set in constructor)
- ✅ Asset validation on deployment

## 📚 Documentation

- [Deployment Guide](./DEPLOYMENT_GUIDE.md) - Detailed deployment instructions
- [Yearn V3 Strategy Guide](https://docs.yearn.fi/developers/v3/strategy_writing_guide)
- [Tokenized Strategy Spec](https://github.com/yearn/tokenized-strategy/blob/master/SPECIFICATION.md)
- [ERC4626 Standard](https://eips.ethereum.org/EIPS/eip-4626)

## 🎓 What This Demonstrates

1. **Composability**: Yearn V3 + Kalani + Octant V2
2. **ERC4626 Standard**: Works with any compliant vault
3. **Tokenized Strategy Pattern**: Minimal code, maximum functionality
4. **Public Goods Funding**: 100% yield donation to Octant
5. **Multi-Chain Ready**: Works on any chain with Kalani vaults

## 🤝 Resources

- **Kalani Vaults**: [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
- **Aave Markets**: [app.aave.com](https://app.aave.com) (for reference)
- **Yearn Docs**: [docs.yearn.fi](https://docs.yearn.fi)
- **Tenderly Fork**: [virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff](https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff)

## 📄 License

MIT



