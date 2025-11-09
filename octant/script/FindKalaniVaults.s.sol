// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Script, console2} from "forge-std/Script.sol";
import {IERC4626} from "@openzeppelin/contracts/interfaces/IERC4626.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * @title Find Kalani Vaults
 * @notice Helper script to verify Kalani vault addresses and get information
 * @dev Use this to check if a vault address is valid and get its details
 * 
 * Usage:
 * 1. Set KALANI_VAULT_ADDRESS in .env
 * 2. Run: forge script script/FindKalaniVaults.s.sol:FindKalaniVaults --rpc-url $RPC_URL
 */
contract FindKalaniVaults is Script {
    function run() external view {
        address vaultAddress = vm.envOr("KALANI_VAULT_ADDRESS", address(0));
        
        if (vaultAddress == address(0)) {
            console2.log("=== Kalani Vault Finder ===");
            console2.log("\nTo use this script:");
            console2.log("1. Visit https://kalani.yearn.fi/explore");
            console2.log("2. Select your network (Mainnet, Base, Arbitrum, etc.)");
            console2.log("3. Find a vault for your asset (USDC, DAI, WETH, etc.)");
            console2.log("4. Copy the vault address");
            console2.log("5. Set KALANI_VAULT_ADDRESS in .env");
            console2.log("6. Run this script again");
            console2.log("\nExample vault addresses (verify on website):");
            console2.log("- Mainnet USDC: Check kalani.yearn.fi/explore");
            console2.log("- Base USDC: Check kalani.yearn.fi/explore");
            console2.log("- Arbitrum USDC: Check kalani.yearn.fi/explore");
            return;
        }

        console2.log("=== Checking Kalani Vault ===");
        console2.log("Vault Address:", vaultAddress);
        
        // Try to get vault info
        try IERC4626(vaultAddress).asset() returns (address asset) {
            console2.log("\n✓ Vault is ERC4626 compliant");
            console2.log("Asset Address:", asset);
            
            try ERC20(asset).name() returns (string memory name) {
                console2.log("Asset Name:", name);
            } catch {}
            
            try ERC20(asset).symbol() returns (string memory symbol) {
                console2.log("Asset Symbol:", symbol);
            } catch {}
            
            try ERC20(asset).decimals() returns (uint8 decimals) {
                console2.log("Asset Decimals:", decimals);
            } catch {}
            
            try IERC4626(vaultAddress).totalAssets() returns (uint256 totalAssets) {
                console2.log("Total Assets in Vault:", totalAssets);
            } catch {}
            
            try IERC4626(vaultAddress).totalSupply() returns (uint256 totalSupply) {
                console2.log("Total Shares:", totalSupply);
            } catch {}
            
            console2.log("\n✓ Vault is ready to use!");
            console2.log("\nNext steps:");
            console2.log("1. Use this address as KALANI_VAULT_ADDRESS in .env");
            console2.log("2. Set ASSET_ADDRESS to:", asset);
            console2.log("3. Deploy your strategy");
            
        } catch {
            console2.log("\n✗ Error: Vault is not ERC4626 compliant or doesn't exist");
            console2.log("Please verify the address at kalani.yearn.fi/explore");
        }
    }
}



