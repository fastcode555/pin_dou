# 桌面端支持与 GitHub 自动发布

## 为什么
用户希望这个 App 能在电脑上用（macOS、Windows，Linux 顺带支持），而且界面要按电脑的使用方式适配，不能只是把手机界面放大。另外，每次发版时，Android、iOS、macOS、Windows、Linux 五个平台的安装包要能自动打好，放到 GitHub 的 Release 页面供人下载。仓库会由用户改成公开。

## 目标
- 新增 macos/、windows/、linux/ 三个平台，桌面上整个流程都能走通：选图 → 去背景（手动）→ 尺寸 → 生成 → 编辑 → 导出。
- 桌面界面适配宽窗口、鼠标、触控板和键盘。
- 推一个 `v*` 标签就自动构建五个平台，并创建 Release，附上下面这些文件：
  - `pindou-<版本>-android.apk`（固定的发布签名）
  - `pindou-<版本>-ios-unsigned.ipa`（未签名，需要自行签名安装）
  - `pindou-<版本>-macos.dmg`（未签名，第一次打开要右键「打开」）
  - `pindou-<版本>-windows-setup.exe`（安装程序）
  - `pindou-<版本>-linux-x64.tar.gz`

## 不做
- 苹果开发者签名和公证、Windows 代码签名、上架应用商店。
- 桌面端的自动抠图（目前只做了 Android 和 iOS）、拍照、裁剪页。
- 往窗口里拖放图片（以后再做）。

## 平台差异（运行时按平台判断）
- **选图**：桌面上只有「从文件选择」，image_picker 在桌面会弹文件对话框。没有拍照按钮。
- **裁剪**：image_cropper 不支持桌面，选完图直接进入下一步。尺寸页的「完整放入」和缩放可以起到裁剪的作用。
- **去背景**：自动抠图通道在桌面上返回「不可用」，页面已经能处理这种情况，只是不显示「自动」按钮。
- **导出**：
  - 「保存到相册」在桌面上改为「保存到文件…」。整张图用 file_selector 弹出另存为对话框；每块板则让用户选一个文件夹，一次存进去。
  - 分享按钮只在 macOS 上保留（系统分享面板）。Windows 和 Linux 上隐藏分享，改为保存到文件。
  - 打印用 printing 插件，各平台都支持。
- **屏幕常亮**：wakelock_plus 支持桌面。

## 桌面界面适配
「宽」的定义：窗口宽度 ≥ 840 逻辑像素（Material 的 expanded 断点）。窄窗口仍然用手机布局，所以把窗口拉窄时布局会自然切换。
1. **导航**：宽窗口下，底部导航栏换成左侧 NavigationRail（作品 / 库存 / 设置）。
2. **限制内容宽度**：列表和表单类页面（作品列表、库存、设置、作品页、导出、用量）的内容最宽 720，居中显示，不会被拉成一长条。
3. **双栏页面**：宽窗口下左边放预览或画布，右边放控制面板，面板宽 360，各自独立滚动。
   - 尺寸页：左边构图预览，右边尺寸、板型、构图、图案大小。
   - 生成页：左边对比图，右边参数面板。
   - 编辑器：左边画布，右边工具、当前颜色、整色替换、网格/色号开关。
   - 拼豆模式、分板查看保持单栏，画布占满整个窗口。
4. **鼠标和触控板**：
   - 图纸视图、编辑器、构图预览、去背景页：滚轮以鼠标位置为中心缩放；macOS 触控板双指捏合也能缩放（Flutter 自带支持）。
   - 编辑器：用画笔或橡皮时，鼠标左键拖动就是在画。在任何工具下按住空格或鼠标中键拖动都可以平移画面。
   - 可以点的东西在鼠标悬停时显示手型光标（Material 控件默认就有）。
5. **键盘快捷键**（macOS 用 ⌘，Windows/Linux 用 Ctrl）：
   - 编辑器：撤销 ⌘Z；重做 ⇧⌘Z 和 Ctrl+Y；保存 ⌘S；工具切换 B 画笔、E 橡皮、I 吸管、G 油漆桶、V 移动。
6. **窗口**：标题「拼豆图纸」；默认大小 1280×800，最小 960×640。在各平台原生的 runner 里设置：macOS 用 MainFlutterWindow，Windows 用 main.cpp，Linux 用 my_application.cc。不另外引入窗口管理插件。

## 打包与 CI（`.github/workflows/release.yml`）
- **触发条件**：推送 `v*` 标签，或者手动运行（workflow_dispatch）。手动运行时只上传构建产物，不创建 Release。
- **公共步骤**：
  - 检出 pin_dou；再把公开的 fastcode555/flutter_tailwind 检出到同级目录 `../flutter_tailwind`，锁定在当前提交 b7dfcd4（写在 workflow 里，以后升级时一起改）。
  - Flutter 版本用 subosito/flutter-action 锁定为 3.27.2，和 fvm 一致。
  - 版本号从标签取，`v1.2.3` 对应 `--build-name 1.2.3`，`--build-number` 用 run number。
- **五个构建任务**，各自并行：
  - **android**（ubuntu）：把 Secrets 里的 keystore 解码到文件，生成 `key.properties`。`build.gradle` 检测到 `key.properties` 时用发布签名，否则仍用调试签名，本地开发不受影响。
  - **ios**（macos）：`flutter build ios --release --no-codesign`，然后把 `Runner.app` 放进 `Payload/` 压缩成 .ipa。iOS 最低版本从 12 调到 15。
  - 实现时补充：macOS 最低版本定为 12.0（wakelock_plus 要求 ≥ 10.15，当前 Xcode 只接受 ≥ 12）；Podfile 把所有 Pod 的最低版本统一到 15.0 / 12.0。「关于」页的版本号由 `--dart-define=APP_VERSION` 传入。
  - **macos**（macos）：`flutter build macos --release`，再用系统自带的 `hdiutil` 做成 dmg（里面有 App 和一个指向「应用程序」文件夹的快捷方式），不需要额外工具。
  - **windows**（windows）：`flutter build windows --release`，用 Inno Setup（runner 上自带 `iscc`）根据 `windows/installer.iss` 生成安装程序。安装程序带开始菜单和桌面快捷方式，可以卸载。
  - **linux**（ubuntu）：装好 GTK、ninja、clang 等编译依赖后 `flutter build linux --release`，把 bundle 打成 tar.gz。
- **release 任务**：等五个构建任务都完成后，用 softprops/action-gh-release 创建 Release，附上全部文件，自动生成更新说明。
- **测试任务**：在 ubuntu 上跑 `flutter analyze` 和 `flutter test`。测试不通过就不发布。
- **Android 签名**：我在本地用 keytool 生成 `pindou-release.jks`。这个文件不进仓库，放到 git-ignored 的 `.superpowers/` 下，同时提醒用户自己备份。用户需要在仓库 Secrets 里填 4 项：
  - `ANDROID_KEYSTORE_BASE64`
  - `ANDROID_KEYSTORE_PASSWORD`
  - `ANDROID_KEY_ALIAS`
  - `ANDROID_KEY_PASSWORD`

  没有填 Secrets 时，构建任务直接报错，而不是悄悄改用调试签名。

## 方案取舍
- macOS 打包：用 `hdiutil`。`create-dmg` 做出来的更好看，但要额外安装工具；`hdiutil` 系统自带，够用。用户指定要 dmg。
- Windows 打包：用 Inno Setup 安装程序。用户说要「exe」，安装程序最符合；zip 绿色版需要自己解压，体验差一些。MSIX 需要签名，不考虑。
- Linux 打包：用 tar.gz。AppImage 体验更好，但配置更多，以后需要再加。
- 窗口大小：在原生 runner 里设置。window_manager 插件能做得更多，但会多一个依赖，这里用不上。

## 验证
- 本地：`flutter build macos` 能成功，并实际打开窗口走一遍主流程；`flutter analyze` 和全部测试通过。
- 组件测试：宽窗口下用 NavigationRail、生成页和编辑器是双栏、编辑器快捷键可用、桌面平台显示「保存到文件」。用 `debugDefaultTargetPlatformOverride` 加窗口尺寸来模拟桌面。
- CI：推送到分支后手动运行一次 workflow，确认五个平台都能构建出来。Windows 和 Linux 我本地没法验证，以 CI 结果为准。

## 变更（2026-12-18）：每次推送都发版
- 触发条件改为：每次推送到 main，或者手动运行。不再依赖 `v*` 标签。
- 版本号取构建时的北京时间，精确到分钟。
  - Release 名称、标签（`v202612181530`）、文件名和「关于」页显示的都是 `202612181530`。
  - 同一分钟内如果已经有同名标签，加上 `-<运行号>`。
  - App 内部的版本号写成 `2026.1218.1530`：iOS 和 Windows 要求是三段数字，每段不超过 65535。这个数值随时间递增，新包可以覆盖安装旧包。
  - `--build-number` 用运行号。
- 只要测试通过就发布，哪个平台构建成功就带上哪个平台的包。失败的平台在这次运行里会显示为红色。

## 变更（2026-12-18）：Android 不再需要配置签名
- 用户不想配置 Secrets。仓库里放了一个公开签名文件 `android/app/pindou-public.jks`，口令也写在 `build.gradle` 里。本地构建和 CI 构建都用它，所以每次打出的包签名一致，可以直接覆盖安装。
- 如果配了那 4 个 Secrets，或者本地放了 `key.properties`，就改用私有签名。
- 代价：仓库公开后，任何人都能用这个签名打包。对自用 App 来说可以接受。

