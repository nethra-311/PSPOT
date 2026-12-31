import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/parking_search.dart';
import '../models/parking_filters.dart';
import '../models/parking_location.dart';
import '../providers/parking_booking_controller.dart';
import '../providers/parking_filter_controller.dart';
import '../repositories/parking_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/parking_details_sheet.dart';
import '../widgets/parking_filter_sheet.dart';
import '../widgets/parking_search_bar.dart';
import 'slot_selection_screen.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    this.repository = const DemoParkingRepository(),
    this.filterController,
    this.bookingController,
  });

  final ParkingRepository repository;
  final ParkingFilterController? filterController;
  final ParkingBookingController? bookingController;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final TextEditingController _searchController;
  late final ParkingFilterController _filterController;
  late final ParkingBookingController _bookingController;
  bool _ownsFilterController = false;
  bool _ownsBookingController = false;
  late List<ParkingLocation> _allLocations;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _ownsFilterController = widget.filterController == null;
    _filterController = widget.filterController ?? ParkingFilterController();
    _filterController.addListener(_onFiltersChanged);
    _ownsBookingController = widget.bookingController == null;
    _bookingController = widget.bookingController ??
        ParkingBookingController(repository: widget.repository);
    _bookingController.addListener(_onBookingsChanged);
    _allLocations = _bookingController.getLocations();
  }

  @override
  void dispose() {
    _filterController.removeListener(_onFiltersChanged);
    _bookingController.removeListener(_onBookingsChanged);
    if (_ownsFilterController) {
      _filterController.dispose();
    }
    if (_ownsBookingController) {
      _bookingController.dispose();
    }
    _searchController.dispose();
    super.dispose();
  }

  void _onBookingsChanged() {
    if (!mounted) return;
    setState(() {
      _allLocations = _bookingController.getLocations();
    });
  }

  void _openSlotSelection(ParkingLocation location) {
    SlotSelectionScreen.push(
      context,
      location: location,
      bookingController: _bookingController,
    );
  }

  void _onFiltersChanged() {
    if (mounted) setState(() {});
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  void _openFilters() {
    ParkingFilterSheet.show(context, controller: _filterController);
  }

  Color _statusColor(AvailabilityStatus status) {
    switch (status) {
      case AvailabilityStatus.available:
        return AppColors.success;
      case AvailabilityStatus.limited:
        return AppColors.warning;
      case AvailabilityStatus.full:
        return AppColors.error;
    }
  }

  IconData _statusIcon(AvailabilityStatus status) {
    switch (status) {
      case AvailabilityStatus.available:
        return Icons.local_parking_rounded;
      case AvailabilityStatus.limited:
        return Icons.timelapse_rounded;
      case AvailabilityStatus.full:
        return Icons.block_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final filteredByCriteria = _filterController.applyTo(_allLocations);
    final results = ParkingSearch.filter(filteredByCriteria, _searchQuery);
    final activeFilterCount = _filterController.activeFilterCount;

    final totalSlots = results.fold<int>(0, (sum, loc) => sum + loc.totalSlots);
    final availableSlots =
        results.fold<int>(0, (sum, loc) => sum + loc.availableSlots);
    final occupiedSlots = totalSlots - availableSlots;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.calculatorTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingSm),
            child: Badge(
              isLabelVisible: activeFilterCount > 0,
              label: Text('$activeFilterCount'),
              child: IconButton(
                tooltip: 'Filter parking locations',
                onPressed: _openFilters,
                icon: const Icon(Icons.tune_rounded),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Clear demo data notice
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenHorizontalPadding,
              AppConstants.spacingXs,
              AppConstants.screenHorizontalPadding,
              AppConstants.spacingSm,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Demo data · Simulated parking availability for Coimbatore',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Shared search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenHorizontalPadding,
              0,
              AppConstants.screenHorizontalPadding,
              AppConstants.spacingSm,
            ),
            child: ParkingSearchBar(
              controller: _searchController,
              onQueryChanged: (value) => setState(() => _searchQuery = value),
              onClear: _clearSearch,
            ),
          ),
          // Shared active filter chips + Reset filters
          if (_filterController.hasActiveFilters)
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
              child: ActiveFilterBar(controller: _filterController),
            ),
          // Aggregate slot summary strip for current results
          if (results.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.screenHorizontalPadding,
                0,
                AppConstants.screenHorizontalPadding,
                AppConstants.spacingSm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryChip(
                      label: 'Facilities',
                      value: '${results.length}',
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _SummaryChip(
                      label: 'Total',
                      value: '$totalSlots',
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _SummaryChip(
                      label: 'Available',
                      value: '$availableSlots',
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _SummaryChip(
                      label: 'Occupied',
                      value: '$occupiedSlots',
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: results.isEmpty
                ? _EmptyAvailabilityView(
                    hasFilters: _filterController.hasActiveFilters,
                    hasSearch: _searchQuery.trim().isNotEmpty,
                    onResetFilters: _filterController.resetFilters,
                    onClearSearch: _clearSearch,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.screenHorizontalPadding,
                      AppConstants.spacingXs,
                      AppConstants.screenHorizontalPadding,
                      AppConstants.screenBottomPadding,
                    ),
                    itemCount: results.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppConstants.spacingSm + 4),
                    itemBuilder: (context, index) {
                      final location = results[index];
                      final status = AvailabilityStatus.fromLocation(location);
                      final statusColor = _statusColor(status);
                      final occupied =
                          location.totalSlots - location.availableSlots;
                      final occupancyPct =
                          (location.occupancyRatio * 100).round();

                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => ParkingDetailsSheet.show(
                            context,
                            location: location,
                            onCheckAvailability: () =>
                                _openSlotSelection(location),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(
                              AppConstants.spacingMd,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color:
                                            statusColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        _statusIcon(status),
                                        color: statusColor,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(
                                      width: AppConstants.spacingSm + 4,
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            location.name,
                                            style: theme.textTheme.titleMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${location.area} · ${location.address}',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(
                                      width: AppConstants.spacingSm,
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '₹${location.hourlyRateInr}/hr',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            color: colors.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          'Charges',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(fontSize: 10.5),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(
                                  height: AppConstants.spacingSm + 4,
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _SlotMetricBox(
                                        label: 'Total',
                                        value: '${location.totalSlots}',
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(
                                      width: AppConstants.spacingSm,
                                    ),
                                    Expanded(
                                      child: _SlotMetricBox(
                                        label: 'Available',
                                        value: '${location.availableSlots}',
                                        color: statusColor,
                                      ),
                                    ),
                                    const SizedBox(
                                      width: AppConstants.spacingSm,
                                    ),
                                    Expanded(
                                      child: _SlotMetricBox(
                                        label: 'Occupied',
                                        value: '$occupied',
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(
                                  height: AppConstants.spacingSm + 2,
                                ),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            statusColor.withValues(alpha: 0.12),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.circle,
                                            size: 7,
                                            color: statusColor,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            '${status.label} · $occupancyPct% full',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: statusColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Spacer(),
                                    if (location.isCovered)
                                      Tooltip(
                                        message: 'Covered parking',
                                        child: Icon(
                                          Icons.roofing_rounded,
                                          size: 16,
                                          color: colors.secondary,
                                        ),
                                      ),
                                    if (location.isCovered &&
                                        location.hasEvCharging)
                                      const SizedBox(width: 6),
                                    if (location.hasEvCharging)
                                      Tooltip(
                                        message: 'EV charging',
                                        child: Icon(
                                          Icons.ev_station_rounded,
                                          size: 16,
                                          color: colors.tertiary,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: AppConstants.spacingSm),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value:
                                        location.occupancyRatio.clamp(0.0, 1.0),
                                    minHeight: 6,
                                    backgroundColor: colors.surfaceContainer,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      statusColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(
                                  height: AppConstants.spacingSm + 2,
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton.tonalIcon(
                                    onPressed: () =>
                                        _openSlotSelection(location),
                                    icon: const Icon(
                                      Icons.grid_view_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      location.isAvailable
                                          ? 'Select a slot'
                                          : 'View slot layout',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 10.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SlotMetricBox extends StatelessWidget {
  const _SlotMetricBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
          ),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAvailabilityView extends StatelessWidget {
  const _EmptyAvailabilityView({
    required this.hasFilters,
    required this.hasSearch,
    required this.onResetFilters,
    required this.onClearSearch,
  });

  final bool hasFilters;
  final bool hasSearch;
  final VoidCallback onResetFilters;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.screenHorizontalPadding),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.filter_alt_off_rounded,
                  size: 32,
                  color: colors.primary,
                ),
                const SizedBox(height: AppConstants.spacingSm),
                Text(
                  'No matching parking facilities',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Clear your search or reset active filters to view all Coimbatore locations.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Wrap(
                  spacing: AppConstants.spacingSm,
                  runSpacing: AppConstants.spacingSm,
                  alignment: WrapAlignment.center,
                  children: [
                    if (hasFilters)
                      FilledButton.tonalIcon(
                        onPressed: onResetFilters,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Reset filters'),
                      ),
                    if (hasSearch)
                      OutlinedButton.icon(
                        onPressed: onClearSearch,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: const Text('Clear search'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
