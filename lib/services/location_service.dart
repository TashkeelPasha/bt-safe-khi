import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/location_ping.dart';
import '../utils/constants.dart';

class LocationService extends ChangeNotifier {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  // Current location state
  Position? _currentPosition;
  String _currentAddress = 'Unknown Location';
  bool _isLocationEnabled = false;
  bool _hasPermission = false;
  bool _isGettingLocation = false;

  // Location history
  final List<LocationPing> _locationHistory = [];

  // Location settings
  final LocationSettings _locationSettings = const LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 10, // Update every 10 meters
  );

  // Getters
  Position? get currentPosition => _currentPosition;
  String get currentAddress => _currentAddress;
  bool get isLocationEnabled => _isLocationEnabled;
  bool get hasPermission => _hasPermission;
  bool get isGettingLocation => _isGettingLocation;
  List<LocationPing> get locationHistory => _locationHistory;

  // Initialize location service
  Future<void> initialize() async {
    try {
      await _checkPermissions();
      await _checkLocationService();

      if (_hasPermission && _isLocationEnabled) {
        await getCurrentLocation();
      }

      // Load location history
      await _loadLocationHistory();

      notifyListeners();
    } catch (e) {
      print('Failed to initialize location service: $e');
    }
  }

  // Check and request location permissions
  Future<void> _checkPermissions() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      _hasPermission = permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e) {
      print('Permission check failed: $e');
      _hasPermission = false;
    }
  }

  // Check if location service is enabled
  Future<void> _checkLocationService() async {
    try {
      _isLocationEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      print('Location service check failed: $e');
      _isLocationEnabled = false;
    }
  }

  // Get current location
  Future<Position?> getCurrentLocation() async {
    if (!_hasPermission || !_isLocationEnabled) {
      print('Location permission or service not available');
      return null;
    }

    if (_isGettingLocation) {
      return _currentPosition;
    }

    try {
      _isGettingLocation = true;
      notifyListeners();

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      _currentPosition = position;

      // Get address for the location
      await _updateAddress(position.latitude, position.longitude);

      _isGettingLocation = false;
      notifyListeners();

      return position;
    } catch (e) {
      print('Failed to get location: $e');
      _isGettingLocation = false;
      notifyListeners();
      return null;
    }
  }

  // Update address from coordinates
  Future<void> _updateAddress(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks =
          await placemarkFromCoordinates(latitude, longitude);

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;

        // Build readable address for Karachi context
        List<String> addressParts = [];

        if (place.street?.isNotEmpty == true) {
          addressParts.add(place.street!);
        }
        if (place.subLocality?.isNotEmpty == true) {
          addressParts.add(place.subLocality!);
        }
        if (place.locality?.isNotEmpty == true) {
          addressParts.add(place.locality!);
        }
        if (place.administrativeArea?.isNotEmpty == true) {
          addressParts.add(place.administrativeArea!);
        }

        _currentAddress = addressParts.join(', ');

        // Fallback to coordinates if address is empty
        if (_currentAddress.isEmpty) {
          _currentAddress =
              'Lat: ${latitude.toStringAsFixed(4)}, Lng: ${longitude.toStringAsFixed(4)}';
        }

        // Add Karachi context if not mentioned
        if (!_currentAddress.toLowerCase().contains('karachi') &&
            _isInKarachi(latitude, longitude)) {
          _currentAddress += ', Karachi';
        }
      } else {
        _currentAddress =
            'Lat: ${latitude.toStringAsFixed(4)}, Lng: ${longitude.toStringAsFixed(4)}';
      }
    } catch (e) {
      print('Failed to get address: $e');
      _currentAddress =
          'Lat: ${latitude.toStringAsFixed(4)}, Lng: ${longitude.toStringAsFixed(4)}';
    }
  }

  // Create location ping
  Future<LocationPing?> createLocationPing({String? customMessage}) async {
    Position? position = _currentPosition ?? await getCurrentLocation();

    if (position == null) {
      return null;
    }

    LocationPing locationPing = LocationPing(
      latitude: position.latitude,
      longitude: position.longitude,
      address: _currentAddress,
      timestamp: DateTime.now(),
      message: customMessage,
    );

    // Add to history
    _locationHistory.insert(0, locationPing);

    // Keep only last 50 location pings
    if (_locationHistory.length > 50) {
      _locationHistory.removeLast();
    }

    // Save to preferences
    await _saveLocationHistory();

    notifyListeners();
    return locationPing;
  }

  // Get location ping at specific coordinates
  Future<LocationPing?> getLocationPingAt(double latitude, double longitude,
      {String? message}) async {
    try {
      await _updateAddress(latitude, longitude);

      LocationPing locationPing = LocationPing(
        latitude: latitude,
        longitude: longitude,
        address: _currentAddress,
        timestamp: DateTime.now(),
        message: message,
      );

      return locationPing;
    } catch (e) {
      print('Failed to create location ping: $e');
      return null;
    }
  }

  // Check if coordinates are in Karachi
  bool _isInKarachi(double latitude, double longitude) {
    return latitude >= AppConstants.karachiSouthBound &&
        latitude <= AppConstants.karachiNorthBound &&
        longitude >= AppConstants.karachiWestBound &&
        longitude <= AppConstants.karachiEastBound;
  }

  // Calculate distance between two points
  double calculateDistance(double startLatitude, double startLongitude,
      double endLatitude, double endLongitude) {
    return Geolocator.distanceBetween(
        startLatitude, startLongitude, endLatitude, endLongitude);
  }

  // Get distance to landmark
  double? getDistanceToLandmark(String landmarkName) {
    if (_currentPosition == null) return null;

    try {
      Landmark landmark = KarachiLandmarks.landmarks.firstWhere(
          (l) => l.name.toLowerCase().contains(landmarkName.toLowerCase()));

      return calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        landmark.latitude,
        landmark.longitude,
      );
    } catch (e) {
      return null;
    }
  }

  // Get nearest landmark
  Landmark? getNearestLandmark() {
    if (_currentPosition == null) return null;

    Landmark? nearest;
    double minDistance = double.infinity;

    for (Landmark landmark in KarachiLandmarks.landmarks) {
      double distance = calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        landmark.latitude,
        landmark.longitude,
      );

      if (distance < minDistance) {
        minDistance = distance;
        nearest = landmark;
      }
    }

    return nearest;
  }

  // Format distance for display
  String formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.round()}m';
    } else {
      return '${(distanceInMeters / 1000).toStringAsFixed(1)}km';
    }
  }

  // Get readable location context
  String getLocationContext() {
    if (_currentPosition == null) return 'Location not available';

    // Check if in Karachi
    bool inKarachi =
        _isInKarachi(_currentPosition!.latitude, _currentPosition!.longitude);
    if (!inKarachi) {
      return 'Outside Karachi area';
    }

    // Get nearest landmark
    Landmark? nearest = getNearestLandmark();
    if (nearest != null) {
      double distance = calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        nearest.latitude,
        nearest.longitude,
      );

      return 'Near ${nearest.name} (${formatDistance(distance)})';
    }

    return _currentAddress;
  }

  // Start location tracking
  StreamSubscription<Position>? _positionStreamSubscription;

  Future<void> startLocationTracking() async {
    if (!_hasPermission || !_isLocationEnabled) {
      return;
    }

    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: _locationSettings,
    ).listen(
      (Position position) {
        _currentPosition = position;
        _updateAddress(position.latitude, position.longitude);
        notifyListeners();
      },
      onError: (error) {
        print('Location tracking error: $error');
      },
    );
  }

  // Stop location tracking
  void stopLocationTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
  }

  // Save location history to preferences
  Future<void> _saveLocationHistory() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      List<String> historyJson = _locationHistory
          .take(20)
          .map((location) =>
              '${location.latitude},${location.longitude},${location.address},${location.timestamp.millisecondsSinceEpoch}')
          .toList();

      await prefs.setStringList('location_history', historyJson);
    } catch (e) {
      print('Failed to save location history: $e');
    }
  }

  // Load location history from preferences
  Future<void> _loadLocationHistory() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      List<String>? historyJson = prefs.getStringList('location_history');

      if (historyJson != null) {
        _locationHistory.clear();
        for (String locationStr in historyJson) {
          List<String> parts = locationStr.split(',');
          if (parts.length >= 4) {
            LocationPing ping = LocationPing(
              latitude: double.parse(parts[0]),
              longitude: double.parse(parts[1]),
              address: parts[2],
              timestamp:
                  DateTime.fromMillisecondsSinceEpoch(int.parse(parts[3])),
            );
            _locationHistory.add(ping);
          }
        }
      }
    } catch (e) {
      print('Failed to load location history: $e');
    }
  }

  // Clear location history
  Future<void> clearLocationHistory() async {
    _locationHistory.clear();
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('location_history');
    notifyListeners();
  }

  // Get recent locations
  List<LocationPing> getRecentLocations({int limit = 10}) {
    return _locationHistory.take(limit).toList();
  }

  @override
  void dispose() {
    stopLocationTracking();
    super.dispose();
  }
}
