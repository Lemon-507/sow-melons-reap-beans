# M2 素材下载清单（四件套 Spike）

> 用途：M2「美术管线 Spike」四件套已验证完成（2026-12-13）；本文件同时作为 **M3 批量资产下载清单**（§7）。
> 下载方式：你在浏览器下载后，原始包放到 `Assets/_inbox/<pack名>/`（该目录不入 git），
> 并写一行 `SOURCE.txt`（来源页 URL + 作者 + 许可 + 下载日期）。我负责导入、整理、登记 CREDITS。
> 许可红线：只收 **CC0** 或**明确允许商用/可署名的 CC-BY**；禁止 NC / ND / 来源不明 / 需注册才能商用的素材。

## 0. 当前到货状态与资产映射（2026-12-13，M2 四件套已全部接入）

**四件套定义（BOOTSTRAP §6 M2）**：① 1 把玩家枪 viewmodel ② 快豆作物 4 阶段 ③ 1 个豆怪 ④ 1 个 VFX；
另加 **1 个音效**（= 4 类美术资产 + 1 音效，**不是"4 把武器"**）。

| # | 四件套类别 | 状态 | 落地资产 / 技术档案 |
|---|---|---|---|
| 1 | 玩家枪 viewmodel | ✅ 已接入 | **`Pistol.glb`**（Quaternius，Free/CC0）→ `Scenes/Player/ViewModel.tscn`：968 tris、3 材质、无贴图/动画；包装缩放 ×0.121（模型内部 ×100）；含晃动/后坐力（只读逻辑+订阅 `tool_used`） |
| 2 | 快豆 4 阶段 | ✅ 已接入 | **`Carrot.glb`**（Poly by Google，CC-BY 3.0）→ `PlotVisual`：598 tris、2 材质；发芽/成长/成熟/变异预警 4 阶段按逻辑信号缩放 + 换色，成熟株高 0.85m |
| 3 | 豆怪 | ✅ 已接入 | **`CarrotCharacter.glb`**（Polygonal Mind，许可文本待补）→ `MonsterVisual`：3272 tris、1 贴图、无骨骼动画 → 程序化浮动/受击闪红/死亡粒子；三层拆分已迁移（`Monster.tscn`） |
| 4 | VFX | ✅ 已接入 | **Kenney Particle Pack（CC0）`spark_04.png`**（512²）→ `Scenes/VFX/KillBurst.tscn`（28 粒子一次性击杀特效），怪物 died 时生成 |
| 5 | 音效 | ✅ 已接入 | **Kenney Voiceover Pack: Fighter（CC0）`kill_it.ogg`** → 击杀确认音占位；经 `VisualController.event_sfx` → `Sfx.play_by_name()` 接入（headless 静音） |

**额外到货（不属 M2 四件套，M3 用）**：

| 文件 | 映射 | 技术档案 |
|---|---|---|
| `Assault_Rifle.glb`（Zsky，CC-BY 3.0） | M3 霰弹枪 viewmodel 占位 | 968 tris、3 材质、AABB 0.272×1.495×4.627（外层 ×0.195 至 0.9m） |
| `Pitchfork.glb`（Poly by Google，CC-BY 3.0） | M3 锄头（近战工具）viewmodel 占位 | 600 tris、4 材质、AABB 1.021×0.205×6.629（外层 ×0.24 至 1.6m） |

**游戏武器槽位 vs 资产**（MVP 槽位：手枪 / 喷壶 / 锄头 / 霰弹枪）：`Pistol`→手枪（M2 已接入）；
`Pitchfork`→锄头（M3）；`Assault_Rifle`→霰弹枪占位（M3 换正式模型）；`喷壶`模型待 M3 补。

**许可状态**：Kenney 两包 CC0 已确认；Carrot / Pitchfork / Assault_Rifle CC-BY 3.0 已登记；
**Pistol（Free/CC0，用户确认）与 Carrot Character（Polygonal Mind）页面许可文本待补**（已保守署名，补后更新 CREDITS）。
**风格**：拟按路线 B（Low-poly 低模平色）冻结，见 [ART_BIBLE.md](ART_BIBLE.md)（待用户确认）。

> 已到货资产复制到 `Assets/Models|Textures|Audio/...`（本地，不入 git），原始包留在 `Assets/_inbox/`；
> 每件到货用 `tools/probe_glb.gd` 只读探针验收。管线细节见 [ART_PIPELINE.md](ART_PIPELINE.md)。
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

## 6. 到货后我做什么（M2 已完成，M3 流程相同）

- 用 `tools/probe_glb.gd` 对每件资产做 headless 只读验收（可加载性 / 三角面 / 材质 / 贴图 / 动画 / AABB 尺寸）；
- 导入 4 件套 + 1 音效，验证：GLB 导入规范、动画命名（`idle/move/attack/hit/death/grow`）、
  材质/贴图预算、原点/-Z 朝向、许可登记 CREDITS；
- 按 D-008 做「逻辑实例 / Visual 子场景 / 碰撞」三层拆分（`VisualController.gd` 信号桥）；
- 灰盒 vs 美术对比截图（`dev.ps1 shot`），60 FPS 预算检查；
- 输出 `docs/ART_BIBLE.md`（色板 5–7 色、光照方向、材质粗糙度区间）+ `docs/ART_PIPELINE.md`；
- 冻结风格，之后 M3 才批量下载/量产。
## 7. M3 批量资产下载清单（美术方向已冻结：路线 B Low-poly 低模平色）

'> **M3 非资产脚手架已就绪**（2026-12-13）：四工具 ViewModel 框架、BOSS 包装壳、环境美术插槽（`Scenes/World/LevelArtRoot.tscn`，M4 用户布局用）、害虫三层迁移。
>
> **M3 首批到货状态（2026-12-13 晚）**：
> - ✅ **BOSS 霸主植物** = `Pumpkin.glb`（CreativeTrio，Public domain/CC0）→ 已接入 BossVisual（自动归一 2.6m + 贴地 + 材质染色）
> - ✅ **喷壶 viewmodel** = `WaterCan.glb`（Zoe XR，CC-BY 3.0）→ 已加入 `TOOL_MODELS["watering_can"]`
> - ⏸ **环境套件**：用户暂缓（M4 亲手布局前再下载）
> - 下一步 P1：正式霰弹枪/锄头、肉瓜作物、瓜怪、害虫（可随时继续下载）'

> 只下 **P0** 三样即可开始 M3 第一批；每包放 `Assets/_inbox/<pack名>/` + `SOURCE.txt`。
> 所有资产必须：低多边形扁平色、`.glb` 优先、贴图 ≤512（硬上限 1024）、成套同作者、许可 CC0/明确 CC-BY。
> 参考候选：Quaternius（https://quaternius.com）、Kenney 3D kits（https://kenney.nl/assets/category:3D）、Poly Pizza 筛 CC0（https://poly.pizza）。

| 优先级 | 类别 | 需求 | 候选（需逐条核实许可） | 用途 |
|---|---|---|---|---|
| **P0** | BOSS 模型 | 1 个大型低模怪物/巨型蔬菜，静态即可（3–4m 由包装放大） | Quaternius 怪物/巨型包；Poly Pizza 搜 monster/boss 筛 CC0 | M4 两阶段 BOSS（程序化动作 + 预警贴花） |
| **P0** | 环境套件 | 地面/围栏/高台/掩体/商店/回收站/装饰 一套 | Kenney Nature Kit / Survival Kit / Furniture Kit（CC0）；Quaternius 环境包（CC0） | M3 场景美术（碰撞沿用旧尺寸） |
| **P0** | 喷壶 viewmodel | 1 个低模浇水壶/喷壶（第一人称） | Kenney 3D 道具 / Poly Pizza 筛 CC0 | 玩家第 2 工具 viewmodel |
| P1 | 正式霰弹枪 / 锄头 | 替换 Assault_Rifle / Pitchfork 占位（若占位造型可接受可保留） | Kenney Blaster Kit（CC0）；Poly Pizza CC0 | 玩家 3/4 工具 viewmodel |
| P1 | 肉瓜作物模型 | 圆瓜/果实类低模，4 阶段用缩放/换色 | Quaternius 植物/食物包；Kenney Food Kit（CC0） | 第 2 种作物（瓜怪前身） |
| P1 | 瓜怪模型 | 圆胖怪物/角色，与豆怪同风格（同角色换色也可） | Quaternius 怪物包；Poly Pizza 筛 CC0 | 第 2 种怪物 |
| P1 | 害虫模型 | 小虫/甲虫低模（或 M3 用程序化小球 + 贴图，后续再换） | Kenney / Poly Pizza CC0 | 虫害玩法视觉 |
| P2（M5） | UI 套件 + 字体 | Kenney UI Pack（CC0）+ Google Fonts（OFL） | Kenney、Google Fonts | 菜单/HUD/Credits |
| P2（M5） | 正式音效 + 音乐 | 射击/受击/回收/UI/农务 等 ~25 音效 + 循环音乐（CC0） | Kenney Audio（CC0）、Freesound 筛 CC0 | 音频正式接入 + AudioBus |

**M3 实施顺序（建议）**：P0 到货 → 环境套件先替换灰盒（M4 Art Pass 你亲手布局）→ 喷壶/霰弹枪 viewmodel → 肉瓜/瓜怪 → 害虫 → BOSS（M4）。
**注意**：M3 资产量大，按类别一批一批下、一批批验收，不要一次性下载全部；风格不符的宁可换件（D-013）。
