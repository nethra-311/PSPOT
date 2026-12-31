import '../../models/parking_location.dart';

/// Single source of truth for searching parking locations by name, area, or address.
abstract final class ParkingSearch {
  /// Returns matching locations ranked by relevance (prefix matches first).
  /// When [query] is blank, all [locations] are returned unchanged.
  static List<ParkingLocation> filter(
    List<ParkingLocation> locations,
    String query,
  ) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return locations;
    }

    final scored = <(ParkingLocation location, int score)>[];
    for (final location in locations) {
      final score = _matchScore(location, normalized);
      if (score > 0) {
        scored.add((location, score));
      }
    }

    scored.sort((a, b) {
      final scoreCompare = b.$2.compareTo(a.$2);
      if (scoreCompare != 0) return scoreCompare;
      return a.$1.name.compareTo(b.$1.name);
    });

    return scored.map((entry) => entry.$1).toList(growable: false);
  }

  static int _matchScore(ParkingLocation location, String query) {
    final name = location.name.toLowerCase();
    final area = location.area.toLowerCase();
    final address = location.address.toLowerCase();

    if (name == query || area == query) return 100;
    if (name.startsWith(query)) return 80;
    if (area.startsWith(query)) return 70;
    if (name.contains(query)) return 50;
    if (area.contains(query)) return 40;
    if (address.contains(query)) return 25;
    return 0;
  }
}
