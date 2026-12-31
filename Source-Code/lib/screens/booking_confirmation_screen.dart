import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../providers/parking_booking_controller.dart';
import '../theme/app_colors.dart';

/// Confirmation page shown BEFORE saving a booking so the user can review
/// facility, slot, driver/vehicle details, time window, unique booking ID,
/// and total estimated charges.
class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({
    super.key,
    required this.location,
    required this.slot,
    required this.durationHours,
    required this.startTime,
    required this.driverName,
    required this.vehicleNumber,
    required this.bookingId,
    required this.bookingController,
  });

  final ParkingLocation location;
  final ParkingSlot slot;
  final int durationHours;
  final DateTime startTime;
  final String driverName;
  final String vehicleNumber;
  final String bookingId;
  final ParkingBookingController bookingController;

  static Future<bool> push(
    BuildContext context, {
    required ParkingLocation location,
    required ParkingSlot slot,
    required int durationHours,
    required DateTime startTime,
    required String driverName,
    required String vehicleNumber,
    required String bookingId,
    required ParkingBookingController bookingController,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookingConfirmationScreen(
          location: location,
          slot: slot,
          durationHours: durationHours,
          startTime: startTime,
          driverName: driverName,
          vehicleNumber: vehicleNumber,
          bookingId: bookingId,
          bookingController: bookingController,
        ),
      ),
    );
    return saved ?? false;
  }

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  bool _isSaving = false;
  String? _errorMessage;

  String _formatDateTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} · $hour:$minute $period';
  }

  Future<void> _confirmAndSave() async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final result = await widget.bookingController.confirmBooking(
      location: widget.location,
      slotId: widget.slot.id,
      durationHours: widget.durationHours,
      driverName: widget.driverName,
      vehicleNumber: widget.vehicleNumber,
      startTime: widget.startTime,
      bookingId: widget.bookingId,
    );

    if (!mounted) return;

    if (!result.isSuccess) {
      setState(() {
        _isSaving = false;
        _errorMessage = result.errorMessage;
      });
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Booking confirmed (${result.booking!.id}) · Slot ${result.booking!.slotNumber}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final endTime = widget.startTime.add(Duration(hours: widget.durationHours));
    final estimatedTotal = widget.slot.hourlyRateInr * widget.durationHours;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm booking')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.screenHorizontalPadding,
          AppConstants.spacingSm,
          AppConstants.screenHorizontalPadding,
          AppConstants.spacingLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.bookingId,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: colors.onPrimaryContainer,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Slot ${widget.slot.slotNumber}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    Text(
                      widget.location.name,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.location.address,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Booking details', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppConstants.spacingSm + 4),
                    _SummaryRow(
                      label: 'Driver name',
                      value: widget.driverName.trim(),
                    ),
                    const Divider(height: 20),
                    _SummaryRow(
                      label: 'Vehicle number',
                      value: widget.vehicleNumber.trim().toUpperCase(),
                    ),
                    const Divider(height: 20),
                    _SummaryRow(
                      label: 'Start time',
                      value: _formatDateTime(widget.startTime),
                    ),
                    const Divider(height: 20),
                    _SummaryRow(
                      label: 'End time',
                      value: _formatDateTime(endTime),
                    ),
                    const Divider(height: 20),
                    _SummaryRow(
                      label: 'Duration',
                      value: '${widget.durationHours} hour(s)',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estimated charges',
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppConstants.spacingSm + 4),
                    _SummaryRow(
                      label: 'Hourly rate',
                      value: '₹${widget.slot.hourlyRateInr}/hr',
                    ),
                    const SizedBox(height: 8),
                    _SummaryRow(
                      label: 'Duration',
                      value: '× ${widget.durationHours}h',
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Text(
                          'Total payable',
                          style: theme.textTheme.titleMedium,
                        ),
                        const Spacer(),
                        Text(
                          '₹$estimatedTotal',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Saved locally on this device (demo booking).',
                      style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppConstants.spacingMd),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: colors.onErrorContainer,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: colors.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppConstants.spacingLg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _confirmAndSave,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  _isSaving ? 'Saving booking…' : 'Confirm & save booking',
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed:
                    _isSaving ? null : () => Navigator.of(context).pop(false),
                child: const Text('Back to edit details'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
          ),
        ),
      ],
    );
  }
}
