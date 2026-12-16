import '../../core/boards/usage.dart';
import '../common/format.dart';

/// The usage list as plain text to copy or share: the project's name, the
/// board summary with the totals, then one `code ×count` line per color.
String usageText({required String title, required String boardSummary, required List<UsageRow> rows}) {
  final total = rows.fold(0, (n, row) => n + row.count);
  return [
    title,
    '$boardSummary · 共 ${formatThousands(total)} 颗 · ${rows.length} 种颜色',
    for (final row in rows) '${row.color.code} ×${formatThousands(row.count)}',
  ].join('\n');
}
