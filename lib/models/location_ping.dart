class LocationPing {
  final double latitude;
  final double longitude;
  final String address;
  final DateTime timestamp;
  final String? message;

  LocationPing({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.timestamp,
    this.message,
  });

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'message': message,
    };
  }

  factory LocationPing.fromMap(Map<String, dynamic> map) {
    return LocationPing(
      latitude: map['latitude'],
      longitude: map['longitude'],
      address: map['address'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      message: map['message'],
    );
  }

  // Check if location is within Karachi bounds
  bool isInKarachi() {
    // Karachi approximate bounds
    return latitude >= 24.7 &&
        latitude <= 25.1 &&
        longitude >= 66.9 &&
        longitude <= 67.3;
  }

  double distanceFrom(LocationPing other) {
    // Simple distance calculation (in meters)
    const double earthRadius = 6371000; // Earth radius in meters
    double lat1Rad = latitude * (3.14159 / 180);
    double lat2Rad = other.latitude * (3.14159 / 180);
    double deltaLatRad = (other.latitude - latitude) * (3.14159 / 180);
    double deltaLonRad = (other.longitude - longitude) * (3.14159 / 180);

    double a = (deltaLatRad / 2).abs() * (deltaLatRad / 2).abs() +
        (lat1Rad).abs() *
            (lat2Rad).abs() *
            (deltaLonRad / 2).abs() *
            (deltaLonRad / 2).abs();
    double c = 2 * (a.abs());

    return earthRadius * c;
  }
}
