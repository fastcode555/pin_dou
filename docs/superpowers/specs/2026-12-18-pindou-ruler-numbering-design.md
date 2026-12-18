# 整图坐标编号：每块板从 1 开始 / 连续递增

**问题**：导出「整张图」时，四周的行列号整图连续编号。104 钉板时第二块板从 105 开始，对着板拼不直观。
（每块板单独导出的图、PDF 不受影响：前者本来就从 1 开始，后者不印行列号。）

**做法**（用户选定）：设置里加一项「整图坐标编号」，二选一：

- 每块板从 1 开始（默认）：列号、行号在每条板界处重新从 1 数，即第 i 格显示 `i % 钉数 + 1`。
- 整图连续递增：保持原来的 1…N。

**实现**

- `AppSettings.rulerNumbering`（`RulerNumbering.perBoard | continuous`），存 settings 表 key `rulerNumbering`，未知值回落默认。
- `renderPatternImage(numberEvery:)`：> 0 时编号每 `numberEvery` 格重新从 1 开始；字号按实际出现的最大编号定。
- 导出页整图：`numberEvery: perBoard ? 板钉数 : 0`。
- 设置页「默认」组加「整图坐标编号」，底部弹出二选一。
