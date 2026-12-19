import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../common/adaptive.dart';
import '../common/candy/bead_logo.dart';
import '../common/candy/candy_card.dart';
import '../../res/tailwind_ext.dart';

/// Release builds get the tag's version (`--dart-define=APP_VERSION=1.2.3`); otherwise keep in step
/// with `version:` in pubspec.yaml.
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.1.0');

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: '关于'.text.f18.bold.mk),
        body: ContentWidth(child: column.crossStretch.p16.spacing16.children([
          CandyCard(
            padding: const EdgeInsets.all(20),
            child: row.spacing14.children([
              const BeadLogo(size: 48),
              column.crossStart.spacing4.children([
                '拼豆图纸'.text.ink.f22.bold.mk,
                '版本 $appVersion'.text.inkSub.f14.pixel.mk,
              ]),
            ]),
          ),
          CandyCard(
            padding: const EdgeInsets.all(16),
            child: column.crossStart.spacing8.children([
              '色卡数据'.text.ink.f16.bold.mk,
              '色卡数据来自 HansBug/pindou-color-data（MIT License），Copyright (c) 2026 HansBug。'
                      '屏幕色值仅供参考，请以实物色卡为准。'
                  .text
                  .inkSub
                  .f14
                  .mk,
            ]),
          ),
        ])),
      );
}
