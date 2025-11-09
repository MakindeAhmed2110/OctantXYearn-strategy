// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {BaseStrategy} from "@octant-core/core/BaseStrategy.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC4626} from "@openzeppelin/contracts/interfaces/IERC4626.sol";

/**
 * @title Kalani Octant Strategy
 * @notice YieldDonating strategy that deposits into a Kalani-deployed Yearn V3 vault (ERC4626)
 * @dev This strategy uses Kalani Vault as yield source and donates 100% of profits to Octant payment splitter
 * 
 * Architecture:
 * - Users deposit assets (e.g., USDC) into this strategy
 * - Strategy deploys funds into Kalani Vault (ERC4626)
 * - Kalani Vault generates yield
 * - On report(), 100% of profits are minted as shares to Octant payment splitter
 * - Users can withdraw their original deposit (no fees, all yield donated)
 * 
 * Based on Yearn V3 Tokenized Strategy pattern and Octant V2 YieldDonating template
 */
contract KalaniOctantStrategy is BaseStrategy {
    using SafeERC20 for ERC20;

    /// @notice The Kalani Vault (ERC4626) that serves as the yield source
    IERC4626 public immutable kalaniVault;

    /**
     * @param _kalaniVault Address of the Kalani-deployed Yearn V3 vault (ERC4626)
     * @param _asset Address of the underlying asset (must match Kalani Vault's asset)
     * @param _name Strategy name (e.g., "Kalani USDC Octant Strategy")
     * @param _management Address with management role
     * @param _keeper Address with keeper role (can call report/tend)
     * @param _emergencyAdmin Address with emergency admin role
     * @param _donationAddress Octant V2 payment splitter address (receives minted profit shares)
     * @param _enableBurning Whether loss-protection burning from donation address is enabled
     * @param _tokenizedStrategyAddress Address of YieldDonatingTokenizedStrategy implementation
     */
    constructor(
        address _kalaniVault,
        address _asset,
        string memory _name,
        address _management,
        address _keeper,
        address _emergencyAdmin,
        address _donationAddress,
        bool _enableBurning,
        address _tokenizedStrategyAddress
    )
        BaseStrategy(
            _asset,
            _name,
            _management,
            _keeper,
            _emergencyAdmin,
            _donationAddress,
            _enableBurning,
            _tokenizedStrategyAddress
        )
    {
        require(_kalaniVault != address(0), "Invalid vault");
        require(
            IERC4626(_kalaniVault).asset() == _asset,
            "Asset mismatch"
        );
        
        kalaniVault = IERC4626(_kalaniVault);

        // Max approve Kalani vault to spend assets
        ERC20(_asset).forceApprove(_kalaniVault, type(uint256).max);
    }

    /*//////////////////////////////////////////////////////////////
                NEEDED TO BE OVERRIDDEN BY STRATEGIST
    //////////////////////////////////////////////////////////////*/

    /**
     * @dev Deploy funds into Kalani Vault (ERC4626)
     * 
     * Called during deposit/mint to deploy assets into the yield source.
     * This is permissionless, so can be sandwiched/manipulated.
     * 
     * @param _amount The amount of asset to deploy into Kalani Vault
     */
    function _deployFunds(uint256 _amount) internal override {
        // Deposit assets into Kalani Vault (ERC4626)
        kalaniVault.deposit(_amount, address(this));
    }

    /**
     * @dev Free funds from Kalani Vault (ERC4626)
     * 
     * Called during withdraw/redeem when idle assets are insufficient.
     * This is permissionless, so can be sandwiched/manipulated.
     * 
     * Any difference between _amount and what's actually freed counts as a loss.
     * 
     * @param _amount The amount of asset to withdraw from Kalani Vault
     */
    function _freeFunds(uint256 _amount) internal override {
        if (_amount == 0) return;
        
        // Withdraw assets from Kalani Vault (ERC4626)
        // Note: withdraw() takes assets, not shares
        kalaniVault.withdraw(_amount, address(this), address(this));
    }

    /**
     * @dev Harvest and report total assets held by the strategy
     * 
     * Called during report() by keeper/management. This is a trusted call.
     * 
     * For ERC4626 vaults like Kalani, yield accrues in the exchange rate.
     * No reward tokens to claim - value increases via convertToAssets().
     * 
     * The base contract compares this value to previous report and:
     * - On profit: Mints shares to payment splitter (donation)
     * - On loss: Burns payment splitter shares (if enabled)
     * 
     * @return _totalAssets Total assets held (idle + deployed in Kalani Vault)
     */
    function _harvestAndReport() internal override returns (uint256 _totalAssets) {
        // Get idle assets in strategy
        uint256 idleAssets = asset.balanceOf(address(this));
        
        // Get assets deployed in Kalani Vault
        uint256 kalaniShares = ERC20(address(kalaniVault)).balanceOf(address(this));
        uint256 kalaniAssets = kalaniVault.convertToAssets(kalaniShares);
        
        // Return total (idle + deployed)
        // Yield accrues in Kalani Vault's exchange rate, reflected in convertToAssets()
        _totalAssets = idleAssets + kalaniAssets;
    }

    /*//////////////////////////////////////////////////////////////
                    OPTIONAL TO OVERRIDE BY STRATEGIST
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Gets the max amount of `asset` that can be withdrawn
     * @dev Returns available liquidity from Kalani Vault + idle assets
     * @return The available amount that can be withdrawn
     */
    function availableWithdrawLimit(address /*_owner*/) 
        public 
        view 
        override 
        returns (uint256) 
    {
        // Get idle assets
        uint256 idle = asset.balanceOf(address(this));
        
        // Get available from Kalani Vault
        uint256 kalaniShares = ERC20(address(kalaniVault)).balanceOf(address(this));
        uint256 kalaniAssets = kalaniVault.convertToAssets(kalaniShares);
        
        // Return total available (idle + deployed in Kalani)
        return idle + kalaniAssets;
    }

    /**
     * @notice Gets the max amount of `asset` that can be deposited
     * @dev Returns Kalani Vault's maxDeposit limit
     * @return The available amount that can be deposited
     */
    function availableDepositLimit(address /*_owner*/) 
        public 
        view 
        override 
        returns (uint256) 
    {
        // Check Kalani Vault's deposit limit
        return kalaniVault.maxDeposit(address(this));
    }

    /**
     * @dev Emergency withdrawal from Kalani Vault when strategy is shutdown
     * 
     * Can only be called after shutdown by management/emergencyAdmin.
     * This does not realize profits/losses - a separate report() is needed.
     * 
     * @param _amount The amount of asset to attempt to free
     */
    function _emergencyWithdraw(uint256 _amount) internal override {
        // Get available from Kalani Vault
        uint256 kalaniShares = ERC20(address(kalaniVault)).balanceOf(address(this));
        uint256 kalaniAssets = kalaniVault.convertToAssets(kalaniShares);
        
        // Limit to what's available
        uint256 toWithdraw = _amount > kalaniAssets ? kalaniAssets : _amount;
        
        if (toWithdraw > 0) {
            _freeFunds(toWithdraw);
        }
    }
}

