import '../grid/bead_grid.dart';
import 'grid_edit.dart';

/// Undo / redo stacks of applied [GridEdit]s, keeping the newest [limit].
class EditHistory {
  final int limit;
  final _undo = <GridEdit>[];
  final _redo = <GridEdit>[];

  /// Serial of the newest edit dropped past [limit]: the grid can no longer
  /// be taken back before it.
  int? _dropped;

  EditHistory({this.limit = 100});

  bool get canUndo => _undo.isNotEmpty;

  bool get canRedo => _redo.isNotEmpty;

  /// Serial of the newest edit in effect; null when none was ever made (or
  /// all were undone). Equal serials mean equal grids, so callers compare it
  /// with the value they saved at to know whether there are unsaved changes.
  int? get topSerial => _undo.isEmpty ? _dropped : _undo.last.serial;

  /// Records [e], already applied to the grid. Empty edits are ignored.
  void push(GridEdit e) {
    if (e.isEmpty) return;
    _undo.add(e);
    if (_undo.length > limit) _dropped = _undo.removeAt(0).serial;
    _redo.clear();
  }

  bool undo(BeadGrid g) {
    if (_undo.isEmpty) return false;
    final e = _undo.removeLast()..revertOn(g);
    _redo.add(e);
    return true;
  }

  bool redo(BeadGrid g) {
    if (_redo.isEmpty) return false;
    final e = _redo.removeLast()..applyTo(g);
    _undo.add(e);
    return true;
  }
}
