import 'package:flutter/material.dart';

/// Design tokens of the reception board (P0-08). Copied from the storefront
/// brand (apps/storefront/lib/core/theme/app_theme.dart) so both sites look
/// like one product; the apps never import each other. Keep the shared
/// values in step with the storefront when the brand changes.
abstract final class AppColors {
  static const primary = Color(0xFFA8322A);
  static const page = Color(0xFFFBF6F2);
  static const surface = Color(0xFFF6EDE7);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFEFE3DC);
  static const text = Color(0xFF2E1B16);
  static const textMuted = Color(0xFF7A6660);
  static const error = Color(0xFFB3261E);
  static const errorSoft = Color(0xFFFDE7E4);

  /// Glow around a newly arrived order.
  static const newGlow = Color(0xFFF3D9D5);
}

/// Colours the kitchen reads at a glance on the order card: extras, removed
/// defaults ("بدون X") and notes each look different from the others.
abstract final class KitchenColors {
  static const extra = Color(0xFF1F5E24);
  static const without = AppColors.error;
  static const withoutSoft = AppColors.errorSoft;
  static const noteSoft = Color(0xFFFFF8E1);
  static const noteEdge = Color(0xFFE0A800);
}

/// Background and text colour of a small card tag.
typedef TagColors = ({Color background, Color foreground});

/// Tag colours for pickup or delivery and for the payment status.
abstract final class TagPalette {
  static const neutral = (
    background: AppColors.surface,
    foreground: AppColors.text,
  );
  static const delivery = (
    background: Color(0xFFE7F0FB),
    foreground: Color(0xFF1F4E89),
  );
  static const pickup = (
    background: Color(0xFFEEF6EC),
    foreground: Color(0xFF2E5E22),
  );
  static const unpaid = (
    background: Color(0xFFFFF3D6),
    foreground: Color(0xFF7A5200),
  );
  static const paid = (
    background: Color(0xFFE5F3E6),
    foreground: Color(0xFF1F5E24),
  );
}

abstract final class AppRadii {
  static const card = 14.0;
  static const column = 16.0;
  static const tag = 8.0;
  static const box = 10.0;
}

/// UX-01: no touch target under 44px.
const minTouch = Size(44, 44);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    error: AppColors.error,
    surface: AppColors.page,
  );
  const pill = StadiumBorder();
  final text = Typography.blackMountainView.apply(
    bodyColor: AppColors.text,
    displayColor: AppColors.text,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.page,
    // UX-01: minimum 44px touch targets.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.card,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
      titleTextStyle: text.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: minTouch,
        shape: pill,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minTouch,
        shape: pill,
        foregroundColor: AppColors.text,
        backgroundColor: AppColors.card,
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: minTouch, shape: pill),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: minTouch),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.primary,
      unselectedLabelColor: AppColors.textMuted,
      indicatorColor: AppColors.primary,
      dividerColor: AppColors.border,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    ),
  );
}
