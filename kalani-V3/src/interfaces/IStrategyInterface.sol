// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {IStrategy} from "@tokenized-strategy/interfaces/IStrategy.sol";

interface IStrategyInterface is IStrategy {
    // Kalani Impact Strategy specific functions
    function kalaniVault() external view returns (address);
    function octantDonationRecipient() external view returns (address);
    function donationPercentage() external view returns (uint16);
    function lastReportAssets() external view returns (uint256);
    
    // Management functions
    function setKalaniVault(address _vault) external;
    function setDonationPercentage(uint16 _percentage) external;
    function setOctantRecipient(address _recipient) external;
}
