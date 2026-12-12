import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colours taken directly from the design files.
class AppColors {
  static const bg = Color(0xFFF5F6F8);
  static const ink = Color(0xFF11131A);
  static const muted = Color(0xFF6B7280);
  static const border = Color(0xFFECEEF2);
  static const divider = Color(0xFFF1F2F6);
  static const primary = Color(0xFF4F46E5);
  static const primaryDeep = Color(0xFF3730A3);
  static const primarySoft = Color(0xFFEEEDFD);

  /// Muted text on a primary-coloured card.
  static const primaryMuted = Color(0xFFDEDCFB);
  static const avatarBg = Color(0xFFE6E6FB);
  static const dark = Color(0xFF15161D);
  static const darkMuted = Color(0xFFA7ABB9);
  static const darkBar = Color(0xFF6D63FF);
  static const green = Color(0xFF16A34A);
  static const greenText = Color(0xFF15803D);
  static const greenBright = Color(0xFF4ADE80);
  static const greenSoft = Color(0xFFDEF3E4);
  static const red = Color(0xFFDC2626);
  static const redDeep = Color(0xFFB91C1C);
  static const redSoft = Color(0xFFFDE8E8);
  static const redBright = Color(0xFFF87171);
  static const track = Color(0xFFEFF0F4);
  static const barIdle = Color(0xFFE9EAF0);
  static const segment = Color(0xFFECEDF2);
  static const softButton = Color(0xFFF3F4F8);
  static const inputFill = Color(0xFFF7F8FA);
  static const switchOff = Color(0xFFD5D7DE);
}

TextStyle txt(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.ink,
  double? spacing,
  double? height,
}) {
  return TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: spacing,
    height: height,
  );
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.dark,
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
  );
}

InputDecoration fieldDecoration(
  String hint, {
  Color fill = Colors.white,
  Widget? prefixIcon,
  String? prefixText,
}) {
  OutlineInputBorder outline(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: txt(14, color: AppColors.muted),
    filled: true,
    fillColor: fill,
    prefixIcon: prefixIcon,
    prefixText: prefixText,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: outline(AppColors.border),
    enabledBorder: outline(AppColors.border),
    focusedBorder: outline(AppColors.primary, 1.4),
  );
}
