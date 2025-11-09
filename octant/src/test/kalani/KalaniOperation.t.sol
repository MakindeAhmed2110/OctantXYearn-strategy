// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.25;

import {KalaniSetup as Setup, ERC20, IStrategyInterface, ITokenizedStrategy} from "./KalaniSetup.sol";

contract KalaniOperationTest is Setup {
    function test_deposit(uint256 _amount) public {
        vm.assume(_amount > minFuzzAmount && _amount < maxFuzzAmount);

        uint256 balanceBefore = asset.balanceOf(user);

        mintAndDepositIntoStrategy(strategy, user, _amount);

        assertEq(strategy.balanceOf(user), _amount, "!user shares");
        assertEq(strategy.totalAssets(), _amount, "!totalAssets");

        // Check that funds are deployed to Kalani vault
        uint256 kalaniShares = ERC20(address(kalaniVault)).balanceOf(address(strategy));
        assertGt(kalaniShares, 0, "!kalani shares");
    }

    function test_withdraw(uint256 _amount) public {
        vm.assume(_amount > minFuzzAmount && _amount < maxFuzzAmount);

        mintAndDepositIntoStrategy(strategy, user, _amount);

        uint256 shares = strategy.balanceOf(user);
        uint256 balanceBefore = asset.balanceOf(user);

        vm.prank(user);
        strategy.redeem(shares, user, user);

        assertGe(asset.balanceOf(user), balanceBefore + _amount, "!final balance");
    }

    function test_profit_donation(uint256 _amount) public {
        vm.assume(_amount > minFuzzAmount && _amount < maxFuzzAmount);

        // Deposit into strategy
        mintAndDepositIntoStrategy(strategy, user, _amount);

        // Skip time to allow yield to accrue in Kalani vault
        // Note: For real Kalani vault, yield accrues via exchange rate
        // For testing, we'll simulate by warping time
        skip(30 days);

        // Report to realize profits
        vm.prank(keeper);
        strategy.report();

        // Get profit (should be > 0 if Kalani vault has yield)
        uint256 totalAssetsAfter = strategy.totalAssets();
        uint256 profit = totalAssetsAfter > _amount ? totalAssetsAfter - _amount : 0;

        if (profit > 0) {
            // Check that profit was minted to dragon router
            uint256 dragonRouterShares = strategy.balanceOf(dragonRouter);
            assertGt(dragonRouterShares, 0, "!dragon router shares");

            // Convert shares back to assets to verify
            uint256 dragonRouterAssets = strategy.convertToAssets(dragonRouterShares);
            assertApproxEqRel(dragonRouterAssets, profit, 0.01e18, "!dragon router assets should equal profit");
        }

        uint256 balanceBefore = asset.balanceOf(user);

        // Withdraw all funds (user gets original amount, dragon router gets the yield)
        vm.prank(user);
        strategy.redeem(_amount, user, user);

        assertGe(asset.balanceOf(user), balanceBefore + _amount, "!final balance");

        // Assert that dragon router still has shares (the yield portion)
        if (profit > 0) {
            uint256 dragonRouterSharesAfter = strategy.balanceOf(dragonRouter);
            assertGt(dragonRouterSharesAfter, 0, "!dragon router shares after withdrawal");
        }
    }

    function test_availableWithdrawLimit(uint256 _amount) public {
        vm.assume(_amount > minFuzzAmount && _amount < maxFuzzAmount);

        mintAndDepositIntoStrategy(strategy, user, _amount);

        uint256 limit = strategy.availableWithdrawLimit(user);
        assertGe(limit, _amount, "!withdraw limit");
    }

    function test_availableDepositLimit() public {
        uint256 limit = strategy.availableDepositLimit(user);
        // Should return Kalani vault's maxDeposit
        assertEq(limit, kalaniVault.maxDeposit(address(strategy)), "!deposit limit");
    }

    function test_kalaniVault_address() public {
        // Verify strategy has correct Kalani vault address
        address vaultAddress = IStrategyInterface(address(strategy)).kalaniVault();
        assertEq(vaultAddress, address(kalaniVault), "!kalani vault address");
    }
}

