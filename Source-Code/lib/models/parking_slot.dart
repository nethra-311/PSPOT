/// Visual and selection state of an individual parking slot.
enum SlotStatus {
  available('Available'),
  occupied('Occupied'),
  unavailable('Unavailable');

  const SlotStatus(this.label);

  final String label;
}

/// Immutable representation of a single parking bay inside a facility.
class ParkingSlot {
  const ParkingSlot({
    required this.id,
    required this.locationId,
    required this.slotNumber,
    required this.status,
    required this.hourlyRateInr,
    this.isCovered = false,
    this.isEv = false,
  });

  final String id;
  final String locationId;
  final String slotNumber;
  final SlotStatus status;
  final int hourlyRateInr;
  final bool isCovered;
  final bool isEv;

  bool get isSelectable => status == SlotStatus.available;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'locationId': locationId,
      'slotNumber': slotNumber,
      'status': status.name,
      'hourlyRateInr': hourlyRateInr,
      'isCovered': isCovered,
      'isEv': isEv,
    };
  }

  factory ParkingSlot.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String?;
    final status = SlotStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => SlotStatus.available,
    );
    return ParkingSlot(
      id: json['id'] as String,
      locationId: json['locationId'] as String,
      slotNumber: json['slotNumber'] as String,
      status: status,
      hourlyRateInr: (json['hourlyRateInr'] as num).toInt(),
      isCovered: (json['isCovered'] as bool?) ?? false,
      isEv: (json['isEv'] as bool?) ?? false,
    );
  }

  ParkingSlot copyWith({
    SlotStatus? status,
  }) {
    return ParkingSlot(
      id: id,
      locationId: locationId,
      slotNumber: slotNumber,
      status: status ?? this.status,
      hourlyRateInr: hourlyRateInr,
      isCovered: isCovered,
      isEv: isEv,
    );
  }
}
