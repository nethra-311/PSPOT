import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/parking_filters.dart';
import 'package:rainwater_calculator/providers/parking_filter_controller.dart';
import 'package:rainwater_calculator/repositories/parking_repository.dart';

void main() {
  const repository = DemoParkingRepository();
  final locations = repository.getLocations();

  test('empty filters return all locations', () {
    expect(ParkingFilters.empty.apply(locations).length, locations.length);
  });

  test('filters by availability status', () {
    const filters = ParkingFilters(statuses: {AvailabilityStatus.full});
    final results = filters.apply(locations);
    expect(results.every((loc) => !loc.isAvailable), isTrue);
    expect(results, isNotEmpty);
  });

  test('filters by multiple criteria together', () {
    const filters = ParkingFilters(
      statuses: {AvailabilityStatus.available},
      maxHourlyRateInr: 30,
      categories: {ParkingCategory.covered, ParkingCategory.evCharging},
    );
    final results = filters.apply(locations);
    expect(results, isNotEmpty);
    for (final loc in results) {
      expect(loc.hourlyRateInr <= 30, isTrue);
      expect(loc.isCovered, isTrue);
      expect(loc.hasEvCharging, isTrue);
      expect(AvailabilityStatus.fromLocation(loc), AvailabilityStatus.available);
    }
  });

  test('resetFilters clears every active filter and notifies listeners', () {
    final controller = ParkingFilterController();
    var notifyCount = 0;
    controller.addListener(() => notifyCount += 1);

    controller.toggleStatus(AvailabilityStatus.limited);
    controller.setMaxHourlyRate(20);
    controller.toggleCategory(ParkingCategory.evCharging);
    expect(controller.activeFilterCount, 3);

    controller.resetFilters();
    expect(controller.hasActiveFilters, isFalse);
    expect(controller.activeFilterCount, 0);
    expect(controller.applyTo(locations).length, locations.length);
    expect(notifyCount, 4);
  });
}
