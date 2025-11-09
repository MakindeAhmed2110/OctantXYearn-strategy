# Architecture Clarified: Kalani, Yearn V3, and Your Strategy

## 🎯 The Key Insight

**Kalani vaults ARE Yearn V3 Tokenized Strategies that Kalani already deployed.**

When you see vaults at `kalani.yearn.fi/explore`, those are **Yearn V3 Tokenized Strategies** that the Kalani team deployed. They're standalone ERC-4626 vaults.

---

## 📊 The Three Layers

### Layer 1: Kalani's Strategies (Already Deployed ✅)

```
Kalani Team Deployed:
┌─────────────────────────────────────┐
│  Kalani's Tokenized Strategy        │
│  (e.g., "Savings USDC")             │
│  - ERC-4626 compliant               │
│  - Standalone vault                 │
│  - Generates yield                  │
│  - Address: 0x83F2...BEEA          │
│  - Visible at kalani.yearn.fi       │
└─────────────────────────────────────┘
```

**What these are:**
- Yearn V3 Tokenized Strategies deployed by Kalani
- ERC-4626 compliant vaults
- Already live on mainnet
- You can see them at kalani.yearn.fi/explore
- Examples: "Savings USDC", "Savings Dai", "Fluid USD Coin"

**You don't deploy these. Kalani already did.**

---

### Layer 2: Your Strategy (What YOU Deploy 🚀)

```
You Deploy:
┌─────────────────────────────────────┐
│  KalaniOctantStrategy               │
│  (Your Yearn V3 Tokenized Strategy) │
│  - ERC-4626 compliant               │
│  - Standalone vault                 │
│  - Deposits INTO Kalani's vault    │
│  - Donates profits to Octant        │
└─────────────────────────────────────┘
```

**What this is:**
- YOUR Yearn V3 Tokenized Strategy
- Also ERC-4626 compliant
- Also a standalone vault
- **Composes with Kalani's vault** (deposits into it)
- **Donates profits to Octant**

**This is what you deploy.**

---

### Layer 3: Optional Allocator Vault (You Could Deploy This Too)

```
Optional - You Could Deploy:
┌─────────────────────────────────────┐
│  Yearn V3 Allocator Vault            │
│  (Multi-Strategy Vault)             │
│  - Can hold multiple strategies     │
│  - Allocates debt between them      │
│  - Could add your strategy here    │
└─────────────────────────────────────┘
```

**What this is:**
- A Yearn V3 "Allocator Vault" (multi-strategy vault)
- Can hold multiple strategies
- Manages debt allocation
- **Optional** - you don't need this for the hackathon

---

## 🔄 How They Connect

### Your Strategy → Kalani's Strategy

```
User deposits USDC
    ↓
Your KalaniOctantStrategy (receives USDC)
    ↓
Your strategy calls: kalaniVault.deposit(USDC)
    ↓
Kalani's "Savings USDC" vault (receives USDC)
    ↓
Kalani's vault generates yield
    ↓
Your strategy harvests yield
    ↓
Your strategy donates profits to Octant
```

**Both are Tokenized Strategies, but:**
- Kalani's = The yield source (already deployed)
- Yours = The wrapper that adds donation logic (you deploy)

---

## 📝 What "Already Deployed" Means

### Kalani's Vaults (Already Deployed)

When you visit `kalani.yearn.fi/explore`, you see:
- "Savings USDC" - Address: `0x83F2...BEEA`
- "Savings Dai" - Address: `0x83F2...BEEA` (different address)
- "Fluid USD Coin" - Address: `0x9Fb7...1B33`

These are **Yearn V3 Tokenized Strategies** that:
1. Kalani team deployed months/years ago
2. Are live on mainnet
3. Have billions in TVL
4. Generate yield for depositors
5. Are ERC-4626 compliant

**You use these by:**
- Finding their addresses on kalani.yearn.fi
- Passing the address to your strategy constructor
- Your strategy deposits into them

---

### Your Strategy (You Deploy This)

Your `KalaniOctantStrategy` is:
1. A **NEW** Yearn V3 Tokenized Strategy
2. That **YOU** deploy
3. That **composes with** Kalani's existing vaults
4. That **adds** Octant donation functionality

**Think of it like this:**
- Kalani's vault = A savings account at a bank (already exists)
- Your strategy = Your personal finance app (you build this)
- Your app deposits money into the bank account
- Your app donates profits to charity

---

## 🎯 For the Hackathon

### What You Need to Do:

1. **Find Kalani Vault Address**
   - Go to kalani.yearn.fi/explore
   - Pick a vault (e.g., "Savings USDC")
   - Copy its address
   - This is the `_kalaniVault` parameter

2. **Deploy Your Strategy**
   ```solidity
   new KalaniOctantStrategy(
       kalaniVaultAddress,  // ← Kalani's existing vault
       assetAddress,        // ← USDC, DAI, etc.
       "Kalani Octant Strategy",
       management,
       keeper,
       emergencyAdmin,
       octantDragonRouter,  // ← Octant's existing contract
       enableBurning,
       tokenizedStrategyAddress
   )
   ```

3. **Your Strategy Works Like This:**
   - User deposits → Your strategy
   - Your strategy → Deposits into Kalani's vault
   - Kalani's vault → Generates yield
   - Your strategy → Harvests yield
   - Your strategy → Donates to Octant

---

## 🔍 The Confusion Explained

### Why It's Confusing:

1. **Both are "strategies"** - Kalani's vault is a Tokenized Strategy, yours is too
2. **Both are ERC-4626** - They have the same interface
3. **Yours wraps theirs** - Your strategy uses Kalani's strategy as a yield source

### The Key Difference:

| Aspect | Kalani's Vault | Your Strategy |
|--------|---------------|---------------|
| **Who deployed** | Kalani team | You |
| **When** | Months/years ago | Now (hackathon) |
| **Purpose** | Generate yield | Generate yield + donate |
| **Composability** | Can be used by others | Uses Kalani's vault |
| **Status** | ✅ Already exists | ❌ You deploy it |

---

## 💡 Simple Analogy

**Kalani's Vault = A Restaurant**
- Already built and operating
- You can eat there
- You don't own it

**Your Strategy = Your Food Delivery App**
- You build this
- Your app orders from the restaurant
- Your app adds delivery service
- Your app donates tips to charity

**Both serve food (generate yield), but:**
- Restaurant = Already exists (Kalani's vault)
- App = You build it (your strategy)

---

## ✅ Summary

1. **Kalani vaults** = Yearn V3 Tokenized Strategies already deployed by Kalani ✅
2. **Your strategy** = NEW Yearn V3 Tokenized Strategy that YOU deploy 🚀
3. **Your strategy** = Deposits into Kalani's vault + Donates to Octant
4. **Both are strategies**, but yours composes with theirs

**For the hackathon:**
- Find Kalani vault address at kalani.yearn.fi/explore
- Deploy your strategy
- Your strategy uses Kalani's vault as yield source
- Your strategy donates profits to Octant

That's it! 🎉



