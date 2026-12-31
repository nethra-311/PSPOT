import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/parking_search.dart';
import '../models/parking_location.dart';
import '../theme/app_colors.dart';

/// Reusable Material 3 search bar for filtering parking locations by
/// name, area/location, or address.
class ParkingSearchBar extends StatelessWidget {
  const ParkingSearchBar({
    super.key,
    required this.controller,
    required this.onQueryChanged,
    required this.onClear,
    this.focusNode,
    this.hintText = 'Search by location, name, or address',
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClear;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasQuery = controller.text.trim().isNotEmpty;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onQueryChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: Icon(Icons.search_rounded, color: colors.primary),
        suffixIcon: hasQuery
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 20),
              )
            : null,
        fillColor: colors.surface,
      ),
    );
  }
}

/// Reusable results dropdown / empty state card backed by [ParkingSearch].
class ParkingSearchResults extends StatelessWidget {
  const ParkingSearchResults({
    super.key,
    required this.query,
    required this.allLocations,
    required this.onSelectLocation,
    required this.onClearSearch,
    this.selectedLocationId,
    this.maxHeight = 250,
  });

  final String query;
  final List<ParkingLocation> allLocations;
  final ValueChanged<ParkingLocation> onSelectLocation;
  final VoidCallback onClearSearch;
  final String? selectedLocationId;
  final double maxHeight;

  Color _statusColor(ParkingLocation location) {
    if (!location.isAvailable) return AppColors.error;
    if (location.isLowAvailability) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final results = ParkingSearch.filter(allLocations, query);

    return Card(
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      clipBehavior: Clip.antiAlias,
      child: results.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 28,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: AppConstants.spacingSm),
                  Text(
                    'No parking locations found for "$query"',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try searching by area (e.g., Gandhipuram, RS Puram) or address.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: AppConstants.spacingSm),
                  TextButton.icon(
                    onPressed: onClearSearch,
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Clear search'),
                  ),
                ],
              ),
            )
          : ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: results.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final location = results[index];
                  final isSelected = location.id == selectedLocationId;
                  final statusColor = _statusColor(location);

                  return ListTile(
                    selected: isSelected,
                    selectedTileColor:
                        colors.primaryContainer.withValues(alpha: 0.35),
                    leading: Icon(
                      !location.isAvailable
                          ? Icons.block_rounded
                          : location.isLowAvailability
                              ? Icons.timelapse_rounded
                              : Icons.local_parking_rounded,
                      color: statusColor,
                    ),
                    title: Text(
                      location.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '${location.area} · ${location.address}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                      ),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          location.isAvailable
                              ? '${location.availableSlots} open'
                              : 'Full',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                        Text(
                          '₹${location.hourlyRateInr}/hr',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    onTap: () => onSelectLocation(location),
                  );
                },
              ),
            ),
    );
  }
}
