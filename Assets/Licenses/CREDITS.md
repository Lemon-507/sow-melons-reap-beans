# 第三方素材许可清单（CREDITS）

> 项目：Sow Melons, Reap Beans! — 作品集垂直切片
> 更新：2026-12-13 · 状态：**M2 四件套已接入 + 美术风格已冻结**；许可：Kenney 两包 CC0 已确认，Pistol / Carrot Character 素材页未提供许可文本行（按最保守方式署名，见下方"许可信息完整性说明"）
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
| Pistol.glb | Quaternius | https://poly.pizza/m/J3i9KDQ3kt | **Free（官网仅标注免费，未提供许可文本行）**；按最保守方式采用 CC-BY 3.0 署名，作者/来源/日期留档 | **M2 四件套 #1** 玩家枪 viewmodel（第一人称，仅枪无手臂；未修改，仅缩放/重定向） | 2026-12-13 | `Assets/Models/Weapons/Pistol/`（本地，不入 git） |
| Carrot.glb | Poly by Google | https://poly.pizza/m/3oFkNid6ofx | **CC-BY 3.0**（须署名） | **M2 四件套 #2** 快豆作物 4 阶段占位模型（用户指定；按阶段缩放/换色） | 2026-12-13 | `Assets/Models/Crops/Carrot/`（本地，不入 git） |
| CarrotCharacter.glb | Polygonal Mind | https://poly.pizza/m/iLXK3xuc0y | **官网未提供许可文本行**；按最保守方式采用 CC-BY 3.0 署名，作者/来源/日期留档 | **M2 四件套 #3** 豆怪/瓜怪占位模型（无骨骼动画 → 程序化动作；M3 若换许可明确素材则替换） | 2026-12-13 | `Assets/Models/Monsters/CarrotCharacter/`（本地，不入 git） |
| spark_04.png（Kenney Particle Pack 1.1） | Kenney Vleugels（Kenney.nl） | https://kenney.nl/assets/particle-pack | **CC0 1.0**（可商用，署名可选） | **M2 四件套 #4** 击杀 VFX 粒子贴图（512×512，KillBurst） | 2026-12-13 | `Assets/Textures/VFX/spark_04.png`；原始包 `Assets/_inbox/kenney_particle-pack/` |
| kill_it.ogg（Kenney Voiceover Pack: Fighter） | Kenney Vleugels（Kenney.nl） | https://kenney.nl/assets/voiceover-pack-fighter | **CC0 1.0**（可商用，署名可选） | **M2 附加音效** 击杀确认音占位（走 Sfx.play_by_name；M5 换正式音效） | 2026-12-13 | `Assets/Audio/SFX/kill_it.ogg`；原始包 `Assets/_inbox/kenney_voiceover-pack-fighter/` |
| Assault_Rifle.glb | Zsky | https://poly.pizza/m/XGeBGFQxYg | **CC-BY 3.0**（须署名） | M3 霰弹枪 viewmodel 占位 / M2 备选（未修改，仅缩放/重定向） | 2026-12-13 | `Assets/Models/Weapons/AssaultRifle/`（本地，不入 git） |
| Pitchfork.glb | Poly by Google | https://poly.pizza/m/edEe1ygZiHf | **CC-BY 3.0**（须署名） | M3 锄头（近战工具）viewmodel 占位；不属 M2 四件套 | 2026-12-13 | `Assets/Models/Weapons/Pitchfork/`（本地，不入 git） |

## 必须展示的署名

游戏内 Credits 页面、README 与发布说明必须包含（CC-BY 条目；CC0 条目建议注明但非强制）：

> Pistol by Quaternius via Poly Pizza — https://poly.pizza/m/J3i9KDQ3kt（Free/CC0，按 CC-BY 保守署名）
>
> Carrot by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/3oFkNid6ofx
>
> Carrot Character by Polygonal Mind via Poly Pizza — https://poly.pizza/m/iLXK3xuc0y（许可文本待补，保守署名）
>
> Assault Rifle by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/XGeBGFQxYg
>
> Pitchfork by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/edEe1ygZiHf
>
> Particle Pack (1.1) & Voiceover Pack: Fighter by Kenney Vleugels (Kenney.nl) — CC0 1.0 — https://kenney.nl/assets/particle-pack · https://kenney.nl/assets/voiceover-pack-fighter

## 许可信息完整性说明（Pistol / Carrot Character）

- 这两件资产的素材页**只提供作者、来源 URL 与"免费"标识，没有可复制的许可文本行**；用户 2026-12-13 已核实官网仅提供这些信息（见 `Assets/_inbox/SOURCE.txt`）。
- 处理方式（D-014）：保留作者 / 来源 URL / 下载日期作为证据，并在游戏内 Credits、README 与发布说明中**按最保守的 CC-BY 3.0 方式署名**（即使实际可能为 CC0，多署名不违规）；仅用于本项目，不再分发原始素材。
- 风险登记：若目标发布平台要求更严格的许可证明，M6 前可将这两件占位资产替换为许可文本明确的同类 CC0 资产（不影响逻辑/工程）。

（原始来源记录：`Assets/_inbox/SOURCE.txt` 与两个 Kenney 包的 `License.txt`，本地留档；
若后续对模型做减面/合并材质等修改，须在用途列注明"已修改"。）

## 说明

- 占位音效 `Assets/Audio/SFX/{shot,hurt,recycle}.wav` 为自有占位素材（`tools/gen_placeholder_audio.py` 生成），不属第三方登记范围。
- Godot Engine 4.8 本体与导出模板不随仓库分发（`tools/engine/` 已 gitignore），其许可为 Godot Engine MIT，不入本表。
- 候选来源与风格约束见 `docs/VS_PLAN.md` §6 / BOOTSTRAP §5。
- 二进制素材按 D-003 不进 git；本表是"可复现 + 合规"的唯一依据。
