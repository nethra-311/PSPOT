import 'package:latlong2/latlong.dart';

/// Immutable model representing a parking location shown on the map.
class ParkingLocation {
  const ParkingLocation({
    required this.id,
    required this.name,
    required this.area,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.totalSlots,
    required this.availableSlots,
    required this.hourlyRateInr,
    this.isCovered = false,
    this.hasEvCharging = false,
  });

  final String id;
  final String name;
  final String area;
  final String address;
  final double latitude;
  final double longitude;
  final int totalSlots;
  final int availableSlots;
  final int hourlyRateInr;
  final bool isCovered;
  final bool hasEvCharging;

  LatLng get coordinates => LatLng(latitude, longitude);

  bool get isAvailable => availableSlots > 0;

  bool get isLowAvailability =>
      availableSlots > 0 && availableSlots <= (totalSlots * 0.2).ceil();

  double get occupancyRatio =>
      totalSlots == 0 ? 0 : (totalSlots - availableSlots) / totalSlots;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'area': area,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'totalSlots': totalSlots,
      'availableSlots': availableSlots,
      'hourlyRateInr': hourlyRateInr,
      'isCovered': isCovered,
      'hasEvCharging': hasEvCharging,
    };
  }

  factory ParkingLocation.fromJson(Map<String, dynamic> json) {
    final total = (json['totalSlots'] as num).toInt();
    final available = (json['availableSlots'] as num).toInt();
    final lat = (json['latitude'] as num).toDouble();
    final lng = (json['longitude'] as num).toDouble();
    final rate = (json['hourlyRateInr'] as num).toInt();
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      throw const FormatException('Invalid coordinates in parking location.');
    }
    if (total < 1 || available < 0 || available > total || rate < 0) {
      throw const FormatException('Invalid slot counts or charges.');
    }
    return ParkingLocation(
      id: json['id'] as String,
      name: json['name'] as String,
      area: json['area'] as String,
      address: json['address'] as String,
      latitude: lat,
      longitude: lng,
      totalSlots: total,
      availableSlots: available,
      hourlyRateInr: rate,
      isCovered: (json['isCovered'] as bool?) ?? false,
      hasEvCharging: (json['hasEvCharging'] as bool?) ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ParkingLocation &&
            other.id == id &&
            other.name == name &&
            other.area == area &&
            other.address == address &&
            other.latitude == latitude &&
            other.longitude == longitude &&
            other.totalSlots == totalSlots &&
            other.availableSlots == availableSlots &&
            other.hourlyRateInr == hourlyRateInr &&
            other.isCovered == isCovered &&
            other.hasEvCharging == hasEvCharging;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        area,
        address,
        latitude,
        longitude,
        totalSlots,
        availableSlots,
        hourlyRateInr,
        isCovered,
        hasEvCharging,
      );
}
