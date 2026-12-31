import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'providers/parking_booking_controller.dart';
import 'providers/parking_filter_controller.dart';
import 'routes/app_routes.dart';
import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'theme/app_theme.dart';

class _NavItemConfig {
  const _NavItemConfig({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.tooltip,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String tooltip;
}

class RainWaterApp extends StatefulWidget {
  const RainWaterApp({
    super.key,
    this.initialTabIndex = AppConstants.mapTabIndex,
  });

  final int initialTabIndex;

  @override
  State<RainWaterApp> createState() => _RainWaterAppState();
}

class _RainWaterAppState extends State<RainWaterApp> {
  final ThemeMode _themeMode = ThemeMode.system;
  final List<int> _tabHistory = <int>[];
  late final ParkingFilterController _filterController;
  late final ParkingBookingController _bookingController;
  late int _selectedIndex;

  static const List<_NavItemConfig> _navItems = [
    _NavItemConfig(
      label: AppConstants.mapLabel,
      icon: Icons.map_outlined,
      selectedIcon: Icons.map_rounded,
      tooltip: 'Parking map',
    ),
    _NavItemConfig(
      label: AppConstants.availabilityLabel,
      icon: Icons.local_parking_outlined,
      selectedIcon: Icons.local_parking_rounded,
      tooltip: 'Live availability',
    ),
    _NavItemConfig(
      label: AppConstants.bookingLabel,
      icon: Icons.confirmation_number_outlined,
      selectedIcon: Icons.confirmation_number_rounded,
      tooltip: 'Bookings & history',
    ),
    _NavItemConfig(
      label: AppConstants.adminLabel,
      icon: Icons.admin_panel_settings_outlined,
      selectedIcon: Icons.admin_panel_settings_rounded,
      tooltip: 'Admin tools & guide',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _filterController = ParkingFilterController();
    _bookingController = ParkingBookingController();
    _bookingController.addListener(_onBookingStateChanged);
    _bookingController.loadBookings();
    _selectedIndex = AppRoutes.resolveTabIndex(widget.initialTabIndex);
  }

  void _onBookingStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _bookingController.removeListener(_onBookingStateChanged);
    _filterController.dispose();
    _bookingController.dispose();
    super.dispose();
  }

  void _selectTab(int rawIndex) {
    final index = AppRoutes.resolveTabIndex(rawIndex);
    if (_selectedIndex == index) return;

    setState(() {
      _tabHistory.add(_selectedIndex);
      // Keep the back history compact and avoid duplicates.
      if (_tabHistory.length > AppConstants.tabCount * 2) {
        _tabHistory.removeAt(0);
      }
      _selectedIndex = index;
    });
  }

  void _handleBackNavigation() {
    if (_tabHistory.isNotEmpty) {
      final previous = _tabHistory.removeLast();
      setState(() {
        _selectedIndex = AppRoutes.resolveTabIndex(previous);
      });
      return;
    }

    if (_selectedIndex != AppConstants.mapTabIndex) {
      setState(() {
        _selectedIndex = AppConstants.mapTabIndex;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      DashboardScreen(
        onCalculate: () => _selectTab(AppConstants.availabilityTabIndex),
        onNavigateToTab: _selectTab,
        filterController: _filterController,
        bookingController: _bookingController,
      ),
      CalculatorScreen(
        filterController: _filterController,
        bookingController: _bookingController,
      ),
      HistoryScreen(bookingController: _bookingController),
      GuideScreen(
        bookingController: _bookingController,
        onNavigateToTab: _selectTab,
      ),
    ];

    final destinations = _navItems
        .map(
          (item) => NavigationDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon),
            label: item.label,
            tooltip: item.tooltip,
          ),
        )
        .toList(growable: false);

    final railDestinations = _navItems
        .map(
          (item) => NavigationRailDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon),
            label: Text(item.label),
          ),
        )
        .toList(growable: false);

    final canExitApp =
        _tabHistory.isEmpty && _selectedIndex == AppConstants.mapTabIndex;

    return MaterialApp(
      title: AppConstants.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: PopScope(
        canPop: canExitApp,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            _handleBackNavigation();
          }
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final colors = Theme.of(context).colorScheme;
            final useRail =
                constraints.maxWidth >= AppConstants.navigationRailBreakpoint;
            final storageError = _bookingController.lastStorageError;
            final content = Column(
              children: [
                if (storageError != null)
                  MaterialBanner(
                    backgroundColor: colors.errorContainer,
                    content: Text(
                      storageError,
                      style: TextStyle(color: colors.onErrorContainer),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => _bookingController.loadBookings(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: screens,
                  ),
                ),
              ],
            );
            final body = !_bookingController.isLoaded
                ? Stack(
                    children: [
                      content,
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  )
                : content;

            if (useRail) {
              return Scaffold(
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: _selectTab,
                      labelType: NavigationRailLabelType.all,
                      backgroundColor: colors.surface,
                      indicatorColor: colors.primaryContainer,
                      destinations: railDestinations,
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: colors.outlineVariant,
                    ),
                    Expanded(child: body),
                  ],
                ),
              );
            }

            return Scaffold(
              body: body,
              bottomNavigationBar: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(
                    top: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: NavigationBar(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: _selectTab,
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    destinations: destinations,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
