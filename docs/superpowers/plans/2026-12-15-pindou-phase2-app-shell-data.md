# 拼豆 App 阶段 2：App 骨架与数据层 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 得到一个能在手机上运行的 App 骨架：底部三个 Tab（作品 / 库存 / 设置），本地数据库和文件存储就绪，作品列表能重命名/复制/删除，库存和设置（含色值修正、关于页）可用。

**Architecture:** `lib/core/`（阶段 1，纯 Dart）不变，只补序列化；新增 `lib/data/`（drift 数据库 + 文件存储 + 仓库类，依赖注入存储根目录以便测试）；`lib/features/` 放各页面，状态用 Riverpod，路由用 go_router 的 `StatefulShellRoute.indexedStack`。UI 全部用 flutter_tailwind 链式 API。

**Tech Stack:** Flutter 3.27.2 / Dart 3.6.1；flutter_riverpod 2.6.1、go_router 16.1.0、drift 2.28.2 + drift_dev 2.28.0 + build_runner 2.4.15、sqlite3_flutter_libs 0.5.42、path_provider 2.1.5、path；flutter_tailwind（路径依赖 `../flutter_tailwind`）。以上是本机 `flutter pub add --dry-run` 实际解析出的版本。

**Spec:** `docs/superpowers/specs/2026-12-14-pindou-app-design.md`（第 5 节 F10–F12、第 9 节、第 10 节、第 11 节）；路线图 `docs/superpowers/plans/2026-12-14-pindou-roadmap.md`

## Global Constraints

- UI 代码一律 `import 'package:flutter_tailwind/flutter_tailwind.dart';`，用链式 API（`container…child()`、`'x'.text…mk`、`row…children([])` 等），API 以 `/Users/barry/Code/github/flutter_tailwind/doc/AI_REFERENCE.md` 为准，**不得发明 token**（不在规则内的值用参数化方法如 `.w(73)`）。库缺能力时扩展库本身或项目的 `lib/res/tailwind_ext.dart`，不手写 `Container(...)`/`Text(..., style: TextStyle(...))`。Material 的 `Scaffold`、`AppBar`、`NavigationBar`、`AlertDialog`、`showModalBottomSheet`、`SwitchListTile` 等没有对应 builder 的组件可以直接用。
- 有现成链式 getter 时不用方法调用：项目颜色在 `lib/res/colours.dart` 定义，每个 `Colours.X` 在 `lib/res/tailwind_ext.g.dart` 的 `ColorExt`/`BorderColorExt`/`TextColorExt` 三个 extension 各生成一个 getter：`.X`、`.borderX`、`.textX`。颜色名不要以 `text`/`primary` 开头（避免和库自带的 `.textPrimary` 撞名）。
- `lib/core/**` 仍不得 import `package:flutter/*`、`dart:ui`、`dart:io`。
- **数据库里只存相对路径**（相对于作品目录），绝对路径在运行时由存储根目录拼出：iOS 每次更新 App 后沙盒路径会变。
- 存储根目录 = `getApplicationDocumentsDirectory()`；数据库文件 `<root>/pindou.sqlite`；作品文件 `<root>/projects/<id>/`。
- 色卡只有 `mard-221`（MARD 221，默认）和 `mard-291`（MARD 291）；板型 52/78/104；钉距默认 2.6mm，可校准范围 **2.0–3.2mm**；收缩率默认 2.5%，范围 **0–10%**；纸张 A4（默认）/ A3。
- 文案用简体中文；Tab 名固定为「作品」「库存」「设置」。
- 不依赖 Google 服务；本阶段不联网。
- flutter_tailwind 是路径依赖：克隆本仓库的人需要把 https://github.com/fastcode555/flutter_tailwind 克隆到同级目录 `../flutter_tailwind`（写进 README）。
- 测试命令 `flutter test <path>`；提交信息末尾加 `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`。

## Review Focus

1. **App 更新后沙盒路径变化**：作品文件路径失效 → 缩略图/源图都找不到。期望：换一个存储根目录（模拟 iOS 更新）后仍能读出作品与文件。→ Task 4 测试。
2. **文件缺失**（被系统清理或手动删除）：删除作品时文件夹已不存在、复制时缩略图不存在、列表显示缺失的缩略图 → 都不能崩溃，列表显示占位色块。→ Task 4、Task 7 测试。
3. **非法输入**：重命名为空白/超长；库存数量填负数或非数字；钉距、收缩率越界；色值修正填非法 hex → 拒绝并保留旧值（UI 显示错误提示）。→ Task 4、Task 5、Task 8、Task 9 测试。
4. **色卡切换**：库存按色卡分开保存，在 MARD 221 和 291 之间切换时各自的库存不互相覆盖；291 中与 221 同号的颜色不共享库存。→ Task 5、Task 8 测试。
5. **色值修正生效范围**：修正后，加载出的色卡颜色和 Lab 都变；"恢复默认"后回到内置值；修正只影响对应色卡。→ Task 6、Task 9 测试。

---

## 文件结构

```
pubspec.yaml                          依赖、flutter_tailwind 路径依赖
dart_test.yaml                        perf 标签默认跳过
README.md                             克隆与运行说明
lib/main.dart                         解析存储根目录、打开数据库、runApp
lib/app/app.dart                      PinDouApp（MaterialApp.router + Tailwind.init）
lib/app/router.dart                   go_router：三个 Tab + 设置子页面
lib/app/home_shell.dart               底部 NavigationBar 外壳
lib/app/providers.dart                全部 Riverpod provider
lib/res/colours.dart                  项目颜色
lib/res/tailwind_ext.dart             项目自定义扩展（part 'tailwind_ext.g.dart'）
lib/res/tailwind_ext.g.dart           颜色三件套 getter（手写）
lib/core/grid/grid_codec.dart         BeadGrid ⇄ 字节
lib/core/imaging/params_json.dart     ProcessParams / Composition ⇄ JSON
lib/data/db/app_database.dart         drift 表与数据库（+ .g.dart）
lib/data/project_store.dart           作品：DB + 文件
lib/data/inventory_repository.dart    库存
lib/data/settings_repository.dart     AppSettings 读写与校验
lib/data/color_override_repository.dart 色值修正
lib/data/palette_repository.dart      从 assets 加载色卡并套用修正
lib/features/projects/projects_page.dart
lib/features/projects/project_card.dart
lib/features/inventory/inventory_page.dart
lib/features/settings/settings_page.dart
lib/features/settings/color_overrides_page.dart
lib/features/settings/about_page.dart
lib/features/common/format.dart       日期、尺寸文案
test/...                              与 lib 对应
```

---

### Task 1: 依赖、主题与 App 骨架

**Files:**
- Modify: `pubspec.yaml`、`dart_test.yaml`、`lib/main.dart`、`README.md`
- Create: `lib/app/app.dart`、`lib/app/router.dart`、`lib/app/home_shell.dart`、`lib/res/colours.dart`、`lib/res/tailwind_ext.dart`、`lib/res/tailwind_ext.g.dart`
- Test: `test/app/home_shell_test.dart`

**Interfaces:**
- Produces:
  - `class Colours { static const Color brand = Color(0xFFE8566C); static const Color bg = Color(0xFFF7F5F2); static const Color card = Color(0xFFFFFFFF); static const Color ink = Color(0xFF222222); static const Color inkSub = Color(0xFF8A8A8A); static const Color divider = Color(0xFFEDEDED); static const Color danger = Color(0xFFD9363E); }`
  - `tailwind_ext.g.dart`：对上面 7 个颜色各生成 `.X` / `.borderX` / `.textX`（如 `.brand`、`.borderBrand`、`.textBrand`）。写法：`T get brand => this..color(Colours.brand);`（`ColorExt<T extends ColorBuilder>`）、`T get borderBrand => this..borderColor = Colours.brand;`（`BorderColorExt<T extends BorderColorBuilder>`）、`T get textBrand => this..textColor(Colours.brand);`（`TextColorExt<T extends TextColorBuilder>`）
  - `class PinDouApp extends StatelessWidget`（`MaterialApp.router`，`theme` 的 `colorScheme` 用 `ColorScheme.fromSeed(seedColor: Colours.brand)`，`scaffoldBackgroundColor: Colours.bg`；`builder` 里调用 `Tailwind.instance.init(context)`）
  - `GoRouter buildRouter()`：路径 `/projects`（初始）、`/inventory`、`/settings`、`/settings/overrides`、`/settings/about`
  - `class HomeShell extends StatelessWidget { final StatefulNavigationShell shell; }` — `NavigationBar` 三项：「作品」(`Icons.grid_view`)、「库存」(`Icons.inventory_2_outlined`)、「设置」(`Icons.settings_outlined`)

- [ ] **Step 1: 加依赖**

```bash
flutter pub add flutter_riverpod:2.6.1 go_router:16.1.0 drift:2.28.2 sqlite3_flutter_libs:0.5.42 path_provider:2.1.5 path 'flutter_tailwind:{"path":"../flutter_tailwind"}' 'dev:drift_dev:2.28.0' 'dev:build_runner:2.4.15'
```
Expected: `Changed N dependencies!`

- [ ] **Step 2: `dart_test.yaml` 改为默认跳过 perf**（阶段 1 遗留小问题）

```yaml
tags:
  perf:
    skip: "性能测试：flutter test --tags perf --run-skipped"
```

- [ ] **Step 3: 写失败测试 `home_shell_test.dart`**（这时页面先用占位：每个 Tab 页面只显示标题文字，Task 7–9 再替换）

```dart
testWidgets('shows three tabs and switches between them', (tester) async {
  await tester.pumpWidget(ProviderScope(child: PinDouApp(router: buildRouter())));
  await tester.pumpAndSettle();
  expect(find.text('作品'), findsWidgets);
  expect(find.text('库存'), findsOneWidget);
  expect(find.text('设置'), findsOneWidget);
  await tester.tap(find.text('库存'));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('page-inventory')), findsOneWidget);
  await tester.tap(find.text('设置'));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('page-settings')), findsOneWidget);
});
```

> 约定：三个页面的 `Scaffold` 分别带 `Key('page-projects')`、`Key('page-inventory')`、`Key('page-settings')`，后续任务替换页面时保留这些 key。`PinDouApp` 构造参数为 `{required GoRouter router}`，便于测试注入。

- [ ] **Step 4: 运行确认失败** — Run: `flutter test test/app/home_shell_test.dart` Expected: 编译失败

- [ ] **Step 5: 实现上述文件**；`lib/main.dart` 本任务只做 `runApp(ProviderScope(child: PinDouApp(router: buildRouter())))`（Task 3/4 再加数据库初始化）。README 写明：克隆 `flutter_tailwind` 到同级目录、`flutter pub get`、`dart run build_runner build --delete-conflicting-outputs`、`flutter run`、`flutter test`、`flutter test --tags perf --run-skipped`。

- [ ] **Step 6: 运行确认通过** — Run: `flutter analyze && flutter test` Expected: `No issues found!`；全部 PASS（perf 两项显示为 skipped）

- [ ] **Step 7: Commit** — `git commit -m "feat(app): app shell with tabs, theme and tailwind colors"`

---

### Task 2: 核心序列化（BeadGrid、参数、构图）

**Files:**
- Create: `lib/core/grid/grid_codec.dart`、`lib/core/imaging/params_json.dart`
- Test: `test/core/grid/grid_codec_test.dart`、`test/core/imaging/params_json_test.dart`

**Interfaces:**
- Consumes: 阶段 1 的 `BeadGrid`、`ProcessParams`、`Preset`、`Smoothing`、`Composition`、`FitMode`、`GridAlign`
- Produces:
  - `Uint8List encodeGrid(BeadGrid g)`；`BeadGrid decodeGrid(Uint8List bytes)` — 格式：ASCII `PDG1`（4 字节）+ width(u16 LE) + height(u16 LE) + paletteId 长度(u8) + paletteId(UTF-8) + cells(u16 LE × w×h)。魔数不对、长度不符抛 `FormatException`
  - `Map<String, Object?> paramsToJson(ProcessParams p)`；`ProcessParams paramsFromJson(Map<String, Object?> j)` — 枚举存 `name`；缺失字段用该 `preset` 的默认值补齐（以后加字段时老数据还能读）；未知枚举名抛 `FormatException`
  - `Map<String, Object?> compositionToJson(Composition c)`；`Composition compositionFromJson(Map<String, Object?> j)`

- [ ] **Step 1: 写失败测试**

```dart
// grid_codec_test.dart
test('round trip', () {
  final g = BeadGrid(3, 2, 'mard-221')..set(0, 0, 1)..set(2, 1, 291);
  final d = decodeGrid(encodeGrid(g));
  expect((d.width, d.height, d.paletteId), (3, 2, 'mard-221'));
  expect(d.cells, g.cells);
});
test('header layout', () {
  final b = encodeGrid(BeadGrid(3, 2, 'ab'));
  expect(ascii.decode(b.sublist(0, 4)), 'PDG1');
  expect(b.length, 4 + 2 + 2 + 1 + 2 + 3 * 2 * 2);
});
test('rejects bad magic and truncated data', () {
  final b = encodeGrid(BeadGrid(2, 2, 'x'));
  expect(() => decodeGrid(Uint8List.fromList([...b]..[0] = 0x58)), throwsFormatException);
  expect(() => decodeGrid(b.sublist(0, b.length - 1)), throwsFormatException);
  expect(() => decodeGrid(Uint8List(3)), throwsFormatException);
});
// params_json_test.dart
test('params round trip for every preset', () {
  for (final p in Preset.values) {
    final x = ProcessParams.forPreset(p).copyWith(colorCount: 33, dither: true, outlineColorIndex: 7);
    expect(paramsFromJson(paramsToJson(x)), x);
  }
});
test('missing fields fall back to preset defaults', () {
  expect(paramsFromJson({'preset': 'pet'}), ProcessParams.forPreset(Preset.pet));
});
test('unknown enum throws', () {
  expect(() => paramsFromJson({'preset': 'nope'}), throwsFormatException);
});
test('composition round trip', () {
  const c = Composition(fit: FitMode.contain, zoom: 2.5, offsetX: -0.3, offsetY: 1, align: GridAlign.topLeft);
  expect(compositionFromJson(compositionToJson(c)), c);
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/core/grid/grid_codec_test.dart test/core/imaging/params_json_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(core): grid binary codec and params/composition json"`

---

### Task 3: drift 数据库

**Files:**
- Create: `lib/data/db/app_database.dart`、`lib/data/db/app_database.g.dart`（build_runner 生成，提交）
- Create: `lib/app/providers.dart`
- Modify: `lib/main.dart`
- Test: `test/data/app_database_test.dart`

**Interfaces:**
- Produces（drift 表，`schemaVersion => 1`）：
  - `Projects`：`id` int 自增主键；`name` text；`createdAt`、`updatedAt` dateTime；`paletteId` text；`boardPegs` int；`cols` int；`rows` int；`paramsJson` text；`compositionJson` text；`hasManualEdits` bool 默认 false；`progressJson` text 默认 `'{}'`（阶段 4 使用）；`sourceFile` text（相对路径）；`maskFile` text 可空；`gridFile` text；`thumbnailFile` text
  - `InventoryItems`：`paletteId` text、`code` text（联合主键）；`owned` bool；`count` int 可空（null = 只标拥有不计数）
  - `ColorOverrides`：`paletteId` text、`code` text（联合主键）；`hex` text（`#RRGGBB` 大写）
  - `SettingsEntries`：`key` text 主键；`value` text
  - `class AppDatabase extends _$AppDatabase { AppDatabase(QueryExecutor e); }`；工厂 `AppDatabase.open(Directory root)` 用 `NativeDatabase.createInBackground(File(p.join(root.path, 'pindou.sqlite')))`
- Produces（`providers.dart`）：
  - `final storageRootProvider = Provider<Directory>((ref) => throw UnimplementedError());`
  - `final appDatabaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());`
  - `main()`：`WidgetsFlutterBinding.ensureInitialized()` → `root = await getApplicationDocumentsDirectory()` → `db = AppDatabase.open(root)` → `ProviderScope(overrides: [storageRootProvider.overrideWithValue(root), appDatabaseProvider.overrideWithValue(db)], …)`

- [ ] **Step 1: 写失败测试**（`AppDatabase(NativeDatabase.memory())`）

```dart
test('schema version 1 and tables usable', () async {
  final db = AppDatabase(NativeDatabase.memory());
  expect(db.schemaVersion, 1);
  await db.into(db.settingsEntries).insert(SettingsEntriesCompanion.insert(key: 'k', value: 'v'));
  expect((await db.select(db.settingsEntries).getSingle()).value, 'v');
  await db.close();
});
test('inventory primary key is palette + code', () async {
  // 同一 code 在 mard-221 和 mard-291 各插一行 → 2 行；同 palette 同 code 再插 → insertOnConflictUpdate 后仍 2 行
});
test('project defaults', () async {
  // 插入只填必填列的项目 → hasManualEdits == false，progressJson == '{}'，maskFile == null
});
```

- [ ] **Step 2: 运行确认失败** — Run: `flutter test test/data/app_database_test.dart` Expected: 编译失败

- [ ] **Step 3: 实现表定义，生成代码** — Run: `dart run build_runner build --delete-conflicting-outputs` Expected: `Succeeded`，生成 `app_database.g.dart`

- [ ] **Step 4: 运行确认通过** — Run: `flutter test test/data/app_database_test.dart && flutter test test/app/` Expected: PASS（Task 1 的测试在 `ProviderScope` 里给两个 provider 传测试值：临时目录 + 内存数据库）

- [ ] **Step 5: Commit** — `git commit -m "feat(data): drift database schema"`

---

### Task 4: 作品存储 ProjectStore

**Files:**
- Create: `lib/data/project_store.dart`
- Modify: `lib/app/providers.dart`
- Test: `test/data/project_store_test.dart`

**Interfaces:**
- Consumes: `AppDatabase`、`encodeGrid/decodeGrid`、`paramsToJson/FromJson`、`compositionToJson/FromJson`、`BoardType`、`BoardLayout`
- Produces:
  - `class ProjectSetup { final String paletteId; final BoardType board; final int cols, rows; final ProcessParams params; final Composition composition; }`
  - `class ProjectSummary { final int id; final String name; final DateTime createdAt, updatedAt; final String paletteId; final BoardType board; final int cols, rows; final File thumbnail; }`（`thumbnail` 是拼好的绝对路径，文件不一定存在）
  - `class ProjectStore { ProjectStore(AppDatabase db, Directory root);`
    - `Stream<List<ProjectSummary>> watchAll()` — 按 `updatedAt` 倒序
    - `Future<int> create({required String name, required ProjectSetup setup, required Uint8List sourcePng, required BeadGrid grid, required Uint8List thumbnailPng})` — 先插行拿 id，再写 `<root>/projects/<id>/source.png`、`grid.bin`、`thumb.png`，库里存文件名 `source.png`/`grid.bin`/`thumb.png`
    - `Future<BeadGrid> loadGrid(int id)`；`File sourceFile(int id)`；`Directory projectDir(int id)`
    - `Future<void> rename(int id, String name)` — `trim()` 后为空或超过 40 个字符抛 `ArgumentError`；成功时更新 `updatedAt`
    - `Future<int> duplicate(int id)` — 新行名为 `'<原名> 副本'`（超 40 字符时截断原名部分），复制目录内存在的文件，缺失的文件跳过；返回新 id
    - `Future<void> delete(int id)` — 删行；目录不存在也不报错
  - `final projectStoreProvider = Provider<ProjectStore>((ref) => ProjectStore(ref.watch(appDatabaseProvider), ref.watch(storageRootProvider)));`
  - `final projectsProvider = StreamProvider<List<ProjectSummary>>((ref) => ref.watch(projectStoreProvider).watchAll());`
- 测试辅助（放 `test/helpers/fixtures.dart`，后续任务共用）：`ProjectSetup testSetup()`（mard-221、52 钉、1×1、cartoon、默认构图）、`Uint8List tinyPng()`（任意固定字节即可，存储层不解码）

- [ ] **Step 1: 写失败测试**（每个测试用 `Directory.systemTemp.createTempSync()` + 内存数据库）

```dart
test('create writes files with relative names', () async {
  final id = await store.create(name: '小猫', setup: testSetup(), sourcePng: tinyPng(), grid: BeadGrid(52, 52, 'mard-221')..set(0, 0, 5), thumbnailPng: tinyPng());
  expect(File(p.join(root.path, 'projects', '$id', 'grid.bin')).existsSync(), isTrue);
  final row = await (db.select(db.projects)..where((t) => t.id.equals(id))).getSingle();
  expect(row.gridFile, 'grid.bin');
  expect(row.sourceFile, 'source.png');
  expect((await store.loadGrid(id)).at(0, 0), 5);
});
test('survives storage root moving (iOS update)', () async {
  // create 后把 root 整个目录 rename 到 root2；用同一个 db + root2 新建 ProjectStore
  // → loadGrid 正常，watchAll().first 的 thumbnail.path 以 root2 开头
});
test('watchAll orders by updatedAt desc', () async {
  // 建 A、B；rename A → 列表第一个是 A
});
test('rename validates', () async {
  // rename(id, '  ') throwsArgumentError；41 个字符 throwsArgumentError；'  新名 ' → '新名'
});
test('duplicate copies files and names copy', () async {
  // duplicate → 名字 '小猫 副本'，新目录有 grid.bin，改新网格不影响旧网格
});
test('duplicate tolerates missing files', () async {
  // 删掉 thumb.png 后 duplicate 不抛异常，新目录没有 thumb.png 但有 grid.bin
});
test('delete removes row and directory, tolerates missing dir', () async {
  // delete 后目录不存在、watchAll 为空；先手动删目录再 delete 也不抛
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/data/project_store_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(data): project store with relative file paths"`

---

### Task 5: 库存、设置、色值修正仓库

**Files:**
- Create: `lib/data/inventory_repository.dart`、`lib/data/settings_repository.dart`、`lib/data/color_override_repository.dart`
- Modify: `lib/app/providers.dart`
- Test: `test/data/inventory_repository_test.dart`、`test/data/settings_repository_test.dart`、`test/data/color_override_repository_test.dart`

**Interfaces:**
- Consumes: `AppDatabase`、`parseHex`、`BoardType`、`Paper`、`defaultPitchMm`、`defaultShrinkPct`
- Produces:
  - `class InventoryEntry { final String code; final bool owned; final int? count; }`
  - `class InventoryRepository { InventoryRepository(AppDatabase db);`
    - `Stream<Map<String, InventoryEntry>> watch(String paletteId)`
    - `Future<void> setOwned(String paletteId, String code, bool owned)` — `owned=false` 时同时清空 count
    - `Future<void> setCount(String paletteId, String code, int? count)` — `count < 0` 抛 `ArgumentError`；非 null 时自动 `owned=true`
    - `Future<Set<String>> ownedCodes(String paletteId)`
  - `class AppSettings { final String defaultPaletteId; final BoardType defaultBoard; final double pitchMm; final double shrinkPct; final Paper paper; const AppSettings({...}); static const defaults = AppSettings(defaultPaletteId: 'mard-221', defaultBoard: BoardType.pegs52, pitchMm: 2.6, shrinkPct: 2.5, paper: Paper.a4); copyWith(...) }`
  - `class SettingsRepository { Stream<AppSettings> watch(); Future<void> save(AppSettings s); }` — 存 `SettingsEntries`，键：`defaultPaletteId`、`defaultBoard`（pegs 数字）、`pitchMm`、`shrinkPct`、`paper`（name）；缺失或无法解析的键用默认值；`save` 时 `pitchMm ∉ [2.0, 3.2]` 或 `shrinkPct ∉ [0, 10]` 或 paletteId 不在 `{'mard-221','mard-291'}` 抛 `ArgumentError`
  - `double pitchFromMeasured52(double measuredMm) => measuredMm / 51;`（设计 8.2："按实测 52 钉长度 ÷ 51"）
  - `class ColorOverrideRepository { Stream<Map<String, String>> watch(String paletteId); Future<void> set(String paletteId, String code, String hex); Future<void> clear(String paletteId, String code); }` — `set` 先 `parseHex` 校验（非法抛 `FormatException`），存大写 `#RRGGBB`
  - providers：`inventoryRepositoryProvider`、`settingsRepositoryProvider`、`colorOverrideRepositoryProvider`（`Provider`），`settingsProvider`（`StreamProvider<AppSettings>`）、`inventoryProvider`（`StreamProvider.family<Map<String, InventoryEntry>, String>`）、`colorOverridesProvider`（`StreamProvider.family<Map<String, String>, String>`）

- [ ] **Step 1: 写失败测试**

```dart
// inventory
test('per-palette inventory', () async {
  await repo.setOwned('mard-221', 'A1', true);
  expect((await repo.watch('mard-291').first).containsKey('A1'), isFalse);
  expect(await repo.ownedCodes('mard-221'), {'A1'});
});
test('setCount implies owned; unowning clears count', () async {
  await repo.setCount('mard-221', 'B2', 30);
  expect((await repo.watch('mard-221').first)['B2']!.owned, isTrue);
  await repo.setOwned('mard-221', 'B2', false);
  final e = (await repo.watch('mard-221').first)['B2'];
  expect(e == null || (e.owned == false && e.count == null), isTrue);
});
test('negative count rejected', () async {
  expect(() => repo.setCount('mard-221', 'A1', -1), throwsArgumentError);
});
// settings
test('defaults when empty', () async { expect(await repo.watch().first, AppSettings.defaults); });
test('save and reload', () async { /* pitch 2.55、paper a3、pegs104 → 读回相等 */ });
test('corrupt values fall back to defaults', () async { /* 直接写 pitchMm='abc' → 读出 2.6 */ });
test('out of range rejected', () async {
  // pitchMm 1.9 / 3.3、shrinkPct -1 / 11、paletteId 'x' → throwsArgumentError，且库里仍是旧值
});
test('pitchFromMeasured52', () { expect(pitchFromMeasured52(132.6), closeTo(2.6, 1e-9)); });
// overrides
test('set normalizes and clear removes', () async {
  await repo.set('mard-221', 'A25', 'ffd785');
  expect(await repo.watch('mard-221').first, {'A25': '#FFD785'});
  expect(await repo.watch('mard-291').first, isEmpty);
  await repo.clear('mard-221', 'A25');
  expect(await repo.watch('mard-221').first, isEmpty);
});
test('invalid hex rejected', () async { expect(() => repo.set('mard-221', 'A1', '#12'), throwsFormatException); });
```

（`AppSettings` 需要实现 `==`/`hashCode`。）

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/data/`

- [ ] **Step 5: Commit** — `git commit -m "feat(data): inventory, settings and color override repositories"`

---

### Task 6: 色卡仓库（读取 assets + 套用修正）

**Files:**
- Create: `lib/data/palette_repository.dart`
- Modify: `lib/app/providers.dart`
- Test: `test/data/palette_repository_test.dart`

**Interfaces:**
- Consumes: `Palette.fromJson`、`Palette.withOverrides`、`ColorOverrideRepository`
- Produces:
  - `const paletteIds = ['mard-221', 'mard-291'];`
  - `class PaletteRepository { PaletteRepository(AssetBundle bundle); Future<Palette> loadBase(String id); }` — 读 `assets/palettes/<id>.json`，按 id 缓存；未知 id 抛 `ArgumentError`
  - `final paletteRepositoryProvider = Provider<PaletteRepository>((ref) => PaletteRepository(rootBundle));`
  - `final paletteProvider = FutureProvider.family<Palette, String>((ref, id) async { final base = await ref.watch(paletteRepositoryProvider).loadBase(id); final ov = await ref.watch(colorOverridesProvider(id).future); return base.withOverrides(ov); });`

- [ ] **Step 1: 写失败测试**（`TestWidgetsFlutterBinding.ensureInitialized()`；用 `rootBundle`，测试环境能读到 pubspec 声明的 assets）

```dart
test('loads both palettes', () async {
  final repo = PaletteRepository(rootBundle);
  expect((await repo.loadBase('mard-221')).colors.length, 221);
  expect((await repo.loadBase('mard-291')).colors.length, 291);
  expect(() => repo.loadBase('x'), throwsArgumentError);
});
test('paletteProvider applies overrides of that palette only', () async {
  // ProviderContainer 覆盖 appDatabaseProvider（内存库）；对 mard-221 的 A1 设 '#000000'
  // → paletteProvider('mard-221') 的 A1.argb == 0xFF000000 且 lab.l≈0；paletteProvider('mard-291') 的 A1 仍为 0xFFFAF5CD
  // clear 后（invalidate provider）mard-221 的 A1 回到 0xFFFAF5CD
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/data/palette_repository_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(data): palette repository with overrides"`

---

### Task 7: 作品列表页（F11）

**Files:**
- Create: `lib/features/projects/projects_page.dart`、`lib/features/projects/project_card.dart`、`lib/features/common/format.dart`
- Modify: `lib/app/router.dart`
- Test: `test/features/projects_page_test.dart`、`test/features/format_test.dart`

**Interfaces:**
- Consumes: `projectsProvider`、`projectStoreProvider`、`finishedSizeCm`、`settingsProvider`（取 pitch/收缩率算尺寸）
- Produces:
  - `String formatDate(DateTime d)` → `'2026-12-15'`
  - `String formatBoardSummary({required BoardType board, required int cols, required int rows, required double pitchMm, required double shrinkPct})` → 例：52 钉 2×2、2.6mm、2.5% → `'2×2 块 · 52 钉 · 26.4×26.4 cm'`（尺寸保留 1 位小数）
  - `ProjectsPage`（`Key('page-projects')`）：AppBar 标题「我的作品」；空列表显示「还没有作品」；否则两列网格（`gridview.crossAxisCount2…dataBuilder`），每张卡片 `ProjectCard`
  - `ProjectCard`：缩略图（`thumbnail.existsSync()` 为真用 `thumbnail.path.image…cover…mk`，否则 `container.divider…` 占位并带 `Key('thumb-placeholder')`），名称（1 行省略），`formatBoardSummary`，`formatDate(updatedAt)`；右上角「更多」按钮（`Icons.more_horiz`，`Key('more-<id>')`）弹出底部菜单：「重命名」「复制」「删除」
  - 重命名：`AlertDialog` 内输入框（初值为原名），确定时调用 `rename`；`ArgumentError` 时在对话框内显示「名称不能为空，且不超过 40 个字」并不关闭
  - 删除：确认对话框「删除「<名称>」？此操作不可恢复。」按钮「取消」「删除」

- [ ] **Step 1: 写失败测试**（`ProviderScope` 覆盖 `storageRootProvider`=临时目录、`appDatabaseProvider`=内存库，预先用 `ProjectStore.create` 写入数据；`tester.runAsync` 处理真实文件 IO）

```dart
test('formatBoardSummary', () {
  expect(formatBoardSummary(board: BoardType.pegs52, cols: 2, rows: 2, pitchMm: 2.6, shrinkPct: 2.5), '2×2 块 · 52 钉 · 26.4×26.4 cm');
});
test('formatDate', () { expect(formatDate(DateTime(2026, 1, 5, 23)), '2026-01-05'); });
testWidgets('empty state', (t) async { /* 无数据 → find.text('还没有作品') */ });
testWidgets('lists projects newest first with summary', (t) async {
  // 先建 '旧'，再建 '新' → 第一个卡片是 '新'；显示 '1×1 块 · 52 钉 · 13.2×13.2 cm'
});
testWidgets('missing thumbnail shows placeholder', (t) async {
  // 删掉 thumb.png → find.byKey(Key('thumb-placeholder')) findsOneWidget，无异常
});
testWidgets('rename via dialog, empty name rejected', (t) async {
  // more → 重命名 → 输入 '   ' → 确定 → 对话框仍在且显示错误文案；输入 '大熊猫' → 确定 → 列表显示 '大熊猫'
});
testWidgets('duplicate and delete', (t) async {
  // more → 复制 → 出现 '小猫 副本'；more(副本) → 删除 → 确认 → 只剩 '小猫'
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/features/projects_page_test.dart test/features/format_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(projects): project list with rename, duplicate and delete"`

---

### Task 8: 库存页（F10）

**Files:**
- Create: `lib/features/inventory/inventory_page.dart`
- Modify: `lib/app/router.dart`
- Test: `test/features/inventory_page_test.dart`

**Interfaces:**
- Consumes: `paletteIds`、`paletteProvider`、`inventoryProvider`、`inventoryRepositoryProvider`、`settingsProvider`（默认选中 `defaultPaletteId`）
- Produces（`InventoryPage`，`Key('page-inventory')`）：
  - 顶部 `SegmentedButton` 切换「MARD 221」「MARD 291」（页面内状态，不改设置）
  - 统计行：`'已拥有 N / 221'`（N = owned 为真的色号数）
  - 搜索框（按色号前缀，大小写不敏感，如输入 `a2` 匹配 `A2`、`A20`…`A26`）+ 「只看已拥有」开关（`FilterChip`）
  - 色块网格（每行 6 个）：色块背景为该色，下方色号文字；已拥有显示对勾角标（`Key('owned-<code>')`）；每个色块 `Key('swatch-<code>')`
  - 点击色块切换拥有；长按弹出「设置数量」对话框：数字输入框（`keyboardType: TextInputType.number`），留空 = 只标拥有不计数；非数字或负数显示「请输入 0 或正整数」且不关闭

- [ ] **Step 1: 写失败测试**

```dart
testWidgets('tap toggles owned and updates stats', (t) async {
  // 初始 '已拥有 0 / 221'；tap swatch-A1 → owned-A1 出现、'已拥有 1 / 221'；再 tap → 消失
});
testWidgets('palettes keep separate inventories', (t) async {
  // 221 下拥有 A1；切到 MARD 291 → 'owned-A1' 不存在、'已拥有 0 / 291'；切回 → 仍拥有
});
testWidgets('search by code prefix and owned filter', (t) async {
  // 输入 'a2' → swatch-A2 存在、swatch-B1 不存在；清空、拥有 C3 后打开「只看已拥有」→ 只有 swatch-C3
});
testWidgets('long press sets count; invalid input rejected', (t) async {
  // 长按 swatch-A1 → 输入 '-3' → 确定 → 显示 '请输入 0 或正整数'；输入 '40' → 确定 → 库中 A1 count == 40 且 owned
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/features/inventory_page_test.dart`

- [ ] **Step 5: Commit** — `git commit -m "feat(inventory): per-palette bead inventory page"`

---

### Task 9: 设置页、色值修正、关于（F12）

**Files:**
- Create: `lib/features/settings/settings_page.dart`、`lib/features/settings/color_overrides_page.dart`、`lib/features/settings/about_page.dart`
- Modify: `lib/app/router.dart`
- Test: `test/features/settings_page_test.dart`、`test/features/color_overrides_page_test.dart`

**Interfaces:**
- Consumes: `settingsProvider`、`settingsRepositoryProvider`、`pitchFromMeasured52`、`paletteProvider`、`colorOverridesProvider`、`colorOverrideRepositoryProvider`
- Produces：
  - `SettingsPage`（`Key('page-settings')`）分组：
    - 「默认」：默认色卡（MARD 221 / MARD 291）、默认板型（52 / 78 / 104 钉）、打印纸张（A4 / A3）——均为点击后底部菜单单选
    - 「尺寸校准」：钉距（显示 `'2.60 mm'`），点击弹对话框「量一下 52 钉板从第 1 颗到第 52 颗钉的距离（mm）」，输入实测值 → `pitchFromMeasured52`；结果不在 2.0–3.2 时显示「数值超出范围，请重新测量」；熨烫收缩率（显示 `'2.5%'`），对话框输入 0–10
    - 「色卡」：「色值修正」→ `/settings/overrides`
    - 「其他」：「关于」→ `/settings/about`
  - `ColorOverridesPage`：顶部选色卡（同库存页）；列表显示已修正的色号（内置色块 → 修正色块，hex），每行「恢复默认」按钮（`Key('reset-<code>')`）；右下 FAB「添加修正」：输入色号（必须存在于该色卡，否则提示「没有这个色号」）+ hex（非法提示「请输入 6 位十六进制颜色，如 #FFD785」），保存后列表出现该行
  - `AboutPage`：App 名「拼豆图纸」、版本号（`0.1.0`）；「色卡数据」段落：`色卡数据来自 HansBug/pindou-color-data（MIT License），Copyright (c) 2026 HansBug。屏幕色值仅供参考，请以实物色卡为准。`

- [ ] **Step 1: 写失败测试**

```dart
testWidgets('shows defaults', (t) async {
  // 显示 'MARD 221'、'52 钉'、'A4'、'2.60 mm'、'2.5%'
});
testWidgets('calibrate pitch from measured length', (t) async {
  // 点钉距 → 输入 '130.05' → 确定 → 显示 '2.55 mm'，设置库 pitchMm≈2.55
  // 再点 → 输入 '200' → 显示 '数值超出范围，请重新测量'，pitch 仍为 2.55
});
testWidgets('change default board and paper', (t) async {
  // 默认板型 → 选 '104 钉' → 显示 '104 钉'；打印纸张 → 'A3'
});
testWidgets('about page shows license notice', (t) async {
  // 点「关于」→ find.textContaining('HansBug/pindou-color-data') findsOneWidget
});
// color_overrides_page_test.dart
testWidgets('add override, validate input, reset', (t) async {
  // FAB → 色号 'ZZ9' → 提示 '没有这个色号'；色号 'A25' + hex '#12' → 提示 hex 错误；
  // hex 'FFD785' → 列表出现 A25 与 '#FFD785'；点 reset-A25 → 列表为空
});
```

- [ ] **Step 2–4: 失败 → 实现 → 通过** — Run: `flutter test test/features/settings_page_test.dart test/features/color_overrides_page_test.dart`

- [ ] **Step 5: 全量验证**

Run: `flutter analyze && flutter test`
Expected: `No issues found!`；全部 PASS（perf skipped）。再确认：`grep -rn "package:flutter\|dart:ui\|dart:io" lib/core` 无输出；`grep -rnE "Container\(|Text\([^)]*style:" lib/features lib/app` 无输出（UI 用 flutter_tailwind）。

- [ ] **Step 6: 真机冒烟（手动）**：`flutter run` 到一台 iOS 和一台 Android：三个 Tab 可切换；库存勾选后杀掉 App 重开仍在；设置改钉距后重开仍在。

- [ ] **Step 7: Commit** — `git commit -m "feat(settings): settings, color overrides and about pages"`

---

## 本阶段不做

新建作品流程、导入图片、生成参数页（阶段 3）；编辑器、分板总览、拼豆模式（阶段 4）；导出（阶段 5）；去背景（阶段 6）。作品列表暂时没有"新建"入口，阶段 3 加。F10 中"作品用量与库存对比、提示缺多少"依赖已生成的图纸，放到阶段 4 的分板总览（本阶段的 `InventoryRepository.ownedCodes` 和 `watch` 已提供所需数据）。
