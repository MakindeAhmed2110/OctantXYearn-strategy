# Architecture Documentation: Kalani Octant Strategy

## 📋 Table of Contents

1. [Overview](#overview)
2. [System Architecture](#system-architecture)
3. [Strategy Flow](#strategy-flow)
4. [Component Details](#component-details)
5. [Integration Points](#integration-points)
6. [Technical Implementation](#technical-implementation)

---

## Overview

The **Kalani Octant Strategy** is a composable DeFi protocol that bridges three major systems:

- **Yearn V3**: Tokenized Strategy framework providing ERC4626 compliance
- **Kalani**: Pre-deployed Yearn V3 vaults that generate yield
- **Octant V2**: Yield donation mechanism for public goods funding

This strategy demonstrates the power of DeFi composability by creating a new vault that:
- Accepts user deposits
- Deploys funds into existing Kalani vaults
- Automatically donates 100% of generated yield to Octant
- Returns original deposits to users (zero fees)

---

## System Architecture

![How It Works](how-it-works.png)

The architecture diagram above illustrates the complete flow of funds and interactions between components.

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    USER LAYER                               │
│  Users deposit USDC → Receive Strategy Shares              │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│              KALANI OCTANT STRATEGY                         │
│  (Your Deployed Strategy - ERC4626 Vault)                  │
│  - Accepts deposits                                         │
│  - Manages share accounting                                 │
│  - Handles yield donation                                   │
└──────────────────────┬──────────────────────────────────────┘
                       │
        ┌──────────────┴──────────────┐
        │                             │
        ▼                             ▼
┌──────────────────┐        ┌──────────────────┐
│  KALANI VAULT    │        │  OCTANT V2       │
│  (Pre-deployed)  │        │  Payment Splitter│
│  - Generates     │        │  - Receives      │
│    yield         │        │    donations     │
└──────────────────┘        └──────────────────┘
```

### Key Components

1. **KalaniOctantStrategy**: Your deployed strategy contract
   - ERC4626 compliant vault
   - Inherits from Octant's `BaseStrategy`
   - Uses Yearn V3 `TokenizedStrategy` pattern

2. **Kalani Vault**: Pre-existing Yearn V3 vault
   - Deployed by Kalani team
   - ERC4626 compliant
   - Generates yield through underlying strategies

3. **Octant Payment Splitter**: Donation recipient
   - Receives minted profit shares
   - Network-specific address
   - Distributes to public goods projects

4. **TokenizedStrategy**: Yearn V3 implementation
   - Handles ERC4626 logic
   - Manages share accounting
   - Processes profit/loss calculations

---

## Strategy Flow

![Strategy Details](strategy.png)

The strategy diagram above shows the detailed internal workings and decision flows within the strategy.

### Complete User Journey

#### 1. **Deposit Phase**

```
User → deposit(1000 USDC)
  ↓
KalaniOctantStrategy
  ├─ Mints shares to user (ERC4626)
  ├─ Calls _deployFunds(1000 USDC)
  │   └─ Deposits into Kalani Vault
  └─ User receives strategy shares
```

**What Happens:**
- User calls `deposit(amount)` on the strategy
- Strategy mints ERC4626 shares to user
- `_deployFunds()` is automatically called
- Funds are deposited into Kalani vault
- User's shares represent their deposit

#### 2. **Yield Generation Phase**

```
Kalani Vault
  ├─ Receives 1000 USDC
  ├─ Deploys to underlying strategies
  │   ├─ Aave lending
  │   ├─ Compound lending
  │   └─ Other yield sources
  └─ Yield accrues over time
      └─ Exchange rate increases
```

**What Happens:**
- Kalani vault deploys funds to multiple yield sources
- Yield accrues in the vault's exchange rate
- `convertToAssets()` returns increasing values
- No manual harvesting needed (yield is automatic)

#### 3. **Report Phase** (Yield Donation)

```
Keeper → report()
  ↓
_harvestAndReport()
  ├─ Calculates total assets
  │   ├─ Idle assets in strategy
  │   └─ Assets in Kalani vault (convertToAssets)
  ├─ Compares to previous report
  └─ If profit detected:
      └─ TokenizedStrategy mints profit shares
          └─ To Octant Payment Splitter (100%)
```

**What Happens:**
- Keeper calls `report()` periodically
- Strategy calculates current total assets
- Compares to last reported value
- If profit exists, mint shares equal to profit
- All profit shares go to Octant payment splitter
- Users' original deposits remain unchanged

#### 4. **Withdrawal Phase**

```
User → withdraw(1000 USDC)
  ↓
KalaniOctantStrategy
  ├─ Burns user's shares
  ├─ Calls _freeFunds(1000 USDC)
  │   └─ Withdraws from Kalani Vault
  └─ User receives 1000 USDC (original deposit)
```

**What Happens:**
- User calls `withdraw(amount)` or `redeem(shares)`
- Strategy burns user's shares
- `_freeFunds()` is called if needed
- Funds are withdrawn from Kalani vault
- User receives their original deposit
- **Yield was already donated to Octant**

---

## Component Details

### 1. KalaniOctantStrategy Contract

**Location**: `octant/src/strategies/kalani/KalaniOctantStrategy.sol`

**Key Functions:**

```solidity
// Deploy funds to yield source
function _deployFunds(uint256 _amount) internal override {
    kalaniVault.deposit(_amount, address(this));
}

// Free funds from yield source
function _freeFunds(uint256 _amount) internal override {
    kalaniVault.withdraw(_amount, address(this), address(this));
}

// Report total assets (for profit calculation)
function _harvestAndReport() internal override returns (uint256) {
    uint256 idleAssets = asset.balanceOf(address(this));
    uint256 kalaniShares = ERC20(address(kalaniVault)).balanceOf(address(this));
    uint256 kalaniAssets = kalaniVault.convertToAssets(kalaniShares);
    return idleAssets + kalaniAssets;
}
```

**Inheritance Chain:**
```
KalaniOctantStrategy
  └─ BaseStrategy (Octant)
      └─ TokenizedStrategy (Yearn V3)
          └─ ERC4626 (OpenZeppelin)
```

### 2. TokenizedStrategy Pattern

The strategy uses Yearn V3's **delegatecall proxy pattern**:

```
┌─────────────────────────────────────┐
│  KalaniOctantStrategy (Proxy)       │
│  - Your custom logic                │
│  - Overrides 3 functions            │
└──────────────┬──────────────────────┘
               │ delegatecall
               ▼
┌─────────────────────────────────────┐
│  TokenizedStrategy (Implementation)  │
│  - ERC4626 logic                    │
│  - Share accounting                 │
│  - Profit/loss handling             │
└─────────────────────────────────────┘
```

**Benefits:**
- Single implementation for all strategies (gas efficient)
- Your strategy only needs to override 3 functions
- All ERC4626 logic handled automatically
- Automatic profit/loss accounting

### 3. Yield Donation Mechanism

The donation happens automatically through Octant's `BaseStrategy`:

```solidity
// In TokenizedStrategy (automatic)
function report() external {
    uint256 totalAssets = _harvestAndReport();
    uint256 profit = totalAssets - lastReportAssets;
    
    if (profit > 0) {
        // Mint profit shares to donation address
        _mint(donationAddress, convertToShares(profit));
    }
    
    lastReportAssets = totalAssets;
}
```

**Key Points:**
- Donation is **automatic** - no manual transfers
- Uses **share minting** - more efficient than transfers
- **100% of profits** go to Octant
- Users' deposits are **never touched**

---

## Integration Points

### 1. Kalani Vault Integration

**Interface**: ERC4626

```solidity
interface IERC4626 {
    function deposit(uint256 assets, address receiver) returns (uint256 shares);
    function withdraw(uint256 assets, address receiver, address owner) returns (uint256 shares);
    function convertToAssets(uint256 shares) view returns (uint256 assets);
    function asset() view returns (address);
}
```

**Integration Steps:**
1. Find Kalani vault address at [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
2. Verify vault asset matches strategy asset
3. Pass address to strategy constructor
4. Strategy automatically deposits/withdraws

**Current Deployment:**
- **Vault Address**: `0xf1AD8f58EfeE21265aDd954aa26A3F1160484FF5`
- **Network**: Base (Chain ID: 8453)
- **Asset**: USDC (`0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`)

### 2. Octant V2 Integration

**Interface**: Payment Splitter (receives shares)

```solidity
// Shares are minted directly to payment splitter
_mint(paymentSplitterAddress, profitShares);
```

**Integration Steps:**
1. Get payment splitter address from Octant team
2. Pass to strategy constructor (immutable)
3. Automatic donation on every `report()` call
4. No additional configuration needed

**Current Deployment:**
- **Payment Splitter**: `0x0000000000000000000000000000000000000001` (placeholder)
- **Network**: Base (Chain ID: 8453)
- **Note**: Replace with real address from Octant team

### 3. Yearn V3 Integration

**Interface**: TokenizedStrategy

```solidity
interface ITokenizedStrategy {
    function report() external returns (uint256 profit, uint256 loss);
    function totalAssets() external view returns (uint256);
    function asset() external view returns (address);
}
```

**Integration Steps:**
1. Inherit from `BaseStrategy` (Octant) or `BaseStrategy` (Yearn)
2. Override 3 required functions
3. Deploy via factory
4. Automatic ERC4626 compliance

---

## Technical Implementation

### Deployment Architecture

```
DeployKalaniStrategy Script
  ↓
YieldDonatingStrategyFactory
  ├─ Deploys YieldDonatingTokenizedStrategy (implementation)
  └─ Deploys KalaniOctantStrategy (via factory)
      ├─ Initializes with Kalani vault address
      ├─ Sets payment splitter address
      └─ Configures roles (management, keeper, emergency)
```

**Deployed Contracts:**
- **Factory**: `0xF31c9D764433B24D8001DD1f396a9302238f3Cb2`
- **TokenizedStrategy**: `0x2E99A8f6f058F3C5b4F58Bab9B8FF974cc0932E4`
- **Strategy**: (Deployed via factory, address in deployment logs)

### Storage Layout

The strategy uses **custom storage slots** to avoid collisions:

```solidity
// TokenizedStrategy storage (slot-based)
uint256 constant TOKENIZED_STRATEGY_STORAGE = ...;
uint256 constant ASSET_SLOT = TOKENIZED_STRATEGY_STORAGE;
uint256 constant TOTAL_ASSETS_SLOT = TOKENIZED_STRATEGY_STORAGE + 1;
// ... more slots

// BaseStrategy storage (extends TokenizedStrategy)
uint256 constant DONATION_ADDRESS_SLOT = ...;
uint256 constant ENABLE_BURNING_SLOT = ...;
```

### Gas Optimization

1. **Single Implementation**: All strategies share one TokenizedStrategy implementation
2. **Storage Slots**: Custom storage avoids proxy storage collisions
3. **No Manual Transfers**: Share minting is more efficient than transfers
4. **Batch Operations**: Multiple deposits/withdrawals can be batched

### Security Considerations

1. **Immutable Configuration**:
   - Kalani vault address (set at deployment)
   - Payment splitter address (set at deployment)
   - Cannot be changed after deployment

2. **Permissioned Functions**:
   - `report()`: Only keeper/management
   - `shutdown()`: Only emergency admin
   - `setManagement()`: Only current management

3. **Loss Protection**:
   - Optional burning of donation shares on losses
   - Protects users from losses
   - Configurable via `enableBurning` parameter

4. **Reentrancy Protection**:
   - Uses OpenZeppelin's `SafeERC20`
   - Checks-effects-interactions pattern
   - No external calls in critical functions

---

## Flow Diagrams

### Complete Deposit → Yield → Donation Flow

```
┌─────────┐
│  User   │
└────┬────┘
     │ 1. deposit(1000 USDC)
     ▼
┌─────────────────────────┐
│ KalaniOctantStrategy    │
│ - Mints 1000 shares     │
│ - Calls _deployFunds()  │
└────┬────────────────────┘
     │ 2. deposit(1000 USDC)
     ▼
┌─────────────────────────┐
│   Kalani Vault          │
│ - Receives 1000 USDC    │
│ - Deploys to strategies │
│ - Yield accrues         │
└─────────────────────────┘
     │
     │ 3. Time passes, yield generates
     │
     │ 4. keeper.report()
     ▼
┌─────────────────────────┐
│ KalaniOctantStrategy    │
│ - _harvestAndReport()   │
│ - Calculates profit     │
│ - Mints profit shares   │
└────┬────────────────────┘
     │ 5. Mint shares to payment splitter
     ▼
┌─────────────────────────┐
│  Octant Payment Splitter│
│ - Receives profit shares │
│ - Distributes to projects│
└─────────────────────────┘
```

### Withdrawal Flow

```
┌─────────┐
│  User   │
└────┬────┘
     │ 1. withdraw(1000 USDC)
     ▼
┌─────────────────────────┐
│ KalaniOctantStrategy    │
│ - Burns user shares     │
│ - Calls _freeFunds()    │
└────┬────────────────────┘
     │ 2. withdraw(1000 USDC)
     ▼
┌─────────────────────────┐
│   Kalani Vault          │
│ - Withdraws 1000 USDC   │
│ - Returns to strategy   │
└────┬────────────────────┘
     │ 3. Transfer to user
     ▼
┌─────────┐
│  User   │
│ Receives│
│ 1000 USDC│
│(original)│
└─────────┘
```

---

## Key Design Decisions

### 1. Why Use Kalani Vaults?

- **Pre-deployed**: No need to deploy yield sources
- **Battle-tested**: Already live and generating yield
- **ERC4626**: Standard interface for easy integration
- **Composable**: Works with any Kalani vault

### 2. Why 100% Donation?

- **Public Goods**: Maximum impact for public goods funding
- **Zero Fees**: Users pay nothing, all yield goes to good causes
- **Transparency**: Clear value proposition
- **Octant Integration**: Leverages Octant's donation infrastructure

### 3. Why Share Minting vs Transfers?

- **Gas Efficient**: Minting is cheaper than transfers
- **No Slippage**: No need to convert assets
- **Automatic**: Handled by TokenizedStrategy
- **Standard**: Follows Yearn V3 patterns

---

## View Live Strategy

**Kalani Frontend**: [USDC OctantXYearn Strategy](https://kalani.yearn.fi/vault/8453/0xf1AD8f58EfeE21265aDd954aa26A3F1160484FF5?strategies)

The strategy is live on Base network and can be viewed on the Kalani frontend, where you can see:
- Current total assets
- Strategy allocation
- Performance metrics
- Integration with other strategies

---

## Conclusion

The Kalani Octant Strategy demonstrates the power of DeFi composability by:

1. **Composing** with existing Kalani vaults
2. **Integrating** with Octant's donation mechanism
3. **Leveraging** Yearn V3's Tokenized Strategy framework
4. **Creating** a new vault that adds value through yield donation

This architecture shows how multiple protocols can work together to create innovative financial products that benefit both users and public goods.

---

## Additional Resources

- [Yearn V3 Documentation](https://docs.yearn.fi/developers/v3/strategy_writing_guide)
- [Octant V2 Documentation](https://docs.v2.octant.build)
- [Kalani Explore](https://kalani.yearn.fi/explore)
- [ERC4626 Standard](https://eips.ethereum.org/EIPS/eip-4626)

