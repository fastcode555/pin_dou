# 拼豆图纸

**简体中文** | [English](docs/i18n/README.en.md) | [日本語](docs/i18n/README.ja.md) | [한국어](docs/i18n/README.ko.md) | [Deutsch](docs/i18n/README.de.md) | [Français](docs/i18n/README.fr.md) | [Español](docs/i18n/README.es.md)

把一张图片变成拼豆图纸：按国内常见的 2.6 mm 豆子、方形拼豆板生成，自动分板、标好色号，可以照着屏幕拼，也可以 1:1 打印出来垫在板子下面。

支持 Android、iOS、macOS、Windows、Linux。

**[⬇ 下载最新版本](https://github.com/fastcode555/pin_dou/releases/latest)**

## 效果示例

一张图片，分别生成 52×52、78×78、104×104 格的图纸（点图片看大图）：

| 原图 | 52 × 52 | 78 × 78 | 104 × 104 |
|:---:|:---:|:---:|:---:|
| <img src="pictures/1_picture.jpg" width="180"> | <a href="pictures/1_52x52.jpg"><img src="pictures/1_52x52.jpg" width="180"></a> | <a href="pictures/1_78x78.jpg"><img src="pictures/1_78x78.jpg" width="180"></a> | <a href="pictures/1_104x104.jpg"><img src="pictures/1_104x104.jpg" width="180"></a> |
| <img src="pictures/2_picture.jpg" width="180"> | <a href="pictures/2_52x52.jpg"><img src="pictures/2_52x52.jpg" width="180"></a> | <a href="pictures/2_78x78.jpg"><img src="pictures/2_78x78.jpg" width="180"></a> | <a href="pictures/2_104x104.jpg"><img src="pictures/2_104x104.jpg" width="180"></a> |

导出的整张图包含：每颗豆子的色号、四周的行列号、每 13 格一条粗线方便数格、板与板之间的分界线，以及底部按用量排序的颜色清单（如「52×52 / 12色 / 共994颗」）。

<p align="center"><img src="pictures/2_52x52.jpg" width="640"></p>

## 功能

### 从图片到图纸

- **导入图片**：从相册选、拍照，桌面端从文件选择；可以先粗裁掉不要的部分。
- **去背景**（可跳过）：自动抠图（手机端，系统主体识别）、去纯色背景、魔棒、橡皮擦除与恢复。
- **尺寸与构图**：
  - 按板数：选板型（52 / 78 / 104 钉）和横竖块数。
  - 按成品宽度：输入想要的宽度（cm）。
  - 在预览里拖动、缩放，选要保留的区域；图案可居中或靠左上。
- **生成图纸**：
  - 色卡：MARD 221 色、MARD 291 色。
  - 预设：卡通、人像、宠物。
  - 可调参数：亮度、对比度、平滑、抖动、孤豆清理、每格取多数色、漫画线条（加深眼睛、嘴等图里已有的深色线）。
  - 「只用我有的颜色」：只用库存里有的颜色生成。
  - 原图和图纸可以对比着看。

### 编辑与拼豆

- **编辑图纸**：画笔、橡皮、吸管、油漆桶、整色替换，撤销 / 重做，可开关色号和网格；桌面端支持快捷键和鼠标滚轮缩放。
- **分板总览**：按 A1、A2、B1… 给每块板编号（行用字母、列用数字），每块板单独看图纸和用量，并和库存对比，提示哪些颜色够、哪些缺。
- **拼豆模式**：
  - 一块板占满整个屏幕，上一块 / 下一块切换。
  - 点一个颜色，只高亮这种颜色。
  - 点格子标记已拼；长按颜色，把这种颜色一次全部标记为已拼。
  - 显示完成百分比，进度自动保存。
  - 支持镜像，拼豆时屏幕保持常亮。

### 导出与打印

- **图片**：整张图或每块板单独一张，PNG / JPG；手机上保存到相册或分享，桌面端保存到文件。
- **1:1 打印 PDF**：
  - 按设置的钉距原尺寸打印，每页带 10 cm 校准标尺。
  - 纸张可选 A4 / A3；大板放不下时自动分页，并标出拼接线。
  - 文件末尾附全图缩略图和用量清单。
- **用量清单**：复制或分享，买豆子时对着看。
- **镜像**：左右翻转，用于从背面熨烫或把图纸垫在板子背面的情况。

### 管理与设置

- **我的作品**：本地保存，可以复制、重命名、删除。
- **我的豆子**：按色卡记录拥有哪些颜色、各有多少。
- **设置**：
  - 默认色卡、默认板型、打印纸张。
  - 整图坐标编号：每块板从 1 开始，或整张图连续递增。
  - 钉距校准（量 52 钉板第 1 到第 52 颗钉的距离即可）、熨烫收缩率、色值修正。

## 下载安装

在 [Releases](https://github.com/fastcode555/pin_dou/releases/latest) 下载对应平台的安装包。每次代码推送都会自动打包，版本号是北京时间（年月日时分）。

| 平台 | 文件 | 说明 |
|---|---|---|
| Android | `*-android.apk` | 直接安装 |
| iOS | `*-ios-unsigned.ipa` | 未签名，需要自行签名或用侧载工具安装 |
| macOS | `*-macos.dmg` | 拖到「应用程序」；首次打开如被拦截，右键选「打开」 |
| Windows | `*-windows-setup.exe` | 安装程序 |
| Linux | `*-linux-x64.tar.gz` | 解压后运行 `pin_dou` |

## 开发

基于 Flutter 3.27。UI 依赖 [flutter_tailwind](https://github.com/fastcode555/flutter_tailwind)（路径依赖），需要克隆到本仓库的同级目录：

```bash
git clone https://github.com/fastcode555/flutter_tailwind.git ../flutter_tailwind
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # 生成 drift 代码
```

flutter_tailwind 需不早于提交 `b7dfcd4`。

```bash
flutter run                                    # 真机首次选图/拍照会请求相册、相机权限
flutter test                                   # 单元与组件测试（性能测试默认跳过）
flutter test --tags perf --run-skipped         # 性能测试
```

- 设计文档：`docs/superpowers/specs/2026-12-14-pindou-app-design.md`
- 开发路线图：`docs/superpowers/plans/2026-12-14-pindou-roadmap.md`

## 数据来源

色卡数据来自 [HansBug/pindou-color-data](https://github.com/HansBug/pindou-color-data)（MIT），见 `tool/palette_src/`。
