import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/message.dart';
import '../models/location_ping.dart';
import '../models/contact.dart';
import '../services/bluetooth_service.dart';
import '../services/location_service.dart';
import '../utils/constants.dart';

class MessageService extends ChangeNotifier {
  static final MessageService _instance = MessageService._internal();
  factory MessageService() => _instance;
  MessageService._internal();

  final BluetoothService _bluetoothService = BluetoothService();
  final LocationService _locationService = LocationService();

  // Message state
  final List<Message> _allMessages = [];
  final Map<String, List<Message>> _conversationMessages = {};

  // Statistics
  int _messagesSent = 0;
  int _messagesReceived = 0;
  int _locationPingsShared = 0;

  // Getters
  List<Message> get allMessages => _allMessages;
  Map<String, List<Message>> get conversations => _conversationMessages;
  int get messagesSent => _messagesSent;
  int get messagesReceived => _messagesReceived;
  int get locationPingsShared => _locationPingsShared;

  // Initialize message service
  Future<void> initialize() async {
    try {
      // Listen to bluetooth message stream
      _bluetoothService.messageStream.listen((Message message) {
        _handleIncomingMessage(message);
      });

      // Load statistics
      await _loadStatistics();

      notifyListeners();
    } catch (e) {
      print('Failed to initialize message service: $e');
    }
  }

  // Send text message to specific contact
  Future<bool> sendTextMessage(String contactAddress, String content) async {
    try {
      Message message = Message(
        id: const Uuid().v4(),
        senderId: _bluetoothService.deviceAddress ?? 'unknown',
        senderName: _bluetoothService.deviceName ?? 'Unknown Device',
        content: content,
        timestamp: DateTime.now(),
        type: MessageType.text,
      );

      bool success =
          await _bluetoothService.sendMessage(contactAddress, message);

      if (success) {
        _addToConversation(contactAddress, message);
        _messagesSent++;
        await _updateStatistics();
        notifyListeners();
      }

      return success;
    } catch (e) {
      print('Failed to send text message: $e');
      return false;
    }
  }

  // Send status message to all contacts
  Future<void> broadcastStatusMessage(String statusId) async {
    try {
      var statusMessage = AppConstants.statusMessages.firstWhere(
        (msg) => msg.id == statusId,
        orElse: () => AppConstants.statusMessages.first,
      );

      Message message = Message(
        id: const Uuid().v4(),
        senderId: _bluetoothService.deviceAddress ?? 'unknown',
        senderName: _bluetoothService.deviceName ?? 'Unknown Device',
        content: statusMessage.text,
        timestamp: DateTime.now(),
        type: MessageType.status,
      );

      await _bluetoothService.broadcastMessage(message);

      // Add to all conversations
      for (Contact contact in _bluetoothService.contacts) {
        if (contact.isConnected) {
          _addToConversation(contact.bluetoothAddress, message);
        }
      }

      _messagesSent++;
      await _updateStatistics();
      notifyListeners();
    } catch (e) {
      print('Failed to broadcast status message: $e');
    }
  }

  // Send location ping to specific contact
  Future<bool> sendLocationPing(String contactAddress,
      {String? customMessage}) async {
    try {
      LocationPing? locationPing = await _locationService.createLocationPing(
        customMessage: customMessage,
      );

      if (locationPing == null) {
        print('Could not get current location');
        return false;
      }

      String locationContent =
          customMessage ?? 'Shared location: ${locationPing.address}';

      Message message = Message(
        id: const Uuid().v4(),
        senderId: _bluetoothService.deviceAddress ?? 'unknown',
        senderName: _bluetoothService.deviceName ?? 'Unknown Device',
        content: locationContent,
        timestamp: DateTime.now(),
        type: MessageType.location,
        locationPing: locationPing,
      );

      bool success =
          await _bluetoothService.sendMessage(contactAddress, message);

      if (success) {
        _addToConversation(contactAddress, message);
        _messagesSent++;
        _locationPingsShared++;
        await _updateStatistics();
        notifyListeners();
      }

      return success;
    } catch (e) {
      print('Failed to send location ping: $e');
      return false;
    }
  }

  // Broadcast location ping to all contacts
  Future<void> broadcastLocationPing({String? customMessage}) async {
    try {
      LocationPing? locationPing = await _locationService.createLocationPing(
        customMessage: customMessage,
      );

      if (locationPing == null) {
        print('Could not get current location');
        return;
      }

      String locationContent =
          customMessage ?? 'Shared location: ${locationPing.address}';

      Message message = Message(
        id: const Uuid().v4(),
        senderId: _bluetoothService.deviceAddress ?? 'unknown',
        senderName: _bluetoothService.deviceName ?? 'Unknown Device',
        content: locationContent,
        timestamp: DateTime.now(),
        type: MessageType.location,
        locationPing: locationPing,
      );

      await _bluetoothService.broadcastMessage(message);

      // Add to all conversations
      for (Contact contact in _bluetoothService.contacts) {
        if (contact.isConnected) {
          _addToConversation(contact.bluetoothAddress, message);
        }
      }

      _messagesSent++;
      _locationPingsShared++;
      await _updateStatistics();
      notifyListeners();
    } catch (e) {
      print('Failed to broadcast location ping: $e');
    }
  }

  // Send quick message template
  Future<bool> sendQuickMessage(String contactAddress, String template) async {
    return await sendTextMessage(contactAddress, template);
  }

  // Handle incoming messages
  void _handleIncomingMessage(Message message) {
    // Don't process our own messages
    if (message.senderId == _bluetoothService.deviceAddress) {
      return;
    }

    _addToConversation(message.senderId, message);
    _messagesReceived++;
    _updateStatistics();
    notifyListeners();

    // Handle location ping messages
    if (message.type == MessageType.location && message.locationPing != null) {
      _locationPingsShared++; // Count received location pings too
    }
  }

  // Add message to conversation
  void _addToConversation(String contactAddress, Message message) {
    if (!_conversationMessages.containsKey(contactAddress)) {
      _conversationMessages[contactAddress] = [];
    }

    _conversationMessages[contactAddress]!.add(message);
    _allMessages.add(message);

    // Sort messages by timestamp
    _conversationMessages[contactAddress]!
        .sort((a, b) => a.timestamp.compareTo(b.timestamp));
    _allMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }

  // Get conversation messages
  List<Message> getConversationMessages(String contactAddress) {
    return _conversationMessages[contactAddress] ?? [];
  }

  // Get last message for contact
  Message? getLastMessageForContact(String contactAddress) {
    List<Message> messages = _conversationMessages[contactAddress] ?? [];
    return messages.isNotEmpty ? messages.last : null;
  }

  // Get unread message count
  int getUnreadMessageCount(String contactAddress) {
    // For simplicity, we'll consider all received messages as unread
    // In a real app, you'd track read status
    List<Message> messages = _conversationMessages[contactAddress] ?? [];
    return messages
        .where((msg) =>
            msg.senderId == contactAddress &&
            msg.timestamp
                .isAfter(DateTime.now().subtract(const Duration(hours: 24))))
        .length;
  }

  // Get recent conversations (contacts with recent messages)
  List<String> getRecentConversations({int limit = 10}) {
    Map<String, DateTime> lastMessageTimes = {};

    for (String contactAddress in _conversationMessages.keys) {
      Message? lastMessage = getLastMessageForContact(contactAddress);
      if (lastMessage != null) {
        lastMessageTimes[contactAddress] = lastMessage.timestamp;
      }
    }

    // Sort by last message time
    List<String> sortedContacts = lastMessageTimes.keys.toList();
    sortedContacts
        .sort((a, b) => lastMessageTimes[b]!.compareTo(lastMessageTimes[a]!));

    return sortedContacts.take(limit).toList();
  }

  // Search messages
  List<Message> searchMessages(String query) {
    query = query.toLowerCase();
    return _allMessages
        .where((message) =>
            message.content.toLowerCase().contains(query) ||
            message.senderName.toLowerCase().contains(query))
        .toList();
  }

  // Get messages by type
  List<Message> getMessagesByType(MessageType type) {
    return _allMessages.where((message) => message.type == type).toList();
  }

  // Get location messages
  List<Message> getLocationMessages() {
    return _allMessages
        .where((message) =>
            message.type == MessageType.location &&
            message.locationPing != null)
        .toList();
  }

  // Export messages as text
  String exportMessagesAsText(String contactAddress) {
    List<Message> messages = getConversationMessages(contactAddress);

    StringBuffer buffer = StringBuffer();
    buffer.writeln('Conversation Export');
    buffer.writeln('Contact: $contactAddress');
    buffer.writeln('Exported on: ${DateTime.now()}');
    buffer.writeln('Total messages: ${messages.length}');
    buffer.writeln('---');

    for (Message message in messages) {
      buffer.writeln(
          '[${message.timestamp}] ${message.senderName}: ${message.content}');

      if (message.locationPing != null) {
        buffer.writeln('  Location: ${message.locationPing!.address}');
        buffer.writeln(
            '  Coordinates: ${message.locationPing!.latitude}, ${message.locationPing!.longitude}');
      }

      buffer.writeln();
    }

    return buffer.toString();
  }

  // Clear conversation
  Future<void> clearConversation(String contactAddress) async {
    _conversationMessages.remove(contactAddress);

    // Remove messages from all messages list
    _allMessages.removeWhere((message) =>
        message.senderId == contactAddress ||
        (message.senderId == _bluetoothService.deviceAddress &&
            _conversationMessages[contactAddress]?.contains(message) == true));

    notifyListeners();
  }

  // Clear all messages
  Future<void> clearAllMessages() async {
    _allMessages.clear();
    _conversationMessages.clear();
    notifyListeners();
  }

  // Get messaging statistics
  Map<String, dynamic> getStatistics() {
    return {
      'messagesSent': _messagesSent,
      'messagesReceived': _messagesReceived,
      'locationPingsShared': _locationPingsShared,
      'totalMessages': _allMessages.length,
      'activeConversations': _conversationMessages.length,
      'connectedContacts':
          _bluetoothService.contacts.where((c) => c.isConnected).length,
    };
  }

  // Load statistics from preferences
  Future<void> _loadStatistics() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      _messagesSent = prefs.getInt('messages_sent') ?? 0;
      _messagesReceived = prefs.getInt('messages_received') ?? 0;
      _locationPingsShared = prefs.getInt('location_pings_shared') ?? 0;
    } catch (e) {
      print('Failed to load statistics: $e');
    }
  }

  // Update statistics in preferences
  Future<void> _updateStatistics() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setInt('messages_sent', _messagesSent);
      await prefs.setInt('messages_received', _messagesReceived);
      await prefs.setInt('location_pings_shared', _locationPingsShared);
    } catch (e) {
      print('Failed to update statistics: $e');
    }
  }

  // Reset statistics
  Future<void> resetStatistics() async {
    _messagesSent = 0;
    _messagesReceived = 0;
    _locationPingsShared = 0;
    await _updateStatistics();
    notifyListeners();
  }
}
