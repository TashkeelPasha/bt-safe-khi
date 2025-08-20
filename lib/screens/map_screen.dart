import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/location_ping.dart';
import '../models/message.dart';
import '../services/location_service.dart';
import '../services/message_service.dart';
import '../services/bluetooth_service.dart';
import '../utils/constants.dart';

class MapScreen extends StatefulWidget {
  final LocationPing? initialLocation;
  final String? title;

  const MapScreen({
    Key? key,
    this.initialLocation,
    this.title,
  }) : super(key: key);

  @override
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  bool _showLocationMessages = true;
  bool _showMyLocation = true;

  @override
  void initState() {
    super.initState();
    _centerOnLocation();
  }

  void _centerOnLocation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialLocation != null) {
        _mapController.move(
          LatLng(widget.initialLocation!.latitude,
              widget.initialLocation!.longitude),
          AppConstants.defaultZoom,
        );
      } else {
        // Center on Karachi
        _mapController.move(
          LatLng(AppConstants.karachiLatitude, AppConstants.karachiLongitude),
          AppConstants.defaultZoom,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Map'),
        actions: [
          IconButton(
            icon: Icon(
              _showMyLocation ? Icons.my_location : Icons.location_disabled,
              color: _showMyLocation ? Colors.blue : Colors.grey,
            ),
            onPressed: () {
              setState(() {
                _showMyLocation = !_showMyLocation;
              });
            },
          ),
          IconButton(
            icon: Icon(
              _showLocationMessages ? Icons.message : Icons.message_outlined,
              color: _showLocationMessages ? Colors.blue : Colors.grey,
            ),
            onPressed: () {
              setState(() {
                _showLocationMessages = !_showLocationMessages;
              });
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'center_karachi':
                  _centerOnKarachi();
                  break;
                case 'center_me':
                  _centerOnMyLocation();
                  break;
                case 'landmarks':
                  _showLandmarksDialog();
                  break;
                case 'location_history':
                  _showLocationHistoryDialog();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'center_karachi',
                child: Row(
                  children: [
                    Icon(Icons.location_city),
                    SizedBox(width: 8),
                    Text('Center on Karachi'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'center_me',
                child: Row(
                  children: [
                    Icon(Icons.my_location),
                    SizedBox(width: 8),
                    Text('Center on Me'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'landmarks',
                child: Row(
                  children: [
                    Icon(Icons.place),
                    SizedBox(width: 8),
                    Text('Landmarks'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'location_history',
                child: Row(
                  children: [
                    Icon(Icons.history),
                    SizedBox(width: 8),
                    Text('Location History'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer3<LocationService, MessageService, BluetoothService>(
        builder: (context, locationService, messageService, bluetoothService,
            child) {
          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.initialLocation != null
                  ? LatLng(widget.initialLocation!.latitude,
                      widget.initialLocation!.longitude)
                  : LatLng(AppConstants.karachiLatitude,
                      AppConstants.karachiLongitude),
              initialZoom: AppConstants.defaultZoom,
              minZoom: AppConstants.minZoom,
              maxZoom: AppConstants.maxZoom,
              // Restrict to Karachi bounds
              cameraConstraint: CameraConstraint.contain(
                bounds: LatLngBounds(
                  LatLng(AppConstants.karachiSouthBound,
                      AppConstants.karachiWestBound),
                  LatLng(AppConstants.karachiNorthBound,
                      AppConstants.karachiEastBound),
                ),
              ),
            ),
            children: [
              // Map tiles (OpenStreetMap)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.bluetooth_messenger',
                maxZoom: 18,
              ),

              // Karachi landmarks
              MarkerLayer(
                markers: _buildLandmarkMarkers(),
              ),

              // Current location
              if (_showMyLocation && locationService.currentPosition != null)
                MarkerLayer(
                  markers: [
                    _buildCurrentLocationMarker(locationService),
                  ],
                ),

              // Location messages from conversations
              if (_showLocationMessages)
                MarkerLayer(
                  markers: _buildLocationMessageMarkers(
                      messageService, bluetoothService),
                ),

              // Specific location (if showing single location)
              if (widget.initialLocation != null)
                MarkerLayer(
                  markers: [
                    _buildSpecificLocationMarker(widget.initialLocation!),
                  ],
                ),
            ],
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            mini: true,
            heroTag: 'zoom_in',
            onPressed: () {
              _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom + 1,
              );
            },
            child: const Icon(Icons.zoom_in),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            mini: true,
            heroTag: 'zoom_out',
            onPressed: () {
              _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom - 1,
              );
            },
            child: const Icon(Icons.zoom_out),
          ),
          const SizedBox(height: 16),
          Consumer<MessageService>(
            builder: (context, messageService, child) {
              return FloatingActionButton(
                heroTag: 'share_location',
                onPressed: () => _shareCurrentLocation(messageService),
                child: const Icon(Icons.share_location),
              );
            },
          ),
        ],
      ),
    );
  }

  List<Marker> _buildLandmarkMarkers() {
    return KarachiLandmarks.landmarks.map((landmark) {
      return Marker(
        point: LatLng(landmark.latitude, landmark.longitude),
        width: 30,
        height: 30,
        child: GestureDetector(
          onTap: () => _showLandmarkInfo(landmark),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.8),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(
              Icons.place,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      );
    }).toList();
  }

  Marker _buildCurrentLocationMarker(LocationService locationService) {
    return Marker(
      point: LatLng(
        locationService.currentPosition!.latitude,
        locationService.currentPosition!.longitude,
      ),
      width: 40,
      height: 40,
      child: GestureDetector(
        onTap: () => _showCurrentLocationInfo(locationService),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.8),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: const Icon(
            Icons.my_location,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }

  List<Marker> _buildLocationMessageMarkers(
      MessageService messageService, BluetoothService bluetoothService) {
    List<Message> locationMessages = messageService.getLocationMessages();

    return locationMessages
        .map((message) {
          if (message.locationPing == null) return null;

          // Find contact name
          String senderName = message.senderName;
          try {
            var contact = bluetoothService.contacts
                .firstWhere((c) => c.bluetoothAddress == message.senderId);
            senderName = contact.name;
          } catch (e) {
            // Use message sender name if contact not found
          }

          return Marker(
            point: LatLng(
              message.locationPing!.latitude,
              message.locationPing!.longitude,
            ),
            width: 35,
            height: 35,
            child: GestureDetector(
              onTap: () => _showLocationMessageInfo(message, senderName),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.8),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.person_pin_circle,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ),
          );
        })
        .where((marker) => marker != null)
        .cast<Marker>()
        .toList();
  }

  Marker _buildSpecificLocationMarker(LocationPing locationPing) {
    return Marker(
      point: LatLng(locationPing.latitude, locationPing.longitude),
      width: 50,
      height: 50,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.9),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: const Icon(
          Icons.location_on,
          color: Colors.white,
          size: 35,
        ),
      ),
    );
  }

  void _centerOnKarachi() {
    _mapController.move(
      LatLng(AppConstants.karachiLatitude, AppConstants.karachiLongitude),
      AppConstants.defaultZoom,
    );
  }

  void _centerOnMyLocation() {
    final locationService =
        Provider.of<LocationService>(context, listen: false);
    if (locationService.currentPosition != null) {
      _mapController.move(
        LatLng(
          locationService.currentPosition!.latitude,
          locationService.currentPosition!.longitude,
        ),
        15.0,
      );
    } else {
      locationService.getCurrentLocation().then((_) {
        if (locationService.currentPosition != null) {
          _mapController.move(
            LatLng(
              locationService.currentPosition!.latitude,
              locationService.currentPosition!.longitude,
            ),
            15.0,
          );
        }
      });
    }
  }

  void _showLandmarkInfo(Landmark landmark) {
    final locationService =
        Provider.of<LocationService>(context, listen: false);
    double? distance = locationService.currentPosition != null
        ? locationService.calculateDistance(
            locationService.currentPosition!.latitude,
            locationService.currentPosition!.longitude,
            landmark.latitude,
            landmark.longitude,
          )
        : null;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(landmark.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Latitude: ${landmark.latitude.toStringAsFixed(4)}'),
            Text('Longitude: ${landmark.longitude.toStringAsFixed(4)}'),
            if (distance != null) ...[
              const SizedBox(height: 8),
              Text('Distance: ${locationService.formatDistance(distance)}'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _mapController.move(
                  LatLng(landmark.latitude, landmark.longitude), 16.0);
            },
            child: const Text('Go There'),
          ),
        ],
      ),
    );
  }

  void _showCurrentLocationInfo(LocationService locationService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('My Current Location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(locationService.currentAddress),
            const SizedBox(height: 8),
            Text('Context: ${locationService.getLocationContext()}'),
            const SizedBox(height: 8),
            Text(
                'Latitude: ${locationService.currentPosition!.latitude.toStringAsFixed(4)}'),
            Text(
                'Longitude: ${locationService.currentPosition!.longitude.toStringAsFixed(4)}'),
            Text(
                'Accuracy: ±${locationService.currentPosition!.accuracy.round()}m'),
          ],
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

  void _showLocationMessageInfo(Message message, String senderName) {
    final locationPing = message.locationPing!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$senderName Location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Address: ${locationPing.address}'),
            if (locationPing.message != null) ...[
              const SizedBox(height: 8),
              Text('Message: ${locationPing.message}'),
            ],
            const SizedBox(height: 8),
            Text('Sent: ${_formatDateTime(message.timestamp)}'),
            const SizedBox(height: 8),
            Text(
                'Coordinates: ${locationPing.latitude.toStringAsFixed(4)}, ${locationPing.longitude.toStringAsFixed(4)}'),
          ],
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

  void _showLandmarksDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Karachi Landmarks'),
        content: Container(
          width: double.maxFinite,
          height: 300,
          child: ListView.builder(
            itemCount: KarachiLandmarks.landmarks.length,
            itemBuilder: (context, index) {
              Landmark landmark = KarachiLandmarks.landmarks[index];
              return ListTile(
                leading: const Icon(Icons.place),
                title: Text(landmark.name),
                onTap: () {
                  Navigator.pop(context);
                  _mapController.move(
                    LatLng(landmark.latitude, landmark.longitude),
                    16.0,
                  );
                },
              );
            },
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

  void _showLocationHistoryDialog() {
    final locationService =
        Provider.of<LocationService>(context, listen: false);
    List<LocationPing> history = locationService.getRecentLocations();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recent Locations'),
        content: Container(
          width: double.maxFinite,
          height: 300,
          child: history.isEmpty
              ? const Center(child: Text('No location history'))
              : ListView.builder(
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    LocationPing ping = history[index];
                    return ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(ping.address),
                      subtitle: Text(_formatDateTime(ping.timestamp)),
                      onTap: () {
                        Navigator.pop(context);
                        _mapController.move(
                          LatLng(ping.latitude, ping.longitude),
                          15.0,
                        );
                      },
                    );
                  },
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

  void _shareCurrentLocation(MessageService messageService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share Location'),
        content: const Text(
            'Broadcast your current location to all connected devices?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              messageService.broadcastLocationPing(
                  customMessage: 'My current location');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content:
                        Text('Location shared with all connected devices')),
              );
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
