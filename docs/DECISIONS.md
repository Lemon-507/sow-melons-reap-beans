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
