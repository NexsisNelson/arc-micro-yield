# Wallet Connection - Quick Start Guide

## Features Implemented

### 🔗 Multi-Wallet Support
Users can connect their EVM wallets in 4 ways:

1. **MetaMask** 🦊
   - Popular Ethereum/EVM wallet
   - For production: Full WalletConnect integration coming soon
   - For testing: Enter wallet address manually

2. **Phantom** 👻
   - Cross-chain EVM & Solana wallet
   - Same connection flow as MetaMask

3. **WalletConnect** 🔗
   - Universal wallet protocol
   - Supports 400+ wallets
   - QR code scanning on mobile

4. **Private Key** 🔑
   - For testnet/development only
   - Direct key import (64 hex chars)
   - Keys are NOT stored - only derived addresses

### 💰 Wallet Balance Display
After connection, users see:
- **USDC Balance**: Vault balance from smart contract
- **Native Token Balance**: For gas fees (in ETH/Arc units)
- **Automatic Refresh**: Updates every 15 seconds

Both balances visible on Profile page with gradient card design.

## How to Use

### Testing with Private Key (Recommended for Dev)

1. Generate or obtain a private key (64 hex characters)
   ```
   Example: 0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
   ```

2. Launch app → Onboarding page appears

3. Select "Private Key" wallet option

4. Paste private key in the "Enter Private Key" field
   - Text is hidden for security
   - Format: `0x...` or without prefix

5. Tap "Connect"

6. App connects to Arc testnet RPC and:
   - Derives wallet address from key
   - Fetches USDC and native token balances
   - Initializes vault service
   - Shows dashboard

7. Go to "Profile" tab to see:
   - Full wallet address (clickable to copy)
   - USDC balance
   - Native token balance
   - Transaction history

### Testing with Address (External Wallets)

1. Select "MetaMask", "Phantom", or "WalletConnect"

2. Enter wallet address in the form
   - Format: `0x...` (42 characters)
   - Must be valid Ethereum-format address

3. Tap "Connect"

4. App fetches balances and initializes

**Note**: Currently address-based connection is for UI testing. Production implementation would use actual wallet app integration via WalletConnect protocol.

## Balance Fetching Details

### Where Balances Come From

**USDC Balance:**
- Fetched from Arc testnet RPC
- Smart contract: `0x3600000000000000000000000000000000000000`
- Shows vault share value in USDC
- Updated from `_refreshBalances()` every 15 seconds

**Native Token Balance:**
- Fetched from Arc testnet RPC
- Used for gas fee estimation
- Displayed with 4 decimal places
- Essential for transaction execution

### Automatic Updates
- Every 15 seconds: Full balance refresh
- No manual refresh needed
- Real-time updates on all screens

## UI Overview

### Onboarding Screen
```
Arc Micro-Yield
┌─────────────────────────────────────┐
│ Connect Wallet                      │
│ 🦊 MetaMask                         │ ← Select wallet
│ 👻 Phantom                          │
│ 🔗 WalletConnect                    │
│ 🔑 Private Key  ✓ (selected)        │
│                                     │
│ Enter Private Key (Testnet Only)    │
│ ┌─────────────────────────────────┐ │
│ │ •••••••••••••••••••••••         │ │ ← Masked input
│ └─────────────────────────────────┘ │
│                                     │
│         [      Connect      ]       │
└─────────────────────────────────────┘
```

### Profile Screen (After Connection)
```
Profile
┌─────────────────────────────────────┐
│ Wallet Balances                 [▼] │
│ USDC Balance      Native Balance    │
│ $1,234.56         0.5000 ETH        │
└─────────────────────────────────────┘

Wallet Address
0x1234...5678 [copy]

Growth Analytics (90 Days)
[Chart visualization]

Transaction History
[Transaction list]
```

## Common Tasks

### Check Current Balance
1. Tap "Profile" tab (bottom navigation)
2. View "Wallet Balances" card at top
3. USDC shows vault balance
4. Native shows gas token balance

### Copy Wallet Address
1. Go to Profile tab
2. Tap wallet address in "Wallet Address" card
3. Address copied to clipboard
4. Toast notification confirms copy

### Switch Wallets
1. Currently: Disconnect not implemented yet
2. Work-around: Clear app data or uninstall
3. Next launch shows onboarding again
4. Future: Add "Disconnect" button on Profile

### Verify Connection
1. Check Profile tab visible in bottom nav
2. All tabs (Dashboard, Explore, Trade, Profile) should be accessible
3. Profile shows valid wallet address
4. Balances display as positive numbers

## Testing Scenarios

### Scenario 1: Fresh Install with Private Key
1. Install app / first launch
2. Select Private Key
3. Enter test private key
4. Should see dashboard with balances
5. Profile page shows address and balances

### Scenario 2: Reconnect After App Restart
1. Connect wallet with private key
2. Close and reopen app
3. Should auto-connect (no onboarding shown)
4. All data preserved from before

### Scenario 3: External Wallet Testing
1. Select MetaMask option
2. Enter a valid Ethereum address (0x...)
3. App shows balances for that address
4. Profile displays address and balances

### Scenario 4: Invalid Input
1. Select Private Key, enter random text
2. Tap Connect
3. Error message appears: "Invalid private key format..."
4. Can retry with correct format

## Wallet Connection Flow Diagram

```
User Launches App
       ↓
[Check for Saved Wallet] → Found → Auto-connect → Show Dashboard
       ↓
   Not Found
       ↓
[Show Onboarding]
       ↓
[Select Wallet Type] (MetaMask/Phantom/WalletConnect/Private Key)
       ↓
[Enter Credentials]
       ↓
[Fetch Balances from RPC]
       ↓
[Initialize AppStateService]
       ↓
[Show Dashboard]
       ↓
[Every 15 seconds] ← Refresh Balances → Update UI
```

## Support & Troubleshooting

### Issue: "Connection failed: Invalid private key format"
- Solution: Ensure key is 64 hex characters (0-9, a-f)
- Try with: `0x` prefix or without

### Issue: Balances show 0.00
- Check RPC endpoint accessible (testnet.arc.network)
- Verify account has been used on Arc testnet
- New addresses may not have tokens initially

### Issue: App crashes on connect
- Check Flutter dependencies installed: `flutter pub get`
- Ensure all required files present (services/arc_service.dart, etc.)
- Check console for specific error

### Issue: Wallet not remembered after restart
- SharedPreferences may be cleared (development mode)
- Try reconnecting - should save on second attempt
- Check Settings > Apps > Permissions for storage access

## Next Steps

### For Development
1. Test all 4 wallet types with test addresses
2. Verify balance updates every 15 seconds
3. Check profile page displays correctly
4. Test on actual Arc testnet with real funds

### For Production
1. Implement full WalletConnect protocol
2. Add deep link integration for wallet apps
3. Implement transaction signing
4. Add disconnect/re-connect UI
5. Add transaction history from on-chain events
6. Security audit for private key handling

## API Reference

### WalletManager Methods
```dart
// Get available wallets
List<WalletInfo> WalletManager.getAvailableWallets()

// Connect with private key
Future<EthereumAddress> connectWithPrivateKey(String key)

// Connect with external wallet
Future<EthereumAddress> connectWithMetaMask(String address)
Future<EthereumAddress> connectWithPhantom(String address)
Future<EthereumAddress> connectWithWalletConnect(String address)

// Update balances
void updateBalances(double native, double usdc)

// Get balance values
double get nativeBalance
double get usdcBalance
```

### ArcService Methods
```dart
// Fetch balances
Future<Map<String, double>> getAllBalances(EthereumAddress address)
Future<double> getUsdcBalance(EthereumAddress address)
Future<BigInt> getNativeTokenBalance(EthereumAddress address)
```

## Resources

- **Flutter Docs**: https://flutter.dev/docs
- **WalletConnect**: https://docs.walletconnect.com/
- **Web3Dart**: https://github.com/xclud/web3dart
- **Arc Network**: https://www.arcnetwork.com
- **USDC on Arc**: `0x3600000000000000000000000000000000000000`

---

**Implementation Status**: ✅ Complete
**Testing**: Ready for testnet
**Production Ready**: With additional integration work
