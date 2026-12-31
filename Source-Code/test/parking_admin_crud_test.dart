import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/models/parking_booking.dart';
import 'package:rainwater_calculator/models/parking_location.dart';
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
  test('Admin CRUD validates, syncs locations, and preserves bookings',
      () async {
    final controller = ParkingBookingController(
      repository: const DemoParkingRepository(),
      bookingRepository: _InMemoryBookingRepository(),
    );
    final initialCount = controller.getLocations().length;

    // Validation catches bad latitude & available > total
    expect(
      ParkingBookingController.validateLocationInput(
        name: 'Saibaba Colony Lot',
        area: 'Saibaba Colony',
        address: 'NSR Road, Coimbatore',
        latitudeText: '200',
        longitudeText: '76.94',
        totalSlotsText: '40',
        availableSlotsText: '20',
        hourlyRateText: '25',
      ),
      isNotNull,
    );
    expect(
      ParkingBookingController.validateLocationInput(
        name: 'Saibaba Colony Lot',
        area: 'Saibaba Colony',
        address: 'NSR Road, Coimbatore',
        latitudeText: '11.028',
        longitudeText: '76.94',
        totalSlotsText: '20',
        availableSlotsText: '30',
        hourlyRateText: '25',
      ),
      isNotNull,
    );

    // Create
    final created = controller.addLocation(
      name: 'Saibaba Colony Lot',
      area: 'Saibaba Colony',
      address: 'NSR Road, Coimbatore',
      latitude: 11.028,
      longitude: 76.94,
      totalSlots: 40,
      availableSlots: 25,
      hourlyRateInr: 25,
      isCovered: true,
    );
    expect(controller.getLocations().length, initialCount + 1);

    // Create a booking on the new location
    final availableSlot = controller
        .getSlotsForLocation(created.id)
        .firstWhere((s) => s.status == SlotStatus.available);
    final bookingResult = await controller.confirmBooking(
      location: created,
      slotId: availableSlot.id,
      durationHours: 2,
      driverName: 'Priya',
      vehicleNumber: 'TN 38 CD 5678',
      startTime: DateTime.now().add(const Duration(hours: 1)),
    );
    expect(bookingResult.isSuccess, isTrue);

    // Update location name and charges and confirm it syncs
    final updated = ParkingLocation(
      id: created.id,
      name: 'Saibaba Colony Plaza',
      area: created.area,
      address: created.address,
      latitude: created.latitude,
      longitude: created.longitude,
      totalSlots: created.totalSlots,
      availableSlots: created.availableSlots,
      hourlyRateInr: 35,
      isCovered: created.isCovered,
      hasEvCharging: created.hasEvCharging,
    );
    expect(controller.updateLocation(updated), isTrue);
    final refreshed =
        controller.getLocations().firstWhere((loc) => loc.id == created.id);
    expect(refreshed.name, 'Saibaba Colony Plaza');
    expect(refreshed.hourlyRateInr, 35);

    // Delete location while preserving booking record
    expect(controller.deleteLocation(created.id), isTrue);
    expect(controller.getLocations().length, initialCount);
    expect(controller.bookings.length, 1);
    expect(controller.bookingCountForLocation(created.id), 1);
  });
}
