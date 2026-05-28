# Real World Arc - DeFi Smart Contracts & Flutter Dashboard

Real World Arc is a comprehensive DeFi protocol combining smart contracts for tokenized real-world assets with a production-ready Flutter mobile dashboard. The protocol enables efficient, permissionless access to sophisticated yield strategies on the Arc blockchain.

## Packages

This monorepo contains two integrated packages:

### 1. Smart Contracts (Foundry)
- **Location**: Root directory (`src/`, `test/`, `script/`)
- **Language**: Solidity
- **Framework**: Foundry
- **Purpose**: ERC4626 vault, strategy management, yield distribution

### 2. Flutter Dashboard (Production-Ready)
- **Location**: `frontend/` directory
- **Language**: Dart/Flutter
- **Purpose**: 4-page DeFi dashboard with real-time yield tracking

## Overview

Real World Arc is a decentralized finance (DeFi) protocol that pools retail USDC to fractionally invest in high-yield, institutional real-world assets (RWAs) on the Arc blockchain. The protocol leverages Arc's sub-second finality and near-zero fees to enable efficient, permissionless access to sophisticated yield strategies.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    MicroYieldVault (ERC4626)                │
│  - Manages USDC deposits and share minting                  │
│  - Tracks invested funds and accumulated yield              │
│  - Handles emergency controls and admin functions           │
└─────────────────────────────────────────────────────────────┘
                               ↓
         ┌─────────────────────────────────────┐
         │        StrategyManager              │
         │  - Manages multiple strategies      │
         │  - Allocates funds to investments   │
         │  - Harvests yield across portfolio  │
         └─────────────────────────────────────┘
              ↙              ↙              ↙
     ┌──────────────┐  ┌──────────────┐  ┌──────────────┐
     │ RealEstate   │  │Infrastructure│  │  [Future]    │
     │ Strategy     │  │ Strategy     │  │  Strategies  │
     │ (8% yield)   │  │ (12% yield)  │  │              │
     └──────────────┘  └──────────────┘  └──────────────┘

Optional:
┌─────────────────────────────────────┐
│     YieldDistributor                │
│  - Fair pro-rata yield distribution │
│  - Tracks unclaimed yield per user  │
└─────────────────────────────────────┘
```

## Contracts

### 1. **MicroYieldVault** (`MicroYieldVault.sol`)

The core vault contract implementing ERC4626 standard for tokenized vaults.

**Key Features:**
- **Deposit/Withdraw**: Users deposit USDC and receive fractional shares (`arYield`)
- **Share Value**: Shares represent pro-rata ownership of vault assets
- **Yield Tracking**: Accumulates yield from strategies with configurable management fee
- **Investment Locks**: Manager can mark USDC as "invested" (locked in strategies)
- **Emergency Controls**: Pause and emergency withdraw functions for security

**State Variables:**
```solidity
address public manager;              // Address authorized to manage investments
uint256 public accumulatedYield;     // Yield awaiting distribution
uint256 public investedAmount;       // USDC locked in strategies
uint256 public managementFeeBps;     // Fee in basis points (100 = 1%)
bool public paused;                  // Emergency pause flag
```

**Key Functions:**
```solidity
deposit(uint256 assets, address receiver) → uint256 shares
redeem(uint256 shares, address receiver, address owner) → uint256 assets
addYield(uint256 amount)             // Add realized yield to vault
investFunds(uint256 amount)          // Lock USDC as invested
withdrawInvestment(uint256 amount)   // Unlock USDC from investment
distributeYield()                    // Distribute accumulated yield to shares
```

### 2. **IStrategy** (`IStrategy.sol`)

Interface defining the standard for investment strategies.

**Key Functions:**
```solidity
deploy(uint256 amount)               // Deploy USDC to strategy
realizeYield() → uint256             // Calculate and harvest yield
exit() → uint256                     // Exit strategy and return capital
```

### 3. **RealEstateStrategy** (`RealEstateStrategy.sol`)

Concrete implementation for real estate investments.

**Configuration:**
- **Expected Yield**: 8% per annum
- **Calculation**: `yield = (deployed * 0.08 * timeElapsed) / (1 year)`

**Features:**
- Tracks deployed amount
- Calculates time-weighted yield
- Returns both principal and accrued yield on exit

### 4. **InfrastructureStrategy** (`InfrastructureStrategy.sol`)

Concrete implementation for infrastructure investments.

**Configuration:**
- **Expected Yield**: 12% per annum
- **Calculation**: `yield = (deployed * 0.12 * timeElapsed) / (1 year)`

**Features:**
- Higher yield than real estate
- Time-based yield accrual
- Supports partial yield harvests

### 5. **StrategyManager** (`StrategyManager.sol`)

Orchestrates fund allocation across multiple strategies.

**Key Responsibilities:**
- Register and remove investment strategies
- Allocate USDC from vault to strategies
- Harvest yield from multiple strategies simultaneously
- Exit strategies and return capital to vault

**Key Functions:**
```solidity
registerStrategy(address strategy)           // Register new strategy
allocateToStrategy(address strategy, uint256 amount)
harvestAllYield() → uint256                 // Harvest from all strategies
harvestYield(address strategy) → uint256    // Harvest from one strategy
exitStrategy(address strategy) → uint256    // Exit and return capital
getTotalYieldRealized() → uint256           // Total yield across all strategies
```

### 6. **YieldDistributor** (`YieldDistributor.sol`)

Handles fair pro-rata distribution of yield to shareholders.

**Features:**
- Cumulative yield tracking per share
- User-specific unclaimed yield tracking
- Claim mechanism for users to withdraw yields

**Key Functions:**
```solidity
distributeYield(uint256 totalYield)  // Distribute pro-rata to all shares
claimYield() → uint256               // User claims their accrued yield
getPendingYield(address user) → uint256
```

### 7. **MockUSDC** (`MockUSDC.sol`)

Test USDC implementation with 6 decimals.

**Used For:**
- Local development and testing
- Testnet deployments
- Can be replaced with actual USDC on mainnet/Arc

## Usage

### Setup & Build

```bash
# Install dependencies
forge install

# Build contracts
forge build

# Run tests
forge test

# Run specific test
forge test --match-contract MicroYieldVaultTest

# Generate gas report
forge snapshot
```

### Deployment

```bash
# Deploy on local Anvil
anvil

# In another terminal
forge script script/Deploy.s.sol:Deploy --rpc-url http://localhost:8545 --broadcast

# Deploy on Arc testnet
forge script script/Deploy.s.sol:Deploy \
  --rpc-url https://testnet-rpc.arc.io \
  --private-key <YOUR_PRIVATE_KEY> \
  --broadcast
```

When deploying to Arc Testnet with a real stablecoin, set `USDC_ADDRESS` to the Arc testnet USDC ERC-20 wrapper:

```bash
export USDC_ADDRESS=0x3600000000000000000000000000000000000000
```

### Workflow

**1. User Deposits USDC**
```solidity
usdc.approve(vault, 1000e6);
vault.deposit(1000e6, userAddress);
// User receives arYield shares
```

**2. Manager Allocates to Strategies**
```solidity
usdc.approve(strategyManager, 500e6);
strategyManager.allocateToStrategy(realEstateStrategy, 500e6);
// 500 USDC locked in Real Estate strategy at 8% yield
```

**3. Yield Generation (Time-based)**
```solidity
// After 30 days, strategy has generated yield
uint256 yield = strategyManager.harvestYield(realEstateStrategy);
// Yield transferred back to vault, accumulatedYield increases
```

**4. Yield Distribution**
```solidity
vault.distributeYield();
// User share value increases proportionally
```

**5. User Withdraws**
```solidity
vault.redeem(shares, userAddress, userAddress);
// Receives USDC including share of yield
```

## Security Features

### Access Control
- **Manager**: Authorized to invest funds and manage strategies
- **Owner**: Can update manager, set fees, pause vault
- **Users**: Can only deposit/withdraw and claim yields

### Emergency Controls
- **Pause Function**: Blocks deposits/withdrawals in emergency
- **Emergency Withdraw**: Owner can retrieve all funds if paused
- **Fee Cap**: Management fee capped at 10% maximum

### Yield Protection
- Yield calculations use time-weighted approach
- Management fees deducted before distribution
- Principal always separated from yield accounting

## Testing

**Test Files:**
- `test/MicroYieldVault.t.sol` - 20+ tests for vault operations
- `test/Strategy.t.sol` - 15+ tests for strategy management

**Coverage:**
- ✅ Deposits and withdrawals
- ✅ Yield generation and distribution
- ✅ Strategy allocation and harvesting
- ✅ Emergency functions
- ✅ Access control
- ✅ Edge cases and error conditions

**Run Tests:**
```bash
forge test -vv                    # Verbose output
forge test --match Strategy       # Run strategy tests only
```

## Configuration

### Adjust Strategy Yields

```solidity
// In Deploy.s.sol or via setExpectedYield()
uint256 REAL_ESTATE_YIELD = 800;        // 8%
uint256 INFRASTRUCTURE_YIELD = 1200;    // 12%
```

### Adjust Management Fee

```solidity
// Default 1% (100 bps), max 10%
vault.setManagementFee(150);  // Set to 1.5%
```

### Add New Strategies

```solidity
// Create new strategy contract implementing IStrategy
// Register with StrategyManager
strategyManager.registerStrategy(newStrategy);
```

## Gas Optimization

- ERC4626 standard reduces gas vs custom vault implementations
- Strategy manager batches operations where possible
- Yield calculations use integer math (no decimals)
- Minimal storage reads in hot paths

## Future Enhancements

- [ ] Governance token (ARC) for decentralized management
- [ ] Automated yield harvesting via keepers
- [ ] Cross-strategy rebalancing
- [ ] Insurance pool for downside protection
- [ ] Staking for yield boosters
- [ ] Advanced yield strategies (bonds, commodities, private equity)

## Foundry Reference

**Foundry Documentation**: https://book.getfoundry.sh/

**Common Commands:**
```bash
forge build              # Compile
forge test               # Run tests
forge test -vv          # Verbose
forge fmt               # Format code
forge snapshot          # Gas snapshots
cast <subcommand>       # Interact with contracts
```

## License

MIT