class Contact {
  final String id;
  final String name;
  final String bluetoothAddress;
  final bool isConnected;
  final bool isFavorite;
  final DateTime lastSeen;
  final String? status;

  Contact({
    required this.id,
    required this.name,
    required this.bluetoothAddress,
    this.isConnected = false,
    this.isFavorite = false,
    required this.lastSeen,
    this.status,
  });

  Contact copyWith({
    String? id,
    String? name,
    String? bluetoothAddress,
    bool? isConnected,
    bool? isFavorite,
    DateTime? lastSeen,
    String? status,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      bluetoothAddress: bluetoothAddress ?? this.bluetoothAddress,
      isConnected: isConnected ?? this.isConnected,
      isFavorite: isFavorite ?? this.isFavorite,
      lastSeen: lastSeen ?? this.lastSeen,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'bluetoothAddress': bluetoothAddress,
      'isConnected': isConnected,
      'isFavorite': isFavorite,
      'lastSeen': lastSeen.millisecondsSinceEpoch,
      'status': status,
    };
  }

  factory Contact.fromMap(Map<String, dynamic> map) {
    return Contact(
      id: map['id'],
      name: map['name'],
      bluetoothAddress: map['bluetoothAddress'],
      isConnected: map['isConnected'] ?? false,
      isFavorite: map['isFavorite'] ?? false,
      lastSeen: DateTime.fromMillisecondsSinceEpoch(map['lastSeen']),
      status: map['status'],
    );
  }
}
