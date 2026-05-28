# Wallet Connection Architecture

## System Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                        Flutter UI Layer                             │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  OnboardingPage              DashboardPage         ProfilePage      │
│  ┌─────────────────┐        ┌──────────────┐     ┌──────────────┐ │
│  │ Wallet Selector │        │ Live Ticker  │     │ Balance Card │ │
│  │ Input Form      │   ←→   │ Key Metrics  │ ←→  │ Transactions │ │
│  │ Connect Button  │        │ Allocations  │     │ Chart        │ │
│  └─────────────────┘        └──────────────┘     └──────────────┘ │
│         ↓                            ↑                    ↑         │
│         │                            │                    │         │
│         └────────────────────────────┼────────────────────┘         │
│                                      │                             │
│                            State Listeners                         │
│                                      │                             │
└──────────────────────────────────────┼─────────────────────────────┘
                                       │
                                       ↓
┌──────────────────────────────────────────────────────────────────────┐
│                    AppStateService (ChangeNotifier)                  │
│ ┌────────────────────────────────────────────────────────────────┐  │
│ │ Properties:                                                    │  │
│ │ - DashboardState state                                         │  │
│ │ - Timer _rpcRefreshTimer (15s)                                 │  │
│ │ - Timer _yieldTickerTimer (1s)                                 │  │
│ ├────────────────────────────────────────────────────────────────┤  │
│ │ Key Methods:                                                   │  │
│ │ - initialize()                                                 │  │
│ │ - _refreshBalances()  ← Updated to fetch native + USDC        │  │
│ │ - deposit()/withdraw()                                         │  │
│ └────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────┘
         ↑                                ↑
         │                                │
    Uses                            Watches
         │                                │
    ┌────┴──────────────────┬─────────────┘
    │                       │
    ↓                       ↓
┌────────────────┐    ┌──────────────────┐
│ ArcService     │    │ VaultService     │
├────────────────┤    ├──────────────────┤
│ Web3Client     │    │ Web3Client       │
│                │    │ Contract ABI     │
│ Methods:       │    │                  │
│ • getNativeB.. │    │ Methods:         │
│ • getUsdcB..   │    │ • getTotalAssets │
│ • getAllBal..  │    │ • getUserShares  │
│                │    │ • convertToAssets│
│ Fetches from:  │    │                  │
│ - RPC balanceOf│    │ Fetches from:    │
│ - ERC20 calls  │    │ - Vault contract │
└────────────────┘    └──────────────────┘
    ↑                          ↑
    │                          │
    └──────────────────┬───────┘
                       │
                       ↓
            ┌──────────────────────┐
            │  Arc Testnet RPC     │
            │ rpc.testnet.arc.net  │
            │                      │
            │ ├─ Native balance    │
            │ ├─ USDC ERC20        │
            │ ├─ Vault contract    │
            │ └─ Gas prices        │
            └──────────────────────┘
```

## Data Model Architecture

```
DashboardState
│
├─ Vault Data:
│  ├─ totalBalance: Double (USDC in vault)
│  ├─ globalTvl: Double (total vault assets)
│  └─ poolNetApy: Double (annual percentage yield)
│
├─ Wallet Data (NEW):
│  ├─ nativeBalance: Double? (ETH/ARC for gas)
│  └─ walletAddress: String
│
├─ Yield Data:
│  ├─ compoundedYield: Double (live calculation)
│  └─ poolNetApy: Double
│
├─ Asset Data:
│  ├─ assetAllocations: List<AssetAllocation>
│  └─ historicalData: List<HistoricalDataPoint>
│
└─ UI State:
   ├─ isConnected: Bool
   ├─ isLoading: Bool
   └─ error: String?
```

## Wallet Connection Flow

```
┌────────────────────────────────────────────────────────────────────┐
│ User Launches App                                                  │
└────────────────────────────────────────────────────────────────────┘
                            ↓
                    ┌───────────────────┐
                    │ Check Preferences │
                    │ for saved wallet? │
                    └─────────┬────┬────┘
                              │    │
                        Found │    │ Not Found
                              │    │
                              ↓    └──→ Show OnboardingPage
                    ┌────────────────┐
                    │ Auto-reconnect │
                    └────────┬───────┘
                             │
                             ↓
            ┌────────────────────────────────────┐
            │ Show Wallet Selection UI           │
            │ ┌───────────────────────────────┐  │
            │ │ 🦊 MetaMask                   │  │
            │ │ 👻 Phantom                    │  │
            │ │ 🔗 WalletConnect              │  │
            │ │ 🔑 Private Key (selected)     │  │
            │ └───────────────────────────────┘  │
            └─────────────────┬──────────────────┘
                              │
                    ┌─────────┴────────┐
                    │                  │
                    ↓                  ↓
            ┌─────────────┐    ┌──────────────┐
            │ Private Key │    │ Address Info │
            │ Input Form  │    │ Input Form   │
            └─────────┬───┘    └──────┬───────┘
                      │               │
                      └───────┬───────┘
                              │
                    ┌─────────┴─────────┐
                    │ User submits     │
                    │ [Connect Button] │
                    └────────┬─────────┘
                             │
                    ┌────────┴────────────────┐
                    │ WalletManager.connect*()│
                    │ (Private/Meta/Phantom..)│
                    └────────┬────────────────┘
                             │
                    ┌────────┴───────────────────────┐
                    │ _fetchAndSetBalances()         │
                    │ ├─ ArcService.getAllBalances() │
                    │ └─ WalletManager.updateBalance()│
                    └────────┬───────────────────────┘
                             │
                    ┌────────┴──────────────────────┐
                    │ _initializeAppState()         │
                    │ ├─ Create AppStateService     │
                    │ ├─ Create VaultService        │
                    │ └─ Call initialize()          │
                    └────────┬──────────────────────┘
                             │
                    ┌────────┴──────────────────┐
                    │ Show MainScaffold         │
                    │ (Dashboard loaded)        │
                    └──────────────────────────┘
```

## Balance Refresh Cycle

```
┌───────────────────────────────────────────────┐
│ AppStateService.initialize()                  │
├───────────────────────────────────────────────┤
│                                               │
│ 1. _startRpcRefreshLoop()                     │
│    └─ Timer.periodic(15 seconds)              │
│       └─ Calls _refreshBalances()             │
│                                               │
│ 2. _startYieldTickerLoop()                    │
│    └─ Timer.periodic(1 second)                │
│       └─ Updates yield animation              │
│                                               │
└───────────────────────────────────────────────┘
                    ↓
        Every 15 seconds loop:
                    ↓
    ┌───────────────────────────────────────┐
    │ _refreshBalances()                    │
    ├───────────────────────────────────────┤
    │                                       │
    │ 1. Get Total Assets (Vault)           │
    │    └─ VaultService.getTotalAssets()   │
    │       └─ RPC call ⟷ Arc Testnet       │
    │                                       │
    │ 2. Get User Shares (Vault)            │
    │    └─ VaultService.getUserShares()    │
    │       └─ RPC call ⟷ Arc Testnet       │
    │                                       │
    │ 3. Get Wallet Balances (NEW)          │
    │    └─ ArcService.getAllBalances()     │
    │       ├─ RPC call for native balance  │
    │       └─ Contract call for USDC       │
    │          └─ ERC20.balanceOf()         │
    │                                       │
    │ 4. Update DashboardState              │
    │    ├─ totalBalance (vault USDC)       │
    │    ├─ nativeBalance (ETH/ARC)         │
    │    ├─ globalTvl (total vault)         │
    │    └─ poolNetApy (calculated)         │
    │                                       │
    │ 5. Call notifyListeners()             │
    │    └─ Rebuild listening widgets       │
    │       ├─ DashboardPage                │
    │       ├─ ProfilePage                  │
    │       └─ TransactionPage              │
    │                                       │
    └───────────────────────────────────────┘
```

## Service Layer Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Web3Dart Package                         │
│  (Ethereum/EVM protocol implementation)                         │
└────────────────────────┬────────────────────────────────────────┘
                         ↑
                         │ Uses
                         │
    ┌────────────────────┴───────────────────┐
    │                                        │
    ↓                                        ↓
┌──────────────────┐              ┌────────────────────┐
│ ArcService       │              │ VaultService       │
├──────────────────┤              ├────────────────────┤
│ RPC Endpoint:    │              │ Contract ABIs:     │
│ https://rpc..    │              │ - Vault (ERC4626)  │
│                  │              │ - USDC (ERC20)     │
│ Methods:         │              │                    │
│ • getNative..    │              │ Methods:           │
│ • getUsdc..      │              │ • getTotalAssets   │
│ • getAllBal..    │              │ • getUserShares    │
│                  │              │ • convertTo..      │
│ Uses:            │              │                    │
│ • getBalance()   │              │ Uses:              │
│ • call()         │              │ • call()           │
└──────────────────┘              └────────────────────┘
    ↑                                    ↑
    │                                    │
    └────────────┬───────────────────────┘
                 │
                 ↓
    ┌──────────────────────────────┐
    │ Web3Client                   │
    │ (JSON-RPC Client)            │
    │                              │
    │ • Web3Client(rpcUrl, http)   │
    │ • send(request)              │
    │ • dispose()                  │
    └──────────────────────────────┘
                 ↑
                 │
                 ↓
    ┌──────────────────────────────┐
    │ HTTP Client (http package)   │
    │ • HTTP/HTTPS requests        │
    │ • Connection pooling         │
    │ • Timeout handling           │
    └──────────────────────────────┘
                 ↑
                 │
                 ↓
    ┌──────────────────────────────────────┐
    │ Arc Testnet JSON-RPC Node           │
    │ https://rpc.testnet.arc.network     │
    │                                      │
    │ Supported Methods:                   │
    │ • eth_getBalance                     │
    │ • eth_call (for ERC20)               │
    │ • eth_blockNumber                    │
    │ • eth_gasPrice                       │
    │ • eth_sendTransaction                │
    │ • etc.                               │
    └──────────────────────────────────────┘
```

## Wallet Manager State Flow

```
WalletManager
│
├─ Properties:
│  ├─ _connectedAddress: EthereumAddress?
│  ├─ _walletType: String? (type of wallet)
│  ├─ _nativeBalance: Double (stored)
│  ├─ _usdcBalance: Double (stored)
│  └─ _prefs: SharedPreferences
│
├─ Initialization:
│  └─ initialize()
│     └─ Load from SharedPreferences
│        ├─ wallet_address
│        ├─ wallet_type
│        ├─ native_balance
│        └─ usdc_balance
│
├─ Connection Methods:
│  ├─ connectWithPrivateKey(key)
│  ├─ connectWithMetaMask(address)
│  ├─ connectWithPhantom(address)
│  └─ connectWithWalletConnect(address)
│
├─ Update Methods:
│  └─ updateBalances(native, usdc)
│     └─ Save to SharedPreferences
│        ├─ native_balance: native
│        └─ usdc_balance: usdc
│
├─ Disconnection:
│  └─ disconnect()
│     └─ Clear all preferences
│        ├─ wallet_address
│        ├─ wallet_type
│        ├─ native_balance
│        └─ usdc_balance
│
└─ Getters:
   ├─ connectedAddress
   ├─ walletType
   ├─ isConnected
   ├─ displayAddress (checksummed)
   ├─ shortAddress (0x1234...5678)
   ├─ nativeBalance
   ├─ usdcBalance
   ├─ formattedNativeBalance
   └─ formattedUsdcBalance
```

## UI State Update Flow

```
User Action
    ↓
(e.g., "Connect Wallet" button)
    ↓
WalletManager.connect*()
    ↓
ArcService.getAllBalances()
    ↓
AppStateService.initialize()
    ↓
DashboardState updated
    ↓
notifyListeners() called
    ↓
┌───────────────────────────────────┐
│ All ChangeNotifier Listeners      │
├───────────────────────────────────┤
│ • _DashboardPageState.setState()  │
│ • _ProfilePageState.setState()    │
│ • _TransactionPageState.setState()│
│ • _ExplorePageState.setState()    │
└───────────────────────────────────┘
    ↓
Widget.build() called for each
    ↓
UI updated with new state values
    ↓
├─ Dashboard shows new totalBalance
├─ Profile shows nativeBalance + USDC
├─ Explore shows updated TVL
└─ Transactions shows transactions
```

## Error Handling Flow

```
User enters invalid private key
    ↓
connectWithPrivateKey(key)
    ↓
RegExp validation fails
    ↓
Throw Exception("Invalid format...")
    ↓
Caught in try-catch in OnboardingPage
    ↓
setState(() {
  _error = 'Connection failed: $e';
  _isLoading = false;
})
    ↓
UI rebuilds with error container
    ↓
Error message displayed to user
    ↓
┌──────────────────────────┐
│ ❌ Invalid format       │
│ Must be 64 hex chars    │
└──────────────────────────┘
    ↓
User can retry
```

---

**Architecture Notes:**
- State management via ChangeNotifier (reactive)
- Services layer abstracts RPC calls
- Persistent storage via SharedPreferences
- Auto-refresh cycle every 15 seconds
- Modular design allows easy wallet addition

**Security Notes:**
- Private keys never stored
- Only derived addresses persisted
- HTTPS for all RPC communication
- Input validation on all addresses

**Performance Notes:**
- Minimal state copying (immutable patterns)
- Efficient listeners only on changed widgets
- RPC calls batched where possible
- Caching via AppStateService timers
