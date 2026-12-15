# 拼豆图纸（pin_dou）

把图片转换成 2.6mm 拼豆图纸、按方板分板的 Flutter App（iOS / Android，自用）。

设计文档：`docs/superpowers/specs/2026-12-14-pindou-app-design.md`
开发路线图：`docs/superpowers/plans/2026-12-14-pindou-roadmap.md`

## 准备

UI 依赖本地库 [flutter_tailwind](https://github.com/fastcode555/flutter_tailwind)（路径依赖），需克隆到本仓库的同级目录：

```bash
git clone https://github.com/fastcode555/flutter_tailwind.git ../flutter_tailwind
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # 生成 drift 代码
```

flutter_tailwind 需不早于提交 `b7dfcd4`（图片无穷尺寸修复、`click(debounce:)`、导出 `Debouncer`）。

## 运行与测试

```bash
flutter run                                    # 真机首次选图/拍照会请求相册、相机权限
flutter test                                   # 单元与组件测试（性能测试默认跳过）
flutter test --tags perf --run-skipped         # 性能测试
```

## 数据来源

色卡数据来自 [HansBug/pindou-color-data](https://github.com/HansBug/pindou-color-data)（MIT），见 `tool/palette_src/`。
