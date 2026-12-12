# M2 素材下载清单（四件套 Spike）

> 用途：M2「美术管线 Spike」只需验证**四件套 + 1 音效**，用于定风格、跑通 GLB→Godot 管线，**先不要批量下载**。
> 下载方式：你在浏览器下载后，原始包放到 `Assets/_inbox/<pack名>/`（该目录不入 git），
> 并写一行 `SOURCE.txt`（来源页 URL + 作者 + 许可 + 下载日期）。我负责导入、整理、登记 CREDITS。
> 许可红线：只收 **CC0** 或**明确允许商用/可署名的 CC-BY**；禁止 NC / ND / 来源不明 / 需注册才能商用的素材。

## 0. 当前到货状态与资产映射（2026-12-13）

**四件套定义（BOOTSTRAP §6 M2）**：① 1 把玩家枪 viewmodel ② 快豆作物 4 阶段 ③ 1 个豆怪 ④ 1 个 VFX；
另加 **1 个音效**（= 4 类美术资产 + 1 音效，**不是"4 把武器"**）。

| # | 四件套类别 | 状态 | 已到货资产 / 技术档案 |
|---|---|---|---|
| 1 | 玩家枪 viewmodel（1 把） | ✅ 已到（2 选 1） | **`Pistol.glb`（首选，初始武器手枪）**：968 tris、3 材质、无贴图/动画/骨骼、AABB 0.0182×0.0031×0.0120（缩放≈12 至枪长 0.22m）、Godot 4.8 导入 PASS；`Assault_Rifle.glb`（备选）：968 tris、3 材质、AABB 0.272×1.495×4.627（缩放≈0.195 至 0.9m）、导入 PASS |
| 2 | 快豆 4 阶段 | ✅ 已到 | **`Carrot.glb`（用户指定套用）**：598 tris、2 材质、无贴图/动画、AABB 1.212×4.335×0.940（按株高 ~1.0m 缩放≈0.23；4 阶段用缩放/换色实现） |
| 3 | 豆怪 | ⏳ 缺 | 优先自带 `idle/move/attack` 动画的包 |
| 4 | VFX | ⏳ 缺 | Kenney Particle Pack（CC0） |
| 5 | 音效（射击） | ⏳ 缺 | Kenney Audio / Freesound CC0；管线可先用自有占位 `shot.wav` 打通 |

**额外到货（不属 M2 四件套，M3 备用）**：

| 文件 | 映射 | 技术档案 |
|---|---|---|
| `Pitchfork.glb`（草叉） | M3 锄头（近战工具）viewmodel 占位 | 600 tris、4 材质、无贴图/动画、AABB 1.021×0.205×6.629（按叉长 ~1.6m 缩放≈0.24）、导入 PASS |
| `Assault_Rifle.glb`（步枪） | M3 霰弹枪 viewmodel 占位（游戏无"步枪"槽位） | 见上 |

**游戏武器槽位 vs 资产**（MVP 槽位：手枪 / 喷壶 / 锄头 / 霰弹枪）：
`Pistol`→手枪；`Pitchfork`→锄头；`Assault_Rifle`→霰弹枪（占位，M3 换正式霰弹枪模型）；`喷壶`模型待 M3 补。

**许可状态**：Assault Rifle / Pitchfork = **CC-BY 3.0 已确认**（须署名）；
Pistol / Carrot = **待用户补许可行**（`SOURCE.txt` 缺该行；确认前不进入构建，仅本地验证）。

> 已到货资产会被复制到 `Assets/Models/...`（本地，不入 git），原始包留在 `Assets/_inbox/`；
> 每件到货后用 `tools/probe_glb.gd` 只读探针验收（可加载性 / 三角面 / 材质 / 贴图 / 动画 / 尺寸），再登记 CREDITS。
> 示例：`tools/engine/godot.exe --headless --path . --script res://tools/probe_glb.gd -- res://Assets/Models/Weapons/Pistol/Pistol.glb`

## 1. 先定风格路线（三选一，M2 冻结）

| 路线 | 特征 | 候选来源 | 适配度 |
|---|---|---|---|
| A. Blocky 低模（推荐先试） | 方块化造型、纯色贴图、风格统一最省事 | Kenney 3D kits（CC0，https://kenney.nl/assets/category:3D） | 与现有灰盒比例最接近，批量资产最容易统一 |
| B. 低多边形 Low-poly | 三角面低模、柔和色块，比 A 更"游戏美术" | Quaternius（CC0，https://quaternius.com）、Poly Pizza 筛 CC0（https://poly.pizza） | 作物/怪物更有造型感，武器需挑同调 |
| C. Retro FPS | 复古低分辨纹理 + 硬边，风格强烈 | Quaternius 部分包 + Kenney + 自制调色 | 风险最高：武器/怪物混搭容易破风格，只在 A/B 不满意时选 |

> 建议：M2 四件套先按 **A 或 B** 下载验证；最终路线写进 `docs/ART_BIBLE.md` 后不得中途更换。

## 2. 四件套（M2 必须）

| # | 类别 | 需求 | 建议候选 | 备注 |
|---|---|---|---|---|
| 1 | **玩家枪 viewmodel** | 1 把枪/工具的第一人称模型；只做"枪-only"，不做手臂骨骼动画；需要能放在相机前 | Kenney Blaster Kit（CC0）；Poly Pizza 单件 CC0 武器 | `.glb/.gltf` 优先；需贴近相机时无明显穿模 |
| 2 | **快豆作物 4 阶段** | 种子/发芽、成长、成熟、变异预警 4 个可区分外观；无现成 4 阶段就用同模型缩放/换色组合 | Quaternius 植物/作物包；Kenney 3D 自然件 | 模型原点在脚底、-Z 正面；每模型材质 ≤ 2 |
| 3 | **豆怪** | 1 个普通怪，最好自带 `idle/move/attack/hit/death` 中至少 2 个动画 | Quaternius 怪物包；Kenney 3D 角色件 | 有骨骼动画优先但不强制（可程序化 bobbing） |
| 4 | **VFX** | 1 个打击/击杀粒子效果（后续扩展到水花/施肥/枪口火焰等） | Kenney Particle Pack（CC0，https://kenney.nl/assets/particle-pack） | 贴图 png 优先 ≤ 512；粒子数 < 300 |

## 3. 四件套配 1 音效（M2 附加）

| 类别 | 需求 | 建议候选 |
|---|---|---|
| 音效 | 1 个射击音（其余 M5 补：受击/回收/UI/浇水/施肥/击杀等 ~25 个） | Kenney Audio（CC0，https://kenney.nl/assets/category:Audio）；Freesound 筛 CC0 |

## 4. M2 暂不需要下载（M3–M6 再按需）

- 环境套件（地面/围栏/高台/掩体/商店/回收站/装饰）→ M3/M4
- HDRI / 天空 / 光照贴图（Poly Haven CC0）→ M4
- UI 套件/字体（Kenney UI Pack CC0 + Google Fonts OFL）→ M5
- 音乐循环 → M5
- 第一人称手臂（可选 WRAD ARMS CC0）→ 仅在 A/B 路线需要时再评估

## 5. 下载与交付规格（减少返工）

1. **格式**：`.glb` 或 `.gltf + .bin + 贴图` 优先；`.fbx` 可接受（我会转）；避免 `.blend`（本机无 Blender 流程）。
2. **贴图**：png/jpg ≤ 1024（UI 除外），与模型同包。
3. **体积**：单包尽量 < 100 MB；同风格包成套下载（不要两套明显不同风格混搭）。
4. **放法**：
   ```text
   Assets/_inbox/
     <pack名>/                 ← 原始压缩包解压内容（保留 zip 也行）
       SOURCE.txt              ← 来源URL / 作者 / 许可 / 下载日期
   ```
   `Assets/_inbox/.gdignore`（已随工程维护）会让 Godot 跳过整个原始包目录；**不要删除它**。
   采用/试用的单个资产由我在验收后复制到 `Assets/Models|Textures|Audio/...` 对应类别目录。
5. **不要**改工程内场景/代码；素材我来导入。下载完告诉我包名清单即可。

## 6. 到货后我做什么（M2 验收）

- 用 `tools/probe_glb.gd` 对每件资产做 headless 只读验收（可加载性 / 三角面 / 材质 / 贴图 / 动画 / AABB 尺寸）；
- 导入 4 件套 + 1 音效，验证：GLB 导入规范、动画命名（`idle/move/attack/hit/death/grow`）、
  材质/贴图预算、原点/-Z 朝向、许可登记 CREDITS；
- 按 D-008 做「逻辑实例 / Visual 子场景 / 碰撞」三层拆分（`VisualController.gd` 信号桥）；
- 灰盒 vs 美术对比截图（`dev.ps1 shot`），60 FPS 预算检查；
- 输出 `docs/ART_BIBLE.md`（色板 5–7 色、光照方向、材质粗糙度区间）+ `docs/ART_PIPELINE.md`；
- 冻结风格，之后 M3 才批量下载/量产。
