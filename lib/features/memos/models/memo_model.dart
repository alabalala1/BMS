class MemoModel {
  final String id;
  final String title;
  final String? toName;
  final String? content;
  final String? date;
  final String? syncStatus;
  final String? createdAt;

  MemoModel({
    required this.id,
    required this.title,
    this.toName,
    this.content,
    this.date,
    this.syncStatus,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'to_name': toName,
      'content': content,
      'date': date,
      'sync_status': syncStatus ?? 'pending_insert',
      'created_at': createdAt ?? DateTime.now().toIso8601String(),
    };
  }

  factory MemoModel.fromMap(Map<String, dynamic> map) {
    return MemoModel(
      id: map['id'],
      title: map['title'],
      toName: map['to_name'],
      content: map['content'],
      date: map['date'],
      syncStatus: map['sync_status'],
      createdAt: map['created_at'],
    );
  }
}
