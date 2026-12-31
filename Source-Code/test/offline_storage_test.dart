import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/parking_booking.dart';
import 'package:rainwater_calculator/models/parking_slot.dart';
import 'package:rainwater_calculator/providers/parking_booking_controller.dart';
import 'package:rainwater_calculator/repositories/booking_repository.dart';
import 'package:rainwater_calculator/repositories/parking_repository.dart';
import 'package:rainwater_calculator/repositories/parking_state_repository.dart';

class _InMemoryBookingRepository implements BookingRepository {
  List<ParkingBooking> stored = [];

  @override
  Future<List<ParkingBooking>> getAll() async => List.of(stored);

  @override
  Future<void> saveAll(List<ParkingBooking> bookings) async {
    stored = List.of(bookings);
  }

  @override
  Future<void> clear() async => stored = [];
}

class _InMemoryStateRepository implements ParkingStateRepository {
  ParkSpotSnapshot? snapshot;

  @override
  Future<ParkSpotSnapshot?> loadSnapshot() async => snapshot;

  @override
  Future<void> saveSnapshot(ParkSpotSnapshot snapshot) async {
    this.snapshot = snapshot;
  }

  @override
  Future<void> clearSnapshot() async => snapshot = null;
}

void main() {
  test('persists locations, Admin edits, and bookings across restart',
      () async {
    final bookingRepo = _InMemoryBookingRepository();
    final stateRepo = _InMemoryStateRepository();

    final controller = ParkingBookingController(
      repository: const DemoParkingRepository(),
      bookingRepository: bookingRepo,
      stateRepository: stateRepo,
    );

    final added = controller.addLocation(
      name: 'Vadavalli Plaza',
      area: 'Vadavalli',
      address: 'Marudhamalai Rd, Coimbatore',
      latitude: 11.024,
      longitude: 76.905,
      totalSlots: 30,
      availableSlots: 20,
      hourlyRateInr: 25,
      isCovered: true,
    );
    expect(
      controller.addSlotToLocation(
        locationId: added.id,
        slotNumber: 'Z-01',
        isEv: true,
      ),
      isNull,
    );
    expect(
      controller.updateLocationPricing(
        locationId: added.id,
        hourlyRateText: '45',
      ),
      isNull,
    );

    final slot = controller
        .getSlotsForLocation(added.id)
        .firstWhere((s) => s.slotNumber == 'Z-01');
    final bookingResult = await controller.confirmBooking(
      location: controller.getLocations().firstWhere((l) => l.id == added.id),
      slotId: slot.id,
      durationHours: 2,
      driverName: 'Meena',
      vehicleNumber: 'TN 38 ZZ 4321',
      startTime: DateTime.now().add(const Duration(hours: 1)),
    );
    expect(bookingResult.isSuccess, isTrue);

    // Export backup JSON and reject corrupted JSON
    final exported = controller.exportBackupJson();
    expect(await controller.importBackupJson('{bad json'), isNotNull);
    expect(await controller.importBackupJson('{"schemaVersion": 99}'), isNotNull);

    // Reload a fresh controller simulating app restart
    final restarted = ParkingBookingController(
      repository: const DemoParkingRepository(),
      bookingRepository: bookingRepo,
      stateRepository: stateRepo,
    );
    await restarted.loadBookings();

    final restoredLoc =
        restarted.getLocations().firstWhere((l) => l.id == added.id);
    expect(restoredLoc.hourlyRateInr, 45);
    expect(
      restarted
          .getSlotsForLocation(added.id)
          .any((s) => s.slotNumber == 'Z-01' && s.status == SlotStatus.occupied),
      isTrue,
    );
    expect(restarted.bookings.length, 1);

    // Restore from exported JSON onto a clean controller
    final fresh = ParkingBookingController(
      repository: const DemoParkingRepository(),
      bookingRepository: _InMemoryBookingRepository(),
      stateRepository: _InMemoryStateRepository(),
    );
    expect(await fresh.importBackupJson(exported), isNull);
    expect(fresh.getLocations().any((l) => l.id == added.id), isTrue);
    expect(fresh.bookings.length, 1);
  });
}
