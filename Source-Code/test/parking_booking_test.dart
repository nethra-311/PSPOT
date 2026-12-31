import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/parking_booking.dart';
import 'package:rainwater_calculator/models/parking_slot.dart';
import 'package:rainwater_calculator/providers/parking_booking_controller.dart';
import 'package:rainwater_calculator/repositories/booking_repository.dart';
import 'package:rainwater_calculator/repositories/parking_repository.dart';
import 'package:rainwater_calculator/repositories/parking_state_repository.dart';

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

class _InMemoryBookingRepository implements BookingRepository {
  List<ParkingBooking> stored = [];

  @override
  Future<List<ParkingBooking>> getAll() async => List.of(stored);

  @override
  Future<void> saveAll(List<ParkingBooking> bookings) async {
    stored = List.of(bookings);
  }

  @override
  Future<void> clear() async {
    stored = [];
  }
}

void main() {
  test('validates inputs, prevents overlaps/duplicates, and persists bookings',
      () async {
    const parkingRepo = DemoParkingRepository();
    final bookingRepo = _InMemoryBookingRepository();
    final stateRepo = _InMemoryStateRepository();
    final controller = ParkingBookingController(
      repository: parkingRepo,
      bookingRepository: bookingRepo,
      stateRepository: stateRepo,
    );

    final location = parkingRepo.getLocations().first;
    final availableSlots = controller
        .getSlotsForLocation(location.id)
        .where((s) => s.status == SlotStatus.available)
        .toList();
    final start = DateTime.now().add(const Duration(hours: 1));

    // Rejects invalid driver name
    final badName = await controller.confirmBooking(
      location: location,
      slotId: availableSlots.first.id,
      durationHours: 2,
      driverName: 'A',
      vehicleNumber: 'TN 37 AB 1234',
      startTime: start,
    );
    expect(badName.isSuccess, isFalse);

    // Rejects invalid vehicle number
    final badVehicle = await controller.confirmBooking(
      location: location,
      slotId: availableSlots.first.id,
      durationHours: 2,
      driverName: 'Arun Kumar',
      vehicleNumber: '12',
      startTime: start,
    );
    expect(badVehicle.isSuccess, isFalse);

    // Valid booking succeeds with unique ID & persists
    final result = await controller.confirmBooking(
      location: location,
      slotId: availableSlots[0].id,
      durationHours: 2,
      driverName: 'Arun Kumar',
      vehicleNumber: 'TN 37 AB 1234',
      startTime: start,
    );
    expect(result.isSuccess, isTrue);
    final booking = result.booking!;
    expect(booking.id.startsWith('PS-'), isTrue);
    expect(booking.totalChargeInr, location.hourlyRateInr * 2);
    expect(bookingRepo.stored.length, 1);

    // Prevents duplicate overlapping booking for the same vehicle
    final duplicateVehicle = await controller.confirmBooking(
      location: location,
      slotId: availableSlots[1].id,
      durationHours: 2,
      driverName: 'Arun Kumar',
      vehicleNumber: 'tn37ab1234',
      startTime: start.add(const Duration(minutes: 30)),
    );
    expect(duplicateVehicle.isSuccess, isFalse);

    // Hydrating a new controller restores persisted booking and slot occupancy
    final reloaded = ParkingBookingController(
      repository: parkingRepo,
      bookingRepository: bookingRepo,
      stateRepository: stateRepo,
    );
    await reloaded.loadBookings();
    expect(reloaded.bookings.length, 1);
    expect(
      reloaded
          .getSlotsForLocation(location.id)
          .firstWhere((s) => s.id == availableSlots[0].id)
          .status,
      SlotStatus.occupied,
    );

    // Cancellation releases the slot and persists
    expect(await reloaded.cancelBooking(booking.id), isTrue);
    expect(reloaded.activeBookings, isEmpty);
    expect(
      reloaded
          .getSlotsForLocation(location.id)
          .firstWhere((s) => s.id == availableSlots[0].id)
          .status,
      SlotStatus.available,
    );
  });
}
