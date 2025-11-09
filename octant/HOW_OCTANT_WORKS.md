# How Octant Address Works in Your Strategy

## 🎯 Quick Answer

**The Octant address is set during deployment, not added later.** It's passed to your strategy constructor and stored in the BaseStrategy. The donation happens automatically when `report()` is called.

---

## 📝 Step-by-Step: How It Works

### Step 1: Get Octant dragonRouter Address

You need the Octant V2 `dragonRouter` address. This is a pre-deployed contract on mainnet.

**How to get it:**
- Check Octant V2 documentation
- Ask Octant team during hackathon
- Look for deployed contracts on mainnet

**Example:**
```bash
DRAGON_ROUTER=0x...  # Octant V2 dragonRouter address
```

---

### Step 2: Set It in Your .env File

```bash
# In your .env file
DRAGON_ROUTER=0x...  # Octant V2 dragonRouter address
```

---

### Step 3: Pass It During Deployment

When you deploy your strategy, the Octant address is passed as a constructor parameter:

```solidity
// In DeployKalaniStrategy.s.sol (line 32)
address dragonRouter = vm.envAddress("DRAGON_ROUTER");

// Factory constructor (line 50-55)
YieldDonatingStrategyFactory factory = new YieldDonatingStrategyFactory(
    management,
    dragonRouter,  // ← Octant address goes here
    keeper,
    emergencyAdmin
);

// Strategy deployment (line 61-65)
factory.newKalaniStrategy(
    kalaniVault,
    asset,
    strategyName
    // dragonRouter is already set in factory
);
```

---

### Step 4: Strategy Stores It

```solidity
// In KalaniOctantStrategy.sol constructor (line 40-60)
constructor(
    address _kalaniVault,
    address _asset,
    string memory _name,
    address _management,
    address _keeper,
    address _emergencyAdmin,
    address _donationAddress,  // ← Octant dragonRouter address
    bool _enableBurning,
    address _tokenizedStrategyAddress
)
    BaseStrategy(
        _asset,
        _name,
        _management,
        _keeper,
        _emergencyAdmin,
        _donationAddress,  // ← Passed to BaseStrategy
        _enableBurning,
        _tokenizedStrategyAddress
    )
{
    // Kalani vault setup...
    kalaniVault = IERC4626(_kalaniVault);
}
```

**The `_donationAddress` (Octant dragonRouter) is:**
- Stored in BaseStrategy
- Used automatically when profits are reported
- **Immutable** - cannot be changed after deployment

---

### Step 5: Automatic Donation on Report

When `report()` is called, the TokenizedStrategy automatically:

1. Calculates profit (current assets - previous assets)
2. Mints profit shares to the donation address (Octant dragonRouter)
3. Users keep their original deposit

```solidity
// This happens automatically in TokenizedStrategy
// When keeper calls: strategy.report()

// TokenizedStrategy:
// 1. Calls your _harvestAndReport()
// 2. Calculates profit
// 3. Mints shares to donationAddress (Octant dragonRouter)
// 4. Returns profit/loss
```

---

## 🔄 The Complete Flow

```
1. Deployment
   ↓
   You pass Octant dragonRouter address to factory
   ↓
   Factory passes it to strategy constructor
   ↓
   Strategy stores it in BaseStrategy
   ↓
   ✅ Octant address is now set (immutable)

2. User Deposits
   ↓
   User deposits USDC into your strategy
   ↓
   Your strategy deposits into Kalani vault
   ↓
   Kalani vault generates yield

3. Keeper Calls Report
   ↓
   keeper.report()
   ↓
   TokenizedStrategy calls _harvestAndReport()
   ↓
   Your strategy returns total assets
   ↓
   TokenizedStrategy calculates profit
   ↓
   TokenizedStrategy mints profit shares to Octant dragonRouter
   ↓
   ✅ Donation complete!

4. User Withdraws
   ↓
   User redeems shares
   ↓
   User receives original deposit
   ↓
   (Yield already donated to Octant)
```

---

## 📋 What You Need to Do

### 1. Get Octant dragonRouter Address

**Options:**
- Check Octant V2 documentation
- Ask Octant team during hackathon
- Look for deployed contracts on mainnet/explorer

**For testing/hackathon:**
- Octant team may provide a test address
- Or you can use a placeholder address for testing

### 2. Add to .env

```bash
DRAGON_ROUTER=0x...  # Octant V2 dragonRouter address
```

### 3. Deploy Strategy

```bash
forge script script/DeployKalaniStrategy.s.sol:DeployKalaniStrategy \
  --rpc-url $RPC_URL \
  --broadcast
```

The Octant address is automatically included in the deployment!

---

## 🔍 Code Details

### Where Octant Address is Stored

```solidity
// BaseStrategy (inherited by your strategy)
// The donationAddress is stored here
// It's used by YieldDonatingTokenizedStrategy

// When report() is called:
// 1. TokenizedStrategy calculates profit
// 2. Mints shares to donationAddress
// 3. donationAddress = Octant dragonRouter
```

### How Donation Happens

```solidity
// In YieldDonatingTokenizedStrategy (handled automatically)
// When profit is detected:

// Mint profit shares to donation address
_mint(donationAddress, profitShares);

// This happens automatically - you don't write this code!
```

---

## ⚠️ Important Notes

1. **Immutable**: Once set, the Octant address cannot be changed
2. **Set at Deployment**: Must be provided during strategy deployment
3. **Automatic**: Donation happens automatically on `report()`
4. **100% of Profits**: All profits go to Octant (not configurable in this strategy)

---

## 🎯 For Hackathon

### What You Need:

1. **Octant dragonRouter Address**
   - Get from Octant team or documentation
   - Add to `.env` as `DRAGON_ROUTER`

2. **Deploy Strategy**
   - Run deployment script
   - Octant address is automatically included

3. **Test Donation**
   - Deposit funds
   - Wait for yield
   - Call `report()`
   - Check Octant dragonRouter received shares

---

## 📝 Example .env Configuration

```bash
# Kalani Vault (from kalani.yearn.fi/explore)
KALANI_VAULT_ADDRESS=0x83F2...BEEA  # Example: Savings USDC

# Asset
ASSET_ADDRESS=0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48  # USDC

# Octant V2 dragonRouter (get from Octant team/docs)
DRAGON_ROUTER=0x...  # Octant V2 dragonRouter address

# Roles (use your address for testing)
MANAGEMENT=0x...
KEEPER=0x...
EMERGENCY_ADMIN=0x...
```

---

## ✅ Summary

1. **Get Octant dragonRouter address** (from Octant team/docs)
2. **Add to .env** as `DRAGON_ROUTER`
3. **Deploy strategy** - address is automatically included
4. **Donation happens automatically** when `report()` is called
5. **100% of profits** go to Octant dragonRouter

**You don't manually "add" the address - it's set during deployment and works automatically!** 🎉



