import 'package:material_ui/material_ui.dart';

/// Accessible blue-based Material 3 color palette for light and dark themes.
abstract final class AppColors {
  // Brand & accent seeds
  static const Color primarySeed = Color(0xFF1565C0); // Modern cobalt blue
  static const Color primaryLight = Color(0xFF1565C0);
  static const Color primaryDark = Color(0xFF90CAF9);

  static const Color secondaryLight = Color(0xFF0277BD); // Deep sky blue
  static const Color secondaryDark = Color(0xFF81D4FA);

  static const Color tertiaryLight = Color(0xFF00838F); // Cool slate teal
  static const Color tertiaryDark = Color(0xFF80DEEA);

  // Coordinated surfaces (light)
  static const Color lightBackground = Color(0xFFF4F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLow = Color(0xFFEDF2F8);
  static const Color lightSurfaceContainer = Color(0xFFE5ECF5);
  static const Color lightOutlineVariant = Color(0xFFD0DAE8);

  // Coordinated surfaces (dark)
  static const Color darkBackground = Color(0xFF0D141C);
  static const Color darkSurface = Color(0xFF141D28);
  static const Color darkSurfaceContainerLow = Color(0xFF192432);
  static const Color darkSurfaceContainer = Color(0xFF1F2C3D);
  static const Color darkOutlineVariant = Color(0xFF2D3E54);

  // Hero card gradients (WCAG-friendly white foreground contrast)
  static const List<Color> heroGradientLight = [
    Color(0xFF0D47A1),
    Color(0xFF1976D2),
  ];
  static const List<Color> heroGradientDark = [
    Color(0xFF123458),
    Color(0xFF1B4D7E),
  ];

  // Semantic status colors
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFED6C02);
  static const Color error = Color(0xFFC62828);
}
