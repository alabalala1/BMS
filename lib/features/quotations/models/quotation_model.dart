class QuotationModel {
  final String id;
  final String currency;
  final String? quoteDate;
  final String projectId;
  final String status;
  final int isActive;
  final double discount;
  final String? notes;
  final String syncStatus;
  final String? createdAt;
  final String? updatedAt;
  
  // Computed property
  final double calculatedTotal;

  QuotationModel({
    required this.id,
    this.currency = '', this.quoteDate,
    required this.projectId,
    this.status = 'draft',
    this.isActive = 1,
    this.discount = 0.0,
    this.notes,
    this.syncStatus = 'pending_insert',
    this.createdAt,
    this.updatedAt,
    this.calculatedTotal = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_id': projectId,
      'currency': currency, 'quote_date': quoteDate,
      'status': status,
      'is_active': isActive,
      'discount': discount,
      'notes': notes,
      'sync_status': syncStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory QuotationModel.fromMap(Map<String, dynamic> map) {
    return QuotationModel(
      id: map['id'],
      projectId: map['project_id'],
      currency: map['currency'] ?? '', quoteDate: map['quote_date'],
      status: map['status'] ?? 'draft',
      isActive: map['is_active'] ?? 1,
      discount: map['discount'] is int ? (map['discount'] as int).toDouble() : (map['discount'] ?? 0.0),
      notes: map['notes'],
      syncStatus: map['sync_status'] ?? 'synced',
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
      calculatedTotal: map['calculated_total'] != null 
          ? (map['calculated_total'] is int ? (map['calculated_total'] as int).toDouble() : map['calculated_total'])
          : 0.0,
    );
  }
}

class QuotationItemModel {
  final String id;
  final String quoteId;
  final String? catalogItemId;
  final String? customName;
  final String unit;
  final double itemDiscount;
  final double qty;
  final double unitCost;
  final double markupPercent;
  final double unitPrice;
  final String? notes;
  final String syncStatus;
  final String? updatedAt;

  QuotationItemModel({
    required this.id,
    required this.quoteId,
    this.catalogItemId,
    this.customName,
    this.unit = 'حبة', this.itemDiscount = 0,
    required this.qty,
    required this.unitCost,
    this.markupPercent = 0.0,
    required this.unitPrice,
    this.notes,
    this.syncStatus = 'pending_insert',
    this.updatedAt,
  });
  
  String get itemName => customName ?? 'عنصر غير محدد';
  double get total => (qty * unitPrice - itemDiscount).clamp(0, double.infinity).toDouble();
  double get quantity => qty;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'quote_id': quoteId,
      'catalog_item_id': catalogItemId,
      'custom_name': customName,
      'qty': qty, 'unit': unit, 'item_discount': itemDiscount,
      'unit_cost': unitCost,
      'markup_percent': markupPercent,
      'unit_price': unitPrice,
      'notes': notes,
      'sync_status': syncStatus,
      'updated_at': updatedAt,
    };
  }

  factory QuotationItemModel.fromMap(Map<String, dynamic> map) {
    return QuotationItemModel(
      id: map['id'],
      quoteId: map['quote_id'],
      unit: map['unit'] ?? 'حبة', itemDiscount: (map['item_discount'] as num?)?.toDouble() ?? 0,
      catalogItemId: map['catalog_item_id'],
      customName: map['custom_name'],
      qty: map['qty'] is int ? (map['qty'] as int).toDouble() : map['qty'],
      unitCost: map['unit_cost'] is int ? (map['unit_cost'] as int).toDouble() : map['unit_cost'],
      markupPercent: map['markup_percent'] is int ? (map['markup_percent'] as int).toDouble() : (map['markup_percent'] ?? 0.0),
      unitPrice: map['unit_price'] is int ? (map['unit_price'] as int).toDouble() : map['unit_price'],
      notes: map['notes'],
      syncStatus: map['sync_status'] ?? 'synced',
      updatedAt: map['updated_at'],
    );
  }
}

