import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../providers/parking_booking_controller.dart';
import '../repositories/parking_state_repository.dart';

/// Modal bottom sheet providing offline JSON backup export & validated restore
/// without requiring any external backend.
class OfflineBackupSheet extends StatefulWidget {
  const OfflineBackupSheet({
    super.key,
    required this.bookingController,
  });

  final ParkingBookingController bookingController;

  static Future<void> show(
    BuildContext context, {
    required ParkingBookingController bookingController,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => OfflineBackupSheet(bookingController: bookingController),
    );
  }

  @override
  State<OfflineBackupSheet> createState() => _OfflineBackupSheetState();
}

class _OfflineBackupSheetState extends State<OfflineBackupSheet> {
  final TextEditingController _importController = TextEditingController();
  String? _statusMessage;
  bool _isError = false;

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  Future<void> _copyBackup() async {
    final json = widget.bookingController.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    setState(() {
      _isError = false;
      _statusMessage = 'Backup JSON copied to clipboard (${json.length} bytes).';
    });
  }

  Future<void> _restoreBackup() async {
    final err = await widget.bookingController.importBackupJson(
      _importController.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _isError = true;
        _statusMessage = err;
      });
      return;
    }
    _importController.clear();
    setState(() {
      _isError = false;
      _statusMessage = 'Backup restored and saved locally across all screens.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final locations = widget.bookingController.getLocations();
    final managedSlots = locations.fold<int>(
      0,
      (sum, loc) =>
          sum + widget.bookingController.getSlotsForLocation(loc.id).length,
    );
    final bookingsCount = widget.bookingController.bookings.length;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppConstants.screenHorizontalPadding,
        0,
        AppConstants.screenHorizontalPadding,
        AppConstants.spacingLg + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Offline backup & restore', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Export or restore locations, Admin slot edits, pricing, and bookings as local JSON (schema v${ParkSpotSnapshot.currentSchemaVersion}).',
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _CountItem(label: 'Locations', value: '${locations.length}'),
                _CountItem(label: 'Bays', value: '$managedSlots'),
                _CountItem(label: 'Bookings', value: '$bookingsCount'),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _copyBackup,
              icon: const Icon(Icons.copy_all_rounded, size: 18),
              label: const Text('Copy JSON backup'),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('Restore from backup JSON', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.spacingSm),
          TextField(
            controller: _importController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Paste exported ParkSpot backup JSON here…',
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm + 2),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _restoreBackup,
              icon: const Icon(Icons.restore_rounded, size: 18),
              label: const Text('Validate & restore'),
            ),
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: AppConstants.spacingSm + 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _isError
                    ? colors.errorContainer
                    : colors.primaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _statusMessage!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _isError
                      ? colors.onErrorContainer
                      : colors.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CountItem extends StatelessWidget {
  const _CountItem({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11.5)),
      ],
    );
  }
}
