class InvoiceModel {
  final String id;
  final String currency;
  final String projectId;
  final String? quoteId;
  final double totalAmount;
  final String status;
  final String? dueDate;
  final double discount;
  final String? notes;
  final String syncStatus;
  final String? createdAt;
  final String? updatedAt;
  double paidAmount;

  InvoiceModel({
    required this.id,
    this.currency = '',
    required this.projectId,
    this.quoteId,
    required this.totalAmount,
    this.status = 'unpaid',
    this.dueDate,
    this.discount = 0.0,
    this.notes,
    this.syncStatus = 'pending_insert',
    this.createdAt,
    this.updatedAt,
    this.paidAmount = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_id': projectId, 'currency': currency,
      'quote_id': quoteId,
      'total_amount': totalAmount,
      'status': status,
      'due_date': dueDate,
      'discount': discount,
      'notes': notes,
      'sync_status': syncStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory InvoiceModel.fromMap(Map<String, dynamic> map) {
    return InvoiceModel(
      id: map['id'],
      projectId: map['project_id'], currency: map['currency'] ?? '',
      quoteId: map['quote_id'],
      totalAmount: map['total_amount'] is int ? (map['total_amount'] as int).toDouble() : map['total_amount'],
      status: map['status'] ?? 'unpaid',
      dueDate: map['due_date'],
      discount: map['discount'] is int ? (map['discount'] as int).toDouble() : (map['discount'] ?? 0.0),
      notes: map['notes'],
      syncStatus: map['sync_status'] ?? 'synced',
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }
}

class InvoiceItemModel {
  final String id;
  final String invoiceId;
  final String? catalogItemId;
  final String? customName;
  final double qty;
  final double unitCost;
  final double unitPrice;
  final String syncStatus;
  final String? updatedAt;

  InvoiceItemModel({
    required this.id,
    required this.invoiceId,
    this.catalogItemId,
    this.customName,
    required this.qty,
    this.unitCost = 0.0,
    required this.unitPrice,
    this.syncStatus = 'pending_insert',
    this.updatedAt,
  });

  String get itemName => customName ?? 'عنصر غير محدد';
  double get total => qty * unitPrice;
  double get quantity => qty;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'catalog_item_id': catalogItemId,
      'custom_name': customName,
      'qty': qty,
      'unit_cost': unitCost,
      'unit_price': unitPrice,
      'sync_status': syncStatus,
      'updated_at': updatedAt,
    };
  }

  factory InvoiceItemModel.fromMap(Map<String, dynamic> map) {
    return InvoiceItemModel(
      id: map['id'],
      invoiceId: map['invoice_id'],
      catalogItemId: map['catalog_item_id'],
      customName: map['custom_name'],
      qty: map['qty'] is int ? (map['qty'] as int).toDouble() : (map['qty'] ?? 1.0),
      unitCost: map['unit_cost'] is int ? (map['unit_cost'] as int).toDouble() : (map['unit_cost'] ?? 0.0),
      unitPrice: map['unit_price'] is int ? (map['unit_price'] as int).toDouble() : (map['unit_price'] ?? 0.0),
      syncStatus: map['sync_status'] ?? 'synced',
      updatedAt: map['updated_at'],
    );
  }
}

