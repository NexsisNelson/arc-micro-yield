/*
 * vault_service.dart
 * Handles interactions with the MicroYieldVault smart contract.
 * Fetches live data: totalAssets (TVL), balanceOf (user shares), APY from strategies
 * Constructs contract calls for deposit/withdraw with proper encoding
 */

import 'dart:typed_data';

import 'package:web3dart/web3dart.dart';
import '../models.dart';

class VaultService {
  final Web3Client rpcClient;
  final String vaultAddress;
  final String usdcAddress;

  // Contract ABIs (encoded as JSON strings)
  static const String erc4626Abi = '''[
    {
      "constant": true,
      "inputs": [],
      "name": "totalAssets",
      "outputs": [{"name": "", "type": "uint256"}],
      "type": "function"
    },
    {
      "constant": true,
      "inputs": [{"name": "account", "type": "address"}],
      "name": "balanceOf",
      "outputs": [{"name": "", "type": "uint256"}],
      "type": "function"
    },
    {
      "constant": true,
      "inputs": [{"name": "assets", "type": "uint256"}],
      "name": "convertToShares",
      "outputs": [{"name": "", "type": "uint256"}],
      "type": "function"
    },
    {
      "constant": true,
      "inputs": [{"name": "shares", "type": "uint256"}],
      "name": "convertToAssets",
      "outputs": [{"name": "", "type": "uint256"}],
      "type": "function"
    },
    {
      "constant": false,
      "inputs": [
        {"name": "assets", "type": "uint256"},
        {"name": "receiver", "type": "address"}
      ],
      "name": "deposit",
      "outputs": [{"name": "shares", "type": "uint256"}],
      "type": "function"
    },
    {
      "constant": false,
      "inputs": [
        {"name": "shares", "type": "uint256"},
        {"name": "receiver", "type": "address"}
      ],
      "name": "redeem",
      "outputs": [{"name": "assets", "type": "uint256"}],
      "type": "function"
    }
  ]''';

  static const String erc20Abi = '''[
    {
      "constant": true,
      "inputs": [{"name": "account", "type": "address"}],
      "name": "balanceOf",
      "outputs": [{"name": "", "type": "uint256"}],
      "type": "function"
    },
    {
      "constant": false,
      "inputs": [
        {"name": "spender", "type": "address"},
        {"name": "amount", "type": "uint256"}
      ],
      "name": "approve",
      "outputs": [{"name": "", "type": "bool"}],
      "type": "function"
    }
  ]''';

  VaultService({
    required this.rpcClient,
    required this.vaultAddress,
    required this.usdcAddress,
  });

  /// Fetch total assets in vault (TVL)
  Future<BigInt> getTotalAssets() async {
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(erc4626Abi, 'MicroYieldVault'),
        EthereumAddress.fromHex(vaultAddress),
      );

      final function = contract.function('totalAssets');
      final result = await rpcClient.call(
        contract: contract,
        function: function,
        params: [],
      );

      return result[0] as BigInt;
    } catch (e) {
      throw Exception('Failed to fetch total assets: $e');
    }
  }

  /// Fetch user's vault share balance
  Future<BigInt> getUserShares(String userAddress) async {
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(erc4626Abi, 'MicroYieldVault'),
        EthereumAddress.fromHex(vaultAddress),
      );

      final function = contract.function('balanceOf');
      final result = await rpcClient.call(
        contract: contract,
        function: function,
        params: [EthereumAddress.fromHex(userAddress)],
      );

      return result[0] as BigInt;
    } catch (e) {
      throw Exception('Failed to fetch user shares: $e');
    }
  }

  /// Convert USDC amount to vault shares
  Future<BigInt> convertToShares(BigInt usdcAmount) async {
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(erc4626Abi, 'MicroYieldVault'),
        EthereumAddress.fromHex(vaultAddress),
      );

      final function = contract.function('convertToShares');
      final result = await rpcClient.call(
        contract: contract,
        function: function,
        params: [usdcAmount],
      );

      return result[0] as BigInt;
    } catch (e) {
      throw Exception('Failed to convert to shares: $e');
    }
  }

  /// Convert vault shares to USDC amount
  Future<BigInt> convertToAssets(BigInt shares) async {
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(erc4626Abi, 'MicroYieldVault'),
        EthereumAddress.fromHex(vaultAddress),
      );

      final function = contract.function('convertToAssets');
      final result = await rpcClient.call(
        contract: contract,
        function: function,
        params: [shares],
      );

      return result[0] as BigInt;
    } catch (e) {
      throw Exception('Failed to convert to assets: $e');
    }
  }

  /// Fetch user's USDC balance
  Future<BigInt> getUserUsdcBalance(String userAddress) async {
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(erc20Abi, 'USDC'),
        EthereumAddress.fromHex(usdcAddress),
      );

      final function = contract.function('balanceOf');
      final result = await rpcClient.call(
        contract: contract,
        function: function,
        params: [EthereumAddress.fromHex(userAddress)],
      );

      return result[0] as BigInt;
    } catch (e) {
      throw Exception('Failed to fetch USDC balance: $e');
    }
  }

  /// Build deposit transaction (requires signing)
  /// Returns transaction data that can be signed and sent
  Future<Uint8List> buildDepositTransaction({
    required String userAddress,
    required BigInt usdcAmount,
  }) async {
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(erc4626Abi, 'MicroYieldVault'),
        EthereumAddress.fromHex(vaultAddress),
      );

      final function = contract.function('deposit');

      // Encode function call
      final encodedFunctionCall = function.encodeCall([
        usdcAmount,
        EthereumAddress.fromHex(userAddress),
      ]);

      return encodedFunctionCall;
    } catch (e) {
      throw Exception('Failed to build deposit transaction: $e');
    }
  }

  /// Build withdraw transaction (redeem)
  /// Returns transaction data that can be signed and sent
  Future<Uint8List> buildWithdrawTransaction({
    required String userAddress,
    required BigInt sharesToRedeem,
  }) async {
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(erc4626Abi, 'MicroYieldVault'),
        EthereumAddress.fromHex(vaultAddress),
      );

      final function = contract.function('redeem');

      // Encode function call
      final encodedFunctionCall = function.encodeCall([
        sharesToRedeem,
        EthereumAddress.fromHex(userAddress),
      ]);

      return encodedFunctionCall;
    } catch (e) {
      throw Exception('Failed to build withdraw transaction: $e');
    }
  }

  /// Build USDC approval transaction
  /// Allows vault to spend user's USDC
  Future<Uint8List> buildApproveTransaction({required BigInt amount}) async {
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(erc20Abi, 'USDC'),
        EthereumAddress.fromHex(usdcAddress),
      );

      final function = contract.function('approve');

      // Encode approval to vault contract
      final encodedFunctionCall = function.encodeCall([
        EthereumAddress.fromHex(vaultAddress),
        amount,
      ]);

      return encodedFunctionCall;
    } catch (e) {
      throw Exception('Failed to build approve transaction: $e');
    }
  }

  /// Calculate APY from asset allocations
  /// Real implementation would query strategy contracts
  double calculatePoolAPY(List<AssetAllocation> allocations) {
    double weightedApy = 0.0;
    for (final allocation in allocations) {
      weightedApy += (allocation.apy * allocation.percentage / 100.0);
    }
    return weightedApy;
  }
}
