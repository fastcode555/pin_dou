import '../../core/boards/board_layout.dart';
import '../../core/boards/sizing.dart';

String _two(int v) => v.toString().padLeft(2, '0');

/// `2026-12-15`
String formatDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// `2×2 块 · 52 钉 · 26.4×26.4 cm`
String formatBoardSummary({
  required BoardType board,
  required int cols,
  required int rows,
  required double pitchMm,
  required double shrinkPct,
}) {
  final w = finishedSizeCm(board.pegs * cols, pitchMm: pitchMm, shrinkPct: shrinkPct);
  final h = finishedSizeCm(board.pegs * rows, pitchMm: pitchMm, shrinkPct: shrinkPct);
  return '$cols×$rows 块 · ${board.pegs} 钉 · ${w.toStringAsFixed(1)}×${h.toStringAsFixed(1)} cm';
}

/// `mard-221` → `MARD 221`
String paletteLabel(String paletteId) => paletteId.replaceAll('-', ' ').toUpperCase();

/// Default name for a new project: `拼豆 2026-12-15`.
String defaultProjectName(DateTime now) => '拼豆 ${formatDate(now)}';

/// `10816` → `10,816`
String formatThousands(int n) {
  final digits = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
    b.write(digits[i]);
  }
  return b.toString();
}
