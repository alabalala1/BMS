class NetworkDevice {
  final int? id;
  final String projectId;
  final String ipAddress;
  final String? macAddress;
  final String? name;
  final String? make;
  final String? model;
  final String? hostname;
  final String? type;
  final String state;
  final String? firstSeen;
  // V2 Fields
  final String? physicalLocation;
  final String? username;
  final String? password;

  NetworkDevice({
    this.id,
    required this.projectId,
    required this.ipAddress,
    this.macAddress,
    this.name,
    this.make,
    this.model,
    this.hostname,
    this.type,
    required this.state,
    this.firstSeen,
    this.physicalLocation,
    this.username,
    this.password,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'projectId': projectId,
      'ipAddress': ipAddress,
      'macAddress': macAddress,
      'name': name,
      'make': make,
      'model': model,
      'hostname': hostname,
      'type': type,
      'state': state,
      'firstSeen': firstSeen,
      'physicalLocation': physicalLocation,
      'username': username,
      // Passwords are stored in OS secure storage, never in the SQLite row.
    };
  }

  factory NetworkDevice.fromMap(Map<String, dynamic> map) {
    return NetworkDevice(
      id: map['id'],
      projectId: map['projectId'],
      ipAddress: map['ipAddress'] ?? '',
      macAddress: map['macAddress'],
      name: map['name'],
      make: map['make'],
      model: map['model'],
      hostname: map['hostname'],
      type: map['type'],
      state: map['state'] ?? 'DOWN',
      firstSeen: map['firstSeen'],
      physicalLocation: map['physicalLocation'],
      username: map['username'],
      password: map['password'],
    );
  }

  // Factory to create from Fing JSON Map
  factory NetworkDevice.fromFingJson(Map<String, dynamic> json, String projectId) {
    return NetworkDevice(
      projectId: projectId,
      ipAddress: json['address'] ?? '',
      macAddress: json['hardware_address'],
      name: json['name'],
      make: json['make'],
      model: json['model'],
      hostname: json['hostname'],
      type: json['type'],
      state: json['state'] ?? 'DOWN',
      firstSeen: json['firstseen'], // notice lowercase 's' in 'firstseen' based on sample
    );
  }
}
