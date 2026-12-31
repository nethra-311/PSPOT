import 'dart:convert';

import '../core/constants/app_constants.dart';
import '../models/calculation_record.dart';
import '../services/local_storage_service.dart';

/// Contract for persisting and querying saved calculation records.
abstract interface class CalculationRepository {
  Future<List<CalculationRecord>> getAll();
  Future<void> save(CalculationRecord record);
  Future<void> deleteById(String id);
  Future<void> clear();
}

/// Offline-first [CalculationRepository] backed by [LocalStorageService].
class LocalCalculationRepository implements CalculationRepository {
  const LocalCalculationRepository({
    this._storage = const LocalStorageService(),
    this.storageKey = AppConstants.calculationsStorageKey,
  });

  final LocalStorageService _storage;
  final String storageKey;

  @override
  Future<List<CalculationRecord>> getAll() async {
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
        .map(CalculationRecord.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> save(CalculationRecord record) async {
    final current = List<CalculationRecord>.from(await getAll());
    final existingIndex = current.indexWhere((item) => item.id == record.id);
    if (existingIndex >= 0) {
      current[existingIndex] = record;
    } else {
      current.insert(0, record);
    }
    await _persist(current);
  }

  @override
  Future<void> deleteById(String id) async {
    final updated = (await getAll())
        .where((item) => item.id != id)
        .toList(growable: false);
    await _persist(updated);
  }

  @override
  Future<void> clear() async {
    await _storage.remove(storageKey);
  }

  Future<void> _persist(List<CalculationRecord> records) async {
    final payload = jsonEncode(
      records.map((record) => record.toJson()).toList(growable: false),
    );
    await _storage.writeString(storageKey, payload);
  }
}
