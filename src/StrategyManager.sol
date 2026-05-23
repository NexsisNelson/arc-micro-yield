// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title StrategyManager
 * @notice Manages multiple investment strategies and coordinates fund deployment
 * @dev Allows vault to deploy funds across different RWA strategies
 */

import {IStrategy} from "./IStrategy.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract StrategyManager is Ownable {
    using SafeERC20 for IERC20;

    // ============ State Variables ============

    /// @notice USDC token
    IERC20 public usdc;

    /// @notice Vault address
    address public vault;

    /// @notice List of active strategies
    IStrategy[] public strategies;

    /// @notice Mapping of strategy address to index (for quick lookup)
    mapping(address => uint256) public strategyIndex;

    /// @notice Whether a strategy is active
    mapping(address => bool) public isActiveStrategy;

    /// @notice Total amount allocated to strategies
    uint256 public totalAllocated;

    // ============ Events ============

    /// @notice Emitted when new strategy is registered
    event StrategyRegistered(address indexed strategy, string name);

    /// @notice Emitted when strategy is removed
    event StrategyRemoved(address indexed strategy);

    /// @notice Emitted when funds are allocated to strategy
    event FundsAllocated(address indexed strategy, uint256 amount);

    /// @notice Emitted when yield is harvested from strategy
    event YieldHarvested(address indexed strategy, uint256 amount);

    // ============ Modifiers ============

    /// @notice Restricts to vault only
    modifier onlyVault() {
        require(msg.sender == vault, "Only vault");
        _;
    }

    /// @notice Restricts to owner or vault
    modifier onlyVaultOrOwner() {
        require(msg.sender == vault || msg.sender == owner(), "Not authorized");
        _;
    }

    // ============ Constructor ============

    /**
     * @param _usdc USDC token address
     * @param _vault Vault address
     */
    constructor(address _usdc, address _vault) Ownable(msg.sender) {
        require(_usdc != address(0), "Invalid USDC");
        require(_vault != address(0), "Invalid vault");

        usdc = IERC20(_usdc);
        vault = _vault;
    }

    // ============ Strategy Management ============

    /**
     * @notice Register a new investment strategy
     * @param _strategy Strategy contract address
     */
    function registerStrategy(address _strategy) external onlyOwner {
        require(_strategy != address(0), "Invalid strategy");
        require(!isActiveStrategy[_strategy], "Already registered");

        strategyIndex[_strategy] = strategies.length;
        strategies.push(IStrategy(_strategy));
        isActiveStrategy[_strategy] = true;

        emit StrategyRegistered(_strategy, IStrategy(_strategy).name());
    }

    /**
     * @notice Remove a strategy from active list
     * @param _strategy Strategy address to remove
     */
    function removeStrategy(address _strategy) external onlyOwner {
        require(isActiveStrategy[_strategy], "Not registered");

        uint256 index = strategyIndex[_strategy];
        IStrategy lastStrategy = strategies[strategies.length - 1];

        // Move last strategy to removed position
        strategies[index] = lastStrategy;
        strategyIndex[address(lastStrategy)] = index;

        // Remove last element
        strategies.pop();
        isActiveStrategy[_strategy] = false;

        emit StrategyRemoved(_strategy);
    }

    /**
     * @notice Get number of active strategies
     * @return Count of strategies
     */
    function strategyCount() external view returns (uint256) {
        return strategies.length;
    }

    /**
     * @notice Get all active strategies
     * @return Array of strategy addresses
     */
    function getStrategies() external view returns (IStrategy[] memory) {
        return strategies;
    }

    // ============ Allocation Functions ============

    /**
     * @notice Allocate USDC to a specific strategy
     * @param _strategy Strategy address
     * @param _amount USDC amount to allocate
     */
    function allocateToStrategy(address _strategy, uint256 _amount)
        external
        onlyVaultOrOwner
    {
        require(isActiveStrategy[_strategy], "Strategy not active");
        require(_amount > 0, "Invalid amount");
        require(usdc.balanceOf(vault) >= _amount, "Insufficient balance");

        // Transfer from vault to this contract
        usdc.safeTransferFrom(vault, address(this), _amount);

        // Approve strategy
        usdc.approve(_strategy, _amount);

        // Deploy to strategy
        IStrategy(_strategy).deploy(_amount);

        totalAllocated += _amount;
        emit FundsAllocated(_strategy, _amount);
    }

    /**
     * @notice Harvest yield from all active strategies
     * @return Total yield harvested
     */
    function harvestAllYield() external onlyVaultOrOwner returns (uint256) {
        uint256 totalYield = 0;

        for (uint256 i = 0; i < strategies.length; i++) {
            uint256 yield = harvestYield(address(strategies[i]));
            totalYield += yield;
        }

        return totalYield;
    }

    /**
     * @notice Harvest yield from specific strategy
     * @param _strategy Strategy address
     * @return Yield amount in USDC
     */
    function harvestYield(address _strategy)
        public
        onlyVaultOrOwner
        returns (uint256)
    {
        require(isActiveStrategy[_strategy], "Strategy not active");

        IStrategy strategy = IStrategy(_strategy);
        uint256 yield = strategy.realizeYield();

        if (yield > 0) {
            // Transfer yield back to vault
            usdc.safeTransferFrom(_strategy, vault, yield);
            emit YieldHarvested(_strategy, yield);
        }

        return yield;
    }

    /**
     * @notice Exit a strategy and return all capital
     * @param _strategy Strategy address to exit
     * @return Amount returned
     */
    function exitStrategy(address _strategy)
        external
        onlyVaultOrOwner
        returns (uint256)
    {
        require(isActiveStrategy[_strategy], "Strategy not active");

        IStrategy strategy = IStrategy(_strategy);
        
        // Track deployed amount before exit (since exit sets it to 0)
        uint256 deployedBefore = strategy.deployedAmount();

        // Exit the strategy (this transfers funds and zeros out deployedAmount)
        uint256 returned = strategy.exit();

        // Update total allocated
        totalAllocated -= deployedBefore;

        return returned;
    }

    /**
     * @notice Get total yield realized across all strategies
     * @return Total cumulative yield
     */
    function getTotalYieldRealized() external view returns (uint256) {
        uint256 total = 0;

        for (uint256 i = 0; i < strategies.length; i++) {
            total += strategies[i].totalYieldRealized();
        }

        return total;
    }
}