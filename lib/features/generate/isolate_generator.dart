import 'dart:async';
import 'dart:isolate';

import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../../core/imaging/compose.dart';
import '../../core/imaging/generation.dart';
import '../../core/imaging/params.dart';
import '../../core/imaging/pipeline.dart';
import '../../core/imaging/raster.dart';

class _Job {
  final int id;

  /// Sent only when the source changes; the worker keeps the last one so the
  /// pipeline's preprocessing cache (keyed on the source object) stays valid.
  final RgbaImage? source;
  final Composition composition;
  final int gridWidth;
  final int gridHeight;
  final Palette palette;
  final ProcessParams params;
  final List<int>? allowedIndices;

  _Job(this.id, this.source, GenerateRequest r)
      : composition = r.composition,
        gridWidth = r.gridWidth,
        gridHeight = r.gridHeight,
        palette = r.palette,
        params = r.params,
        allowedIndices = r.allowedIndices;
}

class _Reply {
  final int id;
  final BeadGrid? grid;
  final String? error;
  final bool argumentError;

  _Reply(this.id, {this.grid, this.error, this.argumentError = false});
}

void _workerMain(SendPort toMain) {
  final inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  final pipeline = Pipeline();
  RgbaImage? source;
  inbox.listen((message) {
    final job = message as _Job;
    source = job.source ?? source;
    try {
      final grid = pipeline.run(PipelineInput(
        source: source!,
        composition: job.composition,
        gridWidth: job.gridWidth,
        gridHeight: job.gridHeight,
        palette: job.palette,
        params: job.params,
        allowedIndices: job.allowedIndices,
      ));
      toMain.send(_Reply(job.id, grid: grid));
    } on ArgumentError catch (e) {
      toMain.send(_Reply(job.id, error: '${e.message}', argumentError: true));
    } catch (e) {
      toMain.send(_Reply(job.id, error: '$e'));
    }
  });
}

/// Runs the pipeline on a long-lived background isolate. Jobs are processed in
/// order; [dispose] kills the isolate and the next [generate] starts a new one.
class IsolateGridGenerator implements GridGenerator {
  Future<_Worker>? _worker;

  Future<_Worker> _ensure() => _worker ??= _Worker.spawn();

  @override
  Future<BeadGrid> generate(GenerateRequest r) async => (await _ensure()).run(r);

  @override
  Future<void> dispose() async {
    final w = _worker;
    _worker = null;
    if (w != null) (await w).close();
  }
}

class _Worker {
  final Isolate isolate;
  final ReceivePort inbox;
  final SendPort toWorker;
  final Map<int, Completer<BeadGrid>> _waiting;
  RgbaImage? _sentSource;
  int _seq = 0;

  _Worker._(this.isolate, this.inbox, this.toWorker, this._waiting);

  static Future<_Worker> spawn() async {
    final inbox = ReceivePort();
    final waiting = <int, Completer<BeadGrid>>{};
    final port = Completer<SendPort>();
    inbox.listen((m) {
      if (m is SendPort) {
        port.complete(m);
      } else if (m is _Reply) {
        final c = waiting.remove(m.id);
        if (c == null) return;
        if (m.grid != null) {
          c.complete(m.grid);
        } else if (m.argumentError) {
          c.completeError(ArgumentError(m.error));
        } else {
          c.completeError(StateError(m.error ?? 'generation failed'));
        }
      }
    });
    final isolate = await Isolate.spawn(_workerMain, inbox.sendPort);
    return _Worker._(isolate, inbox, await port.future, waiting);
  }

  Future<BeadGrid> run(GenerateRequest r) {
    final id = ++_seq;
    final c = Completer<BeadGrid>();
    _waiting[id] = c;
    final newSource = !identical(r.source, _sentSource);
    _sentSource = r.source;
    toWorker.send(_Job(id, newSource ? r.source : null, r));
    return c.future;
  }

  void close() {
    isolate.kill(priority: Isolate.immediate);
    inbox.close();
    for (final c in _waiting.values) {
      c.completeError(StateError('generator disposed'));
    }
    _waiting.clear();
  }
}
