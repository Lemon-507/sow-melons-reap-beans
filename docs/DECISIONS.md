# 决策记录（DECISIONS）

> 记录影响工程结构 / 流程的关键决策。编号唯一；新增追加，不改历史条目（变更另立新条目并注明取代关系）。
> 项目：Sow Melons 作品集垂直切片 · 更新：2026-12-14 · 状态值：已采纳 / 待验证 / 已回退
> 关联：[VS_PLAN.md](VS_PLAN.md) · [TECH_SPEC.md](TECH_SPEC.md)

---

## D-001 工作区目录名用 `sow-melons-reap-beans`

**日期** 2026-12-12 ｜ **状态** 已采纳

新工程**唯一工作区根目录**为 `D:\GameDev\sow-melons-reap-beans`（2026-12-12 用户再次确认）：BOOTSTRAP 示例写的是 `sow-melons-vslice`，那只是建议名，一律以当前工作目录为准；**禁止新建/切换到 `sow-melons-vslice` 或其它目录**，后续新会话、脚本与文档不得再按示例路径操作。已核实 `D:\GameDev\sow-melons-vslice` 不存在，本工程 git 仓库根即当前工作区。影响：文档与脚本中的路径示例统一用工程根 / 当前目录表示，避免硬编码错误目录名。

## D-002 引擎固定 Godot 4.8.stable

**日期** 2026-12-12 ｜ **状态** 已采纳

`tools/engine/` 内放便携版 Godot 4.8.stable（`godot.exe` + `._sc_` + `editor_data/export_templates/4.8.stable/windows_release_x86_64.exe`），本身不入 git；`dev.ps1` 与 `build_exe.ps1` 每次运行先校验版本前缀必须为 `4.8.*`，不匹配时 `dev.ps1` 直接打印 `RESULT: FAIL (engine version mismatch)` 并 exit 1、`build_exe.ps1` 直接 throw。原因：2026-12-12 Steam 自动把 4.7.2 升级到 4.8，旧仓白名单全部失效；固定版本避免工程再次被打断。已实测：2026-12-12 `dev.ps1 check` 启动打印 `Engine version: 4.8.stable.steam.6b1d9928d` 并通过 `4.8.*` 前缀校验。

## D-003 二进制资产不进 git（Git LFS 方案放弃）

**日期** 2026-12-12 ｜ **状态** 已采纳（取代原"Git LFS"方案）

原计划按 `.gitattributes` 用 Git LFS 管理美术 / 音频二进制，并在沙箱内 `git lfs uninstall --local` 移除 hooks、保留 filter 配置；但 2026-12-12 实测 `git add` 一个 LFS 跟踪的 `.wav` 时，git-lfs clean filter 需要 shell 子进程通道，被沙箱拒绝（`sh.exe: couldn't create signal pipe, Win32 error 5`），LFS 在本机不可用。最终采用 BOOTSTRAP §2 的**第二选项**：美术 / 音频等二进制资产**不进 git**，仅保留本地工作区 / 网盘；git 只提交代码、场景、`.tres` 资源数据、文档、工具；`Assets/**` 下的 `*.glb *.gltf *.png *.jpg *.wav *.ogg *.blend` 等由 `.gitignore` 排除；`.gitattributes` 只保留 `* text=auto eol=lf` 与二进制标记，不再写 `filter=lfs`。`Assets/Licenses/CREDITS.md` 与各目录占位 `.gitkeep` 仍进 git；`.gitignore` 以 `Assets/**` 整体排除并放行上述两个例外。理由：沙箱禁止 LFS filter 子进程，且"许可清单 + 下载来源"已足以在需要时重新获取素材。上述 `.gitignore` / `.gitattributes` 修订已随 M1 commit `4790c96` 提交。

## D-004 M1 采用忠实移植，不做逻辑 / 视觉解耦

**日期** 2026-12-12 ｜ **状态** 已采纳

M1 策略为**忠实移植**旧仓 v0.5.0 的逻辑与灰盒几何（Plot / Boss 等程序化几何暂留），本阶段不做逻辑 / 视觉解耦，也不引入 `VisualController`；解耦与视觉桥放到 M2 美术管线 Spike 的四件套验证时再做。理由：灰盒阶段删除程序化几何会破坏可玩性与 10 个测试的回归基准；先让"玩法 + 测试"在新工程站住，再替换表现层，风险最低。

## D-005 旧仓只读，测试文件名保持旧小写

**日期** 2026-12-12 ｜ **状态** 已采纳

旧仓 `D:\GameDev\sow-melons` 为只读参考 / 回归基准，禁止修改或提交；新工程建立独立 git 仓库。命名约定：测试文件名保持旧仓小写（`m1_movement_test`、`m2_growth_test`、…、`m5_run_flow_test` 等 10 个），脚本 / 场景文件名按 BOOTSTRAP §2 改为 PascalCase（`Scripts/…/PascalCase.gd`、`Scenes/…/PascalCase.tscn`）。目的：测试文件与旧仓可逐行对照，迁移时只在 preload 路径上做最小差异。M1 验收（2026-12-12）实测 57/57 个移植文件做"反向路径还原"后与旧仓 v0.5.0 对应文件逐字节一致；其中 `CropGrowth.gd` / `CropData.gd` / `RunState.gd` 的 SHA256 与旧仓完全相同，满足"原样 / 一行不改"要求。

## D-006 编码硬性规则

**日期** 2026-12-12 ｜ **状态** 已采纳

`.ps1` 必须为 **UTF-8 with BOM**（Windows PowerShell 5.1 解析中文必需）；`.gd` / `.tscn` / `.tres` / `.md` / `.cfg` 必须为 **UTF-8 无 BOM**（Godot 场景 / 资源遇 BOM 报 `Parse Error: Expected '['`）。写文件统一用 `[IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding($false)))`，禁止用 PS5.1 的 `Set-Content -Encoding UTF8`（会加 BOM）；写完做字节级校验。工具输出 / 日志统一走 `logs/` 与 `Tests/_tmp/`（均 gitignore）。

## D-007 M1 声音保持旧 Sfx 实现

**日期** 2026-12-12 ｜ **状态** 已采纳

M1 阶段 `Sfx` 保持旧实现：wav 从旧仓迁到 `Assets/Audio/SFX/` 并同步修改路径常量，不引入逻辑变更；AudioBus（Master / Music / SFX / UI）与正式音乐 / 音效推迟到音频正式接入里程碑（M2/M3 起）。理由：M1 目标是玩法与测试全绿，音频总线属于表现层改造，提前接入会扩大回归面。占位 wav 的复现工具 `tools/gen_placeholder_audio.py` 已移植（输出到 `Assets/Audio/SFX/`）；按 D-003 wav 不入 git，干净 clone 可用该脚本一键重新生成。

## D-008 M2 做「逻辑实例 / 视觉 / 碰撞」三层拆分

**日期** 2026-12-13 ｜ **状态** 已采纳（用户确认）

M2 在四件套 Spike 的同时，把可交互/战斗实体拆成三层，服务于后续美术替换与用户亲手设计场景：
1. **逻辑实例层**：实体根节点（`CharacterBody3D`/`Node3D`）+ 逻辑脚本，位置/碰撞/判定以它为准；
2. **Visual 子场景层**：`Visual` 子节点实例化美术场景（模型 + AnimationPlayer + 材质），**不含碰撞**；
   契约：原点在脚底中心、-Z 为正面、根节点 `Node3D`、动画命名固定 `idle/move/attack/hit/death/grow`（阶段动画 `stage_0..n`）、缩放 1；
3. **碰撞层**：`CollisionShape3D` / `AimArea`（layer 4）/ `VFXAnchor` / `AudioAnchor` 独立于 Visual，保持旧仓尺寸与位置。
逻辑脚本只发信号（如 `state_changed/hurt/died/watered/fertilized`），由 `Scripts/view/VisualController.gd` 订阅并驱动视觉/音频；**禁止逻辑脚本直接操作动画节点**。M1 的灰盒程序化几何在 M2 四件套替换后删除。

**脚手架落地（2026-12-13，M2）**：`Scripts/view/VisualController.gd`（按信号元数分发事件 → Visual 的 `on_<event>` 回调 / AnimationPlayer / VFX / Sfx 映射）、`Scripts/view/PlotVisual.gd` + `Scenes/Props/Visual/PlotVisual.tscn`（无碰撞视觉子场景）、`Scenes/Props/Plot.tscn` 改为契约结构、`Plot.gd` 删除全部创建 Mesh/Material/Color 的代码（只保留碰撞层 `AimArea` 创建与信号广播）、新增 `Tests/arch_layers_test` 结构守卫；回归 11/11 PASS（196 断言）。其余实体（BossPlot / Monster / Boss / Pest / CorePickup / 玩家 ViewModel）按 M2/M3 继续迁移，迁移状态表见 `docs/ARCH_LAYERS.md`。

## D-009 主场景布局由用户在 M4 亲手设计（执行 AI 暂不改布局）

**日期** 2026-12-13 ｜ **状态** 已采纳（用户确认）

用户明确：主场景（`Scenes/World/Level01.tscn`）的布局**由用户本人在 M4 Art Pass 阶段亲手设计**；M2/M3 期间执行 AI 不主动改动 Level01 的布局/坐标/几何，只做资产、视觉层与玩法回归验证。M1 灰盒布局冻结为当前回归基准。

约束与协作方式（已向用户解释）：Level01 无逻辑脚本、纯摆放场景；脚本按组查找对象（`player/hud/plots/interactables/shop_panel/result_panel`），地块/掩体/商店/回收站之间无硬引用；唯一硬命名契约是 m1 测试要求 `Player` 为 Level01 根的直接子节点（用户改结构时 AI 负责适配测试）。用户设计完成后，AI 执行 `dev.ps1 check` + 10 测试回归 + 截图 + commit；碰撞高度语义（地面 y=0、围墙 1.5m、高台 1.5m、交互距离）保持不变。

## D-010 素材 intake 流程与验收工具

**日期** 2026-12-13 ｜ **状态** 已采纳

素材由用户浏览器下载到 `Assets/_inbox/<pack名>/`（不入 git，保留 `SOURCE.txt` 来源证据）；`Assets/_inbox/.gdignore`（tracked）让 Godot **不导入原始下载包**。选择采用/试用的资产复制到 `Assets/<类别>/`（按 D-003 仍不入 git），先过 `tools/probe_glb.gd` 只读探针（headless：资源可加载性、节点/网格/三角面/材质/贴图/动画/AABB 尺寸与建议缩放），再在 `Assets/Licenses/CREDITS.md` 逐件登记（文件名/作者/来源URL/许可/用途/下载日期/存放路径）。素材许可只收 CC0 或明确 CC-BY（禁 NC/ND/来源不明/需注册商用）；未登记素材不得进入构建。

## D-011 M2 四件套定义与首批资产映射

**日期** 2026-12-13 ｜ **状态** 已采纳（用户确认部分）

四件套以 BOOTSTRAP §6 M2 为准：① 1 把玩家枪 viewmodel ② 快豆作物 4 阶段 ③ 1 个豆怪 ④ 1 个 VFX；另加 1 个音效（**不是"4 把武器"**）。首批到货资产映射：
- **快豆 4 阶段**：用 `Carrot.glb`（胡萝卜）占位（用户指定）；4 阶段用缩放 + 换色 + 微动实现（BOOTSTRAP §8 风险对策），正式作物模型在 M3 冻结风格后再评估是否替换。
- **M2 玩家枪 viewmodel**：首选 `Pistol.glb`（初始武器手枪，最贴近首屏体验）；`Assault_Rifle.glb` 留作 M3 霰弹枪占位 / M2 备选。
- **`Pitchfork.glb`（草叉）**：映射 M3 锄头（近战工具）viewmodel 占位，不属 M2 四件套。
- 许可：`Assault_Rifle` / `Pitchfork` 为 CC-BY 3.0（已登记、须署名）；`Pistol` / `Carrot` 许可待用户补 `SOURCE.txt` 行确认，确认前不进入构建。
## D-012 M2 四件套落地：资产映射与接入方式

**日期** 2026-12-13 ｜ **状态** 已采纳（风格路线待用户确认冻结）

M2 四件套按以下映射接入（三层拆分，逻辑零改动）：
- **#1 枪 viewmodel**：`Pistol.glb`（Quaternius，Free/CC0）→ `Scenes/Player/ViewModel.tscn`（挂 `Head/Camera3D`，纯视觉；基础晃动 + `PlayerTool.tool_used` 后坐力；只读 `RunState.current_tool_id`，仅手枪显示）。
- **#2 快豆 4 阶段**：`Carrot.glb`（Poly by Google，CC-BY 3.0）→ `PlotVisual`；4 阶段由逻辑信号驱动：发芽 0.30 / 成长 0.40→1.0 / 成熟 1.0 / 变异预警 1.0+抖动+红调；成熟株高 0.85m。
- **#3 豆怪**：`CarrotCharacter.glb`（Polygonal Mind，许可文本待补）→ `MonsterVisual` + `Monster.gd` 迁移为三层契约（逻辑只发 `hurt/died` 信号；视觉做程序化浮动/受击闪红/死亡粒子；无骨骼动画）。
- **#4 VFX**：Kenney Particle Pack（CC0）`spark_04.png` → `Scenes/VFX/KillBurst.tscn`（一次性粒子，怪物死亡时生成，播完自释放）。
- **+1 音效**：Kenney Voiceover Pack: Fighter（CC0）`kill_it.ogg` → 击杀确认音占位，经 `VisualController.event_sfx = {"died": "kill_it"}` → `Sfx.play_by_name()` 接入。
- 许可：Kenney 两包 CC0 已确认；Pistol/Carrot Character 的 Poly Pizza 页面许可文本待补（已按保守署名先登记）。
- 风格：按 `docs/ART_BIBLE.md` 拟选路线 B（Low-poly 低模平色），**待用户确认后冻结**，M3 起不中途换路线。
## D-013 美术风格冻结（路线 B：Low-poly 低模平色）

**日期** 2026-12-13 ｜ **状态** 已采纳（用户确认"美术方向允许冻结"）

M2 结束，**冻结本项目唯一美术方向**：路线 B「Low-poly 低模平色」，细则以 `docs/ART_BIBLE.md` 为准（5–7 色色板、单主光、材质 Roughness 0.4–0.9、贴图 ≤1024²、模型低多边形、动画命名规范）。M3–M6 的资产采购/制作必须匹配该方向，**不中途换风格路线**。变更须用户明确决策并记入本文件。冻结的是视觉方向，不冻结玩法/数值/关卡布局/UI 文案。例外：M2 占位资产（Pistol / Carrot Character）在 M3 可替换为同风格且许可明确的素材。

## D-014 许可文本缺失资产的处理（Pistol / Carrot Character）

**日期** 2026-12-13 ｜ **状态** 已采纳（用户确认官网信息仅此）

`Pistol`（Quaternius）与 `Carrot Character`（Polygonal Mind）的 Poly Pizza 素材页**只提供作者、来源 URL 与免费标识，没有可复制的许可文本行**（`Assets/_inbox/SOURCE.txt` 已留档）。处理：① 保留作者/来源 URL/下载日期作为证据；② 游戏内 Credits、README、发布说明按**最保守的 CC-BY 3.0 方式署名**（若实际为 CC0，多署名不违规）；③ 仅用于本项目，不再分发原始素材文件；④ 风险登记：若发布平台要求更严格许可证明，M6 前替换为许可文本明确的同类 CC0 资产（占位替换不影响逻辑/工程）。不再要求用户补文本。
**后续更新（2026-12-13 晚）**：用户更新 `Assets/_inbox/SOURCE.txt`，其中明确 **Pistol（Quaternius）/ Carrot Character（Polygonal Mind）/ Pumpkin（CreativeTrio）** 属于素材站 **Public domain（CC0）** 区段，另新增 **Water Can（Zoe XR，CC-BY 3.0）**。故 D-014 的"许可文本缺失"风险已解除：现工程内全部第三方素材均为 CC0/Public domain 或明确 CC-BY 3.0；CREDITS 保留作者/来源署名作为礼节（多署名不违规），后续新资产按同一规则登记。
## D-015 玩法设计改版（用户授权，2026-12-13）

**日期** 2026-12-13 ｜ **状态** 已采纳（用户明确要求；**取代** BOOTSTRAP/MVP_SPEC 中对应"玩法零改动"条目）

用户授权的设计改版，后续关卡/经济/武器均以此为准：
1. **删除霰弹枪**；**删除肉瓜作物与瓜怪**（工程内仅快豆一种作物、豆怪一种变异怪）。
2. **武器升级链：草叉 → 手枪 → 步枪**。
   - 初始携带 **草叉**（近战可攻击：15 伤害 / 2.2m / 0.6s 冷却）+ 喷壶；
   - **手枪**：商店 150 金购买（参数沿用旧：10 伤害 / 12 发 / 换弹 1.2s）；
   - **步枪**：商店 300 金购买，且**必须持有 1 个豆怪核心**，**购买时消耗 1 个核心**（参数：25 伤害 / 8 发 / 换弹 1.6s / 单发）。
3. **初始金币 0**（原 150 金取消）；**地上随机刷新小蘑菇**，靠近自动采集进背包，回收站出售**每朵 20 金**（刷新器 8s 一次、场上上限 6、开局保底 3 朵）。
4. **快捷栏：1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪**；商店不再出售霰弹枪/肉瓜种子。
5. 影响：`RunState`（初始状态/商店/蘑菇/重置）、`PlayerTool`（步枪 + 草叉近战，删除霰弹枪）、`RecycleStation`（卖蘑菇）、`HUD`（显示蘑菇）、新增 `Mushroom` + `MushroomSpawner`、ViewModel 映射改名（pitchfork/rifle）、10 个测试按新规则更新。旧仓 v0.5.0 作为历史参考不再逐值对齐。

## D-016 dev.ps1 `import` 子命令修复（PowerShell 变量名冲突）

**日期** 2026-12-13 ｜ **状态** 已采纳

现象：`tools/dev.ps1 import` 在导入完成后报 `Cannot convert value "PSCustomObject" to type "SwitchParameter"`（`check` 子命令正常）。根因定位为 `import` 分支在脚本作用域把导入结果赋给 `$result`，与当前 PowerShell 环境（用户 profile）中的同名变量类型约束冲突；改为局部变量名 `$importRun` 后恢复正常（`check`/`import` 均 PASS）。后续脚本避免在脚本作用域使用 `$result` 等通用变量名。
## D-017 武器参数调整（草叉/手枪/步枪）

**日期** 2026-12-13 ｜ **状态** 已采纳（用户确认）

在 D-015 武器链基础上调整手感参数（实现于 `PlayerTool.WEAPONS` / `MELEE_*`）：
- **草叉**：伤害 15 → **10**（范围 2.2m / 冷却 0.6s 不变）。
- **手枪**：伤害 10 → **15**；弹夹 12 → **6 发**；**只能点按开火**（`auto=false`，按住左键不会连发）。
- **步枪**：弹夹 8 → **30 发**；伤害 25 → **15**；开火间隔 0.45s → **0.2s**；**可长按连发**（`auto=true`，物理帧检测按住左键并按冷却连射）。
实现：`PlayerTool._auto_fire_if_held()` 仅在鼠标捕获、当前武器 `auto=true` 时于物理帧触发开火；
手枪仍走按下的输入事件单发。测试在 `m3_combat_test` 锁定上述数值与 auto 标记。

## D-018 蘑菇刷新避障与 E 键采集（用户确认）

**日期** 2026-12-14 ｜ **状态** 已采纳（用户明确要求；**仅取代** D-015 第 3 条中“靠近自动采集”的采集方式，刷新节奏/上限/开局数量/回收价均不变）

用户试玩反馈：蘑菇刷新时可能刷入场景障碍内部，且无法捡起。按用户要求修改：
1. **刷新避障**（`Scripts/systems/MushroomSpawner.gd`）：每个候选生成点做物理形状探测——以生成点上方 `clearance_radius=0.45m` 处为球心、半径 0.45m 的球（球底 y≈0.05，不误判地面）与 **layer 1 的物理障碍**（`Level01/Geometry` 的围墙/掩体/高台/台阶；M4 用户布局同样受保护）重叠即拒绝并重试，最多 `max_attempts=40` 次，全部失败则本次不刷；生成点还需与地块/商店/回收站/其他蘑菇保持 `avoid_radius=2.0m`、与玩家保持 `player_avoid_radius=2.5m` 水平间距；开局 3 朵延迟 2 个物理帧生成（确保静态碰撞体已进入物理空间）。**刷新间隔 8s、场上上限 6、开局 3 朵、回收价 20 金/朵均保持不变**。
2. **E 键采集**（`Scripts/world/Mushroom.gd` + `Scenes/Props/Mushroom.tscn`）：蘑菇改为继承 `Interactable`（逻辑根仍为 `Area3D`、碰撞层 2、`mushrooms` 组，加入 `interactables` 组），靠近 ≤2.0m 时 HUD 显示“按 E 采集蘑菇（回收站每朵 20 金）”，按 E 拾取 +1 进背包并移除实体（`interaction_range=2.0`）；**不再靠近自动拾取**。`InteractionComponent` 增加失效引用清理，交互对象自我释放后不残留报错。
3. 测试与回归：`Tests/m3_economy_test.gd` 新增 27 条断言（E 拾取 +1 / 距离外按 E 无效 / 靠近不自动拾取 / 障碍中心必被拒（15 个障碍点）/ 批量生成逐朵不在障碍 AABB 内、不越界、不贴地块/玩家/彼此 / 玩家位置不可生成）；`Tests/arch_layers_test.gd` 新增 3 条（继承 Interactable、interactables 组、提示含“按 E”）。全量 **11/11 PASS、304 条断言、0 FAIL**（`m3_economy_test` 83 条、`arch_layers_test` 61 条）。截图证据：`docs/images/m3_mushroom_prompt.png`（提示）、`m3_mushroom_pickup.png`（采集 toast）、`m3_mushroom_spawn_avoid.png`（俯视 15 朵均在空地上）。

## D-019 南瓜 / 套种 / 强化萝卜怪 / 强化核心（用户拍板定稿）

**日期** 2026-12-14 ｜ **状态** 已采纳（用户明确拍板，权威口径）

**取代/修改关系**：本决策**修改 D-015** 的以下条目——作物与怪物命名（快豆/豆怪 → 胡萝卜/萝卜怪；霸主植物 → 霸主南瓜）、作物数值（胡萝卜 10s 成熟；新增南瓜 15s 成熟）、种植/收获规则（新增南瓜与套种混种体）、商店条目与描述（胡萝卜/南瓜种子、肥料价格 10 金、D-017 旧文案修正）、肥料数值（10 金 / +15 品质）与品质公式（施肥每次 +15，上限 +30）、核心类别（普通核心 / 强化核心）与 BOSS 仪式投喂物（强化核心）。**D-017 武器数值不变**（草叉 10 / 手枪 15+6 发点按 / 步枪 15+30 发 0.2s 长按）；**D-018 蘑菇规则不变**（20 金/朵、E 键采集、刷新避障）；D-009（布局由用户设计）、D-013（风格冻结）不变。游戏标题 "Sow Melons, Reap Beans!" 保留（“种瓜得豆”荒诞感）；project.godot / export_presets / 构建 exe 名 / 仓库目录名一律不改。

1. **新增作物「南瓜」**（`Resources/Crops/pumpkin.tres`）：id=pumpkin、名称「南瓜」、种子 30 金、grow_time=15.0（5s 发芽 + 10s 成长）、water_required=1、fertilize_max=2、虫害 0.4（0–1）、成熟后**永不变异**（can_mutate=false、harvest_uses_quality=true）；按 E 收获按品质倍率结算（基础 60 金：care 40–100 → 65–90 金；care 80→82、care 100→90）。成熟后不能套种；`early_harvest_price=60` 作为品质收获基础价。
2. **胡萝卜**（`Resources/Crops/carrot.tres`，由 bean.tres 改名）：id=carrot、名称「胡萝卜」、种子 20 金、grow_time=10.0（5s+5s）、早收固定 45 金（不随品质）、monster_kind=carrot_monster、monster_hp=30、base_recycle_price=100；成熟窗口 5s、异变预警 5s，预警期仍可按 E 早收 45。
3. **套种**（仅南瓜未成熟即发芽/成长中，且选中胡萝卜）：E 消耗 1 个胡萝卜种子 → 混种体；沿用南瓜进度与已有照料（不重置水/肥/虫/品质），**等效一株**：单进度、单份水/肥/虫/品质；套种后胡萝卜不再单独计时。混种体到达成熟点（南瓜种下起 15s，缺水则成长段 ×1.5）**跳过成熟期**直接进入 5s 异变预警（15–20s，E 无效/不可采收）→ 20s 生成**强化萝卜怪**；出现时两株一起消失；击杀后地块清空并掉落**强化核心**。套种时机不影响总时长（0s 立即套种与 8s 套种都 15s 预警 / 20s 强化怪）。禁止：南瓜叠南瓜、胡萝卜地补南瓜或叠胡萝卜、混种体再种第三株、南瓜成熟后套种——各有明确提示且不消耗种子。
4. **强化萝卜怪**（kind=carrot_monster_elite）：HP 200 / 伤害 20 / 移速 2.6 / 攻击距离 1.5 / 冷却 1.0s / 击退 0；外观复用 CarrotCharacter，放大 1.25× + 橙红染色 + 更久受击闪红（`MonsterVisual` 只读 kind）。普通萝卜怪（kind=carrot_monster）：HP 30 / 伤害 8 / 移速 3.5 / 距离 1.5 / 冷却 1.0s / 击退 0；删除已废弃的 melon_monster。
5. **核心拆分**：普通核心（base 100，实得 108–150）继续由萝卜怪掉落，用于步枪门槛（购买消耗 1 个）与回收站出售；强化核心（base 300，实得 324–450）由强化萝卜怪掉落，用于**霸主南瓜破土仪式第 3 步「投喂」消耗 1 个**与回收站出售。`RunState` 新增 elite_core_values / add_elite_core / elite_core_count / elite_core_total_gold / consume_elite_core / recycle_elite_cores；HUD 同时显示两类核心数量；拾取物按 kind 区分外观（青=普通，橙金=强化）与 toast；回收站一次结算普通核心 + 强化核心 + 蘑菇。**步枪 = 300 金 + 1 个普通核心，强化核心不能买步枪；仪式只认强化核心，普通核心不能顶替。**
6. **品质与肥料**：care = clamp(40 + 水达标且未缺水 20 + min(施肥次数×15, 30) + 无虫害 20, 0, 100)；品质倍率统一实现 `CropGrowth.quality_multiplier(care) = 0.8 + clamp(care,0,100)/100×0.7`（`RunState.core_value` 与南瓜收获价共用）。肥料 15→**10 金**、每次 +10→**+15 品质**（上限仍 2 次）。数值备注：按 10 金 / +15 品质与南瓜基础 60，单份肥料对南瓜的边际收入约 +6.3 金（成本 10 金），机制上有收益但当前数值略亏——列为**待试玩调参项**（未来若要净赚可改 5 金或 +25 品质，需用户确认，本次不擅自改）。
7. **命名**：快豆/快豆种子 → 胡萝卜/胡萝卜种子（bean→carrot，资源/种子 key/商店 key/CropData id/monster_kind 全统一）；豆怪 → 萝卜怪；霸主植物/BOSS → **霸主南瓜**（模型仍为 `Assets/Models/Boss/Pumpkin/Pumpkin.glb`；霸主种子名称保留；HUD/BossPlot/提示与 toast 同步）；普通核心/强化核心。历史审计 `docs/audits/*.md` 与 DECISIONS 旧条目原文不动。
8. **普通南瓜视觉**：用户下载的 `Pumpkin by Quaternius`（https://poly.pizza/m/bvLvqnU1jX，Public domain/CC0，644 tris、2 材质、无贴图/动画）已到货并接入 `Assets/Models/Crops/Pumpkin/Pumpkin.glb`；`PlotVisual` 以运行时 load + 存在性检查加载（普通南瓜 → BOSS 南瓜 → 程序化占位球回退），归一到成熟高 0.9m；胡萝卜根 0.85m；混种时两株同时显示（同一进度缩放）并在预警期一起抖动泛红、收获/异变/击杀一起隐藏。与霸主南瓜（2.6m、CreativeTrio 模型）外观可区分。
9. **商店**（描述与真实数值一致；面板加宽到 1040、按钮字号 15 防溢出）：胡萝卜种子 20、南瓜种子 30、霸主种子 250（破土仪式还需 1 个强化核心）、手枪 150（15 伤害/6 发/只能点按/换弹 1.2s）、步枪 300（15 伤害/30 发/可长按连发/换弹 1.6s；需 1 个普通核心，购买消耗）、肥料 10（+15 品质，每株最多 2 次）、医疗包 30（立即回 50 HP）。蘑菇 20 金/朵、初始 0 金、初始草叉+喷壶、快捷栏 1–4 不变；Q 在胡萝卜/南瓜间循环（boss 种子不参与）。
10. **交互/提示**：南瓜未成熟时提示套种；套种/混种提示写清“混种不可收获，成熟将直接异变为强化萝卜怪”；混种体发芽/成长/预警按 E 提示“混种中，无法采收/再种”；瞄准信息显示混种/双作物、水肥虫、百分比与“不可采收/可收获（品质…）”；霸主南瓜仪式第 3 步与错误文案统一写“强化核心”，缺少时提示“需要 1 个强化核心（套种南瓜+胡萝卜，击败强化萝卜怪掉落）”。不做新手教程 / HUD 目标引导（用户另做）。
11. **实现落点**：`CropData.gd` 新增 can_mutate / harvest_uses_quality / co_plant_partner_id / co_plant_monster_kind / co_plant_monster_hp / co_plant_base_recycle_price；`CropGrowth.gd` 新增 co_planted / co_partner / can_co_plant() / co_plant() / can_harvest() / get_harvest_price() / get_monster_kind() / get_monster_hp() / get_base_recycle_price() / quality_multiplier()；`Plot.gd` 承担混种/强化怪/核心类型（get_visual_state 增加 crop_id/mixed）；`BossPlot.gd` 投喂强化核心；`Monster.gd` STATS 改名；`Boss.gd` 二阶段召唤 carrot_monster 并改文案；`CorePickup.gd` kind 与外观；`RecycleStation.gd` 三类结算；`DevTools.gd` 新增 `--give-seeds=<id>:<n>,...`、`--elite-cores=<n>`（仅测试/截图；`--ritual` 自动补 1 个强化核心）。「霸主南瓜」为 BOSS 正名，内部节点/组名（boss/Boss.tscn）保持兼容不改。
12. **测试与验收**：现有 11 个测试全部适配；新增 `Tests/m3_coplant_test.gd`（第 12 个测试，219 断言）覆盖胡萝卜/南瓜时间线、品质收获、套种拒绝与全流程、强化怪数值与掉落、核心分离与用途、共享照料、预警不可采收、套种时机、提示/商店/回收站/HUD 关键词、重置。全量 **12/12 PASS、671 断言、0 FAIL**（`check` 0 errors）。截图证据：`docs/images/m3_d019_pumpkin_mature.png`、`m3_d019_coplant_warning.png`、`m3_d019_monsters.png`、`m3_d019_elite_monster.png`、`m3_d019_cores.png`、`m3_d019_shop.png`。
13. **待办/备注**：新手教程另议；环境套件仍暂缓；M4 布局仍由用户亲手设计；普通南瓜模型已到货（如后续换更合适模型，只需替换 `Assets/Models/Crops/Pumpkin/` + CREDITS 行）；肥料数值为待试玩调参项。

## D-020 模型朝向修正：手枪 / 霸主南瓜 / 萝卜怪（面向玩家）

**日期** 2026-12-14 ｜ **状态** 已采纳（用户试玩反馈；**原记为 D-019**，因 D-019 编号让位给用户随后拍板的南瓜/套种设计，特此重编号，内容不变；历史提交 `602c2f8`/`b8783ac` 的提交信息仍写 D-019）

用户反馈：手枪模型仍然是反的；BOSS 朝向反了（南瓜表情应对准玩家）；豆怪（D-019 后正名「萝卜怪」）模型侧着（应朝向玩家）。用 4 向 yaw 探针（同一模型 yaw 0/90/180/270 四份、相机在 +Z 朝 −Z）实测各模型局部正面：
- `Pistol.glb` 枪口在局部 **+X**（旧记录误记为 −X）；`ViewModel` 原 `yaw=-90` 使枪口指向 +Z（朝向玩家）→ 改为 **+90**，枪口指向 −Z。
- `Pumpkin.glb` 脸在局部 **+Z**；`Boss.gd` 令逻辑根 −Z 朝向玩家，`BossVisual` 原 `model_yaw_degrees=0` 使脸背对玩家 → 改为 **180**。
- `CarrotCharacter.glb` 脸在局部 **+X**；`Monster.gd` 令逻辑根 −Z 朝向玩家，原包装层无旋转使脸侧向 → `MonsterVisual` 在 `Model` 包装层加 **+90°**（常量 `MODEL_YAW_DEGREES`）。

实现仅在视觉包装层（ViewModel 配置 / BossVisual 导出 / MonsterVisual 包装层），**不改模型文件、不改逻辑/判定/碰撞**。守卫：`arch_layers_test` 保留 3 条朝向断言（`ViewModel` 手枪 yaw=+90、`MonsterVisual` Model yaw=+90、`BossVisual.model_yaw_degrees=180`；D-019 后标签同步为 D-020）；D-019 后全量 **12/12 PASS、671 条断言、0 FAIL**（`arch_layers_test` 71 条）。截图证据：`docs/images/m3_viewmodel_pistol.png`（更新：枪口朝前）、`m3_monster_facing.png`（萝卜怪正脸朝玩家）、`m3_boss_facing.png`（霸主南瓜表情对准玩家）。

## D-021 新手教程（坠毁飞船 + NPC「阿豆」）与阿豆接管回收站（E 对话 / F 交付）

**日期** 2026-12-14 ｜ **状态** 已采纳（用户明确拍板）

**编号说明**：本仓库当前编号为 植物改版 = **D-019**、模型朝向 = **D-020**（D-020 已注明原 D-019 重编号原因；与任务提示词写作时预期的“D-019 朝向 / D-020 植物”相反，以仓库文档为准）。本任务使用下一个空号 **D-021**；旧条目原文不改。**不改变** D-019（植物逻辑/数值）、D-020（朝向）、D-017（武器数值）；**取代/修改** D-015 与 D-018 中“回收站”相关的交互方式与文案（回收站由阿豆接管；蘑菇采集方式/刷新/价格规则仍按 D-018，仅 prompt/toast 改“交给阿豆”）。

1. **故事与设定**：玩家与阿豆是货船「瓜豆号」的宇航员/船员；跃迁时霸主南瓜把船拽下来并吞了跃迁核心；目标 = 种地打怪攒装备 → 引出并击败霸主南瓜 → 取回跃迁核心回家。名称常量 `TutorialDialogue.GUIDE_NAME = "阿豆"`、`SHIP_NAME = "瓜豆号"`（便于以后改名）。语气荒诞轻松；标题 / project.godot / exe / 目录名不改。
2. **新手教程**：
   - 数据模块 `Scripts/systems/TutorialDialogue.gd`（`class_name TutorialDialogue`，const 文案 + 纯函数；文案为**草案**，用户之后可逐句修改；价格/时间/数值从 `RunState.SHOP_ITEMS`、`CropData`、`CropGrowth`、`PlayerTool.WEAPONS`、`Monster.STATS`、`Boss` 常量动态读取，模板占位符 `{name}` 由 `get_vars()` 填充）。改文案只需改该文件。
   - 结构：开场 3 页 → 菜单（7 项，数字键/鼠标可选）：① 怎么操作 ② 怎么种地 ③ 套种 ④ 核心、钱和武器 ⑤ 霸主南瓜 ⑥ 现在该做什么（动态） ⑦ 再见；每主题 1–3 页；E/空格/回车/左键继续；Backspace 返回菜单；ESC 关闭；开场可按 ESC 跳过。菜单顶部始终显示“阿豆的建议”（动态）。
   - 动态建议 `next_step_text()`：按 RunState 推导一句，覆盖 无种子（采蘑菇→F 交阿豆→商店买种 / 有钱直接买种 / 已有蘑菇先 F）、有种子未买手枪（种地浇水攒 150 / 钱够买手枪）、已手枪无普通核心（种胡萝卜别早收→变异打萝卜怪）、有普通核心未买步枪（留住核心别 F 卖 + 攒 300 / 钱够买步枪）、无强化核心（套种→强化萝卜怪）、有强化核心无霸主种子（攒 250 / 钱够买种子；强化核心别卖）、有霸主种子（Boss 地仪式）、全部就绪（Boss 地仪式）；另覆盖“已有步枪但无普通核心则跳过普通核心分支”“有霸主种子但无强化核心仍先提示拿强化核心”等组合边界。
   - `DialoguePanel`（`Scripts/ui/DialoguePanel.gd` + `Scenes/UI/DialoguePanel.tscn`，CanvasLayer layer 25，加入 "dialogue_panel" 组，process_mode=ALWAYS）：`open()` → 显示、`get_tree().paused=true`、鼠标可见；`close()` → 恢复暂停、鼠标捕获、隐藏；**首帧输入保护**（打开对话的那次 E 不会被当成下一页）；ESC 关闭并 `set_input_as_handled`；与商店面板互斥（对话打开会先关闭商店）；结算/失败面板打开时拒绝打开；数字键 1–7 选题、菜单按钮可点击、Backspace 回菜单、E/空格/回车/左键继续；对话期间计时与所有可暂停节点停止（HUD `run_time` 测试实测不变）。
   - 自动开场：`RunState.guide_met`（**`reset_run()` 不重置**；只有全新启动为 false；新启动再弹，死亡/通关按 R 重开后不弹）；GuideNPC 在 `_ready` 后延迟 0.75s，若 `not guide_met` 且存在 DialoguePanel → `open(true)` 并置 `guide_met=true`；ESC 立即跳过也算已看过；已 met 不弹；结算面板打开/暂停中不抢焦点；只在 Level01 首次加载弹。
   - 头顶「!」：GuideNPC 的 Label3D `Marker`（无外部素材），`guide_met=false` 时显示；首次打开对话（连接面板 `opened` 信号 / `interact` 返回后立即刷新）即隐藏——暂停期间也隐藏，不依赖 `_process`。
   - 自动化保护：headless（`dev.ps1 check`、测试）默认跳过自动开场（测试用 `allow_headless_auto_open` 显式允许）；`--shot` 截图默认跳过（`DevTools.is_tutorial_suppressed()`）；新增 `--tutorial`（dev.ps1 用 `-Tutorial`）强制弹出来拍教程截图；此时开场延迟归 0；DevTools 保持 process_mode=ALWAYS 以便暂停时继续截图/退出；所有旧截图命令仍可用。
3. **NPC 阿豆与回收站替换（关键）**：
   - `Scripts/world/GuideNPC.gd` + `Scenes/Props/GuideNPC.tscn`：extends Interactable，加入 "interactables" 组；`interaction_range = 2.8m`；提示「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」；E = 对话（首次 `open(true)` 开场，之后 `open(false)` 主题菜单）；F = `secondary_interact()` → `deliver()`：调用 `RunState.deliver_cores_and_mushrooms()` 一次结算普通核心 + 强化核心 + 蘑菇；成功 toast 与旧回收站一致「交付 普通核心 N + 强化核心 M + 蘑菇 K：+X 金（当前金币 Y）」；无货 toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」；成功播放 `Sfx.play_recycle()`；找不到 DialoguePanel 时 toast 提示。
   - `RunState` 保留 `recycle_cores()` / `recycle_elite_cores()` / `sell_mushrooms()`；新增 `deliver_cores_and_mushrooms()` 封装（返回各计数 / gold / gold_after）；新增 `MEDKIT_HEAL = 50`（buy_item 与教程共用）；新增 `guide_met`。
   - `InteractionComponent` 新增 `try_secondary_interact() -> bool`：刷新最新最近目标，若该对象实现 `secondary_interact` 则调用并返回其结果，否则 false；`try_interact()` 同样刷新目标，并在 `get_tree().paused` 时屏蔽（对话/商店期间 E 不生效）。
   - `PlayerTool` 的 F：`_unhandled_input` 与 `debug_fertilize()` 统一走 `_handle_fertilize_key()` —— 先调用玩家 Interaction 的 `try_secondary_interact()`，返回 true 就结束，否则走原 `_fertilize()`（靠近作物 2m 内施肥）。站阿豆旁按 F 只交付、不施肥、不弹“靠近作物才能施肥”；站地块旁按 F 仍施肥；同一次 F 不会既交付又施肥。为将来其它“次级交互”保留通用接口。
   - 移除回收站：删除 `Scenes/World/Level01.tscn` 的 `RecycleStation` 实例与 ext_resource；删除 `Scenes/Props/RecycleStation.tscn`、`Scripts/world/RecycleStation.gd`（含 .uid）。`ShopTerminal` 保留；`RunState` 分项 API 保留。`Mushroom.gd` 的 prompt/toast 改为“交给阿豆”（仍含“按 E”；D-018 蘑菇刷新/避障/E 采集规则不变）。
   - Level01 仅做：删 RecycleStation；加 CrashedShip、GuideNPC、DialoguePanel 与默认位置。其余物体/坐标/碰撞/地块未动；Player 仍为根的直接子节点。
4. **场景、视觉与资产（默认摆位；用户 M4 再调）**：
   - 新增资产（Quaternius，Public domain/CC0，CREDITS 礼节署名）：Astronaut → `Assets/Models/Characters/Astronaut/Astronaut.glb`（7938 tris、2 网格、1 材质 Atlas + 1 贴图、18 动画 `CharacterArmature|...`；探针 AABB 高约 3.24m、内部 ×100）；Spaceship → `Assets/Models/Props/Spaceship/Spaceship.glb`（2814 tris、1 网格、1 材质 + 1 贴图、0 动画；AABB 11.14×2.53×8.66m、内部 ×100）。均运行时 `load` + `ResourceLoader.exists` 检查 + 灰盒占位回退，不写死进 `.tscn` ext_resource。
   - `GuideNPCVisual`（`Scenes/Props/Visual/GuideNPCVisual.tscn` + `Scripts/view/GuideNPCVisual.gd`）：加载 Astronaut，归一到 1.85m、脚底贴地、水平居中；默认静态 Idle 站姿（`AnimationPlayer` 播 `CharacterArmature|Idle` → seek 0.1s → pause；保留 AP 供以后接 Idle 循环/靠近 Wave）；模型局部正面 = +Z（D-021 四向 yaw 探针），`MODEL_YAW_DEGREES = 180` 转到 Visual 的 -Z；视觉朝向出生点 `face_target = (0,0,13)`（`atan2(-dx,-dz)`）；隐藏随包 `Pistol` 网格（阿豆不拿枪）。截图确认站姿自然、不穿地不悬浮。
   - `CrashedShip`（`Scenes/Props/CrashedShip.tscn`，**无逻辑脚本** + `Scripts/view/CrashedShipVisual.gd`）：运行时加载 Spaceship，归一到 4.6m 长、半埋 0.22m、yaw 160° + tilt (-6°, 0, 9°) 做坠毁感；忽略/冻结自带动画；碰撞由根下 `Collision`（StaticBody3D layer 1，Box 4.4×1.35×2.9）单独提供，不进 Visual（D-008）；未加外部粒子（可选尘埃）。
   - GuideNPC 场景结构（D-008）：逻辑根 Node3D（Interactable）+ Visual（Astronaut + AnimationPlayer）+ Collision（StaticBody3D layer 1，Capsule r0.38 h1.9）+ VFXAnchor/AudioAnchor + VisualController；`Marker`（Label3D「!」）挂逻辑根下；逻辑不操作 Visual 内部动画节点。CrashedShip 为纯视觉+碰撞、不进 arch 实体表；GuideNPC 已加入 `arch_layers_test`（89 断言）。
   - 默认摆位：GuideNPC (-1.8, 0, 11.9)（原回收站 (-2,12) 一带、出生点 (0,13) 旁；面向出生点；与商店 (2,12) 距约 3.8m；出生点处最近可交互为阿豆）；CrashedShip (-5.8, 0, 13)（NPC 左后方、不挡出生点→商店/地块路线；碰撞与掩体 CoverG 不重叠）；DialoguePanel 在 Level01 根 UI 段。用户 M4 可重摆。
5. **测试与验收**：新增 `Tests/m5_tutorial_test.gd/.tscn`（第 13 个测试，**420 断言**）：数据/关键词/动态数值、next_step 全部分支与边界、DevTools 抑制/强制逻辑、回收站移除与 Level01 范围、D-018 蘑菇提示、交付 API、DialoguePanel 开场/菜单/翻页/输入（含首帧保护/ESC/暂停计时）、商店/结算互斥、GuideNPC 交互与交付/无货、自动开场（headless 默认跳过/not met 自动开/met 不弹/结算面板阻止）、次级交互目标判断、F 优先级（NPC 只交付不施肥；地块 F 施肥；不双触发）、对话中 E 被屏蔽。现有测试适配：`m3_coplant_test` 回收站块改为阿豆 `secondary_interact` 交付（220 断言）、`arch_layers_test` 新增 GuideNPC 契约（89 断言）；其余不变。全量 **13/13 PASS、1110 断言、0 FAIL**（`check` PASS、0 errors）；真实窗口运行（无参数）验证首次自动开场（日志 `[guide_npc] 首次自动开场…`）；`-Tutorial` 自动开场截图验证。截图证据：`docs/images/m3_d021_opening.png`（自动开场）、`m3_d021_menu.png`（主题菜单 + 动态建议）、`m3_d021_topic_coplant.png`（主题页）、`m3_d021_next_step.png`（动态“现在该做什么”）、`m3_d021_npc_ship.png`（阿豆 + 飞船 +「!」+ 提示）、`m3_d021_deliver.png`（F 交付 toast）。
6. **不做 / 待办**：不做 MainMenu/PauseMenu/HUD 目标线/教程任务系统；NPC 动画仅预留（默认静态 Idle，Idle 循环/靠近 Wave 待用户决定）；对话文案为草案，用户之后逐句改（只改 `TutorialDialogue.gd` 即可，名称改 `GUIDE_NAME`/`SHIP_NAME`）；M4 摆位由用户；环境套件仍暂缓；D-019 肥料待调参项不变。

## D-022 物品栏与选择性交付（修改 D-021 的“F 一键交付”）

**日期** 2026-12-14 ｜ **状态** 已采纳（用户明确拍板，补充决策）

**取代/修改关系**：本决策修改/取代 **D-021** 中“F 一键交付（卖光全部核心 + 蘑菇）”的交互及对应教程文案/测试（`GuideNPC.secondary_interact` 调用路径、`TutorialDialogue` 的 F/交付相关文案、`m5_tutorial_test` 的 F/交付断言、`m3_coplant_test` 的交付块）。**D-021 其余内容（新手教程/自动开场/阿豆 E 对话/「!」/回收站移除/GUIDE_NAME 等）全部有效；不改 D-021 原文**。**D-019（植物逻辑/数值）、D-020（朝向）、D-017（武器数值）不变**；数值/价格/公式/植物/武器/蘑菇逻辑均未改（仅“核心消耗优先级”按用户 Q7 改为最低价值；商店/交付入口按 D-022）。历史 DECISIONS 旧条目与 docs/audits 不改。

用户拍板（Q1–Q10）：Q1 方案 B（物品栏 + 交付模式）；Q2 物品栏键 = Tab；Q3 Tab 随时查看 + 阿豆旁 F 打开交付 + 对话菜单加「交付物品」；Q4 核心逐条勾选并显示每个价值；Q5 蘑菇一行整组全卖/不卖；Q6 自动保留按钮以后再加（本次不做）；Q7 门槛消耗优先最低价值核心；Q8 可卖 = 普通核心 + 强化核心 + 蘑菇（种子/肥料/霸主种子不回收）；Q9 交付面板默认全不勾选；Q10 与教程同批完成（本增量）。

1. **RunState（保留全部旧字段与旧 API）**：
   - 新增 `deliver_selected(normal_indices: Array, elite_indices: Array, sell_mushrooms: bool) -> Dictionary`：只卖指定**原数组索引**的普通/强化核心 +（可选）全部蘑菇；越界/负数/重复/非数字索引安全忽略（重复只计一次）；只删除选中项（重建保留其余相对顺序）；按价值 `add_gold` 一次结算；空选择返回 0 不报错；返回 `{normal_count, normal_gold, elite_count, elite_gold, mushroom_count, mushroom_gold, gold, gold_after}`。**原索引语义**（不是按“最低价值”出售；最低价值只用于门槛消耗）。
   - `consume_core()` / `consume_elite_core()` 改为移除**价值最低**的核心（同值任取；保留其余顺序）；`buy_item("rifle")`（300 金 + 普通核心）与 BossPlot 仪式（1 强化核心）其余不变。
   - 旧 API `recycle_cores()` / `recycle_elite_cores()` / `sell_mushrooms()` 保留原行为；`deliver_cores_and_mushrooms()` 保留并委托 `deliver_selected`（全选 + 卖全部蘑菇）；**F 不再直接调用它**。
2. **物品栏面板（新增 `Scripts/ui/InventoryPanel.gd` + `Scenes/UI/InventoryPanel.tscn`）**：CanvasLayer（layer 28）、group `inventory_panel`、`PROCESS_MODE_ALWAYS`、Level01 根实例化、默认隐藏；查看/交付共用一套行控件；公共 API：`open_view()` / `open_deliver()` / `close()`（= `cancel()`）/ `confirm()`，以及 `get_mode()`、`get_row_count()`、`get_row_info(pos)`、`get_selection()`、`get_selected_count()`、`get_total_gold()`、`get_list_text()`、`set_row_selected(pos, checked)`、`select_all()`、`clear_selection()`；`last_mouse_mode` 供 headless 断言。
   - **入口**：Tab（`project.godot` 新增 InputMap 动作 `inventory`，physical_keycode KEY_TAB=4194306；不改其它键位）打开查看；阿豆旁 F / 对话菜单「交付物品」打开交付模式；**首帧输入保护**（开面板当帧不误关/不误确认）；输入同时挂 `_input`（先拿 Tab，避免 UI 焦点机制吞掉）与 `_unhandled_input`（测试直接调用兼容）；关闭后 `paused=false`、`mouse_mode=CAPTURED`。
   - **查看模式**：暂停 + 鼠标可见；只读显示金币（GoldLabel）；种子（胡萝卜/南瓜/霸主种子数量）；肥料数量；普通核心逐条（`普通核心 #i · 价值 X 金`）；强化核心逐条；蘑菇数量（每朵/总计）；装备（草叉/喷壶/手枪/步枪：已拥有/当前/未拥有）；核心用途提示（普通核心：步枪门槛需 1 个（购买消耗）/ 可交给阿豆出售；强化核心：霸主南瓜仪式需 1 个 / 可交给阿豆出售）；可卖范围提示（种子/肥料/霸主种子不回收）；空状态显示 0/无。**无出售/使用/丢弃按钮**（仅「关闭」）；Tab / ESC / 关闭按钮退出；内容超出时 ScrollContainer 滚动（限高 330）。
   - **交付模式**：暂停 + 鼠标可见；行 = 每个普通核心一行 `普通核心 · 价值 X 金`（CheckBox 勾选）、每个强化核心一行 `强化核心 · 价值 X 金`、蘑菇一行 `蘑菇 ×N · 每朵 20 金（共 T 金）`（整组全卖/不卖）；**默认全部不勾选**；显示顺序：价值降序（同值按原索引升序），每行保留原数组索引，确认按原索引删除（防删错）；实时「已选：N 项 · 合计：X 金」；按钮 全选 / 清空 / 取消 (ESC) / 确认交付 (Enter)；**不提供单独的一键全卖**（全卖 = 全选 → 确认）；Enter 确认、ESC 取消、Tab 关闭（= 取消）、鼠标勾选；全部按钮/CheckBox `focus_mode=NONE`；核心多时 ScrollContainer 滚动。
   - **确认**：空选择不关闭、不改数据，toast「未选择要交付的物品（先勾选，或点取消 / ESC）」；有选择 → 调 `RunState.deliver_selected` → `close()`（恢复游戏、捕获鼠标）→ `Sfx.play_recycle()` → toast「交付 普通核心 N（+A 金）、强化核心 M（+B 金）、蘑菇 K（+C 金）：共 +X 金（当前金币 Y）」。取消 / ESC / Tab / 关闭不改数据。
   - **无货**：F / 对话「交付物品」/ `open_deliver()` 无可卖物时不打开面板，toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」。
   - **互斥**：其它面板打开/树暂停时 Tab 不响应、`open_view/open_deliver` 返回 false；物品栏打开时对话/商店拒绝叠开（`DialoguePanel.open` 检查 inventory；`ShopPanel.open` 增加 paused/inventory 守卫）；结算面板打开时物品栏不打开；`InventoryPanel` 属 UI 层（非实体，不参与 D-008 三层实体契约）。
3. **阿豆 / 对话 / 教程联动**：
   - `GuideNPC.secondary_interact()`：有可卖物 → 打开 InventoryPanel 交付模式并返回 true；无可卖物 → toast 并返回 true（不打开、不施肥）；找不到 InventoryPanel → toast「物品栏面板未加载（场景缺少 InventoryPanel）」并返回 true；原 `deliver()` 保留为兼容/调试入口（不再由 F 或对话调用；仍走 `deliver_cores_and_mushrooms()`）；`get_prompt` 保持「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」。
   - `DialoguePanel`：主题菜单新增动作项「交付物品」（id `deliver`，排在「现在该做什么」后、「再见」前；数字键 1–8）；选中时：有可卖物 → 关闭对话 → 打开 InventoryPanel 交付模式（交付关闭后恢复游戏、**不自动回对话**）；无可卖物 → toast、留在主题菜单；`select_topic("deliver")` / 数字键 / 菜单按钮/测试共用；`TutorialDialogue.ACTION_TOPICS = ["deliver"]`、`has_topic`/`is_action_topic`；`get_pages("deliver") = []`。对话菜单 footer 自动显示 1–8。
   - `TutorialDialogue` 文案（仍为草案、占位符/动态读取不变）：controls 加「Tab 打开物品栏」、F 说明改为「F 对作物施肥；在阿豆旁边按 F 打开交付面板，勾选要卖的（默认都不勾）」；farming 蘑菇改为「按 E 采，靠近我按 F 打开交付面板（可选择卖哪些）」；cores_weapons 删除“按 F 交给我会一次卖光…”，改为交付面板勾选/默认不勾/Tab 看每个核心价值/留 1 个普通核心买步枪、留 1 个强化核心做仪式/蘑菇一行整组卖或不卖；next_step 将“别按 F 卖掉”类表述改为“按 F 交付时别勾选要留的（核心）”；bye / next_step 页 2 不再暗示一键全卖；保留 GUIDE_NAME / SHIP_NAME / 其它主题与动态数值。所有 F/交付相关表述统一为“按 F 打开交付面板”。
   - `HUD`：`RunState.get_seed_info_text()` 末尾追加 `[Tab] 物品栏`（HUD SeedInfo 显示；1280 宽不溢出，截图确认）；不改 HUD 其他布局。
   - `Level01`：根新增 `InventoryPanel` 实例（仅此一项；其它对象/坐标/碰撞/地块未动）。
4. **测试与验收**：新增 `Tests/m5_inventory_test.gd/.tscn`（第 14 个测试，**377 断言**）：`deliver_selected`（部分/索引映射/越界重复非数字/空/蘑菇/明细/旧 API）；最低价值消耗（consume_core / consume_elite_core / 买步枪保留高值 / 仪式保留高值）；查看模式（空/有物品/只读/按钮/暂停计时/Tab 真实键/ESC/关闭按钮/首帧保护）；交付模式（行顺序与原索引、默认不勾、实时合计、鼠标 CheckBox、逐条、蘑菇整组、全选/清空、部分确认 toast、取消/ESC/Tab、空确认、Enter、按钮、无货、多行滚动）；互斥（对话/商店/结算/物品栏）；对话「交付物品」动作/无可卖物/数字键 7；阿豆 F / Interaction / F 优先级（阿豆旁 F 打开面板不施肥、无货 toast、地块 F 仍施肥）；HUD / InputMap。真实窗口输入探针（`Tests/_tmp/d022_input_probe`，不入 git）用真实 InputEventKey 验证：Tab 打开/关闭（mouse_mode 0→2）、F 打开交付、Enter 空确认/全选确认（金币 1278、恢复捕获）、ESC 取消、关闭后 paused=false。全量 **14/14 PASS、1589 断言、0 FAIL**（`check` PASS、0 errors）；分项见 TECH_SPEC §8；截图证据：`docs/images/m3_d022_inventory.png`（Tab 查看）、`m3_d022_inventory_bottom.png`（装备/用途提示/可卖范围，滚动到底）、`m3_d022_deliver_partial.png`（部分勾选：普通核心 132 + 蘑菇整组，保留 150/108 与全部强化核心，合计 192）、`m3_d022_deliver_result.png`（确认后 toast 与 HUD 保留核心：普通 2/强化 2/金币 192）、`m3_d022_inventory_after.png`（交付后查看：保留的核心与金币）、`m3_d022_menu.png`（8 项菜单含「交付物品」）、`m3_d022_tutorial_controls.png`、`m3_d022_tutorial_cores.png`（更新后的教程文案）。
5. **不做 / 待办**：不做自动保留按钮（Q6，以后再加）、买回、背包容量、拖拽、使用/丢弃、多选快捷键、HUD 目标线、NPC 动画；不改数值/价格/公式/植物/武器/蘑菇逻辑（仅 Q7 最低价值消耗与 D-022 文案/入口）；CREDITS 不变；用户后续可改 `TutorialDialogue.gd` 文案（改后 `m5_tutorial_test`/`m5_inventory_test` 的关键词断言可能需同步）；D-019 肥料待调参项不变；D-021 原文不改。

## D-023 阿豆 2D 头顶气泡对话（4 阶段 5 组）、自动售货机种子解锁与通关延后结算（用户拍板）

**日期** 2026-12-14 ｜ **状态** 已采纳（用户明确拍板，权威口径）

**取代/修改关系**：本决策**取代/修改**——

- **D-021 的对话呈现与教程机制**：`DialoguePanel`（`Scripts/ui/DialoguePanel.gd(.uid)`、`Scenes/UI/DialoguePanel.tscn`、组 `dialogue_panel`）、主题菜单（①～⑧）、动态建议 `next_step_text()`、占位符/`get_vars()`、开场 3 页、暂停+鼠标+数字键/Backspace/首帧保护、菜单动作项「交付物品」等全部删除；`TutorialDialogue` 的旧主题/开场数据作废；`RunState.guide_met` 旧语义（自动开场即 true）作废 → 改为**首次在阿豆旁按 E** 才置 true；头顶「!」旧规则（`guide_met=false` 显示、首次打开即隐藏）作废 → 改为按 `RunState.has_unread_guide_content()`。**D-021 其余继续有效**：阿豆接管交付、RecycleStation 移除、`GUIDE_NAME="阿豆"` / `SHIP_NAME="瓜豆号"`、Astronaut/Spaceship 资产与默认摆位（GuideNPC (-1.8,0,11.9)、CrashedShip (-5.8,0,13)）、阿豆 E/F 交互与 `secondary_interact`/`deliver()` 兼容入口、次级交互接口与 F 优先级、自动化保护思路（`--tutorial` 语义改为气泡自动首显）、三层拆分与 `arch_layers_test` 的 GuideNPC 契约等（均按 D-023 新口径适配）。
- **D-022 的对话菜单「交付物品」入口**及对应文案/测试；**D-022 其余规则继续有效**：Tab 物品栏（只读查看）、阿豆旁 F 打开交付面板、逐条勾选基础核心/强化核心、蘑菇整组、默认全不勾选、价值降序+原索引、最低价值消耗、取消/ESC/Tab 不改数据、空确认、旧结算 API 保留、InputMap `inventory`=Tab、HUD `[Tab] 物品栏`、`InventoryPanel` 属 UI 层等。**F 成为唯一交付入口**。
- **D-019 的“南瓜种子/霸主种子开局即可购买”** → 改为**解锁制**（南瓜种子←首次获得基础核心；霸主种子←首次获得强化核心）；**D-019/D-022 时期的旧术语**（普通核心→基础核心；商店/商店终端→自动售货机；对话台词“水壶”→喷壶）统一清理。**D-019 的数值与规则全部不变**：胡萝卜/南瓜/套种/强化萝卜怪/强化核心/基础核心数值、肥料 10 金/+15 品质、品质倍率、Q 循环、步枪 300 金 + 1 基础核心、霸主种子 250 金等。
- **Q11 通关流程**：取代 D-019/D-021 时期“击败霸主南瓜 → 直接打开 ResultPanel 结算”的旧流程（见第 10 条）。
- **D-020（朝向）、D-017（武器数值）、D-018（蘑菇 20 金/朵、E 键采集、刷新避障）、D-015（武器链/蘑菇经济/初始 0 金）不变**。
- 历史 DECISIONS 旧条目原文与 `docs/audits/*.md` **不改**（其中旧称/旧设定属历史）；`Assets/Licenses/CREDITS.md` 不变（本轮无新素材）。
- **新设定取代旧设定**：旧“跃迁时被霸主南瓜拽落、吞了跃迁核心/取回跃迁核心”不再作为现行设定（只保留在旧条目原文中）；新设定见第 1 条。

**用户拍板要点**：Q2 自动售货机解锁；Q4 术语统一；Q5 基础操作界面后续另做；Q7 组 0→1 交付面板关闭后自动显示组 1 首句；Q9 旧设定同步；Q11 通关延后结算（①②③）。其余详见各条。

1. **新设定与命名（Q9）**：货船「瓜豆号」坠毁 → 搜集能源 → 科研计划 → 基础核心/南瓜/套种/强化核心 → 霸主种子不在计划内 → 击败霸主南瓜 → 能源够了回家。保留船名「瓜豆号」与说话人标题「阿豆 · 货船「瓜豆号」」（`TutorialDialogue.get_speaker_title()` 仅数据保留；气泡名字标只显示“阿豆”）；`GUIDE_NAME`/`SHIP_NAME` 常量保留。标题 "Sow Melons, Reap Beans!"、`project.godot` / exe / 仓库目录名不改。

2. **呈现（2D 头顶投影气泡）**：新增 `SpeechBubble`（`Scripts/ui/SpeechBubble.gd` + `Scenes/UI/SpeechBubble.tscn`，CanvasLayer layer 9 < HUD 10，组 `speech_bubble`，`process_mode=ALWAYS`，默认隐藏，加入 `Level01` 根 `.`）；**不是 3D Label3D、不是底部字幕、不是对话面板**。只含三个 Label：名字标「阿豆」+ 正文 + 提示「按 E 继续 ▸」（阶段 4 显示最后一句时提示「按 E 结算 ▸」）；无标题/页码/主题菜单/按钮/页脚；全部 `mouse_filter=IGNORE`，不可点击。外观沿用现有深色面板 + 橙金描边（当前宽 600、正文 19px、自动换行；建议宽 560–640 / 字号 18–20）；即时出现（可极短淡入，不做打字机）。跟随 `GuideNPC/BubbleAnchor`（Node3D，y≈2.3m；建议 2.2–2.4m）世界坐标，`Camera3D.unproject_position` 投到屏幕；相机不存在/headless/相机后方/NPC 本体不在视口 → 内层内容安全隐藏（`CanvasLayer.visible` 仍表示逻辑显示，`is_projected_visible()` 表示投影可见）；按屏幕边缘夹取；底部预留 HUD 交互提示区（HUD layer 10 在其上，不遮 HUD）。不暂停、不切鼠标、不改输入模式；F/Tab/其它按键照旧。**只在范围内显示**：`@export bubble_visible_range = 3.6`（interaction_range 2.8 + 约 0.8，可导出配置）；离开范围、打开任一暂停面板（自动售货机/物品栏/交付/结算）、死亡（失败面板）/切场景 → 隐藏并收起气泡（进度保留，回来按 E 重新显示当前句）；不设超时；隐藏不清句子进度。**镜头规则（真实窗口）**：阿豆不在镜头内或位于相机后方时，气泡只是**投影隐藏**（视觉隐藏；逻辑 `_bubble_active` 保留，不重置进度、不解除自动首显；`is_npc_in_camera_view()`）；此时 `get_prompt()` 显示正常提示「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」、头顶「!」按未读条件可见；转向阿豆后气泡与「按 E 继续 ▸」提示立即出现。headless 或无相机时逻辑上视为在镜头内（内层内容仍安全隐藏，测试不受影响）。

3. **E 翻页规则**：隐藏 → 显示当前组当前句（**不前进**）；显示中 → 下一句；组内末句 → 第 1 句循环；切组时句子进度归 0 并隐藏气泡。**首次在阿豆旁按 E 置 `RunState.guide_met=true`**（自动首显不算聊过）。**背对阿豆（气泡未投影显示）时按 E 不会跳过未读句**：按“隐藏→显示当前句”处理、不前进；逻辑气泡保持打开，转向阿豆后即可看到当前句。组 4 且气泡对玩家实际可见（逻辑打开且阿豆在镜头内）时再按 E → 打开通关结算（见第 10 条）。E 不暂停、不改鼠标。暂停面板打开期间 E 不响应（`InteractionComponent` 已屏蔽）。

4. **首次自动显示与自动化保护**：全新进程进入 Level01 约 **0.75s** 后自动显示组 0 第 1 句（条件：`not guide_auto_shown`、`not guide_met`、当前组 0、无暂停/无面板、玩家在范围内；若到点被挡则等待条件满足）。**真实出生视角下阿豆在画面左侧外**：自动首显照常在约 0.75s 发生（逻辑气泡打开、`guide_auto_shown=true`），只是投影不可见、HUD 仍显示正常提示「按 E 与阿豆对话」；转向阿豆后气泡立即出现、提示变为「按 E 继续」；背对时按 E 不会跳过第 1 句（见第 3 条）。不暂停、可走开、不改鼠标；**不置 `guide_met`**；只发生一次（新启动/换进程才会再发生；R 重开不自动显示）。**headless（`dev.ps1 check`/测试）与 `--shot` 默认跳过**，`--tutorial`（dev.ps1 `-Tutorial`）强制并令延迟归 0，测试可设 `allow_headless_auto_open=true`；旧截图命令不受影响；`DevTools.is_tutorial_forced()` / `is_tutorial_suppressed()` 方法名保留（语义 = 气泡自动显示的强制/抑制）。

5. **头顶「!」**：GuideNPC 的 `Marker`（Label3D）。实际可见 = `RunState.has_unread_guide_content()` 且气泡**未在屏幕上显示**（逻辑打开但投影不可见 / 背对时仍按未读条件可见）；条件 = `not guide_met` 或 当前组 > 已显示组（`guide_group_seen`）或 `boss_defeated and not boss_result_shown`。自动首显后（`guide_met` 仍 false）气泡投影可见时隐藏；气泡因离开范围/面板隐藏或镜头遮挡后「!」重新可见，直到首次按 E。远程阶段推进（获得基础核心/强化核心等）→「!」亮起，直到新组第一句被显示；阶段 4 击败后保持到通关结算打开；结算打开（`boss_result_shown=true`）后熄灭。显示任一句时 `guide_group_seen = maxi(guide_group_seen, 当前组)`（`mark_guide_group_seen()`）。

6. **R 重开**：`ResultPanel` 的 R（`reset_run()` + 重载关卡）。重置：`guide_group_seen=0`、`guide_mushroom_delivered`、`guide_base_core_obtained`、`guide_elite_core_obtained`、`boss_defeated`、`boss_result_shown` → false；阶段进度/解锁/句子进度/「!」读状态全部重置。**不重置**：`guide_met`、`guide_auto_shown` → R 重开不自动冒泡、初始「!」不再亮。只有全新启动进程才再次自动显示。

7. **F / Tab**：F 在阿豆旁打开交付面板（`InventoryPanel` 交付模式；无货 toast），F 是**唯一交付入口**；Tab 物品栏不变；旧菜单「交付物品」入口随对话面板删除。**交付模式标题为「交付给阿豆」**（`"交付给%s" % GUIDE_NAME`；旧「交付物品（阿豆）」字样清理；F 仍是唯一交付入口，D-022 其余 UI 不变）。`GuideNPC.secondary_interact()` 返回 true（不施肥）；`deliver()` 保留为兼容/调试入口。

8. **4 阶段 5 组与触发**：`RunState.get_guide_group()` 取命中条件最高组；`guide_group_seen` 记录最高已显示组（只增不减）：

| 组 | 组名 | 触发（首次达成后长期保持） | 句数 |
|---|---|---|---|
| 0 | 阶段 1「落地」· 初见 | 开局（未命中其它组） | 3 |
| 1 | 阶段 1「落地」· 交付蘑菇后 | 首次成功卖出 ≥1 朵蘑菇（`sell_mushrooms` / `deliver_selected` 卖出蘑菇 / 交付面板确认 / 旧 `deliver_cores_and_mushrooms` / `deliver()`；只卖核心不触发） | 3 |
| 2 | 阶段 2「变异与套种」 | 首次获得基础核心（`add_core()` 入包） | 3 |
| 3 | 阶段 3「霸主计划」 | 首次获得强化核心（`add_elite_core()` 入包） | 3 |
| 4 | 阶段 4「通关后」 | 击败霸主南瓜（`BossPlot.on_boss_defeated()` 置 `boss_defeated`） | 1 |

   - 获得 = 首次入包；卖掉核心不清解锁/阶段，阶段不倒退；**卖掉唯一强化核心不加兜底句**（靠自动售货机锁定提示与 Boss 地“需要 1 个强化核心”提示兜底）。
   - **组切换自动显示（Q7）**：仅**组 0→1**且是 `InventoryPanel` 从打开到关闭期间发生 + 关闭后无暂停/无面板 + 玩家仍在 `bubble_visible_range` 内 → 自动显示组 1 第 1 句（逻辑气泡打开；若此时阿豆不在镜头内则只是投影隐藏，转向阿豆即可看到）；不在范围或面板仍开 → 不显示，只亮「!」。其它组切换（核心/通关）不自动显示，只亮「!」。切组句子进度归 0，若气泡显示中隐藏。由 `InventoryPanel` 的 `opened`/`closed` 信号驱动。
   - 组名/句数/台词数据集中在 `TutorialDialogue`（`GROUP_NAMES`、`GROUP_LINES`；`get_group_count()`、`get_group_name()`、`get_group_sentences()`、`get_sentence()`、`get_sentence_count()`，越界返回 `""`/0/空数组）。

9. **台词（用户 §2 权威；下列为 D-023 交付时的逐字快照/决策记录，含标点；后续改字以 `TutorialDialogue` 为准）**：

   - 组 0（阶段 1「落地」· 初见）：
     1. 咳……船员！我是阿豆。我们的飞船不小心坠毁了，我们必须重新搜集足够多的能源才能启动飞船！
     2. 不管了，反正暂时回不去，科研计划先正常进行吧。这个星球具有特殊的环境，部分作物如果种下之后不及时收割，会发生变异！
     3. 先去采点蘑菇给我，我给你经费之后，可以去自动售货机换种子种地。
   - 组 1（阶段 1「落地」· 交付蘑菇后）：
     1. 好了，现在赶紧去自动售货机买点胡萝卜种子吧！
     2. 种下胡萝卜种子后，可以用喷壶给它浇水，也可以按 F 施肥。
     3. 胡萝卜成熟后可以直接收获，不过我不建议你那么做。或许你可以等它变异后击败它，看看会发生什么！
   - 组 2（阶段 2「变异与套种」）：
     1. 是的是的，就是这个！这是很宝贵的科研数据，但还不够……
     2. 自动售货机现在已经解锁了南瓜种子，你赶紧去种一下。它不会变异，但如果在同一块地上先种南瓜，趁它还没成熟时再种胡萝卜，或许会发生什么意想不到的事情……
     3. 也可以顺带用这些核心升级一下你的武器哦！
   - 组 3（阶段 3「霸主计划」）：
     1. 这个核心蕴藏着远超基础核心的能量，但怎么还是不够，难道……
     2. 霸主种子解锁了，但这不包含在科研计划以内……
     3. 可事到如今也只能这样了，种下霸主种子，浇水、施肥，然后用强化核心激活它吧！
   - 组 4（阶段 4「通关后」）：
     1. 干得漂亮，船员！能源够了，我们可以回家了！

   台词中**不含基础操作教学**（WASD/E/Tab 等；Q5），不出现占位符；台词全部集中在 `Scripts/systems/TutorialDialogue.gd`（`GROUP_LINES`；后续用户可只改该文件逐句改字，以该文件为准）。**测试按组结构/触发/关键短语断言，不写死整句**（改到关键短语/组名/触发时才需同步测试）；本决策中的 13 句为交付时的逐字快照，另由 Lead 用一次性校验核对逐字一致性（含标点）。气泡提示由 GuideNPC 提供：一般「按 E 继续 ▸」，组 4「按 E 结算 ▸」。旧主题/开场/`next_step_text`/`get_vars`/占位符机制已删除。

10. **阶段 4 / Q11 通关流程（延后结算）**：
    - ① **击杀霸主南瓜**：`BossPlot.on_boss_defeated()` 置 `RunState.boss_defeated=true`、`RunState.run_active=false`（**停表**，评级按击杀时用时）、清空地块/BOSS（同旧）；**不打开 `ResultPanel`**；toast 提示回阿豆处（含“霸主南瓜被击败”与“阿豆”）；头顶「!」亮；玩家可继续自由走动（保持已无敌/不计时语义）。
    - ② **回阿豆按 E**：显示阶段 4 的 1 句最后台词，提示「按 E 结算 ▸」；「!」保持。
    - ③ **再按 E**：隐藏气泡并打开通关结算 `ResultPanel.open()`（显示用时/评级）；`RunState.boss_result_shown=true`（`open()` 成功时置）；「!」熄灭。
    - ④ **ESC 关闭后**：可继续走；再按 E 重看最后一句，再按 E 重开结算（可重复）；`open_failure()` 不置 `boss_result_shown`。
    - ⑤ **死亡**：仍立即失败面板（失败面板不可 ESC 关闭，规则不变）；`DevTools --result` 直开结算路径保留。
    - `ResultPanel.close()` 恢复暂停/鼠标；R 重开按第 6 条；`ResultPanel.open()` 的暂停/鼠标/评级文案不变。

11. **自动售货机解锁（Q2）**：南瓜种子 ← 首次获得基础核心（`guide_base_core_obtained`）；霸主种子 ← 首次获得强化核心（`guide_elite_core_obtained`）；**永久**（曾获得过即可；卖核心不重锁；R 重开才重置）。锁住商品在 `ShopPanel` 灰显/禁用 + 条件提示「未解锁：获得基础核心后解锁」/「未解锁：获得强化核心后解锁」（`SHOP_ITEMS[*].lock_hint` + `get_shop_item_lock_hint()`）；`RunState.buy_item()` 同步拒绝并返回该提示原文、**不扣钱**；面板打开/刷新按最新解锁状态显示；解锁后可买。其它商品始终可买（价格/条件不变；步枪仍 300 金 + 1 基础核心；强化核心不能买步枪；霸主种子 250 金 + 仪式 1 强化核心；Q 仍只在胡萝卜↔南瓜间循环）。`--boss-seed` 调试授予顺带置 `guide_elite_core_obtained=true`（解锁霸主种子）；`--cores` 走 `add_core`；`--elite-cores` 走 `add_elite_core`；`--ritual` 经 `add_elite_core`。解锁/阶段标记由入包/出售/击败路径写入（`add_core`、`add_elite_core`、`sell_mushrooms`/`deliver_selected` 卖出蘑菇、`BossPlot.on_boss_defeated`、`reset_run` 重置）。

12. **术语统一（Q4）**：**普通核心 → 基础核心**（玩家可见文本、现行文档、现行测试统一；内部标识符/字段名可保留：`core_values`、`add_core`、`core_count`、`consume_core` 等）；**强化核心**不变；**商店/商店终端 → 自动售货机**（可简称售货机；玩家可见提示、面板标题/按钮、README/现行文档统一；内部文件名/节点名/组名 `ShopTerminal`/`ShopPanel`/`shop_panel` 不改）；阿豆台词“水壶”→“喷壶”；“金币”UI 保留、阿豆口里“经费”保留；“按f”→“按 F”；`InventoryPanel` 交付模式标题「交付物品（阿豆）」→「交付给阿豆」（清理旧菜单字样，其余 UI 不变）。历史 DECISIONS 旧条目与 `docs/audits/*.md` 原文不动。

13. **Q5 基础操作展示**：基础操作不由阿豆教（台词不含 WASD/E/Tab 等操作说明）；玩家界面上的操作展示**后续另做**；本轮不做该界面。HUD 现有提示（`WASD 移动 / Shift 冲刺 / Space 跳跃 / E 交互 / ESC 释放鼠标`、`[Tab] 物品栏`、交互提示）保持不变。

14. **实现落点**：
    - `RunState`：新增 `guide_met`（首次按 E 置 true；不重置）、`guide_auto_shown`（真正自动显示后置 true；不重置）、`guide_group_seen`（重置）、`guide_mushroom_delivered`、`guide_base_core_obtained`、`guide_elite_core_obtained`、`boss_defeated`、`boss_result_shown`（重置）；`get_guide_group()`、`has_unread_guide_content()`、`mark_guide_group_seen()`、`is_shop_item_unlocked()`、`get_shop_item_lock_hint()`；`SHOP_ITEMS` 增 `lock_hint`；`buy_item()` 锁定拒绝不扣钱；`get_seed_info_text()` 用“基础核心”；`reset_run()` 重置规则见第 6 条；保留全部旧字段/旧 API。
    - `TutorialDialogue`：重写为 5 组数据 + 只读 API + `get_speaker_title()`；删除旧主题/开场/`next_step_text`/`get_vars`/占位符。
    - `GuideNPC`：E 气泡翻页/组 4 结算/首次 E 置 `guide_met`；自动首显；范围/面板/组切换隐藏（逻辑收起）；镜头遮挡只投影隐藏（逻辑保留）；`opened`/`closed` 联动组 0→1；`Marker` 按 `has_unread_guide_content()` 且气泡未在屏幕上显示；气泡提示按**有效可见**三态（气泡逻辑打开且阿豆在镜头内：普通组 `按 E 继续 · 按 F 交付核心/蘑菇`，组 4 `按 E 结算 · 按 F 交付核心/蘑菇`；否则 `按 E 与阿豆对话 · 按 F 交付核心/蘑菇`）；F 仍打开交付面板；`BubbleAnchor`（y=2.3）；新增导出 `bubble_visible_range=3.6`、`auto_open_delay=0.75`、`allow_headless_auto_open=false`；`process_mode=ALWAYS`；测试/调试只读接口 `is_bubble_visible()`（逻辑 active）、`is_bubble_on_screen()`（有效可见；headless 下等同 active）、`is_npc_in_camera_view()`、`is_marker_visible()`、`has_unread_guide_content()`、`get_current_group()`、`get_current_sentence_index()`、`get_current_sentence()`、`get_bubble_hint()`、`is_player_in_bubble_range()`、`refresh_state()`。
    - `SpeechBubble`：API `show_bubble(speaker, body, hint, target_node)`、`hide_bubble()`、`is_open()`、`get_speaker_text()`、`get_body_text()`、`get_hint_text()`、`is_projected_visible()`（测试用 `get_label_texts()`、`get_interactive_control_count()`）。
    - `BossPlot`：`on_boss_defeated()` 按第 10 条（不打开 ResultPanel）；`ResultPanel`：`open()` 置 `boss_result_shown`。
    - `DevTools`：`--tutorial` 语义 = 强制首次自动显示气泡（不暂停）；`--shot` 未 `--tutorial` 时抑制；`--guide-group=<0..4>` 置累积阶段/解锁标记（不自动冒泡；仅在带 `--shot` 的截图流程应用）；`--boss-seed` 顺带解锁霸主种子；`--interact` 仍触发最近对象 E；**新增 `--interact-count=<n>`（隐含 `--interact`，第 10 帧连续触发 n 次 E，1..10，遇暂停即停；用于组 4 两次 E 真流程与组 2 第 2 句长文案截图）**。
    - `dev.ps1`：`-Tutorial` 语义更新为强制气泡自动显示；新增 `-GuideGroup <0..4>`；**新增 `-InteractCount <n>`（对应 `--interact-count`）**。
    - `Level01`：移除 `DialoguePanel` 实例，根新增 `SpeechBubble` 实例；GuideNPC/CrashedShip 等其它物体、坐标、碰撞不变。
    - `DialoguePanel`：`Scripts/ui/DialoguePanel.gd(.uid)`、`Scenes/UI/DialoguePanel.tscn` 已删除，`dialogue_panel` 组不再存在。
    - `InventoryPanel`/`ShopPanel`/`ShopTerminal`/`HUD`/`Plot`/`CorePickup`/`PlayerTool`/`Mushroom`/`Interactable`/`PlayerController`：术语与文案同步；`InventoryPanel` 删除 `dialogue_panel` 引用/互斥，保留 `opened`/`closed` 信号与自动售货机/结算/自身互斥，**交付模式标题改为「交付给阿豆」（`"交付给%s" % GUIDE_NAME`，旧「交付物品（阿豆）」清理）**；不改逻辑数值。
    - `HUD.gd`：调试行仅在 `_debug.visible` 时读取 `is_sprinting`（测试假玩家桩缺该属性时按 false 处理，不抛类型转换 SCRIPT ERROR；**非玩法改动**，仅健壮性/测试适配）。
    - `ResultPanel` R 输入处理顺序修复（visual-qa 真实窗口验收发现）：`_unhandled_input` 的 R 分支改为**先 `get_viewport().set_input_as_handled()` 再 `_restart_run()`**；原顺序在 `reload_current_scene()` 后旧节点离树、`get_viewport()` 为 null，真实按 R 会报 `SCRIPT ERROR: Cannot call method 'set_input_as_handled' on a null value`。仅调整调用顺序，**不改 R 重开流程 / `reset_run` 语义 / UI / 面板职责**（`ResultPanel` 仍只按 Q11 由阿豆第二次 E 调 `open()`，失败面板即时打开）；**非玩法改动，测试数不变、无需改断言**。

15. **测试与验收**：14 个测试（无新增文件；`m5_tutorial_test` 按 D-023 重写，覆盖用户 §4 的 1)–7)）：5 组结构/句数 3/3/3/3/1/组名/关键短语/无占位符/无操作教学（**不写死整句**；交付时 13 句逐字一致性由 Lead 一次性核对，含标点）；组选择与 reset 语义；气泡 E/循环/切组/范围/面板/不暂停不改鼠标；自动首显与「!」；组 0→1 自动显示；阶段 4 全流程；解锁；术语；`DialoguePanel` 清理；F/Tab/旧 API 回归。`m5_inventory_test` 删除对话「交付物品」/对话互斥块并适配新解锁/术语/Q7；`m3_economy_test`/`m3_coplant_test`/`m3_loop_test` 适配解锁与术语；`m4_ritual_test`/`m4_boss_test`/`m4_result_test`/`m5_run_flow_test`/`arch_layers_test`/`m2_plot_test`/`m3_combat_test`/`m1_movement_test` 适配通关延后结算/新字段/术语与 `BubbleAnchor`/`SpeechBubble` 非实体守卫。全量 **14/14 PASS、2637 断言、0 FAIL**（`check` PASS、0 errors；分项见 [TECH_SPEC.md](TECH_SPEC.md) §8；`m5_tutorial_test` = 1058、`m5_inventory_test` = 495、`arch_layers_test` = 129；Lead 最终全量）。真实窗口验收（visual-qa 自动窗口探针，真实 InputEventKey E/F/Tab/Enter/ESC/R + 真实鼠标点击自动售货机购买）：**166 checks / 0 failed**，日志仅证书白名单噪声、0 SCRIPT ERROR；修前真实按 R 触发的 `ResultPanel` 空 `get_viewport()` SCRIPT ERROR 已按 §14 修复并复测；用户实机试玩待办。
    - 验收命令：`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`；各测试 `powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport`；`shot` 拍图（自动显示保护默认开；**拍气泡统一 `-Yaw 58` 面向阿豆**：组 0 用 `-Tutorial -Yaw 58`、组 1–4 用 `-GuideGroup N -Interact -Yaw 58`、组 4 结算真流程用 `-GuideGroup 4 -InteractCount 2 -Yaw 58`（或 `-Result` 直开 02:03）；自动售货机锁定用 `-PlayerPos "2,1.05,14" -Interact`，解锁再加 `-GuideGroup 2`/`3`；`-Tutorial` 只保证逻辑自动首显，不面向阿豆时截图仍看不到气泡）。D-023 截图（9 张，已落盘 `docs/images/`）：`m3_d023_bubble_g0.png`（组 0 气泡）、`m3_d023_bubble_g1.png`（组 1 气泡）、`m3_d023_bubble_g2.png`（组 2 气泡）、`m3_d023_bubble_g3.png`（组 3 气泡）、`m3_d023_bubble_g4_settle.png`（阶段 4 最后一句「按 E 结算 ▸」）、`m3_d023_result.png`（通关结算）、`m3_d023_shop_locked.png`（自动售货机锁定：南瓜/霸主种子未解锁）、`m3_d023_shop_pumpkin_unlocked.png`（南瓜种子解锁）、`m3_d023_shop_boss_unlocked.png`（霸主种子解锁）；旧 D-021/D-022 截图保留为历史。
    - 真实窗口验收：无参数启动约 0.75s 自动显示组 0 第 1 句（不暂停，可走开）；出生默认视角阿豆在画面左侧外 → 气泡投影不可见、HUD 显示正常提示「按 E 与阿豆对话」，转向阿豆后气泡立即出现、提示变「按 E 继续」；背对按 E 不跳过当前句；首次按 E 后「!」熄灭；交付蘑菇后面板关闭自动显示组 1 第 1 句；获得基础核心/强化核心后「!」亮、自动售货机对应种子解锁；击败霸主南瓜后停表、回阿豆按 E 看最后一句、再按 E 开结算、ESC 后可重复；R 重开不自动显示。真实窗口截图验收见 `docs/images/m3_d023_*`；用户实机试玩待用户确认。
    - 提交建议：2–3 个中文 commit（逻辑/UI/测试；气泡视觉/截图；文档与交接）。

16. **不做 / 待办**：不做自动保留/买回/使用丢弃；不做基础操作界面展示（Q5，后续另做）；NPC 动画待定（仍仅预留）；M4 布局仍由用户亲手设计；环境套件暂缓；自动保留按钮以后再加；HUD 目标线/任务系统/MainMenu/PauseMenu 未列入。**红线**：不改植物/套种/武器/怪物数值与 D-018 蘑菇逻辑；不改 Level01 其它物体/布局（仅移除 DialoguePanel、加入 SpeechBubble；GuideNPC/CrashedShip 保持既有位置与结构）；不联网下载素材；不开 GUI 编辑器；旧仓只读；标题/project/exe 名不改；二进制不入 git；`GuideNPC`/`BossPlot`/`ResultPanel` 等既有位置与碰撞不变；术语只改可见文本。D-019 肥料数值待调参项不变。

## D-024 HUD 界面优化（工具快捷栏 + 单槽种子栏 + 基础操作行 + 3D 微缩图标）

**日期** 2026-12-14 ｜ **状态** 已采纳（用户明确拍板）

**取代/修改关系**：本决策只改 **HUD 展示**与少量辅助接口/信号，**不改玩法数值、价格、解锁、气泡、通关流程**；旧 DECISIONS 条目原文与 `docs/audits/*.md` 不改。

- **D-021 / D-023 期间的 HUD 展示**（基础核心/强化核心/蘑菇/肥料数量常驻显示）→ 本轮这些计数不再常驻 HUD，统一改由 **Tab 物品栏**查看（`RunState` 数据与 API 不变；D-021/D-023 其它内容继续有效）。
- **D-022 的 HUD 表述**（`RunState.get_seed_info_text()` 末尾追加 `[Tab] 物品栏`、`SeedInfo` 显示）→ **删除 `Root/SeedInfo` 节点与 `RunState.get_seed_info_text()`**；`[Tab] 物品栏` 提示移入底部基础操作行（新操作行写作 `Tab 物品栏`）；D-022 的物品栏/选择性交付/最低价值消耗/输入映射继续有效。
- **D-023 §13**“基础操作展示后续另做（Q5）、HUD 现有提示保持不变” → 本轮**补上底部基础操作行**（旧 M1 灰盒占位提示整行删除）；阿豆台词仍不含基础操作教学（“不由阿豆教”的口径不变）；D-023 的 4 阶段 5 组气泡、自动售货机解锁、通关延后结算、术语统一等全部有效（D-023 原文不改）。
- **D-019 / D-020 / D-022 / D-023** 的玩法/价格/解锁/气泡/通关流程不变；D-017 武器数值、D-018 蘑菇规则不变；**无新素材，CREDITS 不变**。

**用户拍板要点**：HP 左上（用时正上方）、用时下方是 Debug（F3，默认隐藏）；底部居中 4 格工具快捷栏；工具栏正下方逐字基础操作行；右侧中部单槽种子栏 + Q 提示（仅两种种子都有库存时显示）；删除旧底部种子信息/核心/蘑菇/肥料常驻行（改由 Tab 物品栏查看）；3D 微缩图标静态、只渲染一次、懒加载；种子/装备购买后 HUD 立即刷新；气泡底部预留加大。

1. **布局与逻辑画布**：画布为 **1152×648 逻辑像素**（`canvas_items` 拉伸，1280×720 与 1920×1080 均按比例缩放；HUD 用逻辑坐标布局）。`HUD` 仍为 `CanvasLayer` layer 10，`SpeechBubble` 仍 layer 9。节点（`Scenes/UI/HUD.tscn` + `Scripts/ui/HUD.gd`）：
   - **左上**：`Root/HPBar`（ProgressBar + `HPText`）位于左上、`Root/TimerLabel` 正上方；**为在 1152 逻辑宽下与 640 宽居中的 `BossBar`（逻辑 x=256 起）留 8px 间隙、避免重叠，HP 条宽度由 260 收窄为 232**（x=16..248、y=12..42，高 30）；其余 HP 文本/样式/高度与受击红闪（`HitFlash`）逻辑/尺寸保持不变。`TimerLabel` 在 HP 下方（y=48）；`Debug`（F3 切换、默认隐藏）在用时下方（y=78）。
   - **既有布局说明**：`BossBar`（顶部居中 640 宽）与 `CropInfo`（右上）同显时本来就会重叠（D-023 既有布局，两者同显场景极少；本轮按要求保持原位不改，不属 D-024 回归）；`BossBar` 与左上 HP 条不重叠（8px 间隙）。
   - **底部工具快捷栏**：`Root/ToolBar` 居中，4 个 `ToolSlot1..4`（每格 92×92、间隔 10、底边 -36），顺序固定「草叉 / 喷壶 / 手枪 / 步枪」；每格有常驻数字 `Number`（1–4），已拥有时含 `Icon`（`ItemIcon3D` 微缩模型）；初始 1/2 拥有（有模型），3/4 为空槽仅数字。
   - **基础操作行**：`Root/Controls` 保留节点名，位于工具栏正下方（底边 -8、字号 13px、小号灰字、单行居中、不换行），逐字：`WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互 · 左键 使用工具 · 1-4 切换工具 · Q 切换种子 · F 施肥/交付 · Tab 物品栏`。
   - **交互提示**：`Root/Prompt` 移到工具栏上方（**顶边 -172 / 底边 -142**；原底部 -132..-100 区域让位；上移 6px 以避开右下 `AmmoInfo` 的 y=508..538 矩形，与 `ToolBar` 顶 y=520 间距 14），文案/样式/显隐逻辑不变。
   - **单槽种子栏**：`Root/SeedBar/SeedSlot`（84×84，**贴右 16 逻辑 px**（约 18px@1280）、垂直略偏上；@1152 时 Slot x=1052..1136）+ 下方 `Root/SeedBar/SeedHint`（宽 108、居中于槽）；不遮挡右下 `AmmoInfo`/`GoldLabel`、右上 `CropInfo`、顶部 `BossBar`。
   - **删除**：`Root/SeedInfo`；基础/强化核心、蘑菇、肥料不再常驻 HUD（Tab 物品栏查看）。
   - **原位/原样保留**：`AmmoInfo`/`GoldLabel`（右下）、`BossBar`（顶部居中、640 宽）、`CropInfo`（右上）、`Crosshair`、`Toast`、`HitFlash`。**位置/尺寸有变**：`HPBar`/`HPText` 移到左上并收窄为 232 宽（文本/样式/高度/受击逻辑不变）；`TimerLabel` 在 HP 下方；`Debug` 移到用时下方；`Prompt` 移到工具栏上方（顶 -172 / 底 -142）。
   - 所有 HUD `Control` 均为 `mouse_filter = IGNORE`（工具栏/种子栏不响应鼠标）；不新增输入动作。
   - **测试只读接口**（不改动 UI）：`get_tool_slot_state(slot)`（槽位 1..4：`owned`/`selected`/`has_icon`/`icon_item`/`icon_is_fallback`/`number`/`style` 等）、`get_seed_slot_state()`（`seed_id`/`count`/`empty`/`q_hint_visible`/`q_hint_text`/`has_icon`/`icon_item`/`style`/`cached_icon_ids`/`boss_shown` 等）、`get_controls_text()`；仅用于测试/自动化，不参与玩法。
   - **最终逻辑坐标（1152×648）**：`HPBar` 16..248 × 12..42；`TimerLabel` y=48、`Debug` y=78；`ToolBar` 375..777 × 520..612；`Controls` 16..1136 × 618..640；`Prompt` 476..506（顶 -172 / 底 -142）；`SeedSlot` (1052,252)-(1136,336)；`SeedHint` (1040,340)-(1148,362)；`AmmoInfo` (892,508)-(1136,538)；`GoldLabel` (892,544)-(1136,574)；`BossBar` (256,10)-(896,34)；`CropInfo` (592,12)-(1136,40)。

2. **工具快捷栏状态**：已拥有未选中 = normal；选中 = 橙金 `Color(1, 0.88, 0.4)` 描边 + 略亮底；空槽（未拥有）= dark + 低透明描边，且**永不选中**。未拥有的 3/4 按 `1`–`4` 仍按既有规则 toast「未拥有该装备（自动售货机购买）」，HUD 不高亮该槽。工具切换/购买后由 `tools_changed` 即时刷新（见第 6 条）。

3. **单槽种子栏**：只显示**当前选中种子**的微缩 3D 模型 + 右下角 `×N`（`×1` 也显示；`Count`）。`SeedHint` 文案逐字 `按Q切换种子`，显示条件 = **胡萝卜库存 > 0 且 南瓜库存 > 0**。库存状态：
   - 两种库存都为 0 → 空槽：`Count` 隐藏且文本为空、`SeedHint` 隐藏、不显示霸主种子；空槽样式 dark，非空槽样式 normal；种子图标缓存不影响空槽可见性（图标隐藏但缓存保留）；
   - 只有一种库存 → 显示该种 + `×N`，隐藏 Q 提示（若当前选中种子已无库存，种子栏兜底显示唯一有库存的那种）；
   - 两种都有 → 显示当前选中种 + 数量 + Q 提示；
   - Q 切换后模型/数量同步；选中种子用完由 `consume_seed` 自动切换（沿用；都没有则空槽）；买霸主种子不在此栏显示（仍在 Tab 物品栏 / 自动售货机 / 霸主地块体现）。

4. **基础操作行与清理**：旧底部种子信息行与旧 M1 灰盒占位提示已删除（已清理）；核心/蘑菇/肥料不再常驻；`[Tab] 物品栏` 提示改由操作行承载；战斗/交互提示（`Prompt`）、`Toast`、`CropInfo`、`AmmoInfo`、`GoldLabel` 等行为不变。HUD 不再调用 `RunState.get_seed_info_text()`；`RunState` 删除该函数。

5. **`ItemIcon3D`（新增 `Scripts/ui/ItemIcon3D.gd`，`class_name ItemIcon3D`，`extends Control`；纯代码单文件，**无新 `.tscn`**）**：
   - 结构：透明 `SubViewport`（256×256、透明底、`own_world_3d` 独立世界）+ 正交 `Camera3D`（统一 3/4 视角：+Z 偏 +X 32° / 抬高 22°）+ 灯光（WorldEnvironment 环境光 + 主光 + 补光）+ 运行时加载的既有模型（`ResourceLoader.exists` 检查；缺失/加载失败回退 2D 占位 `Fallback` 子节点，不报错）；静态姿势、不播放动画（6 个 GLB 本身无 AnimationPlayer；组件仍对自带 AnimationPlayer 做停止/暂停兜底）；**一次性渲染（`UPDATE_ONCE`，非 `UPDATE_ALWAYS`，不每帧重渲；4.8 中该属性保持 1、不自动回写 0）**；同 item 幂等、切换 item 清理旧视口；异常构建分支释放临时视口；懒加载（HUD 首次拥有/有库存时才创建）。
   - 上限 **6 个**图标视口（4 工具 + 2 种子；种子槽一次只显示一个，但两种种子都缓存；HUD 懒创建；`reset_run` 后工具图标移除、种子图标缓存隐藏但保留）。
   - 取景与配置：AABB（顶点投影紧致包围）归一 + 统一 3/4 视角；各物品 `fill` 0.86–0.90、`symbol`（叉/壶/枪/步/萝/瓜；未知 `?`，用于 2D 占位）与 `exposure` 取景曝光增益（草叉 1.05 / 喷壶 1.00 / 手枪 1.38 / 步枪 1.45 / 胡萝卜 1.00 / 南瓜 0.86）；步枪 `yaw -75° / pitch +14°`，其余朝向按 `ITEM_CONFIGS`；映射：`pitchfork`→`Pitchfork.glb`、`watering_can`→`WaterCan.glb`、`pistol`→`Pistol.glb`、`rifle`→`Assault_Rifle.glb`、`carrot`→`Carrot.glb`、`pumpkin`→`Pumpkin.glb`；复用已有素材、无新下载、CREDITS 不变。
   - API：`setup(item_id: String, override_path: String = "") -> bool`、`has_model()`、`is_fallback()`、`get_item_id()`、`get_model_path()`、`get_model()`、`get_subviewport()`；回退占位子节点名 `Fallback`。HUD 不直接操作 SubViewport 内部动画；headless 下无错误。

6. **`RunState` 小改动（不改数值/规则）**：
   - 新增信号 `tools_changed()`：`owned_tools` 或 `current_tool_id` 变化时 emit——买手枪/步枪、`select_tool`、`select_tool_by_id`（**实际改变 current 时**）、`reset_run`。
   - `seed_changed`：`buy_item` 买到任意种子（胡萝卜/南瓜/霸主）时也 emit。
   - 买胡萝卜/南瓜种子后：若 `seed_count(selected_seed_id) <= 0` 则 `selected_seed_id` = 刚买的种子（买霸主种子不自动选中）；`consume_seed` 自动切换沿用。
   - HUD 订阅 `seed_changed` 与 `tools_changed`，在信号回调中同步刷新（含工具栏、种子栏、金币文本）——自动售货机（暂停面板）里购买后**立即刷新**，不只靠 `_process`；未新增 `gold_changed` 信号。
   - 价格/解锁/玩法、D-022 最低价值消耗、D-023 自动售货机解锁/气泡/通关流程不变。

7. **`SpeechBubble` 底部预留**：新底部工具栏比旧底部 HUD 更高，`Scripts/ui/SpeechBubble.gd` 的 `BOTTOM_RESERVED` 由 150 调大到 **184**（Prompt 顶边距底 172；气泡底 ≤ 底-184，留约 12px），避免气泡被新 HUD 遮挡；`SpeechBubble` 仍 layer 9 < HUD 10；`arch_layers_test` 不变通过（129 断言；`BOTTOM_RESERVED` 无单独测试断言，属代码常量/文档约定）。

8. **DevTools / `dev.ps1`（仅调试/截图；带 `--shot` 时生效；不影响正常玩法与数值）**：
   - `--grant-tools=<id,id>`（dev.ps1 `-GrantTools`）：授予工具并自动选中最后一把新工具，可被 `--tool` 覆盖；只接受 `RunState.TOOL_SLOTS` 内 id。
   - `--grant-seeds=<id>:<n>,...`（dev.ps1 `-GrantSeeds`）：既有 `--give-seeds` 的别名（同一份解析与授予逻辑）；授予种子后若当前选中种子无库存，则自动选中 Q 循环内第一种有库存的种子（carrot 优先；`--give-seeds` 共用该逻辑）；`--give-seeds` 保留。`--boss-seed` 也会 emit `seed_changed`、顺带解锁霸主种子（不显示在种子栏）。
   - `dev.ps1 shot -Resolution <WxH>`（默认 `1280x720`，如 `1920x1080`；非法格式直接 FAIL）。
   - 不破坏现有 `--shot` / `--tutorial` / `check` 流程与旧截图参数。

9. **测试与验收**：
   - 新增 `Tests/m5_hud_test.gd/.tscn`（第 15 个测试，**811 断言**）：HUD 结构/布局（按实际视口尺寸动态校验、新旧元素两两不重叠、HP–BossBar 8px 间隙、Prompt 与 `AmmoInfo`/`GoldLabel` 不相交；含 `get_tool_slot_state`/`get_seed_slot_state`/`get_controls_text` 只读接口）、工具栏状态与颜色、种子栏三态/Q 切换/霸主不显示、`ItemIcon3D`（6 映射/加载回退/一次性渲染/懒加载/6 视口上限/静态姿势）、暂停期间信号即时刷新、买种自动选中、旧文本/旧节点清理；`Tests/m5_hud_test.gd.uid` 随 import 生成并提交。
   - 适配：`m3_coplant_test`（283 断言，不变）、`m3_economy_test`（264 断言，不变）、`m5_inventory_test`（495→**493**，−2）、`m5_tutorial_test`（1058→**1060**，+2）删除/改写旧 `SeedInfo`/`get_seed_info_text()`/旧 HUD 断言（**不保留 SeedInfo**）；4 个旧测试内部替换净 0。
   - 全量 **15/15 PASS、3448 断言、0 FAIL**（`check` PASS、0 errors、1 条证书噪声；分项见 [TECH_SPEC.md](TECH_SPEC.md) §8；分项：m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1060、m5_inventory=493、arch_layers=129、m5_hud_test=811；总 2637→3448，+811；Lead 最终全量）。
   - 截图证据（6 张，已落盘 `docs/images/`）：`m3_d024_hud_initial.png`（1920×1080 初始：HP/用时/工具栏 1·2 图标 + 3·4 空槽/种子空槽/Prompt/操作行/金币）、`m3_d024_hud_tools.png`（1920×1080 四工具图标，槽 4 步枪橙金选中；`-GrantTools "pistol,rifle"`）、`m3_d024_hud_seeds.png`（1920×1080 两种种子库存，选中南瓜 ×1 + Q 提示；`-GrantSeeds "carrot:2,pumpkin:1" -Seed pumpkin`）、`m3_d024_hud_seed_carrot.png`（1280×720 仅胡萝卜 ×2，无 Q 提示；`-GrantSeeds "carrot:2"`）、`m3_d024_hud_1280.png`（1280×720 密排：四工具 + 步枪选中 + 两种种子 + 南瓜选中 + Q 提示 + Prompt + Ammo/Gold，验证不溢出/不重叠）、`m3_d024_hud_bossbar.png`（1920×1080 BossBar 实拍：HP 条右缘 248 逻辑 / BossBar 左缘 256 逻辑，8px 间隙、不重叠；临时探针 `Tests/_tmp/d024_boss_hud_probe`，不入 git）；1920×1080 与 1280×720 实拍自查；旧截图不重拍。
   - 真实窗口验收：D-024 临时探针 `Tests/_tmp/d024_window_probe`（不入 git）+ 真实窗口 1280×720：**75 checks / 0 failed**（真实按键 2/3 未拥有 toast 不切 / 1、真实 E 打开自动售货机、真实鼠标点击购买手枪/步枪/胡萝卜×2/南瓜、暂停期间 HUD 图标/高亮/种子栏/×N/Q 提示/金币立即刷新、真实 ESC 关闭、真实 Q 三次切换（南瓜×1↔胡萝卜×2）、真实 1–4 切换与 AmmoInfo（手枪 6/6、步枪 30/30）、布局与新旧元素不重叠、6 个图标视口且非 `UPDATE_ALWAYS`；日志仅证书噪声、0 SCRIPT ERROR）；icon-dev 组件探针：headless **275 checks** / 真实窗口 **394 checks** 全过（临时探针，不入 git）；BossBar 实拍探针确认 `overlap=false`；用户实机试玩待办。
   - 提交：① `f5c5351`（`feat(m3): D-024 HUD 布局重排与 3D 物品图标（HP/工具栏/种子栏/操作行/信号与自动选种）`：代码+测试）；② `adf7b05`（`docs(m3): D-024 HUD 验收截图（初始/工具栏/种子栏/1280/BossBar）`：6 张图）；③ docs 交接收尾（本文件所在提交）。

10. **不做 / 待办**：不做 HUD 目标线/任务系统；HUD 不做鼠标交互/拖拽/自定义排序；不做图标动画（静态姿势）；不新增素材/不改 CREDITS/不改 Level01 布局；不改价格/解锁/玩法/气泡流程；旧截图不重拍；D-019 肥料待调参项不变；MainMenu/PauseMenu 仍待 M5。

**红线**：不改植物/套种/武器/怪物数值、D-018 蘑菇规则、D-019/D-020/D-022/D-023 玩法与流程；旧 DECISIONS 原文与 `docs/audits/*.md` 不改；不联网下载素材；不开 GUI 编辑器；旧仓只读；标题/project/exe/目录名不改；二进制不入 git；`GuideNPC`/`BossPlot`/`ResultPanel` 等既有位置与碰撞不变；旧称只在 DECISIONS 旧条目与 D-023/D-024 取代关系说明中出现。
