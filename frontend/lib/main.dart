import 'package:flutter/material.dart';
import 'package:web3dart/web3dart.dart';

import 'services/arc_service.dart';

/// Arc Network testnet RPC endpoint used by the app.
const String arcRpcUrl = 'https://rpc.testnet.arc.network';

/// Arc USDC wrapper address on Arc testnet.
const String arcUsdcAddress = '0x3600000000000000000000000000000000000000';

void main() {
  runApp(const ArcMicroYieldApp());
}

class ArcMicroYieldApp extends StatelessWidget {
  const ArcMicroYieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arc Micro-Yield',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _privateKeyController = TextEditingController();
  final TextEditingController _vaultAddressController = TextEditingController();
  final TextEditingController _strategyManagerAddressController =
      TextEditingController();

  ArcService? _arcService;
  bool _isLoading = false;
  bool _isConnected = false;
  String _status = 'Not connected';
  String _accountAddress = '';
  String _nativeBalance = '';
  String _tokenBalance = '';
  String _tokenDetails = '';
  String _networkId = '';

  @override
  void dispose() {
    _privateKeyController.dispose();
    _vaultAddressController.dispose();
    _strategyManagerAddressController.dispose();
    _arcService?.dispose();
    super.dispose();
  }

  /// Connects to the Arc testnet using the provided private key.
  ///
  /// This method reads the key from the text field, creates an ArcService
  /// instance, retrieves the native balance and USDC token info, then updates
  /// the UI state with the loaded account details.
  Future<void> _connect() async {
    final privateKey = _privateKeyController.text.trim();
    if (privateKey.isEmpty) {
      setState(() {
        _status = 'Enter a private key to connect.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _status = 'Connecting to Arc Testnet...';
    });

    try {
      final service = ArcService(rpcUrl: arcRpcUrl);
      final credentials = service.credentialsFromPrivateKey(privateKey);
      final address = await service.addressFromPrivateKey(privateKey);
      final nativeBalance = await service.getNativeBalance(address);
      final tokenInfo = await service.getERC20TokenInfo(
        EthereumAddress.fromHex(arcUsdcAddress),
        address,
      );
      final networkId = await service.getChainId();

      setState(() {
        _arcService = service;
        _isConnected = true;
        _status = 'Connected to Arc Testnet';
        _accountAddress = address.hex;
        _nativeBalance = (nativeBalance.getValueInUnit(
          EtherUnit.ether,
        )).toStringAsFixed(6);
        _tokenBalance =
            (tokenInfo.balance / BigInt.from(10).pow(tokenInfo.decimals))
                .toString();
        _tokenDetails =
            '${tokenInfo.name} (${tokenInfo.symbol}) • ${tokenInfo.decimals} decimals';
        _networkId = networkId;
      });
    } catch (error) {
      setState(() {
        _status = 'Connection failed: ${error.toString()}';
        _isConnected = false;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Refreshes the current account balances from Arc Testnet.
  ///
  /// This uses the already-connected ArcService instance and updates the
  /// native balance and USDC token balance in the UI.
  Future<void> _refresh() async {
    if (!_isConnected || _arcService == null || _accountAddress.isEmpty) {
      setState(() {
        _status = 'Connect before refreshing balances.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _status = 'Refreshing balances...';
    });

    try {
      final address = EthereumAddress.fromHex(_accountAddress);
      final nativeBalance = await _arcService!.getNativeBalance(address);
      final tokenInfo = await _arcService!.getERC20TokenInfo(
        EthereumAddress.fromHex(arcUsdcAddress),
        address,
      );
      setState(() {
        _nativeBalance = nativeBalance
            .getValueInUnit(EtherUnit.ether)
            .toStringAsFixed(6);
        _tokenBalance =
            (tokenInfo.balance / BigInt.from(10).pow(tokenInfo.decimals))
                .toString();
        _tokenDetails =
            '${tokenInfo.name} (${tokenInfo.symbol}) • ${tokenInfo.decimals} decimals';
        _status = 'Balances refreshed';
      });
    } catch (error) {
      setState(() {
        _status = 'Refresh failed: ${error.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Arc Micro-Yield'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Arc Micro-Yield Dashboard',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Connect with a private key for a local wallet experience, then fetch balances and inspect the Arc USDC wrapper.',
              style: TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 24),
            _buildConnectionCard(),
            const SizedBox(height: 20),
            _buildAccountCard(),
            const SizedBox(height: 20),
            _buildContractCard(),
            const SizedBox(height: 20),
            _buildQuickActions(),
            const SizedBox(height: 20),
            Text(
              'Status: $_status',
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Wallet Connection',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _privateKeyController,
              decoration: const InputDecoration(
                labelText: 'Private key',
                hintText: '0x...',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isLoading ? null : _connect,
              child: Text(_isConnected ? 'Reconnect' : 'Connect'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Wallet Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _summaryText(
              'Network ID',
              _networkId.isEmpty ? '5042002' : _networkId,
            ),
            const SizedBox(height: 8),
            _summaryText(
              'Account',
              _accountAddress.isEmpty ? 'Not connected' : _accountAddress,
            ),
            const SizedBox(height: 8),
            _summaryText(
              'Native balance',
              _nativeBalance.isEmpty ? '—' : '$_nativeBalance USDC',
            ),
            const SizedBox(height: 8),
            _summaryText(
              'USDC',
              _tokenBalance.isEmpty ? '—' : '$_tokenBalance',
            ),
            const SizedBox(height: 8),
            _summaryText(
              'Token info',
              _tokenDetails.isEmpty ? 'Arc USDC wrapper' : _tokenDetails,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isLoading || !_isConnected ? null : _refresh,
              child: const Text('Refresh balances'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContractCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Contract Configuration',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _summaryText('RPC endpoint', arcRpcUrl),
            const SizedBox(height: 8),
            _summaryText('USDC ERC-20', arcUsdcAddress),
            const SizedBox(height: 8),
            TextField(
              controller: _vaultAddressController,
              decoration: const InputDecoration(
                labelText: 'Vault address',
                hintText: 'Enter deployed MicroYieldVault address',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _strategyManagerAddressController,
              decoration: const InputDecoration(
                labelText: 'StrategyManager address',
                hintText: 'Enter deployed StrategyManager address',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        ElevatedButton(
          onPressed: _isConnected ? _refresh : null,
          child: const Text('Refresh status'),
        ),
        ElevatedButton(
          onPressed: () {},
          child: const Text('View contract ABI'),
        ),
      ],
    );
  }

  Widget _summaryText(String label, String value) {
    return RichText(
      text: TextSpan(
        text: '$label: ',
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
        children: [
          TextSpan(
            text: value,
            style: const TextStyle(
              fontWeight: FontWeight.normal,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
