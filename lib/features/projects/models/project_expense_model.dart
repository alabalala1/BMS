class ProjectExpenseModel {
  final String id;
  final String projectId;
  final String description;
  final double amount;
  final String type;
  final String syncStatus;
  final String? createdAt;
  final String? updatedAt;

  ProjectExpenseModel({
    required this.id,
    required this.projectId,
    required this.description,
    required this.amount,
    required this.type,
    this.syncStatus = 'pending_insert',
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_id': projectId,
      'description': description,
      'amount': amount,
      'type': type,
      'sync_status': syncStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory ProjectExpenseModel.fromMap(Map<String, dynamic> map) {
    return ProjectExpenseModel(
      id: map['id'],
      projectId: map['project_id'],
      description: map['description'],
      amount: map['amount'] is int ? (map['amount'] as int).toDouble() : map['amount'],
      type: map['type'],
      syncStatus: map['sync_status'] ?? 'synced',
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }
}
