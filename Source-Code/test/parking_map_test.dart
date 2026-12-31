import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/repositories/parking_repository.dart';

void main() {
  test('Coimbatore demo parking locations have valid, unique coordinates', () {
    const repository = DemoParkingRepository();
    final locations = repository.getLocations();

    expect(locations.length, 8);
    expect(locations.map((l) => l.id).toSet().length, locations.length);

    for (final loc in locations) {
      // Valid geographic bounds for Coimbatore, Tamil Nadu
      expect(loc.latitude, inInclusiveRange(10.90, 11.15));
      expect(loc.longitude, inInclusiveRange(76.85, 77.15));
      expect(loc.totalSlots, greaterThan(0));
      expect(loc.availableSlots, inInclusiveRange(0, loc.totalSlots));
      expect(loc.hourlyRateInr, greaterThanOrEqualTo(0));
    }
  });
}
