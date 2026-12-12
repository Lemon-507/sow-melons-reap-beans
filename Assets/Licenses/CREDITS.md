# 第三方素材许可清单（CREDITS）

> 项目：Sow Melons, Reap Beans! — 作品集垂直切片
> 更新：2026-12-12 · 状态：**模板**（当前尚无第三方成品素材入库，M2 起逐项登记）
> 规则来源：旧仓 `docs/VSLICE_BOOTSTRAP.md` §1.3 / §5（只读）

## 登记规则（硬性）

1. 只允许 **CC0**，或**明确允许商用 / 可署名的 CC-BY**；禁止 NC / ND / 来源不明 / 需注册才能商用的素材。
2. 每个文件一行，列为：`文件名 | 作者 | 来源URL | 许可 | 用途`；未登记素材不得进入构建。
3. 下载的原始压缩包放 `Assets/_inbox/<pack名>/` 留档（不入 git）；同目录 `SOURCE.txt` 记录下载日期与来源页。
4. 素材进入构建前必须在本表补登，并在游戏内 Credits 页面与 README 的"许可与致谢"同步展示。
5. 修改 / 裁剪 / 换材质等衍生使用需在"用途"列注明；CC-BY 必须保留可识别的署名。
6. 许可文本 / 截图存 `Assets/Licenses/`，与来源 URL 一一对应。

## 素材登记表

| 文件名 | 作者 | 来源URL | 许可 | 用途 |
|---|---|---|---|---|
| （待登记） | — | — | — | — |

> 上表为占位模板：M2 四件套验证时开始逐项替换；**不要填入未核实来源的素材**。

## 说明

- 当前工程内仅有占位音效 `Assets/Audio/SFX/{shot,hurt,recycle}.wav`：由旧仓占位音效生成工具产出的
  自有占位素材（非第三方），不属本表登记范围；正式音频在 M2 / M3 替换后登记。
- Godot Engine 4.8 本体与导出模板不随仓库分发（`tools/engine/` 已 gitignore），其许可为 Godot Engine MIT，不入本表。
- 候选来源与风格约束见 `docs/VS_PLAN.md` §6 / BOOTSTRAP §5（Kenney、Quaternius、Poly Pizza、Poly Haven、
  Kenney Audio 等，均需逐条核实许可后登记）。
