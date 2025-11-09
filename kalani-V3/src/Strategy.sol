// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {BaseStrategy, ERC20} from "@tokenized-strategy/BaseStrategy.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IKalaniVault} from "./interfaces/IKalaniVault.sol";
import {IERC4626} from "@openzeppelin/contracts/interfaces/IERC4626.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";

/**
 * The `TokenizedStrategy` variable can be used to retrieve the strategies
 * specific storage data your contract.
 *
 *       i.e. uint256 totalAssets = TokenizedStrategy.totalAssets()
 *
 * This can not be used for write functions. Any TokenizedStrategy
 * variables that need to be updated post deployment will need to
 * come from an external call from the strategies specific `management`.
 */

// NOTE: To implement permissioned functions you can use the onlyManagement, onlyEmergencyAuthorized and onlyKeepers modifiers

/**
 * @title Kalani Impact Strategy
 * @notice Yearn V3 Tokenized Strategy that deposits into Kalani Vault and donates a percentage of profits to Octant V2
 * @dev This strategy wraps a Kalani-deployed Yearn V3 vault (ERC4626) and adds automated donation functionality
 */
contract Strategy is BaseStrategy {
    using SafeERC20 for ERC20;
    using Math for uint256;

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    /// @notice The Kalani Vault (ERC4626) that serves as the yield source
    address public kalaniVault;

    /// @notice The Octant V2 donation recipient address
    address public octantDonationRecipient;

    /// @notice Donation percentage in basis points (BPS). 1000 = 10%
    uint16 public donationPercentage;

    /// @notice Tracks assets at last report for profit calculation
    uint256 public lastReportAssets;

    /// @notice Maximum donation percentage (50%)
    uint256 private constant MAX_DONATION_BPS = 5_000;

    /// @notice Maximum basis points
    uint256 private constant MAX_BPS = 10_000;

    /*//////////////////////////////////////////////////////////////
                              EVENTS
    //////////////////////////////////////////////////////////////*/

    event KalaniVaultSet(address indexed vault);
    event DonationPercentageSet(uint16 percentage);
    event OctantRecipientSet(address indexed recipient);
    event DonationMade(address indexed recipient, uint256 amount);

    constructor(
        address _asset,
        string memory _name
    ) BaseStrategy(_asset, _name) {
        // Initialize with default values
        donationPercentage = 1000; // Default: 10%
        lastReportAssets = 0;
    }

    /*//////////////////////////////////////////////////////////////
                NEEDED TO BE OVERRIDDEN BY STRATEGIST
    //////////////////////////////////////////////////////////////*/

    /**
     * @dev Can deploy up to '_amount' of 'asset' in the yield source.
     *
     * This function is called at the end of a {deposit} or {mint}
     * call. Meaning that unless a whitelist is implemented it will
     * be entirely permissionless and thus can be sandwiched or otherwise
     * manipulated.
     *
     * @param _amount The amount of 'asset' that the strategy can attempt
     * to deposit in the yield source.
     */
    function _deployFunds(uint256 _amount) internal override {
        require(kalaniVault != address(0), "Kalani vault not set");
        require(_amount > 0, "Amount must be greater than 0");

        // Approve Kalani vault to spend assets
        asset.safeApprove(kalaniVault, _amount);

        // Deposit into Kalani vault (ERC4626)
        IERC4626(kalaniVault).deposit(_amount, address(this));
    }

    /**
     * @dev Should attempt to free the '_amount' of 'asset'.
     *
     * NOTE: The amount of 'asset' that is already loose has already
     * been accounted for.
     *
     * This function is called during {withdraw} and {redeem} calls.
     * Meaning that unless a whitelist is implemented it will be
     * entirely permissionless and thus can be sandwiched or otherwise
     * manipulated.
     *
     * Should not rely on asset.balanceOf(address(this)) calls other than
     * for diff accounting purposes.
     *
     * Any difference between `_amount` and what is actually freed will be
     * counted as a loss and passed on to the withdrawer. This means
     * care should be taken in times of illiquidity. It may be better to revert
     * if withdraws are simply illiquid so not to realize incorrect losses.
     *
     * @param _amount, The amount of 'asset' to be freed.
     */
    function _freeFunds(uint256 _amount) internal override {
        require(kalaniVault != address(0), "Kalani vault not set");
        require(_amount > 0, "Amount must be greater than 0");

        // Convert assets to shares needed
        uint256 shares = IERC4626(kalaniVault).convertToShares(_amount);

        // Redeem shares from Kalani vault
        IERC4626(kalaniVault).redeem(shares, address(this), address(this));
    }

    /**
     * @dev Internal function to harvest all rewards, redeploy any idle
     * funds and return an accurate accounting of all funds currently
     * held by the Strategy.
     *
     * This should do any needed harvesting, rewards selling, accrual,
     * redepositing etc. to get the most accurate view of current assets.
     *
     * NOTE: All applicable assets including loose assets should be
     * accounted for in this function.
     *
     * Care should be taken when relying on oracles or swap values rather
     * than actual amounts as all Strategy profit/loss accounting will
     * be done based on this returned value.
     *
     * This can still be called post a shutdown, a strategist can check
     * `TokenizedStrategy.isShutdown()` to decide if funds should be
     * redeployed or simply realize any profits/losses.
     *
     * @return _totalAssets A trusted and accurate account for the total
     * amount of 'asset' the strategy currently holds including idle funds.
     */
    function _harvestAndReport()
        internal
        override
        returns (uint256 _totalAssets)
    {
        require(kalaniVault != address(0), "Kalani vault not set");

        // Get current assets from Kalani vault + idle assets
        uint256 kalaniShares = IERC4626(kalaniVault).balanceOf(address(this));
        uint256 kalaniAssets = IERC4626(kalaniVault).convertToAssets(kalaniShares);
        uint256 idleAssets = asset.balanceOf(address(this));
        uint256 currentAssets = kalaniAssets + idleAssets;

        // Calculate profit and handle donation if not shutdown
        if (!TokenizedStrategy.isShutdown()) {
            // Calculate profit if we have a previous report
            if (lastReportAssets > 0 && currentAssets > lastReportAssets) {
                uint256 profit = currentAssets - lastReportAssets;

                // Donate percentage to Octant V2 if configured
                if (
                    donationPercentage > 0 &&
                    octantDonationRecipient != address(0) &&
                    profit > 0
                ) {
                    uint256 donationAmount = (profit * uint256(donationPercentage)) /
                        MAX_BPS;

                    // Only donate if we have enough idle assets
                    if (donationAmount > 0 && donationAmount <= idleAssets) {
                        asset.safeTransfer(octantDonationRecipient, donationAmount);
                        currentAssets -= donationAmount; // Reduce reported assets
                        idleAssets -= donationAmount;

                        emit DonationMade(octantDonationRecipient, donationAmount);
                    }
                }
            }

            // Redeploy idle funds if any
            if (idleAssets > 0) {
                _deployFunds(idleAssets);
                // Recalculate after deployment
                kalaniShares = IERC4626(kalaniVault).balanceOf(address(this));
                kalaniAssets = IERC4626(kalaniVault).convertToAssets(kalaniShares);
                _totalAssets = kalaniAssets + asset.balanceOf(address(this));
            } else {
                _totalAssets = currentAssets;
            }
        } else {
            // If shutdown, just report current assets
            _totalAssets = currentAssets;
        }

        // Update last report assets
        lastReportAssets = _totalAssets;
    }

    /*//////////////////////////////////////////////////////////////
                    OPTIONAL TO OVERRIDE BY STRATEGIST
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Gets the max amount of `asset` that can be withdrawn.
     * @dev Defaults to an unlimited amount for any address. But can
     * be overridden by strategists.
     *
     * This function will be called before any withdraw or redeem to enforce
     * any limits desired by the strategist. This can be used for illiquid
     * or sandwichable strategies.
     *
     *   EX:
     *       return asset.balanceOf(yieldSource);
     *
     * This does not need to take into account the `_owner`'s share balance
     * or conversion rates from shares to assets.
     *
     * @param . The address that is withdrawing from the strategy.
     * @return . The available amount that can be withdrawn in terms of `asset`
     */
    function availableWithdrawLimit(
        address /*_owner*/
    ) public view override returns (uint256) {
        if (kalaniVault == address(0)) {
            return asset.balanceOf(address(this));
        }

        // Get idle assets
        uint256 idle = asset.balanceOf(address(this));

        // Get available liquidity from Kalani vault
        uint256 kalaniShares = IERC4626(kalaniVault).balanceOf(address(this));
        uint256 kalaniAssets = IERC4626(kalaniVault).convertToAssets(kalaniShares);

        // Return total available (idle + deployed in Kalani)
        return idle + kalaniAssets;
    }

    /**
     * @notice Gets the max amount of `asset` that an address can deposit.
     * @dev Defaults to an unlimited amount for any address. But can
     * be overridden by strategists.
     *
     * This function will be called before any deposit or mints to enforce
     * any limits desired by the strategist. This can be used for either a
     * traditional deposit limit or for implementing a whitelist etc.
     *
     *   EX:
     *      if(isAllowed[_owner]) return super.availableDepositLimit(_owner);
     *
     * This does not need to take into account any conversion rates
     * from shares to assets. But should know that any non max uint256
     * amounts may be converted to shares. So it is recommended to keep
     * custom amounts low enough as not to cause overflow when multiplied
     * by `totalSupply`.
     *
     * @param . The address that is depositing into the strategy.
     * @return . The available amount the `_owner` can deposit in terms of `asset`
     *
    function availableDepositLimit(
        address _owner
    ) public view override returns (uint256) {
        TODO: If desired Implement deposit limit logic and any needed state variables .
        
        EX:    
            uint256 totalAssets = TokenizedStrategy.totalAssets();
            return totalAssets >= depositLimit ? 0 : depositLimit - totalAssets;
    }
    */

    /**
     * @dev Optional function for strategist to override that can
     *  be called in between reports.
     *
     * If '_tend' is used tendTrigger() will also need to be overridden.
     *
     * This call can only be called by a permissioned role so may be
     * through protected relays.
     *
     * This can be used to harvest and compound rewards, deposit idle funds,
     * perform needed position maintenance or anything else that doesn't need
     * a full report for.
     *
     *   EX: A strategy that can not deposit funds without getting
     *       sandwiched can use the tend when a certain threshold
     *       of idle to totalAssets has been reached.
     *
     * This will have no effect on PPS of the strategy till report() is called.
     *
     * @param _totalIdle The current amount of idle funds that are available to deploy.
     *
    function _tend(uint256 _totalIdle) internal override {}
    */

    /**
     * @dev Optional trigger to override if tend() will be used by the strategy.
     * This must be implemented if the strategy hopes to invoke _tend().
     *
     * @return . Should return true if tend() should be called by keeper or false if not.
     *
    function _tendTrigger() internal view override returns (bool) {}
    */

    /**
     * @dev Optional function for a strategist to override that will
     * allow management to manually withdraw deployed funds from the
     * yield source if a strategy is shutdown.
     *
     * This should attempt to free `_amount`, noting that `_amount` may
     * be more than is currently deployed.
     *
     * NOTE: This will not realize any profits or losses. A separate
     * {report} will be needed in order to record any profit/loss. If
     * a report may need to be called after a shutdown it is important
     * to check if the strategy is shutdown during {_harvestAndReport}
     * so that it does not simply re-deploy all funds that had been freed.
     *
     * EX:
     *   if(freeAsset > 0 && !TokenizedStrategy.isShutdown()) {
     *       depositFunds...
     *    }
     *
     * @param _amount The amount of asset to attempt to free.
     *
    function _emergencyWithdraw(uint256 _amount) internal override {
        if (kalaniVault == address(0)) {
            return;
        }

        // Get available from Kalani vault
        uint256 kalaniShares = IERC4626(kalaniVault).balanceOf(address(this));
        uint256 kalaniAssets = IERC4626(kalaniVault).convertToAssets(kalaniShares);

        // Limit to what's available
        uint256 toWithdraw = _amount.min(kalaniAssets);

        if (toWithdraw > 0) {
            _freeFunds(toWithdraw);
        }
    }

    /*//////////////////////////////////////////////////////////////
                    MANAGEMENT FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Set the Kalani Vault address
     * @param _vault The ERC4626 vault address to use as yield source
     */
    function setKalaniVault(address _vault) external onlyManagement {
        require(_vault != address(0), "Invalid vault");
        require(
            IERC4626(_vault).asset() == address(asset),
            "Asset mismatch"
        );
        kalaniVault = _vault;
        emit KalaniVaultSet(_vault);
    }

    /**
     * @notice Set the donation percentage
     * @param _percentage Donation percentage in BPS (1000 = 10%, max 5000 = 50%)
     */
    function setDonationPercentage(uint16 _percentage) external onlyManagement {
        require(_percentage <= MAX_DONATION_BPS, "Max 50%");
        donationPercentage = _percentage;
        emit DonationPercentageSet(_percentage);
    }

    /**
     * @notice Set the Octant V2 donation recipient address
     * @param _recipient The address to receive donations
     */
    function setOctantRecipient(address _recipient) external onlyManagement {
        octantDonationRecipient = _recipient;
        emit OctantRecipientSet(_recipient);
    }
}
