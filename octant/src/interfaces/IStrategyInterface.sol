// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {IStrategy} from "@tokenized-strategy/interfaces/IStrategy.sol";

interface IStrategyInterface is IStrategy {
    // Kalani Octant Strategy specific functions
    function kalaniVault() external view returns (address);
    
    // Standard ERC4626 functions available through IStrategy
    // asset(), totalAssets(), deposit(), withdraw(), etc.
}
