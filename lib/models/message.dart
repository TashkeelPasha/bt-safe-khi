import 'package:bluetooth_messenger/models/location_ping.dart';

class Message {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final MessageType type;
  final LocationPing? locationPing;
  final bool isDelivered;

  Message({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    required this.type,
    this.locationPing,
    this.isDelivered = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'content': content,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'type': type.index,
      'locationPing': locationPing?.toMap(),
      'isDelivered': isDelivered,
    };
  }

  factory Message.fromMap(Map<String, dynamic> map) {
    return Message(
      id: map['id'],
      senderId: map['senderId'],
      senderName: map['senderName'],
      content: map['content'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      type: MessageType.values[map['type']],
      locationPing: map['locationPing'] != null
          ? LocationPing.fromMap(map['locationPing'])
          : null,
      isDelivered: map['isDelivered'] ?? false,
    );
  }

  String toBluetoothData() {
    return 'MSG:${toMap().toString()}';
  }
}

enum MessageType { text, status, location, broadcast }
