// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MicroYieldVault
 * @notice ERC4626 vault for pooling USDC to invest in institutional real-world assets
 * @dev Uses strategy pattern for flexible investment management
 */

import {ERC4626} from "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract MicroYieldVault is ERC4626, Ownable {
    using SafeERC20 for IERC20;

    // ============ State Variables ============

    /// @notice Accumulated yield that will be distributed to shareholders
    uint256 public accumulatedYield;

    /// @notice Total USDC invested in strategies (locked funds)
    uint256 public investedAmount;

    /// @notice Timestamp of last yield distribution
    uint256 public lastYieldDistribution;

    /// @notice Manager address authorized to execute investments
    address public manager;

    /// @notice Fee percentage taken by protocol (in basis points, e.g., 100 = 1%)
    uint256 public managementFeeBps = 100;

    /// @notice Emergency pause flag
    bool public paused;

    // ============ Events ============

    /// @notice Emitted when yield is added to the vault
    event YieldAdded(uint256 indexed amount, uint256 timestamp);

    /// @notice Emitted when funds are invested
    event FundsInvested(uint256 indexed amount, uint256 timestamp);

    /// @notice Emitted when funds are withdrawn from investment
    event FundsWithdrawn(uint256 indexed amount, uint256 timestamp);

    /// @notice Emitted when manager is updated
    event ManagerUpdated(address indexed newManager, uint256 timestamp);

    /// @notice Emitted when vault is paused/unpaused
    event PauseToggled(bool indexed isPaused, uint256 timestamp);

    // ============ Modifiers ============

    /// @notice Prevents operations when vault is paused
    modifier whenNotPaused() {
        require(!paused, "Vault is paused");
        _;
    }

    /// @notice Restricts function to manager only
    modifier onlyManager() {
        require(msg.sender == manager || msg.sender == owner(), "Not authorized");
        _;
    }

    // ============ Constructor ============

    /**
     * @param _usdc Address of USDC token
     * @param _name Share token name
     * @param _symbol Share token symbol
     */
    constructor(IERC20 _usdc, string memory _name, string memory _symbol) 
        ERC20(_name, _symbol)
        ERC4626(_usdc) 
        Ownable(msg.sender)
    {
        manager = msg.sender;
        lastYieldDistribution = block.timestamp;
    }

    // ============ Core Vault Functions ============

    /**
     * @notice Returns total assets in the vault (cash + invested + accumulated yield)
     * @return Total value of assets under management in USDC
     */
    function totalAssets() public view override returns (uint256) {
        return IERC20(asset()).balanceOf(address(this)) + investedAmount + accumulatedYield;
    }

    /**
     * @notice Deposit USDC to the vault and receive fractional shares
     * @param assets Amount of USDC to deposit
     * @param receiver Address to receive shares
     * @return shares Amount of vault shares minted
     */
    function deposit(uint256 assets, address receiver)
        public
        override
        whenNotPaused
        returns (uint256 shares)
    {
        return super.deposit(assets, receiver);
    }

    /**
     * @notice Mint exact amount of shares by depositing USDC
     * @param shares Amount of shares to mint
     * @param receiver Address to receive shares
     * @return assets Amount of USDC required
     */
    function mint(uint256 shares, address receiver)
        public
        override
        whenNotPaused
        returns (uint256 assets)
    {
        return super.mint(shares, receiver);
    }

    /**
     * @notice Redeem shares for USDC (may be limited if funds are invested)
     * @param shares Amount of shares to redeem
     * @param receiver Address to receive USDC
     * @param owner Address of share owner
     * @return assets Amount of USDC returned
     */
    function redeem(uint256 shares, address receiver, address owner)
        public
        override
        whenNotPaused
        returns (uint256 assets)
    {
        return super.redeem(shares, receiver, owner);
    }

    // ============ Investment Management ============

    /**
     * @notice Lock USDC for investment (moves from vault to invested state)
     * @param amount Amount of USDC to invest
     */
    function investFunds(uint256 amount) external onlyManager whenNotPaused {
        require(amount > 0, "Invalid amount");
        require(IERC20(asset()).balanceOf(address(this)) >= amount, "Insufficient balance");
        
        investedAmount += amount;
        emit FundsInvested(amount, block.timestamp);
    }

    /**
     * @notice Unlock USDC from investment (returns to vault liquidity)
     * @param amount Amount of USDC to withdraw
     */
    function withdrawInvestment(uint256 amount) external onlyManager {
        require(amount > 0, "Invalid amount");
        require(investedAmount >= amount, "Insufficient invested amount");
        
        investedAmount -= amount;
        emit FundsWithdrawn(amount, block.timestamp);
    }

    // ============ Yield Management ============

    /**
     * @notice Add yield to the vault (called when real-world asset yields are received)
     * @param _amount Amount of yield in USDC
     */
    function addYield(uint256 _amount) external onlyManager {
        require(_amount > 0, "Yield must be positive");
        
        // Transfer yield from manager to vault
        IERC20(asset()).safeTransferFrom(msg.sender, address(this), _amount);
        
        // Calculate management fee
        uint256 fee = (_amount * managementFeeBps) / 10000;
        
        // Accumulated yield is after management fee
        accumulatedYield += (_amount - fee);
        
        emit YieldAdded(_amount - fee, block.timestamp);
    }

    /**
     * @notice Distribute accumulated yield to shareholders (increases their share value)
     */
    function distributeYield() external onlyManager {
        require(accumulatedYield > 0, "No yield to distribute");
        
        // Yield is already in the vault balance, so just update accounting
        accumulatedYield = 0;
        lastYieldDistribution = block.timestamp;
    }

    /**
     * @notice Get projected yield per share based on accumulated yield
     * @return Yield amount per share token
     */
    function yieldPerShare() external view returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return 0;
        return (accumulatedYield * 1e18) / supply;
    }

    // ============ Admin Functions ============

    /**
     * @notice Update the manager address
     * @param _newManager New manager address
     */
    function setManager(address _newManager) external onlyOwner {
        require(_newManager != address(0), "Invalid address");
        manager = _newManager;
        emit ManagerUpdated(_newManager, block.timestamp);
    }

    /**
     * @notice Update management fee percentage
     * @param _feeBps Fee in basis points (100 = 1%)
     */
    function setManagementFee(uint256 _feeBps) external onlyOwner {
        require(_feeBps <= 1000, "Fee too high"); // Max 10%
        managementFeeBps = _feeBps;
    }

    /**
     * @notice Emergency pause/unpause vault (prevents deposits/withdrawals)
     * @param _paused Whether to pause or unpause
     */
    function setPause(bool _paused) external onlyOwner {
        paused = _paused;
        emit PauseToggled(_paused, block.timestamp);
    }

    /**
     * @notice Emergency withdraw all USDC (only if vault is paused)
     * @param recipient Address to receive USDC
     */
    function emergencyWithdraw(address recipient) external onlyOwner {
        require(paused, "Only when paused");
        require(recipient != address(0), "Invalid recipient");
        
        uint256 balance = IERC20(asset()).balanceOf(address(this));
        IERC20(asset()).safeTransfer(recipient, balance);
    }
}