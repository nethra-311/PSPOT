/// Lifecycle status of a parking booking.
enum BookingStatus {
  active('Active'),
  completed('Completed'),
  cancelled('Cancelled');

  const BookingStatus(this.label);

  final String label;
}

/// Immutable record of a user parking slot booking with full details and
/// JSON persistence support.
class ParkingBooking {
  const ParkingBooking({
    required this.id,
    required this.locationId,
    required this.locationName,
    required this.locationAddress,
    required this.slotId,
    required this.slotNumber,
    required this.hourlyRateInr,
    required this.durationHours,
    required this.createdAt,
    required this.startTime,
    this.driverName = '',
    this.vehicleNumber = '',
    this.isCancelled = false,
  });

  final String id;
  final String locationId;
  final String locationName;
  final String locationAddress;
  final String slotId;
  final String slotNumber;
  final int hourlyRateInr;
  final int durationHours;
  final DateTime createdAt;
  final DateTime startTime;
  final String driverName;
  final String vehicleNumber;
  final bool isCancelled;

  DateTime get endTime => startTime.add(Duration(hours: durationHours));

  int get totalChargeInr => hourlyRateInr * durationHours;

  /// Computes lifecycle status relative to [referenceTime] (defaults to now).
  BookingStatus statusAt([DateTime? referenceTime]) {
    if (isCancelled) return BookingStatus.cancelled;
    final now = referenceTime ?? DateTime.now();
    if (endTime.isBefore(now)) return BookingStatus.completed;
    return BookingStatus.active;
  }

  /// Returns true when this active booking's time window overlaps `[start, end)`.
  bool overlapsWindow(DateTime start, DateTime end) {
    if (isCancelled) return false;
    return start.isBefore(endTime) && end.isAfter(startTime);
  }

  ParkingBooking copyWith({
    bool? isCancelled,
  }) {
    return ParkingBooking(
      id: id,
      locationId: locationId,
      locationName: locationName,
      locationAddress: locationAddress,
      slotId: slotId,
      slotNumber: slotNumber,
      hourlyRateInr: hourlyRateInr,
      durationHours: durationHours,
      createdAt: createdAt,
      startTime: startTime,
      driverName: driverName,
      vehicleNumber: vehicleNumber,
      isCancelled: isCancelled ?? this.isCancelled,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'locationId': locationId,
      'locationName': locationName,
      'locationAddress': locationAddress,
      'slotId': slotId,
      'slotNumber': slotNumber,
      'hourlyRateInr': hourlyRateInr,
      'durationHours': durationHours,
      'createdAt': createdAt.toIso8601String(),
      'startTime': startTime.toIso8601String(),
      'driverName': driverName,
      'vehicleNumber': vehicleNumber,
      'isCancelled': isCancelled,
    };
  }

  factory ParkingBooking.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['createdAt'] as String);
    return ParkingBooking(
      id: json['id'] as String,
      locationId: json['locationId'] as String,
      locationName: json['locationName'] as String,
      locationAddress: json['locationAddress'] as String,
      slotId: json['slotId'] as String,
      slotNumber: json['slotNumber'] as String,
      hourlyRateInr: (json['hourlyRateInr'] as num).toInt(),
      durationHours: (json['durationHours'] as num).toInt(),
      createdAt: createdAt,
      startTime: json['startTime'] != null
          ? DateTime.parse(json['startTime'] as String)
          : createdAt,
      driverName: (json['driverName'] as String?) ?? '',
      vehicleNumber: (json['vehicleNumber'] as String?) ?? '',
      isCancelled: (json['isCancelled'] as bool?) ?? false,
    );
  }
}
