class PaymentModel {
  final String id;
  final String invoiceId;
  final double amount;
  final String paymentMethod;
  final String? transactionId;
  final String? notes;
  final String? paymentDate;
  final String syncStatus;
  final String? updatedAt;

  PaymentModel({
    required this.id,
    required this.invoiceId,
    required this.amount,
    required this.paymentMethod,
    this.transactionId,
    this.notes,
    this.paymentDate,
    this.syncStatus = 'pending_insert',
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'amount': amount,
      'payment_method': paymentMethod,
      'transaction_id': transactionId,
      'notes': notes,
      'payment_date': paymentDate,
      'sync_status': syncStatus,
      'updated_at': updatedAt,
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map['id'],
      invoiceId: map['invoice_id'],
      amount: map['amount'] is int ? (map['amount'] as int).toDouble() : map['amount'],
      paymentMethod: map['payment_method'] ?? 'cash',
      transactionId: map['transaction_id'],
      notes: map['notes'],
      paymentDate: map['payment_date'],
      syncStatus: map['sync_status'] ?? 'synced',
      updatedAt: map['updated_at'],
    );
  }
}
