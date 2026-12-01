class ProjectModel {
  final double? budget;
  final String id;
  final String clientId;
  final String name;
  final String status;
  final String? notes;
  final String syncStatus;
  final String? createdAt;
  final String? timelineStartDate;
  final String? timelineEndDate;
  final String? timelineType;
  final String? excludedDays;

  ProjectModel({
    this.budget,
    required this.id,
    required this.clientId,
    required this.name,
    this.status = 'lead',
    this.notes,
    this.syncStatus = 'pending_insert',
    this.createdAt,
    this.timelineStartDate,
    this.timelineEndDate,
    this.timelineType,
    this.excludedDays,
  });

  Map<String, dynamic> toMap() {
    return {
      'budget': budget,
      'id': id,
      'client_id': clientId,
      'name': name,
      'status': status,
      'notes': notes,
      'sync_status': syncStatus,
      'created_at': createdAt,
      'timeline_start_date': timelineStartDate,
      'timeline_end_date': timelineEndDate,
      'timeline_type': timelineType,
      'excluded_days': excludedDays,
    };
  }

  factory ProjectModel.fromMap(Map<String, dynamic> map) {
    return ProjectModel(
      budget: (map['budget'] as num?)?.toDouble(),
      id: map['id'],
      clientId: map['client_id'],
      name: map['name'],
      status: map['status'] ?? 'lead',
      notes: map['notes'],
      syncStatus: map['sync_status'] ?? 'synced',
      createdAt: map['created_at'],
      timelineStartDate: map['timeline_start_date'],
      timelineEndDate: map['timeline_end_date'],
      timelineType: map['timeline_type'],
      excludedDays: map['excluded_days'],
    );
  }
}

