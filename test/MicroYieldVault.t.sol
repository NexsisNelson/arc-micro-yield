// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MicroYieldVaultTest
 * @notice Comprehensive test suite for MicroYieldVault
 * @dev Tests deposit, withdrawal, yield distribution, and emergency functions
 */

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MicroYieldVault} from "../src/MicroYieldVault.sol";

contract MicroYieldVaultTest is Test {
    // ============ Test Setup ============

    MockUSDC public usdc;
    MicroYieldVault public vault;

    address public owner = address(0x1);
    address public manager = address(0x2);
    address public user1 = address(0x3);
    address public user2 = address(0x4);

    // ============ Setup Function ============

    /**
     * @notice Initialize test environment before each test
     */
    function setUp() external {
        // Deploy USDC
        usdc = new MockUSDC();

        // Deploy vault
        vm.prank(owner);
        vault = new MicroYieldVault(usdc, "Arc Share", "arYield");

        // Set manager
        vm.prank(owner);
        vault.setManager(manager);

        // Give users USDC
        usdc.mint(user1, 10000e6); // 10,000 USDC
        usdc.mint(user2, 5000e6);  // 5,000 USDC
        usdc.mint(manager, 100000e6); // 100,000 USDC for yield
    }

    // ============ Deposit Tests ============

    /**
     * @notice Test basic deposit functionality
     */
    function test_Deposit() external {
        vm.startPrank(user1);
        usdc.approve(address(vault), 1000e6);
        
        uint256 sharesBefore = vault.balanceOf(user1);
        vault.deposit(1000e6, user1);
        uint256 sharesAfter = vault.balanceOf(user1);

        assertGt(sharesAfter, sharesBefore, "Should receive shares");
        assertEq(vault.totalAssets(), 1000e6, "Total assets should increase");
        vm.stopPrank();
    }

    /**
     * @notice Test multiple user deposits
     */
    function test_MultipleDeposits() external {
        vm.prank(user1);
        usdc.approve(address(vault), 5000e6);
        vault.deposit(5000e6, user1);

        vm.prank(user2);
        usdc.approve(address(vault), 3000e6);
        vault.deposit(3000e6, user2);

        assertEq(vault.totalAssets(), 8000e6, "Total should be 8000 USDC");
        assertGt(vault.balanceOf(user1), vault.balanceOf(user2), "user1 has more shares");
    }

    /**
     * @notice Test that deposits are blocked when paused
     */
    function test_DepositBlockedWhenPaused() external {
        vm.prank(owner);
        vault.setPause(true);

        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        
        vm.expectRevert("Vault is paused");
        vault.deposit(1000e6, user1);
    }

    // ============ Yield Tests ============

    /**
     * @notice Test adding yield to vault
     */
    function test_AddYield() external {
        // First deposit
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user1);

        // Add yield
        vm.startPrank(manager);
        usdc.approve(address(vault), 100e6);
        vault.addYield(100e6);
        vm.stopPrank();

        // Check accumulated yield (after 1% fee)
        uint256 expectedYield = 100e6 - (100e6 * 100) / 10000; // 99 USDC
        assertEq(vault.accumulatedYield(), expectedYield, "Yield should be accumulated after fees");
    }

    /**
     * @notice Test yield per share calculation
     */
    function test_YieldPerShare() external {
        // Two deposits of equal amount
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user1);

        vm.prank(user2);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user2);

        // Add 100 USDC yield
        vm.startPrank(manager);
        usdc.approve(address(vault), 100e6);
        vault.addYield(100e6);
        vm.stopPrank();

        // Calculate expected yield per share
        uint256 yieldPerShare = vault.yieldPerShare();
        assertGt(yieldPerShare, 0, "Should have yield per share");
    }

    /**
     * @notice Test distribute yield
     */
    function test_DistributeYield() external {
        // Deposit
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user1);

        // Add yield
        vm.startPrank(manager);
        usdc.approve(address(vault), 100e6);
        vault.addYield(100e6);
        vm.stopPrank();

        // Distribute
        vm.prank(manager);
        vault.distributeYield();

        assertEq(vault.accumulatedYield(), 0, "Accumulated yield should be 0 after distribution");
    }

    // ============ Redemption Tests ============

    /**
     * @notice Test basic share redemption
     */
    function test_Redeem() external {
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        uint256 shares = vault.deposit(1000e6, user1);

        vm.prank(user1);
        vault.redeem(shares, user1, user1);

        assertEq(usdc.balanceOf(user1), 10000e6, "Should get USDC back");
    }

    /**
     * @notice Test redemption with yield accrued
     */
    function test_RedeemWithYield() external {
        // Deposit
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user1);

        // Add yield
        vm.startPrank(manager);
        usdc.approve(address(vault), 100e6);
        vault.addYield(100e6);
        vault.distributeYield();
        vm.stopPrank();

        // Share value should have increased
        uint256 shares = vault.balanceOf(user1);
        uint256 redeemValue = vault.previewRedeem(shares);
        assertGt(redeemValue, 1000e6, "Share value should increase with yield");
    }

    // ============ Investment Tests ============

    /**
     * @notice Test locking funds for investment
     */
    function test_InvestFunds() external {
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user1);

        vm.prank(manager);
        vault.investFunds(500e6);

        assertEq(vault.investedAmount(), 500e6, "Should track invested amount");
        assertEq(vault.totalAssets(), 1000e6, "Total assets unchanged");
    }

    /**
     * @notice Test withdrawal from investment
     */
    function test_WithdrawInvestment() external {
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user1);

        vm.prank(manager);
        vault.investFunds(500e6);

        vm.prank(manager);
        vault.withdrawInvestment(300e6);

        assertEq(vault.investedAmount(), 200e6, "Should reduce invested amount");
    }

    // ============ Admin Tests ============

    /**
     * @notice Test setting manager
     */
    function test_SetManager() external {
        address newManager = address(0x5);

        vm.prank(owner);
        vault.setManager(newManager);

        assertEq(vault.manager(), newManager, "Manager should be updated");
    }

    /**
     * @notice Test setting management fee
     */
    function test_SetManagementFee() external {
        vm.prank(owner);
        vault.setManagementFee(200); // 2%

        assertEq(vault.managementFeeBps(), 200, "Fee should be updated");
    }

    /**
     * @notice Test fee cap validation
     */
    function test_ManagementFeeMaxCap() external {
        vm.prank(owner);
        vm.expectRevert("Fee too high");
        vault.setManagementFee(1001); // > 10%
    }

    /**
     * @notice Test emergency pause
     */
    function test_EmergencyPause() external {
        vm.prank(owner);
        vault.setPause(true);

        assertTrue(vault.paused(), "Vault should be paused");
    }

    /**
     * @notice Test emergency withdraw
     */
    function test_EmergencyWithdraw() external {
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user1);

        vm.prank(owner);
        vault.setPause(true);

        address recipient = address(0x6);
        vm.prank(owner);
        vault.emergencyWithdraw(recipient);

        assertGt(usdc.balanceOf(recipient), 0, "Recipient should receive USDC");
    }

    // ============ Access Control Tests ============

    /**
     * @notice Test manager-only access
     */
    function test_OnlyManagerCanInvest() external {
        vm.prank(user1);
        usdc.approve(address(vault), 1000e6);
        vault.deposit(1000e6, user1);

        vm.prank(user1);
        vm.expectRevert("Not authorized");
        vault.investFunds(500e6);
    }

    /**
     * @notice Test owner-only access
     */
    function test_OnlyOwnerCanSetManager() external {
        vm.prank(user1);
        vm.expectRevert();
        vault.setManager(address(0x5));
    }
}