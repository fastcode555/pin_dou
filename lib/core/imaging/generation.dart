import 'dart:async';

import '../color/palette.dart';
import '../grid/bead_grid.dart';
import 'compose.dart';
import 'params.dart';
import 'pipeline.dart';
import 'raster.dart';

/// Everything one pipeline run needs.
class GenerateRequest {
  final RgbaImage source;
  final Composition composition;
  final int gridWidth;
  final int gridHeight;
  final Palette palette;
  final ProcessParams params;
  final List<int>? allowedIndices;

  const GenerateRequest({
    required this.source,
    required this.composition,
    required this.gridWidth,
    required this.gridHeight,
    required this.palette,
    required this.params,
    this.allowedIndices,
  });

  PipelineInput toInput() => PipelineInput(
        source: source,
        composition: composition,
        gridWidth: gridWidth,
        gridHeight: gridHeight,
        palette: palette,
        params: params,
        allowedIndices: allowedIndices,
      );
}

abstract class GridGenerator {
  Future<BeadGrid> generate(GenerateRequest r);

  /// Releases resources. A generator may be used again after dispose.
  Future<void> dispose();
}

/// Runs the pipeline on the calling isolate (tests, tiny grids).
class DirectGridGenerator implements GridGenerator {
  final Pipeline _pipeline = Pipeline();

  @override
  Future<BeadGrid> generate(GenerateRequest r) async => _pipeline.run(r.toInput());

  @override
  Future<void> dispose() async {}
}

class GenerationState {
  /// Result of the newest request that finished; older results are never shown.
  final BeadGrid? grid;

  /// The request [grid] was made from.
  final GenerateRequest? gridRequest;

  /// A request is waiting, debouncing or running.
  final bool busy;

  /// Message of the newest request's failure, if it failed.
  final String? error;

  const GenerationState({this.grid, this.gridRequest, this.busy = false, this.error});
}

String _messageOf(Object e) => switch (e) {
      ArgumentError(:final message) => '$message',
      FormatException(:final message) => message,
      StateError(:final message) => message,
      _ => '$e',
    };

/// Debounces requests, runs at most one at a time, keeps only the newest pending
/// request and drops results that are no longer the newest (design §7.2).
class GenerationScheduler {
  final GridGenerator _gen;
  final Duration debounce;
  final _controller = StreamController<GenerationState>.broadcast();

  GenerationState _state = const GenerationState();
  GenerateRequest? _latest;
  GenerateRequest? _pending;
  bool _running = false;
  bool _disposed = false;
  Timer? _timer;

  GenerationScheduler(this._gen, {this.debounce = const Duration(milliseconds: 150)});

  GenerationState get current => _state;

  Stream<GenerationState> get states => _controller.stream;

  void request(GenerateRequest r) {
    if (_disposed) return;
    _latest = r;
    _timer?.cancel();
    _timer = Timer(debounce, _fire);
    _emit(busy: true);
  }

  void _fire() {
    _timer = null;
    final r = _latest;
    if (r == null || _disposed) return;
    if (_running) {
      _pending = r;
    } else {
      _start(r);
    }
  }

  void _start(GenerateRequest r) {
    _running = true;
    _gen.generate(r).then((grid) {
      if (_disposed || !identical(r, _latest)) return;
      _state = GenerationState(grid: grid, gridRequest: r, busy: _state.busy);
    }, onError: (Object e) {
      if (_disposed || !identical(r, _latest)) return;
      _state = GenerationState(
          grid: _state.grid, gridRequest: _state.gridRequest, busy: _state.busy, error: _messageOf(e));
    }).whenComplete(() {
      _running = false;
      if (_disposed) return;
      final next = _pending;
      _pending = null;
      if (next != null) _start(next);
      _emit(busy: _timer != null || _running);
    });
  }

  void _emit({required bool busy}) {
    _state = GenerationState(
        grid: _state.grid, gridRequest: _state.gridRequest, busy: busy, error: _state.error);
    _controller.add(_state);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _pending = null;
    // The generator may be shared (one background isolate for every page):
    // its owner disposes it.
    await _controller.close();
  }
}
