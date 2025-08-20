import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/message.dart';
import '../models/contact.dart';
import '../utils/constants.dart';

class BluetoothService extends ChangeNotifier {
  static final BluetoothService _instance = BluetoothService._internal();
  factory BluetoothService() => _instance;
  BluetoothService._internal();

  FlutterBluetoothSerial _bluetooth = FlutterBluetoothSerial.instance;

  // Device info
  String? _deviceName;
  String? _deviceAddress;

  // Connection state
  bool _isEnabled = false;
  bool _isConnectable = false;
  bool _isDiscovering = false;

  // Discovered devices and connections
  List<BluetoothDiscoveryResult> _discoveredDevices = [];
  List<Contact> _contacts = [];
  Map<String, BluetoothConnection> _activeConnections = {};

  // Message handling
  final List<Message> _messages = [];
  final StreamController<Message> _messageController =
      StreamController<Message>.broadcast();

  // Getters
  bool get isEnabled => _isEnabled;
  bool get isConnectable => _isConnectable;
  bool get isDiscovering => _isDiscovering;
  List<BluetoothDiscoveryResult> get discoveredDevices => _discoveredDevices;
  List<Contact> get contacts => _contacts;
  List<Message> get messages => _messages;
  String? get deviceName => _deviceName;
  String? get deviceAddress => _deviceAddress;

  Stream<Message> get messageStream => _messageController.stream;

  // Initialize Bluetooth service
  Future<void> initialize() async {
    try {
      // Get current Bluetooth state
      _isEnabled = await _bluetooth.isEnabled ?? false;

      // Get device info
      _deviceName = await _bluetooth.name;
      _deviceAddress = await _bluetooth.address;

      // Load saved contacts
      await _loadContacts();

      // Listen to Bluetooth state changes
      _bluetooth.onStateChanged().listen((BluetoothState state) {
        _isEnabled = state.isEnabled;
        notifyListeners();
      });

      notifyListeners();
      print('Bluetooth service initialized');
    } catch (e) {
      print('Failed to initialize Bluetooth: $e');
    }
  }

  // Enable Bluetooth
  Future<bool> enableBluetooth() async {
    try {
      if (!_isEnabled) {
        bool? result = await _bluetooth.requestEnable();
        _isEnabled = result ?? false;
        notifyListeners();
      }
      return _isEnabled;
    } catch (e) {
      print('Failed to enable Bluetooth: $e');
      return false;
    }
  }

  // Make device discoverable
  Future<void> makeDiscoverable() async {
    try {
      bool? result =
          (await _bluetooth.requestDiscoverable(300)) as bool?; // 5 minutes
      _isConnectable = result ?? false;
      notifyListeners();
    } catch (e) {
      print('Failed to make discoverable: $e');
    }
  }

  // Start device discovery
  Future<void> startDiscovery() async {
    if (_isDiscovering) return;

    try {
      _discoveredDevices.clear();
      _isDiscovering = true;
      notifyListeners();

      StreamSubscription<BluetoothDiscoveryResult>? discoverySubscription;

      discoverySubscription = _bluetooth.startDiscovery().listen(
        (BluetoothDiscoveryResult result) {
          // Filter for devices with our app
          if (result.device.name?.contains(AppConstants.bluetoothServiceName) ==
                  true ||
              result.device.name?.isNotEmpty == true) {
            // Check if device already discovered
            bool alreadyFound = _discoveredDevices.any(
                (device) => device.device.address == result.device.address);

            if (!alreadyFound) {
              _discoveredDevices.add(result);
              notifyListeners();
            }
          }
        },
        onDone: () {
          _isDiscovering = false;
          notifyListeners();
        },
        onError: (error) {
          print('Discovery error: $error');
          _isDiscovering = false;
          notifyListeners();
        },
      );

      // Auto-stop discovery after timeout
      Timer(AppConstants.scanDuration, () {
        discoverySubscription?.cancel();
        _bluetooth.cancelDiscovery();
        _isDiscovering = false;
        notifyListeners();
      });
    } catch (e) {
      print('Failed to start discovery: $e');
      _isDiscovering = false;
      notifyListeners();
    }
  }

  // Stop discovery
  Future<void> stopDiscovery() async {
    try {
      await _bluetooth.cancelDiscovery();
      _isDiscovering = false;
      notifyListeners();
    } catch (e) {
      print('Failed to stop discovery: $e');
    }
  }

  // Connect to a device
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      if (_activeConnections.containsKey(device.address)) {
        return true; // Already connected
      }

      BluetoothConnection connection =
          await BluetoothConnection.toAddress(device.address);
      _activeConnections[device.address] = connection;

      // Add to contacts if not exists
      await _addContact(device);

      // Listen for incoming messages
      _listenForMessages(device.address, connection);

      notifyListeners();
      return true;
    } catch (e) {
      print('Failed to connect to ${device.name}: $e');
      return false;
    }
  }

  // Disconnect from device
  Future<void> disconnectFromDevice(String deviceAddress) async {
    try {
      BluetoothConnection? connection = _activeConnections[deviceAddress];
      if (connection != null) {
        await connection.close();
        _activeConnections.remove(deviceAddress);

        // Update contact status
        _updateContactConnectionStatus(deviceAddress, false);
        notifyListeners();
      }
    } catch (e) {
      print('Failed to disconnect from device: $e');
    }
  }

  // Send message to specific device
  Future<bool> sendMessage(String deviceAddress, Message message) async {
    try {
      BluetoothConnection? connection = _activeConnections[deviceAddress];
      if (connection == null) {
        print('No connection to device $deviceAddress');
        return false;
      }

      String messageData = jsonEncode(message.toMap());
      List<int> data = utf8.encode(messageData);

      connection.output.add(Uint8List.fromList(data));
      await connection.output.allSent;

      // Add to local messages
      _messages.add(message);
      _messageController.add(message);
      notifyListeners();

      return true;
    } catch (e) {
      print('Failed to send message: $e');
      return false;
    }
  }

  // Broadcast message to all connected devices
  Future<void> broadcastMessage(Message message) async {
    List<Future<bool>> sendTasks = [];

    for (String deviceAddress in _activeConnections.keys) {
      sendTasks.add(sendMessage(deviceAddress, message));
    }

    await Future.wait(sendTasks);
  }

  // Send quick status message
  Future<void> sendStatusMessage(String statusId) async {
    var statusMessage = AppConstants.statusMessages.firstWhere(
      (msg) => msg.id == statusId,
      orElse: () => AppConstants.statusMessages.first,
    );

    Message message = Message(
      id: const Uuid().v4(),
      senderId: _deviceAddress ?? 'unknown',
      senderName: _deviceName ?? 'Unknown Device',
      content: statusMessage.text,
      timestamp: DateTime.now(),
      type: MessageType.status,
    );

    await broadcastMessage(message);
  }

  // Listen for incoming messages
  void _listenForMessages(
      String deviceAddress, BluetoothConnection connection) {
    connection.input?.listen(
      (Uint8List data) {
        try {
          String messageData = utf8.decode(data);
          Map<String, dynamic> messageMap = jsonDecode(messageData);

          Message message = Message.fromMap(messageMap);

          // Add to messages if not duplicate
          bool isDuplicate = _messages.any((msg) => msg.id == message.id);
          if (!isDuplicate) {
            _messages.add(message);
            _messageController.add(message);

            // Update contact last seen
            _updateContactLastSeen(message.senderId);

            notifyListeners();
          }
        } catch (e) {
          print('Failed to parse message: $e');
        }
      },
      onDone: () {
        print('Connection to $deviceAddress closed');
        _activeConnections.remove(deviceAddress);
        _updateContactConnectionStatus(deviceAddress, false);
        notifyListeners();
      },
      onError: (error) {
        print('Connection error with $deviceAddress: $error');
        _activeConnections.remove(deviceAddress);
        _updateContactConnectionStatus(deviceAddress, false);
        notifyListeners();
      },
    );
  }

  // Add contact
  Future<void> _addContact(BluetoothDevice device) async {
    bool contactExists =
        _contacts.any((contact) => contact.bluetoothAddress == device.address);

    if (!contactExists) {
      Contact contact = Contact(
        id: const Uuid().v4(),
        name: device.name ?? 'Unknown Device',
        bluetoothAddress: device.address,
        isConnected: true,
        lastSeen: DateTime.now(),
      );

      _contacts.add(contact);
      await _saveContacts();
      notifyListeners();
    } else {
      _updateContactConnectionStatus(device.address, true);
    }
  }

  // Update contact connection status
  void _updateContactConnectionStatus(String address, bool isConnected) {
    int index =
        _contacts.indexWhere((contact) => contact.bluetoothAddress == address);
    if (index != -1) {
      _contacts[index] = _contacts[index].copyWith(
        isConnected: isConnected,
        lastSeen: DateTime.now(),
      );
    }
  }

  // Update contact last seen
  void _updateContactLastSeen(String deviceAddress) {
    int index = _contacts
        .indexWhere((contact) => contact.bluetoothAddress == deviceAddress);
    if (index != -1) {
      _contacts[index] = _contacts[index].copyWith(lastSeen: DateTime.now());
    }
  }

  // Toggle contact favorite
  Future<void> toggleContactFavorite(String contactId) async {
    int index = _contacts.indexWhere((contact) => contact.id == contactId);
    if (index != -1) {
      _contacts[index] =
          _contacts[index].copyWith(isFavorite: !_contacts[index].isFavorite);
      await _saveContacts();
      notifyListeners();
    }
  }

  // Remove contact
  Future<void> removeContact(String contactId) async {
    _contacts.removeWhere((contact) => contact.id == contactId);
    await _saveContacts();
    notifyListeners();
  }

  // Save contacts to local storage
  Future<void> _saveContacts() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      List<String> contactsJson =
          _contacts.map((contact) => jsonEncode(contact.toMap())).toList();
      await prefs.setStringList('contacts', contactsJson);
    } catch (e) {
      print('Failed to save contacts: $e');
    }
  }

  // Load contacts from local storage
  Future<void> _loadContacts() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      List<String>? contactsJson = prefs.getStringList('contacts');

      if (contactsJson != null) {
        _contacts = contactsJson.map((contactStr) {
          Map<String, dynamic> contactMap = jsonDecode(contactStr);
          return Contact.fromMap(contactMap);
        }).toList();
      }
    } catch (e) {
      print('Failed to load contacts: $e');
    }
  }

  // Get messages for specific contact
  List<Message> getMessagesForContact(String contactAddress) {
    return _messages
        .where((message) =>
            message.senderId == contactAddress ||
            message.senderId == _deviceAddress)
        .toList();
  }

  // Get connection status
  bool isConnectedToDevice(String deviceAddress) {
    return _activeConnections.containsKey(deviceAddress);
  }

  // Cleanup
  @override
  void dispose() {
    // Close all connections
    for (BluetoothConnection connection in _activeConnections.values) {
      connection.close();
    }
    _activeConnections.clear();

    _messageController.close();
    super.dispose();
  }
}
