import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colours.dart';

/// Small Latin pixel font for numbers and short English labels; never for Chinese.
const String pixelFont = 'Silkscreen';

const double cardRadius = 20;
const double buttonRadius = 22;
const double smallRadius = 14;

/// Dark status bar icons over the light pegboard (Android icons; iOS reads statusBarBrightness).
const SystemUiOverlayStyle candyOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

/// The candy-bead look for the Material widgets pages use directly: buttons,
/// chips, sliders, switches, dialogs, sheets, snack bars, app bars and navigation.
ThemeData buildCandyTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Colours.brand).copyWith(
    primary: Colours.brand,
    onPrimary: Colors.white,
    secondary: Colours.brandSoft,
    surface: Colours.card,
    onSurface: Colours.ink,
    onSurfaceVariant: Colours.inkSub,
    outline: Colours.cardEdge,
    outlineVariant: Colours.divider,
    error: Colours.danger,
  );
  const pill = StadiumBorder();
  RoundedRectangleBorder rounded(double r) => RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
  const bold = TextStyle(fontWeight: FontWeight.w700);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    // The pegboard behind every page (PegboardBackground) shows through.
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: Colours.bg,
    dividerColor: Colours.divider,
    dividerTheme: const DividerThemeData(color: Colours.divider, thickness: 1, space: 1),
    textTheme: Typography.blackMountainView.apply(bodyColor: Colours.ink, displayColor: Colours.ink),
    iconTheme: const IconThemeData(color: Colours.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: Colours.ink,
      // A transparent bar would otherwise pick white icons.
      systemOverlayStyle: candyOverlayStyle,
      centerTitle: false,
      titleTextStyle: TextStyle(color: Colours.ink, fontSize: 18, fontWeight: FontWeight.w800),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Colours.brand,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colours.divider,
        minimumSize: const Size(64, 48),
        shape: pill,
        textStyle: bold,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Colours.brandText, shape: pill, textStyle: bold),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colours.ink,
        backgroundColor: Colours.card,
        side: const BorderSide(color: Colours.cardEdge, width: 2),
        minimumSize: const Size(64, 48),
        shape: pill,
        textStyle: bold,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colours.card,
      selectedColor: const Color(0xFFFFE3EA),
      side: const BorderSide(color: Colours.cardEdge),
      shape: rounded(smallRadius),
      labelStyle: const TextStyle(color: Colours.ink, fontWeight: FontWeight.w600),
      checkmarkColor: Colours.brandText,
      showCheckmark: false,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Colours.brand,
      inactiveTrackColor: Colours.cardEdge,
      thumbColor: Colours.brand,
      overlayColor: Color(0x22D63B62),
      trackHeight: 6,
    ),
    switchTheme: SwitchThemeData(
      thumbColor:
          WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : Colours.inkSub),
      trackColor:
          WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colours.brand : Colours.divider),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Colours.brand,
      linearTrackColor: Colours.cardEdge,
      linearMinHeight: 6,
    ),
    dialogTheme: DialogTheme(
      backgroundColor: Colours.card,
      surfaceTintColor: Colors.transparent,
      shape: rounded(cardRadius),
      titleTextStyle: const TextStyle(color: Colours.ink, fontSize: 18, fontWeight: FontWeight.w800),
      contentTextStyle: const TextStyle(color: Colours.ink, fontSize: 15, height: 1.5),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colours.card,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: Colours.cardEdge,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(smallRadius),
        side: const BorderSide(color: Colours.cardEdge, width: 2),
      ),
      textStyle: const TextStyle(color: Colours.ink, fontSize: 15, fontWeight: FontWeight.w600),
      iconColor: Colours.ink,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colours.bg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(cardRadius))),
      showDragHandle: true,
      dragHandleColor: Colours.cardEdge,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colours.ink,
      contentTextStyle: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
      shape: pill,
      insetPadding: EdgeInsets.fromLTRB(16, 0, 16, 88),
    ),
    listTileTheme: const ListTileThemeData(iconColor: Colours.inkSub, textColor: Colours.ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colours.card,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(smallRadius), borderSide: const BorderSide(color: Colours.cardEdge)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(smallRadius), borderSide: const BorderSide(color: Colours.cardEdge)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(smallRadius),
          borderSide: const BorderSide(color: Colours.brand, width: 2)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colours.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: const Color(0xFFFFE3EA),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: s.contains(WidgetState.selected) ? Colours.brandText : Colours.inkSub,
          )),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Colours.card,
      indicatorColor: Color(0xFFFFE3EA),
      selectedLabelTextStyle: TextStyle(color: Colours.brandText, fontWeight: FontWeight.w700),
      unselectedLabelTextStyle: TextStyle(color: Colours.inkSub, fontWeight: FontWeight.w600),
      selectedIconTheme: IconThemeData(color: Colours.brandText),
      unselectedIconTheme: IconThemeData(color: Colours.inkSub),
    ),
  );
}
