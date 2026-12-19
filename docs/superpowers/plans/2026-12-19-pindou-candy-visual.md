# 「糖果拼豆」视觉优化 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**目标**：把整个 app 换成「糖果拼豆」风格。包括一套可复用的糖果部件和主题、豆子画法、示例作品、首页空状态，以及生成和拼完两个动画时刻。

**架构**：
- 颜色和主题放在 `lib/res/` 与 `lib/app/app.dart`。
- 糖果部件放在 `lib/features/common/candy/`。
- 豆子画法 `BeadArt` 是一个纯绘制函数，外面包一层 widget，缩略图、首页、作品页、分板、生成页共用。
- 示例作品由 `lib/features/samples/` 在启动时建立，用一个注入开关控制。
- 应用级的标记（`samplesSeeded`、`sampleProjectIds`、`thumbStyle`）存在设置表里，通过 `AppFlags` 读写。

**技术栈**：Flutter 3.27.2、flutter_tailwind（本地路径依赖）、riverpod、drift、Pillow（只用于离线画示例原图）。

**设计文档**：`docs/superpowers/specs/2026-12-19-pindou-candy-visual-design.md`

## 全局约束

- UI 必须用 flutter_tailwind 链式写法。
  - 常量参数用 getter；缺的能力去扩展：项目内写在 `lib/res/tailwind_ext.dart`，通用能力加到 `../flutter_tailwind` 库本身。
  - 文字链上不要用裸 `.textPrimary`。
- 新增 `Colours` 颜色时，要在 `lib/res/tailwind_ext.g.dart` 的 `ColorExt` / `BorderColorExt` / `TextColorExt` 里各加一行。
- `lib/core/**` 保持纯 Dart。
- 代码手动排版，约 120 列，不跑 `dart format`。
- 测试和静态检查命令：
  - `fvm flutter test --no-pub`
  - `fvm flutter analyze --no-pub`
  - 中文提示：每个任务结束时全部测试通过、静态检查无问题。
- 颜色值（逐字照设计文档）：

| 名字 | 值 |
|---|---|
| `bg` | `#FFF6EC` |
| `dot` | `#F1DCC6` |
| `card` | `#FFFFFF` |
| `cardEdge` | `#F0D9C6` |
| `ink` | `#4A2F2A` |
| `inkSub` | `#8C6557` |
| `divider` | `#F3E4D6` |
| `brand` | `#D63B62` |
| `brandDeep` | `#A82A4B` |
| `brandSoft` | `#FF7A93` |
| `brandText` | `#C9305A` |
| `candyYellow` / `candyYellowDeep` | `#FFC857` / `#E0A93A` |
| `candyMint` / `candyMintDeep` | `#6CC5A0` / `#4FA583` |
| `candySky` / `candySkyDeep` | `#7AA7FF` / `#5B86E0` |
| `danger` | `#D9363E` |

- 形状：
  - 圆角：卡片 20，主按钮 22（胶囊），小部件 14。
  - 厚度：实心、不模糊、只向下偏移，卡片 4、按钮 5，不用 elevation。
- 对比度：正文、色号与背景不低于 4.5:1。
- 文案和 `Key`：除首页两处外都不变：
  - 「新建」→「✦ 从一张图片开始 ＋」；
  - 「还没有作品」→「还没有作品，拼一颗心试试？」。
- 编辑器和拼豆模式的画布保持方格。
- 动画不阻挡任何操作；`MediaQuery.disableAnimations` 为 true 时关闭动画。
- 新增资源合计不超过 1 MB；示例资源不超过 300 KB。
- 不换 app 图标；不做深色模式；中文不用像素字体。

## 需要重点审查的情况（Review Focus）

1. **空板**：`percentOf` 对空板返回 100。拼豆模式打开一块空板时绝不能庆祝。测试见任务 9。
2. **建示例失败**（资源缺失、解码出错）：
   - app 照常启动，不留下半个作品；
   - 不写 `samplesSeeded`，下次启动再试。
   - 测试见任务 6。
3. **缩略图迁移遇到损坏作品**（网格文件丢失或损坏）：跳过该作品，其余照常重生成，最后照样写 `thumbStyle=2`，启动不被阻塞。测试见任务 4。
4. **大图**：312×312 的作品在首页、作品页、分板总览用豆子画法时不能卡顿。超过 10 000 格时先画成 `ui.Image` 再缓存。测试见任务 3。
5. **系统字号放大到 1.3 倍**：首页的糖果按钮、作品卡片、导航栏不能溢出（不出现 overflow 报错）。测试见任务 5。

---

### Task 1: 颜色、字体和主题

**文件：**
- 修改：`lib/res/colours.dart`、`lib/res/tailwind_ext.g.dart`、`lib/app/app.dart`、`pubspec.yaml`
- 新建：
  - `lib/res/candy_theme.dart`：`ThemeData buildCandyTheme()`；
  - `assets/fonts/Silkscreen-Regular.ttf`；
  - `assets/fonts/LICENSE-Silkscreen.txt`（OFL 全文）。
- 测试：`test/res/candy_theme_test.dart`

**接口：**
- 产出：
  - `Colours` 新增 `dot`、`cardEdge`、`brandDeep`、`brandSoft`、`brandText`、`candyYellow`、`candyYellowDeep`、`candyMint`、`candyMintDeep`、`candySky`、`candySkyDeep`，并修改现有颜色的值。每个颜色都有 `.X` / `.borderX` / `.textX` 三个 getter。
  - `const String pixelFont = 'Silkscreen'`（放在 `candy_theme.dart`），文字链上提供 `.pixel` getter（写在 `tailwind_ext.dart`），用来设置字体族。
  - `ThemeData buildCandyTheme()`：在里面配置
    - `colorScheme`：`primary: brand`、`onPrimary: white`、`surface: card`、`error: danger`；
    - `scaffoldBackgroundColor: Colors.transparent`，背景由任务 2 的钉板背景提供；
    - `appBarTheme`：透明背景，`ink` 粗体标题，无阴影；
    - `filledButtonTheme`、`textButtonTheme`（文字色 `brandText`）、`outlinedButtonTheme`；
    - `chipTheme`：选中时浅粉底，描边 `brandSoft`；
    - `sliderTheme`、`switchTheme`、`progressIndicatorTheme`：用 `brand`；
    - `dialogTheme`：圆角 20；
    - `bottomSheetTheme`：上圆角 20；
    - `snackBarTheme`：`floating`，胶囊形，底色 `ink`；
    - `navigationBarTheme`、`navigationRailTheme`。

- [ ] **第 1 步：写会失败的测试**

```dart
double contrast(Color a, Color b) { /* WCAG 相对亮度公式 */ }

test('text colours meet 4.5:1', () {
  expect(contrast(Colours.ink, Colours.bg), greaterThanOrEqualTo(4.5));
  expect(contrast(Colours.inkSub, Colours.bg), greaterThanOrEqualTo(4.5));
  expect(contrast(Colours.inkSub, Colours.card), greaterThanOrEqualTo(4.5));
  expect(contrast(Colours.brandText, Colours.card), greaterThanOrEqualTo(4.5));
  expect(contrast(Colours.brandText, Colours.bg), greaterThanOrEqualTo(4.5));
  expect(contrast(Colors.white, Colours.brand), greaterThanOrEqualTo(4.5));
});

test('palette values', () {
  expect(Colours.bg, const Color(0xFFFFF6EC));
  expect(Colours.brand, const Color(0xFFD63B62));
  expect(Colours.brandSoft, const Color(0xFFFF7A93));
});

testWidgets('theme gives buttons the brand colour and dialogs round corners', (t) async {
  final theme = buildCandyTheme();
  expect(theme.colorScheme.primary, Colours.brand);
  expect((theme.dialogTheme.shape as RoundedRectangleBorder).borderRadius, BorderRadius.circular(20));
  expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
});
```

- [ ] **第 2 步：运行，确认失败**

运行：`fvm flutter test --no-pub test/res/candy_theme_test.dart`
预期：编译失败，提示 `brandSoft` 或 `buildCandyTheme` 未定义。

- [ ] **第 3 步：实现**
  - 修改颜色和三组 getter；
  - 写 `buildCandyTheme()`，`app.dart` 改用它；
  - 下载 Silkscreen：`https://github.com/google/fonts/raw/main/ofl/silkscreen/Silkscreen-Regular.ttf`，连同 OFL 许可证一起放进 `assets/fonts/`；
  - 在 `pubspec.yaml` 的 `fonts:` 下登记字体族 `Silkscreen`。

- [ ] **第 4 步：运行新测试和全量测试**

运行：`fvm flutter test --no-pub`
预期：全部通过。
- 旧测试如果按旧颜色值做断言，把断言改成新颜色值，断言的含义不变。
- 静态检查无问题。

- [ ] **第 5 步：提交** `feat(theme): candy palette, theme and pixel number font`

---

### Task 2: 糖果部件

**文件：**
- 新建：
  - `lib/features/common/candy/pegboard_background.dart`
  - `lib/features/common/candy/candy_button.dart`
  - `lib/features/common/candy/candy_card.dart`
  - `lib/features/common/candy/bead_logo.dart`
  - `lib/features/common/candy/candy_group.dart`
- 修改：`lib/res/tailwind_ext.dart`（厚度阴影、胶囊圆角等 getter）；通用的部分加到 `../flutter_tailwind`。
- 测试：`test/features/common/candy_test.dart`

**接口：**
- 产出：
  - `PegboardBackground({required Widget child})`：
    - 用 `CustomPainter` 在 `Colours.bg` 底上画 `Colours.dot` 圆点，点间距 14，半径 1.6；
    - 背景不随内容滚动。
  - `enum CandyButtonStyle { primary, secondary, danger }`
  - `CandyButton({Key? key, required Widget child, required VoidCallback? onPressed, CandyButtonStyle style = .primary, bool expand = false})`：
    - 最小高度 48，圆角 22，厚度 5；
    - 按下时整体下移、厚度变 0，用时 90 ms；
    - `onPressed == null` 时变灰、没有厚度、不响应。
  - `CandyCard({Key? key, required Widget child, VoidCallback? onTap, EdgeInsets padding = const EdgeInsets.all(12)})`：
    - 白底、圆角 20、`cardEdge` 厚度 4；
    - 有 `onTap` 时按下会下沉。
  - `BeadLogo({double size = 30})`：3×3 九颗豆，颜色依次为 `brandSoft`、`candyYellow`、`candyMint`、`candySky`，然后循环。
  - `CandyGroup({String? title, required List<Widget> children})`：一组列表行放在同一张 `CandyCard` 里，行间用 `divider` 分隔；标题是 `inkSub` 色、13 号粗体，放在卡片上方。
  - 链式 getter，至少包括 `.cardThick`（卡片厚度阴影）和 `.rounded20`、`.rounded22`。没有的就补上。

- [ ] **第 1 步：写会失败的测试**

```dart
testWidgets('CandyButton sinks while pressed and calls back', (t) async {
  var taps = 0;
  await t.pumpWidget(wrap(CandyButton(onPressed: () => taps++, child: const Text('开始'))));
  final up = t.getTopLeft(find.text('开始'));
  final g = await t.startGesture(t.getCenter(find.text('开始')));
  await t.pump(const Duration(milliseconds: 120));
  expect(t.getTopLeft(find.text('开始')).dy, greaterThan(up.dy));
  await g.up();
  await t.pumpAndSettle();
  expect(taps, 1);
  expect(t.getTopLeft(find.text('开始')).dy, up.dy);
});

testWidgets('disabled CandyButton ignores taps', (t) async {
  await t.pumpWidget(wrap(const CandyButton(onPressed: null, child: Text('开始'))));
  await t.tap(find.text('开始'));
  // 不抛异常、不调用回调；高度不低于 48
  expect(t.getSize(find.byType(CandyButton)).height, greaterThanOrEqualTo(48));
});

testWidgets('PegboardBackground paints dots on the cream colour', (t) async { /* 截图 / 像素探测：(0,0) 附近有 bg，点中心是 dot */ });
testWidgets('BeadLogo shows nine beads', (t) async { /* 找到 9 个圆，或者用像素探测 */ });
testWidgets('CandyGroup puts a divider between rows', (t) async { /* 3 行 → 2 条分隔线 */ });
```

- [ ] **第 2 步：运行，确认失败**

运行：`fvm flutter test --no-pub test/features/common/candy_test.dart`
预期：编译失败。

- [ ] **第 3 步：按「接口」一节实现**，UI 一律用 flutter_tailwind 链式写法。

- [ ] **第 4 步：运行，确认通过**，然后跑全量测试和静态检查。

- [ ] **第 5 步：提交** `feat(candy): button, card, pegboard background, logo, group`

---

### Task 3: 豆子画法 BeadArt 与豆子缩略图

**文件：**
- 新建：`lib/features/common/candy/bead_art.dart`
- 修改：`lib/features/common/thumbnail.dart`
- 测试：`test/features/common/bead_art_test.dart`、`test/features/common/thumbnail_test.dart`（已有就修改）

**接口：**
- 产出：
  - `void paintBeads(Canvas canvas, Rect dst, BeadGrid grid, Palette palette, {GridRect? region, Color empty = Colours.dot})`，绘制规则：
    - 有豆子的格子：画半径为格宽 0.47 倍的圆，用豆子颜色；中心再画半径 0.16 倍、`0x1F000000` 色的孔。
    - 空格：画半径 0.16 倍、`empty` 色的点。
    - 格宽小于 4 逻辑像素时，豆子退化成满格方块，空格不画。
    - 格子保持正方形：按 `dst` 和网格的宽高比居中放置。
  - `Future<ui.Image> renderBeadImage(BeadGrid grid, Palette palette, {GridRect? region, required int cellPx, Color background = Colours.card})`
  - `BeadArtView({required BeadGrid grid, required Palette palette, GridRect? region})`：
    - 区域不超过 10 000 格时，直接用 `CustomPaint` 画 `paintBeads`；
    - 超过 10 000 格时，先用 `renderBeadImage` 画到最长边约 1024 px 的图，缓存下来再显示；网格、调色板或区域变化时重画。
  - `Future<Uint8List> thumbnailPng(BeadGrid grid, Palette palette)`：签名不变，改成白底豆子画法，长边约 320 px，每格至少 4 px。

- [ ] **第 1 步：写会失败的测试**，用渲染后再读像素的方式：

```dart
testWidgets('a bead is a round dot with a darker hole; an empty cell is a faint dot', (t) async {
  // 2×1 网格：(0,0) 是 A1 色，(1,0) 是空格；cellPx = 40
  final px = await renderAndRead(t, grid, cellPx: 40);
  expect(px(20, 20), isNot(a1));          // 中心是孔：比 A1 色更暗
  expect(px(20, 4), a1);                   // 上沿内侧还在圆里
  expect(px(1, 1), Colours.card.value);    // 角落在圆外
  expect(px(60, 20), Colours.dot.value);   // 空格中心有点
  expect(px(60, 4), Colours.card.value);
});

testWidgets('tiny cells fall back to squares', (t) async {
  // cellPx = 3：(0,0) 整格都是 A1，包括角落
});

testWidgets('a 312×312 grid is drawn from a cached image', (t) async {
  // 用 BeadArtView 显示 312×312 → 找到 RawImage，而不是直接的 CustomPaint
});

test('thumbnailPng draws beads', () async {
  // 解码 thumbnailPng 的结果，第一颗豆子的角落是白色、中心偏暗
});
```

- [ ] **第 2 步：运行，确认失败**

运行：`fvm flutter test --no-pub test/features/common/bead_art_test.dart test/features/common/thumbnail_test.dart`

- [ ] **第 3 步：实现**

- [ ] **第 4 步：运行通过**，然后跑全量测试和静态检查。

- [ ] **第 5 步：提交** `feat(candy): bead rendering and bead-style thumbnails`

---

### Task 4: 应用标记与旧缩略图迁移

**文件：**
- 新建：`lib/data/app_flags.dart`、`lib/features/common/thumbnail_migration.dart`
- 修改：
  - `lib/app/providers.dart`：`appFlagsProvider`；
  - `lib/app/app.dart` 或 `home_shell.dart`：首帧之后触发迁移。
- 测试：`test/data/app_flags_test.dart`、`test/features/thumbnail_migration_test.dart`

**接口：**
- 产出：
  - `class AppFlags { AppFlags(AppDatabase db); Future<String?> read(String key); Future<void> write(String key, String value); }`
    - 读写的是 settings 表；
    - 键名用常量：`kSamplesSeeded = 'samplesSeeded'`、`kSampleProjectIds = 'sampleProjectIds'`、`kThumbStyle = 'thumbStyle'`。
  - `Future<void> migrateThumbnails({required ProjectStore store, required Future<Palette> Function(String id) palette, required AppFlags flags})`：
    - `thumbStyle` 已经是 `'2'` 时直接返回；
    - 否则逐个读取作品网格，用新的 `thumbnailPng` 重写缩略图文件；
    - 某个作品出错时跳过并继续；
    - 最后写入 `thumbStyle=2`。

    需要时给 `ProjectStore` 补一个 `Future<void> writeThumbnail(int id, Uint8List png)`。
- 消费：任务 3 的 `thumbnailPng`。

- [ ] **第 1 步：写会失败的测试**

```dart
test('AppFlags round-trips and reads null when unset', () async { ... });

test('migration rewrites every thumbnail and marks the style', () async {
  // 两个作品，缩略图写成 'old' 字节 → 迁移后不再是 'old'，且能解码为 PNG；flags.read(kThumbStyle) == '2'
});

test('a project with a missing grid file is skipped, the rest still migrate', () async {
  // 删掉作品 1 的网格文件 → 作品 2 照样重生成，thumbStyle 照样写 '2'，不抛异常
});

test('second run does nothing', () async {
  // thumbStyle=2 → 缩略图文件的修改时间不变
});
```

- [ ] **第 2 步：运行，确认失败**

- [ ] **第 3 步：实现**
  - 迁移在首页首帧之后用 `unawaited` 启动，不阻塞界面；
  - 在测试环境（`TestEnv`）里通过注入开关关掉，和任务 6 的示例开关共用同一个 provider：`startupTasksProvider`。

- [ ] **第 4 步：运行通过**，然后跑全量测试和静态检查。

- [ ] **第 5 步：提交** `feat(thumbs): regenerate old thumbnails as beads once`

---

### Task 5: 导航栏、首页和空状态插图

**文件：**
- 新建：`lib/features/common/candy/bead_heart.dart`
- 修改：
  - `lib/app/home_shell.dart`
  - `lib/features/projects/projects_page.dart`
  - `lib/features/projects/project_card.dart`
- 测试：
  - 修改 `test/features/projects_page_test.dart`、`test/app/home_shell_test.dart`
  - 新建 `test/features/common/bead_heart_test.dart`

**接口：**
- 消费：任务 2 的 `CandyButton`、`CandyCard`、`BeadLogo`、`PegboardBackground`；任务 4 的 `AppFlags` 和 `kSampleProjectIds`。
- 产出：
  - `BeadHeart({double size = 180})`：在 13×13 钉板上画心形，图案逐字照设计文档 §5.4。
    - 出场：豆子按到中心的距离，由近到远逐颗缩放 0→1.15→1，合计 700 ms；
    - 之后每 4 秒上下浮动 4 px 一次；
    - `MediaQuery.disableAnimations` 为 true 时，直接显示最终状态，不浮动。
  - `final sampleIdsProvider = StreamProvider<Set<int>>`：读取 `sampleProjectIds`，逗号分隔的 id 列表。
- 页面：
  - 所有 `Scaffold` 的 body 外面包一层 `PegboardBackground`。由 `HomeShell` 和路由统一处理，或者用一个 `CandyScaffold` 包装。
  - **手机导航**：悬浮的白色胶囊，带厚度，左右边距 16。选中项文字用 `brandText`，前面有一颗 `brandSoft` 小豆子。保留原来的三个标签和 Key。
  - **桌面导航**：`NavigationRail` 选中项是浅粉色胶囊背景。
  - **首页**：
    - 标题行是「`BeadLogo` + 我的作品」；
    - 新建按钮是宽的 `CandyButton`，文字「✦ 从一张图片开始 ＋」，沿用原来的 Key；
    - 卡片用 `CandyCard`，内容为缩略图、作品名、「52×52 · 12色」行；
    - 样例作品左上角显示黄色「示例」角标，Key 为 `sample-badge-<id>`。
  - **空状态**（用户自己的作品数为 0，不算示例作品）：
    - 一张 `CandyCard`，里面依次是 `BeadHeart`、「还没有作品，拼一颗心试试？」、「选一张喜欢的图片，自动变成能直接照着拼的图纸」；
    - 下面是新建按钮；
    - 有示例作品时，再加一行「先玩玩示例作品 ↓」，下面是示例网格。

- [ ] **第 1 步：写会失败的测试**

```dart
testWidgets('empty home shows the heart card and the new-work button', (t) async {
  expect(find.byType(BeadHeart), findsOneWidget);
  expect(find.text('还没有作品，拼一颗心试试？'), findsOneWidget);
  expect(find.text('✦ 从一张图片开始 ＋'), findsOneWidget);
});

testWidgets('only samples still counts as empty, with the samples hint', (t) async {
  // 种一个作品，并把它的 id 写进 sampleProjectIds
  // → 心形卡片和「先玩玩示例作品 ↓」都在，sample-badge-<id> 也在
});

testWidgets('an own work hides the heart card', (t) async { ... });

testWidgets('BeadHeart skips its animation when animations are disabled', (t) async {
  // MediaQuery(disableAnimations: true) 下，第一帧就是最终状态：pump 一次后不再有 transientCallbacks
});

testWidgets('home does not overflow at text scale 1.3', (t) async {
  // MediaQuery(textScaler: TextScaler.linear(1.3)) 下，有作品和空状态两种情况都没有 FlutterError
});
```

同时修改现有测试：把查找「新建」改成查找新文案（或沿用的 Key），把「还没有作品」改成新文案。

- [ ] **第 2 步：运行，确认失败**

- [ ] **第 3 步：实现**

- [ ] **第 4 步：运行通过**，然后跑全量测试和静态检查。

- [ ] **第 5 步：提交** `feat(home): candy navigation, home cards and bead-heart empty state`

---

### Task 6: 示例作品

**文件：**
- 新建：
  - `tool/samples/draw_samples.py`：内容来自脑暴阶段的草图脚本（`/private/tmp/claude-501/s/845498855202/draw_samples.py`），输出 1000×1000 的 `owl.png` 和 `kitten.png`；
  - `tool/samples/make_samples.dart`：离线脚本；
  - `assets/samples/owl.png`、`assets/samples/kitten.png`：600 px；
  - `assets/samples/owl.grid`、`assets/samples/kitten.grid`：`encodeGrid` 的格式；
  - `assets/samples/samples.json`：每件示例的名字、文件名和设置；
  - `lib/features/samples/sample_seeder.dart`。
- 修改：`pubspec.yaml`（登记 assets）、`lib/app/providers.dart`、`test/helpers/app_harness.dart`。
- 测试：`test/features/sample_seeder_test.dart`

**接口：**
- `make_samples.dart` 用 `dart run tool/samples/make_samples.dart` 运行，步骤：
  - 用 `package:image` 解码 PNG 得到 `RgbaImage`；
  - 读 `assets/palettes/mard-221.json`；
  - 运行 `Pipeline().run(PipelineInput(...))`，参数为 52×52、`ProcessParams` 用卡通预设、`Composition()` 默认值；
  - 写出 `.grid` 和 `samples.json`。
- `samples.json` 的格式：

```json
[{"name":"猫头鹰","source":"owl.png","grid":"owl.grid",
  "paletteId":"mard-221","boardPegs":52,"cols":1,"rows":1}]
```

  第二件是「小猫」，对应 `kitten.png` 和 `kitten.grid`。
- `Future<void> seedSamples({required ProjectStore store, required AssetBundle bundle, required Future<Palette> Function(String id) palette, required AppFlags flags})`：
  - `samplesSeeded` 已经存在时直接返回。
  - 否则按顺序建作品。`sourcePng` 用资源里的 PNG 原样，`thumbnailPng` 用任务 3 的函数，`params` 用卡通预设，`composition` 用默认值。
  - 两件都成功后，写入 `sampleProjectIds=<id1>,<id2>` 和 `samplesSeeded=1`。
  - 任何一步失败：删掉本次已经建好的示例作品，不写任何标记，把错误吞掉并用 `debugPrint` 记录。
- `startupTasksProvider`（和任务 4 共用）：
  - 生产环境里，首帧之后先建示例，再迁移缩略图；
  - `TestEnv` 默认把它覆盖成什么都不做；
  - `TestEnv(seedSamples: true)` 时启用。

- [ ] **第 1 步：** 运行 `python3 tool/samples/draw_samples.py assets/samples/src`（`src` 目录只放在本地，不提交）。缩到 600 px 后存进 `assets/samples/`，再运行 `make_samples.dart`。

  确认：`du -ch assets/samples/*` 合计不超过 300 KB。

- [ ] **第 2 步：写会失败的测试**

```dart
test('seeds 猫头鹰 and 小猫 once, recording their ids', () async {
  await seedSamples(...);
  final all = await store.watchAll().first;
  expect(all.map((p) => p.name), containsAll(['猫头鹰', '小猫']));
  expect(await flags.read(kSamplesSeeded), '1');
  expect(await flags.read(kSampleProjectIds), '${ids[0]},${ids[1]}');
  await seedSamples(...);                       // 第二次
  expect((await store.watchAll().first).length, 2);
});

test('deleted samples do not come back', () async { ... });

test('a missing asset leaves no project and no flag', () async {
  // bundle 缺 kitten.grid → 作品数为 0，samplesSeeded 为 null，不抛异常
});

test('sample grids are 52×52 and use the bundled palette', () async { ... });
```

- [ ] **第 3 步：运行，确认失败**

- [ ] **第 4 步：实现**

- [ ] **第 5 步：运行通过**，然后跑全量测试和静态检查。

- [ ] **第 6 步：提交** `feat(samples): owl and kitten sample works seeded on first launch`

---

### Task 7: 新建流程页面换装（导入、去背景、尺寸、生成）

**文件：**
- 修改：
  - `lib/features/import/import_page.dart`
  - `lib/features/import/background_page.dart`
  - `lib/features/generate/size_page.dart`
  - `lib/features/generate/generate_page.dart`
  - `lib/features/generate/param_panel.dart`
  - `lib/features/generate/composition_preview.dart`
- 测试：现有测试保持通过。查找方式需要调整的只改查找，例如 `find.byType(FilledButton)` 改成 `find.byType(CandyButton)`。

**接口：**
- 消费：`CandyButton`、`CandyCard`、`CandyGroup`、`PegboardBackground`；主题已经覆盖了选择标签、滑块和开关。
- 各页的变化按设计文档 §5.3：
  - 来源卡片用 `CandyCard`；
  - 工具和分段选项用选择标签；
  - 底部按钮用 `CandyButton`；
  - 预览框圆角 20；
  - 参数面板分组放进卡片。

- [ ] **第 1 步：** 每页先在测试里加一条视觉断言：主按钮是 `CandyButton`，例如尺寸页的「下一步」、生成页的「保存」。运行，确认失败。
- [ ] **第 2 步：** 改这几页。
- [ ] **第 3 步：** 跑全量测试和静态检查。在 macOS 上 `flutter run -d macos` 走一遍新建流程，看有没有溢出或错位。
- [ ] **第 4 步：提交** `feat(candy): restyle import, background, size and generate pages`

---

### Task 8: 生成页的豆子图纸与冒出动画

**文件：**
- 修改：`lib/features/generate/compare_view.dart`、`lib/features/generate/generate_page.dart`
- 测试：修改 `test/features/generate_page_test.dart`，新建 `test/features/compare_view_test.dart`

**接口：**
- 消费：任务 3 的 `renderBeadImage`。
- 产出：
  - `CompareView` 的图纸一侧改为接收豆子图：生成页拿到网格后，调用 `renderBeadImage(grid, palette, cellPx: max(4, min(24, 960 ~/ max(w,h))))` 得到图片再传进来。原图一侧不变。
  - `CompareView` 新增参数 `bool reveal`：为 true 时，图纸一侧按行做揭开动画：
    - 一行一行从上到下出现，每一行用缩放 0→1 的遮罩；
    - 总时长 600 ms；
    - 超过 120 行时按每 8 行一组；
    - 动画期间页面照常响应，不禁用任何按钮。
  - 生成页的规则：
    - 第一次拿到结果时 `reveal: true`；
    - 改参数重新生成时 `reveal: false`，只做 150 ms 淡入；
    - `disableAnimations` 时不做任何动画。

- [ ] **第 1 步：写会失败的测试**

```dart
testWidgets('first result reveals row by row, buttons stay enabled', (t) async {
  // 生成完 pump 100 ms：图纸下半部分还是背景色；「保存」可以点
  // pump 到 700 ms：整张图都已出现
});

testWidgets('regenerating fades instead of revealing', (t) async { ... });

testWidgets('no animation when animations are disabled', (t) async { ... });

testWidgets('the pattern side shows beads', (t) async {
  // 探测一颗豆子的角落是卡片色、中心是豆色
});
```

- [ ] **第 2 步：运行，确认失败**
- [ ] **第 3 步：实现**
- [ ] **第 4 步：运行通过**，然后跑全量测试和静态检查。
- [ ] **第 5 步：提交** `feat(generate): bead pattern preview with a row-by-row reveal`

---

### Task 9: 作品页、分板、编辑器、拼豆模式换装，加拼完庆祝

**文件：**
- 修改：
  - `lib/features/project/project_page.dart`
  - `lib/features/project/usage_page.dart`
  - `lib/features/editor/editor_page.dart`
  - `lib/features/bead/bead_mode_page.dart`
- 新建：`lib/features/bead/board_celebration.dart`
- 测试：修改现有测试，新建 `test/features/board_celebration_test.dart`

**接口：**
- 消费：`BeadArtView`、`CandyCard`、`CandyButton`、`pixelFont`。
- 页面：
  - **作品页**：全图预览用 `BeadArtView`；分板总览中每块板是一张小 `CandyCard`，内容为 `BeadArtView(region: rectOf(board))` 加编号。
  - **用量**：「够」用 `candyMint` 角标，「缺」用 `brandSoft` 角标，角标上的文字用 `ink`。
  - **用量清单**：每种颜色前是一颗单豆（`paintBeads` 画 1×1），数量用 `.pixel`。
  - **编辑器**：画布不动；工具条、当前颜色、开关做成选择标签和卡片。
  - **拼豆模式**：画布不动；颜色选择标签选中时用 `brandSoft` 描边；标题里的百分比用 `.pixel`。
- `BoardCelebration`：
  - 显示方法：`static Future<void> show(BuildContext context, {required String title, required int beads, required VoidCallback onNext, bool hasNext = true})`。
  - 落豆：`beads` 颗彩色豆子，颜色从 `brandSoft`、`candyYellow`、`candyMint`、`candySky` 里随机；从屏幕上方落下，带一次弹跳，1.5 s 内落出屏幕。
  - 中间一张 `CandyCard`，标题 `title`，下面是「下一块」（`CandyButton` 主按钮，`hasNext` 为 false 时不显示）和「留在这里」（次按钮）。
  - `disableAnimations` 时只显示卡片，不落豆。
- 拼豆模式的触发规则：
  - 只在本次页面会话中「已拼数 < 总数 → 已拼数 == 总数」，**并且总数 > 0** 时触发；
  - 用一个 `Set<String>` 记住庆祝过的板，同一块板只庆祝一次。
  - 单块板完成：标题「$board 拼完啦！」，40 颗豆。
  - 全部板都完成：标题「整幅作品完成！」，80 颗豆，不显示「下一块」。

- [ ] **第 1 步：写会失败的测试**

```dart
testWidgets('finishing a board celebrates once', (t) async {
  // 一块 2 颗豆的板：点第一颗 → 没有庆祝；点第二颗 → 出现「A1 拼完啦！」
  // 点「留在这里」关闭；撤销再点回来 → 不再出现
});

testWidgets('finishing the last board says the whole work is done', (t) async {
  // 两块板都拼完 → 「整幅作品完成！」，没有「下一块」
});

testWidgets('an empty board never celebrates', (t) async {
  // 打开一块空板（percentOf 为 100）→ 没有庆祝卡片
});

testWidgets('「下一块」 moves to the next board', (t) async { ... });

testWidgets('no falling beads when animations are disabled', (t) async { ... });

testWidgets('board overview draws each board with BeadArtView', (t) async { ... });
```

- [ ] **第 2 步：运行，确认失败**
- [ ] **第 3 步：实现**
- [ ] **第 4 步：运行通过**，然后跑全量测试和静态检查。
- [ ] **第 5 步：提交** `feat(candy): restyle project, editor and bead mode; celebrate finished boards`

---

### Task 10: 导出、库存、设置、关于、色值修正换装

**文件：**
- 修改：
  - `lib/features/export/export_page.dart`
  - `lib/features/inventory/inventory_page.dart`
  - `lib/features/settings/settings_page.dart`
  - `lib/features/settings/about_page.dart`
  - `lib/features/settings/color_overrides_page.dart`
- 测试：现有测试保持通过，查找方式需要调整的只改查找。

**接口：**
- 消费：`CandyGroup`、`CandyCard`、`paintBeads` 的单豆画法。
- 页面：
  - **设置**：用 `CandyGroup` 替换 `_Section` / `_Item` 的写法，标题和行文字不变。
  - **导出**：各个操作分组放进 `CandyGroup`；PNG / JPG 格式选择用选择标签。
  - **库存**：搜索框为白底、圆角 14；每行前面是一颗单豆；拥有时显示 `brand` 色勾选。

- [ ] **第 1 步：** 加一条视觉断言，例如设置页有 3 个以上的 `CandyGroup`、库存行有单豆。运行，确认失败。
- [ ] **第 2 步：** 改这几页。
- [ ] **第 3 步：** 跑全量测试和静态检查。
- [ ] **第 4 步：提交** `feat(candy): restyle export, inventory and settings pages`

---

### Task 11: 人工验收截图

- [ ] **第 1 步：** 在 macOS 上用 debug 版运行，用一个全新的数据目录，走完以下页面，各截一张图：
  - 首次打开的首页（心形 + 示例作品）；
  - 有作品的首页；
  - 新建流程的四页；
  - 生成页动画结束后；
  - 作品页和分板总览；
  - 编辑器；
  - 拼豆模式和庆祝；
  - 导出；
  - 库存；
  - 设置。
- [ ] **第 2 步：** 编出 release APK 装到手机上（手机要用 USB 连上），截首页和拼豆模式。
- [ ] **第 3 步：** 把截图放进 `.superpowers/brainstorm/` 的对比页，交给用户看。不提交截图。

---

## 自查记录

- **设计文档覆盖**：每一节都有对应任务：
  - §5.1 → 任务 1
  - §5.2 → 任务 2、3、5、9
  - §5.3 → 任务 5、7、9、10
  - §5.4 A → 任务 5、6
  - §5.4 B → 任务 8
  - §5.4 C → 任务 9
  - §5.5 → 任务 3、4
  - §5.6 → 各任务的测试和任务 11
- **类型一致**：
  - `AppFlags`、`kSamplesSeeded`、`kSampleProjectIds`、`kThumbStyle` 在任务 4 定义，任务 5、6 使用；
  - `startupTasksProvider` 在任务 4 定义，任务 6 接入；
  - `thumbnailPng` 签名不变；
  - `renderBeadImage` 在任务 3 定义，任务 8 使用；
  - `paintBeads` 在任务 3 定义，任务 9、10 使用。
