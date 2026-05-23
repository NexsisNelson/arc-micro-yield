// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IStrategy
 * @notice Interface for investment strategies
 * @dev Defines the standard interface for different RWA investment types
 */

interface IStrategy {
    // ============ Events ============

    event StrategyDeployed(address indexed strategy, string name);
    event FundsDeployed(uint256 amount, uint256 timestamp);
    event YieldRealized(uint256 amount, uint256 timestamp);
    event StrategyExited(uint256 returnAmount, uint256 timestamp);

    // ============ Required Functions ============

    /**
     * @notice Get strategy name
     * @return Name of the strategy
     */
    function name() external view returns (string memory);

    /**
     * @notice Get expected annual yield percentage
     * @return Yield percentage (e.g., 800 = 8%)
     */
    function expectedYieldBps() external view returns (uint256);

    /**
     * @notice Get amount currently deployed in this strategy
     * @return Amount of USDC deployed
     */
    function deployedAmount() external view returns (uint256);

    /**
     * @notice Get total yield realized to date
     * @return Cumulative yield in USDC
     */
    function totalYieldRealized() external view returns (uint256);

    /**
     * @notice Deploy funds into the strategy
     * @param amount USDC amount to deploy
     */
    function deploy(uint256 amount) external;

    /**
     * @notice Realize and withdraw yield from strategy
     * @return Yield amount realized
     */
    function realizeYield() external returns (uint256);

    /**
     * @notice Exit the strategy and return all capital
     * @return Amount returned (principal + any accrued yield)
     */
    function exit() external returns (uint256);
}