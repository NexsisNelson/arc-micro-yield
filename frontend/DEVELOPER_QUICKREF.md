# Real World Arc Flutter Dashboard - Developer Quick Reference

## 🎯 What Was Built

A complete **4-page Flutter DeFi dashboard** with real-time yield ticking, transaction management, and asset analytics.

| Page | Purpose | Key Features |
|------|---------|--------------|
| **Dashboard** | Home/Overview | Live yield ticker (+1 sec), balance, metrics, recent txns |
| **Explore** | Market Overview | Pie chart allocation, asset profile cards, Arcscan links |
| **Transactions** | Deposit/Withdraw | Dual tabs, number pad UI, conversion calculator, gas warning |
| **Profile** | User Account | Wallet address, 90-day chart, transaction history |

## 🚀 Quick Start

### 1. Install & Run
```bash
cd frontend
flutter pub get
flutter run
```

### 2. Build for Device
```bash
flutter build apk      # Android
flutter build ios      # iOS
```

## 📁 File Structure

```
lib/
├── main.dart                    # Entry, onboarding, routing
├── models.dart                  # Data classes
├── pages.dart                   # All 4 UI pages
└── services/
    ├── arc_service.dart        # Web3 wrapper
    └── app_state_service.dart  # State management

frontend/
├── IMPLEMENTATION.md           # Full technical docs
└── pubspec.yaml               # Dependencies
```

## 🎮 State Management

### AppStateService
```dart
// Initialize
final appState = AppStateService(arcService: arcService);
await appState.initialize();

// Access state
final balance = appState.state.totalBalance;
final yield = appState.state.compoundedYield;

// Listen to changes
appState.addListener(_onStateChanged);

// Dispose
appState.removeListener(_onStateChanged);
appState.dispose();
```

### Real-Time Updates
```dart
// Runs automatically after initialize()
- Every 15 seconds: Fetches balance from Arc node
- Every 1 second: Increments yield display
```

## 🔧 Key Implementations

### Live Yield Ticker
```dart
void _updateYieldTicker() {
  final dailyRate = _state.poolNetApy / 365.0 / 100.0;
  final newYield = _state.compoundedYield * (1.0 + dailyRate / 86400.0);
  _state = _state.copyWith(compoundedYield: newYield);
  notifyListeners();
}
```

### Custom Number Pad
```dart
_CustomNumberPad(
  onDigit: (digit) => _appendDigit(digit),
  onBackspace: () => _backspace(),
)
```

### Conversion Calculator
```dart
// Deposit: USDC → Vault Shares
final vaultShares = (usdcAmount * 1.0036).toStringAsFixed(2);

// Withdraw: Shares → USDC  
final sharesWithdrawn = (usdcAmount / 1.0036).toStringAsFixed(2);
```

### Historical Chart
```dart
LineChart(
  LineChartData(
    lineBarsData: [
      LineChartBarData(
        spots: state.historicalData
            .asMap()
            .entries
            .map((e) => FlSpot(e.key.toDouble(), e.value.balance))
            .toList(),
        isCurved: true,
        color: Colors.indigo.shade600,
      ),
    ],
  ),
)
```

## 📊 Page Navigation

```dart
MainScaffold(
  index: 0 → DashboardPage
  index: 1 → ExplorePage
  index: 2 → TransactionPage
  index: 3 → ProfilePage
)
```

## 🔌 Arc Network Integration

### RPC Endpoint
```
https://rpc.testnet.arc.network
```

### USDC Address
```
0x3600000000000000000000000000000000000000
```

### Chain ID
```
5042002 (Arc Testnet)
```

## 💾 Data Models

### AssetAllocation
```dart
AssetAllocation(
  name: 'Treasury Bills',
  percentage: 75.0,
  issuer: 'BlackRock BUIDL',
  symbol: 'BUIDL',
  maturityDate: '2025-12-31',
  contractAddress: '0x123...',
  arcscanUrl: 'https://arcscan.io/...',
  apy: 5.2,
)
```

### Transaction
```dart
Transaction(
  id: 'tx001',
  type: 'deposit',
  amount: 5000.0,
  status: 'completed',
  timestamp: DateTime.now(),
  txHash: '0xabc123...',
  usdcAmount: '5000.00',
  vaultShares: '5020.45',
)
```

### DashboardState
```dart
DashboardState(
  totalBalance: 1420.65,
  globalTvl: 2500000.0,
  poolNetApy: 4.87,
  compoundedYield: 1420.65,
  assetAllocations: [...],
  transactions: [...],
  historicalData: [...],
  walletAddress: '0x1234...',
  isConnected: true,
  isLoading: false,
)
```

## 🎨 Styling

### Color Scheme
```dart
// Primary: Indigo
Colors.indigo.shade600

// Success: Green
Colors.green

// Warning: Orange  
Colors.orange.shade600

// Error: Red
Colors.red

// Background
Colors.grey[50]
```

### Common Components
```dart
// Metric Card
_MetricCard(
  title: 'Pool Net APY',
  value: '4.87%',
  icon: Icons.trending_up,
)

// Transaction Tile
_DashTransactionTile(transaction: tx)

// Asset Profile Card
_AssetProfileCard(asset: asset)

// Number Pad Button
_PadButton(label: '7', onPressed: () {})
```

## 🧪 Testing Checklist

- [ ] App launches on private key input
- [ ] Dashboard yield counter ticks every 1 second
- [ ] Explorer pie chart renders correctly
- [ ] Transaction number pad accumulates input
- [ ] Conversion calculator updates in real-time
- [ ] Deposit/Withdraw buttons show loading spinner
- [ ] Profile chart displays 90-day history
- [ ] All 4 page tabs navigate correctly
- [ ] State persists when switching pages
- [ ] Listeners cleanup on page dispose

## 🔌 Integration Points (Mock → Real)

### Current (Mock)
```dart
// Transactions return immediately
Future<void> deposit(...) async {
  await Future.delayed(Duration(milliseconds: 800));
  // Simulated success
}
```

### Real Implementation
```dart
// Call actual smart contract
Future<void> deposit(...) async {
  final tx = await vaultContract.deposit(
    amount: usdcAmount,
    credentials: credentials,
  );
  await arcService.waitForTransaction(tx);
}
```

## 🚨 Error Handling

### Current
```dart
try {
  await appState.deposit(...);
} catch (e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e')),
  );
}
```

### Production
Add error UI component to display:
- Transaction failures
- Network errors  
- Invalid inputs
- Gas estimation failures

## 📱 Platform-Specific Setup

### Android
- Minimum SDK: 24
- Permissions: Internet

### iOS
- Minimum deployment target: 11.0
- Permissions: NSLocalNetworkUsageDescription

## 🔐 Security Notes

- Private keys are NOT stored (currently in onboarding text field only)
- Production: Use Keychain (iOS) or Keystore (Android)
- Add biometric auth layer before deposits
- Validate all contract addresses
- Add signature verification

## 📚 Documentation

- **Full Technical Docs**: `frontend/IMPLEMENTATION.md`
- **Build Summary**: `FLUTTER_BUILD_SUMMARY.md`
- **Code Comments**: Inline throughout `pages.dart` and `app_state_service.dart`

## 🆘 Troubleshooting

### App won't run
```bash
flutter clean
rm -rf .dart_tool
flutter pub get
flutter run
```

### Chart not displaying
- Ensure fl_chart: ^0.65.0 in pubspec.yaml
- Check historicalData is not empty
- Verify screen height > 250px

### State not updating
- Verify listener added in initState
- Confirm listener removed in dispose
- Check notifyListeners() called in AppStateService

### Number pad stuck
- Check TextField not obscured
- Verify onDigit callback updates controller
- Ensure backspace logic handles empty string

## 💡 Next Steps

1. **Real Wallet**: Integrate Circle SDK
2. **Smart Contracts**: Connect to actual Vault contract
3. **Authentication**: Add biometric/PIN layer
4. **Persistence**: Use SharedPreferences for user prefs
5. **Error UI**: Build error screen component
6. **Performance**: Add frame rate monitoring
7. **Analytics**: Track user actions
8. **Testing**: Write unit + widget tests

---

**Build Date**: 2026-05-25 | **Flutter Version**: 3.11+ | **Dart Version**: 3.11+
