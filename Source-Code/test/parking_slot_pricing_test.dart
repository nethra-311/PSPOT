import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/parking_booking.dart';
import 'package:rainwater_calculator/models/parking_slot.dart';
import 'package:rainwater_calculator/providers/parking_booking_controller.dart';
import 'package:rainwater_calculator/repositories/booking_repository.dart';
import 'package:rainwater_calculator/repositories/parking_repository.dart';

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
  test('Admin slot and pricing management validates and blocks contradictions',
      () async {
    const parkingRepo = DemoParkingRepository();
    final controller = ParkingBookingController(
      repository: parkingRepo,
      bookingRepository: _InMemoryBookingRepository(),
    );

    final location = controller.getLocations().first;
    final initialTotal = location.totalSlots;

    // Add valid slot and block duplicate
    expect(
      controller.addSlotToLocation(
        locationId: location.id,
        slotNumber: 'E-01',
        isEv: true,
      ),
      isNull,
    );
    expect(
      controller.addSlotToLocation(
        locationId: location.id,
        slotNumber: 'e-01',
      ),
      isNotNull,
    );
    final updatedLoc =
        controller.getLocations().firstWhere((l) => l.id == location.id);
    expect(updatedLoc.totalSlots, initialTotal + 1);

    // Book the new slot, then verify freeing it directly is blocked
    final newSlot = controller
        .getSlotsForLocation(location.id)
        .firstWhere((s) => s.slotNumber == 'E-01');
    final bookingResult = await controller.confirmBooking(
      location: updatedLoc,
      slotId: newSlot.id,
      durationHours: 2,
      driverName: 'Karthik',
      vehicleNumber: 'TN 37 EF 9999',
      startTime: DateTime.now().add(const Duration(hours: 1)),
    );
    expect(bookingResult.isSuccess, isTrue);

    expect(
      controller.updateSlotStatus(
        locationId: location.id,
        slotId: newSlot.id,
        newStatus: SlotStatus.available,
      ),
      isNotNull,
    );

    // Pricing validation & sync without altering existing booking charge
    final originalBookingCharge = bookingResult.booking!.totalChargeInr;
    expect(
      controller.updateLocationPricing(
        locationId: location.id,
        hourlyRateText: '-10',
      ),
      isNotNull,
    );
    expect(
      controller.updateLocationPricing(
        locationId: location.id,
        hourlyRateText: '50',
      ),
      isNull,
    );
    expect(
      controller
          .getLocations()
          .firstWhere((l) => l.id == location.id)
          .hourlyRateInr,
      50,
    );
    expect(
      controller.bookings.first.totalChargeInr,
      originalBookingCharge,
    );
  });
}
