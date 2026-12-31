import 'package:flutter/foundation.dart';

import '../models/parking_filters.dart';
import '../models/parking_location.dart';

/// Shared state controller keeping parking filters synchronized between the
/// Map and Availability screens.
class ParkingFilterController extends ChangeNotifier {
  ParkingFilterController({ParkingFilters initial = ParkingFilters.empty})
      : _filters = initial;

  ParkingFilters _filters;

  ParkingFilters get filters => _filters;

  bool get hasActiveFilters => _filters.hasActiveFilters;

  int get activeFilterCount => _filters.activeFilterCount;

  void updateFilters(ParkingFilters next) {
    if (_filters == next) return;
    _filters = next;
    notifyListeners();
  }

  void toggleStatus(AvailabilityStatus status) {
    final next = Set<AvailabilityStatus>.from(_filters.statuses);
    if (!next.add(status)) {
      next.remove(status);
    }
    updateFilters(_filters.copyWith(statuses: next));
  }

  void setMaxHourlyRate(int? rate) {
    if (rate == null) {
      updateFilters(_filters.copyWith(clearMaxRate: true));
      return;
    }
    updateFilters(_filters.copyWith(maxHourlyRateInr: rate));
  }

  void toggleCategory(ParkingCategory category) {
    final next = Set<ParkingCategory>.from(_filters.categories);
    if (!next.add(category)) {
      next.remove(category);
    }
    updateFilters(_filters.copyWith(categories: next));
  }

  void resetFilters() {
    updateFilters(ParkingFilters.empty);
  }

  List<ParkingLocation> applyTo(List<ParkingLocation> locations) {
    return _filters.apply(locations);
  }
}
