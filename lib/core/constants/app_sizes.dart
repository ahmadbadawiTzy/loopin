/// Konstanta ukuran, padding, radius, dan batas sentuh
class AppSizes {
  const AppSizes._();

  // Spacing
  static const double s2 = 2.0;
  static const double s4 = 4.0;
  static const double s6 = 6.0;
  static const double s8 = 8.0;
  static const double s10 = 10.0;
  static const double s12 = 12.0;
  static const double s14 = 14.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
  static const double s32 = 32.0;
  static const double s48 = 48.0;

  // Corner Radius (Cute, Playful & Approachable)
  static const double radiusXs = 6.0;
  static const double radiusSm = 10.0;
  static const double radius = 14.0; // Standard Card & Input Radius
  static const double radiusMd = 16.0;
  static const double radiusLg = 22.0;
  static const double radiusFull = 999.0;

  // Border Widths
  static const double borderThin = 0.8;
  static const double borderStandard = 1.2;
  static const double borderThick = 1.5;

  // Minimum Touch Target (Accessibility WCAG & Android standard)
  static const double minTouchTarget = 48.0;

  // Max Content Width for Tablets / Responsive
  static const double maxContentWidth = 600.0;

  // Spacing & Padding aliases
  static const double paddingXS = s4;
  static const double paddingS = s8;
  static const double paddingM = s16;
  static const double paddingL = s24;
  static const double paddingXL = s32;

  // Radius aliases
  static const double radiusXsAlias = radiusXs;
  static const double radiusS = radiusXs;
  static const double radiusM = radius;
  static const double radiusL = radiusLg;

  // Border Width aliases
  static const double borderWidth = borderThick;
}
