// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {IERC4626} from "@openzeppelin/contracts/interfaces/IERC4626.sol";

/**
 * @title IKalaniVault
 * @notice Interface for Kalani Vault (ERC4626 compliant)
 * @dev This is a standard ERC4626 vault interface
 */
interface IKalaniVault is IERC4626 {
    // ERC4626 interface is sufficient for our needs
    // Kalani Vault implements standard ERC4626 functions:
    // - deposit(uint256 assets, address receiver) returns (uint256 shares)
    // - redeem(uint256 shares, address receiver, address owner) returns (uint256 assets)
    // - convertToAssets(uint256 shares) returns (uint256)
    // - convertToShares(uint256 assets) returns (uint256)
    // - balanceOf(address account) returns (uint256)
    // - maxWithdraw(address owner) returns (uint256)
}

