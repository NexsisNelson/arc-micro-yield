// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title StrategyTest
 * @notice Test suite for investment strategies
 * @dev Tests deployment, yield generation, and capital return
 */

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MicroYieldVault} from "../src/MicroYieldVault.sol";
import {RealEstateStrategy} from "../src/RealEstateStrategy.sol";
import {InfrastructureStrategy} from "../src/InfrastructureStrategy.sol";
import {StrategyManager} from "../src/StrategyManager.sol";

contract StrategyTest is Test {
    // ============ Test Setup ============

    MockUSDC public usdc;
    MicroYieldVault public vault;
    RealEstateStrategy public realEstateStrategy;
    InfrastructureStrategy public infrastructureStrategy;
    StrategyManager public strategyManager;

    address public owner = address(0x1);
    address public vaultManager = address(0x2);
    address public user = address(0x3);

    // ============ Setup Function ============

    /**
     * @notice Initialize test environment
     */
    function setUp() external {
        // Deploy USDC
        usdc = new MockUSDC();

        // Deploy vault
        vm.prank(owner);
        vault = new MicroYieldVault(usdc, "Arc Share", "arYield");

        // Set manager
        vm.prank(owner);
        vault.setManager(vaultManager);

        // Deploy strategies
        realEstateStrategy = new RealEstateStrategy(address(usdc), address(vault), 800); // 8%
        infrastructureStrategy = new InfrastructureStrategy(address(usdc), address(vault), 1200); // 12%

        // Deploy strategy manager
        vm.prank(owner);
        strategyManager = new StrategyManager(address(usdc), address(vault));

        // Register strategies
        vm.prank(owner);
        strategyManager.registerStrategy(address(realEstateStrategy));
        vm.prank(owner);
        strategyManager.registerStrategy(address(infrastructureStrategy));

        // Approve StrategyManager to pull USDC from vault
        vm.prank(owner);
        usdc.approve(address(strategyManager), type(uint256).max);

        // Give users USDC
        usdc.mint(user, 10000e6);
        usdc.mint(vaultManager, 50000e6);
    }

    // ============ Strategy Deployment Tests ============

    /**
     * @notice Test deploying funds to a strategy
     */
    function test_DeployToStrategy() external {
        // User deposits
        vm.prank(user);
        usdc.approve(address(vault), 5000e6);
        vault.deposit(5000e6, user);

        // Manager deploys to strategy (vault already approved strategyManager in setUp)
        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(realEstateStrategy), 2000e6);

        assertEq(realEstateStrategy.deployedAmount(), 2000e6, "Strategy should have deployed amount");
    }

    /**
     * @notice Test deploying to multiple strategies
     */
    function test_DeployToMultipleStrategies() external {
        // User deposits
        vm.prank(user);
        usdc.approve(address(vault), 10000e6);
        vault.deposit(10000e6, user);

        // Deploy to real estate
        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(realEstateStrategy), 5000e6);

        // Deploy to infrastructure
        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(infrastructureStrategy), 5000e6);

        assertEq(realEstateStrategy.deployedAmount(), 5000e6, "RE strategy deployed amount");
        assertEq(infrastructureStrategy.deployedAmount(), 5000e6, "Infra strategy deployed amount");
        assertEq(strategyManager.totalAllocated(), 10000e6, "Total allocated");
    }

    // ============ Yield Generation Tests ============

    /**
     * @notice Test yield generation over time
     */
    function test_YieldGeneration() external {
        // Deploy funds
        vm.prank(user);
        usdc.approve(address(vault), 5000e6);
        vault.deposit(5000e6, user);

        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(realEstateStrategy), 2000e6);

        // Skip time to generate yield (30 days)
        skip(30 days);

        // Harvest yield
        uint256 yield = realEstateStrategy.realizeYield();

        assertGt(yield, 0, "Should have generated yield");
        console.log("Yield generated:", yield);
    }

    /**
     * @notice Test yield calculation accuracy
     */
    function test_YieldCalculation() external {
        // 8% annual yield on 2000 USDC for 365 days should give 160 USDC
        vm.prank(user);
        usdc.approve(address(vault), 5000e6);
        vault.deposit(5000e6, user);

        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(realEstateStrategy), 2000e6);

        // Skip 365 days
        skip(365 days);

        uint256 yield = realEstateStrategy.realizeYield();

        // Expected: 2000 * 0.08 = 160 USDC
        assertApproxEqAbs(yield, 160e6, 1e6, "Yield should be approximately 160 USDC");
    }

    /**
     * @notice Test harvesting yield from all strategies
     */
    function test_HarvestAllYield() external {
        // Deploy to both
        vm.prank(user);
        usdc.approve(address(vault), 10000e6);
        vault.deposit(10000e6, user);

        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(realEstateStrategy), 5000e6);
        
        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(infrastructureStrategy), 5000e6);

        // Skip time
        skip(30 days);

        // Harvest all
        uint256 totalYield = strategyManager.harvestAllYield();

        assertGt(totalYield, 0, "Should harvest yield from both strategies");
    }

    // ============ Strategy Exit Tests ============

    /**
     * @notice Test exiting a strategy
     */
    function test_ExitStrategy() external {
        // Deploy funds
        vm.prank(user);
        usdc.approve(address(vault), 5000e6);
        vault.deposit(5000e6, user);

        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(realEstateStrategy), 2000e6);

        // Skip time to generate yield
        skip(30 days);

        // Exit strategy
        vm.prank(vaultManager);
        uint256 returned = strategyManager.exitStrategy(address(realEstateStrategy));

        assertGe(returned, 2000e6, "Should return at least principal");
        assertEq(realEstateStrategy.deployedAmount(), 0, "Deployed amount should be 0");
    }

    /**
     * @notice Test total yield realized
     */
    function test_TotalYieldRealized() external {
        // Deploy and generate yield
        vm.prank(user);
        usdc.approve(address(vault), 10000e6);
        vault.deposit(10000e6, user);

        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(realEstateStrategy), 5000e6);
        
        vm.prank(vaultManager);
        strategyManager.allocateToStrategy(address(infrastructureStrategy), 5000e6);

        skip(30 days);

        strategyManager.harvestAllYield();

        uint256 totalYield = strategyManager.getTotalYieldRealized();
        assertGt(totalYield, 0, "Should have total yield realized");
    }

    // ============ Strategy Management Tests ============

    /**
     * @notice Test registering a new strategy
     */
    function test_RegisterStrategy() external {
        // Create new strategy
        RealEstateStrategy newStrategy = new RealEstateStrategy(address(usdc), address(vault), 600);

        vm.prank(owner);
        strategyManager.registerStrategy(address(newStrategy));

        assertTrue(strategyManager.isActiveStrategy(address(newStrategy)), "Strategy should be registered");
    }

    /**
     * @notice Test removing a strategy
     */
    function test_RemoveStrategy() external {
        vm.prank(owner);
        strategyManager.removeStrategy(address(realEstateStrategy));

        assertFalse(strategyManager.isActiveStrategy(address(realEstateStrategy)), "Strategy should be removed");
    }

    /**
     * @notice Test strategy count
     */
    function test_StrategyCount() external {
        uint256 count = strategyManager.strategyCount();
        assertEq(count, 2, "Should have 2 strategies registered");
    }

    // ============ Access Control Tests ============

    /**
     * @notice Test only vault can allocate
     */
    function test_OnlyVaultCanAllocate() external {
        vm.prank(user);
        usdc.approve(address(strategyManager), 1000e6);
        
        vm.prank(user);
        vm.expectRevert("Not authorized");
        strategyManager.allocateToStrategy(address(realEstateStrategy), 1000e6);
    }

    /**
     * @notice Test only vault can harvest
     */
    function test_OnlyVaultCanHarvest() external {
        vm.prank(user);
        vm.expectRevert("Not authorized");
        strategyManager.harvestYield(address(realEstateStrategy));
    }
}