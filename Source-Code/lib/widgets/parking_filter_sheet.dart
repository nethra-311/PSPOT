import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_filters.dart';
import '../providers/parking_filter_controller.dart';
import '../theme/app_colors.dart';

/// Modal bottom sheet allowing multiple parking filters to work together.
class ParkingFilterSheet extends StatefulWidget {
  const ParkingFilterSheet({
    super.key,
    required this.controller,
  });

  final ParkingFilterController controller;

  static Future<void> show(
    BuildContext context, {
    required ParkingFilterController controller,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ParkingFilterSheet(controller: controller),
    );
  }

  @override
  State<ParkingFilterSheet> createState() => _ParkingFilterSheetState();
}

class _ParkingFilterSheetState extends State<ParkingFilterSheet> {
  late ParkingFilters _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.controller.filters;
  }

  void _toggleStatus(AvailabilityStatus status) {
    final next = Set<AvailabilityStatus>.from(_draft.statuses);
    if (!next.add(status)) {
      next.remove(status);
    }
    setState(() => _draft = _draft.copyWith(statuses: next));
  }

  void _toggleCategory(ParkingCategory category) {
    final next = Set<ParkingCategory>.from(_draft.categories);
    if (!next.add(category)) {
      next.remove(category);
    }
    setState(() => _draft = _draft.copyWith(categories: next));
  }

  void _selectMaxRate(int? rate) {
    setState(() {
      _draft = rate == null
          ? _draft.copyWith(clearMaxRate: true)
          : _draft.copyWith(maxHourlyRateInr: rate);
    });
  }

  void _resetDraft() {
    setState(() => _draft = ParkingFilters.empty);
  }

  void _apply() {
    widget.controller.updateFilters(_draft);
    Navigator.of(context).pop();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.screenHorizontalPadding,
        0,
        AppConstants.screenHorizontalPadding,
        AppConstants.spacingLg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Filter parking',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton.icon(
                onPressed: _draft.hasActiveFilters ? _resetDraft : null,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reset filters'),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Text('Availability status', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.spacingSm),
          Wrap(
            spacing: AppConstants.spacingSm,
            runSpacing: AppConstants.spacingSm,
            children: AvailabilityStatus.values.map((status) {
              final selected = _draft.statuses.contains(status);
              return FilterChip(
                selected: selected,
                onSelected: (_) => _toggleStatus(status),
                avatar: Icon(
                  Icons.circle,
                  size: 8,
                  color: _statusColor(status),
                ),
                label: Text(status.label),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('Maximum parking charges', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.spacingSm),
          Wrap(
            spacing: AppConstants.spacingSm,
            runSpacing: AppConstants.spacingSm,
            children: [
              ChoiceChip(
                selected: _draft.maxHourlyRateInr == null,
                onSelected: (_) => _selectMaxRate(null),
                label: const Text('Any price'),
              ),
              for (final rate in ParkingFilters.chargePresets)
                ChoiceChip(
                  selected: _draft.maxHourlyRateInr == rate,
                  onSelected: (_) => _selectMaxRate(
                    _draft.maxHourlyRateInr == rate ? null : rate,
                  ),
                  label: Text('≤ ₹$rate/hr'),
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('Parking categories', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.spacingSm),
          Wrap(
            spacing: AppConstants.spacingSm,
            runSpacing: AppConstants.spacingSm,
            children: ParkingCategory.values.map((category) {
              final selected = _draft.categories.contains(category);
              return FilterChip(
                selected: selected,
                onSelected: (_) => _toggleCategory(category),
                avatar: Icon(
                  category == ParkingCategory.covered
                      ? Icons.roofing_rounded
                      : Icons.ev_station_rounded,
                  size: 16,
                  color: selected ? colors.onPrimaryContainer : colors.primary,
                ),
                label: Text(category.label),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _apply,
              child: Text(
                _draft.hasActiveFilters
                    ? 'Apply filters (${_draft.activeFilterCount})'
                    : 'Show all locations',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact active-filter bar with individual chip removal and Reset filters.
class ActiveFilterBar extends StatelessWidget {
  const ActiveFilterBar({
    super.key,
    required this.controller,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppConstants.screenHorizontalPadding,
    ),
  });

  final ParkingFilterController controller;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final filters = controller.filters;
    if (!filters.hasActiveFilters) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: padding,
      child: SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final status in filters.statuses)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InputChip(
                  label: Text(status.label),
                  onDeleted: () => controller.toggleStatus(status),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: colors.primaryContainer.withValues(alpha: 0.7),
                ),
              ),
            if (filters.maxHourlyRateInr != null)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InputChip(
                  label: Text('≤ ₹${filters.maxHourlyRateInr}/hr'),
                  onDeleted: () => controller.setMaxHourlyRate(null),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: colors.primaryContainer.withValues(alpha: 0.7),
                ),
              ),
            for (final category in filters.categories)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InputChip(
                  label: Text(category.label),
                  onDeleted: () => controller.toggleCategory(category),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: colors.primaryContainer.withValues(alpha: 0.7),
                ),
              ),
            TextButton.icon(
              onPressed: controller.resetFilters,
              icon: const Icon(Icons.close_rounded, size: 15),
              label: const Text('Reset filters'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
