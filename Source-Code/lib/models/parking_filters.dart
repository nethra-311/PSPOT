import 'parking_location.dart';

/// Availability status buckets used across Map and Availability filters.
enum AvailabilityStatus {
  available('Available'),
  limited('Limited'),
  full('Full');

  const AvailabilityStatus(this.label);

  final String label;

  static AvailabilityStatus fromLocation(ParkingLocation location) {
    if (!location.isAvailable) return AvailabilityStatus.full;
    if (location.isLowAvailability) return AvailabilityStatus.limited;
    return AvailabilityStatus.available;
  }
}

/// Supported parking facility categories for filtering.
enum ParkingCategory {
  covered('Covered'),
  evCharging('EV Charging');

  const ParkingCategory(this.label);

  final String label;

  bool matches(ParkingLocation location) {
    switch (this) {
      case ParkingCategory.covered:
        return location.isCovered;
      case ParkingCategory.evCharging:
        return location.hasEvCharging;
    }
  }
}

/// Immutable filter criteria shared consistently between Map and Availability.
class ParkingFilters {
  const ParkingFilters({
    this.statuses = const <AvailabilityStatus>{},
    this.maxHourlyRateInr,
    this.categories = const <ParkingCategory>{},
  });

  static const ParkingFilters empty = ParkingFilters();

  /// Empty set means all availability statuses are shown.
  final Set<AvailabilityStatus> statuses;

  /// Null means no maximum parking charge cap.
  final int? maxHourlyRateInr;

  /// All selected categories must be supported by the parking facility.
  final Set<ParkingCategory> categories;

  static const List<int> chargePresets = [20, 30, 40];

  bool get hasActiveFilters =>
      statuses.isNotEmpty || maxHourlyRateInr != null || categories.isNotEmpty;

  int get activeFilterCount =>
      statuses.length + (maxHourlyRateInr != null ? 1 : 0) + categories.length;

  ParkingFilters copyWith({
    Set<AvailabilityStatus>? statuses,
    int? maxHourlyRateInr,
    bool clearMaxRate = false,
    Set<ParkingCategory>? categories,
  }) {
    return ParkingFilters(
      statuses: statuses ?? this.statuses,
      maxHourlyRateInr:
          clearMaxRate ? null : (maxHourlyRateInr ?? this.maxHourlyRateInr),
      categories: categories ?? this.categories,
    );
  }

  /// Applies all active criteria together (OR within status, AND across groups).
  List<ParkingLocation> apply(List<ParkingLocation> locations) {
    if (!hasActiveFilters) {
      return locations;
    }

    return locations.where((location) {
      if (statuses.isNotEmpty &&
          !statuses.contains(AvailabilityStatus.fromLocation(location))) {
        return false;
      }

      if (maxHourlyRateInr != null &&
          location.hourlyRateInr > maxHourlyRateInr!) {
        return false;
      }

      for (final category in categories) {
        if (!category.matches(location)) {
          return false;
        }
      }

      return true;
    }).toList(growable: false);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ParkingFilters) return false;
    return other.maxHourlyRateInr == maxHourlyRateInr &&
        other.statuses.length == statuses.length &&
        other.statuses.containsAll(statuses) &&
        other.categories.length == categories.length &&
        other.categories.containsAll(categories);
  }

  @override
  int get hashCode => Object.hash(
        maxHourlyRateInr,
        Object.hashAllUnordered(statuses),
        Object.hashAllUnordered(categories),
      );
}
