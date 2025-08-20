import 'package:bluetooth_messenger/models/location_ping.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/contact.dart';
import '../models/message.dart';
import '../services/message_service.dart';
import '../services/location_service.dart';
import '../utils/constants.dart';
import '../widgets/message_bubble.dart';
import 'map_screen.dart';

class ChatScreen extends StatefulWidget {
  final Contact contact;

  const ChatScreen({Key? key, required this.contact}) : super(key: key);

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.contact.name),
            Text(
              widget.contact.isConnected ? 'Connected' : 'Disconnected',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              widget.contact.isFavorite ? Icons.star : Icons.star_border,
              color: widget.contact.isFavorite ? Colors.yellow : null,
            ),
            onPressed: _toggleFavorite,
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'location':
                  _showLocationPingDialog();
                  break;
                case 'quick_message':
                  _showQuickMessageDialog();
                  break;
                case 'view_location':
                  _viewContactLocation();
                  break;
                case 'export':
                  _exportChat();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'location',
                child: Row(
                  children: [
                    Icon(Icons.location_on),
                    SizedBox(width: 8),
                    Text('Send Location'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'quick_message',
                child: Row(
                  children: [
                    Icon(Icons.flash_on),
                    SizedBox(width: 8),
                    Text('Quick Message'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'view_location',
                child: Row(
                  children: [
                    Icon(Icons.map),
                    SizedBox(width: 8),
                    Text('View on Map'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.download),
                    SizedBox(width: 8),
                    Text('Export Chat'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _buildMessageList(),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    return Consumer<MessageService>(
      builder: (context, messageService, child) {
        List<Message> messages = messageService
            .getConversationMessages(widget.contact.bluetoothAddress);

        if (messages.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.message,
                  size: 64,
                  color: Colors.grey,
                ),
                SizedBox(height: 16),
                Text(
                  'No messages yet',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Start the conversation!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        // Auto-scroll to bottom when new message arrives
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });

        return ListView.builder(
          controller: _scrollController,
          padding: AppConstants.smallPadding,
          itemCount: messages.length,
          itemBuilder: (context, index) {
            Message message = messages[index];
            bool isMe = message.senderId != widget.contact.bluetoothAddress;

            return MessageBubble(
              message: message,
              isMe: isMe,
              onLocationTap: message.locationPing != null
                  ? () => _showLocationOnMap(message.locationPing!)
                  : null,
            );
          },
        );
      },
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: AppConstants.smallPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 5,
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAttachmentDialog,
          ),
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: widget.contact.isConnected
                    ? 'Type a message...'
                    : 'Device is disconnected',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              enabled: widget.contact.isConnected,
              maxLength: AppConstants.maxMessageLength,
              buildCounter: (context,
                  {required currentLength,
                  required isFocused,
                  required maxLength}) {
                return null; // Hide counter
              },
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            mini: true,
            onPressed: widget.contact.isConnected ? _sendMessage : null,
            child: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }

  void _sendMessage() {
    String content = _messageController.text.trim();
    if (content.isEmpty || !widget.contact.isConnected) return;

    final messageService = Provider.of<MessageService>(context, listen: false);
    messageService.sendTextMessage(widget.contact.bluetoothAddress, content);

    _messageController.clear();
  }

  void _toggleFavorite() {
    // This would be handled by BluetoothService
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.contact.isFavorite
            ? 'Removed from favorites'
            : 'Added to favorites'),
      ),
    );
  }

  void _showAttachmentDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: AppConstants.defaultPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.location_on, color: Colors.blue),
              title: const Text('Send Location'),
              onTap: () {
                Navigator.pop(context);
                _sendLocationPing();
              },
            ),
            ListTile(
              leading: const Icon(Icons.emoji_emotions, color: Colors.orange),
              title: const Text('Send Status'),
              onTap: () {
                Navigator.pop(context);
                _showStatusDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.flash_on, color: Colors.green),
              title: const Text('Quick Message'),
              onTap: () {
                Navigator.pop(context);
                _showQuickMessageDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _sendLocationPing() {
    final messageService = Provider.of<MessageService>(context, listen: false);
    messageService.sendLocationPing(
      widget.contact.bluetoothAddress,
      customMessage: 'Here is my location',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Location sent')),
    );
  }

  void _showLocationPingDialog() {
    final TextEditingController locationMessageController =
        TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Add an optional message with your location:'),
            const SizedBox(height: 12),
            TextField(
              controller: locationMessageController,
              decoration: const InputDecoration(
                hintText: 'Optional message...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              final messageService =
                  Provider.of<MessageService>(context, listen: false);
              messageService.sendLocationPing(
                widget.contact.bluetoothAddress,
                customMessage: locationMessageController.text.trim().isEmpty
                    ? null
                    : locationMessageController.text.trim(),
              );
            },
            child: const Text('Send Location'),
          ),
        ],
      ),
    );
  }

  void _showQuickMessageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quick Messages'),
        content: Container(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: MessageTemplates.quickMessages.length,
            itemBuilder: (context, index) {
              String template = MessageTemplates.quickMessages[index];
              return ListTile(
                title: Text(template),
                onTap: () {
                  Navigator.pop(context);
                  final messageService =
                      Provider.of<MessageService>(context, listen: false);
                  messageService.sendTextMessage(
                      widget.contact.bluetoothAddress, template);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showStatusDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Status'),
        content: Container(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: AppConstants.statusMessages.length,
            itemBuilder: (context, index) {
              var statusMessage = AppConstants.statusMessages[index];
              return ListTile(
                leading: Icon(statusMessage.icon, color: statusMessage.color),
                title: Text(statusMessage.text),
                onTap: () {
                  Navigator.pop(context);
                  final messageService =
                      Provider.of<MessageService>(context, listen: false);
                  messageService.sendTextMessage(
                      widget.contact.bluetoothAddress, statusMessage.text);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _viewContactLocation() {
    final messageService = Provider.of<MessageService>(context, listen: false);
    List<Message> locationMessages = messageService
        .getConversationMessages(widget.contact.bluetoothAddress)
        .where((msg) =>
            msg.type == MessageType.location && msg.locationPing != null)
        .toList();

    if (locationMessages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No location messages found')),
      );
      return;
    }

    // Show the latest location
    Message latestLocationMessage = locationMessages.last;
    _showLocationOnMap(latestLocationMessage.locationPing!);
  }

  void _showLocationOnMap(LocationPing locationPing) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MapScreen(
          initialLocation: locationPing,
          title: '${widget.contact.name} Location',
        ),
      ),
    );
  }

  void _exportChat() {
    final messageService = Provider.of<MessageService>(context, listen: false);
    String chatExport =
        messageService.exportMessagesAsText(widget.contact.bluetoothAddress);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chat Export'),
        content: SingleChildScrollView(
          child: Text(chatExport),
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
}
