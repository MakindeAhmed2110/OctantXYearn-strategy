# Kalani vs Octant: Deployment Order & Relationship Explained

## 🎯 Quick Answer

**NEITHER Kalani nor Octant gets deployed by you!** They are both **pre-existing infrastructure** that your strategy connects to.

**What YOU deploy:**
- ✅ **Your Strategy Contract** (`KalaniOctantStrategy.sol`)
- ✅ **Factory** (deploys your strategy)
- ✅ **TokenizedStrategy Implementation** (ERC4626 logic)

**What already exists:**
- ✅ **Kalani Vaults** (already deployed by Kalani team)
- ✅ **Octant V2 dragonRouter** (already deployed by Octant team)

---

## 📊 The Complete Picture

```
┌─────────────────────────────────────────────────────────────┐
│                    PRE-EXISTING INFRASTRUCTURE              │
│  (You don't deploy these - they're already on mainnet)      │
└─────────────────────────────────────────────────────────────┘

┌──────────────────────┐              ┌──────────────────────┐
│   Kalani Vault       │              │  Octant V2            │
│   (ERC4626)          │              │  dragonRouter         │
│                      │              │                       │
│  - Already deployed  │              │  - Already deployed  │
│  - On mainnet        │              │  - On mainnet         │
│  - Generates yield   │              │  - Receives donations│
│  - Find at:          │              │  - Get address from  │
│    kalani.yearn.fi   │              │    Octant docs        │
└──────────────────────┘              └──────────────────────┘
         ▲                                    ▲
         │                                    │
         │ deposits funds                    │ receives profits
         │                                    │
         └────────────────────────────────────┘
                      │
                      │ YOUR STRATEGY (What you deploy)
                      ▼
         ┌────────────────────────────────────┐
         │   KalaniOctantStrategy             │
         │   (Yearn V3 Tokenized Strategy)    │
         │                                     │
         │  - YOU deploy this                 │
         │  - Connects to Kalani vault        │
         │  - Donates to Octant dragonRouter  │
         │  - Orchestrates the flow           │
         └────────────────────────────────────┘
                      ▲
                      │
                      │ users deposit
                      │
         ┌────────────────────────────────────┐
         │         Users                      │
         │  - Deposit USDC, DAI, etc.        │
         │  - Receive strategy shares         │
         │  - Withdraw original deposit       │
         └────────────────────────────────────┘
```

---

## 🔄 How They Relate

### 1. **Kalani Vault** (Yield Source)
- **Role**: The "bank" where assets earn yield
- **Status**: ✅ Already deployed on mainnet
- **What it does**: 
  - Accepts deposits (ERC4626)
  - Generates yield over time
  - Exchange rate increases (yield accrues)
- **How you use it**: 
  - Find address at [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
  - Pass address to your strategy constructor
  - Your strategy deposits into it

### 2. **Octant V2 dragonRouter** (Donation Recipient)
- **Role**: Receives donated yield for public goods
- **Status**: ✅ Already deployed on mainnet
- **What it does**:
  - Receives profit shares (minted by TokenizedStrategy)
  - Routes donations to impact projects
  - Tracks donation history
- **How you use it**:
  - Get address from Octant V2 documentation
  - Pass address to your strategy constructor
  - Your strategy mints profit shares to it

### 3. **Your Strategy** (The Orchestrator)
- **Role**: Connects users → Kalani → Octant
- **Status**: ❌ You deploy this
- **What it does**:
  - Accepts user deposits
  - Deposits into Kalani vault
  - Harvests yield
  - Donates profits to Octant
  - Returns original deposits to users

---

## 📝 Deployment Order (What Actually Happens)

### Step 1: Find Pre-Existing Addresses
```bash
# 1. Find Kalani vault address
# Visit: kalani.yearn.fi/explore
# Select network → Find vault → Copy address
KALANI_VAULT_ADDRESS=0x...  # Already exists!

# 2. Get Octant dragonRouter address
# From Octant V2 documentation
DRAGON_ROUTER=0x...  # Already exists!
```

### Step 2: Deploy Your Strategy
```solidity
// Your deployment script does this:
// 1. Deploy Factory
YieldDonatingStrategyFactory factory = new YieldDonatingStrategyFactory(...);

// 2. Deploy TokenizedStrategy implementation (once, shared)
// (This happens inside factory constructor)

// 3. Deploy YOUR strategy
factory.newKalaniStrategy(
    kalaniVault,      // ← Address of EXISTING Kalani vault
    asset,            // ← USDC, DAI, etc.
    "Strategy Name",
    management,
    keeper,
    emergencyAdmin,
    dragonRouter,     // ← Address of EXISTING Octant dragonRouter
    enableBurning,
    tokenizedStrategyAddress
);
```

### Step 3: Your Strategy Connects to Both
```solidity
// In KalaniOctantStrategy constructor:
constructor(
    address _kalaniVault,      // ← Already deployed Kalani vault
    address _asset,
    string memory _name,
    address _management,
    address _keeper,
    address _emergencyAdmin,
    address _donationAddress,   // ← Already deployed Octant dragonRouter
    bool _enableBurning,
    address _tokenizedStrategyAddress
) {
    // Store addresses (don't deploy, just connect)
    kalaniVault = IERC4626(_kalaniVault);
    // donationAddress is stored in BaseStrategy
    
    // Approve Kalani vault to spend assets
    ERC20(_asset).forceApprove(_kalaniVault, type(uint256).max);
}
```

---

## 🔍 Code Evidence

### Kalani Vault (Pre-Existing)
```solidity
// Line 27 in KalaniOctantStrategy.sol
IERC4626 public immutable kalaniVault;

// Line 41 - Constructor receives ADDRESS (not deploys)
constructor(
    address _kalaniVault,  // ← Just an address, already exists!
    ...
) {
    kalaniVault = IERC4626(_kalaniVault);  // ← Store address
    // Approve it to spend assets
}
```

### Octant dragonRouter (Pre-Existing)
```solidity
// In BaseStrategy (inherited)
// donationAddress is passed to BaseStrategy constructor
BaseStrategy(
    _asset,
    _name,
    _management,
    _keeper,
    _emergencyAdmin,
    _donationAddress,  // ← Just an address, already exists!
    _enableBurning,
    _tokenizedStrategyAddress
)
```

---

## 💡 Real-World Analogy

Think of it like this:

1. **Kalani Vault** = A savings account at a bank
   - Already exists
   - You just need the account number (address)
   - You deposit money into it

2. **Octant dragonRouter** = A charity donation box
   - Already exists
   - You just need the address
   - You send donations to it

3. **Your Strategy** = Your personal finance app
   - YOU build and deploy this
   - It connects to the bank account (Kalani)
   - It sends donations to charity (Octant)
   - It manages the flow

---

## 🚀 What You Actually Deploy

When you run the deployment script, you deploy:

1. **YieldDonatingStrategyFactory**
   - Deploys strategies
   - Manages configuration

2. **YieldDonatingTokenizedStrategy** (implementation)
   - ERC4626 logic
   - Profit donation mechanism
   - Deployed once, shared by all strategies

3. **KalaniOctantStrategy** (your strategy)
   - Your custom logic
   - Connects to Kalani vault
   - Connects to Octant dragonRouter
   - Orchestrates the flow

**You do NOT deploy:**
- ❌ Kalani vault (already exists)
- ❌ Octant dragonRouter (already exists)

---

## 📋 Summary Table

| Component | Status | Who Deploys | Your Role |
|-----------|--------|-------------|-----------|
| **Kalani Vault** | ✅ Exists | Kalani team | Find address, use it |
| **Octant dragonRouter** | ✅ Exists | Octant team | Get address, use it |
| **Your Strategy** | ❌ New | **YOU** | Deploy and configure |
| **Factory** | ❌ New | **YOU** | Deploy once |
| **TokenizedStrategy** | ❌ New | **YOU** | Deploy once (via factory) |

---

## 🎯 Key Takeaway

**You're building a bridge, not the destinations.**

- Kalani vault = Destination 1 (yield source) ✅ Already exists
- Octant dragonRouter = Destination 2 (donation recipient) ✅ Already exists
- Your strategy = The bridge 🌉 **YOU BUILD THIS**

Your strategy connects these two pre-existing systems together!



