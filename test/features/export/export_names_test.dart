import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/export/export_sink.dart';

void main() {
  test('file names drop characters that break paths', () {
    expect(exportFileName('a/b:c', '图纸', 'pdf'), 'a_b_c-图纸.pdf');
    expect(exportFileName('  ', 'A1', 'png'), '拼豆图纸-A1.png');
    expect(exportFileName(' 小猫*?"<>|\\\n ', '全图', 'png'), '小猫${'_' * 8}-全图.png');
  });
}
