import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_booking.dart';
import '../providers/parking_booking_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/booking_details_sheet.dart';
import '../widgets/empty_state_view.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    this.bookingController,
  });

  final ParkingBookingController? bookingController;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  BookingStatus? _statusFilter; // null == All

  @override
  void initState() {
    super.initState();
    widget.bookingController?.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.bookingController?.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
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

  String _formatDateTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month} · $hour:$minute $period';
  }

  Future<void> _confirmAndCancel(
    ParkingBookingController controller,
    ParkingBooking booking,
  ) async {
    await controller.cancelBooking(booking.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Cancelled slot ${booking.slotNumber}. Bay is now available again.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.bookingController;
    final allBookings = controller?.bookings ?? const <ParkingBooking>[];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final filtered = _statusFilter == null
        ? allBookings
        : allBookings
            .where((b) => b.statusAt() == _statusFilter)
            .toList(growable: false);

    final activeCount =
        allBookings.where((b) => b.statusAt() == BookingStatus.active).length;
    final completedCount = allBookings
        .where((b) => b.statusAt() == BookingStatus.completed)
        .length;
    final cancelledCount = allBookings
        .where((b) => b.statusAt() == BookingStatus.cancelled)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.historyTitle)),
      body: allBookings.isEmpty
          ? const EmptyStateView(
              icon: Icons.confirmation_number_outlined,
              message: AppConstants.historyEmptyMessage,
              subtitle: AppConstants.historyCardSubtitle,
            )
          : Column(
              children: [
                // Status filter chips
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.screenHorizontalPadding,
                    ),
                    children: [
                      ChoiceChip(
                        label: Text('All (${allBookings.length})'),
                        selected: _statusFilter == null,
                        onSelected: (_) => setState(() => _statusFilter = null),
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: AppConstants.spacingSm),
                      ChoiceChip(
                        label: Text('Active ($activeCount)'),
                        selected: _statusFilter == BookingStatus.active,
                        onSelected: (_) => setState(
                          () => _statusFilter = BookingStatus.active,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: AppConstants.spacingSm),
                      ChoiceChip(
                        label: Text('Completed ($completedCount)'),
                        selected: _statusFilter == BookingStatus.completed,
                        onSelected: (_) => setState(
                          () => _statusFilter = BookingStatus.completed,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: AppConstants.spacingSm),
                      ChoiceChip(
                        label: Text('Cancelled ($cancelledCount)'),
                        selected: _statusFilter == BookingStatus.cancelled,
                        onSelected: (_) => setState(
                          () => _statusFilter = BookingStatus.cancelled,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingSm),
                Expanded(
                  child: filtered.isEmpty
                      ? EmptyStateView(
                          icon: Icons.filter_alt_off_rounded,
                          message:
                              'No ${_statusFilter!.label.toLowerCase()} bookings',
                          subtitle:
                              'Switch status filter to view other reservations in your history.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.screenHorizontalPadding,
                            AppConstants.spacingXs,
                            AppConstants.screenHorizontalPadding,
                            AppConstants.screenBottomPadding,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(
                            height: AppConstants.spacingSm + 4,
                          ),
                          itemBuilder: (context, index) {
                            final booking = filtered[index];
                            final status = booking.statusAt();
                            final statusColor = _statusColor(status);

                            return Card(
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: controller == null
                                    ? null
                                    : () => BookingDetailsSheet.show(
                                          context,
                                          booking: booking,
                                          onCancelBooking: () =>
                                              _confirmAndCancel(
                                            controller,
                                            booking,
                                          ),
                                        ),
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                    AppConstants.spacingMd,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(
                                                alpha: 0.14,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              booking.slotNumber,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: statusColor,
                                              ),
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
                                                  booking.locationName,
                                                  style: theme
                                                      .textTheme.titleMedium,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  'ID: ${booking.id}',
                                                  style: theme
                                                      .textTheme.bodyMedium
                                                      ?.copyWith(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '₹${booking.totalChargeInr}',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              color: colors.primary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (booking.driverName.isNotEmpty ||
                                          booking.vehicleNumber.isNotEmpty) ...[
                                        const SizedBox(
                                          height: AppConstants.spacingSm,
                                        ),
                                        Text(
                                          '${booking.driverName} · ${booking.vehicleNumber}',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(fontSize: 12.5),
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Text(
                                        '${_formatDateTime(booking.startTime)} – ${_formatDateTime(booking.endTime)} (${booking.durationHours}h)',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(fontSize: 12),
                                      ),
                                      const SizedBox(
                                        height: AppConstants.spacingSm,
                                      ),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(
                                                alpha: 0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              status.label,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: statusColor,
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          if (status == BookingStatus.active &&
                                              controller != null)
                                            TextButton.icon(
                                              onPressed: () async {
                                                final confirmed =
                                                    await showCancelBookingDialog(
                                                  context,
                                                  booking: booking,
                                                );
                                                if (!confirmed) return;
                                                await _confirmAndCancel(
                                                  controller,
                                                  booking,
                                                );
                                              },
                                              icon: const Icon(
                                                Icons.cancel_outlined,
                                                size: 16,
                                                color: AppColors.error,
                                              ),
                                              label: const Text(
                                                'Cancel',
                                                style: TextStyle(
                                                  color: AppColors.error,
                                                ),
                                              ),
                                            )
                                          else
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 18,
                                              color: colors.onSurfaceVariant,
                                            ),
                                        ],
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
