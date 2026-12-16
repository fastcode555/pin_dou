import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/raster.dart';
import 'package:pin_dou/platform/subject_segmenter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = ChannelSubjectSegmenter.channel;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  RgbaImage image(int w, int h) => RgbaImage(w, h, Uint8List.fromList(List.generate(w * h * 4, (i) => i % 251)));

  test('sends the pixels with their size', () async {
    MethodCall? sent;
    messenger.setMockMethodCallHandler(channel, (call) async {
      sent = call;
      return null;
    });
    final img = image(4, 3);
    await ChannelSubjectSegmenter().foregroundMask(img);
    expect(sent!.method, 'mask');
    final args = sent!.arguments as Map;
    expect((args['width'], args['height']), (4, 3));
    expect(args['rgba'], img.pixels);
  });

  test('the mask comes back at the image size', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => {'width': 2, 'height': 2, 'mask': Uint8List.fromList([0, 255, 0, 255])},
    );
    final mask = (await ChannelSubjectSegmenter().foregroundMask(image(4, 4)))!;
    expect(mask.length, 16);
    for (var y = 0; y < 4; y++) {
      expect(mask[y * 4], lessThan(128), reason: 'left, row $y');
      expect(mask[y * 4 + 3], greaterThanOrEqualTo(128), reason: 'right, row $y');
    }
  });

  test('no subject gives null', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => null);
    expect(await ChannelSubjectSegmenter().foregroundMask(image(2, 2)), isNull);
  });

  test('a platform side that answers yes is available', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => call.method == 'available');
    expect(await ChannelSubjectSegmenter().available(), isTrue);
  });

  test('a missing platform side means unavailable', () async {
    expect(await ChannelSubjectSegmenter().available(), isFalse);
  });

  test('a platform error makes it unavailable', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => throw PlatformException(code: 'no_model'));
    expect(await ChannelSubjectSegmenter().available(), isFalse);
  });

  test('a failure while segmenting reaches the caller', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => throw PlatformException(code: 'segment_failed'));
    expect(ChannelSubjectSegmenter().foregroundMask(image(2, 2)), throwsA(isA<PlatformException>()));
  });
}
