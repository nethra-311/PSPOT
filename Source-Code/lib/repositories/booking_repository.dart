import 'dart:convert';

import '../models/parking_booking.dart';
import '../services/local_storage_service.dart';

/// Contract for persisting ParkSpot bookings locally.
abstract interface class BookingRepository {
  Future<List<ParkingBooking>> getAll();
  Future<void> saveAll(List<ParkingBooking> bookings);
  Future<void> clear();
}

/// Offline-first [BookingRepository] backed by [LocalStorageService].
class LocalBookingRepository implements BookingRepository {
  const LocalBookingRepository({
    this._storage = const LocalStorageService(),
    this.storageKey = 'parkspot_bookings_v1',
  });

  final LocalStorageService _storage;
  final String storageKey;

  @override
  Future<List<ParkingBooking>> getAll() async {
    try {
      final raw = await _storage.readString(storageKey);
      if (raw == null || raw.isEmpty) {
        return const [];
      }

      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const [];
      }

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ParkingBooking.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveAll(List<ParkingBooking> bookings) async {
    final encoded = jsonEncode(
      bookings.map((b) => b.toJson()).toList(growable: false),
    );
    await _storage.writeString(storageKey, encoded);
  }

  @override
  Future<void> clear() async {
    await _storage.remove(storageKey);
  }
}
