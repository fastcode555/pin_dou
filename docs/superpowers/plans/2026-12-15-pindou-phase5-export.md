# 拼豆 App 第五阶段：导出（F9）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把作品导出为 1:1 打印 PDF（校准标尺、每 13 格粗线、拼接线、全图缩略图、用量清单）、带色号的高清 PNG 和用量清单文本，支持镜像，可以直接打印或分享。

**Architecture:**
- 打印页面的几何计算是纯 Dart，放在 `lib/core/boards/print_sheets.dart`：在第一阶段 `planPrint` 的基础上加入镜像映射、网格在纸上的位置、13 格粗线和拼接边。
- PDF 用 `pdf` 包在 features 层绘制，代码不依赖 Flutter，可以放进 `Isolate.run`。中文用随包附带的 DroidSansFallback（Apache-2.0）作 fallback 字体，拉丁字母和数字用内置 Helvetica。
- PNG 用 dart:ui Canvas 绘制。
- 分享和打印都经过 `ExportSink` 抽象（share_plus + printing），测试里换成假的实现。
- 作品页加「导出」入口，新增路由 `/projects/:id/export`。

**Tech Stack:** Flutter 3.27.2 / Dart 3.6.1（fvm）、flutter_riverpod 2.6.1、go_router 16.1.0、pdf 3.12.0、printing 5.14.3、share_plus 11.1.0、flutter_tailwind（本地路径依赖）。

**Spec:** `docs/superpowers/specs/2026-12-14-pindou-app-design.md`（5 F9、8.2、8.3）；路线图 `docs/superpowers/plans/2026-12-14-pindou-roadmap.md` 第 5 阶段。

## Global Constraints

**代码与界面**
- `lib/core/**` 是纯 Dart：不引入 `package:flutter`、`dart:ui`、`dart:io`。
- UI 用 flutter_tailwind 链式 API。Material 控件（IconButton、ChoiceChip、ListTile、SwitchListTile、SnackBar）、SafeArea、ListView 按项目惯例直接使用。
- 所有界面文案用简体中文。
- BeadGrid 格值：0 表示空格，n 表示色卡下标 + 1。

**打印规则（来自设计文档 8.2 / 8.3）**
- 钉距取设置里的 `pitchMm`（默认 2.6mm，可按「52 钉长度 ÷ 51」校准）。纸张默认取设置里的 `paper`（A4/A3）。
- 每页带一条 10cm 校准标尺，以及提示「请以 100% 实际大小打印」。
- 分页：
  - 52 板：A4 一页。
  - 78 板：A3 一页；A4 两页。
  - 104 板：A3 一页；A4 四页（2×2）。
  - 切页处标拼接线。
- 每格印色号（小字）和色块；每 13 格画粗线。
- PDF 末尾附全图缩略图（标注板编号）和用量清单。
- 镜像就是左右翻转，默认关。

**依赖**
- 依赖写死精确版本：`pdf: 3.12.0`、`printing: 5.14.3`、`share_plus: 11.1.0`。
- 不能用更高版本的原因：项目是 Flutter 3.27.2 + Kotlin 插件 1.8.22，而 pdf 3.13、printing 5.15 要求 Dart ≥ 3.12 / Flutter ≥ 3.41，share_plus 12 的 Android 代码需要 Kotlin 2.2。

**网络与构建**
- pub 走镜像：`PUB_HOSTED_URL=https://pub.flutter-io.cn FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`。之后把 `pubspec.lock` 里的地址改回 `https://pub.dev`，并 `touch .dart_tool/package_config.json .dart_tool/package_graph.json`。
- 测试和 analyze 都加 `--no-pub`。
- Android 用 `./gradlew assembleDebug --init-script <阿里云 init 脚本>` 构建。
- iOS 用 `GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.version GIT_CONFIG_VALUE_0=HTTP/1.1 pod install`。

## Review Focus

1. **1:1 尺寸。** 每格边长等于设置里的钉距（例如校准后的 2.65mm），页面正好是 A4/A3，不做「适合页面」缩放。→ Task 1 `cells are the calibrated pitch`；Task 2 `pages are A4 in points`
2. **大作品。** 3×3 块 104 板在 A4 上是 36 页图纸，导出要能完成且不卡界面（PDF 在 Isolate 里生成）；整图 PNG 边长不超过 4096px。→ Task 2 `a 3×3 project of 104 boards on A4 has 36 board pages`；Task 3 `whole-pattern PNG stays within 4096 px`
3. **中文。** 作品名和提示都是中文，PDF 里要内嵌字体显示汉字，不能出现方框或崩溃；作品名含 `/`、`:` 等字符时，文件名不能出错。→ Task 2 `Chinese text embeds the bundled font`；Task 4 `file names drop characters that break paths`
4. **镜像。**
   - 每块板左右翻转。
   - 切页的板，页序跟着翻：第一页是翻转后的左半边，也就是原来右半边的镜像。
   - 缩略图整体翻转，板号跟着板走。

   → Task 1 `mirrored split board starts from the board's right edge`
5. **空板与空图。**
   - 全空的板不出 PDF 页，也不出单板 PNG；缩略图页注明哪些板是空的。
   - 整个图纸为空时，导出按钮不可用并给出提示。

   → Task 1 `empty boards are skipped`；Task 5 `an empty pattern cannot be exported`

---

### Task 1: 打印页面几何（纯 Dart）

**Files:**
- Create: `lib/core/boards/print_sheets.dart`
- Test: `test/core/boards/print_sheets_test.dart`

**Interfaces:**
- Consumes: `planPrint`、`Paper`、`PrintTile`（`lib/core/boards/print_plan.dart`）；`BoardLayout`；`BeadGrid` / `GridRect`
- Produces:
```dart
const double printMarginMm = 10;  // 与 planPrint 默认值一致
const double printHeaderMm = 20;

/// 一页打印纸上的一块板（或其一部分），按印出来的样子描述。
class PrintSheet {
  final String board;          // 'A1'
  final int part;              // 0 起，按印出来的左→右、上→下
  final int partsX, partsY;
  final int columns, rows;     // 本页格数
  final int boardColumn, boardRow; // 本页第一格在板内（印出来的坐标）的列/行
  final double leftMm, topMm;  // 网格左上角到纸张左上角
  final double cellMm;         // = 钉距
  final bool mirrored;
  int sourceX(int column);     // 本页第 column 列对应的全图格 x
  int sourceY(int row);
  bool boldColumnLine(int b);  // 第 b 条竖线（0..columns）是否为 13 格粗线（含板边）
  bool boldRowLine(int b);
  bool get joinsLeft; bool get joinsRight; bool get joinsAbove; bool get joinsBelow;
  String get label;            // 只有一页时为 'A1'，否则 'A1-1'、'A1-2'…
}

List<PrintSheet> planSheets(BoardLayout layout, Paper paper,
    {required double pitchMm, bool mirrored = false, Set<String> skip = const {}});

/// 没有任何豆子的板。
Set<String> emptyBoards(BeadGrid g, BoardLayout layout);
```
- 网格在可打印宽度内水平居中：`leftMm = margin + (paper.widthMm − 2·margin − columns·pitch) / 2`；`topMm = margin + header`。
- 镜像时，印出来的板内列 `bx` 对应原板列 `pegs − 1 − bx`，所以切页板的第一页取自原板右侧。
- 粗线判断用印出来的板内坐标：`(boardColumn + b) % 13 == 0`。52、78、104 都是 13 的倍数，所以镜像后粗线位置不变。

- [ ] **Step 1: Write the failing tests**

```dart
test('one A4 sheet per 52 board', ...);
// 52 钉 2×1，A4，钉距 2.6：
//   labels == ['A1', 'A2']；columns == rows == 52；cellMm == 2.6；
//   leftMm ≈ 37.4；topMm == 30。
test('cells are the calibrated pitch', ...);
// 钉距 2.65：cellMm == 2.65；leftMm ≈ (210 − 137.8) / 2 = 36.1。
test('78 boards split in two on A4 with join edges', ...);
// labels ['A1-1', 'A1-2']；columns [39, 39]；rows 78；
// 第 0 页 joinsRight 且不 joinsLeft；第 1 页 joinsLeft；第 1 页 sourceX(0) == 39。
test('104 boards split 2×2 on A4 and fit one A3 page', ...);
// A4：4 页，每页 52×52，第 3 页 joinsLeft 且 joinsAbove。
// A3：1 页 104×104。
test("mirrored split board starts from the board's right edge", ...);
// 78 钉 1×1，A4，镜像：
//   第 0 页 sourceX(0) == 77，sourceX(38) == 39；第 1 页 sourceX(0) == 38。
// 52 钉 2×1，镜像：A2 的 sourceX(0) == 52 + 51。
test('bold lines every 13 cells from the board edge', ...);
// 78 钉 A4 第 1 页（boardColumn 39）：
//   boldColumnLine(0)、boldColumnLine(13) 为 true，boldColumnLine(1) 为 false；
//   boldRowLine(26) 为 true。
test('empty boards are skipped', ...);
// 52 钉 2×1，只有 A1 有豆：emptyBoards == {'A2'}；
// planSheets(skip: {'A2'}) 只剩 A1 的页。
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test --no-pub test/core/boards/print_sheets_test.dart`
Expected: FAIL（`print_sheets.dart` 不存在）

- [ ] **Step 3: Implement `planSheets`、`emptyBoards`、`PrintSheet`**，在 `planPrint` 的基础上实现。

- [ ] **Step 4: Run them to verify they pass**

Run: `fvm flutter test --no-pub test/core/boards/`
Expected: All tests passed

- [ ] **Step 5: Commit**

```bash
git add lib/core test/core
git commit -m "feat(core): print sheets with pitch, mirroring, 13-cell lines and join edges"
```

---

### Task 2: 依赖、中文字体与 PDF

**Files:**
- Modify: `pubspec.yaml`、`pubspec.lock`
  - 加入 `pdf: 3.12.0`、`printing: 5.14.3`、`share_plus: 11.1.0`；
  - assets 加 `assets/fonts/`。
- Create:
  - `assets/fonts/DroidSansFallback.ttf`（从 `~/Library/Android/sdk/platforms/android-28/data/fonts/` 复制，Apache-2.0）；
  - `assets/fonts/LICENSE-DroidSansFallback.txt`（Apache License 2.0 全文）；
  - `lib/features/export/pattern_pdf.dart`。
- Test: `test/features/export/pattern_pdf_test.dart`

**Interfaces:**
- Consumes: Task 1 的 `planSheets`、`emptyBoards`；`usageRows`；`formatThousands`、`formatBoardSummary`
- Produces:
```dart
class PdfRequest {
  final BeadGrid grid; final Palette palette; final BoardLayout layout;
  final Paper paper; final double pitchMm; final double shrinkPct; final bool mirrored;
  final String title;       // 作品名
  final Uint8List cjkFont;  // assets/fonts/DroidSansFallback.ttf
  final bool compress;      // 默认 true；测试传 false 以便检查内容
}
/// 纯 Dart，可以在 Isolate.run 里调用。
Future<Uint8List> buildPatternPdf(PdfRequest r);
```

**页面内容：**
- **图纸页**：每个 `PrintSheet` 一页，页面尺寸为 `paper`，页边距为 0，所有位置按 mm 换算成 pt。
  - 页眉第一行：左边「作品名 · label」，右边「请以 100% 实际大小打印」。
  - 页眉第二行：10cm 标尺。
    - 一条 100mm 的线；
    - 每 1mm 一条刻度，长 1.5mm；每 5mm 一条，长 2.5mm；每 10mm 一条，长 3.5mm；
    - 刻度下标 0–10，末尾标「cm」。
  - 网格：
    - 非空格填充色卡颜色，居中印色号：Helvetica，字号约为格边长的 0.36；luma > 150 用深色字，否则用白字（与图纸视口一致）。
    - 空格保持白色，不印色号。
    - 细格线 0.1mm、#BBBBBB；13 格粗线 0.35mm、#333333；板边 0.5mm、黑色。
  - 拼接边：
    - 沿网格边画一条虚线，向页边距里延伸 6mm；
    - 旁边印「沿此线拼接 A1-2」（写相邻那一页的 label）。
  - 页脚：「第 n / N 页」。
- **缩略图页**：
  - 标题为「全图 · 板阵摘要」，镜像时追加「· 镜像」；
  - 全图按比例缩放，铺满可打印区域，画出板线，每块板中央写板号；
  - 镜像时整图翻转，板号跟着板走；
  - 有空板时注明「空板（未打印）：A3、B3」。
- **用量页**：
  - 标题「用量清单 · 共 N 颗 · M 种颜色」；
  - 每行为色块、色号、`×N`（千分位），按 `usageRows` 的顺序；
  - 用 `pw.MultiPage` 分页。
- **字体**：页眉、页脚、缩略图页、用量页的文字用 `TextStyle(font: Helvetica, fontFallback: [DroidSansFallback])`；格内色号只有 ASCII，直接用 Helvetica 低层绘制。
- **性能**：格子用 `PdfGraphics` 低层绘制（`pw.CustomPaint`），不要每格一个 widget。

- [ ] **Step 1: Add the dependencies and the font**

```bash
PUB_HOSTED_URL=https://pub.flutter-io.cn FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn fvm flutter pub add pdf:3.12.0 printing:5.14.3 share_plus:11.1.0
sed -i '' 's#https://pub.flutter-io.cn#https://pub.dev#g' pubspec.lock
touch .dart_tool/package_config.json .dart_tool/package_graph.json
```

pubspec 里三个依赖必须是精确版本（不带 `^`）。

- [ ] **Step 2: Write the failing tests**

测试从磁盘读字体：`File('assets/fonts/DroidSansFallback.ttf').readAsBytesSync()`。PDF 用 `compress: false` 生成。页数用 `RegExp(r'/Type\s*/Page[^s]')` 计数。

```dart
test('one page per board sheet plus thumbnail and usage', ...);
// 52 钉 2×1、两种颜色：4 页；以 '%PDF' 开头。
test('pages are A4 in points', ...);
// MediaBox 宽 ≈ 595.28、高 ≈ 841.89（误差 0.01）。
test('A3 puts a 104 board on one page', ...);
// 104 钉 1×1，A3：3 页，MediaBox ≈ 841.89 × 1190.55。
test('a 3×3 project of 104 boards on A4 has 36 board pages', ...);
// 总页数 = 36 + 1 + 用量页数（颜色少时为 1）。
test('Chinese text embeds the bundled font', ...);
// 输出里包含 '/FontFile2'。
test('empty boards get no pages', ...);
// 52 钉 2×1，只有 A1 有豆：3 页。
```

- [ ] **Step 3: Run them to verify they fail**

Run: `fvm flutter test --no-pub test/features/export/pattern_pdf_test.dart`
Expected: FAIL

- [ ] **Step 4: Implement `buildPatternPdf`**

- [ ] **Step 5: Run them to verify they pass**

Run: `fvm flutter test --no-pub test/features/export/pattern_pdf_test.dart`
Expected: All tests passed

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml pubspec.lock assets/fonts lib test
git commit -m "feat(export): 1:1 pattern PDF with ruler, 13-cell lines, join edges, overview and usage"
```

---

### Task 3: 高清 PNG

**Files:**
- Create: `lib/features/export/pattern_png.dart`
- Test: `test/features/export/pattern_png_test.dart`

**Interfaces:**
- Consumes: `BeadGrid`、`GridRect`、`Palette`
- Produces:
```dart
const int maxPngSide = 4096;
/// 整图每格像素：在 4096 以内尽量大，并限制在 4..40。
int wholePatternCellPx(int columns, int rows);
Future<Uint8List> renderPatternPng({required BeadGrid grid, required Palette palette,
    required GridRect region, required int cellPx, bool mirrored = false,
    int boardEvery = 0, String? title});
```

**绘制规则：**
- 白底；四周留 1 格宽的边。
- 有 `title` 时，顶部加 48px 标题条。
- 格子按色卡颜色填充。
- `cellPx ≥ 18` 时印色号：字号为格边长的 0.38，深/浅字规则与视口一致。
- 线条：
  - `cellPx ≥ 8` 时画 1px 浅灰格线；
  - 每 13 格画 2px 深色线；
  - `boardEvery > 0` 时画 3px 板线；
  - 外框。
- 镜像时整块区域左右翻转。

- [ ] **Step 1: Write the failing tests**（widget 测试；`toImage` 和解码都放在 `runAsync` 里，用 `decodeImageFromList` 读回）

```dart
testWidgets('board PNG is 32 px per cell plus margins and title', ...);
// 52×52、cellPx 32、有 title：宽 == 54·32，高 == 54·32 + 48。
testWidgets('cells are filled with their color', ...);
// 格 (0,0) 左上角往内 (+4,+4) 处的像素等于 A1 的 ARGB。
testWidgets('mirrored PNG starts from the right', ...);
// 原格 (0,0) 的颜色出现在最后一列格子里。
test('whole-pattern PNG stays within 4096 px', ...);
// wholePatternCellPx(312, 312)·(312 + 2) ≤ 4096；wholePatternCellPx(52, 52) == 40。
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test --no-pub test/features/export/pattern_png_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run them to verify they pass**

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(export): pattern PNG with codes, 13-cell and board lines, mirroring"
```

---

### Task 4: 分享 / 打印出口与用量清单文本

**Files:**
- Create:
  - `lib/features/export/export_sink.dart`
  - `lib/features/export/usage_text.dart`
- Modify:
  - `test/helpers/app_harness.dart`：加 `FakeExportSink`，即 `TestEnv.exports`，并默认覆盖 `exportSinkProvider`。
  - `ios/Runner/Info.plist`：加 `NSPhotoLibraryAddUsageDescription`，文案「把导出的图纸存到相册」。在分享面板里点「存储图像」时 iOS 需要这一项。
- Test:
  - `test/features/export/usage_text_test.dart`
  - `test/features/export/export_names_test.dart`

**Interfaces:**
- Consumes: `UsageRow`；`formatThousands`、`formatBoardSummary`
- Produces:
```dart
class ExportFile { final String name; final String mimeType; final Uint8List bytes; }
abstract class ExportSink {
  Future<void> share(List<ExportFile> files);
  Future<void> shareText(String text);
  Future<void> printPdf(ExportFile pdf);
}
/// 先清空 <临时目录>/export/，再把文件写进去：
/// share 用 SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: …)]))，
/// shareText 用 ShareParams(text: …)，
/// printPdf 用 Printing.layoutPdf(onLayout: (_) async => bytes, name: …)。
class SystemExportSink implements ExportSink { ... }
final exportSinkProvider = Provider<ExportSink>((_) => SystemExportSink());

/// 'a/b:c' + '图纸' + 'pdf' → 'a_b_c-图纸.pdf'。
/// 把 / \ : * ? " < > | 和控制字符换成 _，再去掉首尾空白；名字为空时用「拼豆图纸」。
String exportFileName(String projectName, String part, String ext);

/// 第 1 行：作品名。
/// 第 2 行：板阵摘要 · 共 N 颗 · M 种颜色。
/// 之后每行：`色号 ×数量`（千分位）。
String usageText({required String title, required String boardSummary, required List<UsageRow> rows});

class FakeExportSink implements ExportSink {   // test/helpers/app_harness.dart
  final shared = <List<ExportFile>>[]; final texts = <String>[]; final printed = <ExportFile>[];
}
```

- [ ] **Step 1: Write the failing tests**

```dart
test('usage text lists colors by count', ...);
// 结果为 '测试作品\n2×1 块 · 52 钉 · …\n…'。
// 精确断言后两部分：第 2 行以「 · 共 8 颗 · 2 种颜色」结尾；之后是 'A1 ×5'、'H7 ×3'。
test('file names drop characters that break paths', ...);
// exportFileName('a/b:c', '图纸', 'pdf') == 'a_b_c-图纸.pdf'
// exportFileName('  ', 'A1', 'png') == '拼豆图纸-A1.png'
```

- [ ] **Step 2: Run them to verify they fail**

- [ ] **Step 3: Implement**；`SystemExportSink` 是平台代码，不写单测，靠 Task 5 的原生构建和真机冒烟验证。

- [ ] **Step 4: Run them to verify they pass**

- [ ] **Step 5: Commit**

```bash
git add lib test ios/Runner/Info.plist
git commit -m "feat(export): share and print sink, usage list text, safe file names"
```

---

### Task 5: 导出页与入口

**Files:**
- Create: `lib/features/export/export_page.dart`
- Modify:
  - `lib/app/router.dart`：`/projects/:id` 下加子路由 `export`，用 rootKey。
  - `lib/features/project/project_page.dart`：AppBar 加 IconButton，key `export`、tooltip「导出」、图标 `Icons.ios_share`，点了 `push('/projects/$id/export')`。
- Test:
  - `test/features/export/export_page_test.dart`
  - `test/features/project_page_test.dart` 加一条

**Interfaces:**
- Consumes: Task 1–4；`ProjectLoader`；`settingsProvider`
- Produces: `ExportPage(projectId)`（key `page-export`）

**UI：**
- **AppBar**：「导出」。
- **选项**：
  - `SwitchListTile`「镜像（左右翻转）」，key `export-mirror`，默认关。
  - 纸张 ChoiceChip：`paper-a4` / `paper-a3`，默认取设置。
  - 说明：「钉距 2.60 mm · N 页图纸 + 缩略图和用量清单」，其中 N = `planSheets(..., skip: emptyBoards(...)).length`。
- **操作**（ListTile）：忙时全部不可点，并显示进度条。
  - 「打印」，key `export-print`：生成 PDF → `printPdf`。
  - 「分享 PDF」，key `export-pdf`：生成 PDF → `share([pdf])`。
  - 「分享整张图 PNG」，key `export-png`：每格像素用 `wholePatternCellPx`，`boardEvery = pegs`。
  - 「分享每块板 PNG」，key `export-board-pngs`：每格 32px，跳过空板。
  - 「复制用量清单」，key `export-copy-usage`：`Clipboard.setData`，然后 SnackBar「已复制用量清单」。
  - 「分享用量清单」，key `export-share-usage`：`shareText`。
- **生成**：
  - PDF 用 `Isolate.run(() => buildPatternPdf(req))`；字体从 `rootBundle.load('assets/fonts/DroidSansFallback.ttf')` 读取。
  - 文件名：`exportFileName(name, '图纸', 'pdf')`、`exportFileName(name, '全图', 'png')`、`exportFileName(name, board, 'png')`。
- **出错**：SnackBar「导出失败：$e」。
- **空图**：PDF、PNG 四个操作不可点，并显示「图纸是空的，没有可导出的内容」；用量清单的两个操作仍然可用。

- [ ] **Step 1: Write the failing tests**

用 `seedProject` 播种，`env.exports` 是 `FakeExportSink`。

```dart
testWidgets('sharing the PDF sends one PDF named after the project', ...);
// 名字 '测试作品-图纸.pdf'，mimeType 'application/pdf'，字节以 '%PDF' 开头。
testWidgets('print sends the PDF to the printer', ...);
testWidgets('the page count follows the paper', ...);
// 104 钉 1×1：A4 显示「4 页图纸」，点 paper-a3 后显示「1 页图纸」。
testWidgets('board PNGs are one per non-empty board', ...);
// 52 钉 2×1，A2 全空：只有一个文件 '测试作品-A1.png'。
testWidgets('the whole pattern is shared as one PNG', ...);
testWidgets('copying the usage list puts it on the clipboard', ...);
// 拦截 SystemChannels.platform 的 Clipboard.setData。
testWidgets('an empty pattern cannot be exported', ...);
// export-pdf 不可点，并显示提示文案。
// project_page_test：
testWidgets('export opens the export page', ...);
// 检查推出来的 ExportPage.projectId。
```

- [ ] **Step 2: Run them to verify they fail**

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run the whole suite, then build both platforms**

Run:
```bash
perl -e 'alarm 600; exec @ARGV' fvm flutter test --no-pub && fvm flutter analyze --no-pub
cd android && FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn ./gradlew assembleDebug --init-script <阿里云 init 脚本> && cd ..
cd ios && GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.version GIT_CONFIG_VALUE_0=HTTP/1.1 pod install && cd ..
fvm flutter build ios --no-codesign --debug --no-pub
```

Expected:
- 测试全过，analyze 无问题；
- Android 输出 `BUILD SUCCESSFUL`；
- iOS 输出 `✓ Built build/ios/iphoneos/Runner.app`。

- [ ] **Step 5: Commit**

```bash
git add lib test ios/Podfile.lock ios/Runner.xcodeproj
git commit -m "feat(export): export page with print, PDF, PNG and usage list sharing"
```
