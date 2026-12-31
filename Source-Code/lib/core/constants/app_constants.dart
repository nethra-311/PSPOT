/// Centralized application strings, layout tokens, and storage keys.
abstract final class AppConstants {
  // App metadata
  static const String appTitle = 'PARKSPOT';
  static const String appName = 'PARKSPOT';
  static const String appSubtitle = 'Smart parking finder';

  // Navigation tab indices (Map, Availability, Booking, Admin)
  static const int tabCount = 4;
  static const int mapTabIndex = 0;
  static const int availabilityTabIndex = 1;
  static const int bookingTabIndex = 2;
  static const int adminTabIndex = 3;

  // Backwards-compatible aliases
  static const int homeTabIndex = mapTabIndex;
  static const int calculateTabIndex = availabilityTabIndex;
  static const int historyTabIndex = bookingTabIndex;
  static const int guideTabIndex = adminTabIndex;

  // Navigation labels
  static const String mapLabel = 'Map';
  static const String availabilityLabel = 'Availability';
  static const String bookingLabel = 'Booking';
  static const String adminLabel = 'Admin';

  // Legacy label aliases kept for compatibility
  static const String homeLabel = mapLabel;
  static const String calculateLabel = availabilityLabel;
  static const String historyLabel = bookingLabel;
  static const String guideLabel = adminLabel;

  // Responsive breakpoint for switching NavigationBar <-> NavigationRail
  static const double navigationRailBreakpoint = 600;

  // Screen titles
  static const String calculatorTitle = 'Availability';
  static const String historyTitle = 'Bookings';
  static const String guideTitle = 'Admin Dashboard';

  // Dashboard hero copy
  static const String heroEyebrow = 'READY TO PARK?';
  static const String heroHeading = 'Find & book parking in Coimbatore';
  static const String heroActionLabel = 'Check availability';

  // Placeholder / empty-state copy
  static const String calculatorPlaceholder = 'No parking locations available';
  static const String historyEmptyMessage = 'No bookings yet';
  static const String guidePlaceholder = 'Parking tips';

  // Shared spacing & layout tokens
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 16;
  static const double spacingLg = 24;
  static const double spacingXl = 32;

  static const double screenHorizontalPadding = 20;
  static const double screenTopPadding = 18;
  static const double screenBottomPadding = 24;
  static const double cardRadius = 20;
  static const double cardPadding = 20;
  static const double buttonRadius = 14;
  static const double inputRadius = 14;
  static const double iconBadgeSize = 44;
  static const double heroCardRadius = 24;
  static const double heroCardPadding = 22;

  // Dashboard section labels
  static const String quickAccessTitle = 'Quick overview';
  static const String calculateCardSubtitle = 'Run a quick collection estimate';
  static const String historyCardSubtitle = 'Review saved records offline';
  static const String guideCardSubtitle = 'Browse maintenance & saving tips';

  // Local persistence keys
  static const String calculationsStorageKey = 'saved_calculations_v1';
}
