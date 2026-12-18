# 桌面端支持与自动发布 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 应用能在 macOS / Windows / Linux 上跑完整流程，界面适配宽窗口、鼠标和键盘；推 `v*` 标签自动构建五个平台并发布到 Release。

**Architecture:** 平台能力集中在一个 `PlatformCaps`（按 `defaultTargetPlatform` 推出，测试里可覆盖的 provider）；布局按窗口宽度（≥ 840）切换，和平台无关。原生 runner 只改窗口尺寸和标题。CI 是单个 workflow。

**Tech Stack:** Flutter 3.27.2、riverpod、go_router、flutter_tailwind、file_selector 1.0.3、GitHub Actions、hdiutil、Inno Setup。

**Spec:** docs/superpowers/specs/2026-12-18-pindou-desktop-and-release-design.md

## Global Constraints
- 宽窗口：`MediaQuery.sizeOf(context).width >= 840`；内容最宽 720；双栏右侧面板宽 360。
- 窗口默认 1280×800，最小 960×640，标题「拼豆图纸」。
- UI 用 flutter_tailwind 链式写法；`lib/core/**` 保持纯 Dart；不跑 dart format，手动排版约 120 列。
- 依赖锁死版本：`file_selector: 1.0.3`。
- iOS 最低版本 15.0。
- 测试：`fvm flutter test --no-pub`；分析：`fvm flutter analyze --no-pub`。

## Review Focus
1. 手机上行为完全不变（裁剪、拍照、相册、分享都还在）——用 caps 默认值 = 当前平台跑现有测试。
2. 窗口从宽拉窄时编辑器状态（未保存的修改、当前工具）不丢——双栏/单栏切换不能重建 `_EditorState`。
3. 编辑器里文字输入框获得焦点时按 B/E 等字母不该切工具（编辑器目前没有输入框，记录即可）。
4. 空格平移时松开空格中途，不应留下半截笔画。
5. 保存到文件时用户取消对话框：不提示「已保存」。

---

### Task 1: 平台能力与导入
**Files:** Create `lib/platform/platform_caps.dart`; Modify `lib/features/import/image_importer.dart`, `lib/features/import/import_page.dart`; Test `test/platform/platform_caps_test.dart`, `test/features/import_page_test.dart`, `test/features/image_importer_test.dart`

**Produces:**
- `enum SaveTarget { gallery, files }`
- `class PlatformCaps { final bool canShare, canCrop, hasCamera; final SaveTarget saveTarget; bool get isDesktop; static PlatformCaps of(TargetPlatform p); }` — android/iOS：全 true + gallery；macOS：canShare true，其余 false + files；windows/linux：全 false + files。
- `final platformCapsProvider = Provider<PlatformCaps>((_) => PlatformCaps.of(defaultTargetPlatform));`
- `PickerImageImporter({…, bool crop = true})`：crop 为 false 时直接读选中的文件（仍按 `maxProcessingSide` 由后续 decode 缩放）。`imageImporterProvider` 读 caps.canCrop。
- 导入页：无相机时不显示「拍照」；桌面标题「从文件选择」，提示文字改为「选好图片后，在下一步调整构图」。

Tests: caps 表的每个平台；导入页在 macOS caps 下没有拍照卡片、文案正确；手机 caps 下不变。

### Task 2: 保存到文件
**Files:** Modify `pubspec.yaml`, `lib/features/export/export_sink.dart`, `lib/features/export/export_page.dart`, `test/helpers/app_harness.dart`; Test `test/features/export/export_page_test.dart`

**Produces:** `ExportSink.saveToFiles(List<ExportFile> files) → Future<String?>`：一个文件弹另存为（`getSaveLocation(suggestedName)`），多个文件选文件夹（`getDirectoryPath`）后逐个写入；取消返回 null，否则返回保存位置。

导出页按 caps：
- `saveTarget == files`：「保存整张图到文件…」「保存每块板到文件夹…」，另加「保存 PDF 到文件…」（key `save-pdf`）；提示「已保存到 <路径>」；取消不提示。
- `!canShare`：隐藏 `export-pdf`、`export-image`、`export-board-images`、`export-share-usage`。

Tests: Windows caps 下没有分享项、保存走 saveToFiles；取消时无提示；macOS 下分享仍在。

### Task 3: 宽窗口外壳与内容限宽
**Files:** Create `lib/features/common/adaptive.dart`; Modify `lib/app/home_shell.dart` 和列表/表单页（projects、inventory、settings、color overrides、about、project、export、usage）；Test `test/app/home_shell_test.dart`, `test/features/adaptive_test.dart`

**Produces:**
- `const double wideBreakpoint = 840, contentMaxWidth = 720, sidePanelWidth = 360;`
- `bool isWide(BuildContext context)`
- `class ContentWidth extends StatelessWidget { final Widget child; }`：顶部对齐、水平居中，最宽 720。
- `class TwoPane extends StatelessWidget { final Widget main; final Widget side; }`：左 expanded，右 360 宽，中间分隔线。
- HomeShell：宽时 `Row[NavigationRail(labelType: all), VerticalDivider, Expanded(shell)]`，无底栏。

Tests: 1280 宽显示 NavigationRail、无 NavigationBar，切换分支可用；400 宽保持底栏；ContentWidth 在 1280 宽下子组件宽 720。

### Task 4: 双栏页面
**Files:** Modify `lib/features/generate/size_page.dart`, `generate_page.dart`, `lib/features/editor/editor_page.dart`; Test 对应页面测试

- 尺寸页宽：main = 预览（maxHeight 取可用高度）+ 提示，side = 可滚动控制 + 「下一步」按钮放面板底部（底栏在宽时去掉）。
- 生成页宽：main = 进度条 + CompareView（maxHeight 取可用高度）+ 状态，side = ParamPanel 滚动 + 「保存」按钮。
- 编辑器宽：main = PatternViewport，side = 工具/颜色/开关的面板（同一组控件，竖排）。PatternViewport 用稳定的 GlobalKey 以免宽窄切换时丢视图状态；编辑状态在 `_EditorState` 里本来就不受影响。

Tests: 三个页面在 1280×800 下 `find.byType(TwoPane)` 存在，面板里的关键控件（slider-zoom、参数面板、tool-brush）在右侧（x > 900）；窄时不存在 TwoPane。

### Task 5: 鼠标、触控板、快捷键
**Files:** Modify `lib/features/pattern/pattern_viewport.dart`, `lib/features/generate/composition_preview.dart`, `lib/features/editor/editor_page.dart`; Test `test/features/pattern_viewport_test.dart`, `editor_page_test.dart`, `size_page_test.dart`

- PatternViewport：`onPointerSignal` 滚轮 → 以鼠标为中心缩放，factor = `exp(-dy / 300)`；`onPointerPanZoomUpdate` → 触控板缩放/平移；鼠标中键按下，或按下时空格处于按住状态 → 本次拖动是平移，不画。
- CompositionPreview：滚轮 → `zoomComposition(c, factor)`。
- 编辑器：`CallbackShortcuts` + `Focus(autofocus)`：⌘/Ctrl+Z 撤销，⇧⌘Z / Ctrl+Shift+Z / Ctrl+Y 重做，⌘/Ctrl+S 保存（可保存时），B/E/I/G/V 切工具。

Tests: 滚轮向上后视图放大（画同一格的屏幕尺寸变大，用 onTapCell 验证点到的格子变化）；绘制模式下中键拖动不触发笔画；按住空格拖动不触发笔画；Ctrl+Z 撤销、按 E 切到橡皮；尺寸页滚轮改变 zoom。

### Task 6: 桌面平台工程
**Files:** `flutter create --platforms=macos,windows,linux --org com.pindou .`；Modify `macos/Runner/MainFlutterWindow.swift`, `macos/Runner/*.entitlements`, `macos/Runner/Configs/AppInfo.xcconfig`, `windows/runner/main.cpp`, `windows/runner/win32_window.cpp`（最小尺寸）, `linux/runner/my_application.cc`, `ios/Podfile`, `ios/Runner.xcodeproj/project.pbxproj`（15.0）, `lib/main.dart`

- entitlements：`com.apple.security.files.user-selected.read-write` + `com.apple.security.print`；去掉 network.server（Release）。
- 产品名「拼豆图纸」。
- 验证：`fvm flutter build macos --release` 成功，打开 App 走一遍主流程。

### Task 7: 签名与 CI
**Files:** Modify `android/app/build.gradle`, `.gitignore`; Create `.github/workflows/release.yml`, `windows/installer.iss`, `scripts/make_dmg.sh`

- build.gradle：存在 `android/key.properties` 时用 release 签名，否则 debug。
- keystore：`keytool` 生成到 `.superpowers/release/pindou-release.jks`，口令随机，写到同目录的 `secrets.txt`（git-ignored）。
- workflow：按设计文档。dmg 脚本本地跑一次验证。
- 验证：本地用 key.properties 构建 release APK，`apksigner verify --print-certs` 显示新证书；`actionlint`（若可用）或 YAML 解析。
