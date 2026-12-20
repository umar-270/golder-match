import 'package:flutter/material.dart';

/// Golden Match palette: deep plum with rose gold and peach light.
class AppColors {
  static const plum = Color(0xFF2A0A2E);
  static const plumDeep = Color(0xFF1E0624);
  static const plumMid = Color(0xFF4A1042);
  static const card = Color(0xFF3D1538);
  static const rose = Color(0xFFE89B7A);
  static const peach = Color(0xFFF2B8A0);
  static const gold = Color(0xFFF6CFA0);
  static const text = Color(0xFFFFF7F3);
  static const muted = Color(0xFFD3BFDA);
  static const success = Color(0xFF6FD9AA);
  static const warning = Color(0xFFF5C56E);
  static const danger = Color(0xFFFF7D8F);
  static const verifiedBlue = Color(0xFF3E9BF0);
}

class AppGradients {
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.plum, AppColors.plumMid, AppColors.plum, AppColors.plumDeep],
    stops: [0, .42, .72, 1],
  );

  /// Primary buttons and selected chips.
  static const rose = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.peach, AppColors.rose]);

  /// Dark glass panels.
  static const glass = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xF04A1A44), Color(0xE6321030)]);
}

/// Bundled from Google Fonts, licence in assets/fonts/OFL.txt.
const kDisplayFont = 'PlayfairDisplay';

TextStyle display(double size, {Color color = AppColors.text, FontWeight weight = FontWeight.w700}) => TextStyle(
  fontFamily: kDisplayFont,
  fontFamilyFallback: const ['Georgia', 'serif'],
  fontSize: size,
  color: color,
  fontWeight: weight,
  // The file is a variable font, so the weight axis is set as well.
  fontVariations: [FontVariation('wght', weight.value.toDouble())],
  height: 1.2,
);

List<BoxShadow> softShadow([double opacity = .10]) => [
  BoxShadow(color: Colors.black.withValues(alpha: (opacity * 2.2).clamp(0, 1)), blurRadius: 22, offset: const Offset(0, 10)),
];

List<BoxShadow> roseGlow([double opacity = .35]) => [
  BoxShadow(color: AppColors.rose.withValues(alpha: opacity), blurRadius: 20, spreadRadius: -2),
];

/// Hairline rose gold used to edge every glass surface.
Color roseEdge([double opacity = .34]) => AppColors.peach.withValues(alpha: opacity);

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.peach,
    onPrimary: AppColors.plum,
    secondary: AppColors.rose,
    onSecondary: AppColors.plum,
    surface: AppColors.card,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerHighest: AppColors.plumMid,
    outline: AppColors.rose,
    error: AppColors.danger,
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: BorderSide(color: c, width: w),
  );
  RoundedRectangleBorder shape(double r) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(r), side: BorderSide(color: roseEdge()));
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    // Pages are transparent so the shared silk background shows through.
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: AppColors.card,
    dividerColor: roseEdge(.18),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: display(21),
      iconTheme: const IconThemeData(color: AppColors.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0x993D1538),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      prefixIconColor: AppColors.peach,
      suffixIconColor: AppColors.peach,
      hintStyle: const TextStyle(color: AppColors.muted),
      labelStyle: const TextStyle(color: AppColors.muted),
      floatingLabelStyle: const TextStyle(color: AppColors.peach),
      border: border(roseEdge()),
      enabledBorder: border(roseEdge()),
      focusedBorder: border(AppColors.peach, 1.6),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 1.6),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: roseEdge()),
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: AppColors.card, surfaceTintColor: Colors.transparent, shape: shape(28)),
    popupMenuTheme: PopupMenuThemeData(color: AppColors.card, shape: shape(18)),
    listTileTheme: const ListTileThemeData(iconColor: AppColors.peach, textColor: AppColors.text),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.peach),
    sliderTheme: SliderThemeData(activeTrackColor: AppColors.peach, thumbColor: AppColors.peach, inactiveTrackColor: roseEdge(.22)),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.plum : AppColors.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.peach : AppColors.card),
      trackOutlineColor: WidgetStatePropertyAll(roseEdge()),
    ),
  );
}
