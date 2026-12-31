import 'package:flutter/foundation.dart';

import '../models/parking_booking.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../repositories/booking_repository.dart';
import '../repositories/parking_repository.dart';
import '../repositories/parking_state_repository.dart';

/// Result returned when attempting to create a booking.
class BookingResult {
  const BookingResult.success(this.booking) : errorMessage = null;
  const BookingResult.failure(this.errorMessage) : booking = null;

  final ParkingBooking? booking;
  final String? errorMessage;

  bool get isSuccess => booking != null;
}

/// Shared state controller managing live demo slots, validation, duplicate /
/// overlap prevention, unique ID generation, and local persistence.
class ParkingBookingController extends ChangeNotifier {
  ParkingBookingController({
    ParkingRepository repository = const DemoParkingRepository(),
    BookingRepository? bookingRepository,
    ParkingStateRepository? stateRepository,
  })  : _baseLocations = List<ParkingLocation>.from(repository.getLocations()),
        _bookingRepository = bookingRepository ?? const LocalBookingRepository(),
        _stateRepository =
            stateRepository ?? const LocalParkingStateRepository() {
    for (final location in _baseLocations) {
      _slotsByLocation[location.id] = _buildSlotsForLocation(location);
    }
  }

  final List<ParkingLocation> _baseLocations;
  final BookingRepository _bookingRepository;
  final ParkingStateRepository _stateRepository;
  final Map<String, List<ParkingSlot>> _slotsByLocation = {};
  final List<ParkingBooking> _bookings = [];
  int _bookingCounter = 0;
  bool _isLoaded = false;
  String? _lastStorageError;

  bool get isLoaded => _isLoaded;
  String? get lastStorageError => _lastStorageError;

  ParkSpotSnapshot _buildSnapshot() {
    return ParkSpotSnapshot(
      locations: List<ParkingLocation>.from(_baseLocations),
      slotsByLocation: _slotsByLocation.map(
        (key, list) => MapEntry(key, List<ParkingSlot>.from(list)),
      ),
      bookings: List<ParkingBooking>.from(_bookings),
    );
  }

  Future<void> _persistState() async {
    String? error;
    try {
      await _stateRepository.saveSnapshot(_buildSnapshot());
    } catch (e) {
      error = 'Failed to save offline data: $e';
    }
    try {
      await _bookingRepository.saveAll(_bookings);
    } catch (e) {
      error ??= 'Failed to save offline bookings: $e';
    }
    if (_lastStorageError != error) {
      _lastStorageError = error;
      notifyListeners();
    }
  }

  /// Exports all locations, slots, Admin changes, and bookings as JSON.
  String exportBackupJson() {
    return LocalParkingStateRepository.encodeBackup(_buildSnapshot());
  }

  /// Validates and restores a full snapshot from JSON, persisting locally.
  /// Returns an error message on failure, or `null` on success.
  Future<String?> importBackupJson(String rawJson) async {
    try {
      final snapshot = LocalParkingStateRepository.decodeBackup(rawJson);
      _baseLocations
        ..clear()
        ..addAll(snapshot.locations);
      _slotsByLocation
        ..clear()
        ..addAll(snapshot.slotsByLocation);
      _bookings
        ..clear()
        ..addAll(snapshot.bookings);
      _bookingCounter = _bookings.length;
      _isLoaded = true;
      _lastStorageError = null;
      notifyListeners();
      await _persistState();
      return null;
    } on FormatException catch (e) {
      return e.message;
    } catch (_) {
      return 'Invalid backup JSON. Please check the data and try again.';
    }
  }

  List<ParkingBooking> get bookings =>
      List<ParkingBooking>.unmodifiable(_bookings);

  List<ParkingBooking> get activeBookings =>
      _bookings.where((b) => !b.isCancelled).toList(growable: false);

  /// Loads full persisted snapshot (locations, slots, Admin edits, bookings)
  /// with graceful fallback to legacy booking-only storage.
  Future<void> loadBookings() async {
    try {
      final snapshot = await _stateRepository.loadSnapshot();
      if (snapshot != null && snapshot.locations.isNotEmpty) {
        _baseLocations
          ..clear()
          ..addAll(snapshot.locations);
        _slotsByLocation
          ..clear()
          ..addAll(snapshot.slotsByLocation);
        _bookings
          ..clear()
          ..addAll(snapshot.bookings);
        _bookingCounter = _bookings.length;
        _lastStorageError = null;
        _isLoaded = true;
        notifyListeners();
        return;
      }

      final saved = await _bookingRepository.getAll();
      _bookings
        ..clear()
        ..addAll(saved);
      _bookingCounter = _bookings.length;

      for (final location in _baseLocations) {
        _slotsByLocation[location.id] = _buildSlotsForLocation(location);
      }
      for (final booking in activeBookings) {
        final slots = _slotsByLocation[booking.locationId];
        if (slots == null) continue;
        final index = slots.indexWhere((s) => s.id == booking.slotId);
        if (index >= 0) {
          slots[index] = slots[index].copyWith(status: SlotStatus.occupied);
        }
      }
      _lastStorageError = null;
    } catch (e) {
      _lastStorageError = 'Could not restore offline data. Using defaults.';
    }

    _isLoaded = true;
    notifyListeners();
  }

  /// Generates a readable, unique booking ID (e.g. `PS-20261231-0001A7`).
  String generateBookingId([DateTime? timestamp]) {
    final now = timestamp ?? DateTime.now();
    _bookingCounter += 1;
    final datePart =
        '${now.year.toString().padLeft(4, '0')}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final seqPart = _bookingCounter.toString().padLeft(4, '0');
    final suffix = (now.microsecondsSinceEpoch % 256)
        .toRadixString(16)
        .toUpperCase()
        .padLeft(2, '0');
    final candidate = 'PS-$datePart-$seqPart$suffix';
    if (_bookings.any((b) => b.id == candidate)) {
      return '$candidate-${_bookings.length + 1}';
    }
    return candidate;
  }

  /// Validates driver name, vehicle number, duration, and start time.
  /// Returns an error message when invalid, or `null` when valid.
  static String? validateDetails({
    required String driverName,
    required String vehicleNumber,
    required int durationHours,
    required DateTime startTime,
  }) {
    final trimmedName = driverName.trim();
    if (trimmedName.length < 2) {
      return 'Please enter a valid driver name (at least 2 characters).';
    }

    final normalizedVehicle = _normalizeVehicle(vehicleNumber);
    if (normalizedVehicle.length < 5 ||
        !RegExp(r'^[A-Z0-9-]+$').hasMatch(normalizedVehicle)) {
      return 'Please enter a valid vehicle number (e.g. TN 37 AB 1234).';
    }

    if (durationHours < 1 || durationHours > 12) {
      return 'Booking duration must be between 1 and 12 hours.';
    }

    if (startTime.isBefore(DateTime.now().subtract(const Duration(minutes: 5)))) {
      return 'Start time cannot be in the past.';
    }

    return null;
  }

  /// Checks for overlapping or duplicate active bookings by slot or vehicle.
  String? findOverlapConflict({
    required String slotId,
    required String vehicleNumber,
    required DateTime startTime,
    required int durationHours,
  }) {
    final endTime = startTime.add(Duration(hours: durationHours));
    final normalizedVehicle = _normalizeVehicle(vehicleNumber);

    for (final existing in activeBookings) {
      if (!existing.overlapsWindow(startTime, endTime)) continue;

      if (existing.slotId == slotId) {
        return 'This slot is already booked during the selected time window (${existing.id}).';
      }

      if (normalizedVehicle.isNotEmpty &&
          _normalizeVehicle(existing.vehicleNumber) == normalizedVehicle) {
        return 'Vehicle $normalizedVehicle already has an active booking (${existing.id}) during this time.';
      }
    }
    return null;
  }

  static String _normalizeVehicle(String raw) {
    return raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
  }

  /// Validates parking location inputs for Admin Create/Edit operations.
  static String? validateLocationInput({
    required String name,
    required String area,
    required String address,
    required String latitudeText,
    required String longitudeText,
    required String totalSlotsText,
    required String availableSlotsText,
    required String hourlyRateText,
  }) {
    if (name.trim().length < 2) {
      return 'Location name must be at least 2 characters.';
    }
    if (area.trim().length < 2) {
      return 'Area name must be at least 2 characters.';
    }
    if (address.trim().length < 5) {
      return 'Address must be at least 5 characters.';
    }

    final lat = double.tryParse(latitudeText.trim());
    if (lat == null || lat < -90 || lat > 90) {
      return 'Latitude must be a valid number between -90 and 90.';
    }

    final lng = double.tryParse(longitudeText.trim());
    if (lng == null || lng < -180 || lng > 180) {
      return 'Longitude must be a valid number between -180 and 180.';
    }

    final totalSlots = int.tryParse(totalSlotsText.trim());
    if (totalSlots == null || totalSlots < 1) {
      return 'Total capacity must be at least 1 slot.';
    }

    final availableSlots = int.tryParse(availableSlotsText.trim());
    if (availableSlots == null ||
        availableSlots < 0 ||
        availableSlots > totalSlots) {
      return 'Available slots must be between 0 and $totalSlots.';
    }

    final rate = int.tryParse(hourlyRateText.trim());
    if (rate == null || rate < 0) {
      return 'Parking charges must be 0 or greater.';
    }

    return null;
  }

  /// Counts all booking records (active, completed, cancelled) referencing [locationId].
  int bookingCountForLocation(String locationId) {
    return _bookings.where((b) => b.locationId == locationId).length;
  }

  /// Creates a new parking location and syncs listeners (Map, Availability, Admin).
  ParkingLocation addLocation({
    required String name,
    required String area,
    required String address,
    required double latitude,
    required double longitude,
    required int totalSlots,
    required int availableSlots,
    required int hourlyRateInr,
    bool isCovered = false,
    bool hasEvCharging = false,
  }) {
    final slug = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final id = 'loc-${slug.isEmpty ? 'lot' : slug}-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final created = ParkingLocation(
      id: id,
      name: name.trim(),
      area: area.trim(),
      address: address.trim(),
      latitude: latitude,
      longitude: longitude,
      totalSlots: totalSlots,
      availableSlots: availableSlots.clamp(0, totalSlots),
      hourlyRateInr: hourlyRateInr,
      isCovered: isCovered,
      hasEvCharging: hasEvCharging,
    );
    _baseLocations.add(created);
    _slotsByLocation[created.id] = _buildSlotsForLocation(created);
    notifyListeners();
    _persistState();
    return created;
  }

  /// Updates an existing parking location while preserving its bookings.
  bool updateLocation(ParkingLocation updated) {
    final index = _baseLocations.indexWhere((loc) => loc.id == updated.id);
    if (index < 0) return false;

    _baseLocations[index] = updated;
    final rebuilt = _buildSlotsForLocation(updated);
    // Keep currently active booked slots marked occupied.
    for (final booking in activeBookings) {
      if (booking.locationId != updated.id) continue;
      final slotIndex = rebuilt.indexWhere((s) => s.id == booking.slotId);
      if (slotIndex >= 0) {
        rebuilt[slotIndex] = rebuilt[slotIndex].copyWith(
          status: SlotStatus.occupied,
        );
      }
    }
    _slotsByLocation[updated.id] = rebuilt;
    notifyListeners();
    _persistState();
    return true;
  }

  /// Adds a new parking slot to [locationId], validates uniqueness, updates
  /// capacity counts, and notifies all modules.
  String? addSlotToLocation({
    required String locationId,
    required String slotNumber,
    bool isEv = false,
  }) {
    final trimmed = slotNumber.trim().toUpperCase();
    if (trimmed.length < 2) {
      return 'Slot number must be at least 2 characters (e.g. E-01).';
    }
    final locIndex = _baseLocations.indexWhere((loc) => loc.id == locationId);
    final slots = _slotsByLocation[locationId];
    if (locIndex < 0 || slots == null) {
      return 'Parking facility not found.';
    }
    if (slots.any((s) => s.slotNumber.toUpperCase() == trimmed)) {
      return 'Slot $trimmed already exists at this facility.';
    }

    final location = _baseLocations[locIndex];
    final newSlot = ParkingSlot(
      id: '$locationId-$trimmed',
      locationId: locationId,
      slotNumber: trimmed,
      status: SlotStatus.available,
      hourlyRateInr: location.hourlyRateInr,
      isCovered: location.isCovered,
      isEv: isEv,
    );
    slots.add(newSlot);

    _baseLocations[locIndex] = ParkingLocation(
      id: location.id,
      name: location.name,
      area: location.area,
      address: location.address,
      latitude: location.latitude,
      longitude: location.longitude,
      totalSlots: location.totalSlots + 1,
      availableSlots: (location.availableSlots + 1).clamp(
        0,
        location.totalSlots + 1,
      ),
      hourlyRateInr: location.hourlyRateInr,
      isCovered: location.isCovered,
      hasEvCharging: location.hasEvCharging || isEv,
    );

    notifyListeners();
    _persistState();
    return null;
  }

  /// Updates an individual slot's availability while preventing contradictory
  /// states (such as freeing a slot currently held by an active booking).
  String? updateSlotStatus({
    required String locationId,
    required String slotId,
    required SlotStatus newStatus,
  }) {
    final locIndex = _baseLocations.indexWhere((loc) => loc.id == locationId);
    final slots = _slotsByLocation[locationId];
    if (locIndex < 0 || slots == null) {
      return 'Parking facility not found.';
    }

    final slotIndex = slots.indexWhere((s) => s.id == slotId);
    if (slotIndex < 0) {
      return 'Slot not found.';
    }

    final slot = slots[slotIndex];
    if (slot.status == newStatus) {
      return null;
    }

    final hasActiveBooking = activeBookings.any(
      (b) => b.locationId == locationId && b.slotId == slotId,
    );
    if (hasActiveBooking && newStatus != SlotStatus.occupied) {
      return 'Slot ${slot.slotNumber} has an active booking. Cancel the booking before changing its status.';
    }

    final location = _baseLocations[locIndex];
    int nextAvailable = location.availableSlots;
    if (slot.status == SlotStatus.available &&
        newStatus != SlotStatus.available) {
      nextAvailable = (nextAvailable - 1).clamp(0, location.totalSlots);
    } else if (slot.status != SlotStatus.available &&
        newStatus == SlotStatus.available) {
      nextAvailable = (nextAvailable + 1).clamp(0, location.totalSlots);
    }

    slots[slotIndex] = slot.copyWith(status: newStatus);
    _baseLocations[locIndex] = ParkingLocation(
      id: location.id,
      name: location.name,
      area: location.area,
      address: location.address,
      latitude: location.latitude,
      longitude: location.longitude,
      totalSlots: location.totalSlots,
      availableSlots: nextAvailable,
      hourlyRateInr: location.hourlyRateInr,
      isCovered: location.isCovered,
      hasEvCharging: location.hasEvCharging,
    );

    notifyListeners();
    _persistState();
    return null;
  }

  /// Updates hourly parking charges for a facility and all its slots without
  /// altering previously recorded booking totals.
  String? updateLocationPricing({
    required String locationId,
    required String hourlyRateText,
  }) {
    final rate = int.tryParse(hourlyRateText.trim());
    if (rate == null || rate < 0) {
      return 'Hourly charge must be a valid number (0 or greater).';
    }

    final locIndex = _baseLocations.indexWhere((loc) => loc.id == locationId);
    final slots = _slotsByLocation[locationId];
    if (locIndex < 0 || slots == null) {
      return 'Parking facility not found.';
    }

    final location = _baseLocations[locIndex];
    _baseLocations[locIndex] = ParkingLocation(
      id: location.id,
      name: location.name,
      area: location.area,
      address: location.address,
      latitude: location.latitude,
      longitude: location.longitude,
      totalSlots: location.totalSlots,
      availableSlots: location.availableSlots,
      hourlyRateInr: rate,
      isCovered: location.isCovered,
      hasEvCharging: location.hasEvCharging,
    );

    for (var i = 0; i < slots.length; i++) {
      final s = slots[i];
      slots[i] = ParkingSlot(
        id: s.id,
        locationId: s.locationId,
        slotNumber: s.slotNumber,
        status: s.status,
        hourlyRateInr: rate,
        isCovered: s.isCovered,
        isEv: s.isEv,
      );
    }

    notifyListeners();
    _persistState();
    return null;
  }

  /// Deletes a parking location while preserving all historical booking records.
  bool deleteLocation(String locationId) {
    final index = _baseLocations.indexWhere((loc) => loc.id == locationId);
    if (index < 0) return false;

    _baseLocations.removeAt(index);
    _slotsByLocation.remove(locationId);
    notifyListeners();
    _persistState();
    return true;
  }

  /// Returns live [ParkingLocation] list reflecting active bookings/cancellations.
  List<ParkingLocation> getLocations() {
    return _baseLocations.map(getLocationById).toList(growable: false);
  }

  ParkingLocation getLocationById(ParkingLocation base) {
    final bookedDelta = _bookings
        .where((b) => b.locationId == base.id && !b.isCancelled)
        .length;
    final adjustedAvailable = (base.availableSlots - bookedDelta).clamp(
      0,
      base.totalSlots,
    );
    if (adjustedAvailable == base.availableSlots) return base;
    return ParkingLocation(
      id: base.id,
      name: base.name,
      area: base.area,
      address: base.address,
      latitude: base.latitude,
      longitude: base.longitude,
      totalSlots: base.totalSlots,
      availableSlots: adjustedAvailable,
      hourlyRateInr: base.hourlyRateInr,
      isCovered: base.isCovered,
      hasEvCharging: base.hasEvCharging,
    );
  }

  /// Returns the interactive slot grid for a parking facility.
  List<ParkingSlot> getSlotsForLocation(String locationId) {
    final slots = _slotsByLocation[locationId];
    if (slots == null) return const [];
    return List<ParkingSlot>.unmodifiable(slots);
  }

  /// Validates, prevents duplicates/overlaps, saves locally, and returns a
  /// structured [BookingResult].
  Future<BookingResult> confirmBooking({
    required ParkingLocation location,
    required String slotId,
    required int durationHours,
    required String driverName,
    required String vehicleNumber,
    required DateTime startTime,
    String? bookingId,
  }) async {
    final validationError = validateDetails(
      driverName: driverName,
      vehicleNumber: vehicleNumber,
      durationHours: durationHours,
      startTime: startTime,
    );
    if (validationError != null) {
      return BookingResult.failure(validationError);
    }

    final slots = _slotsByLocation[location.id];
    if (slots == null) {
      return const BookingResult.failure('Selected parking facility not found.');
    }

    final slotIndex = slots.indexWhere((slot) => slot.id == slotId);
    if (slotIndex < 0) {
      return const BookingResult.failure('Selected parking slot not found.');
    }

    final slot = slots[slotIndex];
    if (!slot.isSelectable) {
      return BookingResult.failure(
        'Slot ${slot.slotNumber} is currently ${slot.status.label.toLowerCase()}.',
      );
    }

    final conflict = findOverlapConflict(
      slotId: slotId,
      vehicleNumber: vehicleNumber,
      startTime: startTime,
      durationHours: durationHours,
    );
    if (conflict != null) {
      return BookingResult.failure(conflict);
    }

    final created = ParkingBooking(
      id: bookingId ?? generateBookingId(),
      locationId: location.id,
      locationName: location.name,
      locationAddress: location.address,
      slotId: slot.id,
      slotNumber: slot.slotNumber,
      hourlyRateInr: slot.hourlyRateInr,
      durationHours: durationHours,
      createdAt: DateTime.now(),
      startTime: startTime,
      driverName: driverName.trim(),
      vehicleNumber: vehicleNumber.trim().toUpperCase(),
    );

    slots[slotIndex] = slot.copyWith(status: SlotStatus.occupied);
    _bookings.insert(0, created);
    notifyListeners();
    await _persistState();
    return BookingResult.success(created);
  }

  /// Cancels an active booking, releases the slot, and persists the update.
  Future<bool> cancelBooking(String bookingId) async {
    final bookingIndex = _bookings.indexWhere((b) => b.id == bookingId);
    if (bookingIndex < 0) return false;

    final booking = _bookings[bookingIndex];
    if (booking.isCancelled) return false;

    _bookings[bookingIndex] = booking.copyWith(isCancelled: true);

    final slots = _slotsByLocation[booking.locationId];
    if (slots != null) {
      final slotIndex = slots.indexWhere((s) => s.id == booking.slotId);
      if (slotIndex >= 0) {
        slots[slotIndex] = slots[slotIndex].copyWith(
          status: SlotStatus.available,
        );
      }
    }

    notifyListeners();
    await _persistState();
    return true;
  }

  static List<ParkingSlot> _buildSlotsForLocation(ParkingLocation location) {
    const bayCount = 16;
    const rows = ['A', 'B', 'C', 'D'];

    final availableCount = !location.isAvailable
        ? 0
        : location.isLowAvailability
            ? 3
            : (location.availableSlots / location.totalSlots * bayCount)
                .round()
                .clamp(5, bayCount - 3);

    const unavailableCount = 1;
    final occupiedCount = bayCount - availableCount - unavailableCount;

    final slots = <ParkingSlot>[];
    for (var i = 0; i < bayCount; i++) {
      final row = rows[i ~/ 4];
      final number = (i % 4) + 1;
      final slotNumber = '$row-0$number';

      final SlotStatus status;
      if (i == bayCount - 1) {
        status = SlotStatus.unavailable;
      } else if (i < occupiedCount) {
        status = SlotStatus.occupied;
      } else {
        status = SlotStatus.available;
      }

      slots.add(
        ParkingSlot(
          id: '${location.id}-$slotNumber',
          locationId: location.id,
          slotNumber: slotNumber,
          status: status,
          hourlyRateInr: location.hourlyRateInr,
          isCovered: location.isCovered,
          isEv: location.hasEvCharging && i % 5 == 0,
        ),
      );
    }

    return slots;
  }
}
