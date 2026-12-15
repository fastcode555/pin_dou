import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/generation.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/core/imaging/raster.dart';

import '../../helpers/images.dart';

final _palette = Palette('t', 'T', 2.6, [PaletteColor('A1', 'a', 0xFF000000)]);
final _source = solidImage(4, 4, 0xFF000000);

GenerateRequest req({int colorCount = 10, RgbaImage? source}) => GenerateRequest(
      source: source ?? _source,
      composition: const Composition(),
      gridWidth: 4,
      gridHeight: 4,
      palette: _palette,
      params: ProcessParams.forPreset(Preset.cartoon).copyWith(colorCount: colorCount),
    );

class _FakeGenerator implements GridGenerator {
  final calls = <GenerateRequest>[];
  final pending = <Completer<BeadGrid>>[];
  bool disposed = false;

  @override
  Future<BeadGrid> generate(GenerateRequest r) {
    calls.add(r);
    final c = Completer<BeadGrid>();
    pending.add(c);
    return c.future;
  }

  @override
  Future<void> dispose() async => disposed = true;
}

BeadGrid gridFor(GenerateRequest r) => BeadGrid(r.gridWidth, r.gridHeight, 't');

void main() {
  test('debounces 150ms and only runs the last request', () {
    fakeAsync((f) {
      final gen = _FakeGenerator();
      final s = GenerationScheduler(gen);
      s.request(req(colorCount: 10));
      f.elapse(const Duration(milliseconds: 100));
      s.request(req(colorCount: 12));
      f.elapse(const Duration(milliseconds: 149));
      expect(gen.calls, isEmpty);
      expect(s.current.busy, isTrue);
      f.elapse(const Duration(milliseconds: 1));
      expect(gen.calls.map((r) => r.params.colorCount), [12]);
    });
  });

  test('while busy keeps only the newest pending request', () {
    fakeAsync((f) {
      final gen = _FakeGenerator();
      final s = GenerationScheduler(gen);
      final a = req(colorCount: 1), b = req(colorCount: 2), c = req(colorCount: 3);
      s.request(a);
      f.elapse(const Duration(milliseconds: 150));
      s.request(b);
      f.elapse(const Duration(milliseconds: 150));
      s.request(c);
      f.elapse(const Duration(milliseconds: 150));
      expect(gen.calls, [a]);
      gen.pending[0].complete(gridFor(a));
      f.flushMicrotasks();
      expect(gen.calls, [a, c]);
      gen.pending[1].complete(gridFor(c));
      f.flushMicrotasks();
      expect(s.current.busy, isFalse);
      expect(s.current.gridRequest, c);
    });
  });

  test('drops stale results', () {
    fakeAsync((f) {
      final gen = _FakeGenerator();
      final s = GenerationScheduler(gen);
      final a = req(colorCount: 1), b = req(colorCount: 2);
      s.request(a);
      f.elapse(const Duration(milliseconds: 150));
      s.request(b);
      f.elapse(const Duration(milliseconds: 150));
      final gridA = gridFor(a);
      gen.pending[0].complete(gridA);
      f.flushMicrotasks();
      expect(s.current.grid, isNull);
      final gridB = gridFor(b);
      gen.pending[1].complete(gridB);
      f.flushMicrotasks();
      expect(s.current.grid, same(gridB));
      expect(s.current.gridRequest, b);
    });
  });

  test('error keeps previous grid and reports message', () {
    fakeAsync((f) {
      final gen = _FakeGenerator();
      final s = GenerationScheduler(gen);
      final a = req(colorCount: 1), b = req(colorCount: 2), c = req(colorCount: 3);
      final gridA = gridFor(a);
      s.request(a);
      f.elapse(const Duration(milliseconds: 150));
      gen.pending[0].complete(gridA);
      f.flushMicrotasks();
      s.request(b);
      f.elapse(const Duration(milliseconds: 150));
      gen.pending[1].completeError(ArgumentError('库存里没有该色卡的颜色'));
      f.flushMicrotasks();
      expect(s.current.grid, same(gridA));
      expect(s.current.error, '库存里没有该色卡的颜色');
      expect(s.current.busy, isFalse);
      s.request(c);
      f.elapse(const Duration(milliseconds: 150));
      gen.pending[2].complete(gridFor(c));
      f.flushMicrotasks();
      expect(s.current.error, isNull);
    });
  });

  test('dispose ignores late results and leaves the generator to its owner', () {
    fakeAsync((f) {
      final gen = _FakeGenerator();
      final s = GenerationScheduler(gen);
      final a = req();
      s.request(a);
      f.elapse(const Duration(milliseconds: 150));
      final before = s.current;
      s.dispose();
      f.flushMicrotasks();
      gen.pending[0].complete(gridFor(a));
      f.flushMicrotasks();
      // Shared with other pages: only its provider disposes it.
      expect(gen.disposed, isFalse);
      expect(s.current, same(before));
      s.request(req()); // ignored after dispose
      f.elapse(const Duration(milliseconds: 300));
      expect(gen.calls.length, 1);
    });
  });

  test('states stream emits on change', () {
    fakeAsync((f) {
      final gen = _FakeGenerator();
      final s = GenerationScheduler(gen);
      final seen = <GenerationState>[];
      s.states.listen(seen.add);
      final a = req();
      s.request(a);
      f.elapse(const Duration(milliseconds: 150));
      gen.pending[0].complete(gridFor(a));
      f.flushMicrotasks();
      expect(seen.last.grid, isNotNull);
      expect(seen.any((e) => e.busy), isTrue);
    });
  });
}
