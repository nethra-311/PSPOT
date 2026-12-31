import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_booking.dart';
import '../theme/app_colors.dart';

/// Shows a confirmation dialog before cancelling an active booking.
Future<bool> showCancelBookingDialog(
  BuildContext context, {
  required ParkingBooking booking,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.error,
          size: 30,
        ),
        title: const Text('Cancel booking?'),
        content: Text(
          'Cancel reservation ${booking.id} for slot ${booking.slotNumber} at ${booking.locationName}? The slot will be released back to Available immediately and kept in your booking history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel booking'),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// Detailed modal bottom sheet for viewing a single booking record.
class BookingDetailsSheet extends StatelessWidget {
  const BookingDetailsSheet({
    super.key,
    required this.booking,
    required this.onCancelBooking,
  });

  final ParkingBooking booking;
  final Future<void> Function() onCancelBooking;

  static Future<void> show(
    BuildContext context, {
    required ParkingBooking booking,
    required Future<void> Function() onCancelBooking,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BookingDetailsSheet(
        booking: booking,
        onCancelBooking: onCancelBooking,
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} · $hour:$minute $period';
  }

  Color _statusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.active:
        return AppColors.success;
      case BookingStatus.completed:
        return AppColors.primaryLight;
      case BookingStatus.cancelled:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = booking.statusAt();
    final statusColor = _statusColor(status);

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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: statusColor),
                    const SizedBox(width: 6),
                    Text(
                      status.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                booking.id,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Text(booking.locationName, style: theme.textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(booking.locationAddress, style: theme.textTheme.bodyMedium),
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
              children: [
                _DetailLine(label: 'Slot number', value: booking.slotNumber),
                if (booking.driverName.isNotEmpty) ...[
                  const Divider(height: 18),
                  _DetailLine(label: 'Driver name', value: booking.driverName),
                ],
                if (booking.vehicleNumber.isNotEmpty) ...[
                  const Divider(height: 18),
                  _DetailLine(
                    label: 'Vehicle number',
                    value: booking.vehicleNumber,
                  ),
                ],
                const Divider(height: 18),
                _DetailLine(
                  label: 'Start time',
                  value: _formatDateTime(booking.startTime),
                ),
                const Divider(height: 18),
                _DetailLine(
                  label: 'End time',
                  value: _formatDateTime(booking.endTime),
                ),
                const Divider(height: 18),
                _DetailLine(
                  label: 'Charges',
                  value:
                      '₹${booking.totalChargeInr} (₹${booking.hourlyRateInr}/hr × ${booking.durationHours}h)',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          if (status == BookingStatus.active)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final confirmed = await showCancelBookingDialog(
                    context,
                    booking: booking,
                  );
                  if (!confirmed) return;
                  await onCancelBooking();
                  if (navigator.mounted) {
                    navigator.pop();
                  }
                },
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('Cancel booking'),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}
