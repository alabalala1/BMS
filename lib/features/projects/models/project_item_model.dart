class ProjectItemModel {
  final String id;
  final String projectId;
  final String? catalogItemId;
  final String? customName;
  final double qty;
  final double unitCost;
  final double totalCost;
  final String? supplierId;
  final String? invoiceNumber;
  final String? purchaseDate;
  final int isReceived;
  final String syncStatus;
  final String? updatedAt;

  ProjectItemModel({
    required this.id,
    required this.projectId,
    this.catalogItemId,
    this.customName,
    required this.qty,
    required this.unitCost,
    required this.totalCost,
    this.supplierId,
    this.invoiceNumber,
    this.purchaseDate,
    this.isReceived = 0,
    this.syncStatus = 'pending_insert',
    this.updatedAt,
  });

  String get itemName => customName ?? 'عنصر غير محدد';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_id': projectId,
      'catalog_item_id': catalogItemId,
      'custom_name': customName,
      'qty': qty,
      'buy_price': unitCost,
      'sync_status': syncStatus,
      'updated_at': updatedAt,
    };
  }

  factory ProjectItemModel.fromMap(Map<String, dynamic> map) {
    return ProjectItemModel(
      id: map['id'],
      projectId: map['project_id'],
      catalogItemId: map['catalog_item_id'],
      customName: map['custom_name'],
      qty: map['qty'] is int ? (map['qty'] as int).toDouble() : map['qty'],
      unitCost: map['buy_price'] is int ? (map['buy_price'] as int).toDouble() : (map['buy_price'] ?? 0.0),
      totalCost: (map['qty'] is int ? (map['qty'] as int).toDouble() : map['qty']) * (map['buy_price'] is int ? (map['buy_price'] as int).toDouble() : (map['buy_price'] ?? 0.0)),
      syncStatus: map['sync_status'] ?? 'synced',
      updatedAt: map['updated_at'],
    );
  }
}
