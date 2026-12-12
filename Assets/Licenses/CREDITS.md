# 第三方素材许可清单（CREDITS）

> 项目：Sow Melons, Reap Beans! — 作品集垂直切片
> 更新：2026-12-13 · 状态：**M2 素材入库中（四件套 2/4 到货；已验收 4 个模型，其中 2 个许可待确认）**
> 规则来源：旧仓 `docs/VSLICE_BOOTSTRAP.md` §1.3 / §5（只读）

## 登记规则（硬性）

1. 只允许 **CC0**，或**明确允许商用 / 可署名的 CC-BY**；禁止 NC / ND / 来源不明 / 需注册才能商用的素材。
2. 每个文件一行，逐件登记：`文件名 | 作者 | 来源URL | 许可 | 用途 | 下载日期 | 存放路径`；未登记素材不得进入构建。
3. 下载的原始包放 `Assets/_inbox/<pack名>/` 留档（不入 git；该目录由 `Assets/_inbox/.gdignore` 阻止引擎导入原始包）；
   同目录 `SOURCE.txt` 记录下载日期与来源页。
4. 素材进入构建前必须在本表补登，并在游戏内 Credits 页面与 README 的"许可与致谢"同步展示。
5. 修改 / 裁剪 / 换材质等衍生使用需在"用途"列注明；CC-BY 必须保留可识别的署名。
6. 许可文本 / 截图存 `Assets/Licenses/`，与来源 URL 一一对应。

## 素材登记表

| 文件名 | 作者 | 来源URL | 许可 | 用途 | 下载日期 | 存放路径 |
|---|---|---|---|---|---|---|
| Assault_Rifle.glb | Zsky | https://poly.pizza/m/XGeBGFQxYg | **CC-BY 3.0**（须署名） | M3 霰弹枪 viewmodel 占位 / M2 枪管线备选（未修改，仅缩放/重定向） | 2026-12-13 | `Assets/Models/Weapons/AssaultRifle/`（本地，不入 git） |
| Pitchfork.glb | Poly by Google | https://poly.pizza/m/edEe1ygZiHf | **CC-BY 3.0**（须署名） | M3 锄头（近战工具）viewmodel 占位；不属 M2 四件套 | 2026-12-13 | `Assets/Models/Weapons/Pitchfork/`（本地，不入 git） |
| Pistol.glb | Quaternius | https://poly.pizza/m/J3i9KDQ3kt | **待确认**（SOURCE.txt 未给许可行；页面若为 CC0 或 CC-BY 3.0 即可用） | M2 玩家枪 viewmodel 首选（初始武器手枪）；确认前不进入构建 | 2026-12-13 | `Assets/Models/Weapons/Pistol/`（本地，不入 git） |
| Carrot.glb | Poly by Google | 待补全（文件名短码 `3oFkNid6ofx`，疑似 https://poly.pizza/m/3oFkNid6ofx） | **待确认**（Poly by Google 常见 CC-BY 3.0；SOURCE.txt 缺该行） | 快豆作物 4 阶段占位模型（用户指定套用）；确认前不进入构建 | 2026-12-13 | `Assets/Models/Crops/Carrot/`（本地，不入 git） |

## 必须展示的署名（CC-BY 3.0）

游戏内 Credits 页面、README 与发布说明必须包含（**已确认许可**的条目）：

> Assault Rifle by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza
> 原素材页：https://poly.pizza/m/XGeBGFQxYg
>
> Pitchfork by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza
> 原素材页：https://poly.pizza/m/edEe1ygZiHf

待许可确认后补充（模板）：

> Pistol by Quaternius via Poly Pizza（许可待确认：CC0 或 CC-BY 3.0）
> Carrot by Poly by Google via Poly Pizza（许可待确认：CC-BY 3.0，需补来源 URL）

（原始来源记录：`Assets/_inbox/SOURCE.txt`，本地留档；若后续对模型做减面/合并材质等修改，须在用途列注明"已修改"。）

## 说明

- 占位音效 `Assets/Audio/SFX/{shot,hurt,recycle}.wav` 为自有占位素材（`tools/gen_placeholder_audio.py` 生成），
  不属第三方登记范围；正式音频在 M2 / M3 替换后登记。
- Godot Engine 4.8 本体与导出模板不随仓库分发（`tools/engine/` 已 gitignore），其许可为 Godot Engine MIT，不入本表。
- 候选来源与风格约束见 `docs/VS_PLAN.md` §6 / BOOTSTRAP §5（Kenney、Quaternius、Poly Pizza、Poly Haven、
  Kenney Audio 等，均需逐条核实许可后登记）。
- 二进制素材按 D-003 不进 git；本表是"可复现 + 合规"的唯一依据。
