// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

/**
 * @title IOctantV2
 * @notice Interface for Octant V2 donation recipient
 * @dev Octant V2 can receive direct asset transfers for impact donations
 */
interface IOctantV2 {
    /**
     * @notice Receive donation (via direct transfer)
     * @dev This interface is for documentation. Actual implementation
     *      receives donations via ERC20 transfer to the recipient address.
     *      Octant V2 tracks and routes donations to impact projects.
     */
    // The actual donation is done via ERC20 transfer:
    // asset.safeTransfer(octantRecipient, amount);
    // Octant V2 will handle tracking and routing internally
}

