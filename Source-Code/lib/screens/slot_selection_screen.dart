import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../providers/parking_booking_controller.dart';
import '../theme/app_colors.dart';
import 'booking_confirmation_screen.dart';

/// Interactive parking slot selection screen with validated booking details,
/// estimated charges, and confirmation step before saving locally.
class SlotSelectionScreen extends StatefulWidget {
  const SlotSelectionScreen({
    super.key,
    required this.location,
    required this.bookingController,
    this.onBookingConfirmed,
  });

  final ParkingLocation location;
  final ParkingBookingController bookingController;
  final VoidCallback? onBookingConfirmed;

  static Future<void> push(
    BuildContext context, {
    required ParkingLocation location,
    required ParkingBookingController bookingController,
    VoidCallback? onBookingConfirmed,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SlotSelectionScreen(
          location: location,
          bookingController: bookingController,
          onBookingConfirmed: onBookingConfirmed,
        ),
      ),
    );
  }

  @override
  State<SlotSelectionScreen> createState() => _SlotSelectionScreenState();
}

class _SlotSelectionScreenState extends State<SlotSelectionScreen> {
  static const List<int> _durationOptions = [1, 2, 3, 4, 6];

  late final TextEditingController _driverNameController;
  late final TextEditingController _vehicleController;
  String? _selectedSlotId;
  int _selectedHours = 2;
  DateTime _startTime = DateTime.now().add(const Duration(minutes: 10));
  String? _formError;

  @override
  void initState() {
    super.initState();
    _driverNameController = TextEditingController();
    _vehicleController = TextEditingController();
    widget.bookingController.addListener(_onBookingStateChanged);
  }

  @override
  void dispose() {
    widget.bookingController.removeListener(_onBookingStateChanged);
    _driverNameController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  void _onBookingStateChanged() {
    if (!mounted) return;
    final slots = widget.bookingController.getSlotsForLocation(
      widget.location.id,
    );
    setState(() {
      if (_selectedSlotId != null) {
        final match = slots.where((s) => s.id == _selectedSlotId).firstOrNull;
        if (match == null || !match.isSelectable) {
          _selectedSlotId = null;
        }
      }
    });
  }

  void _handleSlotTap(ParkingSlot slot) {
    if (!slot.isSelectable) {
      final reason = slot.status == SlotStatus.occupied
          ? 'occupied'
          : 'unavailable for maintenance';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Slot ${slot.slotNumber} is $reason.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    setState(() {
      _formError = null;
      _selectedSlotId = _selectedSlotId == slot.id ? null : slot.id;
    });
  }

  Future<void> _pickStartTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _startTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startTime),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _formError = null;
      _startTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  String _formatShortStart(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month} · $hour:$minute $period';
  }

  Future<void> _reviewBooking(ParkingSlot selectedSlot) async {
    final driverName = _driverNameController.text;
    final vehicleNumber = _vehicleController.text;

    final validationError = ParkingBookingController.validateDetails(
      driverName: driverName,
      vehicleNumber: vehicleNumber,
      durationHours: _selectedHours,
      startTime: _startTime,
    );
    if (validationError != null) {
      setState(() => _formError = validationError);
      return;
    }

    final conflict = widget.bookingController.findOverlapConflict(
      slotId: selectedSlot.id,
      vehicleNumber: vehicleNumber,
      startTime: _startTime,
      durationHours: _selectedHours,
    );
    if (conflict != null) {
      setState(() => _formError = conflict);
      return;
    }

    setState(() => _formError = null);

    final previewId = widget.bookingController.generateBookingId();
    final saved = await BookingConfirmationScreen.push(
      context,
      location: widget.location,
      slot: selectedSlot,
      durationHours: _selectedHours,
      startTime: _startTime,
      driverName: driverName,
      vehicleNumber: vehicleNumber,
      bookingId: previewId,
      bookingController: widget.bookingController,
    );

    if (saved && mounted) {
      setState(() {
        _selectedSlotId = null;
        _driverNameController.clear();
        _vehicleController.clear();
      });
      widget.onBookingConfirmed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final slots = widget.bookingController.getSlotsForLocation(
      widget.location.id,
    );
    final liveLocation = widget.bookingController.getLocationById(
      widget.location,
    );

    final availableCount =
        slots.where((s) => s.status == SlotStatus.available).length;
    final occupiedCount =
        slots.where((s) => s.status == SlotStatus.occupied).length;
    final unavailableCount =
        slots.where((s) => s.status == SlotStatus.unavailable).length;

    final selectedSlot = _selectedSlotId == null
        ? null
        : slots.where((s) => s.id == _selectedSlotId).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Select parking slot')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.screenHorizontalPadding,
                AppConstants.spacingSm,
                AppConstants.screenHorizontalPadding,
                AppConstants.spacingLg,
              ),
              children: [
                // Facility header & live status legend
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    liveLocation.name,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${liveLocation.area} · ${liveLocation.address}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppConstants.spacingSm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '₹${liveLocation.hourlyRateInr}/hr',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: colors.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spacingSm + 4),
                        Wrap(
                          spacing: AppConstants.spacingMd,
                          runSpacing: AppConstants.spacingXs,
                          children: [
                            _SlotLegendDot(
                              color: AppColors.success,
                              label: 'Available ($availableCount)',
                            ),
                            _SlotLegendDot(
                              color: colors.primary,
                              label: 'Selected',
                            ),
                            _SlotLegendDot(
                              color: AppColors.error,
                              label: 'Occupied ($occupiedCount)',
                            ),
                            _SlotLegendDot(
                              color: colors.outline,
                              label: 'Unavailable ($unavailableCount)',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingSm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_downward_rounded,
                      size: 14,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Demo bay layout · Entrance',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingSm),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 108,
                    mainAxisSpacing: AppConstants.spacingSm + 4,
                    crossAxisSpacing: AppConstants.spacingSm + 4,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: slots.length,
                  itemBuilder: (context, index) {
                    final slot = slots[index];
                    return _SlotTile(
                      slot: slot,
                      isSelected: selectedSlot?.id == slot.id,
                      onTap: () => _handleSlotTap(slot),
                    );
                  },
                ),
                if (selectedSlot != null) ...[
                  const SizedBox(height: AppConstants.spacingLg),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Booking details · Slot ${selectedSlot.slotNumber}',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppConstants.spacingMd),
                          TextField(
                            controller: _driverNameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Driver name',
                              hintText: 'e.g. Arun Kumar',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                            onChanged: (_) {
                              if (_formError != null) {
                                setState(() => _formError = null);
                              }
                            },
                          ),
                          const SizedBox(height: AppConstants.spacingSm + 4),
                          TextField(
                            controller: _vehicleController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Vehicle number',
                              hintText: 'e.g. TN 37 AB 1234',
                              prefixIcon:
                                  Icon(Icons.directions_car_outlined),
                            ),
                            onChanged: (_) {
                              if (_formError != null) {
                                setState(() => _formError = null);
                              }
                            },
                          ),
                          const SizedBox(height: AppConstants.spacingSm + 4),
                          OutlinedButton.icon(
                            onPressed: _pickStartTime,
                            icon: const Icon(Icons.schedule_rounded, size: 18),
                            label: Text(
                              'Start: ${_formatShortStart(_startTime)}',
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingSm + 4),
                          Text(
                            'Duration',
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          Wrap(
                            spacing: AppConstants.spacingSm,
                            children: _durationOptions.map((hours) {
                              return ChoiceChip(
                                label: Text('${hours}h'),
                                selected: _selectedHours == hours,
                                onSelected: (_) =>
                                    setState(() => _selectedHours = hours),
                                visualDensity: VisualDensity.compact,
                              );
                            }).toList(growable: false),
                          ),
                          if (_formError != null) ...[
                            const SizedBox(height: AppConstants.spacingSm + 4),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colors.errorContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _formError!,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (selectedSlot != null)
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  top: BorderSide(color: colors.outlineVariant),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estimated charges',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              '₹${selectedSlot.hourlyRateInr * _selectedHours}',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '₹${selectedSlot.hourlyRateInr}/hr × ${_selectedHours}h',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _reviewBooking(selectedSlot),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Review booking'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.isSelected,
    required this.onTap,
  });

  final ParkingSlot slot;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final Color bgColor;
    final Color borderColor;
    final Color fgColor;
    final IconData icon;

    if (isSelected) {
      bgColor = colors.primary;
      borderColor = colors.primary;
      fgColor = colors.onPrimary;
      icon = Icons.check_circle_rounded;
    } else if (slot.status == SlotStatus.available) {
      bgColor = AppColors.success.withValues(alpha: 0.1);
      borderColor = AppColors.success;
      fgColor = AppColors.success;
      icon = Icons.local_parking_rounded;
    } else if (slot.status == SlotStatus.occupied) {
      bgColor = AppColors.error.withValues(alpha: 0.1);
      borderColor = AppColors.error.withValues(alpha: 0.55);
      fgColor = AppColors.error;
      icon = Icons.directions_car_rounded;
    } else {
      bgColor = colors.surfaceContainer;
      borderColor = colors.outlineVariant;
      fgColor = colors.onSurfaceVariant;
      icon = Icons.block_rounded;
    }

    return Semantics(
      button: true,
      enabled: slot.isSelectable,
      selected: isSelected,
      label: 'Slot ${slot.slotNumber}, ${slot.status.label}',
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: borderColor,
                width: isSelected ? 2.5 : 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: fgColor),
                const SizedBox(height: 4),
                Text(
                  slot.slotNumber,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: isSelected
                        ? colors.onPrimary
                        : slot.isSelectable
                            ? colors.onSurface
                            : fgColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  slot.isEv ? 'EV · ${slot.status.label}' : slot.status.label,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? colors.onPrimary.withValues(alpha: 0.9)
                        : fgColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotLegendDot extends StatelessWidget {
  const _SlotLegendDot({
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
