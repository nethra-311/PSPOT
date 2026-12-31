import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/core/utils/parking_search.dart';
import 'package:rainwater_calculator/repositories/parking_repository.dart';

void main() {
  const repository = DemoParkingRepository();
  final locations = repository.getLocations();

  test('blank query returns all locations', () {
    expect(ParkingSearch.filter(locations, '   ').length, locations.length);
  });

  test('matches by parking name', () {
    final results = ParkingSearch.filter(locations, 'Brookefields');
    expect(results.length, 1);
    expect(results.first.id, 'cbe-brookefields');
  });

  test('matches by area/location case-insensitively', () {
    final results = ParkingSearch.filter(locations, 'rs puram');
    expect(results.length, 1);
    expect(results.first.id, 'cbe-rs-puram');
  });

  test('matches by address', () {
    final results = ParkingSearch.filter(locations, 'Avinashi Rd');
    expect(results.length, 1);
    expect(results.first.id, 'cbe-peelamedu');
  });

  test('returns empty list for unknown query', () {
    expect(ParkingSearch.filter(locations, 'nonexistent-place-xyz'), isEmpty);
  });
}
