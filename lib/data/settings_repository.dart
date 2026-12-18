import '../core/boards/board_layout.dart';
import '../core/boards/print_plan.dart';
import '../core/boards/sizing.dart';
import 'db/app_database.dart';

const double minPitchMm = 2.0;
const double maxPitchMm = 3.2;
const double minShrinkPct = 0;
const double maxShrinkPct = 10;
const Set<String> knownPaletteIds = {'mard-221', 'mard-291'};

/// Pitch from the measured distance between peg 1 and peg 52 (design §8.2).
double pitchFromMeasured52(double measuredMm) => measuredMm / 51;

/// How the whole-pattern image numbers its rows and columns: from 1 again at
/// every board line, or 1…N across the whole pattern.
enum RulerNumbering { perBoard, continuous }

class AppSettings {
  final String defaultPaletteId;
  final BoardType defaultBoard;
  final double pitchMm;
  final double shrinkPct;
  final Paper paper;
  final RulerNumbering rulerNumbering;

  const AppSettings({
    required this.defaultPaletteId,
    required this.defaultBoard,
    required this.pitchMm,
    required this.shrinkPct,
    required this.paper,
    this.rulerNumbering = RulerNumbering.perBoard,
  });

  static const defaults = AppSettings(
    defaultPaletteId: 'mard-221',
    defaultBoard: BoardType.pegs52,
    pitchMm: defaultPitchMm,
    shrinkPct: defaultShrinkPct,
    paper: Paper.a4,
  );

  AppSettings copyWith({
    String? defaultPaletteId,
    BoardType? defaultBoard,
    double? pitchMm,
    double? shrinkPct,
    Paper? paper,
    RulerNumbering? rulerNumbering,
  }) =>
      AppSettings(
        defaultPaletteId: defaultPaletteId ?? this.defaultPaletteId,
        defaultBoard: defaultBoard ?? this.defaultBoard,
        pitchMm: pitchMm ?? this.pitchMm,
        shrinkPct: shrinkPct ?? this.shrinkPct,
        paper: paper ?? this.paper,
        rulerNumbering: rulerNumbering ?? this.rulerNumbering,
      );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.defaultPaletteId == defaultPaletteId &&
      other.defaultBoard == defaultBoard &&
      other.pitchMm == pitchMm &&
      other.shrinkPct == shrinkPct &&
      other.paper == paper &&
      other.rulerNumbering == rulerNumbering;

  @override
  int get hashCode => Object.hash(defaultPaletteId, defaultBoard, pitchMm, shrinkPct, paper, rulerNumbering);
}

class SettingsRepository {
  final AppDatabase db;

  SettingsRepository(this.db);

  Stream<AppSettings> watch() => db.select(db.settingsEntries).watch().map((rows) {
        final m = {for (final r in rows) r.key: r.value};
        const d = AppSettings.defaults;
        double num(String k, double fallback, double lo, double hi) {
          final v = double.tryParse(m[k] ?? '');
          return v != null && v >= lo && v <= hi ? v : fallback;
        }

        final pegs = int.tryParse(m['defaultBoard'] ?? '');
        final palette = m['defaultPaletteId'];
        return AppSettings(
          defaultPaletteId:
              palette != null && knownPaletteIds.contains(palette) ? palette : d.defaultPaletteId,
          defaultBoard: BoardType.values
              .firstWhere((b) => b.pegs == pegs, orElse: () => d.defaultBoard),
          pitchMm: num('pitchMm', d.pitchMm, minPitchMm, maxPitchMm),
          shrinkPct: num('shrinkPct', d.shrinkPct, minShrinkPct, maxShrinkPct),
          paper: Paper.values.firstWhere((p) => p.name == m['paper'], orElse: () => d.paper),
          rulerNumbering: RulerNumbering.values
              .firstWhere((n) => n.name == m['rulerNumbering'], orElse: () => d.rulerNumbering),
        );
      });

  Future<void> save(AppSettings s) async {
    if (s.pitchMm < minPitchMm || s.pitchMm > maxPitchMm) {
      throw ArgumentError.value(s.pitchMm, 'pitchMm', '钉距需在 $minPitchMm–$maxPitchMm mm');
    }
    if (s.shrinkPct < minShrinkPct || s.shrinkPct > maxShrinkPct) {
      throw ArgumentError.value(s.shrinkPct, 'shrinkPct', '收缩率需在 0–10%');
    }
    if (!knownPaletteIds.contains(s.defaultPaletteId)) {
      throw ArgumentError.value(s.defaultPaletteId, 'defaultPaletteId', '未知色卡');
    }
    final entries = {
      'defaultPaletteId': s.defaultPaletteId,
      'defaultBoard': '${s.defaultBoard.pegs}',
      'pitchMm': '${s.pitchMm}',
      'shrinkPct': '${s.shrinkPct}',
      'paper': s.paper.name,
      'rulerNumbering': s.rulerNumbering.name,
    };
    await db.batch((b) => b.insertAllOnConflictUpdate(db.settingsEntries, [
          for (final e in entries.entries)
            SettingsEntriesCompanion.insert(key: e.key, value: e.value),
        ]));
  }
}
