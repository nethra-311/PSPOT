import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_location.dart';
import '../theme/app_colors.dart';

/// Polished parking information panel anchored over the interactive map.
class ParkingLocationCard extends StatelessWidget {
  const ParkingLocationCard({
    super.key,
    required this.location,
    required this.onViewDetails,
    required this.onCheckAvailability,
    required this.onClose,
  });

  final ParkingLocation location;
  final VoidCallback onViewDetails;
  final VoidCallback onCheckAvailability;
  final VoidCallback onClose;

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
    final occupancyPercent = (location.occupancyRatio * 100).round();

    return Card(
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.22),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppConstants.iconBadgeSize,
                  height: AppConstants.iconBadgeSize,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    !location.isAvailable
                        ? Icons.block_rounded
                        : location.isLowAvailability
                            ? Icons.timelapse_rounded
                            : Icons.local_parking_rounded,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              location.address,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 12.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close details',
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSm + 4),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Total slots',
                    value: '${location.totalSlots}',
                    valueColor: colors.onSurface,
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Expanded(
                  child: _MetricTile(
                    label: 'Available',
                    value: '${location.availableSlots}',
                    valueColor: statusColor,
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Expanded(
                  child: _MetricTile(
                    label: 'Charges',
                    value: '₹${location.hourlyRateInr}/hr',
                    valueColor: colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSm + 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 8, color: statusColor),
                      const SizedBox(width: 6),
                      Text(
                        '${_statusLabel()} · $occupancyPercent% occupied',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (location.isCovered)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Tooltip(
                          message: 'Covered parking',
                          child: Icon(
                            Icons.roofing_rounded,
                            size: 16,
                            color: colors.secondary,
                          ),
                        ),
                      ),
                    if (location.hasEvCharging)
                      Tooltip(
                        message: 'EV charging available',
                        child: Icon(
                          Icons.ev_station_rounded,
                          size: 16,
                          color: colors.tertiary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSm),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: location.occupancyRatio.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: colors.surfaceContainer,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm + 4),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onViewDetails,
                    icon: const Icon(Icons.info_outline_rounded, size: 18),
                    label: const Text('View parking details'),
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm),
                OutlinedButton(
                  onPressed: onCheckAvailability,
                  child: const Text('Book'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
