# Kalani Octant Strategy

A YieldDonating strategy that integrates Kalani-deployed Yearn V3 vaults with Octant V2's donation mechanism.

## Overview

This strategy:
- Accepts deposits from users (ERC20 assets like USDC, DAI, etc.)
- Deploys funds into a Kalani-deployed Yearn V3 vault (ERC4626)
- Generates yield through the Kalani vault
- **Donates 100% of profits** to Octant V2's dragonRouter (public goods funding)
- Returns original deposits to users (no fees charged)

## Architecture

```
Users → KalaniOctantStrategy → Kalani Vault (ERC4626) → Yield
                                    ↓
                           100% Profits → Octant dragonRouter
```

## Key Features

- ✅ **100% Yield Donation**: All profits minted as shares to Octant dragonRouter
- ✅ **Zero Fees**: Users pay no performance fees
- ✅ **ERC4626 Compliant**: Works with any ERC4626-compatible system
- ✅ **Loss Protection**: Optional burning of dragonRouter shares on losses
- ✅ **Permissionless**: Anyone can deposit/withdraw

## Deployment

### Prerequisites

1. Kalani Vault address (ERC4626 vault already deployed)
2. Asset address (must match Kalani vault's asset)
3. Octant V2 dragonRouter address
4. Management, Keeper, and Emergency Admin addresses

### Environment Variables

Create a `.env` file:

```env
# Deployment
PRIVATE_KEY=your_private_key
RPC_URL=https://mainnet.infura.io/v3/YOUR_KEY

# Strategy Configuration
KALANI_VAULT_ADDRESS=0x...  # Kalani-deployed Yearn V3 vault
ASSET_ADDRESS=0x...          # Underlying asset (USDC, DAI, etc.)
STRATEGY_NAME=Kalani USDC Octant Strategy

# Roles
MANAGEMENT=0x...             # Strategy management address
DRAGON_ROUTER=0x...          # Octant V2 dragonRouter address
KEEPER=0x...                 # Keeper address (for report/tend)
EMERGENCY_ADMIN=0x...        # Emergency admin address
```

### Deploy

```bash
forge script script/DeployKalaniStrategy.s.sol:DeployKalaniStrategy \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify
```

## Testing

### Setup Test Environment

```env
# Test Configuration
TEST_ASSET_ADDRESS=0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48  # USDC
TEST_KALANI_VAULT_ADDRESS=0x...  # Your test Kalani vault
ETH_RPC_URL=https://mainnet.infura.io/v3/YOUR_KEY
```

### Run Tests

```bash
# Run all Kalani strategy tests
forge test --match-path "src/test/kalani/**"

# Run specific test
forge test --match-contract KalaniOperationTest

# Run with traces
forge test --match-path "src/test/kalani/**" -vvv
```

## Usage

### For Users

1. **Deposit**: Call `strategy.deposit(amount, receiver)`
2. **Withdraw**: Call `strategy.redeem(shares, receiver, owner)`
3. **Check Balance**: Call `strategy.balanceOf(user)`

### For Keepers

1. **Report**: Call `strategy.report()` to realize profits/losses
2. **Tend**: Call `strategy.tend()` for maintenance (if needed)

### For Management

- Set keeper: `strategy.setKeeper(address)`
- Set emergency admin: `strategy.setEmergencyAdmin(address)`
- Shutdown: `strategy.shutdownStrategy()`

## Integration with Kalani

After deployment:

1. Get the deployed strategy address
2. Provide it to Kalani for integration
3. Kalani can track and use this strategy in their system

## How It Works

### Deposit Flow

1. User deposits assets → Strategy receives assets
2. `_deployFunds()` called → Assets deposited into Kalani vault
3. User receives strategy shares (1:1 with assets initially)

### Yield Generation

1. Kalani vault generates yield (accrues in exchange rate)
2. Yield increases `convertToAssets()` value over time

### Report Flow

1. Keeper calls `report()`
2. `_harvestAndReport()` calculates total assets
3. Base contract compares to previous report
4. **On Profit**: Mints shares to dragonRouter (donation)
5. **On Loss**: Burns dragonRouter shares (if enabled)

### Withdrawal Flow

1. User redeems shares → Strategy calculates assets needed
2. If idle insufficient → `_freeFunds()` withdraws from Kalani vault
3. User receives original deposit (yield already donated)

## Security Considerations

- Strategy is permissionless for deposits/withdrawals
- Only keeper/management can call `report()`
- Emergency admin can shutdown strategy
- Loss protection via dragonRouter share burning (optional)

## Example: USDC Strategy

```solidity
// Deploy USDC strategy
factory.newKalaniStrategy(
    0x...,  // Kalani USDC vault
    0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48,  // USDC
    "Kalani USDC Octant Strategy"
);
```

## Resources

- [Yearn V3 Strategy Guide](https://docs.yearn.fi/developers/v3/strategy_writing_guide)
- [Octant V2 Documentation](https://github.com/golemfoundation/octant-v2-core)
- [ERC4626 Standard](https://eips.ethereum.org/EIPS/eip-4626)

