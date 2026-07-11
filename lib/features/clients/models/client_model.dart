class ClientModel {
  final String id;
  final String name;
  final String? phone;
  final String? company;
  final String syncStatus;
  final String? createdAt;
  final String? updatedAt;

  ClientModel({
    required this.id,
    required this.name,
    this.phone,
    this.company,
    this.syncStatus = 'pending_insert',
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'company': company,
      'sync_status': syncStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory ClientModel.fromMap(Map<String, dynamic> map) {
    return ClientModel(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      company: map['company'],
      syncStatus: map['sync_status'] ?? 'synced',
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }

  ClientModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? company,
    String? syncStatus,
    String? createdAt,
    String? updatedAt,
  }) {
    return ClientModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      company: company ?? this.company,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
