import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_location.dart';
import '../theme/app_colors.dart';

/// Modal bottom sheet showing full details for a selected parking facility.
class ParkingDetailsSheet extends StatelessWidget {
  const ParkingDetailsSheet({
    super.key,
    required this.location,
    required this.onCheckAvailability,
  });

  final ParkingLocation location;
  final VoidCallback onCheckAvailability;

  static Future<void> show(
    BuildContext context, {
    required ParkingLocation location,
    required VoidCallback onCheckAvailability,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ParkingDetailsSheet(
        location: location,
        onCheckAvailability: onCheckAvailability,
      ),
    );
  }

  Color _statusColor() {
    if (!location.isAvailable) return AppColors.error;
    if (location.isLowAvailability) return AppColors.warning;
    return AppColors.success;
  }

  String _statusLabel() {
    if (!location.isAvailable) return 'Full';
    if (location.isLowAvailability) return 'Limited';
    return 'Available';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColor = _statusColor();
    final occupiedSlots = location.totalSlots - location.availableSlots;
    final occupancyPercent = (location.occupancyRatio * 100).round();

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
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  !location.isAvailable
                      ? Icons.block_rounded
                      : location.isLowAvailability
                          ? Icons.timelapse_rounded
                          : Icons.local_parking_rounded,
                  color: statusColor,
                  size: 26,
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      location.name,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      location.area,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.circle, size: 10, color: statusColor),
                    const SizedBox(width: 8),
                    Text(
                      'Occupancy: ${_statusLabel()} ($occupancyPercent%)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingSm + 2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: location.occupancyRatio.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: colors.surfaceContainer,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Row(
                  children: [
                    Expanded(
                      child: _DetailStat(
                        label: 'Total slots',
                        value: '${location.totalSlots}',
                      ),
                    ),
                    Expanded(
                      child: _DetailStat(
                        label: 'Available',
                        value: '${location.availableSlots}',
                        valueColor: statusColor,
                      ),
                    ),
                    Expanded(
                      child: _DetailStat(
                        label: 'Occupied',
                        value: '$occupiedSlots',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          _DetailRow(
            icon: Icons.location_on_outlined,
            label: 'Address',
            value: location.address,
          ),
          const SizedBox(height: AppConstants.spacingSm + 4),
          _DetailRow(
            icon: Icons.currency_rupee_rounded,
            label: 'Parking charges',
            value: '₹${location.hourlyRateInr} per hour',
          ),
          const SizedBox(height: AppConstants.spacingSm + 4),
          _DetailRow(
            icon: Icons.gps_fixed_rounded,
            label: 'Coordinates',
            value:
                '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Wrap(
            spacing: AppConstants.spacingSm,
            runSpacing: AppConstants.spacingSm,
            children: [
              Chip(
                avatar: Icon(
                  location.isCovered
                      ? Icons.roofing_rounded
                      : Icons.wb_sunny_outlined,
                  size: 16,
                ),
                label: Text(
                  location.isCovered ? 'Covered facility' : 'Open-air lot',
                ),
              ),
              Chip(
                avatar: Icon(
                  location.hasEvCharging
                      ? Icons.ev_station_rounded
                      : Icons.local_gas_station_outlined,
                  size: 16,
                ),
                label: Text(
                  location.hasEvCharging
                      ? 'EV charging available'
                      : 'No EV chargers',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                onCheckAvailability();
              },
              icon: const Icon(Icons.local_parking_rounded),
              label: Text(
                location.isAvailable
                    ? 'Check live availability'
                    : 'View alternative lots',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            color: valueColor ?? theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: AppConstants.spacingSm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11.5),
              ),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
