import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/common/candy/bead_heart.dart';

void main() {
  Widget host({required bool reduce}) => MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
            child: const Center(child: BeadHeart()),
          ),
        ),
      );

  test('the heart pattern has the spec\'s 13×13 shape', () {
    expect(heartPattern, hasLength(13));
    for (final r in heartPattern) {
      expect(r, hasLength(13));
    }
    expect(heartPattern[2], '...XX...XX...');
    expect(heartPattern[9], '......X......');
    expect(heartPattern.join().split('').where((c) => c == 'X').length, 46);
  });

  testWidgets('BeadHeart pops in, then settles', (t) async {
    await t.pumpWidget(host(reduce: false));
    expect(t.binding.transientCallbackCount, greaterThan(0), reason: 'the pop-in is running');
    await t.pump(const Duration(milliseconds: 750));
    await t.pump();
    expect(t.binding.transientCallbackCount, 0, reason: 'done after 700 ms');
    // Every 4 s it bobs once, then rests again.
    await t.pump(const Duration(seconds: 4));
    await t.pump();
    expect(t.binding.transientCallbackCount, greaterThan(0));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('BeadHeart skips its animation when animations are disabled', (t) async {
    await t.pumpWidget(host(reduce: true));
    await t.pump();
    expect(t.binding.transientCallbackCount, 0);
    await t.pump(const Duration(seconds: 5));
    expect(t.binding.transientCallbackCount, 0, reason: 'no bobbing either');
    await t.pumpWidget(const SizedBox());
  });
}
