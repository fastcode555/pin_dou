import '../../core/color/color_set.dart';
import '../../core/color/palette.dart';
import '../../data/inventory_repository.dart';

const nothingOwnedHint = '库存里还没有这套色卡的颜色，先去「库存」勾选';

/// Palette colors a pattern may use: [indices] null means all of them; empty comes with the [problem] to show.
typedef AllowedColors = ({List<int>? indices, String? problem});

/// The colors of [set] (when one is chosen), narrowed to the ones in [inventory] when [onlyOwned].
/// [inventory] must be loaded when [onlyOwned].
AllowedColors allowedColors(Palette palette,
    {required ColorSet? set, required Map<String, InventoryEntry>? inventory, required bool onlyOwned}) {
  var indices = set?.indicesIn(palette);
  if (indices != null && indices.isEmpty) return (indices: indices, problem: '这个色库里还没有颜色，先去「我的豆子」添加');
  if (!onlyOwned) return (indices: indices, problem: null);
  bool owned(int i) => inventory![palette.colors[i].code]?.owned ?? false;
  final ownedAll = [for (var i = 0; i < palette.colors.length; i++) if (owned(i)) i];
  if (ownedAll.isEmpty) return (indices: const [], problem: nothingOwnedHint);
  indices = indices == null ? ownedAll : [for (final i in indices) if (owned(i)) i];
  return (indices: indices, problem: indices.isEmpty ? '这个色库里的颜色，库存里还一种都没勾选' : null);
}
