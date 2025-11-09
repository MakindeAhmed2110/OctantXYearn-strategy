# Kalani Octant Strategy - Deployment Guide

## How TokenizedStrategy Works

### Architecture Overview

**TokenizedStrategy** uses a **delegatecall proxy pattern**:

```
┌─────────────────────────────────────────────────────────┐
│  Your Strategy (KalaniOctantStrategy)                   │
│  - Inherits BaseStrategy                                │
│  - Implements 3 core functions:                         │
│    • _deployFunds() → Deposit to Kalani                 │
│    • _freeFunds() → Withdraw from Kalani                │
│    • _harvestAndReport() → Calculate total assets       │
└─────────────────────────────────────────────────────────┘
                        │
                        │ delegatecall (fallback)
                        ▼
┌─────────────────────────────────────────────────────────┐
│  TokenizedStrategy (Implementation)                      │
│  - Handles ALL ERC4626 logic                            │
│  - Manages shares, deposits, withdrawals                │
│  - Handles profit/loss accounting                       │
│  - Single deployment, used by all strategies            │
└─────────────────────────────────────────────────────────┘
```

### Key Concepts

1. **Proxy Pattern**: Your strategy contract delegates undefined function calls to `TokenizedStrategy`
2. **Storage**: TokenizedStrategy uses custom storage slots (no collisions)
3. **You Only Override 3 Functions**:
   - `_deployFunds()`: Deploy assets to yield source (Kalani vault)
   - `_freeFunds()`: Withdraw assets from yield source
   - `_harvestAndReport()`: Return total assets held

4. **BaseStrategy Handles**:
   - All ERC4626 compliance
   - Share accounting
   - Deposit/withdraw logic
   - Profit/loss tracking
   - Fee management

### How Your Strategy Works

```solidity
// 1. User deposits USDC
user.deposit(1000 USDC) 
  → TokenizedStrategy handles ERC4626 logic
  → Calls your _deployFunds(1000 USDC)
  → Your code: kalaniVault.deposit(1000 USDC)
  → User receives shares

// 2. Yield accrues in Kalani vault
// (Exchange rate increases over time)

// 3. Keeper calls report()
keeper.report()
  → TokenizedStrategy calls your _harvestAndReport()
  → Your code: return kalaniVault.convertToAssets(shares)
  → TokenizedStrategy calculates profit
  → Mints shares to Octant dragonRouter (100% of profit)

// 4. User withdraws
user.redeem(shares)
  → TokenizedStrategy handles ERC4626 logic
  → Calls your _freeFunds(amount)
  → Your code: kalaniVault.withdraw(amount)
  → User receives original deposit (yield already donated)
```

## Deployment Steps

### Prerequisites

1. **Tenderly Fork RPC**: `https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff`
2. **Test ETH**: Request from hackathon organizers if needed
3. **Kalani Vault Address**: Find at [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
4. **Octant dragonRouter Address**: Get from Octant V2 documentation

### Step 1: Find Kalani Vault Addresses

Visit [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore) and:
1. Select your network (Mainnet, Base, Arbitrum, etc.)
2. Find vaults for your asset (USDC, DAI, WETH, etc.)
3. Copy the vault address (ERC4626 compliant)

**Example Mainnet Vaults** (verify on kalani.yearn.fi):
- USDC: `0x...` (check website)
- DAI: `0x...` (check website)
- WETH: `0x...` (check website)

### Step 2: Set Up Environment

Create `.env` file:

```bash
# Deployment
PRIVATE_KEY=your_private_key_here
RPC_URL=https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff

# Kalani Configuration
KALANI_VAULT_ADDRESS=0x...  # From kalani.yearn.fi/explore
ASSET_ADDRESS=0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48  # USDC example

# Strategy Configuration
STRATEGY_NAME=Kalani USDC Octant Strategy

# Role Addresses (use your deployer address for testing)
MANAGEMENT=0x...  # Your address
DRAGON_ROUTER=0x...  # Octant V2 dragonRouter address
KEEPER=0x...  # Your address (can call report)
EMERGENCY_ADMIN=0x...  # Your address

# Testing
ETH_RPC_URL=https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff
TEST_KALANI_VAULT_ADDRESS=0x...  # Same as KALANI_VAULT_ADDRESS
TEST_ASSET_ADDRESS=0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48
```

### Step 3: Build Project

```bash
# Make sure dependencies are installed
forge soldeer install

# Build contracts
make build
```

### Step 4: Test Locally (Optional)

```bash
# Run tests on fork
make test

# Or specific Kalani tests
make test-contract contract=KalaniOperationTest
```

### Step 5: Deploy to Tenderly Fork

```bash
# Deploy strategy
forge script script/DeployKalaniStrategy.s.sol:DeployKalaniStrategy \
  --rpc-url $RPC_URL \
  --broadcast \
  -vvv
```

The script will:
1. Deploy `YieldDonatingStrategyFactory`
2. Deploy `YieldDonatingTokenizedStrategy` (implementation)
3. Deploy your `KalaniOctantStrategy`
4. Configure all addresses
5. Print deployment addresses

### Step 6: Verify Deployment

After deployment, verify:

```bash
# Check strategy address (from deployment output)
cast call <STRATEGY_ADDRESS> "asset()(address)" --rpc-url $RPC_URL
cast call <STRATEGY_ADDRESS> "kalaniVault()(address)" --rpc-url $RPC_URL
cast call <STRATEGY_ADDRESS> "totalAssets()(uint256)" --rpc-url $RPC_URL
```

### Step 7: Test Deposit/Withdraw

```bash
# Get some test tokens (request from organizers or use Tenderly console)
# Then test deposit:
cast send <STRATEGY_ADDRESS> "deposit(uint256,address)" \
  1000000000 <YOUR_ADDRESS> \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY

# Check balance
cast call <STRATEGY_ADDRESS> "balanceOf(address)(uint256)" <YOUR_ADDRESS> --rpc-url $RPC_URL
```

## Understanding the Deployment

### What Gets Deployed

1. **YieldDonatingTokenizedStrategy** (once, shared by all strategies)
   - ERC4626 implementation
   - Profit donation logic
   - Share minting/burning

2. **YieldDonatingStrategyFactory** (once)
   - Deploys new strategies
   - Manages configuration

3. **KalaniOctantStrategy** (your strategy)
   - Inherits BaseStrategy
   - Implements Kalani vault integration
   - Uses TokenizedStrategy via delegatecall

### How It All Connects

```
User
  ↓ deposit()
KalaniOctantStrategy (your contract)
  ↓ (undefined function → fallback)
TokenizedStrategy (delegatecall)
  ↓ (calls back)
KalaniOctantStrategy._deployFunds()
  ↓
Kalani Vault (ERC4626)
  ↓ (yield accrues)
TokenizedStrategy.report()
  ↓ (calls back)
KalaniOctantStrategy._harvestAndReport()
  ↓ (returns total assets)
TokenizedStrategy (calculates profit)
  ↓ (mints shares)
Octant dragonRouter (receives 100% of profit)
```

## Troubleshooting

### "Insufficient funds"
- Request test ETH from hackathon organizers
- Or use Tenderly console to fund your address

### "Kalani vault not found"
- Verify vault address at kalani.yearn.fi/explore
- Ensure vault is ERC4626 compliant
- Check asset matches strategy asset

### "Asset mismatch"
- Strategy asset must match Kalani vault asset
- Check: `IERC4626(kalaniVault).asset() == strategy.asset()`

### "Factory deployment failed"
- Check RPC URL is correct
- Ensure you have test ETH
- Verify private key is correct

## Next Steps After Deployment

1. **Test Deposit**: Deposit some test tokens
2. **Test Report**: Call `report()` to see donation mechanism
3. **Monitor**: Check strategy performance
4. **Document**: Save deployment addresses for submission

## Resources

- [Yearn V3 Strategy Guide](https://docs.yearn.fi/developers/v3/strategy_writing_guide)
- [Tokenized Strategy Spec](https://github.com/yearn/tokenized-strategy/blob/master/SPECIFICATION.md)
- [Kalani Explore](https://kalani.yearn.fi/explore)
- [Aave Markets](https://app.aave.com) (for reference)



