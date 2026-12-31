import 'dart:convert';

import '../models/parking_booking.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../services/local_storage_service.dart';

/// Complete offline snapshot of locations, managed slots, and bookings.
class ParkSpotSnapshot {
  const ParkSpotSnapshot({
    required this.locations,
    required this.slotsByLocation,
    required this.bookings,
    this.schemaVersion = currentSchemaVersion,
    this.exportedAt,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final DateTime? exportedAt;
  final List<ParkingLocation> locations;
  final Map<String, List<ParkingSlot>> slotsByLocation;
  final List<ParkingBooking> bookings;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
      'locations': locations.map((l) => l.toJson()).toList(growable: false),
      'slotsByLocation': slotsByLocation.map(
        (key, list) => MapEntry(
          key,
          list.map((s) => s.toJson()).toList(growable: false),
        ),
      ),
      'bookings': bookings.map((b) => b.toJson()).toList(growable: false),
    };
  }

  /// Parses and validates a JSON snapshot map. Throws [FormatException] on invalid data.
  factory ParkSpotSnapshot.fromJson(Map<String, dynamic> json) {
    final version = (json['schemaVersion'] as num?)?.toInt();
    if (version == null || version != currentSchemaVersion) {
      throw const FormatException('Unsupported or missing backup schemaVersion.');
    }

    final rawLocations = json['locations'];
    final rawSlots = json['slotsByLocation'];
    final rawBookings = json['bookings'];

    if (rawLocations is! List || rawSlots is! Map || rawBookings is! List) {
      throw const FormatException('Backup JSON is missing required sections.');
    }

    final locations = rawLocations
        .map((item) => ParkingLocation.fromJson(item as Map<String, dynamic>))
        .toList();

    final slotsByLocation = <String, List<ParkingSlot>>{};
    for (final entry in rawSlots.entries) {
      final list = entry.value;
      if (list is! List) {
        throw const FormatException('Invalid slot list in backup.');
      }
      slotsByLocation[entry.key as String] = list
          .map((item) => ParkingSlot.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    final bookings = rawBookings
        .map((item) => ParkingBooking.fromJson(item as Map<String, dynamic>))
        .toList();

    return ParkSpotSnapshot(
      schemaVersion: version,
      exportedAt: json['exportedAt'] is String
          ? DateTime.tryParse(json['exportedAt'] as String)
          : null,
      locations: locations,
      slotsByLocation: slotsByLocation,
      bookings: bookings,
    );
  }
}

/// Offline repository persisting the full ParkSpot state snapshot locally.
abstract interface class ParkingStateRepository {
  Future<ParkSpotSnapshot?> loadSnapshot();
  Future<void> saveSnapshot(ParkSpotSnapshot snapshot);
  Future<void> clearSnapshot();
}

class LocalParkingStateRepository implements ParkingStateRepository {
  const LocalParkingStateRepository({
    this._storage = const LocalStorageService(),
    this.storageKey = 'parkspot_state_snapshot_v1',
  });

  final LocalStorageService _storage;
  final String storageKey;

  @override
  Future<ParkSpotSnapshot?> loadSnapshot() async {
    try {
      final raw = await _storage.readString(storageKey);
      if (raw == null || raw.isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return ParkSpotSnapshot.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveSnapshot(ParkSpotSnapshot snapshot) async {
    final encoded = jsonEncode(snapshot.toJson());
    await _storage.writeString(storageKey, encoded);
  }

  @override
  Future<void> clearSnapshot() async {
    await _storage.remove(storageKey);
  }

  /// Encodes a pretty-printed backup JSON string ready for export/sharing.
  static String encodeBackup(ParkSpotSnapshot snapshot) {
    return const JsonEncoder.withIndent('  ').convert(snapshot.toJson());
  }

  /// Validates and parses an imported backup JSON string.
  static ParkSpotSnapshot decodeBackup(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Backup JSON cannot be empty.');
    }
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object.');
    }
    return ParkSpotSnapshot.fromJson(decoded);
  }
}
