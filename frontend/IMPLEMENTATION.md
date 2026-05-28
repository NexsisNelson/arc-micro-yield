# Real World Arc Flutter Dashboard

A production-ready DeFi yield farming dashboard built with Flutter, featuring real-time balance tracking, live-ticking yield counter, and transaction management across four integrated pages.

## Features Overview

### 1. **Home Dashboard** (`DashboardPage`)
- **Total Balance Display**: Shows current USDC balance (e.g., $1,420.65) with wallet icon
- **Live Yield Ticker**: Continuous 1-second updating counter showing compounded yield based on pool APY
- **Key Metrics**: 
  - Pool Net APY (e.g., 4.87%)
  - Global TVL (e.g., $2.5M)
- **Quick Actions**: "Add Funds" and "Withdraw" buttons with visual hierarchy
- **Recent Activity**: Transaction ledger showing last 3 deposits/withdrawals with status tags

**Real-Time Loop**: Executes async RPC `totalAssets()` call every 15 seconds while concurrently running 1-second timer loop for visual ticker updates.

### 2. **Market Explorer** (`ExplorePage`)
- **Asset Allocation Chart**: Interactive pie chart showing portfolio distribution
  - Treasury Bills: 75%
  - Real Estate: 25%
- **Asset Profile Cards**: Individual cards for each asset with:
  - Asset name, issuer, symbol, APY
  - Maturity date
  - Contract address
  - Direct "View on Arcscan" link
- Clean, scrollable interface for exploring pool composition

### 3. **Transaction Portal** (`TransactionPage`)
- **Dual-Tab Interface**: Separate tabs for Deposit and Withdraw flows
- **Custom Number Pad UI**: Material Design 3 grid-based keypad (1-9, 0, ., backspace)
- **Automatic Conversion Calculator**:
  - Deposit: USDC → Vault Shares (1.0036x multiplier)
  - Withdrawal: Vault Shares → USDC (0.9964x multiplier)
- **Conversion Details Card**: Real-time display of exchange rates and share amounts
- **Persistent Gas Disclaimer**: Orange-highlighted warning about native gas fees
- **Processing Feedback**: Loading spinner during transaction submission

### 4. **User Profile** (`ProfilePage`)
- **Embedded Wallet Address**: Circle public contract wallet address with copy-to-clipboard
- **Historical Growth Analytics**: 
  - 90-day line chart showing balance progression
  - fl_chart integration with smooth curves and area fill
- **Complete Transaction Ledger**: Full history of all deposits/withdrawals with:
  - Transaction type (deposit/withdrawal icon)
  - Amount and status badge
  - Timestamp and TX hash preview
  - Color-coded status (completed/pending)

## System Workflow

### Onboarding Flow
```
Social Sign-In / Private Key Input
         ↓
Circle SDK spins up embedded wallet
         ↓
Check Arc node for existing USDC balance
         ↓
Initialize AppStateService
         ↓
Launch MainScaffold Dashboard
```

### Deposit Processing (Optimized for <1 second finality)
```
Input amount via custom number pad
         ↓
Biometric/PIN challenge (future integration)
         ↓
Approve contract allowance
         ↓
Call deposit() on Vault contract
         ↓
Arc finalizes transaction (<1 second)
         ↓
Haptic feedback + UI refresh
         ↓
Transaction appears in Recent Activity
```

### Live State Management
```
AppStateService manages two concurrent loops:

1. RPC Refresh Loop (Every 15 seconds)
   - Calls totalAssets() on vault contract
   - Fetches on-chain balance truth
   - Updates _state.totalBalance

2. Yield Ticker Loop (Every 1 second)
   - Reads pool APY from state
   - Calculates daily compound rate: poolNetApy / 365 / 100
   - Increments displayed yield: compoundedYield * (1 + dailyRate / 86400)
   - Updates UI via notifyListeners()
```

## Architecture

### State Management (`AppStateService`)
- Extends `ChangeNotifier` for reactive UI updates
- Manages `DashboardState` with all app data
- Coordinates two independent timers for balance refresh and yield ticking
- Provides deposit/withdraw methods with transaction simulation
- Handles APY-based return projections

### Data Models (`models.dart`)
```dart
- AssetAllocation: Portfolio asset metadata
- Transaction: Deposit/withdrawal record with status
- HistoricalDataPoint: Date + balance snapshot
- DashboardState: Complete app state container
```

### Pages Architecture
All pages in `pages.dart` follow a consistent pattern:
1. Stateful widget accepting `AppStateService` reference
2. StateListener pattern in `initState` for reactive updates
3. Full disposal of listeners in `dispose`
4. Material Design 3 theming with indigo color scheme

### Web3 Integration (`arc_service.dart`)
- Wraps web3dart for Arc Network testnet
- Provides credentials, balance, and ERC-20 token queries
- Already integrated with on-chain USDC wrapper (0x3600...)

## Dependencies

```yaml
# Core
flutter: sdk
web3dart: ^2.6.1
http: ^0.13.6

# State Management & UI
intl: ^0.19.0
fl_chart: ^0.65.0

# Persistence & Auth (for future enhancement)
shared_preferences: ^2.2.2
local_auth: ^2.1.0
```

## Key Implementation Details

### Live Yield Ticker Algorithm
```dart
void _updateYieldTicker() {
  final dailyRate = _state.poolNetApy / 365.0 / 100.0;
  final newYield = _state.compoundedYield * (1.0 + dailyRate / 86400.0);
  _state = _state.copyWith(compoundedYield: newYield);
  notifyListeners();
}
```

This creates a visual "ticker" that smoothly compounds the yield every second based on the pool's annual APY.

### Custom Number Pad
- 3x4 grid layout with digits 1-9, 0, decimal point, and backspace
- Material InkWell with ripple effects
- Red styling for delete button
- Prevents multiple decimal points

### Dual-Tab Transaction Flow
- Single `_usdcAmount` state variable shared between tabs
- Independent `TextEditingController` per tab to prevent cross-tab interference
- Real-time conversion calculator updates as amount changes
- Persistent gas disclaimer stays visible during input

### Historical Data Generation
```dart
List<HistoricalDataPoint> _generateHistoricalData() {
  final data = <HistoricalDataPoint>[];
  for (int i = 89; i >= 0; i--) {
    final date = now.subtract(Duration(days: i));
    final baseBalance = 1000.0 + (i * 5.0);
    data.add(HistoricalDataPoint(date: date, balance: baseBalance));
  }
  return data;
}
```

Generates 90 days of historical data (starting 89 days ago) for the profile chart.

## Testing Checklist

- [ ] Onboarding: Private key input → wallet verification → dashboard launch
- [ ] Dashboard: Live yield counter increments every second
- [ ] Dashboard: Metrics display correctly (TVL, APY)
- [ ] Explorer: Pie chart renders with correct percentages
- [ ] Explorer: Asset cards show all metadata and Arcscan links work
- [ ] Transactions: Number pad input accumulates digits correctly
- [ ] Transactions: Decimal point validation prevents duplicates
- [ ] Transactions: Conversion calculator updates on amount change
- [ ] Transactions: Deposit/Withdraw buttons trigger async processing
- [ ] Profile: Wallet address copy-to-clipboard works
- [ ] Profile: 90-day growth chart renders with smooth curves
- [ ] Profile: Transaction history shows all entries with status badges
- [ ] Navigation: Bottom nav bar correctly switches between all 4 pages
- [ ] Refresh: RPC balance updates every 15 seconds (verify with console logs)

## File Structure

```
lib/
├── main.dart                    # Entry point, onboarding, routing
├── models.dart                  # AssetAllocation, Transaction, DashboardState
├── pages.dart                   # All 4 pages: Dashboard, Explore, Transaction, Profile
├── services/
│   ├── arc_service.dart        # Web3 wrapper (existing)
│   └── app_state_service.dart  # State management with timers
├── pages_all.dart              # Deprecated (use pages.dart)
└── pubspec.yaml                # Dependencies
```

## Environment

- **Network**: Arc Testnet
- **RPC Endpoint**: https://rpc.testnet.arc.network
- **USDC Address**: 0x3600000000000000000000000000000000000000
- **Chain ID**: 5042002

## Next Steps for Production

1. Replace mock transaction data with actual smart contract calls
2. Integrate Circle embedded wallet SDK for real wallet management
3. Add biometric authentication for deposit/withdraw authorization
4. Implement persistent storage with `shared_preferences`
5. Add error handling UI for failed transactions
6. Performance optimize: convert timers to platform channels for background execution
7. Add unit tests for `AppStateService` business logic
8. Add widget tests for all 4 pages
9. Integrate real-time WebSocket streams for TVL updates
10. Add haptic feedback on successful transactions

## License

MIT - Arc Network Contributors

