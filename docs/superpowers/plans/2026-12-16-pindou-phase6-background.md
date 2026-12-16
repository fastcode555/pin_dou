# 拼豆 App 第六阶段：去背景（F2）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 新建流程在「导入/裁剪」和「尺寸设定」之间加一个可跳过的去背景页。功能包括：iOS 17+ 用系统 Vision 自动抠主体，Android 用 App 内置的 U²-Net-P 模型自动抠主体；任何设备都能用「去纯色背景」、魔棒和橡皮/恢复画笔手动修正。

**Architecture:**
- 遮罩运算是纯 Dart，放在 `lib/core/imaging/background.dart`。遮罩每像素 1 字节，0 = 去掉，255 = 保留。包括：
  - 猜背景色；
  - 从边缘或点击处做连通填充；
  - 画笔；
  - 双线性缩放。
- 自动抠图走平台通道 `pindou/segmenter`，Dart 端抽象成 `SubjectSegmenter`，测试里换成假实现。
  - iOS：在 `AppDelegate.swift` 里调用 `VNGenerateForegroundInstanceMaskRequest`（iOS 17+）。
  - Android：在 Kotlin 里用 LiteRT 跑 `u2netp.tflite`（Apache-2.0，4.6MB，输入 320×320）。
- 去背景的结果直接写进 `Draft.source` 的 alpha。保存时 `source.png` 带透明通道；第一阶段流水线本来就会把透明格记为空格。不用 `maskFile` 列。

**Tech Stack:** Flutter 3.27.2 / Dart 3.6.1（fvm）、flutter_riverpod 2.6.1、go_router 16.1.0、flutter_tailwind（本地路径依赖）；Android：AGP 8.1.0、Kotlin 1.8.22、`com.google.ai.edge.litert:litert:1.4.2`；iOS：Vision（iOS 17+，部署目标仍是 12.0）。

**Spec:** `docs/superpowers/specs/2026-12-14-pindou-app-design.md`（4「去背景」、5 F2、6.1 主流程、7.1「alpha 遮罩」、11 目录）；路线图 `docs/superpowers/plans/2026-12-14-pindou-roadmap.md` 第 6 阶段。

## Global Constraints

**代码与界面**
- `lib/core/**` 是纯 Dart：不引入 `package:flutter`、`dart:ui`、`dart:io`。
- UI 用 flutter_tailwind 链式 API。Material 控件（IconButton、ChoiceChip、Slider、FilledButton、TextButton、SnackBar）、InteractiveViewer、SafeArea 按项目惯例直接使用。
- 所有界面文案用简体中文。

**去背景（设计文档第 4 节、F2）**
- 去背景这一步可以跳过。
- iOS：系统 Vision `VNGenerateForegroundInstanceMaskRequest`，只在 iOS 17+ 可用；iOS 17 以下只用纯色去除和手动橡皮。
- Android：App 内置轻量主体分割模型，不用 ML Kit / Google Play 服务。要求：许可证允许、模型 ≤ 20MB、能分人像/宠物/物品、中端机单张 ≤ 2s。
  - 选 U²-Net-P TFLite（Apache-2.0，4,575,464 字节，sha256 `558136589a47e97f53944ac3f65ba56f4efb5f6bae8e92b573e7c463d20fdb58`）。
  - 推理库用 LiteRT 1.4.2：纯 Java，minSdk 21，arm64 库按 16KB 页对齐，不依赖 Kotlin stdlib。
- 自动抠图不可用、失败或效果不好时，纯色去除 + 魔棒 + 橡皮/恢复始终可用。

**模型约定（模型说明与 rembg 一致）**
- 签名 `serving_default`；输入 `input.1`，形状 `[1, 320, 320, 3]`，float32 RGB。
- 预处理：
  1. 双线性缩放到 320×320；透明像素先合成到白底上。
  2. 除以缩放后图像三个通道里的最大值。
  3. 按通道做 `(v − mean) / std`，mean = (0.485, 0.456, 0.406)，std = (0.229, 0.224, 0.225)。
- 输出：`1959`，形状 `[1, 320, 320, 1]`；用 min-max 归一化到 0–255 作为遮罩。

**网络与构建**
- pub 走镜像：`PUB_HOSTED_URL=https://pub.flutter-io.cn FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`，之后把 `pubspec.lock` 地址改回 `https://pub.dev`，并 `touch .dart_tool/package_config.json .dart_tool/package_graph.json`。
- 测试和 analyze 都加 `--no-pub`。
- Android 用 `./gradlew assembleDebug --init-script <阿里云 init 脚本>` 构建。
- iOS 用 `GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.version GIT_CONFIG_VALUE_0=HTTP/1.1 pod install`，再 `fvm flutter build ios --no-codesign --debug --no-pub`。

## Review Focus

1. **没有自动抠图的设备。**
   - iOS 16、Vision 报错、Android 模型加载失败时，页面不能卡住或崩溃：自动按钮不可点并说明原因，纯色去除和橡皮照常可用。
   - → Task 2 `a missing platform side means unavailable`；Task 4 `auto is disabled when the device cannot do it`、`a failing segmenter says so`
2. **抠图不能抠穿主体。**
   - 「去纯色背景」只去掉和边缘连通的背景色，被主体包住的同色区域保留，要靠魔棒点掉。
   - 容差 0 时只去完全相同的颜色。
   - → Task 1 `removal does not cross the subject`、`tolerance admits near colors`
3. **全擦光或几乎全擦光。** 保留不到 0.5% 时不能进入下一步，要给出提示。→ Task 4 `everything erased cannot go on`
4. **已有透明背景的图片**（PNG 抠图素材）。
   - 原有的透明部分保持透明，也算背景，参与连通，但不决定背景色。
   - 边缘全透明的贴纸 PNG：「去纯色背景」不能吃掉贴着透明区的白色主体。
   - 自动抠图时透明处按白底送给模型。
   - → Task 1 `a transparent frame is background but does not pick the color`、`transparent pixels carry the fill between background areas`；Task 3 JVM 测试 `transparent pixels are composited on white`
5. **返回再改。**
   - 从尺寸页返回去背景页，之前的修改还在，可以继续改，再点下一步时覆盖草稿。
   - 跳过时草稿里的图片不变。
   - → Task 4 `going back keeps the edits`、`skip keeps the image and goes on to size`

---

### Task 1: 遮罩运算（纯 Dart）

**Files:**
- Create: `lib/core/imaging/background.dart`
- Test: `test/core/imaging/background_test.dart`

**Interfaces:**
- Consumes: `RgbaImage`（`lib/core/imaging/raster.dart`）、`applyAlphaMask`
- Produces:
```dart
/// 全保留的遮罩（每像素 255）。
Uint8List fullMask(int width, int height);
/// 边缘不透明像素（alpha ≥ 128）的主色：每通道 4 位分桶，取像素最多的桶，再取桶里出现最多的精确颜色，0xFFRRGGBB；边缘没有不透明像素时为 null（贴纸 PNG）。
int? guessBackground(RgbaImage img);
/// 容差 0..100 对应的 RGB 欧氏距离上限：tolerance * 4.42。
double toleranceDistance(int tolerance);
/// 一键去纯色背景：从边缘上与 guessBackground 相差在容差内的像素（以及透明像素）出发，四连通填充颜色在容差内的像素，置 0；返回新遮罩，不改 mask。guessBackground 为 null 时只去掉与边缘连通的透明像素，不动不透明像素。
Uint8List removeSolidBackground(RgbaImage img, Uint8List mask, {required int tolerance});
/// 魔棒：从 (x, y) 出发，用该像素的颜色做同样的连通填充。
Uint8List removeRegionAt(RgbaImage img, Uint8List mask, int x, int y, {required int tolerance});
/// 画笔：到折线 points（图像像素坐标）距离 ≤ radius 的像素置 0（erase）或 255。
Uint8List brushMask(Uint8List mask, int width, int height, List<(double, double)> points, double radius, {required bool erase});
/// 双线性缩放（像素中心对齐、边缘夹取）。
Uint8List resizeMask(Uint8List mask, int width, int height, int toWidth, int toHeight);
/// 遮罩值 ≥ 128 的像素占比。
double keptFraction(Uint8List mask);
```
- 规则：原图 alpha < 128 的像素算背景，填充可以经过它们，结果置 0；但它们不决定背景色。
- 画笔坐标是连续的图像坐标：像素 (x, y) 覆盖 [x, x+1) × [y, y+1)，按像素中心到折线的距离判断。

- [ ] **Step 1: Write the failing tests**
```dart
test('guessBackground picks the border color', ...);        // 20×20 白底、中间 8×8 红块 → 0xFFFFFFFF
test('solid background removal keeps the subject', ...);    // 白处 0，红块 255
test('removal does not cross the subject', ...);            // 红块中央 2×2 白洞保留 255
test('tolerance admits near colors', ...);                  // 背景 ±8 噪声：tolerance 5 去掉，0 时只去完全等于背景色的
test('the wand removes only the tapped region', ...);       // 点白洞 → 白洞 0，外圈白底不变
test('a transparent frame is background but does not pick the color', ...);  // 贴纸：guessBackground 为 null，内侧不透明白色保留
test('transparent pixels carry the fill between background areas', ...);
test('the brush erases and restores along a stroke', ...);  // (2.5,10.5)→(17.5,10.5) r=1：(9,10)、(17,11) 擦成 0，(9,12) 仍 255；restore 后回到 255
test('resizeMask is bilinear', ...);                        // [0,255] 2×1 → 4×1 == [0,64,191,255]
test('keptFraction counts kept pixels', ...);
```

- [ ] **Step 2: Run to verify they fail** — `fvm flutter test --no-pub test/core/imaging/background_test.dart` → FAIL
- [ ] **Step 3: Implement**（填充用显式栈和 `Uint8List` visited，不递归）
- [ ] **Step 4: Run to verify they pass**；`grep -rn "package:flutter\|dart:ui\|dart:io" lib/core` 无输出
- [ ] **Step 5: Commit** — `feat(core): background masks: solid-color flood, wand, brush, resize`

---

### Task 2: 主体分割通道与 iOS Vision

**Files:**
- Create: `lib/platform/subject_segmenter.dart`
- Modify: `ios/Runner/AppDelegate.swift`
- Test: `test/platform/subject_segmenter_test.dart`

**Interfaces:**
- Produces:
```dart
abstract class SubjectSegmenter {
  /// 这台设备能不能自动找主体。
  Future<bool> available();
  /// img 尺寸的主体遮罩（0 背景 … 255 主体）；没找到主体时为 null；失败抛异常。
  Future<Uint8List?> foregroundMask(RgbaImage img);
}
/// MethodChannel('pindou/segmenter')：
///   'available' → bool；
///   'mask' 参数 {'width','height','rgba'(Uint8List)} → null 或 {'width','height','mask'(Uint8List, 每像素 1 字节)}。
/// 返回的遮罩用 resizeMask 缩放到原图尺寸。MissingPluginException / PlatformException 时 available() 为 false。
class ChannelSubjectSegmenter implements SubjectSegmenter { ... }
final subjectSegmenterProvider = Provider<SubjectSegmenter>((_) => ChannelSubjectSegmenter());
```
- iOS（Swift，写在 `AppDelegate.swift` 里，免得改 pbxproj）：
  - 用 `registrar(forPlugin: "PindouSegmenter")!.messenger()` 建通道。
  - `available`：`#available(iOS 17.0, *)`。
  - `mask`：
    1. 在后台队列执行；
    2. 用 RGBA 建 `CGImage`（`noneSkipLast`）；
    3. 跑 `VNGenerateForegroundInstanceMaskRequest`；
    4. 没有结果时回 `nil`；
    5. 用 `generateScaledMaskForImage(forInstances: allInstances, from: handler)` 得到 OneComponent32Float，逐行转成 UInt8；
    6. 出错时回 `FlutterError(code: "segment_failed")`；
    7. 在主线程 `result`。

- [ ] **Step 1: Write the failing tests**（用 `TestDefaultBinaryMessenger.setMockMethodCallHandler`）
```dart
test('sends the pixels with their size', ...);
test('the mask comes back at the image size', ...);   // 4×4 图，通道回 2×2 [0,255,0,255] → 左半 < 128、右半 ≥ 128
test('no subject gives null', ...);
test('a missing platform side means unavailable', ...);
test('a platform error makes it unavailable', ...);
```
- [ ] **Step 2: Run to verify they fail**
- [ ] **Step 3: Implement Dart side and Swift side**
- [ ] **Step 4: Run tests; `fvm flutter build ios --no-codesign --debug --no-pub`** → `✓ Built`
- [ ] **Step 5: Commit** — `feat(platform): subject segmenter channel with iOS Vision foreground masks`

---

### Task 3: Android 内置 U²-Net-P

**Files:**
- Create:
  - `android/app/src/main/assets/u2netp.tflite`（从模型目录复制，核对 sha256）
  - `android/app/src/main/assets/u2netp-LICENSE.txt`（Apache-2.0 全文，前面注明出处：U²-Net, Xuebin Qin et al.；TFLite 转换来自 abhimanyu666/u2nettflite）
  - `android/app/src/main/kotlin/com/pindou/pin_dou/SubjectSegmenter.kt`
  - `android/app/src/test/kotlin/com/pindou/pin_dou/U2NetTest.kt`
- Modify:
  - `android/app/build.gradle`：`implementation 'com.google.ai.edge.litert:litert:1.4.2'`，`testImplementation 'junit:junit:4.13.2'`
  - `android/app/src/main/kotlin/com/pindou/pin_dou/MainActivity.kt`：在 `configureFlutterEngine` 里注册通道

**Interfaces:**
- 通道协议同 Task 2。Android 的 `mask` 回 320×320，Dart 端负责缩放。
- Kotlin：
  - `object U2Net { const val SIZE = 320; fun preprocess(rgba: ByteArray, width: Int, height: Int): FloatArray; fun toMask(output: FloatArray): ByteArray }`：纯函数，JVM 可测。
  - `class SubjectSegmenter(context)`：
    - 懒加载 `Interpreter`：asset 读进 direct ByteBuffer，4 线程；
    - 单线程 executor 执行推理；
    - `runSignature(mapOf("input.1" to input), mapOf(out to output), "serving_default")`，其中 out 优先取 `"1959"`，没有时取签名第一个输出；
    - 加载失败时 `available` 为 false。

- [ ] **Step 1: Write the failing JVM tests**
```kotlin
@Test fun `a uniform image normalises to the ImageNet constants`()  // 全 (255,255,255)：每通道 == (1 − mean)/std
@Test fun `the brightest value scales the image`()                   // 全 (100,50,0)：r=1、g=0.5、b=0 再归一化
@Test fun `transparent pixels are composited on white`()            // alpha 0 的黑像素按白色处理
@Test fun `bilinear resize keeps a two-color split`()                // 左黑右白 640×2 → 第 0、159 列黑，第 160、319 列白
@Test fun `output is min-max scaled to bytes`()                     // [−2, 0, 2] → [0, 128, 255]（四舍五入）
@Test fun `a flat output is an empty mask`()                        // 全相等 → 全 0
```
- [ ] **Step 2: Run** `cd android && ./gradlew testDebugUnitTest --init-script <...>` → FAIL
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run JVM tests → pass；`./gradlew assembleDebug --init-script <...>` → BUILD SUCCESSFUL；APK 内含 `assets/u2netp.tflite`**
- [ ] **Step 5: Commit** — `feat(android): bundled U2-Net-P subject segmentation on LiteRT`

---

### Task 4: 去背景页与流程

**Files:**
- Create: `lib/features/import/background_page.dart`
- Modify:
  - `lib/app/router.dart`：加 `/create/background`。
  - `lib/features/import/import_page.dart`：导入完成后 push `/create/background`，不再直接去 `/create/size`。
  - `lib/features/generate/size_page.dart`：`from == 'background'` 时返回不再询问放弃草稿，直接回到去背景页（`canPop` 为 true）。
  - `lib/features/create/draft.dart`：`DraftNotifier.setSource(RgbaImage source, Uint8List png)`，同时标记 dirty。
  - `test/helpers/app_harness.dart`：加 `FakeSubjectSegmenter`（`TestEnv.segmenter`，默认 available、返回 null），并覆盖 `subjectSegmenterProvider`。
  - 现有导入测试里「导入后到尺寸页」的断言改成先到去背景页。
- Test: `test/features/background_page_test.dart`

**UI：**
- `Scaffold` key `page-background`；没有草稿时显示 `NoDraftView`。
- 返回：沿用尺寸页原来的规则。草稿 dirty 时用 `confirmDiscard(isNew: true)` 询问，确认后清空草稿。去背景页现在是导入后的第一页。
- 页面记住进入时的原图和原 PNG（`_original`、`_originalPng`），以及「草稿里现在用的是哪个遮罩」（`_applied`，初始为全保留遮罩）。之后一直在原图上改遮罩，恢复画笔才能找回擦掉的部分。
- AppBar「去背景」。右侧 TextButton「跳过」，key `bg-skip`：用原图继续。如果草稿里已经用了别的遮罩（之前点过下一步又返回），先 `setSource(_original, _originalPng)`；页面上的修改保留。然后 push `/create/size?from=background`。
- 预览区，key `bg-canvas`：
  - 棋盘格底 + 去背景后的图，放在 InteractiveViewer 里（缩放 1–8 倍）。
  - 「移动」模式可以拖动、缩放；其他模式下关闭 InteractiveViewer 的手势，单指在图上操作。
- 工具 ChoiceChip：
  - `tool-move` 移动；
  - `tool-erase` 擦除；
  - `tool-restore` 恢复；
  - `tool-wand` 魔棒（点一下去掉相连的同色区域）。
- 画笔粗细 Slider，key `bg-brush`，8–80 屏幕像素，默认 24；换算到图像像素时除以「适配比例 × 缩放倍数」。
- 容差 Slider，key `bg-tolerance`，0–100，默认 20；作用于下一次去纯色或魔棒操作。
- 操作按钮：
  - `bg-auto`「自动抠图」：不可用时禁用，并显示「这台设备不支持自动抠图，可以用去纯色背景和橡皮」；
  - `bg-solid`「去纯色背景」；
  - `bg-undo`「撤销」：最多 10 步；
  - `bg-reset`「重来」。
- FilledButton「下一步」，key `bg-next`：
  - 保留 < 0.5%：SnackBar「几乎全擦掉了，至少留下一部分」，留在本页；
  - 遮罩就是 `_applied`：直接 push `/create/size?from=background`；
  - 遮罩是全保留（例如撤销回了最初）：`setSource(_original, _originalPng)`；
  - 否则：`applyAlphaMask(_original, mask)` → `encodePng` → `setSource`；
  - 之后 `_applied = mask`，push `/create/size?from=background`。
  - `applyAlphaMask` 是按比例乘，原图本来透明的地方仍然透明。
- 忙时显示进度条，所有按钮不可点。
- 去纯色、魔棒、自动抠图放在 `Isolate.run` 或异步里做，不卡界面。
- 自动抠图：
  - 结果为 null，或保留 < 0.5%：遮罩不变，SnackBar「没找到明显的主体，可以试试去纯色背景」；
  - 抛异常：SnackBar「自动抠图失败，可以用去纯色背景和橡皮」。
- 擦除/恢复：
  - 拖动时实时画出笔迹（擦除用 `BlendMode.clear` 打洞，恢复用原图裁剪绘制）；
  - 松手后调用 `brushMask` 提交，并重建预览图。

- [ ] **Step 1: Write the failing tests**
```dart
testWidgets('import goes to background removal', ...);
testWidgets('skip keeps the image and goes on to size', ...);
testWidgets('solid background removal makes the border transparent', ...);  // 白底红块：下一步后 draft.source (0,0) alpha 0、中心 255；draft.sourcePng 解码后同样（保存后还在）
testWidgets('the wand removes the region that is tapped', ...);             // 白底红块、红块中央白洞：tool-wand 点画布左上角附近 → 外圈白底 alpha 0，白洞仍 255
testWidgets('undo after coming back restores the original image', ...);     // 去纯色 → 下一步 → 返回 → 撤销 → 下一步：(0,0) alpha 255
testWidgets('skipping after going on drops the removal', ...);              // 去纯色 → 下一步 → 返回 → 跳过：(0,0) alpha 255
testWidgets('auto uses the segmenter', ...);                                // 假分割器回左半 0 → 左半 alpha 0
testWidgets('auto is disabled when the device cannot do it', ...);
testWidgets('a failing segmenter says so', ...);
testWidgets('erasing with the brush clears what it covers', ...);           // tool-erase，在中心拖一段 → 中心 alpha 0
testWidgets('undo brings back the previous mask', ...);
testWidgets('an auto result without a subject leaves the mask alone', ...); // 假分割器回全 0 → 提示「没找到明显的主体…」，遮罩不变
testWidgets('everything erased cannot go on', ...);                         // 纯白图：去纯色背景后全空 → 提示，仍在本页
testWidgets('going back keeps the edits', ...);                             // 去纯色 → 下一步 → 返回 → 再下一步，结果仍是去过的
testWidgets('back from size returns here without asking', ...);             // 尺寸页返回：没有放弃对话框，回到本页，草稿还在
testWidgets('leaving asks before dropping the draft', ...);                 // 本页返回 → 放弃对话框 → 确认后草稿为 null
```
- [ ] **Step 2: Run to verify they fail**
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run the whole suite and analyze**
- [ ] **Step 5: Commit** — `feat(import): background removal step with auto subject, solid color, wand and brush`

---

### Task 5: 双端集成验证

**Files:**
- Modify: `pubspec.yaml`（dev_dependencies 加 `integration_test: sdk: flutter`）、`pubspec.lock`
- Create: `integration_test/segmenter_test.dart`

**内容：**
- 用 dart:ui 画一张 320×320 的合成图：上下渐变的绿蓝背景加轻微噪声，中间一个带高光的红色圆。
- 调用 `ChannelSubjectSegmenter`：
  - `available()` 为 true；
  - 遮罩在圆心 ≥ 200，在四个角 ≤ 60；
  - 记录单张耗时。

- [ ] **Step 1: Write the integration test**
- [ ] **Step 2: Android 模拟器（Pixel_9）**
  - 用 gradle 构建测试 APK；
  - 在模拟器上运行 integration test；
  - 期望：通过，并打印耗时。
- [ ] **Step 3: iOS 模拟器（iPhone 16 Pro，iOS 17+）上运行**。期望通过；如果模拟器不支持 Vision 前景实例请求，记录现象，并以真机冒烟为准。
- [ ] **Step 4: 全量测试、analyze、两端构建**
- [ ] **Step 5: Commit** — `test(platform): on-device subject segmentation check for both platforms`
