import 'package:flutter/material.dart';
import 'package:web3dart/web3dart.dart';
import 'package:http/http.dart' as http;

import 'services/arc_service.dart';
import 'services/app_state_service.dart';
import 'services/wallet_manager.dart';
import 'services/vault_service.dart';
import 'pages.dart';

/// Arc Testnet RPC endpoint URL for blockchain communication
const String arcRpcUrl = 'https://rpc.testnet.arc.network';

/// USDC token address on Arc blockchain
const String arcUsdcAddress = '0x3600000000000000000000000000000000000000';

/// Real World Arc vault contract address (set after deployment)
/// TODO: Update with actual deployed vault address
const String vaultAddress = '0x...';

/// Application entry point
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RealWorldArcApp());
}

/// Root widget for the Real World Arc DeFi dashboard application
/// Manages app-level state and navigation between onboarding and main dashboard
class RealWorldArcApp extends StatefulWidget {
  const RealWorldArcApp({super.key});

  @override
  State<RealWorldArcApp> createState() => _RealWorldArcAppState();
}

Future<AppStateService> _createAppState(String address) async {
  final arcService = ArcService(rpcUrl: arcRpcUrl);
  final client = Web3Client(arcRpcUrl, http.Client());
  final vaultService = VaultService(
    rpcClient: client,
    vaultAddress: vaultAddress,
    usdcAddress: arcUsdcAddress,
  );

  final appState = AppStateService(
    arcService: arcService,
    vaultService: vaultService,
    userAddress: address,
  );
  await appState.initialize();
  return appState;
}

class _RealWorldArcAppState extends State<RealWorldArcApp> {
  final WalletManager _walletManager = WalletManager();
  AppStateService? _appState;

  Future<void> _signOut() async {
    _appState?.dispose();
    await _walletManager.disconnect();
    setState(() {
      _appState = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Real World Arc',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: _appState == null
          ? OnboardingPage(
              walletManager: _walletManager,
              onConnected: (appState) {
                setState(() => _appState = appState);
              },
            )
          : MainScaffold(
              appState: _appState!,
              onSignOut: _signOut,
              walletType: _walletManager.walletType,
            ),
    );
  }
}

class OnboardingPage extends StatefulWidget {
  final WalletManager walletManager;
  final ValueChanged<AppStateService> onConnected;

  const OnboardingPage({
    super.key,
    required this.walletManager,
    required this.onConnected,
  });

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final TextEditingController _privateKeyController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  bool _isLoading = false;
  String _error = '';
  String? _selectedWalletType;

  @override
  void initState() {
    super.initState();
    _initializeWalletManager();
  }

  Future<void> _initializeWalletManager() async {
    await widget.walletManager.initialize();
    // Check if wallet was previously connected
    if (widget.walletManager.isConnected) {
      await _continueWithConnectedWallet();
    }
  }

  @override
  void dispose() {
    _privateKeyController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  /// Fetch wallet balances from RPC
  Future<void> _fetchAndSetBalances(String address) async {
    try {
      final arcService = ArcService(rpcUrl: arcRpcUrl);
      final ethereumAddr = EthereumAddress.fromHex(address);

      final balances = await arcService.getAllBalances(
        ethereumAddr,
        usdcAddress: arcUsdcAddress,
      );

      widget.walletManager.updateBalances(
        balances['native'] ?? 0.0,
        balances['usdc'] ?? 0.0,
      );

      arcService.dispose();
    } catch (e) {
      // Log error but don't fail connection
      debugPrint('Failed to fetch balances: $e');
    }
  }

  /// Connect with private key (testnet)
  Future<void> _connectWithPrivateKey() async {
    final privateKey = _privateKeyController.text.trim();
    if (privateKey.isEmpty) {
      setState(() => _error = 'Enter a private key');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final address = await widget.walletManager.connectWithPrivateKey(
        privateKey,
      );
      await _fetchAndSetBalances(address.hexEip55);
      if (!mounted) return;
      await _initializeAppState(address.hexEip55);
    } catch (e) {
      setState(() {
        _error = 'Connection failed: $e';
        _isLoading = false;
      });
    }
  }

  /// Connect with external wallet (MetaMask, Phantom, WalletConnect)
  Future<void> _connectWithExternalWallet(String walletType) async {
    final address = _addressController.text.trim();
    if (address.isEmpty) {
      setState(() => _error = 'Enter a wallet address');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      EthereumAddress ethereumAddr;

      if (walletType == 'metamask') {
        ethereumAddr = await widget.walletManager.connectWithMetaMask(address);
      } else if (walletType == 'phantom') {
        ethereumAddr = await widget.walletManager.connectWithPhantom(address);
      } else if (walletType == 'walletconnect') {
        ethereumAddr = await widget.walletManager.connectWithWalletConnect(
          address,
        );
      } else {
        throw Exception('Unknown wallet type');
      }

      await _fetchAndSetBalances(ethereumAddr.hexEip55);
      if (!mounted) return;
      await _initializeAppState(ethereumAddr.hexEip55);
    } catch (e) {
      setState(() {
        _error = 'Connection failed: $e';
        _isLoading = false;
      });
    }
  }

  /// Initialize app state and navigate to dashboard
  Future<void> _initializeAppState(String address) async {
    try {
      final appState = await _createAppState(address);
      if (!mounted) return;
      widget.onConnected(appState);
    } catch (e) {
      setState(() {
        _error = 'Failed to initialize app: $e';
        _isLoading = false;
      });
    }
  }

  /// Continue with previously connected wallet
  Future<void> _continueWithConnectedWallet() async {
    final address = widget.walletManager.displayAddress;
    if (address != null) {
      setState(() => _isLoading = true);
      try {
        await _fetchAndSetBalances(address);
        if (!mounted) return;
        await _initializeAppState(address);
      } catch (e) {
        setState(() {
          _error = 'Failed to reconnect: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Text(
                'Arc Micro-Yield',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your gateway to sustainable yield farming',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
              ),
              const SizedBox(height: 48),

              // Wallet selection
              Text(
                'Login with Wallet',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Wallet options
              ..._buildWalletOptions(),

              const SizedBox(height: 24),

              // Input field for the selected wallet type
              if (_selectedWalletType != null) _buildInputForWalletType(),

              if (_error.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade600),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _error,
                          style: TextStyle(
                            color: Colors.red.shade600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              if (_selectedWalletType != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleConnect,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text('Login'),
                  ),
                ),

              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Arc Testnet • Chain ID: 5042002',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildWalletOptions() {
    final wallets = WalletManager.getAvailableWallets();
    return wallets.map((wallet) {
      final isSelected = _selectedWalletType == wallet.type;
      return GestureDetector(
        onTap: () {
          setState(() {
            _selectedWalletType = wallet.type;
            _error = '';
            _privateKeyController.clear();
            _addressController.clear();
          });
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? Colors.indigo.shade600 : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              if (wallet.iconUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    wallet.iconUrl!,
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        Text(wallet.icon, style: const TextStyle(fontSize: 24)),
                  ),
                )
              else
                Text(wallet.icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wallet.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isSelected
                            ? Colors.indigo.shade600
                            : Colors.black,
                      ),
                    ),
                    Text(
                      _getWalletDescription(wallet.type),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: Colors.indigo.shade600),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _buildInputForWalletType() {
    if (_selectedWalletType == 'private_key') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter Private Key (Testnet Only)',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _privateKeyController,
            decoration: InputDecoration(
              hintText: '0x...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.vpn_key),
            ),
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
          ),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wallet Address',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _addressController,
            decoration: InputDecoration(
              hintText: '0x...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.account_balance_wallet),
            ),
            enableSuggestions: false,
            autocorrect: false,
          ),
          const SizedBox(height: 8),
          Text(
            'For production, use ${_selectedWalletType == 'metamask'
                ? 'MetaMask'
                : _selectedWalletType == 'phantom'
                ? 'Phantom'
                : 'WalletConnect'} app to connect securely.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.orange.shade700,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }
  }

  String _getWalletDescription(String type) {
    return switch (type) {
      'private_key' => 'For local testing and development',
      'metamask' => 'Most popular Ethereum wallet',
      'phantom' => 'Cross-chain wallet for EVM & Solana',
      'walletconnect' => 'Connect 400+ wallets securely',
      _ => '',
    };
  }

  Future<void> _handleConnect() async {
    if (_selectedWalletType == 'private_key') {
      await _connectWithPrivateKey();
    } else if (_selectedWalletType != null) {
      await _connectWithExternalWallet(_selectedWalletType!);
    }
  }
}

class MainScaffold extends StatefulWidget {
  final AppStateService appState;
  final VoidCallback onSignOut;
  final String? walletType;

  const MainScaffold({
    super.key,
    required this.appState,
    required this.onSignOut,
    required this.walletType,
  });

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _selectedIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardPage(appState: widget.appState),
      ExplorePage(appState: widget.appState),
      TransactionPage(appState: widget.appState),
      ProfilePage(
        appState: widget.appState,
        onSignOut: widget.onSignOut,
        walletType: widget.walletType,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        onDestinationSelected: (int index) {
          setState(() => _selectedIndex = index);
        },
        selectedIndex: _selectedIndex,
        destinations: const [
          NavigationDestination(
            selectedIcon: Icon(Icons.home),
            icon: Icon(Icons.home_outlined),
            label: 'Dashboard',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.explore),
            icon: Icon(Icons.explore_outlined),
            label: 'Explore',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.swap_horiz),
            icon: Icon(Icons.swap_horiz_outlined),
            label: 'Trade',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.person),
            icon: Icon(Icons.person_outlined),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
