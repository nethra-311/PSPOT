import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_location.dart';
import '../providers/parking_booking_controller.dart';
import '../theme/app_colors.dart';

/// Admin CRUD screen for adding, editing, and deleting parking locations.
/// All changes synchronize immediately across Map and Availability screens
/// while preserving historical booking records.
class ManageLocationsScreen extends StatefulWidget {
  const ManageLocationsScreen({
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
        builder: (_) => ManageLocationsScreen(
          bookingController: bookingController,
        ),
      ),
    );
  }

  @override
  State<ManageLocationsScreen> createState() => _ManageLocationsScreenState();
}

class _ManageLocationsScreenState extends State<ManageLocationsScreen> {
  @override
  void initState() {
    super.initState();
    widget.bookingController.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.bookingController.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openForm({ParkingLocation? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _LocationFormSheet(
        bookingController: widget.bookingController,
        existing: existing,
      ),
    );
  }

  Future<void> _confirmDelete(ParkingLocation location) async {
    final bookingCount =
        widget.bookingController.bookingCountForLocation(location.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppColors.error,
            size: 30,
          ),
          title: const Text('Delete parking location?'),
          content: Text(
            bookingCount > 0
                ? 'Remove "${location.name}" from Map and Availability? Its $bookingCount booking record(s) will be safely preserved in booking history.'
                : 'Remove "${location.name}" from Map and Availability? This updates all screens immediately.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    widget.bookingController.deleteLocation(location.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Deleted "${location.name}". Existing bookings were preserved.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locations = widget.bookingController.getLocations();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage locations'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add location'),
      ),
      body: locations.isEmpty
          ? Center(
              child: Text(
                'No parking locations configured yet.',
                style: theme.textTheme.bodyMedium,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.screenHorizontalPadding,
                AppConstants.spacingSm,
                AppConstants.screenHorizontalPadding,
                96,
              ),
              itemCount: locations.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppConstants.spacingSm + 4),
              itemBuilder: (context, index) {
                final location = locations[index];
                final bookingCount = widget.bookingController
                    .bookingCountForLocation(location.id);

                return Card(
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
                                    location.name,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${location.area} · ${location.address}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit location',
                              onPressed: () => _openForm(existing: location),
                              icon: Icon(
                                Icons.edit_outlined,
                                color: colors.primary,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete location',
                              onPressed: () => _confirmDelete(location),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spacingSm),
                        Wrap(
                          spacing: AppConstants.spacingSm,
                          runSpacing: AppConstants.spacingXs,
                          children: [
                            _InfoTag(
                              label:
                                  '${location.availableSlots}/${location.totalSlots} slots',
                            ),
                            _InfoTag(label: '₹${location.hourlyRateInr}/hr'),
                            _InfoTag(
                              label:
                                  '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
                            ),
                            if (location.isCovered)
                              const _InfoTag(label: 'Covered'),
                            if (location.hasEvCharging)
                              const _InfoTag(label: 'EV'),
                            if (bookingCount > 0)
                              _InfoTag(label: '$bookingCount booking(s)'),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _LocationFormSheet extends StatefulWidget {
  const _LocationFormSheet({
    required this.bookingController,
    this.existing,
  });

  final ParkingBookingController bookingController;
  final ParkingLocation? existing;

  @override
  State<_LocationFormSheet> createState() => _LocationFormSheetState();
}

class _LocationFormSheetState extends State<_LocationFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _areaController;
  late final TextEditingController _addressController;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;
  late final TextEditingController _totalSlotsController;
  late final TextEditingController _availableSlotsController;
  late final TextEditingController _rateController;
  late bool _isCovered;
  late bool _hasEvCharging;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _areaController = TextEditingController(text: e?.area ?? '');
    _addressController = TextEditingController(text: e?.address ?? '');
    _latController = TextEditingController(
      text: e != null ? e.latitude.toString() : '11.0168',
    );
    _lngController = TextEditingController(
      text: e != null ? e.longitude.toString() : '76.9558',
    );
    _totalSlotsController = TextEditingController(
      text: e != null ? e.totalSlots.toString() : '50',
    );
    _availableSlotsController = TextEditingController(
      text: e != null ? e.availableSlots.toString() : '30',
    );
    _rateController = TextEditingController(
      text: e != null ? e.hourlyRateInr.toString() : '30',
    );
    _isCovered = e?.isCovered ?? false;
    _hasEvCharging = e?.hasEvCharging ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _addressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _totalSlotsController.dispose();
    _availableSlotsController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  void _save() {
    final validationError = ParkingBookingController.validateLocationInput(
      name: _nameController.text,
      area: _areaController.text,
      address: _addressController.text,
      latitudeText: _latController.text,
      longitudeText: _lngController.text,
      totalSlotsText: _totalSlotsController.text,
      availableSlotsText: _availableSlotsController.text,
      hourlyRateText: _rateController.text,
    );

    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    final lat = double.parse(_latController.text.trim());
    final lng = double.parse(_lngController.text.trim());
    final totalSlots = int.parse(_totalSlotsController.text.trim());
    final availableSlots = int.parse(_availableSlotsController.text.trim());
    final rate = int.parse(_rateController.text.trim());

    final savedName = _nameController.text.trim();
    final wasEditing = _isEditing;
    if (wasEditing) {
      final updated = ParkingLocation(
        id: widget.existing!.id,
        name: savedName,
        area: _areaController.text.trim(),
        address: _addressController.text.trim(),
        latitude: lat,
        longitude: lng,
        totalSlots: totalSlots,
        availableSlots: availableSlots,
        hourlyRateInr: rate,
        isCovered: _isCovered,
        hasEvCharging: _hasEvCharging,
      );
      widget.bookingController.updateLocation(updated);
    } else {
      widget.bookingController.addLocation(
        name: savedName,
        area: _areaController.text.trim(),
        address: _addressController.text.trim(),
        latitude: lat,
        longitude: lng,
        totalSlots: totalSlots,
        availableSlots: availableSlots,
        hourlyRateInr: rate,
        isCovered: _isCovered,
        hasEvCharging: _hasEvCharging,
      );
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasEditing
                ? 'Updated "$savedName" across Map and Availability.'
                : 'Added "$savedName" across Map and Availability.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
          Text(
            _isEditing ? 'Edit parking location' : 'Add parking location',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Location name'),
          ),
          const SizedBox(height: AppConstants.spacingSm + 4),
          TextField(
            controller: _areaController,
            decoration: const InputDecoration(labelText: 'Area / neighborhood'),
          ),
          const SizedBox(height: AppConstants.spacingSm + 4),
          TextField(
            controller: _addressController,
            decoration: const InputDecoration(labelText: 'Address'),
          ),
          const SizedBox(height: AppConstants.spacingSm + 4),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _latController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Latitude'),
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Expanded(
                child: TextField(
                  controller: _lngController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Longitude'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSm + 4),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _totalSlotsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Total slots'),
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Expanded(
                child: TextField(
                  controller: _availableSlotsController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Available slots'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSm + 4),
          TextField(
            controller: _rateController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Parking charges (₹/hr)',
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm + 4),
          Wrap(
            spacing: AppConstants.spacingSm,
            children: [
              FilterChip(
                label: const Text('Covered'),
                selected: _isCovered,
                onSelected: (v) => setState(() => _isCovered = v),
              ),
              FilterChip(
                label: const Text('EV Charging'),
                selected: _hasEvCharging,
                onSelected: (v) => setState(() => _hasEvCharging = v),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: AppConstants.spacingSm + 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _error!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: colors.onErrorContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spacingLg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(_isEditing ? 'Save changes' : 'Create location'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
