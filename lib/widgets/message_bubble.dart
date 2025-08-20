import 'package:flutter/material.dart';

import '../models/message.dart';
import '../models/location_ping.dart';
import '../utils/constants.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isMe;
  final VoidCallback? onLocationTap;

  const MessageBubble({
    Key? key,
    required this.message,
    required this.isMe,
    this.onLocationTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) _buildAvatar(),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 4),
                    child: Text(
                      message.senderName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                _buildMessageContainer(context),
                const SizedBox(height: 2),
                Padding(
                  padding: EdgeInsets.only(
                    left: isMe ? 0 : 12,
                    right: isMe ? 12 : 0,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(message.timestamp),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          message.isDelivered ? Icons.done_all : Icons.done,
                          size: 12,
                          color:
                              message.isDelivered ? Colors.blue : Colors.grey,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isMe) _buildAvatar(),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 16,
      backgroundColor: isMe ? AppConstants.primaryColor : Colors.grey,
      child: Icon(
        isMe ? Icons.person : Icons.person_outline,
        size: 18,
        color: Colors.white,
      ),
    );
  }

  Widget _buildMessageContainer(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      decoration: BoxDecoration(
        color: _getMessageColor(),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(12),
          topRight: const Radius.circular(12),
          bottomLeft: Radius.circular(isMe ? 12 : 4),
          bottomRight: Radius.circular(isMe ? 4 : 12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMessageContent(context),
            if (message.locationPing != null) ...[
              const SizedBox(height: 8),
              _buildLocationCard(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.type != MessageType.text) ...[
          Icon(
            _getMessageTypeIcon(),
            size: 16,
            color: isMe ? Colors.white : AppConstants.primaryColor,
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            message.content,
            style: TextStyle(
              color: isMe ? Colors.white : Colors.black87,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationCard(BuildContext context) {
    if (message.locationPing == null) return const SizedBox.shrink();

    final locationPing = message.locationPing!;

    return GestureDetector(
      onTap: onLocationTap,
      child: Container(
        decoration: BoxDecoration(
          color: (isMe ? Colors.white : AppConstants.primaryColor)
              .withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: (isMe ? Colors.white : AppConstants.primaryColor)
                .withOpacity(0.3),
          ),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 16,
                  color: isMe ? Colors.white : AppConstants.primaryColor,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Location',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isMe ? Colors.white : AppConstants.primaryColor,
                      fontSize: 12,
                    ),
                  ),
                ),
                Icon(
                  Icons.open_in_new,
                  size: 14,
                  color: isMe ? Colors.white : AppConstants.primaryColor,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              locationPing.address,
              style: TextStyle(
                color: isMe ? Colors.white.withOpacity(0.9) : Colors.black87,
                fontSize: 12,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (locationPing.message != null) ...[
              const SizedBox(height: 4),
              Text(
                locationPing.message!,
                style: TextStyle(
                  color: isMe ? Colors.white.withOpacity(0.9) : Colors.black87,
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getMessageColor() {
    if (isMe) {
      switch (message.type) {
        case MessageType.status:
          return AppConstants.primaryColor;
        case MessageType.location:
          return Colors.green;
        case MessageType.broadcast:
          return Colors.orange;
        default:
          return AppConstants.primaryColor;
      }
    } else {
      return Colors.grey.shade100;
    }
  }

  IconData _getMessageTypeIcon() {
    switch (message.type) {
      case MessageType.status:
        return Icons.info;
      case MessageType.location:
        return Icons.location_on;
      case MessageType.broadcast:
        return Icons.campaign;
      default:
        return Icons.message;
    }
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

// Message Input Widget
class MessageInput extends StatefulWidget {
  final Function(String) onSendMessage;
  final VoidCallback? onAttachmentTap;
  final bool isEnabled;
  final String? hintText;

  const MessageInput({
    Key? key,
    required this.onSendMessage,
    this.onAttachmentTap,
    this.isEnabled = true,
    this.hintText,
  }) : super(key: key);

  @override
  _MessageInputState createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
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
          if (widget.onAttachmentTap != null)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: widget.isEnabled ? widget.onAttachmentTap : null,
            ),
          Expanded(
            child: TextField(
              controller: _controller,
              enabled: widget.isEnabled,
              decoration: InputDecoration(
                hintText: widget.hintText ?? 'Type a message...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              maxLength: AppConstants.maxMessageLength,
              buildCounter: (context,
                  {required currentLength,
                  required isFocused,
                  required maxLength}) {
                return null; // Hide counter
              },
              onSubmitted: (text) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            mini: true,
            onPressed: widget.isEnabled ? _sendMessage : null,
            child: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      widget.onSendMessage(text);
      _controller.clear();
    }
  }
}
