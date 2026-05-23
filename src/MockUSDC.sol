// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MockUSDC
 * @notice Mock USDC token for testing and development
 * @dev Mimics standard ERC20 behavior with 6 decimals like real USDC
 */

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockUSDC is ERC20 {
    // ============ Constructor ============

    /**
     * @notice Initialize MockUSDC with USDC-like decimals
     */
    constructor() ERC20("USD Coin", "USDC") {
        // Mint initial supply to deployer for testing
        _mint(msg.sender, 1_000_000 * 10 ** 6); // 1M USDC
    }

    // ============ Override Functions ============

    /**
     * @notice Return 6 decimals like real USDC
     * @return Number of decimals
     */
    function decimals() public pure override returns (uint8) {
        return 6;
    }

    // ============ Testing Utilities ============

    /**
     * @notice Mint tokens for testing
     * @param to Recipient address
     * @param amount Amount to mint
     */
    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }

    /**
     * @notice Burn tokens (testing utility)
     * @param amount Amount to burn
     */
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
}