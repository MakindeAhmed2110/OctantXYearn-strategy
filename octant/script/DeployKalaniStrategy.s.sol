// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Script, console2} from "forge-std/Script.sol";
import {YieldDonatingStrategyFactory} from "../src/strategies/yieldDonating/YieldDonatingStrategyFactory.sol";
import {IStrategyInterface} from "../src/interfaces/IStrategyInterface.sol";

/**
 * @title Deploy Kalani Octant Strategy
 * @notice Deployment script for Kalani Octant Strategy
 * @dev Deploys factory and strategy for Kalani Vault integration
 * 
 * Usage:
 * 1. Set environment variables in .env:
 *    - PRIVATE_KEY: Your deployer private key
 *    - RPC_URL: Network RPC URL
 *    - KALANI_VAULT_ADDRESS: Address of Kalani-deployed Yearn V3 vault
 *    - ASSET_ADDRESS: Address of underlying asset (must match Kalani vault asset)
 *    - MANAGEMENT: Management address
 *    - PAYMENT_SPLITTER: Octant V2 payment splitter address
 *    - KEEPER: Keeper address
 *    - EMERGENCY_ADMIN: Emergency admin address
 * 
 * 2. Run: forge script script/DeployKalaniStrategy.s.sol:DeployKalaniStrategy --rpc-url $RPC_URL --broadcast --verify
 */
contract DeployKalaniStrategy is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address kalaniVault = vm.envAddress("KALANI_VAULT_ADDRESS");
        address asset = vm.envAddress("ASSET_ADDRESS");
        address management = vm.envAddress("MANAGEMENT");
        address paymentSplitter = vm.envAddress("PAYMENT_SPLITTER");
        address keeper = vm.envAddress("KEEPER");
        address emergencyAdmin = vm.envAddress("EMERGENCY_ADMIN");
        
        string memory strategyName = vm.envOr("STRATEGY_NAME", string("Kalani Octant Strategy"));

        vm.startBroadcast(deployerPrivateKey);

        console2.log("=== Deploying Kalani Octant Strategy ===");
        console2.log("Kalani Vault:", kalaniVault);
        console2.log("Asset:", asset);
        console2.log("Management:", management);
        console2.log("Payment Splitter:", paymentSplitter);
        console2.log("Keeper:", keeper);
        console2.log("Emergency Admin:", emergencyAdmin);

        // Step 1: Deploy Factory (this automatically deploys YieldDonatingTokenizedStrategy)
        console2.log("\n1. Deploying Factory...");
        YieldDonatingStrategyFactory factory = new YieldDonatingStrategyFactory(
            management,
            paymentSplitter,
            keeper,
            emergencyAdmin
        );
        console2.log("Factory deployed at:", address(factory));
        console2.log("TokenizedStrategy implementation:", factory.tokenizedStrategyAddress());

        // Step 2: Deploy Kalani Strategy via Factory
        console2.log("\n2. Deploying Kalani Strategy...");
        address strategyAddress = factory.newKalaniStrategy(
            kalaniVault,
            asset,
            strategyName
        );
        console2.log("Strategy deployed at:", strategyAddress);

        // Step 3: Verify deployment
        console2.log("\n3. Verifying deployment...");
        IStrategyInterface strategy = IStrategyInterface(strategyAddress);
        require(strategy.asset() == asset, "Asset mismatch");
        require(strategy.kalaniVault() == kalaniVault, "Kalani vault mismatch");
        console2.log("Strategy verified successfully");

        // Step 4: Display strategy info
        console2.log("\n=== Deployment Summary ===");
        console2.log("Factory Address:", address(factory));
        console2.log("Strategy Address:", strategyAddress);
        console2.log("Strategy Name:", strategyName);
        console2.log("Asset:", asset);
        console2.log("Kalani Vault:", kalaniVault);
        console2.log("\n=== Next Steps ===");
        console2.log("1. Verify contracts on Etherscan");
        console2.log("2. Add strategy address to Kalani system");
        console2.log("3. Set up keeper automation for report() calls");
        console2.log("4. Monitor strategy performance");

        vm.stopBroadcast();
    }
}

