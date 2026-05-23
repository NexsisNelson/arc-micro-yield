// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title DeploymentScript
 * @notice Script to deploy the complete Arc Micro-Yield protocol
 * @dev Execute via:
 *      PowerShell:  $env:PRIVATE_KEY='0x...'; forge script script/Deploy.s.sol --rpc-url <RPC_URL> --broadcast
 *      CMD:         set PRIVATE_KEY=0x... && forge script script/Deploy.s.sol --rpc-url <RPC_URL> --broadcast
 *      If PRIVATE_KEY is not set, the script falls back to the default Anvil test key.
 */

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MicroYieldVault} from "../src/MicroYieldVault.sol";
import {RealEstateStrategy} from "../src/RealEstateStrategy.sol";
import {InfrastructureStrategy} from "../src/InfrastructureStrategy.sol";
import {StrategyManager} from "../src/StrategyManager.sol";
import {YieldDistributor} from "../src/YieldDistributor.sol";

contract Deploy is Script {
    // ============ Deployment State ============

    IERC20 public usdc;
    MicroYieldVault public vault;
    RealEstateStrategy public realEstateStrategy;
    InfrastructureStrategy public infrastructureStrategy;
    StrategyManager public strategyManager;
    YieldDistributor public yieldDistributor;

    // ============ Configuration ============

    /// @notice Real Estate strategy expected yield: 8%
    uint256 constant REAL_ESTATE_YIELD = 800; // 8%

    /// @notice Infrastructure strategy expected yield: 12%
    uint256 constant INFRASTRUCTURE_YIELD = 1200; // 12%

    // ============ Main Deployment Function ============

    /**
     * @notice Main deployment orchestration
     */
    function run() external {
        // Get private key from environment or use default Anvil key
        uint256 deployerKey;
        bool usingDefaultKey = false;

        try vm.envUint("PRIVATE_KEY") returns (uint256 key) {
            deployerKey = key;
        } catch {
            // Default Anvil private key if environment variable is not set
            deployerKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb476c6b8d8a3c12362f9072b2263;
            usingDefaultKey = true;
        }

        if (usingDefaultKey) {
            console.log("PRIVATE_KEY not set; using default Anvil key.");
            console.log("Set PRIVATE_KEY to deploy to a live network.");
        }

        vm.startBroadcast(deployerKey);

        console.log("========== Arc Micro-Yield Protocol Deployment ==========");
        console.log("Deployer:", vm.addr(deployerKey));
        console.log("");

        // Step 1: Use existing USDC on Arc or deploy a mock token for local environments
        deployUSDC();

        // Step 2: Deploy Vault
        deployVault();

        // Step 3: Deploy Strategies
        deployStrategies();

        // Step 4: Deploy Strategy Manager
        deployStrategyManager();

        // Step 5: Deploy Yield Distributor
        deployYieldDistributor();

        // Step 6: Connect components
        connectComponents();

        // Step 7: Log deployment addresses
        logDeployment();

        vm.stopBroadcast();
    }

    // ============ Deployment Steps ============

    /**
     * @notice Deploy MockUSDC token or use existing USDC if configured
     */
    function deployUSDC() internal {
        address usdcAddress;
        bool hasUsdcAddress = false;

        try vm.envAddress("USDC_ADDRESS") returns (address addr) {
            if (addr != address(0)) {
                usdcAddress = addr;
                hasUsdcAddress = true;
            }
        } catch {
            hasUsdcAddress = false;
        }

        if (hasUsdcAddress) {
            if (usdcAddress.code.length == 0) {
                console.log("USDC_ADDRESS is not a contract; deploying MockUSDC instead.");
            } else {
                usdc = IERC20(usdcAddress);
                console.log("Using existing USDC at:", address(usdc));
                console.log("");
                return;
            }
        }

        console.log("1. Deploying MockUSDC...");
        usdc = new MockUSDC();
        console.log("MockUSDC deployed at:", address(usdc));
        console.log("");
    }

    /**
     * @notice Deploy MicroYieldVault
     */
    function deployVault() internal {
        console.log("2. Deploying MicroYieldVault...");
        vault = new MicroYieldVault(
            usdc,
            "Arc Micro-Yield Share",
            "arYield"
        );
        console.log(unicode"    MicroYieldVault deployed at:", address(vault));
        console.log("");
    }

    /**
     * @notice Deploy investment strategies
     */
    function deployStrategies() internal {
        console.log("3. Deploying Investment Strategies...");

        // Real Estate Strategy
        realEstateStrategy = new RealEstateStrategy(
            address(usdc),
            address(vault),
            REAL_ESTATE_YIELD
        );
        console.log("   RealEstateStrategy deployed at:", address(realEstateStrategy));
        console.log("     - Expected Yield: 8% per annum");

        // Infrastructure Strategy
        infrastructureStrategy = new InfrastructureStrategy(
            address(usdc),
            address(vault),
            INFRASTRUCTURE_YIELD
        );
        console.log("   InfrastructureStrategy deployed at:", address(infrastructureStrategy));
        console.log("     - Expected Yield: 12% per annum");
        console.log("");
    }

    /**
     * @notice Deploy StrategyManager
     */
    function deployStrategyManager() internal {
        console.log("4. Deploying StrategyManager...");
        strategyManager = new StrategyManager(address(usdc), address(vault));
        console.log("    StrategyManager deployed at:", address(strategyManager));
        console.log("");
    }

    /**
     * @notice Deploy YieldDistributor
     */
    function deployYieldDistributor() internal {
        console.log("5. Deploying YieldDistributor...");
        yieldDistributor = new YieldDistributor(address(vault), address(usdc));
        console.log("   YieldDistributor deployed at:", address(yieldDistributor));
        console.log("");
    }

    /**
     * @notice Connect all components and set permissions
     */
    function connectComponents() internal {
        console.log("6. Connecting Components...");

        // Register strategies with manager
        strategyManager.registerStrategy(address(realEstateStrategy));
        console.log("    RealEstateStrategy registered");

        strategyManager.registerStrategy(address(infrastructureStrategy));
        console.log("   InfrastructureStrategy registered");

        // Approve StrategyManager to pull USDC from vault
        // Note: In production, use a specific amount or time-limited approval
        usdc.approve(address(strategyManager), type(uint256).max);
        console.log("    Vault approved StrategyManager for USDC transfers");

        console.log("");
    }

    /**
     * @notice Log all deployed contract addresses for reference
     */
    function logDeployment() internal {
        console.log("========== Deployment Complete ==========");
        console.log("");
        console.log("Contract Addresses:");
        console.log("  MockUSDC:               ", address(usdc));
        console.log("  MicroYieldVault:        ", address(vault));
        console.log("  RealEstateStrategy:     ", address(realEstateStrategy));
        console.log("  InfrastructureStrategy: ", address(infrastructureStrategy));
        console.log("  StrategyManager:        ", address(strategyManager));
        console.log("  YieldDistributor:       ", address(yieldDistributor));
        console.log("");
        console.log("Next Steps:");
        console.log("  1. Verify contracts on block explorer");
        console.log("  2. Configure strategy allocations");
        console.log("  3. Deploy frontend to interact with vault");
        console.log("  4. Begin accepting user deposits");
        console.log("");
    }
}