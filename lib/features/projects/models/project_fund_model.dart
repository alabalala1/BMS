class ProjectFundModel {
  final String id;
  final String projectId;
  final double amount;
  final String fundType;
  final String source;
  final String? lenderName;
  final int isRepaid;
  final String syncStatus;
  final String? createdAt;
  final String? updatedAt;

  ProjectFundModel({
    required this.id,
    required this.projectId,
    required this.amount,
    required this.fundType,
    this.source = 'external',
    this.lenderName,
    this.isRepaid = 0,
    this.syncStatus = 'pending_insert',
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_id': projectId,
      'amount': amount,
      'fund_type': fundType,
      'source': source,
      'lender_name': lenderName,
      'is_repaid': isRepaid,
      'sync_status': syncStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory ProjectFundModel.fromMap(Map<String, dynamic> map) {
    return ProjectFundModel(
      id: map['id'],
      projectId: map['project_id'],
      amount: map['amount'] is int ? (map['amount'] as int).toDouble() : map['amount'],
      fundType: map['fund_type'],
      source: map['source'] ?? 'external',
      lenderName: map['lender_name'],
      isRepaid: map['is_repaid'] ?? 0,
      syncStatus: map['sync_status'] ?? 'synced',
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }
}
