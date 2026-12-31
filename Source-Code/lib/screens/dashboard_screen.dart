import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_location.dart';
import '../providers/parking_booking_controller.dart';
import '../providers/parking_filter_controller.dart';
import '../repositories/parking_repository.dart';
import '../screens/slot_selection_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/parking_details_sheet.dart';
import '../widgets/parking_filter_sheet.dart';
import '../widgets/parking_location_card.dart';
import '../widgets/parking_map_marker.dart';
import '../widgets/parking_search_bar.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onCalculate,
    this.onNavigateToTab,
    this.repository = const DemoParkingRepository(),
    this.filterController,
    this.bookingController,
  });

  final VoidCallback onCalculate;
  final ValueChanged<int>? onNavigateToTab;
  final ParkingRepository repository;
  final ParkingFilterController? filterController;
  final ParkingBookingController? bookingController;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  static const double _initialZoom = 12.6;
  static const double _focusZoom = 15.0;
  static const double _minZoom = 10.5;
  static const double _maxZoom = 18.0;
  static const double _zoomStep = 1.0;

  late final MapController _mapController;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final ParkingFilterController _filterController;
  late final ParkingBookingController _bookingController;
  bool _ownsFilterController = false;
  bool _ownsBookingController = false;
  late List<ParkingLocation> _locations;
  ParkingLocation? _selectedLocation;
  String _searchQuery = '';
  bool _showSearchResults = false;

  bool _isMapLoading = true;
  bool _hasTileError = false;
  int _tileErrorCount = 0;
  int _tileLayerVersion = 0;
  AnimationController? _cameraAnimation;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _ownsFilterController = widget.filterController == null;
    _filterController = widget.filterController ?? ParkingFilterController();
    _filterController.addListener(_onFiltersChanged);
    _ownsBookingController = widget.bookingController == null;
    _bookingController = widget.bookingController ??
        ParkingBookingController(repository: widget.repository);
    _bookingController.addListener(_onBookingsChanged);
    _locations = _bookingController.getLocations();
  }

  @override
  void dispose() {
    _filterController.removeListener(_onFiltersChanged);
    _bookingController.removeListener(_onBookingsChanged);
    if (_ownsFilterController) {
      _filterController.dispose();
    }
    if (_ownsBookingController) {
      _bookingController.dispose();
    }
    _cameraAnimation?.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onFiltersChanged() {
    if (!mounted) return;
    final filtered = _filterController.applyTo(_locations);
    setState(() {
      if (_selectedLocation != null &&
          !filtered.any((loc) => loc.id == _selectedLocation!.id)) {
        _selectedLocation = null;
      }
    });
  }

  void _onBookingsChanged() {
    if (!mounted) return;
    final updated = _bookingController.getLocations();
    setState(() {
      _locations = updated;
      if (_selectedLocation != null) {
        _selectedLocation = updated
            .where((loc) => loc.id == _selectedLocation!.id)
            .firstOrNull;
      }
    });
  }

  void _openSlotSelection(ParkingLocation location) {
    SlotSelectionScreen.push(
      context,
      location: location,
      bookingController: _bookingController,
    );
  }

  void _openFilterSheet() {
    ParkingFilterSheet.show(context, controller: _filterController);
  }

  void _animatedMapMove(LatLng destLocation, double destZoom) {
    final targetZoom = destZoom.clamp(_minZoom, _maxZoom);
    final currentCenter = _mapController.camera.center;
    final currentZoom = _mapController.camera.zoom;

    final latTween = Tween<double>(
      begin: currentCenter.latitude,
      end: destLocation.latitude,
    );
    final lngTween = Tween<double>(
      begin: currentCenter.longitude,
      end: destLocation.longitude,
    );
    final zoomTween = Tween<double>(
      begin: currentZoom,
      end: targetZoom,
    );

    _cameraAnimation?.dispose();
    final controller = AnimationController(
      duration: const Duration(milliseconds: 420),
      vsync: this,
    );
    _cameraAnimation = controller;

    final animation = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOutCubic,
    );

    controller.addListener(() {
      _mapController.move(
        LatLng(latTween.evaluate(animation), lngTween.evaluate(animation)),
        zoomTween.evaluate(animation),
      );
    });

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        if (identical(_cameraAnimation, controller)) {
          _cameraAnimation = null;
        }
        controller.dispose();
      }
    });

    controller.forward();
  }

  void _selectLocation(ParkingLocation location, {bool fromSearch = false}) {
    setState(() {
      _selectedLocation = location;
      if (fromSearch) {
        _showSearchResults = false;
      }
    });
    if (fromSearch) {
      _searchFocusNode.unfocus();
    }
    _animatedMapMove(location.coordinates, _focusZoom);
  }

  void _onSearchQueryChanged(String value) {
    setState(() {
      _searchQuery = value;
      _showSearchResults = value.trim().isNotEmpty;
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {
      _searchQuery = '';
      _showSearchResults = false;
    });
  }

  void _openDetails(ParkingLocation location) {
    ParkingDetailsSheet.show(
      context,
      location: location,
      onCheckAvailability: () => _openSlotSelection(location),
    );
  }

  void _clearSelection() {
    _searchFocusNode.unfocus();
    if (_selectedLocation == null && !_showSearchResults) return;
    setState(() {
      _selectedLocation = null;
      _showSearchResults = false;
    });
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    _animatedMapMove(camera.center, camera.zoom + delta);
  }

  void _recenterMap() {
    _clearSelection();
    _animatedMapMove(widget.repository.defaultCenter, _initialZoom);
  }

  void _handleTileError(TileImage tile, Object error, StackTrace? stackTrace) {
    if (!mounted) return;
    _tileErrorCount += 1;
    // Surface the error banner once multiple tiles fail (avoids noisy flashes).
    if (!_hasTileError && _tileErrorCount >= 2) {
      setState(() {
        _hasTileError = true;
        _isMapLoading = false;
      });
    }
  }

  void _retryTiles() {
    setState(() {
      _hasTileError = false;
      _tileErrorCount = 0;
      _isMapLoading = true;
      _tileLayerVersion += 1;
    });
  }

  void _handleMapReady() {
    if (!mounted) return;
    if (_isMapLoading) {
      setState(() => _isMapLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filteredLocations = _filterController.applyTo(_locations);
    final availableLots =
        filteredLocations.where((loc) => loc.isAvailable).length;
    final activeFilterCount = _filterController.activeFilterCount;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenHorizontalPadding,
              AppConstants.spacingSm + 4,
              AppConstants.screenHorizontalPadding,
              AppConstants.spacingSm,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.map_rounded,
                    color: colors.onPrimaryContainer,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.appName,
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        'Coimbatore, Tamil Nadu · $availableLots open lots',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_hasTileError)
                  IconButton(
                    tooltip: 'Reload map tiles',
                    onPressed: _retryTiles,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenHorizontalPadding,
              0,
              AppConstants.screenHorizontalPadding,
              AppConstants.spacingSm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: ParkingSearchBar(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onQueryChanged: _onSearchQueryChanged,
                    onClear: _clearSearch,
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Badge(
                  isLabelVisible: activeFilterCount > 0,
                  label: Text('$activeFilterCount'),
                  child: IconButton.filledTonal(
                    tooltip: 'Filter parking locations',
                    onPressed: _openFilterSheet,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ],
            ),
          ),
          if (_filterController.hasActiveFilters)
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
              child: ActiveFilterBar(controller: _filterController),
            ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: widget.repository.defaultCenter,
                    initialZoom: _initialZoom,
                    minZoom: _minZoom,
                    maxZoom: _maxZoom,
                    onMapReady: _handleMapReady,
                    onTap: (_, _) => _clearSelection(),
                  ),
                  children: [
                    TileLayer(
                      key: ValueKey('osm-tiles-$_tileLayerVersion'),
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.rainwater_calculator',
                      errorTileCallback: _handleTileError,
                    ),
                    MarkerLayer(
                      markers: filteredLocations.map((location) {
                        final isSelected = _selectedLocation?.id == location.id;
                        return Marker(
                          point: location.coordinates,
                          width: isSelected ? 96 : 86,
                          height: isSelected ? 48 : 40,
                          alignment: Alignment.topCenter,
                          child: ParkingMapMarker(
                            location: location,
                            isSelected: isSelected,
                            onTap: () => _selectLocation(location),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
                // OpenStreetMap contributor attribution
                Positioned(
                  right: AppConstants.spacingSm,
                  bottom: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        '© OpenStreetMap contributors',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                // Quick-select location chips
                Positioned(
                  top: AppConstants.spacingSm + 4,
                  left: 0,
                  right: 0,
                  child: SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingMd,
                      ),
                      itemCount: filteredLocations.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: AppConstants.spacingSm),
                      itemBuilder: (context, index) {
                        final location = filteredLocations[index];
                        final isSelected = _selectedLocation?.id == location.id;
                        return ChoiceChip(
                          label: Text(location.area),
                          selected: isSelected,
                          onSelected: (_) => _selectLocation(location),
                          avatar: Icon(
                            Icons.circle,
                            size: 8,
                            color: !location.isAvailable
                                ? AppColors.error
                                : location.isLowAvailability
                                    ? AppColors.warning
                                    : AppColors.success,
                          ),
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: colors.outlineVariant),
                          backgroundColor:
                              colors.surface.withValues(alpha: 0.94),
                        );
                      },
                    ),
                  ),
                ),
                // Search results / empty state dropdown
                if (_showSearchResults)
                  Positioned(
                    top: AppConstants.spacingSm,
                    left: AppConstants.spacingMd,
                    right: AppConstants.spacingMd,
                    child: ParkingSearchResults(
                      query: _searchQuery,
                      allLocations: filteredLocations,
                      selectedLocationId: _selectedLocation?.id,
                      onSelectLocation: (location) =>
                          _selectLocation(location, fromSearch: true),
                      onClearSearch: _clearSearch,
                    ),
                  ),
                // Empty state when active filters hide all locations
                if (filteredLocations.isEmpty && !_showSearchResults)
                  Positioned(
                    top: 60,
                    left: AppConstants.spacingMd,
                    right: AppConstants.spacingMd,
                    child: Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingMd),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.filter_alt_off_rounded,
                              size: 28,
                              color: colors.primary,
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                            Text(
                              'No parking facilities match your filters',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Try adjusting availability status, charges, or categories.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                            FilledButton.tonalIcon(
                              onPressed: _filterController.resetFilters,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Reset filters'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Loading state badge
                if (_isMapLoading)
                  Positioned(
                    top: 60,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Material(
                        color: colors.surface,
                        elevation: 3,
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Loading map tiles…',
                                style: theme.textTheme.labelMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                // Error state banner with Retry
                if (_hasTileError)
                  Positioned(
                    top: 60,
                    left: AppConstants.spacingMd,
                    right: AppConstants.spacingMd,
                    child: Material(
                      color: colors.errorContainer,
                      elevation: 3,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              size: 20,
                              color: colors.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Unable to load OpenStreetMap tiles. Check your connection.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onErrorContainer,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _retryTiles,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Compact marker status legend
                if (_selectedLocation == null && !_hasTileError)
                  Positioned(
                    left: AppConstants.spacingMd,
                    bottom: 44,
                    child: Material(
                      color: colors.surface.withValues(alpha: 0.94),
                      elevation: 2,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            _LegendItem(
                              color: AppColors.success,
                              label: 'Available',
                            ),
                            SizedBox(width: 10),
                            _LegendItem(
                              color: AppColors.warning,
                              label: 'Limited',
                            ),
                            SizedBox(width: 10),
                            _LegendItem(
                              color: AppColors.error,
                              label: 'Full',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Floating zoom and recenter controls
                Positioned(
                  right: AppConstants.spacingMd,
                  bottom: _selectedLocation != null ? 292 : 52,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'map_zoom_in',
                        tooltip: 'Zoom in',
                        backgroundColor: colors.surface,
                        foregroundColor: colors.onSurface,
                        onPressed: () => _zoomBy(_zoomStep),
                        child: const Icon(Icons.add_rounded),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      FloatingActionButton.small(
                        heroTag: 'map_zoom_out',
                        tooltip: 'Zoom out',
                        backgroundColor: colors.surface,
                        foregroundColor: colors.onSurface,
                        onPressed: () => _zoomBy(-_zoomStep),
                        child: const Icon(Icons.remove_rounded),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      FloatingActionButton.small(
                        heroTag: 'map_recenter',
                        tooltip: 'Center on Coimbatore',
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.onPrimaryContainer,
                        onPressed: _recenterMap,
                        child: const Icon(Icons.my_location_rounded),
                      ),
                    ],
                  ),
                ),
                // Selected marker detail card
                Positioned(
                  left: AppConstants.spacingMd,
                  right: AppConstants.spacingMd,
                  bottom: 36,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: _selectedLocation == null
                        ? const SizedBox.shrink()
                        : ParkingLocationCard(
                            key: ValueKey(_selectedLocation!.id),
                            location: _selectedLocation!,
                            onViewDetails: () =>
                                _openDetails(_selectedLocation!),
                            onCheckAvailability: () =>
                                _openSlotSelection(_selectedLocation!),
                            onClose: _clearSelection,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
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
        const SizedBox(width: 4),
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
