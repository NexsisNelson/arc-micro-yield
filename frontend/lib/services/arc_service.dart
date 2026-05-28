import 'dart:math' show pow;
import 'package:web3dart/web3dart.dart';
import 'package:http/http.dart';

/// A simple container for on-chain ERC-20 token metadata and balance data.
class ERC20TokenInfo {
  ERC20TokenInfo({
    required this.name,
    required this.symbol,
    required this.decimals,
    required this.balance,
  });

  final String name;
  final String symbol;
  final int decimals;
  final BigInt balance;
}

/// A simple wrapper around a web3 JSON-RPC client for Arc Testnet.
///
/// Provides helper methods for private-key-based account access, native balance
/// reads, and ERC-20 token queries.
class ArcService {
  ArcService({required this.rpcUrl}) : client = Web3Client(rpcUrl, Client());

  final String rpcUrl;
  final Web3Client client;

  /// ERC-20 ABI used for token metadata and balance lookups.
  static const String _erc20Abi = '''[
    {"constant":true,"inputs":[],"name":"name","outputs":[{"name":"","type":"string"}],"type":"function"},
    {"constant":true,"inputs":[],"name":"symbol","outputs":[{"name":"","type":"string"}],"type":"function"},
    {"constant":true,"inputs":[],"name":"decimals","outputs":[{"name":"","type":"uint8"}],"type":"function"},
    {"constant":true,"inputs":[{"name":"account","type":"address"}],"name":"balanceOf","outputs":[{"name":"","type":"uint256"}],"type":"function"}
  ]''';

  DeployedContract _erc20Contract(EthereumAddress address) {
    return DeployedContract(ContractAbi.fromJson(_erc20Abi, 'ERC20'), address);
  }

  /// Normalizes a private key string by stripping a leading 0x prefix.
  String normalizePrivateKey(String privateKey) {
    final trimmed = privateKey.trim();
    if (trimmed.startsWith('0x')) return trimmed.substring(2);
    return trimmed;
  }

  /// Creates web3 credentials from a private key.
  Credentials credentialsFromPrivateKey(String privateKey) {
    final normalized = normalizePrivateKey(privateKey);
    return EthPrivateKey.fromHex(normalized);
  }

  /// Returns the Ethereum address for the account controlled by [privateKey].
  Future<EthereumAddress> addressFromPrivateKey(String privateKey) async {
    final credentials = credentialsFromPrivateKey(privateKey);
    return credentials.address;
  }

  /// Fetches the native chain balance for [owner].
  Future<EtherAmount> getNativeBalance(EthereumAddress owner) {
    return client.getBalance(owner);
  }

  /// Reads ERC-20 token metadata and balance from [tokenAddress] for [owner].
  Future<ERC20TokenInfo> getERC20TokenInfo(
    EthereumAddress tokenAddress,
    EthereumAddress owner,
  ) async {
    final contract = _erc20Contract(tokenAddress);
    final name = await client.call(
      contract: contract,
      function: contract.function('name'),
      params: [],
    );
    final symbol = await client.call(
      contract: contract,
      function: contract.function('symbol'),
      params: [],
    );
    final decimals = await client.call(
      contract: contract,
      function: contract.function('decimals'),
      params: [],
    );
    final balance = await client.call(
      contract: contract,
      function: contract.function('balanceOf'),
      params: [owner],
    );

    return ERC20TokenInfo(
      name: name.first as String,
      symbol: symbol.first as String,
      decimals: (decimals.first as BigInt).toInt(),
      balance: balance.first as BigInt,
    );
  }

  /// Returns the chain ID for the connected RPC network.
  Future<String> getChainId() async {
    final networkId = await client.getNetworkId();
    return networkId.toString();
  }

  /// Fetches native token balance for the given address
  /// Returns balance in Wei (need to divide by 1e18 for display)
  Future<BigInt> getNativeTokenBalance(EthereumAddress address) async {
    final balance = await getNativeBalance(address);
    return balance.getInWei;
  }

  /// Fetches USDC balance for the given address on Arc
  /// USDC has 6 decimals, so divide result by 1e6 for display
  Future<double> getUsdcBalance(
    EthereumAddress address, {
    String usdcAddress = '0x3600000000000000000000000000000000000000',
  }) async {
    try {
      final tokenAddr = EthereumAddress.fromHex(usdcAddress);
      final tokenInfo = await getERC20TokenInfo(tokenAddr, address);
      return tokenInfo.balance.toDouble() / pow(10, tokenInfo.decimals);
    } catch (e) {
      throw Exception('Failed to fetch USDC balance: $e');
    }
  }

  /// Fetches both native and USDC balances
  /// Returns a map with 'native' and 'usdc' keys
  Future<Map<String, double>> getAllBalances(
    EthereumAddress address, {
    String usdcAddress = '0x3600000000000000000000000000000000000000',
  }) async {
    try {
      final nativeBalance = await getNativeTokenBalance(address);
      final usdcBalance = await getUsdcBalance(address, usdcAddress: usdcAddress);
      
      return {
        'native': nativeBalance.toDouble() / 1e18,
        'usdc': usdcBalance,
      };
    } catch (e) {
      throw Exception('Failed to fetch balances: $e');
    }
  }

  /// Closes the underlying RPC client.
  void dispose() {
    client.dispose();
  }
}
