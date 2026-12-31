import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../providers/parking_booking_controller.dart';
import '../theme/app_colors.dart';

/// Admin screen for managing facility slots, availability states, and hourly
/// parking charges with validation and cross-module synchronization.
class ManageSlotsScreen extends StatefulWidget {
  const ManageSlotsScreen({
    super.key,
    required this.bookingController,
  });

  final ParkingBookingController bookingController;

  static Future<void> push(
    BuildContext context, {
    required ParkingBookingController bookingController,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ManageSlotsScreen(
          bookingController: bookingController,
        ),
      ),
    );
  }

  @override
  State<ManageSlotsScreen> createState() => _ManageSlotsScreenState();
}

class _ManageSlotsScreenState extends State<ManageSlotsScreen> {
  String? _selectedLocationId;

  @override
  void initState() {
    super.initState();
    widget.bookingController.addListener(_onChanged);
    final locations = widget.bookingController.getLocations();
    if (locations.isNotEmpty) {
      _selectedLocationId = locations.first.id;
    }
  }

  @override
  void dispose() {
    widget.bookingController.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final locations = widget.bookingController.getLocations();
    setState(() {
      if (_selectedLocationId == null ||
          !locations.any((loc) => loc.id == _selectedLocationId)) {
        _selectedLocationId = locations.isNotEmpty ? locations.first.id : null;
      }
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colors.error : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _showAddSlotDialog(ParkingLocation location) async {
    final controller = TextEditingController();
    var isEv = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Add slot · ${location.area}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: controller,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'Slot number',
                      hintText: 'e.g. E-01',
                      errorText: error,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingSm),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isEv,
                    onChanged: (v) => setDialogState(() => isEv = v ?? false),
                    title: const Text('EV charging bay'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final err = widget.bookingController.addSlotToLocation(
                      locationId: location.id,
                      slotNumber: controller.text,
                      isEv: isEv,
                    );
                    if (err != null) {
                      setDialogState(() => error = err);
                      return;
                    }
                    Navigator.of(dialogContext).pop();
                    _showMessage(
                      'Added slot ${controller.text.trim().toUpperCase()} to ${location.name}.',
                    );
                  },
                  child: const Text('Add slot'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
  }

  Future<void> _showPricingDialog(ParkingLocation location) async {
    final controller = TextEditingController(
      text: location.hourlyRateInr.toString(),
    );
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Configure charges · ${location.area}'),
              content: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Hourly rate (₹/hr)',
                  prefixText: '₹ ',
                  errorText: error,
                  helperText: 'Applies to new bookings only.',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final err = widget.bookingController.updateLocationPricing(
                      locationId: location.id,
                      hourlyRateText: controller.text,
                    );
                    if (err != null) {
                      setDialogState(() => error = err);
                      return;
                    }
                    Navigator.of(dialogContext).pop();
                    _showMessage(
                      'Updated charges to ₹${controller.text.trim()}/hr for ${location.name}.',
                    );
                  },
                  child: const Text('Save rate'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
  }

  Color _statusColor(SlotStatus status) {
    switch (status) {
      case SlotStatus.available:
        return AppColors.success;
      case SlotStatus.occupied:
        return AppColors.error;
      case SlotStatus.unavailable:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locations = widget.bookingController.getLocations();

    if (locations.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Slots & pricing')),
        body: const Center(child: Text('No parking locations available.')),
      );
    }

    final selected = locations
        .firstWhere((loc) => loc.id == _selectedLocationId,
            orElse: () => locations.first);
    final slots = widget.bookingController.getSlotsForLocation(selected.id);

    final availableBays =
        slots.where((s) => s.status == SlotStatus.available).length;
    final occupiedBays =
        slots.where((s) => s.status == SlotStatus.occupied).length;
    final unavailableBays =
        slots.where((s) => s.status == SlotStatus.unavailable).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Slots & pricing'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSlotDialog(selected),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add slot'),
      ),
      body: Column(
        children: [
          // Clear demo vs real sensor data notice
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
                  Icon(Icons.sensors_off_rounded,
                      size: 16, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Demo availability · Not connected to live IoT sensor data',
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
          // Location selector chips
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.screenHorizontalPadding,
              ),
              itemCount: locations.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppConstants.spacingSm),
              itemBuilder: (context, index) {
                final loc = locations[index];
                return ChoiceChip(
                  label: Text(loc.area),
                  selected: loc.id == selected.id,
                  onSelected: (_) =>
                      setState(() => _selectedLocationId = loc.id),
                  visualDensity: VisualDensity.compact,
                );
              },
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          // Pricing & bay summary card
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.screenHorizontalPadding,
            ),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selected.name,
                                style: theme.textTheme.titleMedium,
                              ),
                              Text(
                                '${selected.availableSlots}/${selected.totalSlots} total slots open · ${slots.length} managed bays',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _showPricingDialog(selected),
                          icon: const Icon(Icons.currency_rupee_rounded,
                              size: 16),
                          label: Text('${selected.hourlyRateInr}/hr'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      'Bay states: $availableBays available · $occupiedBays occupied · $unavailableBays maintenance',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          // Managed slot list with status toggles
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.screenHorizontalPadding,
                AppConstants.spacingXs,
                AppConstants.screenHorizontalPadding,
                96,
              ),
              itemCount: slots.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppConstants.spacingSm),
              itemBuilder: (context, index) {
                final slot = slots[index];
                final statusColor = _statusColor(slot.status);

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spacingMd,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            slot.slotNumber,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: statusColor,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingSm + 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '₹${slot.hourlyRateInr}/hr${slot.isEv ? ' · EV' : ''}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                slot.status.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: statusColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DropdownButton<SlotStatus>(
                          value: slot.status,
                          underline: const SizedBox.shrink(),
                          items: SlotStatus.values.map((status) {
                            return DropdownMenuItem(
                              value: status,
                              child: Text(
                                status.label,
                                style: const TextStyle(fontSize: 13),
                              ),
                            );
                          }).toList(growable: false),
                          onChanged: (nextStatus) {
                            if (nextStatus == null) return;
                            final err =
                                widget.bookingController.updateSlotStatus(
                              locationId: selected.id,
                              slotId: slot.id,
                              newStatus: nextStatus,
                            );
                            if (err != null) {
                              _showMessage(err, isError: true);
                            } else {
                              _showMessage(
                                'Slot ${slot.slotNumber} marked ${nextStatus.label.toLowerCase()}.',
                              );
                            }
                          },
                        ),
                      ],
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
