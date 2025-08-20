import 'package:flutter/material.dart';

class AppConstants {
  // App Info
  static const String appName = 'Bluetooth Messenger';
  static const String appVersion = '1.0.0';

  // Predefined Status Messages
  static const List<StatusMessage> statusMessages = [
    StatusMessage(
      id: 'safe',
      text: 'I am safe 🟢',
      icon: Icons.check_circle,
      color: Colors.green,
    ),
    StatusMessage(
      id: 'need_lift',
      text: 'Need a lift 🚗',
      icon: Icons.directions_car,
      color: Colors.blue,
    ),
    StatusMessage(
      id: 'need_help',
      text: 'Need help ⚠️',
      icon: Icons.help,
      color: Colors.orange,
    ),
    StatusMessage(
      id: 'stuck',
      text: 'I am stuck 🚨',
      icon: Icons.warning,
      color: Colors.red,
    ),
    StatusMessage(
      id: 'heading_home',
      text: 'Heading home 🏠',
      icon: Icons.home,
      color: Colors.purple,
    ),
    StatusMessage(
      id: 'at_work',
      text: 'At work 💼',
      icon: Icons.work,
      color: Colors.indigo,
    ),
    StatusMessage(
      id: 'in_meeting',
      text: 'In meeting 📋',
      icon: Icons.meeting_room,
      color: Colors.brown,
    ),
    StatusMessage(
      id: 'available',
      text: 'Available to help 🤝',
      icon: Icons.volunteer_activism,
      color: Colors.teal,
    ),
  ];

  // Karachi Map Configuration
  static const double karachiLatitude = 24.8607;
  static const double karachiLongitude = 67.0011;
  static const double defaultZoom = 12.0;
  static const double minZoom = 8.0;
  static const double maxZoom = 18.0;

  // Map bounds for Karachi
  static const double karachiNorthBound = 25.1;
  static const double karachiSouthBound = 24.7;
  static const double karachiEastBound = 67.3;
  static const double karachiWestBound = 66.9;

  // Bluetooth Configuration
  static const Duration scanDuration = Duration(seconds: 12);
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const String bluetoothServiceName = 'BluetoothMessenger';

  // Message Configuration
  static const int maxMessageLength = 500;
  static const Duration messageTimeout = Duration(seconds: 10);

  // UI Configuration
  static const EdgeInsets defaultPadding = EdgeInsets.all(16.0);
  static const EdgeInsets smallPadding = EdgeInsets.all(8.0);
  static const BorderRadius defaultRadius =
      BorderRadius.all(Radius.circular(12.0));

  // Colors
  static const Color primaryColor = Colors.blue;
  static const Color secondaryColor = Colors.blueAccent;
  static const Color successColor = Colors.green;
  static const Color warningColor = Colors.orange;
  static const Color errorColor = Colors.red;
  static const Color backgroundColor = Color(0xFFF5F5F5);

  // Text Styles
  static const TextStyle titleStyle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle subtitleStyle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle bodyStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle captionStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w300,
    color: Colors.grey,
  );
}

class StatusMessage {
  final String id;
  final String text;
  final IconData icon;
  final Color color;

  const StatusMessage({
    required this.id,
    required this.text,
    required this.icon,
    required this.color,
  });
}

// Message Templates for Quick Send
class MessageTemplates {
  static const List<String> quickMessages = [
    'Hello!',
    'Where are you?',
    'Are you coming?',
    'I\'ll be there in 10 minutes',
    'Can you pick me up?',
    'Traffic is heavy',
    'Reached safely',
    'Call me when free',
    'Running late',
    'On my way',
  ];
}

// Karachi Landmarks (for location context)
class KarachiLandmarks {
  static const List<Landmark> landmarks = [
    Landmark(
      name: 'Quaid-e-Azam\'s Mausoleum',
      latitude: 24.8738,
      longitude: 67.0362,
    ),
    Landmark(
      name: 'Karachi Port',
      latitude: 24.8414,
      longitude: 67.0011,
    ),
    Landmark(
      name: 'Clifton Beach',
      latitude: 24.8119,
      longitude: 67.0261,
    ),
    Landmark(
      name: 'Jinnah International Airport',
      latitude: 24.9065,
      longitude: 67.1607,
    ),
    Landmark(
      name: 'Saddar',
      latitude: 24.8567,
      longitude: 67.0173,
    ),
    Landmark(
      name: 'Defence Housing Authority',
      latitude: 24.8059,
      longitude: 67.0568,
    ),
    Landmark(
      name: 'Gulshan-e-Iqbal',
      latitude: 24.9207,
      longitude: 67.0944,
    ),
  ];
}

class Landmark {
  final String name;
  final double latitude;
  final double longitude;

  const Landmark({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}
