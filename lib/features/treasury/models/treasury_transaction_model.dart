class TreasuryTransactionModel {
  final String id;
  final String type; // 'deposit' or 'withdrawal'
  final double amount;
  final String? description;
  final String? transactionDate;
  final String syncStatus;

  TreasuryTransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    this.description,
    this.transactionDate,
    this.syncStatus = 'pending_insert',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_type': type,
      'amount': amount,
      'description': description,
      'transaction_date': transactionDate,
      'sync_status': syncStatus,
    };
  }

  factory TreasuryTransactionModel.fromMap(Map<String, dynamic> map) {
    return TreasuryTransactionModel(
      id: map['id'],
      type: map['transaction_type'] ?? map['type'] ?? 'deposit',
      amount: map['amount'] is int ? (map['amount'] as int).toDouble() : map['amount'],
      description: map['description'],
      transactionDate: map['transaction_date'],
      syncStatus: map['sync_status'] ?? 'synced',
    );
  }
}
