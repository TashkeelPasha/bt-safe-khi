import 'package:flutter/material.dart';

import '../utils/constants.dart';

class StatusButtons extends StatelessWidget {
  final Function(String) onStatusSelected;
  final VoidCallback? onLocationPing;

  const StatusButtons({
    Key? key,
    required this.onStatusSelected,
    this.onLocationPing,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Main status buttons grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.5,
          ),
          itemCount: AppConstants.statusMessages.length,
          itemBuilder: (context, index) {
            StatusMessage statusMessage = AppConstants.statusMessages[index];
            return _buildStatusButton(statusMessage);
          },
        ),

        const SizedBox(height: 16),

        // Location ping button
        if (onLocationPing != null)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onLocationPing,
              icon: const Icon(Icons.location_on),
              label: const Text('Share My Location'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: AppConstants.defaultRadius,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatusButton(StatusMessage statusMessage) {
    return Material(
      elevation: 2,
      borderRadius: AppConstants.defaultRadius,
      child: InkWell(
        onTap: () => onStatusSelected(statusMessage.id),
        borderRadius: AppConstants.defaultRadius,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                statusMessage.color.withOpacity(0.8),
                statusMessage.color,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: AppConstants.defaultRadius,
          ),
          child: Padding(
            padding: AppConstants.smallPadding,
            child: Row(
              children: [
                Icon(
                  statusMessage.icon,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusMessage.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Quick Actions Widget for common actions
class QuickActions extends StatelessWidget {
  final VoidCallback? onScan;
  final VoidCallback? onMakeDiscoverable;
  final VoidCallback? onLocationRefresh;
  final VoidCallback? onViewMap;

  const QuickActions({
    Key? key,
    this.onScan,
    this.onMakeDiscoverable,
    this.onLocationRefresh,
    this.onViewMap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildQuickAction(
          icon: Icons.bluetooth_searching,
          label: 'Scan',
          onTap: onScan,
          color: Colors.blue,
        ),
        _buildQuickAction(
          icon: Icons.visibility,
          label: 'Discoverable',
          onTap: onMakeDiscoverable,
          color: Colors.green,
        ),
        _buildQuickAction(
          icon: Icons.refresh,
          label: 'Refresh',
          onTap: onLocationRefresh,
          color: Colors.orange,
        ),
        _buildQuickAction(
          icon: Icons.map,
          label: 'Map',
          onTap: onViewMap,
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    required Color color,
  }) {
    return Column(
      children: [
        Material(
          elevation: 4,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// Status Indicator Widget
class StatusIndicator extends StatelessWidget {
  final String status;
  final bool isOnline;
  final DateTime? lastSeen;

  const StatusIndicator({
    Key? key,
    required this.status,
    required this.isOnline,
    this.lastSeen,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: isOnline ? Colors.green : Colors.grey,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          isOnline ? 'Online' : _formatLastSeen(),
          style: TextStyle(
            fontSize: 12,
            color: isOnline ? Colors.green : Colors.grey,
          ),
        ),
      ],
    );
  }

  String _formatLastSeen() {
    if (lastSeen == null) return 'Unknown';

    final difference = DateTime.now().difference(lastSeen!);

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
