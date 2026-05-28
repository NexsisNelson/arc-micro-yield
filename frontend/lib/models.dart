/*
 * models.dart
 * Data models used across the Real World Arc Flutter app.
 * - AssetAllocation: describes an asset class and its metadata
 * - Transaction: simple ledger entry for deposits/withdrawals
 * - HistoricalDataPoint: date + balance for charts
 * - DashboardState: aggregate UI state for the dashboard
 *
 * Keep models simple and serializable (toJson/fromJson) for persistence
 * and potential RPC payloads.
 */

class AssetAllocation {
  final String name;
  final double percentage;
  final String issuer;
  final String symbol;
  final String maturityDate;
  final String contractAddress;
  final String arcscanUrl;
  final double apy;

  AssetAllocation({
    required this.name,
    required this.percentage,
    required this.issuer,
    required this.symbol,
    required this.maturityDate,
    required this.contractAddress,
    required this.arcscanUrl,
    required this.apy,
  });

  factory AssetAllocation.fromJson(Map<String, dynamic> json) {
    return AssetAllocation(
      name: json['name'] as String,
      percentage: (json['percentage'] as num).toDouble(),
      issuer: json['issuer'] as String,
      symbol: json['symbol'] as String,
      maturityDate: json['maturityDate'] as String,
      contractAddress: json['contractAddress'] as String,
      arcscanUrl: json['arcscanUrl'] as String,
      apy: (json['apy'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'percentage': percentage,
    'issuer': issuer,
    'symbol': symbol,
    'maturityDate': maturityDate,
    'contractAddress': contractAddress,
    'arcscanUrl': arcscanUrl,
    'apy': apy,
  };
}

class Transaction {
  final String id;
  final String type; // 'deposit' or 'withdraw'
  final double amount;
  final String status; // 'pending', 'completed', 'failed'
  final DateTime timestamp;
  final String? txHash;
  final String usdcAmount;
  final String vaultShares;

  Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.status,
    required this.timestamp,
    this.txHash,
    required this.usdcAmount,
    required this.vaultShares,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      type: json['type'] as String,
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      txHash: json['txHash'] as String?,
      usdcAmount: json['usdcAmount'] as String,
      vaultShares: json['vaultShares'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'amount': amount,
    'status': status,
    'timestamp': timestamp.toIso8601String(),
    'txHash': txHash,
    'usdcAmount': usdcAmount,
    'vaultShares': vaultShares,
  };
}

class HistoricalDataPoint {
  final DateTime date;
  final double balance;

  HistoricalDataPoint({required this.date, required this.balance});
}

class DashboardState {
  final double totalBalance;
  final double? nativeBalance;
  final double globalTvl;
  final double poolNetApy;
  final double compoundedYield; // Current yield value
  final List<AssetAllocation> assetAllocations;
  final List<Transaction> transactions;
  final List<HistoricalDataPoint> historicalData;
  final String walletAddress;
  final bool isConnected;
  final bool isLoading;
  final String? error;

  DashboardState({
    required this.totalBalance,
    this.nativeBalance,
    required this.globalTvl,
    required this.poolNetApy,
    required this.compoundedYield,
    required this.assetAllocations,
    required this.transactions,
    required this.historicalData,
    required this.walletAddress,
    required this.isConnected,
    required this.isLoading,
    this.error,
  });

  DashboardState copyWith({
    double? totalBalance,
    double? nativeBalance,
    double? globalTvl,
    double? poolNetApy,
    double? compoundedYield,
    List<AssetAllocation>? assetAllocations,
    List<Transaction>? transactions,
    List<HistoricalDataPoint>? historicalData,
    String? walletAddress,
    bool? isConnected,
    bool? isLoading,
    String? error,
  }) {
    return DashboardState(
      totalBalance: totalBalance ?? this.totalBalance,
      nativeBalance: nativeBalance ?? this.nativeBalance,
      globalTvl: globalTvl ?? this.globalTvl,
      poolNetApy: poolNetApy ?? this.poolNetApy,
      compoundedYield: compoundedYield ?? this.compoundedYield,
      assetAllocations: assetAllocations ?? this.assetAllocations,
      transactions: transactions ?? this.transactions,
      historicalData: historicalData ?? this.historicalData,
      walletAddress: walletAddress ?? this.walletAddress,
      isConnected: isConnected ?? this.isConnected,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
