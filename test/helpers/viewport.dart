import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/pattern/pattern_viewport.dart';
import 'package:pin_dou/features/pattern/view_transform.dart';

/// Screen position of the centre of cell ([x], [y]) in the only
/// [PatternViewport], while it still shows its first (fitted) view.
Offset cellCenter(WidgetTester t, int x, int y, {required int columns, required int rows}) {
  final box = t.getRect(find.byType(PatternViewport));
  final v = ViewTransform.fit(Size(columns.toDouble(), rows.toDouble()), box.size);
  return box.topLeft + v.toScreen(Offset(x + 0.5, y + 0.5));
}
