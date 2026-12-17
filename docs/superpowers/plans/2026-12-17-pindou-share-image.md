# 分享图纸图片 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** 整图和每块板的图片带坐标条、每格色号和底部色号用量胶囊，并可分享为 PNG 或 JPG。

**Architecture:** `pattern_png.dart` 改名为 `pattern_image.dart`：`renderPatternImage` 画出 `ui.Image`，`encodePng` / `encodeJpg` 编码（JPG 在 isolate 里用 `image` 包）。导出页 4 个分享入口共用。

**Tech Stack:** Flutter 3.27.2 `dart:ui`、`image` 4.5.4（已在锁文件中）。

**Spec:** `docs/superpowers/specs/2026-12-17-pindou-share-image-design.md`

## Global Constraints
- UI 用 flutter_tailwind 链式写法；导出图片的绘制用 Canvas（不是 Widget）。
- 不跑 dart format；测试 `fvm flutter test --no-pub`。
- 格子 20–40 px，总像素 ≤ 24,000,000，最长边 ≤ 8192；< 18 px 不印色号；每块板 32 px。

## Review Focus
1. 只有一种颜色、或一个很浅（白色）颜色时，胶囊要看得见。
2. 3 位数坐标（>99 格）不能溢出坐标条。
3. 很多颜色（50+）时胶囊换行，图片高度跟着变，不能被截掉。
4. 镜像时坐标仍从左往右 1..N，色号和颜色跟着翻。
5. JPG 是不透明白底，不是黑底。

---

### Task 1: 版式（坐标条 + 用量胶囊）
**Files:** `lib/features/export/pattern_image.dart`（由 pattern_png.dart 改名），`test/features/export/pattern_image_test.dart`
**Produces:** `Future<ui.Image> renderPatternImage({grid, palette, region, cellPx, mirrored, boardEvery, title})`；`Future<Uint8List> encodePng(ui.Image)`；`int wholePatternCellPx(int columns, int rows)`；`PatternLayout layoutOf(...)` 不对外。
- [ ] 测试：坐标条位置（左上角格子 (0,0) 在 (cellPx, top+cellPx)，坐标条底色为米色）；底部第一枚胶囊填的是用量最多的颜色；颜色很多时图片变高；每块板只列本板颜色；wholePatternCellPx 的上下限。
- [ ] 看它失败 → 实现 → 通过 → 提交。

### Task 2: JPG 编码
**Files:** `pubspec.yaml`（`image: 4.5.4` 直接依赖），`pattern_image.dart`
**Produces:** `Future<Uint8List> encodeJpg(ui.Image, {int quality = 90})`
- [ ] 测试：输出以 FF D8 开头，解码后尺寸一致，透明处为白色。
- [ ] 看它失败 → 实现 → 通过 → 提交。

### Task 3: 导出页 4 个入口
**Files:** `lib/features/export/export_page.dart`，`test/features/export/export_page_test.dart`
- [ ] 测试：`export-png`/`export-jpg` 各分享一个文件（名字 `测试作品-全图.png/.jpg`，mime `image/png`/`image/jpeg`）；`export-board-pngs`/`export-board-jpgs` 每块非空板一个文件；镜像测试按新版式的偏移更新。
- [ ] 看它失败 → 实现 → 通过 → 全量测试 + analyze → 提交。
