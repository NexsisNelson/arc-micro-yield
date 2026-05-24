import 'package:http/http.dart';
import 'package:web3dart/web3dart.dart';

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

  /// Closes the underlying RPC client.
  void dispose() {
    client.dispose();
  }
}
