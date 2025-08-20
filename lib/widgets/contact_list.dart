import 'package:flutter/material.dart';

import '../models/contact.dart';
import '../utils/constants.dart';

class ContactList extends StatelessWidget {
  final List<Contact> contacts;
  final Function(Contact)? onContactTap;
  final Function(Contact)? onContactLongPress;
  final bool showConnectionStatus;
  final bool showLastSeen;

  const ContactList({
    Key? key,
    required this.contacts,
    this.onContactTap,
    this.onContactLongPress,
    this.showConnectionStatus = true,
    this.showLastSeen = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (contacts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No contacts',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Add contacts to start messaging',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return ContactListItem(
          contact: contact,
          onTap: onContactTap != null ? () => onContactTap!(contact) : null,
          onLongPress: onContactLongPress != null
              ? () => onContactLongPress!(contact)
              : null,
          showConnectionStatus: showConnectionStatus,
          showLastSeen: showLastSeen,
        );
      },
    );
  }
}

class ContactListItem extends StatelessWidget {
  final Contact contact;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showConnectionStatus;
  final bool showLastSeen;

  const ContactListItem({
    Key? key,
    required this.contact,
    this.onTap,
    this.onLongPress,
    this.showConnectionStatus = true,
    this.showLastSeen = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: _buildAvatar(),
        title: Text(
          contact.name,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: _buildSubtitle(),
        trailing: _buildTrailing(),
        onTap: onTap,
        onLongPress: onLongPress,
      ),
    );
  }

  Widget _buildAvatar() {
    return Stack(
      children: [
        CircleAvatar(
          backgroundColor:
              contact.isFavorite ? Colors.orange : AppConstants.primaryColor,
          child: Icon(
            contact.isFavorite ? Icons.star : Icons.person,
            color: Colors.white,
          ),
        ),
        if (showConnectionStatus)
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
    );
  }

  Widget _buildSubtitle() {
    List<Widget> subtitleWidgets = [];

    // Bluetooth address
    subtitleWidgets.add(
      Text(
        contact.bluetoothAddress,
        style: AppConstants.captionStyle,
      ),
    );

    // Connection status and last seen
    if (showLastSeen || showConnectionStatus) {
      subtitleWidgets.add(const SizedBox(height: 2));

      List<String> statusParts = [];

      if (showConnectionStatus) {
        statusParts.add(contact.isConnected ? 'Connected' : 'Disconnected');
      }

      if (showLastSeen) {
        statusParts.add('Last seen: ${_formatLastSeen(contact.lastSeen)}');
      }

      subtitleWidgets.add(
        Text(
          statusParts.join(' • '),
          style: TextStyle(
            fontSize: 12,
            color: contact.isConnected ? Colors.green : Colors.grey,
          ),
        ),
      );
    }

    // Status message
    if (contact.status != null) {
      subtitleWidgets.add(const SizedBox(height: 2));
      subtitleWidgets.add(
        Text(
          'Status: ${contact.status}',
          style: const TextStyle(
            fontSize: 12,
            fontStyle: FontStyle.italic,
            color: Colors.blue,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: subtitleWidgets,
    );
  }

  Widget _buildTrailing() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (contact.isFavorite)
          const Icon(
            Icons.star,
            color: Colors.orange,
            size: 16,
          ),
        const SizedBox(height: 4),
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: contact.isConnected ? Colors.green : Colors.grey,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }

  String _formatLastSeen(DateTime lastSeen) {
    final difference = DateTime.now().difference(lastSeen);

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

// Contact Grid Widget for compact display
class ContactGrid extends StatelessWidget {
  final List<Contact> contacts;
  final Function(Contact)? onContactTap;
  final int crossAxisCount;

  const ContactGrid({
    Key? key,
    required this.contacts,
    this.onContactTap,
    this.crossAxisCount = 2,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (contacts.isEmpty) {
      return const Center(
        child: Text(
          'No contacts',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.2,
      ),
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return ContactGridItem(
          contact: contact,
          onTap: onContactTap != null ? () => onContactTap!(contact) : null,
        );
      },
    );
  }
}

class ContactGridItem extends StatelessWidget {
  final Contact contact;
  final VoidCallback? onTap;

  const ContactGridItem({
    Key? key,
    required this.contact,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppConstants.defaultRadius,
        child: Padding(
          padding: AppConstants.smallPadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: contact.isFavorite
                        ? Colors.orange
                        : AppConstants.primaryColor,
                    child: Icon(
                      contact.isFavorite ? Icons.star : Icons.person,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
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
              const SizedBox(height: 8),
              Text(
                contact.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                contact.isConnected ? 'Online' : 'Offline',
                style: TextStyle(
                  fontSize: 10,
                  color: contact.isConnected ? Colors.green : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
