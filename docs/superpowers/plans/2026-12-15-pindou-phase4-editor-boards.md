# 拼豆 App 阶段 4：作品页（分板总览）、图纸编辑器、拼豆模式 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 保存后的作品有一个作品页（F7 分板总览）：按板阵显示每块板、编号、进度和用量；从这里进编辑器（F6）改图纸，进单板拼豆模式（F8）照着拼并记录进度；同时修掉阶段 3 遗留的 11 个小问题。

**Architecture:**
- 纯 Dart 核心新增两块：
  - `core/editor/`：差分式编辑和撤销/重做历史。
  - `core/boards/progress.dart` 与 `usage.dart`，再加 `regionToRaster`：进度位图、用量对比、单板渲染。
- 数据层：`ProjectStore` 增加 `watchInfo`、`saveEdits`、`saveProgress`。网格和缩略图都先写到新文件名，再在一次行更新里切换过去（原子）。
- 共享的 `PatternViewport`：自绘平移和缩放，单指画或点、双指缩放平移，只画可见区域；底图是 1 格 1 像素的 `ui.Image`。编辑器和拼豆模式都用它。
- 路由：`/projects/:id` 是作品页，下面挂 `edit`、`board/:board`、`usage`，都显示在根导航器上（盖住底部 Tab）。

**Tech Stack:**
- 沿用阶段 3：Flutter 3.27.2 / Dart 3.6.1、flutter_riverpod 2.6.1、go_router 16.1.0、drift 2.28.2、flutter_tailwind 路径依赖。
- 新增 `flutter_localizations`（SDK 自带）。
- 新增 `wakelock_plus`：Task 9 解析后写死精确版本；若与 Flutter 3.27 不兼容，改用 MethodChannel 自己实现常亮。

**Spec:** `docs/superpowers/specs/2026-12-14-pindou-app-design.md`
- 第 5 节 F6–F8，以及 F10 的「作品用量与库存对比」
- 6.1 主流程
- 6.2「分板总览」「拼豆模式」
- 8.1 分板规则、8.3 镜像
- 10 数据模型
- 11 网格渲染

路线图：`docs/superpowers/plans/2026-12-14-pindou-roadmap.md`

## Global Constraints

- **沿用前两阶段的约束。** 阶段 2、阶段 3 计划里的 Global Constraints 和「踩过的坑」全部继续有效：
  - UI 用 flutter_tailwind 链式 API，颜色用 getter；
  - `lib/core/**` 不得 import `package:flutter/*`、`dart:ui`、`dart:io`；
  - 简体中文；
  - 测试里点击前 `Debouncer.instance.resetForTest()`；
  - 页面里不放无限动画；
  - 提交信息末尾 `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`。
- **板与编号。** 板编号是行字母 + 列数字（A1 在左上，行优先），沿用 `boardId` 和 `BoardLayout.boardIds` / `rectOf`。板型 52/78/104 都能被 13 整除，所以「每 13 格粗线」会落在板的分界上。
- **撤销 / 重做：** 至少 50 步，实现取 **100** 步，超出时丢弃最旧的。
- **网格渲染（设计 11）。**
  - 只画可见区域。底图为 1 格 1 像素，用 `FilterQuality.none` 放大。
  - 板与板的分界线始终画。
  - 每格 ≥ **3** px 时画 13 格粗线；≥ **6** px 时画单格细线（受「网格」开关控制）。
  - 每格 ≥ **16** px 时画色号（受「色号」开关控制）。
  - 缩放范围：最小为「整图放进屏幕」比例的 0.5 倍，最大为每格 **48** px（若整图比例更大则取该比例）。
- **进度（设计 8.1、10）。**
  - 存储：每块板一个位图，索引为板内行优先 `y * pegs + x`。存在 `progressJson`，格式 `{"A1": "<base64 位图>"}`；无法解析时当作没有进度。
  - 空格不能标记，也不计入总数。
  - 百分比为 `placed * 100 ~/ total`；一块板没有豆子时显示「空」并算完成。
  - 重新调参、改板型或块数之后保存：进度全部清空，手动编辑标记清除（沿用 `update`）。
  - 编辑器保存：只清掉颜色被改动的格子的标记，并置 `hasManualEdits = true`。
- **重新生成前的提示（设计 8.1、10）。** 从作品页进入「调整参数」或「修改板型/块数」时：
  - 有手动修改或拼豆进度时先确认，文案由 `regenerateWarning` 决定；
  - 两者都没有就直接进入。
- **镜像（设计 8.3）。** 拼豆模式里左右翻转显示，默认关。点击位置要换算回真实格子，色号文字本身不翻转。
- **常亮。** 拼豆模式打开期间屏幕常亮，离开即恢复。
- **依赖与网络。** 新增依赖的 pub get 一律走镜像，之后把锁文件改回 pub.dev。命令序列见阶段 3 Task 1 的裁决：
  ```bash
  PUB_HOSTED_URL=https://pub.flutter-io.cn FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn flutter pub get
  sed -i '' 's#https://pub.flutter-io.cn#https://pub.dev#g' pubspec.lock
  touch .dart_tool/package_config.json .dart_tool/package_graph.json
  ```
  之后 analyze 和 test 都加 `--no-pub`。

## Review Focus

1. **312×312 大图上的油漆桶 / 整色替换。** 整片 97,344 格同色时不能栈溢出（迭代实现），结果完整。→ Task 3 `flood fill covers a 312×312 single-color grid`
2. **撤销 / 重做边界。**
   - 超过 100 步丢最旧的；
   - 撤销后画新的一笔会清空重做；
   - 撤销回到保存时的那一步，算作没有未保存修改。

   → Task 3 历史测试，Task 8 `undo back to the saved state is not a change`
3. **编辑与进度的一致性。** 编辑器改了已标记格子的颜色，只清这些格子的标记，其他格、其他板的进度保留；重新调参保存则全清。→ Task 5 `saveEdits clears marks only on changed cells`，Task 7 `saving a re-tuned project returns to its page with progress cleared`
4. **镜像模式下点格。** 镜像时点屏幕最左一列，标记的是该板最右一列。→ Task 9 `mirror flips where taps land`
5. **作品缺失或损坏。** 作品已被删除、网格文件缺失、块数越界时，作品页 / 编辑器 / 拼豆模式 / 用量页都显示「这个作品打不开了」并能返回，不崩溃。→ Task 7 `a missing project shows the error`、Task 1 `open rejects out-of-range board counts`

---

## File Structure

| 文件 | 职责 |
|---|---|
| `lib/core/editor/grid_edit.dart` | `GridEdit`（差分）、`GridEditBuilder`、`lineCells`、`floodFill`、`replaceColor` |
| `lib/core/editor/edit_history.dart` | `EditHistory`：撤销/重做栈，上限 100 |
| `lib/core/boards/progress.dart` | `BoardProgress` 位图进度 + JSON；`boardTally`/`projectTally`/`percentOf` |
| `lib/core/boards/usage.dart` | `usageRows`：用量行 + 库存对比 |
| `lib/core/grid/grid_raster.dart`（改） | 新增 `regionToRaster`（单板、高亮、已拼淡化、镜像） |
| `lib/data/project_store.dart`（改） | `ProjectInfo`、`watchInfo`、`saveEdits`、`saveProgress`；网格新文件名原子写入 |
| `lib/app/providers.dart`（改） | `ProjectDetail`、`projectDetailProvider` |
| `lib/app/router.dart`（改） | `/projects/:id` 及子路由；根导航器 key |
| `lib/features/common/thumbnail.dart` | `thumbnailPng`（从 `DraftNotifier.save` 抽出） |
| `lib/features/pattern/view_transform.dart` | `ViewTransform`：缩放 + 偏移，fit/平移/以焦点缩放/夹紧 |
| `lib/features/pattern/pattern_viewport.dart` | `PatternViewport`：手势 + 可见区域绘制 |
| `lib/features/project/project_loader.dart` | `ProjectLoader`：加载作品详情和色卡，统一的「正在打开…」「这个作品打不开了」 |
| `lib/features/project/project_page.dart` | F7 作品页：板阵、进度、入口、重新生成提示 |
| `lib/features/project/usage_page.dart` | 用量页（全图/单板 + 库存对比） |
| `lib/features/editor/editor_page.dart` | F6 编辑器 |
| `lib/features/editor/color_picker_sheet.dart` | 选色底部面板 |
| `lib/features/bead/bead_mode_page.dart` | F8 拼豆模式 |
| `lib/features/bead/screen_awake.dart` | `ScreenAwake` 接口 + wakelock 实现 + provider |
| `lib/features/generate/open_project_page.dart` | **删除**（入口改到作品页） |
| `test/helpers/viewport.dart` | `cellCenter`：按 `ViewTransform.fit` 算格子屏幕坐标 |
| `test/helpers/projects.dart` | `seedProject`：用 `ProjectStore` 造作品（可带网格、进度） |

---

### Task 1: 新建流程遗留问题（阶段 3 小问题 1、2、4、5、7、9、10）

**Files:**
- Modify: `lib/core/boards/sizing.dart`
- Modify: `lib/features/generate/size_page.dart`
- Modify: `lib/features/generate/generate_page.dart`
- Modify: `lib/features/projects/projects_page.dart`
- Modify: `lib/features/import/image_importer.dart`
- Modify: `lib/features/common/image_codec.dart`
- Modify: `lib/features/generate/compare_view.dart`
- Modify: `lib/features/create/draft.dart`
- Test: `test/core/boards/sizing_test.dart`
- Test: `test/features/size_page_test.dart`
- Test: `test/features/generate_page_test.dart`
- Test: `test/features/projects_page_test.dart`
- Test: `test/features/image_importer_test.dart`
- Test: `test/features/draft_test.dart`

**Interfaces:**
- Consumes: 阶段 3 现有代码。
- Produces: 行为修正，无新的公共接口。

- [ ] **Step 1: Write the failing tests**

```dart
// sizing_test.dart
test('blocksForWidth clamps widths that overflow to infinity', () {
  final b = blocksForWidth(widthCm: 1e308, type: BoardType.pegs52, imageAspect: 1);
  expect(b.cols, greaterThan(6));
  expect(b.rows, greaterThan(6));
});

// size_page_test.dart
testWidgets('a huge width clamps to the limit', ...);
// 宽度框输入 '1e308'，点「应用」：
//   - 没有异常；
//   - 横竖块数都等于该板型的 maxPerSide；
//   - 显示「已达上限 6×6 块」（52 板，横图）。
testWidgets('switching board in width mode re-applies the width', ...);
// 先按宽度应用到上限，出现「已达上限 6×6 块」；
// 再切到 104 板，提示变成「已达上限 3×3 块」，块数是 3×3。
testWidgets('changing blocks by hand clears the limit note', ...);
// 出现上限提示后，点「横 −」，提示消失。
testWidgets('tapping 下一步 twice opens one generate page', ...);
// 两次 tap 之间不 pump，结束后 find.byType(GeneratePage) 只找到 1 个。

// generate_page_test.dart
testWidgets('only-owned with nothing owned in the switched palette shows guidance', ...);
// mard-221 库存里有 A1，打开「只用我有的颜色」，然后切到 mard-291：
//   - 状态行显示「库存里还没有这套色卡的颜色，先去「库存」勾选」；
//   - 不出现 '库存里没有该色卡的颜色'；
//   - 「保存」不可点。
testWidgets('leaving the last generate page releases the background generator', ...);
// 用 gridGeneratorProvider.overrideWith((ref) { final g = _SpyGenerator(); ref.onDispose(g.dispose); return g; })。
// 从尺寸页进入生成页再返回，spy.disposed 为 true。

// projects_page_test.dart
testWidgets('tapping 新建 twice opens one import page', ...);
// 两次 tap 之间不 pump，结束后 find.byType(ImportPage) 只找到 1 个。

// image_importer_test.dart
test('deletes the picked and cropped files after reading them', ...);
// 假 picker / 假 cropper 返回系统临时目录里真实存在的文件。
// pickAndCrop 返回字节之后，两个文件都已不存在。
test('deletes the picked file when cropping is cancelled', ...);

// draft_test.dart
test('open rejects out-of-range board counts', ...);
// 直接往库里插一行：boardPegs 104、cols 4（超过 3），源图是合法 PNG。
// draft.open(id) 抛 ArgumentError，state 仍为 null。
test('save stores the trimmed name', ...);
// save(name: '  猫  ') 之后 state!.name == '猫'，库里的名称也是 '猫'。
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `perl -e 'alarm 400; exec @ARGV' flutter test --no-pub test/core/boards/sizing_test.dart test/features/size_page_test.dart test/features/generate_page_test.dart test/features/projects_page_test.dart test/features/image_importer_test.dart test/features/draft_test.dart`

Expected: 上面新增的测试 FAIL，其中：
- 1e308 抛 UnsupportedError；
- 提示文字不变；
- 找到 2 个页面；
- 文件仍存在；
- 状态行出现流水线错误文案。

- [ ] **Step 3: Implement the fixes**

- **`blocksForWidth`**：比值先用 `math.min(x, 1e9)` 夹住再 `ceil()`，再夹到 `1 << 30`。
- **尺寸页上限提示：**
  - 记住上一次成功应用的宽度 `_appliedWidthCm`（按块数调整时清为 null）。
  - 换板型时，如果 `_appliedWidthCm != null`，用新板型重新执行 `_applyWidth`；否则清掉 `_limitNote`。
  - 「横 / 竖」步进器改动时清掉 `_limitNote` 和 `_appliedWidthCm`。
- **防连点：** 尺寸页「下一步」、作品列表的 FAB「新建」和「从一张图片开始」，`onPressed` 改为 `() => Debouncer.instance.doubleClickCheck(...)`。
- **生成页只用拥有色：** `onlyOwned` 打开但拥有色为空时，`_sync` 返回 null，不发请求；`_status` 显示引导文案，优先级排在流水线错误之前。
- **导入器临时文件：** 读完字节后，best-effort 删除 `picked.path` 和 `cropped.path`（`try { File(p).deleteSync(); } on FileSystemException {}`）；裁剪取消时删除 `picked.path`。
- **`decodeForProcessing`：** 把 `instantiateCodec` 移进 try，统一抛 `FormatException(_undecodable)`。finally 里释放资源，需要可空的 `codec`。
- **`compare_view.dart`：** 标签的 `TextPainter` 画完立即 `dispose()`。
- **`DraftNotifier`：**
  - `open` 读取后先 `BoardLayout(s.board, cols: s.cols, rows: s.rows)` 校验，越界则抛出；
  - `save` 存入 state 的名称为 `validProjectName(name)`（name 为 null 时保持原名）。
- **测试整理：** `generate_page_test` 的 `openGenerate` 默认路由改为 `'/create/generate?from=size'`。删除 `back with unsaved draft asks to discard`：新草稿从尺寸页进入，返回不询问，那是走不到的状态；可达的情形（重新调参且有改动）由 Task 7 的 `back from a re-tuned project asks only after changes` 覆盖。

- [ ] **Step 4: Run the tests to verify they pass, then the whole suite**

Run: `perl -e 'alarm 500; exec @ARGV' flutter test --no-pub && flutter analyze --no-pub`

Expected: All tests passed（1 个 perf 跳过）；No issues found!

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "fix(create): phase-3 leftovers (width cap, limit note, double taps, temp files, guidance)"
```

---

### Task 2: 中文本地化与竖屏（阶段 3 小问题 3、8）

**Files:**
- Modify: `pubspec.yaml`（`flutter_localizations: sdk: flutter`）
- Modify: `pubspec.lock`
- Modify: `lib/app/app.dart`
- Modify: `lib/main.dart`
- Modify: `lib/features/import/image_importer.dart`
- Modify: `ios/Runner/Info.plist`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Test: `test/app/localization_test.dart`
- Test: `test/features/image_importer_test.dart`

**Interfaces:**
- Consumes: 无。
- Produces: `PinDouApp` 固定使用 `Locale('zh', 'CN')`。

- [ ] **Step 1: Write the failing tests**

```dart
// localization_test.dart
testWidgets('material widgets speak Chinese', (t) async {
  // 打开 app，push 导入页：AppBar 返回按钮的 tooltip 是「返回」。
  expect(find.byTooltip('返回'), findsOneWidget);
});

// image_importer_test.dart
test('cropper screens are titled in Chinese', ...);
// 检查假 cropper 收到的 uiSettings：
//   - IOSUiSettings 的 doneButtonTitle == '完成'、cancelButtonTitle == '取消'、title == '裁剪'；
//   - AndroidUiSettings 的 toolbarTitle == '裁剪'。
```

- [ ] **Step 2: Run them to verify they fail**

Run: `perl -e 'alarm 300; exec @ARGV' flutter test --no-pub test/app/localization_test.dart test/features/image_importer_test.dart`

Expected: FAIL（tooltip 是 'Back'；done/cancel 标题为 null）

- [ ] **Step 3: Implement**

- **`pubspec.yaml`**：加 `flutter_localizations: sdk: flutter`，按 Global Constraints 走镜像 pub get。
- **`MaterialApp.router`**：设置
  - `locale: const Locale('zh', 'CN')`
  - `supportedLocales: const [Locale('zh', 'CN')]`
  - `localizationsDelegates`：Material、Widgets、Cupertino 三个 Global delegate
- **`main()`**：`runApp` 前 `await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])`。
- **`IOSUiSettings`**：补 `doneButtonTitle: '完成', cancelButtonTitle: '取消'`。
- **`Info.plist`**：
  - `CFBundleDevelopmentRegion` 设为 `zh-Hans`；
  - 新增 `CFBundleLocalizations = [zh-Hans]`；
  - iPhone 的 `UISupportedInterfaceOrientations` 只保留 `UIInterfaceOrientationPortrait`（iPad 的保留不动）。
- **Android**：`MainActivity` 的 `<activity>` 加 `android:screenOrientation="portrait"`。

- [ ] **Step 4: Verify**

Run:
```bash
perl -e 'alarm 500; exec @ARGV' flutter test --no-pub && flutter analyze --no-pub
plutil -lint ios/Runner/Info.plist
```

Expected：全部通过；`Info.plist: OK`

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml pubspec.lock lib test ios/Runner/Info.plist android/app/src/main/AndroidManifest.xml
git commit -m "feat(app): Chinese localization and portrait-only layout"
```

---

### Task 3: 编辑核心（差分编辑、历史、填充、整色替换）

**Files:**
- Create: `lib/core/editor/grid_edit.dart`
- Create: `lib/core/editor/edit_history.dart`
- Test: `test/core/editor/grid_edit_test.dart`
- Test: `test/core/editor/edit_history_test.dart`

**Interfaces:**
- Consumes: `BeadGrid`（格值 0 = 空，n = 色卡下标 + 1）
- Produces:
```dart
class GridEdit {
  final int serial;            // 全局递增，空编辑也分配
  final Int32List indices;     // 网格下标 y*width+x
  final Uint16List before, after;
  bool get isEmpty;
  void applyTo(BeadGrid g);
  void revertOn(BeadGrid g);
}
class GridEditBuilder {        // 边记录边改网格
  GridEditBuilder(BeadGrid grid);
  void set(int x, int y, int value);   // 越界忽略；同一格只记第一次的旧值
  Map<int, int> get pending;           // 下标 → 新值
  bool get isEmpty;
  GridEdit build();
  void revert();                       // 恢复本次所有改动
}
List<({int x, int y})> lineCells(int x0, int y0, int x1, int y1);   // Bresenham，含两端
GridEdit floodFill(BeadGrid g, int x, int y, int value);           // 4 连通，迭代，原地改并返回差分
GridEdit replaceColor(BeadGrid g, {required int from, required int to});
class EditHistory {
  EditHistory({int limit = 100});
  bool get canUndo; bool get canRedo;
  int? get topSerial;                  // 当前最新一步的 serial；没有则 null
  void push(GridEdit e);               // e 已应用；空编辑忽略；清空重做栈
  bool undo(BeadGrid g);
  bool redo(BeadGrid g);
}
```

- [ ] **Step 1: Write the failing tests**

```dart
test('builder keeps the first old value and reverts', () {
  final g = BeadGrid(3, 1, 'p');
  final b = GridEditBuilder(g)..set(0, 0, 2)..set(0, 0, 5)..set(9, 9, 1);
  expect(g.at(0, 0), 5);
  final e = b.build();
  expect(e.indices, [0]); expect(e.before, [0]); expect(e.after, [5]);
  e.revertOn(g); expect(g.at(0, 0), 0);
});
test('lineCells walks every cell between two points', () {
  expect(lineCells(0, 0, 3, 1), [(x: 0, y: 0), (x: 1, y: 0), (x: 2, y: 1), (x: 3, y: 1)]);
  expect(lineCells(2, 2, 2, 2), [(x: 2, y: 2)]);
});
test('flood fill stays inside the 4-connected region', ...);
// 3×3 网格，中心和四角为 1，其余为 0。
// floodFill(0, 0, 2) 只改 (0,0)（角上，四邻都是 0）；对角不扩散。
test('flood fill with the same value changes nothing', ...);   // isEmpty
test('flood fill covers a 312×312 single-color grid', ...);    // 97,344 格全部变成新值，不抛异常
test('replace color swaps every cell of one color', ...);      // 其他颜色和空格不变；没有该颜色时 isEmpty

// edit_history_test.dart
test('undo and redo walk the edits', ...);
test('a new edit clears redo', ...);
test('keeps the newest 100 edits', ...);                       // push 120 次：可撤销 100 次，第 101 次返回 false
test('topSerial follows undo and redo', ...);                  // 撤销到底为 null；redo 后回到对应 serial
```

- [ ] **Step 2: Run them to verify they fail**

Run: `flutter test --no-pub test/core/editor/`

Expected: FAIL（文件不存在 / 未定义）

- [ ] **Step 3: Implement**

在两个文件里实现上面的接口：
- 填充用 `Int32List` 当显式栈，加访问位图；
- `serial` 用库级静态计数器；
- `EditHistory` 用两个 `List<GridEdit>`，超过 `limit` 时 `removeAt(0)`。

- [ ] **Step 4: Run them to verify they pass**

Run: `flutter test --no-pub test/core/editor/`

Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/core/editor test/core/editor
git commit -m "feat(core): grid edits with undo history, fill and color replace"
```

---

### Task 4: 进度、用量与单板渲染（纯 Dart）

**Files:**
- Create: `lib/core/boards/progress.dart`
- Create: `lib/core/boards/usage.dart`
- Modify: `lib/core/grid/grid_raster.dart`
- Test: `test/core/boards/progress_test.dart`
- Test: `test/core/boards/usage_test.dart`
- Test: `test/core/grid/grid_raster_test.dart`

**Interfaces:**
- Consumes: `BoardLayout`、`BeadGrid`、`GridRect`、`Palette`
- Produces:
```dart
class BoardProgress {
  BoardProgress(this.layout);
  factory BoardProgress.fromJson(String json, BoardLayout layout); // 坏数据、未知板号、长度不符 → 忽略
  final BoardLayout layout;
  String toJson();                                    // 只写有标记的板
  bool isPlaced(String board, int local);
  void setPlaced(String board, int local, bool placed);
  bool get isEmpty;
  BoardProgress copy();
  void clearGridCells(Iterable<int> gridIndices);     // 网格下标 → 板 + 板内下标
}
typedef Tally = ({int placed, int total});            // 只算非空格
Tally boardTally(BeadGrid g, BoardProgress p, String board);
Tally projectTally(BeadGrid g, BoardProgress p);
int percentOf(Tally t);                               // total == 0 → 100

enum Stock { unknown, missing, owned, short, enough }
typedef StockEntry = ({bool owned, int? count});
class UsageRow { final int index; final PaletteColor color; final int count; final Stock stock; final int shortBy; }
List<UsageRow> usageRows(Map<int, int> counts, Palette p, {Map<String, StockEntry>? stock});
// 按 count 降序，同数按色号升序。stock 为 null → unknown；不拥有 → missing（shortBy = count）；
// 拥有但无数量 → owned；数量 ≥ count → enough；否则 short（shortBy = count − 数量）。

const int dimmedArgb = 0xFFE4E4E4;
RgbaImage regionToRaster(BeadGrid g, Palette p, GridRect r,
    {int? highlight, bool Function(int local)? placed, bool mirrored = false});
// 1 格 1 像素；空格透明；highlight 之外的豆子画成 dimmedArgb；
// placed 的豆子向白色淡化 75%：c = (c + 3*255) ~/ 4；mirrored 时左右翻转。
```

- [ ] **Step 1: Write the failing tests**

```dart
test('marks and counts per board', ...);
// 52 板 2×1，网格全填 1：
//   - setPlaced('A2', 0, true) 后，boardTally(A2) == (placed: 1, total: 2704)，A1 为 0；
//   - projectTally == (placed: 1, total: 5408)。
test('empty cells do not count', ...);
// 把 A2 的格 0 设为空：标记它不计入 placed，total 少 1。
test('progress json round-trips', ...);
test('unreadable progress json gives no progress', ...);
// 'oops'、'{"Z9": "AAAA"}'、长度不符的 base64 都 → isEmpty。
test('clearGridCells clears only the edited cells', ...);
// 网格下标 (y=0, x=52) 对应 A2 板内 0；A1 的标记保留。
test('percentOf floors and treats an empty board as done', () {
  expect(percentOf((placed: 1, total: 3)), 33);
  expect(percentOf((placed: 0, total: 0)), 100);
});

test('usage rows sort by count and compare with stock', ...);
// counts {0: 10, 1: 30, 2: 5}；stock：code0 owned count 8、code1 未拥有、code2 owned 无数量。
// 结果顺序 [1, 0, 2]，分别为 missing(30)、short(2)、owned。

test('region raster crops one board', ...);
test('highlight dims every other color', ...);
test('placed beads fade toward white', ...);
test('mirrored flips columns', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `flutter test --no-pub test/core/boards/ test/core/grid/`

Expected: 新测试 FAIL

- [ ] **Step 3: Implement**

位图用 `Uint8List((pegs*pegs + 7) >> 3)`，bit 次序为 `byte[i >> 3] & (1 << (i & 7))`。JSON 用 `dart:convert` 的 base64。

- [ ] **Step 4: Run them to verify they pass**

Run: `flutter test --no-pub test/core/`

Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/core test/core
git commit -m "feat(core): board progress bitmaps, usage rows and per-board raster"
```

---

### Task 5: 作品数据：详情流、保存编辑与进度、原子写入（阶段 3 小问题 6）

**Files:**
- Modify: `lib/data/project_store.dart`
- Modify: `lib/app/providers.dart`
- Create: `lib/features/common/thumbnail.dart`
- Modify: `lib/features/create/draft.dart`（改用 `thumbnailPng`）
- Test: `test/data/project_store_test.dart`
- Create: `test/helpers/projects.dart`

**Interfaces:**
- Consumes: Task 4 `BoardProgress`
- Produces:
```dart
class ProjectInfo {
  final int id; final String name; final String paletteId; final BoardType board;
  final int cols, rows; final bool hasManualEdits; final BoardProgress progress;
  final DateTime updatedAt;
  BoardLayout get layout;
}
Stream<ProjectInfo?> watchInfo(int id);              // 行被删除 → null；块数越界 → 流报错
Future<void> saveEdits(int id, {required BeadGrid grid, required Uint8List thumbnailPng});
Future<void> saveProgress(int id, BoardProgress progress);   // 只写 progressJson，不改 updatedAt
// update()：签名不变，网格写入新文件。

class ProjectDetail { final ProjectInfo info; final BeadGrid grid; }
final projectDetailProvider = StreamProvider.autoDispose.family<ProjectDetail?, int>(...);
// 只在 updatedAt 变化时重新读网格文件。
Future<Uint8List> thumbnailPng(BeadGrid grid, Palette palette);  // 长边约 320px
Future<int> seedProject(TestEnv env, {BoardType board = BoardType.pegs52, int cols = 1, int rows = 1,
    BeadGrid? grid, BoardProgress? progress, bool sourceIsPng = true});
// 测试辅助：grid 默认全填色卡第 1 色；source 为真实 2×2 PNG。
```

- [ ] **Step 1: Write the failing tests**

```dart
test('saveEdits stores the grid and marks the project as edited', ...);
// 存完后：
//   - loadGrid 得到新网格；
//   - watchInfo 发出 hasManualEdits true；
//   - 缩略图文件名已变，旧缩略图已删除。
test('saveEdits clears marks only on changed cells', ...);
// 2×1 板，A1 和 A2 的板内格 0 都已标记；
// 只改网格 (0,0)（A1 板内 0）→ A1 的标记清掉，A2 的标记保留。
test('grid writes go to a new file and remove the old one', ...);
// 分别对 update 和 saveEdits：
//   - 行里的网格文件名变了；
//   - 项目目录里只剩一个网格文件；
//   - loadGrid 是新内容。
test('saveProgress keeps the project where it is in the list', ...);
// updatedAt 不变，列表顺序不变。
test('watchInfo emits null after delete', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `flutter test --no-pub test/data/project_store_test.dart`

Expected: 新测试 FAIL（方法未定义）

- [ ] **Step 3: Implement**

- **`update` / `saveEdits`**：
  1. 网格写到 `grid-<millis>.bin`，同名冲突时加 `-b`，和缩略图的做法一样；
  2. 在一个 drift 事务里更新行；
  3. 事务后删除旧网格和旧缩略图，`FileSystemException` 忽略。
- **`saveEdits`**：逐格对比旧网格，宽高不同时全清进度；改动的格子调 `progress.clearGridCells(changed)`。
- **`projectDetailProvider`**：用 `watchInfo(id).asyncMap`，缓存上一次的 `updatedAt` 和网格。
- **`DraftNotifier.save`**：改用 `thumbnailPng`。

- [ ] **Step 4: Run them to verify they pass**

Run: `perl -e 'alarm 500; exec @ARGV' flutter test --no-pub && flutter analyze --no-pub`

Expected: All tests passed；No issues found!

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(data): project detail stream, edits and progress saving, atomic grid writes"
```

---

### Task 6: PatternViewport（自绘平移缩放的网格视图）

**Files:**
- Create: `lib/features/pattern/view_transform.dart`
- Create: `lib/features/pattern/pattern_viewport.dart`
- Create: `test/helpers/viewport.dart`
- Test: `test/features/view_transform_test.dart`
- Test: `test/features/pattern_viewport_test.dart`

**Interfaces:**
- Consumes: 无（`ui.Image` 由调用方用 `rgbaToUiImage(regionToRaster(...))` 生成）
- Produces:
```dart
class ViewTransform {
  const ViewTransform(this.scale, this.offset);   // scale = 每格屏幕像素；格 (x,y) 左上角在 offset + (x,y)*scale
  final double scale; final Offset offset;
  static ViewTransform fit(Size cells, Size viewport, {double padding = 8});
  Offset toScene(Offset screen); Offset toScreen(Offset scene);
  ViewTransform panBy(Offset delta);
  ViewTransform zoomAt(Offset focal, double factor, {required double minScale, required double maxScale});
  ViewTransform clampTo(Size cells, Size viewport);  // 内容与视口在两个方向上都至少重叠 min(内容尺寸, 48px)
}
typedef CellLabel = ({String code, int argb});
enum ViewportMode { pan, draw }
class PatternViewport extends StatefulWidget {
  const PatternViewport({super.key, required this.columns, required this.rows, required this.image,
      this.pending = const {}, this.labelAt, this.showGrid = true, this.showLabels = true,
      this.majorEvery = 13, this.boardEvery = 0, this.mode = ViewportMode.pan,
      this.onTapCell, this.onStrokeStart, this.onStrokeUpdate, this.onStrokeEnd, this.onStrokeCancel});
  final int columns, rows;
  final ui.Image? image;            // columns×rows 像素
  final Map<int, int> pending;      // 区域下标 → ARGB（0 = 空），画在底图之上
  final CellLabel? Function(int x, int y)? labelAt;
  final void Function(int x, int y)? onTapCell, onStrokeStart, onStrokeUpdate;
  final VoidCallback? onStrokeEnd, onStrokeCancel;
}
// test/helpers/viewport.dart
Offset cellCenter(WidgetTester t, int x, int y, {required int columns, required int rows});
```

**手势规则：**
- 用 `Listener` 收原始指针。
- **pan 模式**单指：移动超过 `kTouchSlop` 时平移；抬起时没超过就 `onTapCell`。
- **draw 模式**单指：按下即 `onStrokeStart`；移动时用 `lineCells` 补齐经过的每一格，逐格回调 `onStrokeUpdate`（同一格不重复）；抬起 `onStrokeEnd`。
- **第二根手指落下**：先 `onStrokeCancel`（如有进行中的笔画），之后两指缩放 + 平移，以两指中点为焦点。全部手指抬起前不再开始新笔画。
- 区域外的格子不回调。
- 首次布局时用 `fit`；`columns` / `rows` 变化时重新 `fit`。

**绘制：**
- 白色背景画在内容区；底图用 `drawImageRect`，`FilterQuality.none`，只取可见格范围。
- `pending` 的格子逐个画矩形。
- 线条按 Global Constraints 的阈值画：板界线、13 格线、单格线，用 `Colours.ink` 的不同透明度。
- 色号：每格 ≥ 16px 且 `showLabels` 时，对可见格调 `labelAt`。文字颜色按底色亮度取黑或白，字号为 `(scale * 0.38).clamp(8, 14).roundToDouble()`。`TextPainter` 按 (code, 字色, 字号) 缓存在 State 里，字号变了就清空并 `dispose`，State 销毁时也全部 `dispose`。

- [ ] **Step 1: Write the failing tests**

```dart
test('fit centers the cells in the viewport', () {
  final v = ViewTransform.fit(const Size(10, 10), const Size(200, 100), padding: 0);
  expect(v.scale, 10); expect(v.offset, const Offset(50, 0));
});
test('zoomAt keeps the focal point over the same cell', ...);
test('clampTo keeps part of the pattern on screen after a huge pan', ...);

testWidgets('tap reports the cell under the finger', ...);
// 10×10，pan 模式：点 cellCenter(3, 4) → onTapCell(3, 4)。
testWidgets('dragging pans instead of tapping', ...);
// 拖 80px：没有 onTapCell；再点原来的屏幕位置，报告的是另一格。
testWidgets('one finger draws through every cell it crosses', ...);
// draw 模式：从 (1,1) 中心一次移动到 (6,1) 中心。
// start (1,1)，update 依次为 (2,1)…(6,1)，最后 end。
testWidgets('a second finger cancels the stroke and zooms', ...);
// 一指按下开始笔画，第二指落下 → onStrokeCancel。
// 两指拉开一倍后抬起，再点屏幕中心：报告的格与缩放前不同，或缩放后可见格数减半。
```

- [ ] **Step 2: Run them to verify they fail**

Run: `flutter test --no-pub test/features/view_transform_test.dart test/features/pattern_viewport_test.dart`

Expected: FAIL（未定义）

- [ ] **Step 3: Implement as specified above**

- [ ] **Step 4: Run them to verify they pass**

Run: same as Step 2

Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/features/pattern test/features/view_transform_test.dart test/features/pattern_viewport_test.dart test/helpers/viewport.dart
git commit -m "feat(pattern): pattern viewport with pan, pinch zoom, strokes and visible-cell drawing"
```

---

### Task 7: 作品页（F7 分板总览）与导航（阶段 3 小问题 11）

**Files:**
- Create: `lib/features/project/project_loader.dart`
- Create: `lib/features/project/project_page.dart`
- Create（骨架，后续任务填充）: `lib/features/editor/editor_page.dart`
- Create（骨架，后续任务填充）: `lib/features/bead/bead_mode_page.dart`
- Create（骨架，后续任务填充）: `lib/features/project/usage_page.dart`
- Modify: `lib/app/router.dart`
- Modify: `lib/features/projects/projects_page.dart`
- Modify: `lib/features/generate/generate_page.dart`
- Delete: `lib/features/generate/open_project_page.dart`
- Delete: `test/features/open_project_test.dart`
- Test: `test/features/project_page_test.dart`
- Modify test: `test/features/generate_page_test.dart`
- Modify test: `test/features/projects_page_test.dart`

**Interfaces:**
- Consumes: Task 4 `regionToRaster`、`boardTally`、`projectTally`、`percentOf`；Task 5 `projectDetailProvider`
- Produces:
```dart
// 路由，都用 parentNavigatorKey: rootNavigatorKey
'/projects/:id'               → ProjectPage(id)                 key 'page-project'
'/projects/:id/edit'          → EditorPage(projectId)           key 'page-editor'
'/projects/:id/board/:board'  → BeadModePage(projectId, board)  key 'page-bead'
'/projects/:id/usage'         → UsagePage(projectId)            key 'page-usage'
class ProjectLoader extends ConsumerWidget {
  const ProjectLoader({super.key, required this.id, required this.builder});
  final Widget Function(BuildContext context, ProjectDetail detail, Palette palette) builder;
}
// 加载中显示「正在打开…」；作品为 null 或出错时显示「这个作品打不开了」+「返回」。
String? regenerateWarning({required bool hasEdits, required bool hasProgress});
// edits && progress → '将重新生成，手动修改会丢失，拼豆进度会清空。'
// edits         → '将重新生成，手动修改会丢失。'
// progress      → '将重新生成，拼豆进度会清空。'
// neither       → null
```

**作品页 UI：**
- **AppBar**：
  - 标题为作品名；
  - 右侧 `PopupMenuButton`（key `project-menu`），菜单项「调整参数」「修改板型/块数」。
- **摘要两行**：
  - 第一行 `formatBoardSummary(...)`；
  - 第二行 `共 ${formatThousands(total)} 颗 · 已拼 ${percent}%`。
- **板阵**：
  - 按 `cols` 列排；
  - 每块为 key `board-A1` 的方块：`RawImage`（`regionToRaster`，已拼淡化，`FilterQuality.none`）+ 左上角编号 + 右下角角标；
  - 角标为 `NN%`，100% 时为 `✓`，空板为 `空`；
  - 点击 push `board/A1`。
- **底部**：`编辑图纸`（key `edit-pattern`）、`用量`（key `usage`）。
- **菜单项流程**：
  1. 调 `regenerateWarning`，有文案时弹对话框（`取消` / `继续`）。
  2. `await draft.open(id)`；失败时 SnackBar「这个作品打不开了」。
  3. 「调整参数」→ `push('/create/generate')`；「修改板型/块数」→ 先 `push('/create/generate')`，紧接着 `push('/create/size?from=generate')`。
- **生成页**：
  - `canSave` 增加条件 `d.projectId == null || d.dirty`；
  - 保存后 `context.go('/projects/$id')` 替代 `go('/projects')`。
- **作品列表**：卡片点击改为 `push('/projects/${id}')`。

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('shows each board with its progress', ...);
// 2×1 52 板，A2 标记一半豆子：
//   - board-A1 角标「0%」，board-A2 角标「50%」；
//   - 摘要包含「已拼 25%」。
testWidgets('tapping a board opens bead mode for it', ...);
// 出现 page-bead，路由参数为 A2。
testWidgets('edit and usage open their pages', ...);
testWidgets('a missing project shows the error', ...);
// 打开不存在的 id → 「这个作品打不开了」，点「返回」回到列表。
testWidgets('tapping a card opens the project page', ...);              // projects_page_test
testWidgets('re-tune asks first when the project has edits or progress', ...);
// 文案为 regenerateWarning 的结果；点「取消」留在作品页。
testWidgets('re-tune opens the generate page with the saved parameters', ...);
// 无编辑无进度，不弹框；参数为宠物预设、104 板、1×1，标题为作品名。
testWidgets('save stays disabled until the re-tuned project changes', ...);
testWidgets('saving a re-tuned project returns to its page with progress cleared', ...);
// 改一个参数后保存：回到 page-project，「已拼 0%」，不弹命名框。
testWidgets('back from a re-tuned project asks only after changes', ...);
testWidgets('resize opens the size step on top of the generate page', ...);
// 出现尺寸页；返回后是生成页。
testWidgets('saving a new project opens its page', ...);                // generate_page_test，替换原「lands on the list」
```

- [ ] **Step 2: Run them to verify they fail**

Run: `perl -e 'alarm 400; exec @ARGV' flutter test --no-pub test/features/project_page_test.dart test/features/generate_page_test.dart test/features/projects_page_test.dart`

Expected: FAIL（页面不存在、路由不存在）

- [ ] **Step 3: Implement as specified above**

- `buildRouter()` 里建 `final rootKey = GlobalKey<NavigatorState>()`，传给 `GoRouter(navigatorKey: rootKey)`。
- 子路由写在 `/projects` 的 `routes:` 里，`path: ':id'`，带 `parentNavigatorKey: rootKey`；子路由的子路由同样设置。
- 骨架页只有 `Scaffold(key: ..., appBar: AppBar(title: '编辑图纸' / board / '用量'))` 和 `ProjectLoader`。

- [ ] **Step 4: Run the whole suite**

Run: `perl -e 'alarm 500; exec @ARGV' flutter test --no-pub && flutter analyze --no-pub`

Expected: All tests passed；No issues found!

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(project): project page with boards, progress and re-tune entries"
```

---

### Task 8: 图纸编辑器（F6）

**Files:**
- Modify: `lib/features/editor/editor_page.dart`
- Create: `lib/features/editor/color_picker_sheet.dart`
- Test: `test/features/editor_page_test.dart`

**Interfaces:**
- Consumes:
  - Task 3：`GridEditBuilder`、`floodFill`、`replaceColor`、`EditHistory`
  - Task 5：`saveEdits`、`thumbnailPng`
  - Task 6：`PatternViewport`
  - Task 7：`ProjectLoader`
- Produces:
```dart
enum EditorTool { move, brush, eraser, picker, fill }
Future<int?> showColorPicker(BuildContext context, {required Palette palette,
    required List<int> used, required String title});
// 返回色卡下标；分两组：「本图用到」（按用量降序）、「全部颜色」；色块 key 'swatch-<code>'。
```

**UI：**
- **AppBar**：
  - 标题「编辑图纸」；
  - 撤销（key `undo`，tooltip「撤销」）、重做（key `redo`，tooltip「重做」）；
  - `保存`（key `save-edits`），只在有未保存修改时可点。
- **中间**：`PatternViewport`，`boardEvery = pegs`，`labelAt` 返回色号。
- **底部两行**：
  - 工具行：移动、画笔、橡皮、吸管、油漆桶（key `tool-move` / `tool-brush` / `tool-eraser` / `tool-picker` / `tool-fill`，选中态高亮）。
  - 操作行：当前色块（key `current-color`，显示色号，点开选色器）、`整色替换`（key `replace-color`）、`网格`（key `toggle-grid`）和 `色号`（key `toggle-codes`）两个 FilterChip。
- **默认值**：
  - 工具为「移动」；
  - 当前色为本图用得最多的颜色（同数取小下标），空图取色卡第 0 色。
- **各工具行为：**
  - 画笔 / 橡皮：笔画过程中用 `GridEditBuilder` 直接改工作网格，`pending` 叠加显示；抬起时 `history.push(builder.build())` 并重建底图；取消时 `builder.revert()`。
  - 吸管：点非空格，当前色设为该格颜色，工具切回画笔。
  - 油漆桶：点格 → `floodFill`。
- **整色替换**：
  1. 底部面板「把哪个颜色换掉？」，列出本图用到的颜色（key `replace-from-<code>`）；
  2. 再用 `showColorPicker(title: '换成…')` 选目标色；
  3. 执行 `replaceColor`。
- **是否有未保存修改**：`history.topSerial != _savedTop`。
- **保存**：调 `saveEdits(grid: 工作网格.copy(), thumbnailPng: await thumbnailPng(...))`，SnackBar「已保存」，然后 `_savedTop = history.topSerial`。
- **返回**：有未保存修改时 `confirmDiscard(isNew: false)`。

- [ ] **Step 1: Write the failing tests**

用 `seedProject`：52 板 1×1，全图为 A1，左上 2×2 为 H7。

```dart
testWidgets('brush paints the cells a stroke passes over', ...);
// 选画笔，当前色设为 H7，从 (10,10) 拖到 (14,10)：保存后网格这 5 格为 H7。
testWidgets('undo and redo restore the grid', ...);
testWidgets('undo back to the saved state is not a change', ...);   // 保存键不可点
testWidgets('eyedropper picks the color of the tapped bead', ...);   // current-color 显示 H7，工具变成画笔
testWidgets('fill recolors only the touching region', ...);
// 在 (0,0) 用油漆桶填 B5：只有左上 2×2 变 B5。
testWidgets('replace color changes every bead of that color', ...);
testWidgets('saving stores the edits and marks the project as edited', ...);
testWidgets('leaving with unsaved edits asks first', ...);           // 「放弃这次修改？」
```

- [ ] **Step 2: Run them to verify they fail**

Run: `perl -e 'alarm 400; exec @ARGV' flutter test --no-pub test/features/editor_page_test.dart`

Expected: FAIL

- [ ] **Step 3: Implement as specified above**

- [ ] **Step 4: Run the whole suite**

Run: `perl -e 'alarm 500; exec @ARGV' flutter test --no-pub && flutter analyze --no-pub`

Expected: All tests passed；No issues found!

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(editor): pattern editor with brush, eraser, picker, fill, replace and undo"
```

---

### Task 9: 拼豆模式（F8）

**Files:**
- Modify: `lib/features/bead/bead_mode_page.dart`
- Create: `lib/features/bead/screen_awake.dart`
- Modify: `pubspec.yaml`、`pubspec.lock`（`wakelock_plus` 精确版本）
- Modify: `test/helpers/app_harness.dart`（默认覆盖 `screenAwakeProvider`）
- Test: `test/features/bead_mode_page_test.dart`

**Interfaces:**
- Consumes: Task 4 `BoardProgress` / `boardTally` / `regionToRaster`；Task 5 `saveProgress`；Task 6；Task 7
- Produces:
```dart
abstract class ScreenAwake { Future<void> enable(); Future<void> disable(); }
class WakelockScreenAwake implements ScreenAwake { ... }   // 调 WakelockPlus，异常吞掉
final screenAwakeProvider = Provider<ScreenAwake>((_) => WakelockScreenAwake());
class FakeScreenAwake implements ScreenAwake { bool awake = false; ... }  // 放在 test/helpers/app_harness.dart，TestEnv.screenAwake
```

**UI：**
- **AppBar**：
  - 标题 `'$board · 已拼 $percent%'`，空板为 `'$board · 空板'`；
  - 镜像按钮（key `mirror`，tooltip「镜像」，开启时高亮）；
  - 上一块 / 下一块（key `prev-board` / `next-board`，tooltip「上一块」/「下一块」），按 `boardIds` 顺序，到头时不可点。
- **中间**：`PatternViewport`：
  - pan 模式，`columns = rows = pegs`；
  - `image` 用 `regionToRaster(..., highlight, placed, mirrored)` 生成；
  - `labelAt` 换算回真实格后返回色号；
  - `onTapCell`：真实格非空时切换标记。
- **底部**：横向滚动的颜色片（key `chip-<code>`），内容为色块 + 色号 + `剩 N`（全部拼完为 `✓`），按本板用量降序。
  - 点一下：只看这色（再点取消）。
  - 长按：剩余 > 0 时全部标为已拼，SnackBar「已把 H7 全部标为已拼」；否则全部取消，SnackBar「已取消 H7 的已拼标记」。两者都带「撤销」action，恢复到长按前的快照。
- **切板**：「上一块 / 下一块」只切换页面状态里的板号，不改路由；同时清掉高亮。
- **持久化**：每次标记变化后 `saveProgress(id, progress.copy())`。
- **常亮**：`initState` 里 `enable()`，`dispose` 里 `disable()`。

- [ ] **Step 1: Write the failing tests**

用 `seedProject`：52 板 2×1。A1 只有 4 颗豆：(0,0) A1、(1,0) A1、(2,0) H7、(3,0) H7；A2 全空。

```dart
testWidgets('tapping a bead marks it and updates the percentage', ...);
// 标题从「A1 · 已拼 0%」变为「A1 · 已拼 25%」，库里进度同步。
testWidgets('tapping an empty cell does nothing', ...);
testWidgets('progress is there after leaving and coming back', ...);
testWidgets('tapping a color chip highlights it, tapping again clears', ...);
// 用 ChoiceChip.selected 判断。
testWidgets('long-pressing a color marks all of its beads, undo restores', ...);
// 50% → 撤销 → 0%。
testWidgets('next board moves to A2', ...);
// 标题「A2 · 空板」；上一块回到 A1；A1 时 prev 不可点。
testWidgets('mirror flips where taps land', ...);
// 打开镜像后点显示坐标 (51,0)，标记的是真实 (0,0)：标题变为 25%。
testWidgets('keeps the screen awake while open', ...);
// 打开时 env.screenAwake.awake == true，返回后为 false。
```

- [ ] **Step 2: Run them to verify they fail**

Run: `perl -e 'alarm 400; exec @ARGV' flutter test --no-pub test/features/bead_mode_page_test.dart`

Expected: FAIL

- [ ] **Step 3: Implement**

- 先加依赖：`flutter pub add wakelock_plus`，走镜像，然后把版本写死成解析出的精确版本。
- 如果解析出的版本要求 Flutter > 3.27，就降到能解析的最高版本。
- 实现页面。

- [ ] **Step 4: Run the whole suite, then build both platforms**

Run:
```bash
perl -e 'alarm 500; exec @ARGV' flutter test --no-pub && flutter analyze --no-pub
flutter build apk --debug --no-pub
cd ios && GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.version GIT_CONFIG_VALUE_0=HTTP/1.1 pod install && cd ..
flutter build ios --no-codesign --debug --no-pub
```

Expected：
- 测试全过，analyze 无问题；
- `✓ Built build/app/outputs/flutter-apk/app-debug.apk`；
- `✓ Built build/ios/iphoneos/Runner.app`。

若 Maven Central 不通，`./gradlew assembleDebug` 加阿里云 init 脚本。

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml pubspec.lock lib test ios/Podfile.lock ios/Runner.xcodeproj
git commit -m "feat(bead): bead mode with highlight, marking, progress, mirror and keep-awake"
```

---

### Task 10: 用量页（F7 每板用量 + F10 库存对比）

**Files:**
- Modify: `lib/features/project/usage_page.dart`
- Test: `test/features/usage_page_test.dart`

**Interfaces:**
- Consumes: Task 4 `usageRows`；`inventoryProvider(paletteId)`；Task 7 `ProjectLoader`
- Produces: `UsagePage(projectId)`

**UI：**
- **AppBar**：「用量」。
- **范围切换**：一行 ChoiceChip，包括 `全图`（key `scope-all`）和每块板（key `scope-A1` …）。
- **摘要**：`共 N 颗 · M 种颜色`。
- **列表行**（key `usage-<code>`）：色块、色号、`×${formatThousands(count)}`、库存状态：
  - unknown：不显示
  - missing：`没有`
  - owned：`有`
  - short：`缺 N`
  - enough：`够`
- **库存来源**：`inventoryProvider(paletteId)` 换算成 `StockEntry`；库存为空时全部是 missing。

- [ ] **Step 1: Write the failing tests**

用 `seedProject`：2×1，A1 里 5 颗 A1 色、A2 里 3 颗 H7 色。

```dart
testWidgets('lists colors by count for the whole pattern', ...);
// 先 A1(5) 后 H7(3)；摘要「共 8 颗 · 2 种颜色」。
testWidgets('switching to a board shows only its beads', ...);
// scope-A2 → 只有 H7 ×3。
testWidgets('compares with the inventory', ...);
// 库存 A1 拥有数量 3 → 「缺 2」；H7 未拥有 → 「没有」。
```

- [ ] **Step 2: Run them to verify they fail**

Run: `flutter test --no-pub test/features/usage_page_test.dart`

Expected: FAIL

- [ ] **Step 3: Implement as specified above**

- [ ] **Step 4: Run the whole suite**

Run: `perl -e 'alarm 500; exec @ARGV' flutter test --no-pub && flutter analyze --no-pub`

Expected: All tests passed；No issues found!

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(project): bead usage per board with inventory comparison"
```
