# Complete Guide: Deploying Kalani Octant Strategy

## 🎯 Overview

This guide walks you through deploying a **Kalani Octant Strategy** - a Yield Donating Strategy (YDS) that:
- Deposits into Kalani-deployed Yearn V3 vaults
- Donates 100% of profits to Octant V2's dragonRouter
- Returns original deposits to users (no fees)

---

## 📋 Prerequisites

### 1. Required Addresses

You need these addresses before deployment:

#### A. Kalani Vault Address
- **Source**: [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
- **Steps**:
  1. Visit kalani.yearn.fi/explore
  2. Select your network (Mainnet, Base, Arbitrum, etc.)
  3. Find a vault for your asset (USDC, DAI, WETH, etc.)
  4. Copy the vault address
- **Example**: `0x83F2...BEEA` (Savings USDC)

#### B. Asset Address
- **Source**: Token contract on your network
- **Common Mainnet Addresses**:
  - USDC: `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`
  - DAI: `0x6B175474E89094C44Da98b954EedeAC495271d0F`
  - WETH: `0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2`

#### C. Octant V2 dragonRouter Address ⚠️
- **Source**: Octant V2 documentation or team
- **Important**: Address is **network-specific**
  - Mainnet has one address
  - Base has another address
  - Arbitrum has another address
- **How to find**:
  1. Check [Octant V2 documentation](https://docs.v2.octant.build)
  2. Ask Octant team during hackathon
  3. Check deployed contracts on blockchain explorer
  4. Look for "dragonRouter" or "donation address" in docs
- **Note**: For hackathon, Octant team should provide this

#### D. Role Addresses
- **Management**: Your address (controls strategy)
- **Keeper**: Your address (can call report/tend)
- **Emergency Admin**: Your address (can shutdown)

---

## 🚀 Step-by-Step Deployment

### Step 1: Set Up Environment

Create `.env` file in the `octant/` directory:

```bash
# Deployment Configuration
PRIVATE_KEY=your_private_key_here
RPC_URL=https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff

# Kalani Vault Configuration
KALANI_VAULT_ADDRESS=0x...  # From kalani.yearn.fi/explore
ASSET_ADDRESS=0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48  # USDC on mainnet

# Strategy Configuration
STRATEGY_NAME=Kalani USDC Octant Strategy

# Role Addresses (use your deployer address for testing)
MANAGEMENT=0x...  # Your address
DRAGON_ROUTER=0x...  # ⚠️ Octant V2 dragonRouter (network-specific!)
KEEPER=0x...  # Your address
EMERGENCY_ADMIN=0x...  # Your address

# Testing Configuration
ETH_RPC_URL=https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff
TEST_KALANI_VAULT_ADDRESS=0x...  # Same as KALANI_VAULT_ADDRESS
TEST_ASSET_ADDRESS=0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48
```

### Step 2: Find Kalani Vault Address

**Option A: Use Helper Script**
```bash
# First, set KALANI_VAULT_ADDRESS in .env (temporarily)
# Then run:
forge script script/FindKalaniVaults.s.sol:FindKalaniVaults \
  --rpc-url $RPC_URL
```

**Option B: Manual**
1. Visit [kalani.yearn.fi/explore](https://kalani.yearn.fi/explore)
2. Select network
3. Find vault (e.g., "Savings USDC")
4. Copy address
5. Add to `.env` as `KALANI_VAULT_ADDRESS`

### Step 3: Get Octant dragonRouter Address

**For Hackathon:**
- Ask Octant team for the dragonRouter address
- It's network-specific (Mainnet, Base, Arbitrum, etc.)
- Should be in Octant V2 documentation

**For Testing:**
- You can use a placeholder address temporarily
- Replace with real address before mainnet deployment

### Step 4: Install Dependencies

```bash
cd octant
forge soldeer install
```

### Step 5: Build Project

```bash
make build
# Or
forge build
```

### Step 6: Run Tests (Optional but Recommended)

```bash
# Make sure TEST_KALANI_VAULT_ADDRESS is set in .env
make test

# Or specific Kalani tests
make test-contract contract=KalaniOperationTest
```

### Step 7: Deploy Strategy

```bash
forge script script/DeployKalaniStrategy.s.sol:DeployKalaniStrategy \
  --rpc-url $RPC_URL \
  --broadcast \
  -vvv
```

**What happens:**
1. Deploys `YieldDonatingStrategyFactory`
2. Deploys `YieldDonatingTokenizedStrategy` (implementation)
3. Deploys your `KalaniOctantStrategy`
4. Configures all addresses
5. Prints deployment addresses

### Step 8: Verify Deployment

After deployment, you'll see output like:

```
=== Deployment Summary ===
Factory Address: 0x...
Strategy Address: 0x...
Strategy Name: Kalani USDC Octant Strategy
Asset: 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48
Kalani Vault: 0x...
```

**Verify with cast:**
```bash
# Check strategy asset
cast call <STRATEGY_ADDRESS> "asset()(address)" --rpc-url $RPC_URL

# Check Kalani vault
cast call <STRATEGY_ADDRESS> "kalaniVault()(address)" --rpc-url $RPC_URL

# Check total assets
cast call <STRATEGY_ADDRESS> "totalAssets()(uint256)" --rpc-url $RPC_URL
```

---

## 🧪 Testing Your Deployment

### Test Deposit

```bash
# Get some test tokens (request from organizers or use Tenderly console)
# Then deposit:
cast send <STRATEGY_ADDRESS> "deposit(uint256,address)" \
  1000000000 <YOUR_ADDRESS> \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY

# Check your balance
cast call <STRATEGY_ADDRESS> "balanceOf(address)(uint256)" <YOUR_ADDRESS> --rpc-url $RPC_URL
```

### Test Report (Trigger Donation)

```bash
# Call report() as keeper
cast send <STRATEGY_ADDRESS> "report()" \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY

# Check Octant dragonRouter received shares
cast call <STRATEGY_ADDRESS> "balanceOf(address)(uint256)" <DRAGON_ROUTER> --rpc-url $RPC_URL
```

---

## 📝 Deployment Checklist

- [ ] Found Kalani vault address at kalani.yearn.fi/explore
- [ ] Got Octant dragonRouter address (from Octant team/docs)
- [ ] Set up `.env` file with all addresses
- [ ] Installed dependencies (`forge soldeer install`)
- [ ] Built project (`make build`)
- [ ] Ran tests (optional but recommended)
- [ ] Deployed strategy to Tenderly fork
- [ ] Verified deployment addresses
- [ ] Tested deposit functionality
- [ ] Tested report() to verify donation

---

## 🔍 Finding dragonRouter Address

### Method 1: Octant Documentation
- Check [docs.v2.octant.build](https://docs.v2.octant.build)
- Look for "deployed contracts" or "addresses"
- Search for "dragonRouter" or "donation address"

### Method 2: Ask Octant Team
- During hackathon, ask Octant team directly
- They should provide network-specific addresses

### Method 3: Blockchain Explorer
- If you know the network, search for "Octant" contracts
- Look for contracts with "dragonRouter" or "router" in name

### Method 4: For Testing
- Use a placeholder address temporarily
- Replace with real address before production

**Example placeholder (for testing only):**
```bash
DRAGON_ROUTER=0x0000000000000000000000000000000000000001
```

---

## ⚠️ Important Notes

1. **Network-Specific Addresses**:
   - dragonRouter address is different per network
   - Mainnet ≠ Base ≠ Arbitrum
   - Always verify the network

2. **Immutable Configuration**:
   - Kalani vault address: Set in constructor (immutable)
   - Octant dragonRouter: Set in constructor (immutable)
   - Cannot be changed after deployment

3. **Tenderly Fork**:
   - Use the hackathon fork: `https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff`
   - Request test ETH if needed

4. **Donation Mechanism**:
   - Happens automatically on `report()`
   - 100% of profits minted as shares to dragonRouter
   - No manual steps needed

---

## 🆘 Troubleshooting

### "Invalid vault" error
- Check Kalani vault address is correct
- Verify vault is ERC4626 compliant
- Ensure asset matches

### "Asset mismatch" error
- Strategy asset must match Kalani vault asset
- Check `IERC4626(kalaniVault).asset() == strategy.asset()`

### "Insufficient funds" error
- Request test ETH from organizers
- Or use Tenderly console to fund your address

### Can't find dragonRouter address
- Ask Octant team during hackathon
- Check Octant V2 documentation
- Use placeholder for testing (replace later)

---

## 📚 Resources

- [Kalani Explore](https://kalani.yearn.fi/explore) - Find vault addresses
- [Octant V2 Docs](https://docs.v2.octant.build) - Find dragonRouter address
- [Yearn V3 Strategy Guide](https://docs.yearn.fi/developers/v3/strategy_writing_guide)
- [Tenderly Fork](https://virtual.mainnet.eu.rpc.tenderly.co/82c86106-662e-4d7f-a974-c311987358ff)

---

## ✅ Next Steps After Deployment

1. **Verify on Block Explorer**
   - Check contract deployment
   - Verify constructor parameters

2. **Test Deposit/Withdraw**
   - Deposit test tokens
   - Verify shares are minted
   - Test withdrawal

3. **Test Donation**
   - Wait for yield to accrue
   - Call `report()`
   - Verify dragonRouter received shares

4. **Set Up Keeper**
   - Configure keeper automation
   - Schedule regular `report()` calls

5. **Monitor Performance**
   - Track total assets
   - Monitor donations
   - Check strategy health

---

## 🎉 You're Done!

Your Kalani Octant Strategy is now deployed and ready to:
- Accept user deposits
- Generate yield via Kalani vault
- Donate 100% of profits to Octant
- Return original deposits to users

Good luck with the hackathon! 🚀



