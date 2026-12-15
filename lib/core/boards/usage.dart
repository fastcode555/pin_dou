import '../color/palette.dart';

/// How the stock of one color compares with what a pattern needs.
enum Stock {
  /// No inventory to compare with.
  unknown,

  /// Not owned.
  missing,

  /// Owned, count not recorded.
  owned,

  /// Owned, fewer than needed.
  short,

  /// Owned, at least as many as needed.
  enough,
}

/// One inventory entry: owned, and how many (if counted).
typedef StockEntry = ({bool owned, int? count});

class UsageRow {
  /// Palette index.
  final int index;
  final PaletteColor color;
  final int count;
  final Stock stock;

  /// Beads missing: all of [count] when not owned, the gap when short, else 0.
  final int shortBy;

  const UsageRow({
    required this.index,
    required this.color,
    required this.count,
    required this.stock,
    required this.shortBy,
  });
}

/// Bead counts per palette index as rows, most used first (equal counts in
/// palette order); [stock] is keyed by color code.
List<UsageRow> usageRows(Map<int, int> counts, Palette p, {Map<String, StockEntry>? stock}) {
  final indices = [
    for (final MapEntry(:key, :value) in counts.entries)
      if (value > 0) key,
  ]..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  return [
    for (final i in indices) _row(i, counts[i]!, p.colors[i], stock),
  ];
}

UsageRow _row(int index, int count, PaletteColor color, Map<String, StockEntry>? stock) {
  final (Stock s, int shortBy) = switch (stock?[color.code]) {
    _ when stock == null => (Stock.unknown, 0),
    null || (owned: false, count: _) => (Stock.missing, count),
    (owned: true, count: null) => (Stock.owned, 0),
    (owned: true, count: final int have) when have >= count => (Stock.enough, 0),
    (owned: true, count: final int have) => (Stock.short, count - have),
  };
  return UsageRow(index: index, color: color, count: count, stock: s, shortBy: shortBy);
}
