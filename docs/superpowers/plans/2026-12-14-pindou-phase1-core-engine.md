# 拼豆 App 阶段 1：核心引擎 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 建立 Flutter 项目，并完成不依赖 UI 的纯 Dart 核心引擎：色彩计算、色卡资源、图纸网格、图片→图纸流水线、分板与打印分页计算。

**Architecture:** `lib/core/` 下全部是纯 Dart（禁止 import `package:flutter/...`），每个处理步骤是一个独立的纯函数文件，由 `Pipeline` 串起来并缓存前处理结果。UI、存储、Isolate 调度不在本阶段。

**Tech Stack:** Flutter 3.27.2 / Dart 3.6.1（本机 fvm default），`flutter_test`，`flutter_lints`。核心层零第三方依赖。

**Spec:** `docs/superpowers/specs/2026-12-14-pindou-app-design.md`（路线图：`docs/superpowers/plans/2026-12-14-pindou-roadmap.md`）

## Global Constraints

- `lib/core/**` 不得 import `package:flutter/*` 或 `dart:ui`；只允许 `dart:core`、`dart:math`、`dart:typed_data`、`dart:convert`（`dart:io` 仅限 `tool/` 与测试）。
- 豆径固定 2.6mm；钉距默认 `2.6` mm；熨烫收缩默认 `2.5`%（设计 6.2 草图：104 格 ≈ 26.4cm）。
- 板型只有 52 / 78 / 104 钉；每边最多 6 / 4 / 3 块（≤ 312 格）。
- 工作分辨率 = 格数 × 4，长边上限 1248px。
- 颜色匹配一律用 ΔE2000（k-means 内部聚类允许用 Lab 欧氏距离加速）。
- 同输入同参数输出必须逐格一致（随机数固定种子 `42`）。
- BeadGrid 单元值：`0` = 空，`n` = 完整色卡 `colors[n-1]`（永远是完整色卡的索引，库存子集也映射回完整色卡）。
- 色卡数据来自 HansBug/pindou-color-data，固定 commit `178dafbc9e77d3de556550dbd058270200129186`，MIT，保留其 LICENSE。
- 测试命令统一 `flutter test <path>`；提交信息末尾加 `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`。

## Review Focus

1. **整张图被抠空 / 全透明**（去背景把主体也去掉了）→ 流水线返回全空网格，不抛异常（k-means 收到 0 个点）。→ Task 9、Task 11 各有测试。
2. **很小的源图**（如 20×20 表情包）放大到 104 格 → 构图要能放大，纯色块不被平均糊掉。→ Task 6 测试。
3. **极端宽高比**（10:1 全景）→ cover/contain 都正确；按宽度算板数时行数至少 1、超上限报错而不是崩溃。→ Task 6、Task 12 测试。
4. **颜色数 > 实际颜色数 / 库存子集只有 1 个颜色 / 子集为空** → 前两者正常出图，空子集抛 `ArgumentError`（由 UI 提示"库存里没有颜色"）。→ Task 3、Task 9 测试。
5. **最大尺寸 312×312** → 工作倍数自动降到 4（1248/312），性能达标。→ Task 11 测试。

---

## 文件结构

```
pubspec.yaml                         assets: assets/palettes/
assets/palettes/mard-221.json        转换后色卡
assets/palettes/mard-291.json
tool/palette_src/                    上游原始 JSON + LICENSE（固定 commit）
tool/convert_palettes.dart           上游 → 本 App 格式
lib/core/color/lab.dart              Lab、rgbToLab、deltaE2000、deltaE76Sq
lib/core/color/palette.dart          Palette、PaletteColor、parseHex
lib/core/color/matcher.dart          nearestIndex
lib/core/grid/bead_grid.dart         BeadGrid、GridRect
lib/core/imaging/raster.dart         RgbaImage、applyAlphaMask
lib/core/imaging/compose.dart        FitMode、Align、Composition、composeToWork
lib/core/imaging/adjust.dart         adjustColors
lib/core/imaging/bilateral.dart      Smoothing、bilateralFilter
lib/core/imaging/cells.dart          CellSamples、sampleCells
lib/core/imaging/kmeans.dart         kmeansLab
lib/core/imaging/quantize.dart       quantize（含抖动）
lib/core/imaging/cleanup.dart        removeOrphans
lib/core/imaging/outline.dart        addOutline
lib/core/imaging/params.dart         Preset、ProcessParams
lib/core/imaging/pipeline.dart       PipelineInput、Pipeline
lib/core/boards/board_layout.dart    BoardType、BoardLayout、boardId
lib/core/boards/sizing.dart          finishedSizeCm、layoutForWidth
lib/core/boards/print_plan.dart      Paper、PrintTile、planPrint
test/core/...                        与 lib/core 一一对应
```

---

### Task 1: 项目初始化

**Files:**
- Create: Flutter 项目（`/Users/barry/Code/github/pin_dou` 根目录）
- Modify: `analysis_options.yaml`
- Create: `.gitignore`（flutter create 生成）

- [ ] **Step 1: 初始化 git 并先提交已有文档**

```bash
cd /Users/barry/Code/github/pin_dou
git init -b main
git add docs && git commit -m "docs: add design spec and phase 1 plan"
```

- [ ] **Step 2: 创建 Flutter 项目（只要 iOS / Android）**

Run: `flutter create --org com.pindou --project-name pin_dou --platforms ios,android .`
Expected: `All done!`，已有 `docs/` 不受影响。

- [ ] **Step 3: 在 `analysis_options.yaml` 的 `linter.rules` 加 `prefer_const_constructors: true`、`always_declare_return_types: true`；删除 `test/widget_test.dart`（模板测试，后续阶段会写真正的 UI 测试）**

- [ ] **Step 4: 验证**

Run: `flutter analyze`
Expected: `No issues found!`（此时还没有测试，不跑 `flutter test`）。

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "chore: scaffold flutter project (ios, android)"
```

---

### Task 2: Lab 转换与 ΔE2000

**Files:**
- Create: `lib/core/color/lab.dart`
- Test: `test/core/color/lab_test.dart`

**Interfaces:**
- Produces:
  - `class Lab { final double l, a, b; const Lab(this.l, this.a, this.b); }`（实现 `==`/`hashCode`）
  - `Lab rgbToLab(int r, int g, int b)` — sRGB（0–255）→ CIE Lab，D65 白点
  - `double deltaE2000(Lab x, Lab y)` — CIEDE2000，kL=kC=kH=1
  - `double deltaE76Sq(Lab x, Lab y)` — 欧氏距离平方（k-means 用）

- [ ] **Step 1: 写失败测试**

```dart
void main() {
  test('rgbToLab reference values', () {
    expectLab(rgbToLab(255, 255, 255), 100.0, 0.0, 0.0);
    expectLab(rgbToLab(0, 0, 0), 0.0, 0.0, 0.0);
    expectLab(rgbToLab(255, 0, 0), 53.24, 80.09, 67.20);
  }); // expectLab 容差 0.05
  test('deltaE2000 matches Sharma et al. dataset', () {
    // (L1,a1,b1, L2,a2,b2, expected)，容差 1e-4
    final cases = [
      [50.0, 2.6772, -79.7751, 50.0, 0.0, -82.7485, 2.0425],
      [50.0, 0.0, 0.0, 50.0, -1.0, 2.0, 2.3669],
      [50.0, 2.5, 0.0, 73.0, 25.0, -18.0, 27.1492],
      [60.2574, -34.0099, 36.2677, 60.4626, -34.1751, 39.4387, 1.2644],
      [2.0776, 0.0795, -1.1350, 0.9033, -0.0636, -0.5514, 0.9082],
    ];
    // 对每组断言 deltaE2000(x,y) 与 deltaE2000(y,x) 都 ≈ expected
  });
  test('deltaE2000 of identical colors is 0', () { /* Lab(40,10,-5) 与自身 → 0 */ });
}
```

实现者应把 Sharma 2005 论文（"The CIEDE2000 Color-Difference Formula: Implementation Notes…"）的全部 34 组数据补进 `cases`；上面 5 组若与论文有出入，以论文为准。

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/core/color/lab_test.dart` Expected: 编译失败（`rgbToLab` 未定义）

- [ ] **Step 3: 实现 `lib/core/color/lab.dart`**：sRGB 去伽马（阈值 0.04045）→ XYZ（D65 矩阵）→ Lab（ε=216/24389、κ=24389/27）；ΔE2000 按 Sharma 2005 公式（注意 hue 角 0/360 处理与 `C1'C2' == 0` 分支）。

- [ ] **Step 4: 运行确认通过** — Run: 同上 Expected: PASS

- [ ] **Step 5: Commit** — `git add lib/core/color/lab.dart test/core/color/lab_test.dart && git commit -m "feat(core): Lab conversion and CIEDE2000"`

---

### Task 3: 色卡模型与最近色匹配

**Files:**
- Create: `lib/core/color/palette.dart`、`lib/core/color/matcher.dart`
- Test: `test/core/color/palette_test.dart`、`test/core/color/matcher_test.dart`

**Interfaces:**
- Consumes: Task 2 `Lab`、`rgbToLab`、`deltaE2000`
- Produces:
  - `int parseHex(String hex)` — `"#RRGGBB"`/`"RRGGBB"`（大小写不敏感）→ `0xFFRRGGBB`；其他格式抛 `FormatException`
  - `class PaletteColor { final String code; final String name; final int argb; final Lab lab; int get r; int get g; int get b; }`
  - `class Palette { final String id; final String name; final double beadSize; final List<PaletteColor> colors;`
    - `factory Palette.fromJson(Map<String, dynamic> json)` — 格式见设计第 9 节：`{id, name, beadSize, colors:[{code, name, hex}]}`
    - `int indexOfCode(String code)` — 不存在返回 `-1`
    - `Palette withOverrides(Map<String, String> hexByCode)` — 返回新色卡，按色号替换 hex（重算 Lab），未知色号忽略
    - `List<int> indicesOf(Set<String> codes)` — 按色卡顺序返回这些色号的索引；结果为空抛 `ArgumentError('库存里没有该色卡的颜色')`
  - `int nearestIndex(Lab c, Palette p, {List<int>? allowed})` — 返回 `p.colors` 中 ΔE2000 最近的索引；`allowed` 非空时只在其中找；距离相同取较小索引；`allowed` 为空列表抛 `ArgumentError`

- [ ] **Step 1: 写失败测试**

```dart
// palette_test.dart
final json = {'id': 't', 'name': 'T', 'beadSize': 2.6, 'colors': [
  {'code': 'A1', 'name': 'A1', 'hex': '#FF0000'},
  {'code': 'B1', 'name': 'B1', 'hex': '#00ff00'},
  {'code': 'C1', 'name': 'C1', 'hex': '0000FF'},
]};
test('parseHex', () {
  expect(parseHex('#FAF5CD'), 0xFFFAF5CD);
  expect(parseHex('faf5cd'), 0xFFFAF5CD);
  expect(() => parseHex('#FFF'), throwsFormatException);
  expect(() => parseHex('#FAF5CD80'), throwsFormatException);
});
test('fromJson keeps order and computes lab', () { /* colors.length==3, colors[1].code=='B1', colors[0].r==255 */ });
test('withOverrides replaces hex and lab', () {
  final p = Palette.fromJson(json).withOverrides({'A1': '#000000', 'ZZ': '#FFFFFF'});
  // p.colors[0].argb == 0xFF000000, p.colors[0].lab.l ≈ 0, 长度仍为 3
});
test('indicesOf', () {
  // indicesOf({'C1','A1'}) == [0, 2]；indicesOf({'X'}) throwsArgumentError
});
// matcher_test.dart
test('nearestIndex picks closest by deltaE2000', () { /* rgbToLab(250,10,10) → 0 */ });
test('nearestIndex respects allowed', () { /* rgbToLab(250,10,10), allowed:[1,2] → 1 或 2 中 ΔE 较小者，断言 != 0 */ });
test('nearestIndex single allowed color', () { /* allowed:[2] → 2 */ });
test('nearestIndex empty allowed throws', () { /* allowed: [] → throwsArgumentError */ });
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/core/color/` Expected: 编译失败

- [ ] **Step 3: 实现两个文件**（`PaletteColor.lab` 在构造时由 `rgbToLab` 预算）

- [ ] **Step 4: 运行确认通过** — Run: `flutter test test/core/color/` Expected: PASS

- [ ] **Step 5: Commit** — `git commit -m "feat(core): palette model and nearest color matching"`

---

### Task 4: 色卡资源（MARD 221 / 291）

**Files:**
- Create: `tool/palette_src/mard-221-alfonse-doudou.json`、`tool/palette_src/mard-291-github.json`、`tool/palette_src/LICENSE`
- Create: `tool/convert_palettes.dart`
- Create: `assets/palettes/mard-221.json`、`assets/palettes/mard-291.json`
- Modify: `pubspec.yaml`（`flutter.assets: [assets/palettes/]`）
- Test: `test/core/color/palette_assets_test.dart`

**Interfaces:**
- Consumes: Task 3 `Palette.fromJson`
- Produces: 两个资源文件，`id` 分别为 `mard-221`、`mard-291`，`name` 分别为 `MARD 221`、`MARD 291`，`beadSize: 2.6`；每色 `{code, name: code, hex}`（hex 统一大写 `#RRGGBB`）

- [ ] **Step 1: 下载上游文件（固定 commit）**

```bash
B=https://raw.githubusercontent.com/HansBug/pindou-color-data/178dafbc9e77d3de556550dbd058270200129186
mkdir -p tool/palette_src
curl -sfL $B/mard-221-alfonse-doudou/colors.json -o tool/palette_src/mard-221-alfonse-doudou.json
curl -sfL $B/mard-291-github/colors.json -o tool/palette_src/mard-291-github.json
curl -sfL $B/LICENSE -o tool/palette_src/LICENSE
```

- [ ] **Step 2: 写失败测试 `palette_assets_test.dart`**（用 `dart:io` 读文件，走 `Palette.fromJson`）

```dart
test('mard-221 asset', () {
  final p = load('assets/palettes/mard-221.json');
  expect(p.id, 'mard-221');
  expect(p.colors.length, 221);
  expect(p.colors.first.code, 'A1');
  expect(p.colors.first.argb, 0xFFFAF5CD);
  expect(p.colors.map((c) => c.code).toSet().length, 221);
});
test('mard-291 asset', () { /* 291 色，A1 同上，最后一个 code 'Q5'，色号唯一，包含 mard-221 的全部色号 */ });
```

- [ ] **Step 3: 运行确认失败** — Run: `flutter test test/core/color/palette_assets_test.dart` Expected: FAIL（文件不存在）

- [ ] **Step 4: 实现 `tool/convert_palettes.dart`**：读 `tool/palette_src/*.json`，跳过 `unidentified == true` 或 hex 不是 7 位的条目（当前两份数据中都没有，但以后加品牌会用到），按原顺序写出到 `assets/palettes/`，JSON 用 2 空格缩进。文件顶部注释写明数据来源 URL、commit 和 MIT 许可。

Run: `dart run tool/convert_palettes.dart` Expected: 输出 `mard-221: 221 colors`、`mard-291: 291 colors`

- [ ] **Step 5: 修改 `pubspec.yaml` 加 assets，运行测试** — Run: `flutter test test/core/color/palette_assets_test.dart` Expected: PASS

- [ ] **Step 6: Commit** — `git commit -m "feat(core): bundle MARD 221/291 palettes from pindou-color-data"`

---

### Task 5: BeadGrid

**Files:**
- Create: `lib/core/grid/bead_grid.dart`
- Test: `test/core/grid/bead_grid_test.dart`

**Interfaces:**
- Produces:
  - `class GridRect { final int x, y, width, height; const GridRect(...); }`（实现 `==`）
  - `class BeadGrid { final int width, height; final String paletteId; final Uint16List cells;`
    - `BeadGrid(this.width, this.height, this.paletteId)` — 全空
    - `int at(int x, int y)`；`void set(int x, int y, int value)`（越界抛 `RangeError`）
    - `Map<int, int> counts([GridRect? rect])` — key 为**色卡索引**（cell 值 −1），不含空格
    - `int get filledCount`
    - `BeadGrid copy()`；`BeadGrid mirrored()` — 左右翻转的新网格
    - `Set<int> get usedIndices`

- [ ] **Step 1: 写失败测试**

```dart
test('new grid is empty', () { /* 3x2, filledCount 0, counts() isEmpty */ });
test('set/at and counts', () {
  final g = BeadGrid(3, 2, 't')..set(0, 0, 1)..set(1, 0, 1)..set(2, 1, 3);
  expect(g.counts(), {0: 2, 2: 1});
  expect(g.counts(const GridRect(1, 0, 2, 2)), {0: 1, 2: 1});
  expect(g.filledCount, 3);
});
test('mirrored flips horizontally', () { /* (0,0)=1 → mirrored (2,0)=1, 原网格不变 */ });
test('out of range throws', () { /* at(3,0) throwsRangeError */ });
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/grid/`

- [ ] **Step 5: Commit** — `git commit -m "feat(core): BeadGrid model"`

---

### Task 6: 栅格与构图

**Files:**
- Create: `lib/core/imaging/raster.dart`、`lib/core/imaging/compose.dart`
- Test: `test/core/imaging/compose_test.dart`

**Interfaces:**
- Produces:
  - `class RgbaImage { final int width, height; final Uint8List pixels; }` — RGBA 行优先；构造时校验 `pixels.length == width*height*4`，否则 `ArgumentError`；`RgbaImage.blank(int w, int h)`（全透明）
  - `RgbaImage applyAlphaMask(RgbaImage src, Uint8List mask)` — mask 每像素 1 字节（0–255），结果 alpha = `src.a * mask / 255`
  - `enum FitMode { cover, contain }`；`enum Align { center, topLeft }`
  - `class Composition { final FitMode fit; final double zoom; final double offsetX, offsetY; final Align align; const Composition({this.fit = FitMode.cover, this.zoom = 1.0, this.offsetX = 0, this.offsetY = 0, this.align = Align.center}); }`（实现 `==`/`hashCode`，Task 11 缓存用）
  - `RgbaImage composeToWork(RgbaImage src, Composition c, int outW, int outH)`

**构图语义（实现必须遵守）：**
- 基础缩放 `base = cover ? max(outW/srcW, outH/srcH) : min(outW/srcW, outH/srcH)`；实际 `s = base * zoom.clamp(1, 8)`；绘制尺寸 `dw = srcW*s, dh = srcH*s`。
- 某方向溢出（`dw > outW`）：`x0 = (outW - dw) * (offsetX.clamp(-1,1) + 1) / 2`（−1 显示最左，+1 显示最右，0 居中）；y 同理。
- 某方向不溢出：`center` → 居中，`topLeft` → 0。
- 输出像素 = 源图对应矩形区域的面积平均（缩小）或最近邻（放大）；落在图外的像素 alpha = 0。

- [ ] **Step 1: 写失败测试**

```dart
// 辅助：img(w,h,[[r,g,b,a],...]) 构造，px(img,x,y) 取像素
test('contain letterboxes', () {
  // 源 2x1：红|蓝；contain 到 4x4 → 第 0、3 行 alpha==0；(0,1),(1,1) 红；(2,2),(3,2) 蓝
});
test('cover with offset picks side', () {
  // 源 2x1：红|蓝；cover 到 1x1：offsetX -1 → 红，+1 → 蓝
});
test('small source upscales crisply', () {
  // 源 2x2 四色（红绿蓝白）→ cover 到 104x104：(0,0) 恰为红、(103,103) 恰为白，(51,51) 恰为红（最近邻，不混色）
});
test('extreme aspect ratio', () {
  // 源 100x10 纯红；contain 到 52x52 → 非透明像素都是红，透明行数 ≥ 40；cover 到 52x52 → 全部非透明
});
test('applyAlphaMask', () { /* 255 不变，0 → alpha 0，128 → alpha ≈ 128 */ });
test('RgbaImage validates length', () { /* throwsArgumentError */ });
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/imaging/compose_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(core): raster and composition"`

---

### Task 7: 调色与保边平滑

**Files:**
- Create: `lib/core/imaging/adjust.dart`、`lib/core/imaging/bilateral.dart`
- Test: `test/core/imaging/adjust_test.dart`、`test/core/imaging/bilateral_test.dart`

**Interfaces:**
- Consumes: Task 6 `RgbaImage`
- Produces:
  - `RgbaImage adjustColors(RgbaImage src, {int contrast = 0, int saturation = 0, int brightness = 0})` — 各参数范围 −100..100（越界先 clamp）；alpha 不变
  - `enum Smoothing { off, weak, medium, strong }`
  - `RgbaImage bilateralFilter(RgbaImage src, Smoothing s)`

**公式与参数：**
- 顺序：亮度 → 对比度 → 饱和度，每步 clamp 到 0–255。
  - 亮度：`v + brightness * 1.28`
  - 对比度：`c = contrast * 1.28; f = 259*(c+255) / (255*(259-c)); v' = f*(v-128) + 128`
  - 饱和度：`gray = 0.299r + 0.587g + 0.114b; v' = gray + (v - gray) * (1 + saturation/100)`
- 双边滤波参数（RGB 空间，σr 以 0–255 计）：weak `r=2, σs=2, σr=20`；medium `r=3, σs=3, σr=30`；strong `r=4, σs=4, σr=45`；`off` 直接返回原图。alpha < 128 的像素不参与邻域，自身也原样输出。

- [ ] **Step 1: 写失败测试**

```dart
test('adjust zero is identity', () { /* 随机 8x8 图，全 0 参数 → 逐字节相等 */ });
test('saturation -100 makes gray', () { /* (200,50,50) → r==g==b */ });
test('brightness +100 saturates white-ish', () { /* (100,100,100) → (228,228,228) ±1 */ });
test('adjust keeps alpha', () {});
test('bilateral off is identity', () {});
test('bilateral preserves hard edge', () {
  // 16x16 左半黑右半白，medium → 每像素与原值差 ≤ 10
});
test('bilateral reduces noise', () {
  // 32x32 灰 128 加 ±10 固定种子噪声，medium 后标准差 < 原标准差 * 0.6
});
test('bilateral ignores transparent pixels', () {
  // 中心不透明红，四周透明黑 → 中心仍为红 ±2
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/imaging/adjust_test.dart test/core/imaging/bilateral_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(core): color adjustment and bilateral smoothing"`

---

### Task 8: 按格采样与 k-means

**Files:**
- Create: `lib/core/imaging/cells.dart`、`lib/core/imaging/kmeans.dart`
- Test: `test/core/imaging/cells_test.dart`、`test/core/imaging/kmeans_test.dart`

**Interfaces:**
- Consumes: `RgbaImage`、`Lab`、`rgbToLab`、`deltaE76Sq`
- Produces:
  - `class CellSamples { final int width, height; final List<Lab?> labs; }` — 行优先，`null` = 空格
  - `CellSamples sampleCells(RgbaImage work, int gridW, int gridH)` — 要求 `work.width == gridW*k && work.height == gridH*k`（k 为整数），否则 `ArgumentError`；每格内 alpha ≥ 128 的像素算不透明；**不透明像素数 < 一半** → `null`；否则取不透明像素 Lab 的均值
  - `List<Lab> kmeansLab(List<Lab> points, int k, {int seed = 42, int maxIterations = 20})` — k-means++ 初始化（`Random(seed)`），距离用 `deltaE76Sq`；`points` 为空返回 `[]`；去重后点数 ≤ k 时直接返回去重后的点（保持首次出现顺序）；某簇为空时保留其上一轮中心

- [ ] **Step 1: 写失败测试**

```dart
test('sampleCells averages and marks empty', () {
  // 4x2 工作图，grid 2x1（k=2）：左格 4 像素全红不透明 → Lab≈rgbToLab(255,0,0)
  // 右格 1 不透明 3 透明 → null；恰好 2 不透明 2 透明 → 非 null
});
test('sampleCells rejects non-integer scale', () { /* 5x2 → grid 2x1 throwsArgumentError */ });
test('kmeans finds two clusters', () {
  // 50 个点在 Lab(30,0,0) 附近 + 50 个在 Lab(80,20,20) 附近（固定种子噪声 ±2），k=2
  // 结果中各有一个中心与两个真值的 deltaE76Sq < 4
});
test('kmeans deterministic', () { /* 同输入调用两次结果完全相等 */ });
test('kmeans with fewer distinct points than k', () { /* 3 个不同点，k=8 → 返回这 3 个 */ });
test('kmeans empty input', () { /* [] → [] */ });
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/imaging/cells_test.dart test/core/imaging/kmeans_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(core): cell sampling and k-means in Lab"`

---

### Task 9: 量化到色卡（含抖动）

**Files:**
- Create: `lib/core/imaging/quantize.dart`
- Test: `test/core/imaging/quantize_test.dart`

**Interfaces:**
- Consumes: `CellSamples`、`kmeansLab`、`Palette`、`nearestIndex`、`BeadGrid`
- Produces: `BeadGrid quantize(CellSamples cells, Palette palette, {required int colorCount, List<int>? allowed, bool dither = false})`

**算法：**
1. `colorCount` clamp 到 2..64；非空格的 Lab 做 `kmeansLab(…, colorCount)`。
2. 每个聚类中心 → `nearestIndex(center, palette, allowed: allowed)`，得到去重后的候选索引集 `chosen`（多个中心映射到同一色号即合并）。
3. 不抖动：每个非空格 → `chosen` 中 ΔE2000 最近者。
4. 抖动：行优先遍历，在 Lab 空间做 Floyd–Steinberg（7/16、3/16、5/16、1/16），误差只扩散到非空格，量化目标同样限于 `chosen`。
5. 输出 `BeadGrid(cells.width, cells.height, palette.id)`，空格保持 0。

- [ ] **Step 1: 写失败测试**（用 Task 3 的 3 色测试色卡加一个 `#808080` 灰共 4 色）

```dart
test('exact palette colors survive', () {
  // 4x1 cells：红、绿、蓝、null；colorCount 8 → cells = [idx(红)+1, idx(绿)+1, idx(蓝)+1, 0]
});
test('colorCount limits distinct colors', () {
  // 红绿蓝灰各 4 格，colorCount 2 → usedIndices.length ≤ 2
});
test('allowed restricts output', () { /* allowed: [3]（灰）→ 所有非空格都是 4 */ });
test('all empty input gives empty grid', () { /* 全 null → filledCount 0，不抛异常 */ });
test('dither is deterministic and uses only chosen colors', () {
  // 8x8 从黑到白的渐变，colorCount 2，dither true：两次结果相等；usedIndices ⊆ 无抖动时的 chosen
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/imaging/quantize_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(core): palette quantization with optional dithering"`

---

### Task 10: 孤豆清理与轮廓

**Files:**
- Create: `lib/core/imaging/cleanup.dart`、`lib/core/imaging/outline.dart`
- Test: `test/core/imaging/cleanup_test.dart`、`test/core/imaging/outline_test.dart`

**Interfaces:**
- Consumes: `BeadGrid`、`Palette`
- Produces:
  - `BeadGrid removeOrphans(BeadGrid g, int threshold)` — 4 连通同色块，面积 `< threshold` 的整块改成其外围 4 邻居（非空、异色）中出现次数最多的颜色；平局取较小 cell 值；没有这样的邻居则不变。邻居统计一律读**原网格**（单遍、确定性）。`threshold ≤ 1` 直接返回副本。
  - `BeadGrid addOutline(BeadGrid g, Palette p, {int? colorIndex})` — 把"4 邻居中至少有一个是**网格内的空格**"的非空格改为轮廓色（向内描边，不改变外形；网格边界不算空格）。`colorIndex` 为空时取 `g.usedIndices` 中 L 最小的颜色。没有空格时结果等于原网格。

> 设计 7.1 第 9 步还提到"强边缘"描边：本阶段只做 alpha 边界轮廓，强边缘描边等阶段 3 用真实照片调参时再评估。

- [ ] **Step 1: 写失败测试**

```dart
test('single orphan merges into surrounding color', () { /* 3x3 全蓝中心红，threshold 2 → 全蓝 */ });
test('component at threshold survives', () { /* 4x3 蓝底中两个相邻红，threshold 2 保留，threshold 3 → 全蓝 */ });
test('orphan surrounded by empty stays', () { /* 3x3 全空中心红 → 不变 */ });
test('tie picks smaller value', () { /* 中心 5，上下为 2，左右为 3 → 中心变 2 */ });
test('threshold 1 is no-op', () {});
test('outline marks cells next to empty', () {
  // 5x5：外圈空，内 3x3 为浅色 1；颜色表含深色 → 内 3x3 外圈 8 格变深色，中心保持 1
});
test('outline ignores grid border', () { /* 全满网格 → 不变 */ });
test('outline explicit color', () {});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/imaging/cleanup_test.dart test/core/imaging/outline_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(core): orphan bead cleanup and outline"`

---

### Task 11: 参数预设与 Pipeline

**Files:**
- Create: `lib/core/imaging/params.dart`、`lib/core/imaging/pipeline.dart`
- Create: `dart_test.yaml`（声明 `tags: { perf: {} }`）
- Test: `test/core/imaging/params_test.dart`、`test/core/imaging/pipeline_test.dart`、`test/core/imaging/pipeline_perf_test.dart`

**Interfaces:**
- Consumes: Task 6–10 全部函数
- Produces:
  - `enum Preset { cartoon, portrait, pet, scenery }`
  - `class ProcessParams { final Preset preset; final int colorCount; final Smoothing smoothing; final int contrast, saturation, brightness; final bool dither; final bool outline; final int? outlineColorIndex; final int orphanThreshold; final bool onlyOwned;`
    - `factory ProcessParams.forPreset(Preset p)`；`ProcessParams copyWith({...})`；`==`/`hashCode`
  - `class PipelineInput { final RgbaImage source; final Composition composition; final int gridWidth, gridHeight; final Palette palette; final ProcessParams params; final List<int>? ownedIndices; }`
  - `class Pipeline { BeadGrid run(PipelineInput input); int get preprocessRuns; }`
  - `int workScaleFor(int gridW, int gridH)` — `min(4, 1248 ~/ max(gridW, gridH))`，至少 1

**预设值（设计 7.3，brightness 全为 0）：**

| preset | colorCount | smoothing | contrast | saturation | dither | outline | orphanThreshold |
|---|---|---|---|---|---|---|---|
| cartoon | 16 | off | 0 | 0 | false | false | 1 |
| portrait | 20 | medium | 10 | 15 | false | true | 2 |
| pet | 20 | medium | 10 | 10 | false | true | 2 |
| scenery | 28 | weak | 5 | 10 | false | false | 2 |

**`run` 流程：** 校验 `gridWidth/gridHeight` 在 1..312（否则 `ArgumentError`）→ `k = workScaleFor` → `composeToWork(source, composition, gridW*k, gridH*k)` → `adjustColors` → `bilateralFilter` → `sampleCells` → `quantize(allowed: params.onlyOwned ? ownedIndices : null)`（`onlyOwned` 为真但 `ownedIndices` 为 null 或空时抛 `ArgumentError`）→ `removeOrphans(orphanThreshold)` → 若 `outline` 则 `addOutline`。
**缓存：** 前处理（构图到 `sampleCells`）的结果按 `(identical(source), composition, gridW, gridH, smoothing, contrast, saturation, brightness)` 缓存最近一次；命中时不重算，`preprocessRuns` 不增加。

- [ ] **Step 1: 写失败测试**

```dart
// params_test.dart
test('presets match spec table', () { /* 逐项断言上表 4 行 */ });
// pipeline_test.dart（合成测试图：64x64 左半红右半蓝，中央 16x16 白块）
test('produces grid of requested size with palette colors', () {
  // grid 13x13，cartoon，mard-221 资源色卡 → width/height 13，filledCount 169，usedIndices 至少 2 个
});
test('deterministic', () { /* 同输入跑两次 cells 逐项相等（用两个新 Pipeline 实例）*/ });
test('changing colorCount reuses preprocessing', () {
  // 同一 Pipeline：run(colorCount 16) 后 run(colorCount 8) → preprocessRuns == 1；改 contrast 后 == 2
});
test('fully transparent source gives empty grid', () { /* 全透明 64x64 → filledCount 0 */ });
test('onlyOwned uses only owned colors', () { /* ownedIndices = [某红色索引] → usedIndices == {该索引} */ });
test('onlyOwned without inventory throws', () {});
test('grid larger than 312 throws', () {});
test('workScaleFor', () { expect(workScaleFor(104,104),4); expect(workScaleFor(312,312),4); expect(workScaleFor(312,52),4); });
// pipeline_perf_test.dart，@Tags(['perf'])
test('104x104 portrait under 1s', () {
  // 1200x1200 合成图（渐变 + 固定种子噪声），portrait 预设，mard-221；Stopwatch 测 run() < 1000ms（首次运行，含前处理）
});
test('312x312 portrait under 3s', () {});
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/core/imaging/params_test.dart test/core/imaging/pipeline_test.dart` Expected: 编译失败

- [ ] **Step 3: 实现 `params.dart`、`pipeline.dart`**

- [ ] **Step 4: 运行确认通过** — Run: 同上 Expected: PASS；再跑 `flutter test --tags perf test/core/imaging/pipeline_perf_test.dart`，Expected: PASS。不达标时先用 profile 找热点（常见是 bilateral 与 ΔE2000），可以把 `quantize` 里每格对 `chosen` 的 ΔE2000 结果按"量化后的 Lab"做缓存，不得放宽阈值。

- [ ] **Step 5: Commit** — `git commit -m "feat(core): presets and processing pipeline with caching"`

---

### Task 12: 板型布局与尺寸计算

**Files:**
- Create: `lib/core/boards/board_layout.dart`、`lib/core/boards/sizing.dart`
- Test: `test/core/boards/board_layout_test.dart`、`test/core/boards/sizing_test.dart`

**Interfaces:**
- Consumes: `GridRect`
- Produces:
  - `enum BoardType { pegs52(52, 6), pegs78(78, 4), pegs104(104, 3); final int pegs; final int maxPerSide; }`
  - `String boardId(int row, int col)` — `row` 0→`A`，`col` 0→`1`，例：`boardId(1, 2) == 'B3'`
  - `class BoardLayout { final BoardType type; final int cols, rows; BoardLayout(this.type, {required this.cols, required this.rows}); }` 构造校验 `1 ≤ cols, rows ≤ type.maxPerSide`，否则 `ArgumentError`
    - `int get gridWidth`（`pegs*cols`）、`int get gridHeight`
    - `List<String> get boardIds` — 行优先：`A1, A2, …, B1, …`
    - `GridRect rectOf(String id)` — 未知 id 抛 `ArgumentError`
  - `const double defaultPitchMm = 2.6; const double defaultShrinkPct = 2.5;`
  - `double finishedSizeCm(int cells, {double pitchMm = defaultPitchMm, double shrinkPct = defaultShrinkPct})` — `cells * pitchMm * (1 - shrinkPct/100) / 10`
  - `BoardLayout layoutForWidth({required double widthCm, required BoardType type, required double imageAspect, double pitchMm = defaultPitchMm, double shrinkPct = defaultShrinkPct})` — `cols = ceil(widthCm*10 / (pegs*pitchMm*(1-shrinkPct/100)))`；`rows = ceil(cols / imageAspect)`（`imageAspect` = 宽/高）；两者至少 1；超出 `maxPerSide` 抛 `ArgumentError`

- [ ] **Step 1: 写失败测试**

```dart
test('boardId', () { expect(boardId(0, 0), 'A1'); expect(boardId(1, 2), 'B3'); });
test('layout ids and rects', () {
  final l = BoardLayout(BoardType.pegs52, cols: 2, rows: 2);
  expect(l.gridWidth, 104);
  expect(l.boardIds, ['A1', 'A2', 'B1', 'B2']);
  expect(l.rectOf('B2'), const GridRect(52, 52, 52, 52));
});
test('layout limits', () {
  // pegs52 cols 6 ok / 7 throws；pegs104 rows 3 ok / 4 throws；cols 0 throws
});
test('finishedSizeCm', () { expect(finishedSizeCm(104), closeTo(26.36, 0.01)); });
test('layoutForWidth', () {
  // 20cm, pegs52, aspect 1 → 2x2；20cm, pegs52, aspect 2 → cols 2, rows 1
  // 10cm, pegs104, aspect 1 → 1x1
});
test('layoutForWidth extreme aspect', () {
  // aspect 10 → rows 1；aspect 0.1, 20cm, pegs52 → rows 20 超上限 throwsArgumentError
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/boards/`

- [ ] **Step 5: Commit** — `git commit -m "feat(core): board layout and sizing"`

---

### Task 13: 打印分页计算

**Files:**
- Create: `lib/core/boards/print_plan.dart`
- Test: `test/core/boards/print_plan_test.dart`

**Interfaces:**
- Consumes: `BoardLayout`、`GridRect`
- Produces:
  - `enum Paper { a4(210, 297), a3(297, 420); final double widthMm, heightMm; }`（只用纵向）
  - `class PrintTile { final String boardId; final GridRect cells; final int part, partsX, partsY; }` — `cells` 是全图网格坐标；`part` 从 0 起，行优先
  - `List<PrintTile> planPrint(BoardLayout layout, Paper paper, {double pitchMm = 2.6, double marginMm = 10, double headerMm = 20})`

**算法：** 可用宽 `W = paper.width - 2*margin`，可用高 `H = paper.height - 2*margin - header`。每块板找最小的 `partsX`、`partsY` 使 `ceil(pegs/partsX)*pitch ≤ W` 且 `ceil(pegs/partsY)*pitch ≤ H`；板内按 `ceil` 均分（最后一段可能较短）。按 `boardIds` 顺序输出，每块板的 tile 连续排列。

- [ ] **Step 1: 写失败测试**

```dart
test('52 on A4 is one page per board', () {
  final t = planPrint(BoardLayout(BoardType.pegs52, cols: 2, rows: 2), Paper.a4);
  expect(t.map((e) => e.boardId), ['A1', 'A2', 'B1', 'B2']);
  expect(t[3].cells, const GridRect(52, 52, 52, 52));
});
test('78 on A4 splits into 2', () {
  final t = planPrint(BoardLayout(BoardType.pegs78, cols: 1, rows: 1), Paper.a4);
  expect(t.length, 2);
  expect(t[0].cells, const GridRect(0, 0, 39, 78));
  expect(t[1].cells, const GridRect(39, 0, 39, 78));
  expect((t[0].partsX, t[0].partsY), (2, 1));
});
test('104 on A4 splits into 2x2', () { /* 4 tiles，各 52x52 */ });
test('78 and 104 on A3 are single pages', () {});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/boards/print_plan_test.dart`

- [ ] **Step 5: 全量验证**

Run: `flutter analyze && flutter test && flutter test --tags perf`
Expected: `No issues found!`，全部 PASS。再检查约束：`grep -rn "package:flutter\|dart:ui" lib/core` 无输出。

- [ ] **Step 6: Commit** — `git commit -m "feat(core): print pagination plan"`

---

## 本阶段不做（后续阶段）

drift 存储与 BeadGrid 序列化（阶段 2）；Isolate 调度、取消、150ms 防抖（阶段 3）；网格渲染、每 13 格粗线、PDF 绘制（阶段 4/5）；去背景（阶段 6）。
