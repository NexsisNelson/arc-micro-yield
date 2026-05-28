# Real World Arc - Final Setup & Deployment Guide

## 🎯 Production Status: READY FOR TESTNET

The Flutter app is now fully integrated with Arc blockchain and ready to deploy.

## 📋 Pre-Deployment Checklist

### 1. Smart Contract Deployment

```bash
cd C:\Users\HP\Documents\arc-micro-yield

# Deploy contracts to Arc testnet
forge script script/Deploy.s.sol --rpc-url https://rpc.testnet.arc.network --broadcast -vvv
```

**Expected Output:**
```
========== Arc Micro-Yield Protocol Deployment ==========
Contract Addresses:
  MockUSDC:               0x...
  MicroYieldVault:        0x...
  RealEstateStrategy:     0x...
  InfrastructureStrategy: 0x...
  StrategyManager:        0x...
  YieldDistributor:       0x...
```

**Copy the vault address (MicroYieldVault)** - you'll need it next.

### 2. Update Flutter App Configuration

Edit `frontend/lib/main.dart` line 19:

**BEFORE:**
```dart
const String vaultAddress = '0x...';
```

**AFTER:**
```dart
const String vaultAddress = '0x[COPY_VAULT_ADDRESS_FROM_DEPLOYMENT]';
```

### 3. Verify Dependencies

```bash
cd frontend
flutter pub get
```

### 4. Test on Arc Testnet

**Option A: Physical Device**
```bash
flutter run -d [device_id]
```

**Option B: Emulator/Simulator**
```bash
flutter run
```

### 5. Onboarding Flow

1. **App starts** → Onboarding page with wallet options
2. **Import Private Key** → Paste Arc testnet private key
3. **Connect** → App validates key and initializes dashboard
4. **Dashboard loads** → Shows real vault balance from RPC
5. **Live updates** → Balance updates every 15 seconds, yield ticks every 1 second

## 🔑 Testing with Testnet Wallet

Use one of these test keys (generated on Arc testnet):
```
# Example format: 0x[64_hex_characters]
# Get test USDC from Arc testnet faucet
```

## 📊 What Real Data Shows

Once vault is deployed and app connects:

✅ **Total Balance**: User's USDC value in vault (fetched from chain)
✅ **Global TVL**: Total assets in vault (sum of all deposits)
✅ **Pool APY**: Weighted average of strategy yields
✅ **Live Yield**: Smooth animation based on real compound formula
✅ **Transactions**: Records of actual on-chain deposits/withdrawals
✅ **Asset Allocations**: Real Estate 50% + Infrastructure 50%

## 🧪 Live Testing Scenarios

### Scenario 1: First Deposit
1. Dashboard shows 0 USDC (no deposits yet)
2. Navigate to Transaction page
3. Enter USDC amount → See share conversion
4. Confirm deposit
5. Expect: Balance increases, transaction recorded, TVL increases

### Scenario 2: Real-Time Balance Update
1. Make deposit on app
2. Wait 15 seconds
3. Balance refreshes from RPC
4. Yield ticker continues incrementing every 1 second

### Scenario 3: Multiple Wallets
1. Disconnect wallet (logout)
2. Connect different testnet wallet
3. Dashboard shows their balance, not first wallet's
4. Verify isolation

## 🚨 Common Issues & Solutions

### Issue: "Invalid RPC URL"
- Check internet connection
- Verify Arc RPC is online: `curl https://rpc.testnet.arc.network`
- If RPC is down, deploy to local Anvil instead

### Issue: "Insufficient USDC balance"
- Deposit occurred before getting test USDC
- Request USDC from Arc faucet
- Check balance: `cast balance --rpc-url https://rpc.testnet.arc.network [address]`

### Issue: "Invalid private key format"
- Must be 64 hex characters (no '0x' prefix needed)
- Example: `a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6`

### Issue: "Yield ticker not updating"
- Check app logs for errors
- Verify APY in state is > 0
- If APY is 0, manually set in `AppStateService._productionAllocations`

## 🔍 Verification Steps

### 1. Contract Deployment Verification
```bash
# View deployed contract on Arcscan (once available)
https://arcscan.io/address/[vault_address]

# Or verify locally:
cast call [vault_address] "totalAssets()" --rpc-url https://rpc.testnet.arc.network
```

### 2. Wallet Connection Verification
- App displays short wallet address (0x1234...5678)
- Address matches your imported private key

### 3. Balance Fetching Verification
- Dashboard balance > 0 after deposit
- Decimal values shown correctly (6 decimals for USDC)

### 4. Real-Time Updates Verification
- Yield ticker changes every ~1 second
- Balance updates every ~15 seconds
- No errors in Flutter logs

## 📦 Deployment Files

Created:
- ✅ `lib/services/vault_service.dart` - Smart contract calls
- ✅ `lib/services/wallet_manager.dart` - Wallet authentication
- ✅ `PRODUCTION_READY.md` - Complete reference guide
- ✅ `MIGRATION_COMPLETE.md` - Migration summary

Modified:
- ✅ `lib/main.dart` - Wallet UI + initialization
- ✅ `lib/services/app_state_service.dart` - Real RPC integration
- ✅ `lib/pages.dart` - Data binding updates

## 📱 Build Commands

### Development Build
```bash
cd frontend
flutter build apk --debug  # Android
flutter build ios --debug   # iOS
```

### Release Build
```bash
cd frontend
flutter build apk --release  # Android
flutter build ipa --release  # iOS
```

## 🔐 Security Notes for Production

Before mainnet deployment:
1. **Never** commit private keys to repository
2. Use environment variables for contract addresses
3. Implement rate limiting on RPC calls
4. Add request signing to prevent replay attacks
5. Audit all contract interactions
6. Implement proper error recovery

## 📞 Support Information

### If RPC fails:
- Check Arc network status
- Fallback to local Anvil: `anvil --fork-url https://rpc.testnet.arc.network`
- Update RPC URL in `lib/main.dart` if needed

### If contract call fails:
- Verify contract exists at deployed address
- Check contract ABI matches in `vault_service.dart`
- Ensure user has sufficient gas (native Arc token)

### If wallet connection fails:
- Validate private key format (64 hex chars)
- Check if address has been used on Arc before
- Try using different testnet wallet

## ✅ Deployment Checklist

- [ ] Smart contracts deployed to Arc testnet
- [ ] Vault address copied to `lib/main.dart`
- [ ] `flutter pub get` completed
- [ ] No compilation errors
- [ ] App starts without crashes
- [ ] Wallet import works
- [ ] Dashboard shows real balance
- [ ] Deposit/withdraw functions execute
- [ ] Transactions record on-chain
- [ ] Ready for production

---

**Next Command:** Deploy contracts, update vault address, then `flutter run`
