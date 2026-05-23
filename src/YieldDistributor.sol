// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MicroYieldYieldDistributor
 * @notice Handles fair yield distribution to vault shareholders
 * @dev Calculates pro-rata distribution based on share ownership and time held
 */

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

interface IVault {
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
}

contract YieldDistributor is Ownable {
    using SafeERC20 for IERC20;

    // ============ State Variables ============

    /// @notice Reference to the vault
    IVault public vault;

    /// @notice USDC token
    IERC20 public usdc;

    /// @notice Cumulative yield per share (scaled by 1e18)
    uint256 public cumulativeYieldPerShare;

    /// @notice Last yield per share claimed by user
    mapping(address => uint256) public lastClaimedYieldPerShare;

    /// @notice Unclaimed yield for each user
    mapping(address => uint256) public unclaimedYield;

    /// @notice Total yield distributed
    uint256 public totalYieldDistributed;

    // ============ Events ============

    /// @notice Emitted when yield is distributed
    event YieldDistributed(uint256 totalYield, uint256 newYieldPerShare);

    /// @notice Emitted when user claims yield
    event YieldClaimed(address indexed user, uint256 amount);

    // ============ Constructor ============

    /**
     * @param _vault Vault address
     * @param _usdc USDC token address
     */
    constructor(address _vault, address _usdc) Ownable(msg.sender) {
        require(_vault != address(0), "Invalid vault");
        require(_usdc != address(0), "Invalid USDC");

        vault = IVault(_vault);
        usdc = IERC20(_usdc);
    }

    // ============ Yield Distribution ============

    /**
     * @notice Distribute yield pro-rata to all shareholders
     * @param _totalYield Total USDC yield to distribute
     */
    function distributeYield(uint256 _totalYield) external onlyOwner {
        require(_totalYield > 0, "No yield to distribute");

        uint256 vaultSupply = vault.totalSupply();
        require(vaultSupply > 0, "No shares outstanding");

        // Calculate yield per share: (yield * 1e18) / totalShares
        uint256 yieldPerShare = (_totalYield * 1e18) / vaultSupply;

        // Update cumulative yield
        cumulativeYieldPerShare += yieldPerShare;
        totalYieldDistributed += _totalYield;

        emit YieldDistributed(_totalYield, cumulativeYieldPerShare);
    }

    /**
     * @notice Update unclaimed yield for a user
     * @param user User address
     */
    function updateUserYield(address user) public {
        uint256 userShares = vault.balanceOf(user);
        uint256 yieldDifference = cumulativeYieldPerShare - lastClaimedYieldPerShare[user];

        if (yieldDifference > 0) {
            // Calculate user's proportional yield
            uint256 userYield = (userShares * yieldDifference) / 1e18;
            unclaimedYield[user] += userYield;
            lastClaimedYieldPerShare[user] = cumulativeYieldPerShare;
        }
    }

    /**
     * @notice Get pending yield for a user
     * @param user User address
     * @return Pending yield amount in USDC
     */
    function getPendingYield(address user) external view returns (uint256) {
        uint256 userShares = vault.balanceOf(user);
        uint256 yieldDifference = cumulativeYieldPerShare - lastClaimedYieldPerShare[user];
        uint256 newYield = (userShares * yieldDifference) / 1e18;

        return unclaimedYield[user] + newYield;
    }

    /**
     * @notice Claim accrued yield
     * @return Amount claimed
     */
    function claimYield() external returns (uint256) {
        address user = msg.sender;

        // Update pending yield
        updateUserYield(user);

        uint256 claimAmount = unclaimedYield[user];
        require(claimAmount > 0, "No yield to claim");

        // Reset unclaimed
        unclaimedYield[user] = 0;

        // Transfer USDC to user
        usdc.safeTransfer(user, claimAmount);

        emit YieldClaimed(user, claimAmount);
        return claimAmount;
    }

    /**
     * @notice Get total yield per share (for accounting)
     * @return Cumulative yield per share scaled by 1e18
     */
    function getTotalYieldPerShare() external view returns (uint256) {
        return cumulativeYieldPerShare;
    }
}