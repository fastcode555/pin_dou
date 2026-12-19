import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/res/candy_theme.dart';
import 'package:pin_dou/res/colours.dart';

/// WCAG contrast ratio of [a] against [b].
double contrast(Color a, Color b) {
  double lum(Color c) {
    double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
  }

  final la = lum(a), lb = lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('text colours meet 4.5:1', () {
    expect(contrast(Colours.ink, Colours.bg), greaterThanOrEqualTo(4.5));
    expect(contrast(Colours.inkSub, Colours.bg), greaterThanOrEqualTo(4.5));
    expect(contrast(Colours.inkSub, Colours.card), greaterThanOrEqualTo(4.5));
    expect(contrast(Colours.brandText, Colours.card), greaterThanOrEqualTo(4.5));
    expect(contrast(Colours.brandText, Colours.bg), greaterThanOrEqualTo(4.5));
    expect(contrast(Colors.white, Colours.brand), greaterThanOrEqualTo(4.5));
  });

  test('palette values', () {
    expect(Colours.bg, const Color(0xFFFFF6EC));
    expect(Colours.dot, const Color(0xFFF1DCC6));
    expect(Colours.cardEdge, const Color(0xFFF0D9C6));
    expect(Colours.ink, const Color(0xFF4A2F2A));
    expect(Colours.inkSub, const Color(0xFF8C6557));
    expect(Colours.brand, const Color(0xFFD63B62));
    expect(Colours.brandDeep, const Color(0xFFA82A4B));
    expect(Colours.brandSoft, const Color(0xFFFF7A93));
    expect(Colours.brandText, const Color(0xFFC9305A));
    expect(Colours.candyYellow, const Color(0xFFFFC857));
    expect(Colours.candyMint, const Color(0xFF6CC5A0));
    expect(Colours.candySky, const Color(0xFF7AA7FF));
  });

  test('theme: brand buttons, round dialogs, floating snack bars, pixel font', () {
    final theme = buildCandyTheme();
    expect(theme.colorScheme.primary, Colours.brand);
    expect(theme.colorScheme.onPrimary, Colors.white);
    expect((theme.dialogTheme.shape! as RoundedRectangleBorder).borderRadius, BorderRadius.circular(20));
    expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
    expect(theme.appBarTheme.backgroundColor, Colors.transparent);
    expect(pixelFont, 'Silkscreen');
  });

  test('theme: dark status bar icons, popup menus as candy cards', () {
    final theme = buildCandyTheme();
    expect(theme.appBarTheme.systemOverlayStyle!.statusBarIconBrightness, Brightness.dark);
    expect(theme.appBarTheme.systemOverlayStyle!.statusBarBrightness, Brightness.light, reason: 'iOS: dark text');
    expect(theme.popupMenuTheme.color, Colours.card);
    final shape = theme.popupMenuTheme.shape! as RoundedRectangleBorder;
    expect(shape.side.color, Colours.cardEdge);
    expect(shape.borderRadius, BorderRadius.circular(smallRadius));
  });
}
