import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

import '../services/bluetooth_service.dart';
import '../models/contact.dart';
import '../utils/constants.dart';
import '../widgets/contact_list.dart';
import 'chat_screen.dart';

class ContactsScreen extends StatefulWidget {
  @override
  _ContactsScreenState createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'My Contacts', icon: Icon(Icons.people)),
            Tab(text: 'Nearby Devices', icon: Icon(Icons.bluetooth_searching)),
          ],
        ),
        actions: [
          Consumer<BluetoothService>(
            builder: (context, bluetoothService, child) {
              return IconButton(
                icon: Icon(
                  bluetoothService.isDiscovering
                      ? Icons.bluetooth_searching
                      : Icons.refresh,
                ),
                onPressed: bluetoothService.isDiscovering
                    ? null
                    : () => bluetoothService.startDiscovery(),
              );
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'make_discoverable':
                  _makeDiscoverable();
                  break;
                case 'settings':
                  _showSettings();
                  break;
                case 'help':
                  _showHelp();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'make_discoverable',
                child: Row(
                  children: [
                    Icon(Icons.visibility),
                    SizedBox(width: 8),
                    Text('Make Discoverable'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings),
                    SizedBox(width: 8),
                    Text('Settings'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'help',
                child: Row(
                  children: [
                    Icon(Icons.help),
                    SizedBox(width: 8),
                    Text('Help'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyContactsTab(),
          _buildNearbyDevicesTab(),
        ],
      ),
    );
  }

  Widget _buildMyContactsTab() {
    return Consumer<BluetoothService>(
      builder: (context, bluetoothService, child) {
        if (bluetoothService.contacts.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.people_outline,
                  size: 64,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                const Text(
                  'No contacts yet',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Discover and connect to nearby devices\\nto start messaging',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    _tabController.animateTo(1);
                    bluetoothService.startDiscovery();
                  },
                  icon: const Icon(Icons.bluetooth_searching),
                  label: const Text('Find Devices'),
                ),
              ],
            ),
          );
        }

        // Group contacts: favorites, connected, then others
        List<Contact> favoriteContacts = bluetoothService.contacts
            .where((contact) => contact.isFavorite)
            .toList();
        List<Contact> connectedContacts = bluetoothService.contacts
            .where((contact) => contact.isConnected && !contact.isFavorite)
            .toList();
        List<Contact> otherContacts = bluetoothService.contacts
            .where((contact) => !contact.isConnected && !contact.isFavorite)
            .toList();

        return ListView(
          padding: AppConstants.smallPadding,
          children: [
            if (favoriteContacts.isNotEmpty) ...[
              _buildSectionHeader('Favorites', favoriteContacts.length),
              ...favoriteContacts.map((contact) => _buildContactTile(contact)),
              const SizedBox(height: 16),
            ],
            if (connectedContacts.isNotEmpty) ...[
              _buildSectionHeader('Connected', connectedContacts.length),
              ...connectedContacts.map((contact) => _buildContactTile(contact)),
              const SizedBox(height: 16),
            ],
            if (otherContacts.isNotEmpty) ...[
              _buildSectionHeader('All Contacts', otherContacts.length),
              ...otherContacts.map((contact) => _buildContactTile(contact)),
            ],
          ],
        );
      },
    );
  }

  Widget _buildNearbyDevicesTab() {
    return Consumer<BluetoothService>(
      builder: (context, bluetoothService, child) {
        return Column(
          children: [
            // Discovery status
            if (bluetoothService.isDiscovering)
              Container(
                padding: AppConstants.smallPadding,
                child: const Column(
                  children: [
                    LinearProgressIndicator(),
                    SizedBox(height: 8),
                    Text('Discovering nearby devices...'),
                  ],
                ),
              ),

            // Make discoverable button
            Container(
              padding: AppConstants.smallPadding,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _makeDiscoverable,
                icon: const Icon(Icons.visibility),
                label: const Text('Make This Device Discoverable'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.secondaryColor,
                ),
              ),
            ),

            // Discovered devices
            Expanded(
              child: bluetoothService.discoveredDevices.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.bluetooth_searching,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No devices found',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Make sure Bluetooth is enabled and\\nother devices are discoverable',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: () => bluetoothService.startDiscovery(),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Search Again'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: AppConstants.smallPadding,
                      itemCount: bluetoothService.discoveredDevices.length,
                      itemBuilder: (context, index) {
                        BluetoothDiscoveryResult result =
                            bluetoothService.discoveredDevices[index];
                        BluetoothDevice device = result.device;

                        // Check if already a contact
                        bool isContact = bluetoothService.contacts.any(
                            (contact) =>
                                contact.bluetoothAddress == device.address);

                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppConstants.primaryColor,
                              child: Icon(
                                _getDeviceIcon(device),
                                color: Colors.white,
                              ),
                            ),
                            title: Text(device.name ?? 'Unknown Device'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Address: ${device.address}'),
                                if (result.rssi != null)
                                  Text('Signal: ${result.rssi} dBm'),
                              ],
                            ),
                            trailing: isContact
                                ? const Icon(Icons.check, color: Colors.green)
                                : ElevatedButton(
                                    onPressed: () => _connectToDevice(device),
                                    child: const Text('Connect'),
                                  ),
                            onTap: isContact
                                ? () {
                                    Contact contact = bluetoothService.contacts
                                        .firstWhere((c) =>
                                            c.bluetoothAddress ==
                                            device.address);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            ChatScreen(contact: contact),
                                      ),
                                    );
                                  }
                                : null,
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppConstants.primaryColor,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppConstants.primaryColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              count.toString(),
              style: const TextStyle(
                fontSize: 12,
                color: AppConstants.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactTile(Contact contact) {
    return Card(
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundColor: contact.isFavorite
                  ? Colors.orange
                  : AppConstants.primaryColor,
              child: Icon(
                contact.isFavorite ? Icons.star : Icons.person,
                color: Colors.white,
              ),
            ),
            // Connection status indicator
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: contact.isConnected ? Colors.green : Colors.grey,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
        title: Text(contact.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(contact.bluetoothAddress),
            Text(
              contact.isConnected
                  ? 'Connected • Last seen now'
                  : 'Last seen: ${_formatLastSeen(contact.lastSeen)}',
              style: TextStyle(
                color: contact.isConnected ? Colors.green : Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => _handleContactAction(contact, value),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'favorite',
              child: Row(
                children: [
                  Icon(contact.isFavorite ? Icons.star_border : Icons.star),
                  const SizedBox(width: 8),
                  Text(contact.isFavorite ? 'Remove Favorite' : 'Add Favorite'),
                ],
              ),
            ),
            if (!contact.isConnected)
              const PopupMenuItem(
                value: 'connect',
                child: Row(
                  children: [
                    Icon(Icons.bluetooth_connected),
                    SizedBox(width: 8),
                    Text('Connect'),
                  ],
                ),
              ),
            if (contact.isConnected)
              const PopupMenuItem(
                value: 'disconnect',
                child: Row(
                  children: [
                    Icon(Icons.bluetooth_disabled),
                    SizedBox(width: 8),
                    Text('Disconnect'),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: 'remove',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Remove', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
        onTap: () {
          if (contact.isConnected) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatScreen(contact: contact),
              ),
            );
          } else {
            _showReconnectDialog(contact);
          }
        },
      ),
    );
  }

  IconData _getDeviceIcon(BluetoothDevice device) {
    // Determine icon based on device type or name
    String deviceName = (device.name ?? '').toLowerCase();

    if (deviceName.contains('phone') || deviceName.contains('mobile')) {
      return Icons.phone_android;
    } else if (deviceName.contains('laptop') ||
        deviceName.contains('computer')) {
      return Icons.laptop;
    } else if (deviceName.contains('tablet')) {
      return Icons.tablet;
    } else if (deviceName.contains('speaker') || deviceName.contains('audio')) {
      return Icons.speaker;
    } else if (deviceName.contains('watch')) {
      return Icons.watch;
    } else {
      return Icons.bluetooth;
    }
  }

  void _connectToDevice(BluetoothDevice device) async {
    final bluetoothService =
        Provider.of<BluetoothService>(context, listen: false);

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Connecting to device...'),
          ],
        ),
      ),
    );

    bool success = await bluetoothService.connectToDevice(device);

    Navigator.pop(context); // Close loading dialog

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connected to ${device.name ?? 'device'}'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to connect to ${device.name ?? 'device'}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handleContactAction(Contact contact, String action) async {
    final bluetoothService =
        Provider.of<BluetoothService>(context, listen: false);

    switch (action) {
      case 'favorite':
        await bluetoothService.toggleContactFavorite(contact.id);
        break;
      case 'connect':
        // Try to reconnect
        BluetoothDevice device = BluetoothDevice.fromMap({
          'address': contact.bluetoothAddress,
          'name': contact.name,
          'type': 1, // DEVICE_TYPE_CLASSIC
          'isConnected': false,
          'bondState': 10, // BOND_NONE
        });
        await bluetoothService.connectToDevice(device);
        break;
      case 'disconnect':
        await bluetoothService.disconnectFromDevice(contact.bluetoothAddress);
        break;
      case 'remove':
        _showRemoveContactDialog(contact);
        break;
    }
  }

  void _showRemoveContactDialog(Contact contact) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Contact'),
        content: Text(
            'Are you sure you want to remove ${contact.name} from your contacts?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final bluetoothService =
                  Provider.of<BluetoothService>(context, listen: false);
              await bluetoothService.removeContact(contact.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text('${contact.name} removed from contacts')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _showReconnectDialog(Contact contact) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Connect to ${contact.name}'),
        content: const Text(
            'This device is not currently connected. Would you like to try connecting?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              BluetoothDevice device = BluetoothDevice.fromMap({
                'address': contact.bluetoothAddress,
                'name': contact.name,
                'type': 1,
                'isConnected': false,
                'bondState': 10,
              });
              _connectToDevice(device);
            },
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }

  void _makeDiscoverable() async {
    final bluetoothService =
        Provider.of<BluetoothService>(context, listen: false);
    await bluetoothService.makeDiscoverable();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Device is now discoverable for 5 minutes'),
        backgroundColor: AppConstants.primaryColor,
      ),
    );
  }

  void _showSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bluetooth Settings'),
        content: const Text(
            'Bluetooth settings would be implemented here.\\n\\nFeatures:\\n• Auto-connect to known devices\\n• Notification settings\\n• Data usage preferences'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Help'),
        content: const SingleChildScrollView(
          child: Text(
            'Bluetooth Messenger Help\\n\\n'
            'How to connect devices:\\n'
            '1. Make sure Bluetooth is enabled on both devices\\n'
            '2. Make this device discoverable\\n'
            '3. Search for nearby devices\\n'
            '4. Tap on a device to connect\\n\\n'
            'Messaging features:\\n'
            '• Send text messages\\n'
            '• Share your location\\n'
            '• Send quick status updates\\n'
            '• View message history\\n\\n'
            'Tips:\\n'
            '• Keep devices within 10 meters for best connection\\n'
            '• Add frequently contacted devices to favorites\\n'
            '• Use status messages for quick updates',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatLastSeen(DateTime lastSeen) {
    final difference = DateTime.now().difference(lastSeen);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}
