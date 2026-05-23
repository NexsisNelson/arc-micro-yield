// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title InfrastructureStrategy
 * @notice Strategy for investing in tokenized infrastructure projects
 * @dev Mock implementation for infrastructure yield generation
 */

import {IStrategy} from "./IStrategy.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract InfrastructureStrategy is IStrategy, Ownable {
    using SafeERC20 for IERC20;

    // ============ State Variables ============

    /// @notice USDC token address
    IERC20 public usdc;

    /// @notice Vault address that manages this strategy
    address public vault;

    /// @notice Amount of USDC currently deployed
    uint256 public deployedAmount;

    /// @notice Total yield realized from this strategy
    uint256 public totalYieldRealized;

    /// @notice Expected annual yield in basis points (e.g., 1200 = 12%)
    uint256 public expectedYield;

    /// @notice Last time yield was calculated
    uint256 public lastYieldTime;

    // ============ Constructor ============

    /**
     * @param _usdc USDC token address
     * @param _vault Vault address
     * @param _expectedYieldBps Expected annual yield in basis points
     */
    constructor(address _usdc, address _vault, uint256 _expectedYieldBps)
        Ownable(msg.sender)
    {
        require(_usdc != address(0), "Invalid USDC");
        require(_vault != address(0), "Invalid vault");
        require(_expectedYieldBps > 0 && _expectedYieldBps <= 5000, "Invalid yield");

        usdc = IERC20(_usdc);
        vault = _vault;
        expectedYield = _expectedYieldBps;
        lastYieldTime = block.timestamp;

        emit StrategyDeployed(address(this), "Infrastructure");
    }

    // ============ Strategy Functions ============

    /**
     * @notice Get strategy name
     * @return Name of strategy
     */
    function name() external pure returns (string memory) {
        return "Infrastructure";
    }

    /**
     * @notice Get expected annual yield in basis points
     * @return Yield percentage
     */
    function expectedYieldBps() external view returns (uint256) {
        return expectedYield;
    }

    /**
     * @notice Deploy USDC into infrastructure investment
     * @param amount USDC to deploy
     */
    function deploy(uint256 amount) external {
        require(msg.sender == vault, "Only vault");
        require(amount > 0, "Invalid amount");

        // Transfer USDC from vault to this contract
        usdc.safeTransferFrom(vault, address(this), amount);
        deployedAmount += amount;

        emit FundsDeployed(amount, block.timestamp);
    }

    /**
     * @notice Calculate and realize yield from infrastructure holdings
     * @return Yield amount in USDC
     */
    function realizeYield() external returns (uint256) {
        require(msg.sender == vault, "Only vault");
        require(deployedAmount > 0, "No deployed amount");

        // Calculate yield: deployed * expectedYield% * time elapsed / year
        uint256 timeElapsed = block.timestamp - lastYieldTime;
        uint256 yearInSeconds = 365 days;
        
        // yield = (deployedAmount * expectedYield * timeElapsed) / (10000 * yearInSeconds)
        uint256 yield = (deployedAmount * expectedYield * timeElapsed) / (10000 * yearInSeconds);

        if (yield > 0) {
            // Transfer yield to vault
            usdc.safeTransfer(vault, yield);
            totalYieldRealized += yield;
            emit YieldRealized(yield, block.timestamp);
        }

        lastYieldTime = block.timestamp;
        return yield;
    }

    /**
     * @notice Exit strategy and return all capital + any remaining yield
     * @return Total amount returned
     */
    function exit() external returns (uint256) {
        require(msg.sender == vault, "Only vault");
        require(deployedAmount > 0, "No deployed amount");

        // Store deployed amount before we exit
        uint256 principalAmount = deployedAmount;

        // Realize final yield first (this transfers yield to vault)
        uint256 finalYield = realizeYield();

        // Transfer principal back to vault
        usdc.safeTransfer(vault, principalAmount);

        // Reset deployed amount
        deployedAmount = 0;

        // Total returned = principal + final yield
        uint256 totalReturn = principalAmount + finalYield;
        emit StrategyExited(totalReturn, block.timestamp);

        return totalReturn;
    }
}