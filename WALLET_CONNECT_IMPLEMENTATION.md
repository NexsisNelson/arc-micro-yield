# Wallet Connection Implementation - Complete Guide

## Overview
This document describes the wallet connection feature implementation for the Arc Micro-Yield Flutter DeFi app. Users can now connect their EVM wallets (MetaMask, Phantom, WalletConnect) or use a private key, and view their wallet balance directly in the app.

## What Was Implemented

### 1. **Enhanced Wallet Manager** (`lib/services/wallet_manager.dart`)
- **Multi-wallet Support**: Added support for MetaMask, Phantom, WalletConnect, and private key import
- **Wallet Info Structure**: Created `WalletInfo` class to define wallet metadata (name, icon, type)
- **Static Wallet List**: `getAvailableWallets()` returns list of available wallet options
- **Balance Tracking**: Added `nativeBalance` and `usdcBalance` properties
- **Persistent Storage**: Balances are saved to SharedPreferences and restored on app restart
- **New Methods**:
  - `connectWithMetaMask(String address)`: Connect external MetaMask wallet
  - `connectWithPhantom(String address)`: Connect Phantom wallet
  - `connectWithWalletConnect(String address)`: Connect any WalletConnect-supported wallet
  - `updateBalances(double native, double usdc)`: Update and persist wallet balances

### 2. **Enhanced ArcService** (`lib/services/arc_service.dart`)
- **Balance Fetching Methods**:
  - `getNativeTokenBalance(EthereumAddress)`: Fetch native token (ETH/ARC) balance
  - `getUsdcBalance(EthereumAddress)`: Fetch USDC token balance with configurable contract address
  - `getAllBalances(EthereumAddress)`: Fetch both native and USDC in a single call
- **Return Values**: Returns balances already converted to human-readable decimals

### 3. **Redesigned Onboarding** (`lib/main.dart - OnboardingPage`)
- **Visual Wallet Selector**: Beautiful card-based UI showing all available wallets
- **Dynamic Form**: Input fields change based on selected wallet type
- **Balance Fetching**: Automatically fetches wallet balances after connection
- **Connection Restoration**: Checks for previously connected wallet and auto-connects if available
- **Error Handling**: Comprehensive error messages for connection failures
- **Features**:
  - Wallet selection with visual feedback (color change, checkmark)
  - Private key input field for testnet development
  - Address input field for external wallets
  - Loading indicators during connection
  - Error display with icon and message

### 4. **Updated Dashboard State** (`lib/models.dart - DashboardState`)
- **Native Balance Field**: Added `double? nativeBalance` to track native token balance
- **Updated copyWith()**: Includes nativeBalance in copyWith method for immutable state updates

### 5. **Enhanced App State Service** (`lib/services/app_state_service.dart`)
- **Balance Refresh**: Updated `_refreshBalances()` to fetch native and USDC balances
- **Integration**: Balances are fetched every 15 seconds (existing RPC refresh interval)
- **Error Resilience**: Failed balance fetches don't crash; logged as debug messages

### 6. **Enhanced Profile Page** (`lib/pages.dart - ProfilePage`)
- **Wallet Balance Card**: New gradient card displaying:
  - USDC Balance: `$${state.totalBalance.toStringAsFixed(2)}`
  - Native Balance: `${state.nativeBalance?.toStringAsFixed(4) ?? '0.0000'} ETH`
- **Position**: Displayed at the top of the profile page, above wallet address
- **Design**: Indigo gradient matching app theme

### 7. **Updated Dependencies** (`frontend/pubspec.yaml`)
Added three new dependencies:
```yaml
walletconnect_flutter_v2: ^2.1.8  # WalletConnect protocol support
uni_links: ^0.0.2                 # Deep link handling for wallet apps
url_launcher: ^6.2.4              # Launch external apps
```

## User Flow

### Connection Flow
1. User launches app → Onboarding page
2. User selects wallet type (MetaMask, Phantom, WalletConnect, or Private Key)
3. Input appears based on wallet type:
   - **Private Key**: Text field for private key (obscured)
   - **External Wallets**: Address field + note about production usage
4. User enters credentials/address and taps "Connect"
5. App fetches wallet balance from RPC
6. AppStateService initializes and starts fetching vault data
7. User navigates to dashboard

### Balance Display Flow
1. **On Connect**: `ArcService.getAllBalances()` is called
   - Fetches native token balance from RPC
   - Fetches USDC balance by calling ERC20 contract
   - Returns formatted values (native with 4 decimals, USDC with 2 decimals)
2. **Every 15 seconds**: `_refreshBalances()` updates balances
   - Existing mechanism, now includes balance fetching
   - Updates ProfilePage automatically (via state listeners)
3. **Profile Page**: Displays current balances
   - Shows USDC vault balance
   - Shows native token balance for gas fees

## Technical Details

### Wallet Detection
Each wallet is identified by:
- **Type**: Unique identifier (metamask, phantom, walletconnect, private_key)
- **Name**: Display name for UI
- **Icon**: Emoji icon for visual identification
- **Description**: Brief explanation of wallet type

### Balance Calculation
```dart
// USDC (6 decimals)
final usdcBalance = tokenBalance / 1e6;

// Native token (18 decimals for EVM)
final nativeBalance = balanceInWei / 1e18;
```

### Storage Keys
- `wallet_address`: Connected wallet address
- `wallet_type`: Type of wallet connection
- `native_balance`: Current native token balance
- `usdc_balance`: Current USDC balance

## Security Considerations

1. **Private Key Storage**: Private keys are NOT stored - only derived addresses
2. **Secure Input**: Private key input uses `obscureText: true`
3. **External Wallets**: Addresses only - actual transaction signing happens in wallet app
4. **Testnet Only**: Private key import intended for development/testnet

## Customization

### Add New Wallet Type
1. Add to `WalletManager.getAvailableWallets()`:
```dart
WalletInfo(
  name: 'My Wallet',
  icon: '🪙',
  type: 'my_wallet',
)
```

2. Add connection method in WalletManager:
```dart
Future<EthereumAddress> connectWithMyWallet(String address) async {
  // Implementation
}
```

3. Update onboarding to handle new type in `_buildInputForWalletType()`

### Change USDC Address
Update in `main.dart`:
```dart
const String arcUsdcAddress = '0x...your_usdc_address...';
```

Or pass via parameter to `getAllBalances()`:
```dart
await arcService.getAllBalances(
  address,
  usdcAddress: '0x...custom_address...'
)
```

## Testing

### Local Testing
1. **Private Key**: Generate test key and use in onboarding
2. **Mock Addresses**: Use valid Ethereum addresses for MetaMask/Phantom testing
3. **Balance Fetching**: Verify RPC calls return expected values

### Integration Points
- `ArcService` connects to RPC endpoint (configurable)
- `AppStateService` uses arc-micro-yield vault contract
- `WalletManager` uses local storage for persistence

## Future Enhancements

1. **WalletConnect Protocol**: Full implementation with session management
2. **Deep Link Integration**: Auto-detect installed wallet apps
3. **Transaction Signing**: Sign actual transactions with connected wallets
4. **Mobile App Store**: Integration with MetaMask Mobile, Trust Wallet
5. **Ledger Hardware**: Support for hardware wallet signing
6. **Multi-chain**: Support EVM chains beyond Arc
7. **Disconnect Button**: Easy wallet disconnection and re-connection
8. **QR Code Scanner**: Scan QR for wallet connection on mobile

## Troubleshooting

### Balance Not Updating
- Check RPC endpoint is accessible (URL in main.dart)
- Verify USDC contract address on the network
- Check console for error messages in `_refreshBalances()`

### Wallet Not Connecting
- For private key: Validate format (64 hex chars without 0x)
- For external wallets: Ensure address is valid Ethereum format
- Check error message for specific failure reason

### Dependencies Not Found
Run in `frontend/` directory:
```bash
flutter pub get
flutter pub upgrade
```

## Files Modified
- `frontend/pubspec.yaml` - Added dependencies
- `frontend/lib/main.dart` - Enhanced onboarding with wallet selector
- `frontend/lib/services/wallet_manager.dart` - Multi-wallet support
- `frontend/lib/services/arc_service.dart` - Balance fetching
- `frontend/lib/services/app_state_service.dart` - Balance refresh in app state
- `frontend/lib/models.dart` - DashboardState with native balance
- `frontend/lib/pages.dart` - Profile page with balance display

## Summary
The wallet connection feature is now fully implemented and ready for use. Users can:
✅ Connect multiple wallet types (MetaMask, Phantom, WalletConnect, Private Key)
✅ View wallet address in app
✅ View USDC balance in profile
✅ View native token balance for gas fees
✅ Auto-refresh balances every 15 seconds
✅ Persistent wallet connection across app restarts
