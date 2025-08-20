import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/bluetooth_service.dart';
import '../services/location_service.dart';
import '../services/message_service.dart';
import '../models/contact.dart';
import '../utils/constants.dart';
import '../widgets/status_buttons.dart';
import '../widgets/contact_list.dart';
import 'chat_screen.dart';
import 'map_screen.dart';
import 'contacts_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initializeServices();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    final bluetoothService =
        Provider.of<BluetoothService>(context, listen: false);
    final locationService =
        Provider.of<LocationService>(context, listen: false);
    final messageService = Provider.of<MessageService>(context, listen: false);

    await bluetoothService.initialize();
    await locationService.initialize();
    await messageService.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHomeTab(),
          _buildChatsTab(),
          _buildMapTab(),
          _buildContactsTab(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          _tabController.animateTo(index);
        },
        selectedItemColor: AppConstants.primaryColor,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.message),
            label: 'Chats',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: 'Map',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Contacts',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bluetooth Messenger'),
        actions: [
          Consumer<BluetoothService>(
            builder: (context, bluetoothService, child) {
              return IconButton(
                icon: Icon(
                  bluetoothService.isEnabled
                      ? Icons.bluetooth
                      : Icons.bluetooth_disabled,
                  color: bluetoothService.isEnabled ? Colors.blue : Colors.grey,
                ),
                onPressed: () {
                  if (!bluetoothService.isEnabled) {
                    bluetoothService.enableBluetooth();
                  } else {
                    _showBluetoothMenu(context, bluetoothService);
                  }
                },
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: AppConstants.defaultPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(),
            const SizedBox(height: 20),
            _buildQuickActions(),
            const SizedBox(height: 20),
            _buildRecentChats(),
            const SizedBox(height: 20),
            _buildLocationCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Consumer<BluetoothService>(
      builder: (context, bluetoothService, child) {
        return Card(
          child: Padding(
            padding: AppConstants.defaultPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bluetooth,
                      color: bluetoothService.isEnabled
                          ? Colors.green
                          : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Bluetooth Status',
                      style: AppConstants.titleStyle,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  bluetoothService.isEnabled
                      ? 'Connected and Ready'
                      : 'Disconnected',
                  style: TextStyle(
                    color:
                        bluetoothService.isEnabled ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Device: ${bluetoothService.deviceName ?? 'Unknown'}'),
                Text(
                    'Connected Devices: ${bluetoothService.contacts.where((c) => c.isConnected).length}'),
                if (bluetoothService.isDiscovering) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 4),
                  const Text('Discovering devices...'),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: AppConstants.titleStyle,
        ),
        const SizedBox(height: 12),
        StatusButtons(
          onStatusSelected: (statusId) {
            _broadcastStatus(statusId);
          },
          onLocationPing: () {
            _broadcastLocationPing();
          },
        ),
      ],
    );
  }

  Widget _buildRecentChats() {
    return Consumer<MessageService>(
      builder: (context, messageService, child) {
        List<String> recentContacts =
            messageService.getRecentConversations(limit: 5);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Chats',
                  style: AppConstants.titleStyle,
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _currentIndex = 1;
                    });
                    _tabController.animateTo(1);
                  },
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (recentContacts.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Center(
                    child: Text(
                      'No recent chats\\nConnect to devices and start messaging!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: recentContacts.length,
                itemBuilder: (context, index) {
                  String contactAddress = recentContacts[index];
                  return Consumer<BluetoothService>(
                    builder: (context, bluetoothService, child) {
                      Contact? contact = bluetoothService.contacts
                              .where(
                                  (c) => c.bluetoothAddress == contactAddress)
                              .isNotEmpty
                          ? bluetoothService.contacts.firstWhere(
                              (c) => c.bluetoothAddress == contactAddress)
                          : null;

                      var lastMessage = messageService
                          .getLastMessageForContact(contactAddress);

                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: contact?.isConnected == true
                                ? Colors.green
                                : Colors.grey,
                            child: Icon(
                              contact?.isConnected == true
                                  ? Icons.bluetooth_connected
                                  : Icons.bluetooth_disabled,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(contact?.name ?? 'Unknown Device'),
                          subtitle: Text(
                            lastMessage?.content ?? 'No messages',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (lastMessage != null)
                                Text(
                                  _formatTime(lastMessage.timestamp),
                                  style: AppConstants.captionStyle,
                                ),
                              if (messageService
                                      .getUnreadMessageCount(contactAddress) >
                                  0)
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: AppConstants.primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    messageService
                                        .getUnreadMessageCount(contactAddress)
                                        .toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          onTap: () {
                            if (contact != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      ChatScreen(contact: contact),
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _buildLocationCard() {
    return Consumer<LocationService>(
      builder: (context, locationService, child) {
        return Card(
          child: Padding(
            padding: AppConstants.defaultPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: locationService.hasPermission &&
                              locationService.isLocationEnabled
                          ? Colors.green
                          : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Current Location',
                      style: AppConstants.titleStyle,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (locationService.isGettingLocation)
                  const Column(
                    children: [
                      LinearProgressIndicator(),
                      SizedBox(height: 8),
                      Text('Getting location...'),
                    ],
                  )
                else if (locationService.currentPosition != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locationService.currentAddress,
                        style: AppConstants.bodyStyle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        locationService.getLocationContext(),
                        style: AppConstants.captionStyle,
                      ),
                    ],
                  )
                else
                  const Text(
                    'Location not available',
                    style: TextStyle(color: Colors.grey),
                  ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        locationService.getCurrentLocation();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh'),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _currentIndex = 2;
                        });
                        _tabController.animateTo(2);
                      },
                      icon: const Icon(Icons.map),
                      label: const Text('View Map'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildChatsTab() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          Consumer<BluetoothService>(
            builder: (context, bluetoothService, child) {
              return IconButton(
                icon: const Icon(Icons.search),
                onPressed: () {
                  bluetoothService.startDiscovery();
                },
              );
            },
          ),
        ],
      ),
      body: Consumer2<BluetoothService, MessageService>(
        builder: (context, bluetoothService, messageService, child) {
          List<Contact> connectedContacts = bluetoothService.contacts
              .where((contact) => contact.isConnected)
              .toList();

          if (connectedContacts.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bluetooth_searching,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No connected devices',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Go to Contacts tab to discover and connect to devices',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: connectedContacts.length,
            itemBuilder: (context, index) {
              Contact contact = connectedContacts[index];
              var lastMessage = messageService
                  .getLastMessageForContact(contact.bluetoothAddress);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppConstants.primaryColor,
                    child: Icon(
                      contact.isFavorite ? Icons.star : Icons.person,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(contact.name),
                  subtitle: Text(
                    lastMessage?.content ?? 'No messages yet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (lastMessage != null)
                        Text(
                          _formatTime(lastMessage.timestamp),
                          style: AppConstants.captionStyle,
                        ),
                      const SizedBox(height: 4),
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color:
                              contact.isConnected ? Colors.green : Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(contact: contact),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildMapTab() {
    return MapScreen();
  }

  Widget _buildContactsTab() {
    return ContactsScreen();
  }

  void _showBluetoothMenu(
      BuildContext context, BluetoothService bluetoothService) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: AppConstants.defaultPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.bluetooth_searching),
              title: const Text('Start Discovery'),
              subtitle: Text(bluetoothService.isDiscovering
                  ? 'Discovering...'
                  : 'Find nearby devices'),
              onTap: () {
                Navigator.pop(context);
                bluetoothService.startDiscovery();
              },
            ),
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('Make Discoverable'),
              subtitle: const Text('Allow others to find your device'),
              onTap: () {
                Navigator.pop(context);
                bluetoothService.makeDiscoverable();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _broadcastStatus(String statusId) {
    final messageService = Provider.of<MessageService>(context, listen: false);
    messageService.broadcastStatusMessage(statusId);

    var statusMessage =
        AppConstants.statusMessages.firstWhere((msg) => msg.id == statusId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Broadcasted: ${statusMessage.text}'),
        backgroundColor: statusMessage.color,
      ),
    );
  }

  void _broadcastLocationPing() {
    final messageService = Provider.of<MessageService>(context, listen: false);
    messageService.broadcastLocationPing(customMessage: 'I am here!');

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Location ping sent to all connected devices'),
        backgroundColor: AppConstants.primaryColor,
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h';
    } else {
      return '${difference.inDays}d';
    }
  }
}
