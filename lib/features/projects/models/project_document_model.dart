class ProjectDocumentModel {
  final String id;
  final String projectId;
  final String documentType;
  final String title;
  final String content;
  final String? documentDate;
  final String? addressedTo;
  final String syncStatus;
  final String? createdAt;
  final String? updatedAt;

  ProjectDocumentModel({
    required this.id,
    required this.projectId,
    this.documentType = 'general',
    required this.title,
    required this.content,
    this.documentDate,
    this.addressedTo,
    this.syncStatus = 'pending_insert',
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_id': projectId,
      'document_type': documentType,
      'title': title,
      'content': content,
      'document_date': documentDate,
      'addressed_to': addressedTo,
      'sync_status': syncStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory ProjectDocumentModel.fromMap(Map<String, dynamic> map) {
    return ProjectDocumentModel(
      id: map['id'],
      projectId: map['project_id'],
      documentType: map['document_type'] ?? 'general',
      title: map['title'],
      content: map['content'] ?? '',
      documentDate: map['document_date'],
      addressedTo: map['addressed_to'],
      syncStatus: map['sync_status'] ?? 'synced',
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }
}
