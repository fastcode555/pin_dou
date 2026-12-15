# 拼豆 App 阶段 3：新建流程（导入 → 尺寸构图 → 生成 → 保存）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 从相册或相机拿一张照片，裁剪后设定板阵尺寸与构图，在生成页调预设和参数（后台 Isolate、跟手预览、原图/图纸对比），保存成作品；已有作品可以打开继续调参并覆盖保存。

**Architecture:** 新建流程的未保存状态放在一个 Riverpod `DraftNotifier`（内存中，不落库），三个全屏页面（导入、尺寸构图、生成）都读写它。生成由 `GenerationScheduler` 调度：150ms 防抖、同一时间只有一个任务在跑、只保留最新请求、过期结果丢弃；真正的计算在 `IsolateGridGenerator` 的常驻后台 Isolate 里，Isolate 内保留同一个 `Pipeline` 实例，步骤 1–3 的缓存因此跨请求生效。图片解码/编码走 `dart:ui`（原生解码，按目标尺寸缩小），构图几何、网格转像素等纯计算放进 `lib/core/`。

**Tech Stack:** 沿用阶段 2（Flutter 3.27.2 / Dart 3.6.1、flutter_riverpod 2.6.1、go_router 16.1.0、drift 2.28.2、flutter_tailwind 路径依赖）；新增 `image_picker`、`image_cropper`（Task 1 用 `flutter pub add` 解析后写死精确版本）、dev 依赖 `fake_async`。

**Spec:** `docs/superpowers/specs/2026-12-14-pindou-app-design.md`（第 5 节 F1、F3–F5；6.1、6.2「尺寸设定」「构图」「生成图纸」；7.2；10）；路线图 `docs/superpowers/plans/2026-12-14-pindou-roadmap.md`

## Global Constraints

- 阶段 2 计划的 Global Constraints 全部继续有效（flutter_tailwind 链式 API、颜色 getter、`lib/core/**` 不得 import `package:flutter/*`/`dart:ui`/`dart:io`、数据库只存相对路径、色卡 `mard-221`/`mard-291`、板型 52/78/104、钉距 2.0–3.2mm、收缩率 0–10%、简体中文、不依赖 GMS、提交信息末尾 `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`）。
- 板阵上限：横竖各 ≤ 6 块 52 板 / 4 块 78 板 / 3 块 104 板（`BoardType.maxPerSide`，即 ≤ 312 格）。
- 生成：后台 Isolate；参数变动后**防抖 150ms**；只展示最新一次参数的结果；同输入同参数输出完全一致。
- 「取消上一次任务」（设计 7.2）的实现方式：不杀 Isolate（会丢掉步骤 1–3 的缓存），而是同一时间只跑一个任务、排队的请求只留最新一个、过期结果直接丢弃。正在跑的那一次会跑完（104 格 ≤ 1s），但不会显示。
- 构图默认「铺满」（`FitMode.cover`），可切「完整放入」（`FitMode.contain`）；对齐默认居中；缩放 1–8 倍。
- 导入后的源图：长边 ≤ **1600px**（等比缩小，不放大），保存为 `source.png`。
- 预设初始值以 `ProcessParams.forPreset` 为准（设计 7.3）。
- 去背景（F2）属于阶段 6：本阶段流程是 导入 → 尺寸构图 → 生成 → 保存，不放去背景页。编辑器（F6）属于阶段 4：生成页的主按钮是「保存」。
- **阶段 2 踩过的坑**（写测试和 UI 时照做）：
  - 页面测试统一用 `test/helpers/app_harness.dart` 的 `TestEnv`；每次点击前 `Debouncer.instance.resetForTest()`（flutter_tailwind 的 `.click`/`.iconClick` 有全局 500ms 防抖）；需要连续快速点的控件用 `.click(onTap:…, debounce: false)`。
  - 等 drift 流/资源加载：`await t.runAsync(() => Future.delayed(30ms)); await t.pumpAndSettle();` 循环 2–3 次；页面里不要放无限动画（`CircularProgressIndicator` 会让 `pumpAndSettle` 超时），加载中用静态占位或 `LinearProgressIndicator(value: null)` 只在确有任务时显示，测试里用 `pump()` 而非 `pumpAndSettle()` 处理这种情况。
  - flutter_tailwind：`stack` 不支持 `.expanded`（外包 `container.expanded.child(...)`）；`positioned` 用 `.t4.r4` 这类 getter（`.top()`/`.right()` 方法与字段撞名不可用）；`MainAxisSize.min` 是 `.min`；Text builder 没有 `key`（要 key 就包一层 `container.key(...)`）；尺寸、间距 token 以 AI_REFERENCE.md 为准。
  - 测试画面 800×600，长列表底部的项目要先 `scrollUntilVisible` 再点。

## Review Focus

1. **乱序返回与快速拖动**：滑块连续拖动时，旧参数的结果比新参数的结果晚到 → 旧结果不得覆盖新结果，页面最终显示最后一次参数的图纸。→ Task 3 `drops stale results` 测试。
2. **取消选图/取消裁剪、图片解码失败**：用户在相册或裁剪界面点取消 → 留在导入页、不报错；选到无法解码的文件 → 提示「这张图片打不开，换一张试试」。→ Task 5 测试。
3. **只用我有的颜色但库存为空**：打开开关时该色卡一个拥有色都没有 → 提示「库存里还没有这套色卡的颜色，先去「库存」勾选」，开关保持关、页面仍显示上一次结果，不崩溃。→ Task 7 测试。
4. **生成中离开页面 / 未保存就返回**：生成任务还没回来就退出 → 不崩溃、后台 Isolate 被关闭、迟到的结果被忽略；有未保存的新作品时按返回 → 确认「放弃这个新作品？」。→ Task 3 `dispose` 测试、Task 7 测试。
5. **按宽度设定时的极端输入**：宽度 0、负数、非数字 → 提示「请输入大于 0 的宽度」；宽度大到超过板阵上限 → 横竖块数截到上限并提示「已达上限 N×M 块」。→ Task 6 测试。

---

## File Structure

| 文件 | 职责 |
|---|---|
| `lib/core/imaging/compose.dart`（改） | 新增构图几何：`composeRect`、`panComposition`、`zoomComposition`、`estimateBeadCount` |
| `lib/core/grid/grid_raster.dart` | `gridToRaster`：BeadGrid → RGBA（每格 n×n 像素，空格透明） |
| `lib/core/imaging/generation.dart` | `GenerateRequest`、`GridGenerator` 接口、`DirectGridGenerator`、`GenerationScheduler` |
| `lib/features/generate/isolate_generator.dart` | `IsolateGridGenerator`（常驻 Isolate，含 Pipeline 缓存） |
| `lib/features/common/image_codec.dart` | `decodeForProcessing`、`encodePng`、`rgbaToUiImage`（`dart:ui`） |
| `lib/features/create/draft.dart` | `Draft` 数据类 + `DraftNotifier` + `draftProvider` |
| `lib/data/project_store.dart`（改） | `loadForEditing`、`update` |
| `lib/features/import/image_importer.dart` | `ImageImporter` 接口 + `PickerImageImporter`（image_picker + image_cropper） |
| `lib/features/import/import_page.dart` | F1 导入页 |
| `lib/features/generate/size_page.dart`、`composition_preview.dart` | F3 尺寸设定 + 构图预览（拖动/缩放） |
| `lib/features/generate/generate_page.dart`、`compare_view.dart`、`param_panel.dart` | F4/F5 生成页、对比视图、参数面板 |
| `lib/app/router.dart`（改）、`lib/features/projects/projects_page.dart`（改） | 新路由；「新建」入口；点卡片打开作品 |

---

### Task 1: 依赖、平台配置与图片编解码

**Files:**
- Modify: `pubspec.yaml`、`ios/Runner/Info.plist`、`android/app/src/main/AndroidManifest.xml`、`README.md`
- Create: `lib/features/common/image_codec.dart`、`test/helpers/images.dart`
- Test: `test/features/image_codec_test.dart`

**Interfaces:**
- Produces:
  - `Future<RgbaImage> decodeForProcessing(Uint8List bytes, {int maxSide = 1600})` — 原生解码（`ui.instantiateImageCodec` 带 `targetWidth`/`targetHeight` 按长边缩放，不放大），像素用 `ui.ImageByteFormat.rawStraightRgba`（非预乘 alpha）；无法解码抛 `FormatException('这张图片打不开，换一张试试')`
  - `Future<Uint8List> encodePng(RgbaImage img)` — `ui.decodeImageFromPixels` + `toByteData(format: png)`
  - `Future<ui.Image> rgbaToUiImage(RgbaImage img)` — 供 CustomPainter 绘制
  - 测试辅助 `test/helpers/images.dart`：`RgbaImage solidImage(int w, int h, int argb)`、`RgbaImage quadImage(int w, int h)`（左上红、右上绿、左下蓝、右下白）

- [ ] **Step 1: 加依赖并写死版本**：`flutter pub add image_picker image_cropper` 与 `flutter pub add --dev fake_async`，把解析出的版本改成精确版本号（不带 `^`），`flutter pub get` 通过。
- [ ] **Step 2: 平台配置**：
  - iOS `Info.plist`：`NSPhotoLibraryUsageDescription` = `选择要做成拼豆图纸的图片`，`NSCameraUsageDescription` = `拍一张照片做成拼豆图纸`。
  - Android `AndroidManifest.xml`：按 image_cropper README 注册 `com.yalantis.ucrop.UCropActivity`（`android:theme="@style/Theme.AppCompat.Light.NoActionBar"`）。
  - README「运行」一节补一句：真机首次选图/拍照会请求权限。
- [ ] **Step 3: 写失败测试** `test/features/image_codec_test.dart`（`testWidgets` + `t.runAsync` 包住 `dart:ui` 调用）：

```dart
testWidgets('png round trip keeps pixels and alpha', (t) async {
  final src = quadImage(4, 4)..pixels[3] = 128; // 左上像素半透明
  final out = (await t.runAsync(() async => decodeForProcessing(await encodePng(src))))!;
  expect(out.width, 4); expect(out.height, 4);
  expect(out.pixels, src.pixels); // 非预乘：半透明像素的 RGB 不变
});
testWidgets('downscales long side to 1600, keeps aspect, never upscales', (t) async {
  final big = (await t.runAsync(() async => decodeForProcessing(await encodePng(solidImage(3200, 2400, 0xFF336699)))))!;
  expect((big.width, big.height), (1600, 1200));
  final small = (await t.runAsync(() async => decodeForProcessing(await encodePng(solidImage(300, 500, 0xFF336699)))))!;
  expect((small.width, small.height), (300, 500));
});
testWidgets('undecodable bytes throw FormatException', (t) async {
  await t.runAsync(() async {
    await expectLater(decodeForProcessing(Uint8List.fromList([1, 2, 3])), throwsFormatException);
  });
});
```

- [ ] **Step 4: 运行确认失败** — Run: `flutter test test/features/image_codec_test.dart`，Expected: 编译失败（函数未定义）。
- [ ] **Step 5: 实现** `image_codec.dart` 与 `test/helpers/images.dart`。
- [ ] **Step 6: 运行确认通过** — 同上命令，Expected: `All tests passed!`；`flutter analyze` 无问题。
- [ ] **Step 7: Commit** — `git commit -m "feat(import): image codec and picker dependencies"`

---

### Task 2: 构图几何与网格转像素（纯 Dart）

**Files:**
- Modify: `lib/core/imaging/compose.dart`
- Create: `lib/core/grid/grid_raster.dart`
- Test: `test/core/imaging/compose_geometry_test.dart`、`test/core/grid/grid_raster_test.dart`

**Interfaces:**
- Consumes: `Composition`、`composeScale`、`RgbaImage`、`BeadGrid`、`Palette`（阶段 1）
- Produces:
  - `({double left, double top, double width, double height}) composeRect(int srcW, int srcH, Composition c, int outW, int outH)` — 图片在输出画布上的位置（单位：格），与 `composeToWork` 用同一套原点公式（把私有 `_origin` 用在这里，`composeToWork` 改为调用 `composeRect`，行为不变）
  - `Composition panComposition(Composition c, {required int srcW, required int srcH, required int outW, required int outH, required double dx, required double dy})` — dx/dy 单位为格，正值 = 图片向右/下移动；只在该轴图片大于画布时改变对应 offset，结果 clamp 到 [-1, 1]
  - `Composition zoomComposition(Composition c, double factor)` — `zoom * factor` clamp 到 [1, 8]，offset 不变
  - `int estimateBeadCount(int srcW, int srcH, Composition c, int outW, int outH)` — 格中心落在 `composeRect` 内的格子数
  - `RgbaImage gridToRaster(BeadGrid g, Palette p, {int cellPx = 1})` — 每格 `cellPx×cellPx` 像素，色号格不透明，空格 RGBA 全 0

- [ ] **Step 1: 写失败测试**

```dart
// compose_geometry_test.dart
test('cover centers and crops the long axis', () {
  final r = composeRect(200, 100, const Composition(), 52, 52); // 2:1 图铺满方阵
  expect(r.height, 52); expect(r.width, 104); expect(r.left, -26); expect(r.top, 0);
});
test('contain letterboxes, topLeft align pins to origin', () {
  final r = composeRect(200, 100, const Composition(fit: FitMode.contain), 52, 52);
  expect((r.width, r.height, r.left, r.top), (52, 26, 0, 13));
  final tl = composeRect(200, 100, const Composition(fit: FitMode.contain, align: GridAlign.topLeft), 52, 52);
  expect((tl.left, tl.top), (0, 0));
});
test('pan moves image with the finger and clamps', () {
  const c = Composition();
  final right = panComposition(c, srcW: 200, srcH: 100, outW: 52, outH: 52, dx: 13, dy: 0);
  expect(composeRect(200, 100, right, 52, 52).left, -13);
  expect(right.offsetY, 0); // 纵向没有可移动空间
  final far = panComposition(c, srcW: 200, srcH: 100, outW: 52, outH: 52, dx: 999, dy: 0);
  expect(far.offsetX, -1); expect(composeRect(200, 100, far, 52, 52).left, 0);
});
test('zoom clamps to 1..8', () {
  expect(zoomComposition(const Composition(), 0.5).zoom, 1);
  expect(zoomComposition(const Composition(zoom: 6), 2).zoom, 8);
});
test('estimateBeadCount: cover fills all, contain counts covered cells', () {
  expect(estimateBeadCount(200, 100, const Composition(), 52, 52), 52 * 52);
  expect(estimateBeadCount(200, 100, const Composition(fit: FitMode.contain), 52, 52), 52 * 26);
});

// grid_raster_test.dart
test('cells become cellPx blocks, empty cells transparent', () {
  // 2×1 网格：(0,0)=色卡第 1 色，(1,0)=空；cellPx 2 → 4×2 像素
  // 断言左半 4 个像素 = 第 1 色 RGB + alpha 255，右半 4 个像素全 0
});
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/core`，Expected: 新测试编译失败，旧测试不受影响。
- [ ] **Step 3: 实现** 上述函数。
- [ ] **Step 4: 运行确认通过** — Run: `flutter test test/core`，Expected: 全部通过（阶段 1 的 compose 测试不改、仍全部通过，证明 `composeToWork` 重构后行为不变）；`grep -rn "package:flutter\|dart:ui\|dart:io" lib/core` 无输出。
- [ ] **Step 5: Commit** — `git commit -m "feat(core): composition geometry and grid raster"`

---

### Task 3: 生成调度（防抖、只留最新、后台 Isolate）

**Files:**
- Create: `lib/core/imaging/generation.dart`、`lib/features/generate/isolate_generator.dart`
- Modify: `lib/app/providers.dart`
- Test: `test/core/imaging/generation_test.dart`、`test/features/isolate_generator_test.dart`

**Interfaces:**
- Consumes: `Pipeline`、`PipelineInput`、`RgbaImage`、`Palette`、`ProcessParams`、`Composition`
- Produces:
  - `class GenerateRequest { final RgbaImage source; final Composition composition; final int gridWidth, gridHeight; final Palette palette; final ProcessParams params; final List<int>? ownedIndices; }`（字段与 `PipelineInput` 一一对应；`PipelineInput toInput()`）
  - `abstract class GridGenerator { Future<BeadGrid> generate(GenerateRequest r); Future<void> dispose(); }`
  - `class DirectGridGenerator implements GridGenerator` — 同一 isolate 里持有一个 `Pipeline`，供页面测试使用
  - `class IsolateGridGenerator implements GridGenerator` — 首次 `generate` 时 `Isolate.spawn` 一个常驻 worker，worker 内持有一个 `Pipeline`；同一 `source` 对象只发送一次（worker 端按序号缓存最近一张），`dispose` 关闭 isolate；`Pipeline.run` 抛的 `ArgumentError` 以同样的 message 在主 isolate 的 Future 上抛出
  - `class GenerationScheduler`：
    - 构造 `GenerationScheduler(GridGenerator gen, {Duration debounce = const Duration(milliseconds: 150)})`
    - `void request(GenerateRequest r)` — 重置防抖计时；计时到后若没有任务在跑就立即开跑，否则记为「待跑」（只保留最新一个）
    - `GenerationState get current` 与 `Stream<GenerationState> get states`（broadcast，每次状态变化发一次）；`GenerationState { final BeadGrid? grid; final GenerateRequest? gridRequest; final bool busy; final String? error; }` —— `grid` 只会被**最新请求**的结果更新；旧请求的结果丢弃；出错时 `error` = 异常 message，`grid` 保持上一次（`lib/core` 不能用 Flutter 的 `ValueListenable`，所以用 Stream）
    - `Future<void> dispose()` — 取消计时、调用 `gen.dispose()`；之后到达的结果被忽略、不抛错
  - `final gridGeneratorProvider = Provider<GridGenerator>((ref) { final g = IsolateGridGenerator(); ref.onDispose(g.dispose); return g; })`（测试中 override 为 `DirectGridGenerator`）

- [ ] **Step 1: 写失败测试**（`generation_test.dart` 用 `fake_async`；假生成器 `_FakeGenerator` 每次 `generate` 返回一个由测试手动 complete 的 `Completer`，并记录收到的请求）

```dart
test('debounces 150ms and only runs the last request', () {
  fakeAsync((f) {
    final gen = _FakeGenerator(); final s = GenerationScheduler(gen);
    s.request(req(colorCount: 10)); f.elapse(const Duration(milliseconds: 100));
    s.request(req(colorCount: 12)); f.elapse(const Duration(milliseconds: 149));
    expect(gen.calls, isEmpty);
    f.elapse(const Duration(milliseconds: 1));
    expect(gen.calls.map((r) => r.params.colorCount), [12]);
  });
});
test('while busy keeps only the newest pending request', () {
  // 跑 A；busy 期间先后 request B、C；A 完成后只跑 C（gen.calls == [A, C]）；state.busy 在 C 完成后为 false
});
test('drops stale results', () {
  // 跑 A；request B（待跑）；A 完成 → state.grid 不更新为 A 的结果（A 已过期）；B 完成 → state.grid == B 的结果、gridRequest == B
});
test('error keeps previous grid and reports message', () {
  // A 成功；B 的 Future 以 ArgumentError('库存里没有该色卡的颜色') 失败 → state.grid 仍是 A 的结果，state.error == '库存里没有该色卡的颜色'；之后 C 成功 → error 清空
});
test('dispose ignores late results and disposes generator', () {
  // 跑 A；dispose()；A 完成 → 不抛错，gen.disposed == true，state 不再变化
});

// isolate_generator_test.dart（普通 test，真 isolate）
test('isolate result equals direct pipeline result', () async {
  // 同一请求（quadImage(64,64)、52×52、mard-221 由 PaletteRepository(rootBundle) 加载、forPreset(portrait)）
  // IsolateGridGenerator 与 DirectGridGenerator 输出的 cells 完全相等；第二次只改 colorCount 也相等
});
test('pipeline errors surface with the same message', () async {
  // params.onlyOwned = true、ownedIndices = [] → throwsA(isA<ArgumentError>().having((e) => e.message, 'message', '库存里没有该色卡的颜色'))
});
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/core/imaging/generation_test.dart test/features/isolate_generator_test.dart`，Expected: 编译失败。
- [ ] **Step 3: 实现** `generation.dart`（纯 Dart）、`isolate_generator.dart`、provider。测试里的断言读 `s.current`。
- [ ] **Step 4: 运行确认通过** — 同上命令，Expected: `All tests passed!`。
- [ ] **Step 5: Commit** — `git commit -m "feat(generate): debounced generation scheduler with background isolate"`

---

### Task 4: 草稿状态与作品读写

**Files:**
- Create: `lib/features/create/draft.dart`
- Modify: `lib/data/project_store.dart`、`lib/app/providers.dart`
- Test: `test/data/project_store_test.dart`（追加）、`test/features/draft_test.dart`

**Interfaces:**
- Consumes: `ProjectSetup`、`ProjectStore`、`AppSettings`、`ProcessParams.forPreset`、`layoutForWidth`、`BoardLayout`
- Produces:
  - `ProjectStore.loadForEditing(int id) → Future<({String name, ProjectSetup setup, Uint8List sourcePng})>`
  - `ProjectStore.update(int id, {required ProjectSetup setup, required BeadGrid grid, required Uint8List thumbnailPng}) → Future<void>` — 覆盖 `grid.bin`、`thumb.png`、参数/构图/板阵/色卡列，`updatedAt` 刷新，`progressJson` 重置为 `'{}'`（图纸变了，进度作废，设计 8.1），`hasManualEdits` 置 false；源图不动
  - `class Draft { final int? projectId; final String? name; final RgbaImage source; final Uint8List sourcePng; final String paletteId; final BoardType board; final int cols, rows; final Composition composition; final ProcessParams params; final bool dirty; }` + `copyWith`
  - `class DraftNotifier extends Notifier<Draft?>`，`draftProvider = NotifierProvider<DraftNotifier, Draft?>(...)`：
    - `void start({required RgbaImage source, required Uint8List sourcePng})` — 新草稿：色卡/板型取设置默认值；初始块数按图片宽高比 r = w/h：r ≥ 1.5 → 2×1，r ≤ 1/1.5 → 1×2，否则 1×1；构图 `const Composition()`；参数 `ProcessParams.forPreset(Preset.portrait)`；`dirty = true`
    - `Future<void> open(int projectId)` — 用 `loadForEditing` + `decodeForProcessing` 填充；`dirty = false`
    - `void setBoard(BoardType b)`（块数超上限时截到 `maxPerSide`）、`void setBlocks(int cols, int rows)`（1..maxPerSide）、`void setComposition(Composition c)`、`void setParams(ProcessParams p)`、`void setPalette(String id)` — 都置 `dirty = true`
    - `Future<int> save({required BeadGrid grid, required Palette palette, String? name})` — 缩略图 = `encodePng(gridToRaster(grid, palette, cellPx: max(1, 320 ~/ max(grid.width, grid.height))))`；有 `projectId` 走 `update`，否则 `create`（名称为空时默认 `拼豆 yyyy-MM-dd`）；成功后 `dirty = false` 并返回 id
    - `void clear()`

- [ ] **Step 1: 写失败测试**

```dart
// project_store_test.dart 追加
test('loadForEditing returns setup and source bytes', () async {
  // create(...) 后 loadForEditing(id)：name、setup 各字段（含 params/composition）与创建时相等，sourcePng 等于写入的字节
});
test('update overwrites grid and thumbnail, resets progress, keeps source', () async {
  // 先把 progressJson 写成 '{"A1":"x"}'、hasManualEdits 写成 true；update 后 loadGrid == 新 grid、thumb.png == 新字节、
  // progressJson == '{}'、hasManualEdits == false、updatedAt 变大、source.png 不变、watchAll 里该项排第一
});

// draft_test.dart（ProviderContainer + TestEnv；dart:ui 调用包在 testWidgets 的 runAsync 里）
test('start uses settings defaults and picks blocks by aspect', () {
  // 设置 defaultBoard = pegs78、defaultPaletteId = mard-291；start(solidImage(300,100)) → board pegs78、palette mard-291、2×1、dirty
  // start(solidImage(100,300)) → 1×2；start(solidImage(100,100)) → 1×1
});
test('setBoard clamps blocks to the new maxPerSide', () {
  // 52 板 6×5 → setBoard(pegs104) → 3×3
});
testWidgets('save creates then updates the same project', (t) async {
  // start → save(grid, palette) 返回 id，watchAll 有 1 项、名称以「拼豆 」开头、dirty false
  // setParams(...) → dirty true → save 再次返回同一 id，watchAll 仍 1 项
});
testWidgets('open restores a saved project', (t) async {
  // 保存后 clear()；open(id) → board/cols/rows/params/composition/palette 与保存时一致、source 尺寸一致、dirty false
});
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/data/project_store_test.dart test/features/draft_test.dart`，Expected: 新测试失败（方法未定义）。
- [ ] **Step 3: 实现**。
- [ ] **Step 4: 运行确认通过** — 同上命令，Expected: `All tests passed!`。
- [ ] **Step 5: Commit** — `git commit -m "feat(create): draft state and project load/update"`

---

### Task 5: 导入页（F1）与新建入口

**Files:**
- Create: `lib/features/import/image_importer.dart`、`lib/features/import/import_page.dart`
- Modify: `lib/app/router.dart`、`lib/features/projects/projects_page.dart`、`lib/app/providers.dart`、`test/helpers/app_harness.dart`
- Test: `test/features/import_page_test.dart`

**Interfaces:**
- Consumes: `decodeForProcessing`、`encodePng`、`DraftNotifier.start`
- Produces:
  - `enum ImportSource { gallery, camera }`
  - `abstract class ImageImporter { Future<Uint8List?> pickAndCrop(ImportSource source); }` — 返回裁剪后的图片字节；用户在任一环节取消返回 null
  - `PickerImageImporter`：`ImagePicker().pickImage(source: …)` → `ImageCropper().cropImage(sourcePath: …)`（自由比例，开启旋转；标题「裁剪」）→ 读文件字节
  - `final imageImporterProvider = Provider<ImageImporter>((_) => PickerImageImporter())`；`TestEnv` 增加可选参数 `ImageImporter? importer` 并加入 overrides，同时 override `gridGeneratorProvider` 为 `DirectGridGenerator()`
  - 路由（顶层，不在 Tab 壳内，全屏）：`/create/import`、`/create/size`、`/create/generate`、`/project/:id`（Task 8）
  - 作品页：右下 FAB「新建」（`Key('new-project')`）；空状态下方加按钮「从一张图片开始」，都跳 `/create/import`

- [ ] **Step 1: 写失败测试**（`_FakeImporter` 按队列返回预设结果：真 PNG 字节 / null / 坏字节）

```dart
testWidgets('new project button opens import page', (t) async {
  // 作品页点 Key('new-project') → 出现「从相册选择」「拍照」
});
testWidgets('picking an image starts a draft and goes to size page', (t) async {
  // importer 返回 encodePng(solidImage(400, 300, 0xFF3366CC))（在 runAsync 中准备）→ 点「从相册选择」→
  // 到达尺寸页（find.text('尺寸与构图')），container.read(draftProvider)!.source.width == 400
});
testWidgets('cancel stays on import page silently', (t) async {
  // importer 返回 null → 点「拍照」→ 仍在导入页，无 SnackBar、无对话框
});
testWidgets('undecodable image shows a message', (t) async {
  // importer 返回 [1,2,3] → 出现 SnackBar「这张图片打不开，换一张试试」，仍在导入页
});
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/features/import_page_test.dart`，Expected: 失败。
- [ ] **Step 3: 实现** 导入页（标题「新建作品」；两张大卡片「从相册选择」「拍照」+ 一行说明「先粗裁掉不要的部分，精确构图在下一步」；解码中显示「正在读取图片…」并禁用按钮）、importer、路由、作品页入口。尺寸页此时可先建成只有标题「尺寸与构图」的骨架，Task 6 填充。
- [ ] **Step 4: 运行确认通过** — Run: `flutter test test/features/import_page_test.dart test/features/projects_page_test.dart`，Expected: 全部通过。
- [ ] **Step 5: Commit** — `git commit -m "feat(import): import page with pick and crop"`

---

### Task 6: 尺寸设定与构图页（F3）

**Files:**
- Create/Modify: `lib/features/generate/size_page.dart`、`lib/features/generate/composition_preview.dart`
- Test: `test/features/size_page_test.dart`

**Interfaces:**
- Consumes: `draftProvider`、`settingsProvider`（钉距、收缩率）、`layoutForWidth`、`finishedSizeCm`、`composeRect`、`panComposition`、`zoomComposition`、`estimateBeadCount`、`rgbaToUiImage`
- Produces（`SizePage`，标题「尺寸与构图」）：
  - 板型 `SegmentedButton`：52 钉 / 78 钉 / 104 钉
  - 方式 `SegmentedButton`：按板数 / 按宽度
    - 按板数：「横」「竖」两个步进器（`Key('cols-minus')`/`Key('cols-plus')`/`Key('rows-minus')`/`Key('rows-plus')`），范围 1..`maxPerSide`，到边界时按钮禁用
    - 按宽度：输入框（`Key('width-input')`，单位 cm）+「应用」；用 `layoutForWidth(widthCm, type, imageAspect: source.width / source.height, pitchMm, shrinkPct)`，结果超上限时截到 `maxPerSide` 并显示「已达上限 N×M 块」；非法输入显示「请输入大于 0 的宽度」
  - 统计区：`'$gridW × $gridH 格'`、`'成品约 ${w} × ${h} cm（含收缩）'`（一位小数）、`'预计 ~${n} 颗'`（`estimateBeadCount`，千分位格式如 `10,816`）；网格长边 < 104 时显示「照片建议 ≥ 104 格」
  - 构图：`SegmentedButton` 铺满 / 完整放入；「完整放入」时额外显示对齐 居中 / 左上；预览区 `CompositionPreview`（`Key('composition-preview')`）：按板阵比例的框，`CustomPainter` 画图片（`composeRect` 定位）+ 每块板的分界线（粗）+ 编号（A1、A2…）；单指拖动 → `panComposition`（像素换算成格），双指缩放 → `zoomComposition`
  - 底部「下一步」→ `/create/generate`
- `String formatThousands(int n)` 加到 `lib/features/common/format.dart`

- [ ] **Step 1: 写失败测试**（通过 `draftProvider` 直接 `start` 一张 `solidImage(400, 300, …)` 后 `go('/create/size')`；设置为默认钉距 2.6、收缩 2.5）

```dart
test('formatThousands', () { expect(formatThousands(10816), '10,816'); expect(formatThousands(999), '999'); });
testWidgets('shows grid size, finished size and bead estimate', (t) async {
  // 400×300 图 → 默认 1×1、52 板 → '52 × 52 格'、'成品约 13.2 × 13.2 cm（含收缩）'、'预计 ~2,704 颗'、'照片建议 ≥ 104 格'
});
testWidgets('steppers change blocks and stop at the limit', (t) async {
  // 点 cols-plus 1 次 → '104 × 52 格'；切 104 钉后连点 cols-plus → 横最多 3，按钮禁用，'312 × 104 格'
});
testWidgets('width mode computes blocks and clamps', (t) async {
  // 切「按宽度」→ 输入 '30' → 应用 → layoutForWidth(30cm, pegs52, aspect 4/3, 2.6mm, 2.5%)：每块 131.82mm → 横 ceil(2.28)=3、竖 ceil(3/1.333)=3 → '156 × 156 格'
  // 输入 '500' → 应用 → 计算得 38×29，截到上限 → 显示「已达上限 6×6 块」与 '312 × 312 格'
  // 输入 '0'、'-2'、'abc' → 各显示「请输入大于 0 的宽度」，格数不变
});
testWidgets('contain mode lowers the estimate and shows align options', (t) async {
  // 切「完整放入」→ 出现「居中」「左上」；预计颗数 = estimateBeadCount(400,300,contain,52,52) 的千分位文本
});
testWidgets('dragging the preview pans the composition', (t) async {
  // 2:1 图（solidImage(400,200)）铺满 1×1：t.drag(find.byKey(Key('composition-preview')), Offset(-40, 0)) →
  // draft.composition.offsetX > 0（向左拖 = 图片左移 = 看右边）；offsetY == 0
});
testWidgets('next goes to generate page', (t) async { /* 点「下一步」→ find.text('生成图纸') */ });
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/features/size_page_test.dart test/features/format_test.dart`，Expected: 失败。
- [ ] **Step 3: 实现**。宽度模式中 `layoutForWidth` 用的是同一块板的钉距和收缩率（来自设置）。
- [ ] **Step 4: 运行确认通过** — 同上命令，Expected: 全部通过。
- [ ] **Step 5: Commit** — `git commit -m "feat(generate): size and composition page"`

---

### Task 7: 生成页（F4/F5）与保存

**Files:**
- Create: `lib/features/generate/generate_page.dart`、`lib/features/generate/compare_view.dart`、`lib/features/generate/param_panel.dart`
- Test: `test/features/generate_page_test.dart`

**Interfaces:**
- Consumes: `draftProvider`、`gridGeneratorProvider`、`GenerationScheduler`、`paletteProvider`、`inventoryRepositoryProvider.ownedCodes`、`gridToRaster`、`rgbaToUiImage`、`composeRect`、`PaletteSwitcher`
- Produces（`GeneratePage`，标题「生成图纸」）：
  - 页面持有一个 `GenerationScheduler`（`initState` 创建，`dispose` 时 `dispose()`）；草稿的色卡/板阵/构图/参数任何变化 → `scheduler.request(...)`；`ownedIndices` 由该色卡的 `ownedCodes` 映射为色卡下标
  - 对比视图 `CompareView`（`Key('compare-view')`）：按网格比例的框，左侧画构图后的原图、右侧画图纸（`gridToRaster(cellPx: 1)` → `ui.Image`，`FilterQuality.none` 放大），中间竖线可左右拖动（`Key('compare-handle')`，默认在中间）；生成中在框顶显示细进度条
  - 结果说明：`'用了 ${colors} 种颜色 · 共 ${formatThousands(beads)} 颗'`（来自 `grid.usedIndices.length`、`grid.filledCount`）
  - 参数面板 `ParamPanel`：
    - 预设 `ChoiceChip`：卡通 / 人像 / 宠物 / 风景（选中即 `ProcessParams.forPreset`，保留 `onlyOwned`）
    - 滑块：颜色数 2–40（显示整数）；对比度、饱和度、亮度 −50..50；平滑 `SegmentedButton` 关 / 弱 / 中 / 强
    - 开关：轮廓；孤豆清理（开 = `orphanThreshold` 2，关 = 1；抖动开启时禁用并显示「抖动时不做孤豆清理」）；抖动；只用我有的颜色
    - 色卡：`PaletteSwitcher`
    - 「只用我有的颜色」打开时该色卡拥有数为 0 → 不改参数，SnackBar「库存里还没有这套色卡的颜色，先去「库存」勾选」
  - 顶部操作：返回；「尺寸」按钮回 `/create/size`；主按钮「保存」：仅当 `state.grid != null && !state.busy && state.gridRequest` 与当前草稿参数一致时可点；新作品弹「作品名称」对话框（默认 `拼豆 yyyy-MM-dd`，校验同重命名）；已有作品直接覆盖保存；保存成功 → `draft.clear()`，`go('/projects')`，SnackBar「已保存」
  - 返回拦截（`PopScope`）：`draft.dirty` 为真时确认「放弃这个新作品？」（已有作品文案「放弃这次修改？」），按钮「继续编辑」/「放弃」

- [ ] **Step 1: 写失败测试**（`TestEnv` 用 `DirectGridGenerator`；草稿用 `quadImage(64, 64)` 起步；等待生成：`await t.pump(const Duration(milliseconds: 200)); await t.pump();`——防抖计时器走测试的假时间，`DirectGridGenerator` 在微任务里同步算完）

```dart
testWidgets('generates on open and shows stats', (t) async {
  // 进入生成页 → 等待 → find.byKey(Key('compare-view')) 存在，find.textContaining('种颜色') 存在，「保存」可点
});
testWidgets('changing preset regenerates with preset params', (t) async {
  // 点「卡通」→ 等待 → draft.params == ProcessParams.forPreset(Preset.cartoon)；结果文本更新
});
testWidgets('only-owned with empty inventory warns and stays off', (t) async {
  // 点「只用我有的颜色」开关 → SnackBar 文案；draft.params.onlyOwned == false
});
testWidgets('only-owned uses owned colors only', (t) async {
  // 库存 mard-221 拥有 A1、H7 → 打开开关 → 等待 → 结果网格 usedIndices ⊆ {A1, H7 的下标}
});
testWidgets('save new project asks for a name and lands on the list', (t) async {
  // 点「保存」→ 对话框输入「小熊」→ 确定 → 回到作品列表，出现「小熊」卡片，SnackBar「已保存」，draftProvider == null
});
testWidgets('back with unsaved draft asks to discard', (t) async {
  // 按返回（t.pageBack 或 Navigator.maybePop）→「放弃这个新作品？」→「继续编辑」留在本页 → 再返回 →「放弃」→ 离开、draft 清空
});
testWidgets('save is disabled while a newer request is pending', (t) async {
  // 生成完成后拖动颜色数滑块，不等待（只 pump 50ms）→「保存」按钮 onPressed == null
});
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/features/generate_page_test.dart`，Expected: 失败。
- [ ] **Step 3: 实现**。滑块拖动中每次 `onChanged` 都更新草稿（调度器负责防抖）。
- [ ] **Step 4: 运行确认通过** — 同上命令，Expected: `All tests passed!`。
- [ ] **Step 5: Commit** — `git commit -m "feat(generate): generate page with compare view and save"`

---

### Task 8: 打开已有作品继续调参

**Files:**
- Modify: `lib/app/router.dart`、`lib/features/projects/projects_page.dart`、`lib/features/projects/project_card.dart`
- Create: `lib/features/generate/open_project_page.dart`
- Test: `test/features/open_project_test.dart`

**Interfaces:**
- Consumes: `DraftNotifier.open`、`GeneratePage`
- Produces：
  - 作品卡片点击（除「更多」按钮外）→ `go('/project/$id')`
  - `/project/:id` → `OpenProjectPage`：调用 `draft.open(id)`，完成后替换为生成页（`go('/create/generate')`）；读取失败（作品已删、源图丢失）→ 显示「这个作品打不开了」+ 按钮「返回」
  - 生成页对已有作品：标题显示作品名；保存不弹名称框，直接覆盖

- [ ] **Step 1: 写失败测试**

```dart
testWidgets('tapping a card opens it with saved params', (t) async {
  // 用 DraftNotifier 保存一个 104 板 1×1、Preset.pet 的作品后 clear；在列表点该卡片 → 到达生成页、标题为作品名、
  // draft.projectId == id、draft.params.preset == Preset.pet、draft.dirty == false
});
testWidgets('re-save overwrites the same project', (t) async {
  // 打开 → 点「风景」→ 等待 → 保存（无名称对话框）→ 回到列表，仍只有 1 个作品，store.loadForEditing(id).setup.params.preset == Preset.scenery
});
testWidgets('missing source shows an error page', (t) async {
  // 删掉 source.png 后点卡片 → 「这个作品打不开了」→ 点「返回」回到列表
});
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/features/open_project_test.dart`，Expected: 失败。
- [ ] **Step 3: 实现**。
- [ ] **Step 4: 运行确认通过** — Run: `flutter test test/features/open_project_test.dart test/features/projects_page_test.dart`，Expected: 全部通过。
- [ ] **Step 5: 全量验证** — Run: `flutter analyze && flutter test`，Expected: `No issues found!`，全部通过（perf skipped）；`grep -rn "package:flutter\|dart:ui\|dart:io" lib/core` 无输出；`grep -rnE "Container\(|Text\([^)]*style:" lib/features lib/app` 无输出。
- [ ] **Step 6: 性能抽查（手动，真机 release）**：104×104 格从拖动滑块松手到出图 ≤ 1s、312×312 ≤ 3s（中端机）；不达标记入 ledger，留给后续优化，不阻塞本阶段。
- [ ] **Step 7: 真机冒烟（手动）**：iOS、Android 各一台：相册选图 → 裁剪 → 尺寸页拖动/缩放构图 → 生成页拖滑块预览跟手 → 保存 → 列表出现缩略图 → 点开继续调参 → 覆盖保存；拍照路径走一遍；竖拍照片方向正确。
- [ ] **Step 8: Commit** — `git commit -m "feat(projects): open saved project to re-tune parameters"`

---

## 本阶段不做

去背景（阶段 6，导入后直接进尺寸页）；图纸编辑、分板总览、拼豆模式（阶段 4，届时生成页主按钮改为「下一步：编辑」，并在 `hasManualEdits` 为真时重新调参前提示"将覆盖手动修改"）；导出（阶段 5）。草稿只在内存里，App 被杀后未保存的新作品丢失。
