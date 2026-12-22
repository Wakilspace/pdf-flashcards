import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const ink = Color(0xFF18181B);
  static const muted = Color(0xFF71717A);
  static const faint = Color(0xFFA1A1AA);
  static const border = Color(0xFFE4E4E7);
  static const fill = Color(0xFFF4F4F5);
  static const page = Color(0xFFFCFCFC);
  static const green = Color(0xFF047857);
  static const greenFill = Color(0xFFECFDF5);
  static const greenBorder = Color(0xFF6EE7B7);
  static const amber = Color(0xFFF59E0B);
  static const red = Color(0xFFB91C1C);
  static const redFill = Color(0xFFFEF2F2);
}

ThemeData buildTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  const label = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  const padding = EdgeInsets.symmetric(horizontal: 16);
  const size = Size(44, 44);

  // Material spaces letters out; Inter is drawn to sit tighter.
  final typography = Typography.material2021();

  return ThemeData(
    fontFamily: 'Inter',
    typography: typography.copyWith(
      englishLike: typography.englishLike.apply(letterSpacingFactor: 0),
    ),
    scaffoldBackgroundColor: AppColors.page,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.ink,
      primary: AppColors.ink,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: AppColors.ink,
      error: AppColors.red,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        textStyle: label,
        padding: padding,
        minimumSize: size,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.page,
        side: const BorderSide(color: AppColors.border),
        shape: shape,
        textStyle: label,
        padding: padding,
        minimumSize: size,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: shape, textStyle: label),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: AppColors.muted),
      border: _inputBorder(AppColors.border),
      enabledBorder: _inputBorder(AppColors.border),
      focusedBorder: _inputBorder(AppColors.ink),
    ),
  );
}

OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(10),
  borderSide: BorderSide(color: color),
);

/// Whether there is room for side-by-side layouts. Large text needs more room,
/// so it switches to the phone layout sooner.
bool hasWidth(BuildContext context, double needed) {
  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
  return MediaQuery.sizeOf(context).width >= needed * scale && scale <= 1.3;
}

/// Phones and tablets, in the app or in their browser. An iPad counts as iOS.
bool get isTouch =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.android;

/// A tablet held upright, which has height to spare. Tall desktop windows are
/// left out, so the desktop look stays the same.
bool isTallTablet(BuildContext context) =>
    isTouch &&
    hasWidth(context, 720) &&
    MediaQuery.sizeOf(context).height >= 900;
