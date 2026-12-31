import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_location.dart';
import '../theme/app_colors.dart';

/// Clean horizontal occupancy bar chart showing live utilization per facility.
class OccupancyBarChartCard extends StatelessWidget {
  const OccupancyBarChartCard({
    super.key,
    required this.locations,
  });

  final List<ParkingLocation> locations;

  Color _barColor(ParkingLocation location) {
    if (!location.isAvailable) return AppColors.error;
    if (location.isLowAvailability) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sorted = List<ParkingLocation>.from(locations)
      ..sort((a, b) => b.occupancyRatio.compareTo(a.occupancyRatio));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: colors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Occupancy by location',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingMd),
            for (var i = 0; i < sorted.length; i++) ...[
              if (i > 0) const SizedBox(height: AppConstants.spacingSm + 2),
              _OccupancyBarRow(
                label: sorted[i].area,
                percent: (sorted[i].occupancyRatio * 100).round(),
                ratio: sorted[i].occupancyRatio.clamp(0.0, 1.0),
                color: _barColor(sorted[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OccupancyBarRow extends StatelessWidget {
  const _OccupancyBarRow({
    required this.label,
    required this.percent,
    required this.ratio,
    required this.color,
  });

  final String label;
  final int percent;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$percent%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: colors.surfaceContainer,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

/// Stacked proportional bar chart for booking statuses.
class BookingBreakdownCard extends StatelessWidget {
  const BookingBreakdownCard({
    super.key,
    required this.activeCount,
    required this.completedCount,
    required this.cancelledCount,
  });

  final int activeCount;
  final int completedCount;
  final int cancelledCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final total = activeCount + completedCount + cancelledCount;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.donut_large_rounded,
                    color: colors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Booking status breakdown',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingMd),
            if (total == 0)
              Text(
                'No bookings recorded yet. Create a reservation to see live distribution.',
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
              )
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 12,
                  child: Row(
                    children: [
                      if (activeCount > 0)
                        Expanded(
                          flex: activeCount,
                          child: Container(color: AppColors.success),
                        ),
                      if (completedCount > 0)
                        Expanded(
                          flex: completedCount,
                          child: Container(color: AppColors.primaryLight),
                        ),
                      if (cancelledCount > 0)
                        Expanded(
                          flex: cancelledCount,
                          child: Container(color: AppColors.error),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm + 4),
              Wrap(
                spacing: AppConstants.spacingMd,
                runSpacing: AppConstants.spacingXs,
                children: [
                  _LegendPill(
                    color: AppColors.success,
                    label: 'Active ($activeCount)',
                  ),
                  _LegendPill(
                    color: AppColors.primaryLight,
                    label: 'Completed ($completedCount)',
                  ),
                  _LegendPill(
                    color: AppColors.error,
                    label: 'Cancelled ($cancelledCount)',
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
