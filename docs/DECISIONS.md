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

## D-025 五格实体物品栏与统一拾取/丢弃/使用/交付（无背包；删除 Tab / InventoryPanel；作物物品化）

**日期** 2026-12-15 ｜ **状态** 已采纳（用户 Q1–Q15 拍板；破坏性重构，不做兼容层）

**取代/修改关系**（旧 DECISIONS 条目原文与本文件 D-001~D-024 不改；`docs/audits/*` 不改）：

- **D-015** 的“初始草叉+喷壶”“底部工具快捷栏/1–4 切换”“Q 切种子循环”“靠近自动拾取/采集入包”等旧库存与操作口径 → 被本决策的「初始 5 格空物品栏 + 无背包 + E 拾取/左键使用/Q 丢弃/F 交付」取代；D-015 的武器链（草叉→手枪→步枪）、蘑菇经济、初始 0 金、无存档等定位不变。
- **D-018** 的“蘑菇 E 采集入 `mushroom_count`、靠近自动吸附核心入包” → 改为所有地面物品统一 **E 拾取为实体物品**（占 1 格、不堆叠）；核心取消自动吸附/自动入包；蘑菇刷新节奏/避障（3 朵/8 秒/上限 6/20 金、MushroomSpawner 避障）不变。
- **D-019** 的“E 种植/套种/投喂”“F 施肥”“收获直接加金币”“强化核心投喂自动取最低价值”“强化萝卜怪/萝卜怪核心自动入包” → 全部改为「选中物品 + 左键」；E 只保留成熟/预警胡萝卜与成熟南瓜的收获、地面拾取与阿豆/商店；作物收获物化为物品、不直接加金币；强化核心投喂只消耗**选中的那枚**；**步枪仍消耗 5 格内最低价值基础核心**；D-019 的全部数值（种子 20/30/250、成熟 10s/15s、早收 45、南瓜品质 65–90、套种 15s 预警/20s 强化萝卜怪 HP200/伤20/速2.6、品质公式、肥料 10 金/+15/每株最多 2 次、基础核心 100 基价/强化核心 300 基价、草叉 10/2.2m/0.6s、手枪/步枪、医疗包 30 金/+50 HP）不变。
- **D-021** 的“阿豆旁 F 打开交付面板/`deliver()` 旧一次卖光入口” → 旧面板与 `GuideNPC.deliver()` 删除；F 改为**在阿豆旁直接交付当前选中物**（不要求阿豆是最近可交互对象；不暂停/不改鼠标/不开面板；不在范围无动作无提示）；D-021 的阿豆/坠毁飞船资产、默认摆位与三层契约保留。
- **D-022** 的“Tab 只读物品栏 / F 打开交付面板逐条勾选 / 全选-清空-确认交付 / 旧 `deliver_selected` 等 API” → **全部删除**（`InventoryPanel.gd/.uid`、`InventoryPanel.tscn`、`inventory` 动作、`inventory_panel` 组、Level01 实例、交互组件/阿豆/商店中的入口与互斥）；**最低价值步枪消耗保留**；可交付范围改为 `base_core / elite_core / mushroom / carrot / pumpkin`（作物新增可交付）；无任何背包/面板。
- **D-023** 的“组 0→1 在 InventoryPanel 关闭时自动显示”“F 打开交付面板”“提示含按 F 交付核心/蘑菇” → 组 0→1 改由 `RunState.mushroom_delivered()` 信号（成功交付蘑菇）触发；F 相关提示/文案改为「交付选中物品」；`guide_met`/`guide_auto_shown` 语义、E 气泡翻页、自动首显、头顶「!」、4 阶段 5 组、自动售货机解锁、阶段 4 延后结算、R 重开不自动冒泡等其余规则不变；组 0 第 3 句与组 1 第 2 句按 D-025 改写，其余 11 句不变。
- **D-024** 的“底部 4 格工具快捷栏 + 右侧单槽种子栏 + 旧操作行 + `seed_changed`/`tools_changed` + 未拥有 toast + 空槽永不选中” → 改为「5 格统一物品栏 `ItemBar/ItemSlot1..5` + 左下 `ItemInfo` + 新操作行 + `inventory_changed` + 空槽也可选 + 种子角标」；`get_tool_slot_state`/`get_seed_slot_state` 等旧 API 全删；HP/计时/Debug/Prompt/AmmoInfo/GoldLabel/BossBar/CropInfo/Crosshair/Toast/HitFlash 的原位/原样、HUD layer 10 / SpeechBubble layer 9 / 全部 HUD Control `mouse_filter=IGNORE`、`SpeechBubble.BOTTOM_RESERVED=184`、Prompt 顶 -172/底 -142、ItemBar 底 -36、Controls 底 -8/13px 单行等约束保持。
- **未变**：D-003 二进制不入 git；D-006 编码；D-008 三层拆分；D-009 Level01 布局不重摆（仅移除 InventoryPanel 实例/ext_resource）；D-013 风格冻结；D-017 武器调参；D-019/D-020 数值与朝向；D-023 其余流程；标题/project/exe/仓库目录名不变；无新关卡/存档/联机/新武器/新作物/新配方/新音效/新粒子；Vending Machine 不接入；旧截图、旧审计、D-001~D-024 原文保留。

**用户拍板（Q1–Q15，不得再改）**：

- **Q1**：5 格统一物品栏取代旧工具栏+种子栏；工具/种子/肥料/医疗包/蘑菇/核心/霸主种子/作物全部占格，全部不堆叠。
- **Q2**：种植/套种/浇水/施肥/霸主种子/强化核心全部改为「选中物品+左键」；E 保留阿豆对话、自动售货机、成熟收获、地面拾取；空地与霸主地 E 不再推进；左键目标用最近地块（浇水/施肥 2.0m，种子/霸主种子/强化核心沿用旧 E 的 2.5m），不要求准星瞄准；基础核心/蘑菇没有主动使用效果，左键只提示用途。
- **Q3**：**作物物品化**：收获后得到「胡萝卜」/「南瓜」物品而非直接加金币；可交给阿豆换金币（胡萝卜 45 金；南瓜按品质，沿用原收获价值）；不触发「首次卖蘑菇」阶段。
- **Q4**：空槽也可被 1–5 选中（左键/丢弃无动作）；使用、丢弃、交付使当前选中格变空后，自动选中右侧循环方向最近的非空槽，全空则停在该槽。
- **Q5**：自动售货机购买直接进第一个空槽；满 5 格拒绝且不扣钱；购买成功后自动选中新物品；步枪允许在「5 格已满但栏内有基础核心」时购买（消耗核心腾位）。
- **Q6**：地面物品（蘑菇、核心、玩家丢弃物）统一 E 拾取；满 5 格不能拾且物品留原地；取消核心自动吸附/自动入包；Q 丢当前选中物品到面前地面（可见 3D 模型、可再 E 拾起、不消失）；R 重开清空；所有物品都能丢。
- **Q7**：阿豆旁 F 直接交付当前选中格的可交付物品，无交付面板、无勾选、不暂停、不改鼠标；仅基础核心、强化核心、蘑菇、胡萝卜、南瓜可交付；F 不再是施肥键。
- **Q8**：首次卖出 ≥1 朵蘑菇后立即自动显示组 1 第 1 句（替代旧「交付面板关闭」触发；只卖核心/作物不触发）。
- **Q9**：Tab 直接删掉：删除 InventoryPanel 及相关入口；不保留任何背包面板。
- **Q10**：霸主仪式消耗**选中的那枚**强化核心；步枪购买仍自动消耗**最低价值**的基础核心（必须已在 5 格内）。
- **Q11**：可以重复购买工具/武器（取消「已拥有」限制）；每件工具/武器是普通物品，可买多件、可丢、可拾。
- **Q12**：医疗包变成物品（选中左键回 50 HP 并消耗；满血拒绝不消耗；30 金不变）；肥料变成物品（选中左键对最近地块施肥 +15 品质、每株最多 2 次并消耗；10 金不变）。
- **Q13**：医疗包 = First Aid Kit；肥料 = Bag Open；种子复用现有作物模型：胡萝卜种子→Carrot、南瓜种子→Pumpkin、**霸主种子直接用霸主南瓜模型**；蘑菇/核心沿用现有 3D 表现；核心 HUD 图标用 2D 符号「核」「强」；Vending Machine 本轮不接入。
- **Q14**：逐字文案按任务 §6 执行（操作行不含 `Tab 物品栏`）。
- **Q15**：其余数值/规则不变；按破坏性重构处理（旧 API/旧面板/旧测试可删改，不做兼容层）；新增 D-025；测试文件仍 15 个，重写 `m5_inventory_test` 与 `m5_hud_test`，其余适配；断言数重新统计；清理已知文档陈旧点。

1. **统一物品模型（14 个 item_id，所有位置一致）**

   | item_id | 名称 | 获取 | 左键使用 | F 可交付/价值 |
   |---|---|---|---|---|
   | `pitchfork` | 草叉 | 售货机 20 金 | 近战攻击（10 伤害/2.2m/0.6s） | 否 |
   | `watering_can` | 喷壶 | 售货机 20 金 | 对 2.0m 内最近地块浇水（不消耗喷壶） | 否 |
   | `pistol` | 手枪 | 售货机 150 金 | 点按射击 / 换弹 1.2s（6 发） | 否 |
   | `rifle` | 步枪 | 售货机 300 金 + 消耗 1 个栏内基础核心 | 长按连射 / 换弹 1.6s（30 发） | 否 |
   | `carrot_seed` | 胡萝卜种子 | 售货机 20 金 | 对 2.5m 内最近地块：空地种植；南瓜未成熟时套种；否则只提示不消耗 | 否 |
   | `pumpkin_seed` | 南瓜种子 | 售货机 30 金（基础核心解锁） | 对 2.5m 内最近地块：空地种植 | 否 |
   | `boss_seed` | 霸主种子 | 售货机 250 金（强化核心解锁） | 对 2.5m 内最近霸主南瓜地种下 | 否 |
   | `carrot` | 胡萝卜 | E 收获成熟/异变预警胡萝卜获得 | 无（仅提示交给阿豆） | 是，固定 45 金 |
   | `pumpkin` | 南瓜 | E 收获成熟南瓜获得 | 无（仅提示交给阿豆） | 是，按品质价值：60×倍率（65–90） |
   | `mushroom` | 蘑菇 | 地面刷新后 E 拾取 | 无（仅提示交给阿豆） | 是，20 金/朵 |
   | `base_core` | 基础核心 | 萝卜怪掉落，E 拾取 | 无主动消耗；只提示用途（可买步枪/可交阿豆/仪式需强化核心） | 是，按掉落时价值（108–150） |
   | `elite_core` | 强化核心 | 强化萝卜怪掉落，E 拾取 | 对 2.5m 内霸主南瓜地仪式第 3 步投喂（消耗**选中的这枚**） | 是，按掉落时价值（324–450） |
   | `fertilizer` | 肥料 | 售货机 10 金 | 对 2.0m 内最近地块施肥（成功消耗选中 1 个；+15 品质，每株最多 2 次） | 否 |
   | `medkit` | 医疗包 | 售货机 30 金 | 自身回复 50 HP（成功消耗选中 1 个；满血拒绝） | 否 |

   - 所有物品**不堆叠**：一颗种子、一朵蘑菇、一个核心、一袋肥料、一个医疗包、一把工具、一个作物各占 1 格；购买一次只给 1 件。
   - 槽位字典 `{item_id, name, value, ammo}`：价值物品保存实际 value（核心价值=掉落时 `RunState.core_value(base, care)`；胡萝卜恒 45；南瓜=品质价；蘑菇 20）；`ammo` 只对手枪/步枪有意义（新购满弹 6/30、丢弃/拾取保留当前弹药）；非价值物品 value=-1；非枪械 ammo=-1。`get_slot()`/`get_selected_item()` 返回副本。
   - 可交付仅 `base_core`、`elite_core`、`mushroom`、`carrot`、`pumpkin`；蘑菇/胡萝卜/南瓜交付只加金币，不推进阶段；只有卖蘑菇置 `guide_mushroom_delivered` 并 emit `mushroom_delivered()`；基础/强化核心**成功入栏**置 `guide_base_core_obtained`/`guide_elite_core_obtained`（满格失败不置）；卖核心不清解锁/阶段。
   - 调试默认值（仅 `add_item(id)` 省略 value / DevTools 省略 value）：蘑菇 20、胡萝卜 45、南瓜 82、基础核心 150、强化核心 450；游戏内路径必须传真实价值。

2. **初始、重置、选中与自动选槽**

   - 初始：`gold=0`、`hp=100`、5 格空、`selected_slot=0`（第 1 格）；无草叉/喷壶/种子。`reset_run()` 清空 5 格、`selected_slot=0`、金币/HP/计时/run_active、guide_group_seen/guide_mushroom_delivered/guide_base_core_obtained/guide_elite_core_obtained/boss_defeated/boss_result_shown 归零/重置；`guide_met`、`guide_auto_shown` 仍不重置（D-023）；emit `health_changed` + `inventory_changed`（不再有旧种子/工具信号）。
   - 选中：`selected_slot` 0..4；1–5 可选任意槽（含空槽；空槽高亮照常）；`select_slot` 合法 0..4、非法 false、变化时 emit；空槽左键/丢弃无动作、不弹提示、不消耗、不 emit。
   - 新物品入栏：一律放**第一个空槽**（从 1 到 5）；拾取/收获不改变当前选中槽（除非选中的就是被填入的空槽，自然仍选中）；购买成功后把选中槽设为新物品所在槽；不自动堆叠。
   - 使用/丢弃/交付/消耗使**当前选中槽**变空时：自动选右侧循环方向最近非空槽；全空停在原槽。移除**非选中槽**（如买步枪消耗别处的核心）不因该移除跳转（随后新物品自动选中）。
   - `RunState` 保留：`gold`、`hp`、`run_time`、`run_active`、`MAX_HP`、`MEDKIT_HEAL=50`、`MUSHROOM_PRICE=20`、`CROPS`、`get_crop()`、`quality_multiplier()`、`core_value()`、`damage/heal/reset_health/format_run_time/compute_rating`、全部 guide/boss 标记与 `get_guide_group()`、`has_unread_guide_content()`、`mark_guide_group_seen()`、`is_shop_item_unlocked()`/`get_shop_item_lock_hint()`、`buy_item()`、`SHOP_ITEMS`、`reset_run()`。
   - 新增：`signal inventory_changed()`、`signal mushroom_delivered()`、`const INVENTORY_SIZE := 5`、`get_selected_slot/select_slot/get_slot/get_selected_item/get_selected_item_id/get_item_count/find_item_slot/has_free_slot/add_item/remove_item_at/deliver_selected_item/set_slot_ammo/get_item_name/is_deliverable/is_seed_item/is_valued_item/get_item_use_hint/format_pickup_prompt/format_pickup_toast`；`add_item(item_id, value=-1, ammo=-1) -> int`。
   - 旧字段/API 全部删除（不做兼容层）：`core_values/elite_core_values/mushroom_count/seed_stock/selected_seed_id/owned_tools/current_tool_id/fertilizer_count/TOOL_SLOTS/SEED_ORDER/seed_changed/tools_changed/seed_count/consume_seed/cycle_seed/select_seed/selected_crop/add_mushroom/sell_mushrooms/mushroom_total_gold/add_core/add_elite_core/core_count/elite_core_count/core_total_gold/elite_core_total_gold/recycle_cores/recycle_elite_cores/consume_core/consume_elite_core/deliver_selected/deliver_cores_and_mushrooms/consume_fertilizer/select_tool/select_tool_by_id/current_tool_name/TOOL_NAMES`。

3. **操作、输入与归属**

   - 键位：`WASD` 移动、`Shift` 冲刺、`Space` 跳跃、`E` 交互/拾取、`鼠标左键` 使用当前选中物品、`1-5` 选格、`Q` 丢弃选中、`F` 在阿豆旁交付选中、`ESC` 关闭面板/切换鼠标、`R` 重开、`F3` Debug；`Tab` 不绑定任何功能。
   - `project.godot` InputMap：删 `seed_cycle`、`fertilize`、`inventory`；增 `drop_item`=Q(81)、`deliver`=F(70)、`hotbar_5`=5(53)；保留 `hotbar_1..4`、`interact`、`tool_use`、`restart` 等。
   - `PlayerTool`：处理 `hotbar_1..5`（`RunState.select_slot`；空槽无提示）、`tool_use`（使用选中物品）、`drop_item`（Q 丢弃）、`deliver`（F 交付）；物理帧维护长按步枪连发/换弹/槽位弹药；删除 `_handle_fertilize_key/_fertilize/try_secondary_interact/debug_fertilize`；公开 `debug_use_tool()/debug_drop_item()/debug_deliver()`（测试/DevTools 共用；`get_tree().paused` 时全部不生效/返回 false）。
   - `PlayerController`：删除 `seed_cycle` 分支（Q 不再切种子），保留移动/镜头/ESC；不消费 Q。`InteractionComponent`：E 保持最近可交互对象；`try_secondary_interact` 删除，F 不再经过它。`GuideNPC.secondary_interact` 执行直接交付，F 入口由 `PlayerTool` 按与 `guide_npc` 距离 ≤ `interaction_range`（2.8m）调用（不要求阿豆是最近可交互对象）。
   - `ViewModel`：按 `RunState.get_selected_item_id()` 切换模型（4 个工具/武器照旧）；选中非工具/空槽隐藏；不再读 `current_tool_id`；`tool_used` 信号/后坐力保留。
   - 左键目标：水/肥 2.0m 最近 `plots`（含霸主地）；carrot/pumpkin 种子 2.5m 最近 `plots`；boss_seed/elite_core 2.5m 最近 `boss_plots`（不拿普通地块代替）；无目标/失败只 toast、不消耗、不改物。

4. **世界交互（E / Q / F / 左键）**

   - **E 拾取**：蘑菇/核心/丢弃物全部 E 拾取（不自动吸附、不自动入包）；成功放入第一个空槽、不自动选中、toast 逐字；满 5 格 toast `物品栏已满（5/5），无法拾取` 且实体留原地；核心/蘑菇/ItemPickup 成功才移除分组并 `queue_free`。
     - `Mushroom`：保留 Area3D 逻辑根/继承 Interactable/`mushrooms`+`interactables`/layer 2/交互 2.0m；`MushroomSpawner` 不改；3D 造型不变。
     - `CorePickup`：改 `extends Interactable`（根仍 Area3D、`cores` 组、layer 2、青/橙金发光球、`setup(value, kind)` 保留）；加入 `interactables`、交互 2.0m；**删除 `ATTRACT_RADIUS`/`PICKUP_RADIUS` 与吸附/自动入包**，`_physics_process` 只做视觉旋转。
     - 新增 `Scripts/world/ItemPickup.gd` + `Scenes/Props/ItemPickup.tscn`：根 **Node3D**（无碰撞/不阻挡）、继承 Interactable、`item_pickups`+`interactables` 组、交互 2.0m；保存 item_id/value/ammo；14 种 item_id 全部有可见 3D 表现（11 个 GLB 路径 + 蘑菇/核心内置造型 + 安全回退；AABB 归一尺寸并落地；轻微旋转、不自动吸附/不消失）；`setup(item)` 支持 add_child→global_position→setup 与入树前调用；模型缺失/无网格回退不产生 SCRIPT ERROR。
   - **Q 丢弃**：当前选中槽为空 → 无动作、无提示、不 emit；否则移除选中物（自动选槽）、toast `丢弃 %s`、在玩家正前方约 0.9–1.2m 可达地面生成 `ItemPickup`（物理射线贴地/视线/净空检测；被挡退侧边/脚边），保存完整物品数据（value/ammo）；全部物品可丢；丢弃枪械终止该槽换弹并保留当时弹药；R 重开/场景重载清除，不设存档。
   - **E 与普通地块**：E **只在** `_crop.can_harvest()`（成熟/异变预警胡萝卜、成熟南瓜）时收获；空地/发芽/成长/混种/怪物/南瓜未成熟只 toast 当前提示，不改状态、不消耗；不再种植/套种/投喂。
   - **左键种子（`Plot.use_seed`）**：空地+carrot_seed 种胡萝卜 / +pumpkin_seed 种南瓜；南瓜未成熟+carrot_seed 套种（沿用 D-019 规则）；南瓜未成熟+pumpkin_seed → `南瓜不能叠种南瓜（选中胡萝卜种子按左键可套种）`；胡萝卜未成熟+carrot_seed → `胡萝卜不能叠种胡萝卜`；胡萝卜未成熟+pumpkin_seed → `只能先种南瓜，再在南瓜未成熟时套种胡萝卜`；成熟/预警胡萝卜 → `胡萝卜已成熟，按 E 收获`；成熟南瓜 → `南瓜已成熟，按 E 收获`；普通种子对霸主地 → `霸主南瓜地只能种霸主种子（选中霸主种子按左键）`；霸主种子对普通地 → `霸主种子只能在霸主南瓜地使用（靠近霸主南瓜地后选中按左键）`；无目标 → `靠近地块 2.5m 内才能种植` / `靠近霸主南瓜地 2.5m 内才能使用霸主种子`。成功才消耗当前选中种子并自动选下一非空槽；失败不消耗。
   - **浇水**：喷壶左键，2.0m 最近 plots（含霸主地）；冷却/水量/效率/缺水惩罚不变；不消耗喷壶；文案逐字（见任务 §6.4）：无地块 `靠近地块 2m 内才能浇水`；空地 `地块是空的，先选中种子按左键种植`；已够 `水量已够（%d/%d）`；冷却 `浇水冷却中：还需 %.1f 秒`；成功 `浇水 +1 格（%d/%d）`。
   - **施肥**：肥料左键；成功才消耗当前选中 1 个；每株最多 2 次；失败不消耗；不再显示剩余肥料；无地块 `靠近作物 2m 内才能施肥`；不能施肥 `现在不能施肥`；上限 `施肥已达上限（%d/%d）`；成功 `施肥 +15 品质（%d/%d）`；`Plot.fertilize_crop()`/`BossPlot.fertilize_crop()` 校验并消耗选中肥料，不读旧计数。
   - **医疗包**：选中左键；满血 → `生命值已满，不需要使用医疗包`（不消耗）；成功消耗选中 1 个并 +50 HP（封顶 100），toast `使用 医疗包：回复 50 HP（HP %d/%d）`。**基础核心左键提示** `基础核心：可购买步枪 / 交给阿豆（F）；霸主仪式需要强化核心`（不消耗）；**作物/蘑菇左键提示** `%s：交给阿豆（F）可换取金币`。
   - **收获（E，物品化）**：先查空槽；满 5 格 → `物品栏已满（5/5），无法收获（先丢弃或交付一件物品）`，作物保持原状态；成功 → `RunState.add_item("carrot"/"pumpkin", value)`（胡萝卜 45；南瓜=60×品质倍率 65–90；与 `harvest_early` 返回值一致），入第一个空槽、不自动选中；不再 `add_gold`；`harvested.emit(gold, care)` 语义不变；胡萝卜 toast `提前收割 胡萝卜：价值 45 金（已放入物品栏）`；南瓜 toast `收获 南瓜：价值 %d 金 · 品质 %d（已放入物品栏）`。混种仍不可收获；击杀掉落核心逻辑/价值公式不变，核心改 E 拾取。
   - **霸主仪式**：顺序与数值不变：选中霸主种子左键（`BossPlot.plant_boss_seed()`，消耗选中种子）→ 选中喷壶左键（`water_crop`，不消耗）→ 选中肥料左键（`fertilize_crop`，消耗选中肥料）→ 选中强化核心左键（`feed_elite_core()`，只消耗选中的那枚）→ 5 秒破土（`EMERGE_DELAY=5.0`）→ 两阶段 Boss（HP3000/破绽×3/召唤等不变）；E 在整个仪式中**不推进、不消耗**（只 toast 当前 prompt）；基础核心不能投喂（左键只提示，直接调用 `feed_elite_core` 也不消耗/失败）；阶段不对 → `现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）`；未选中强化核心 → `先选中强化核心按左键投喂`；无霸主地 → `靠近霸主南瓜地 2.5m 内才能投喂强化核心`；BossPlot `boss_plots` 组（仍保留 `plots`）；提示六态逐字：EMPTY `霸主南瓜地：选中霸主种子按左键种下`、PLANTED `养育仪式 1/3：选中喷壶按左键浇水`、WATERED `养育仪式 2/3：选中肥料按左键施肥`、FERTILIZED `养育仪式 3/3：选中强化核心按左键投喂`、WAITING `仪式完成！霸主南瓜 %.1f 秒后破土…`、BOSS `霸主南瓜战进行中（HP %d/%d）`。`on_boss_defeated` 不变。
   - **F 交付与组 0→1**：仅当阿豆在 `interaction_range`（2.8m）内时生效；直接交付当前选中可交付物；成功按 value 加金币、自动选槽、`Sfx.play_recycle()`、toast `交付 %s：+%d 金（当前金币 %d）`；不暂停/不改鼠标/不开面板；空槽 → `请先选中要交付的物品（1-5 选择物品栏）`；不可交付 → `%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜）`；暂停/面板时 `secondary_interact` 返回 false 不动作；不在范围按 F 无动作、无提示、不施肥；附近有掉落物/作物按 F 仍按与阿豆距离判定。`GuideNPC` 删除 InventoryPanel/`deliver()`/旧面板互斥，`_blocking_panel_open` 只查 `shop_panel`/`result_panel`；`_ready` 防重复连接 `RunState.mushroom_delivered`；`_on_mushroom_delivered` 仅在「此前 `_group==0`、当前组==1、未暂停/无面板、玩家在气泡范围」时切组 1、句 0、显示组 1 第 1 句（`mark_guide_group_seen(1)`；阿豆不在镜头内只投影隐藏；不置 guide_met）；否则同步组/归 0/收气泡，只按未读亮「!」；已在组 1 再次卖不重复；只卖核心/作物不触发。提示逐字 `按 E 与阿豆对话 · 按 F 交付选中物品` / `按 E 继续 · 按 F 交付选中物品` / `按 E 结算 · 按 F 交付选中物品`。
   - **地块/霸主地文案**：`get_prompt` 逐字按任务 §6.4（空地/胡萝卜成长/成熟/预警/怪物；南瓜成长（选中胡萝卜种子时追加 `左键套种胡萝卜`，否则追加 `选中胡萝卜种子按左键可套种`）/成熟；混种沿用 D-019 文本）；`get_crop_status_text` 成熟南瓜改 ` · 可收获（品质 %d，价值 %d 金）`；`Plot.interact` 非收获只提示；`boss_seed` 对普通地块/无霸主地、普通种子对霸主地等按上文；旧 Q/E/F 种植/套种/投喂/施肥/切换种子/背包计数/面板文案全删。
   - **阿豆台词**：组 0 第 3 句改为 `先去采点蘑菇给我，我给你经费之后，可以去自动售货机买把草叉和喷壶，再换点种子种地。`；组 1 第 2 句改为 `种下胡萝卜种子后，可以用喷壶给它浇水，也可以施肥。`；其余 11 句不变；测试关键短语同步（删除 `按 F 施肥`）；台词仍不含基础操作键名。

5. **自动售货机（`SHOP_ITEMS` 9 项，顺序固定）**

   1. `pitchfork` 草叉 20 金 — `近战 10 伤害 / 2.2m / 0.6s；选中后按左键使用`
   2. `watering_can` 喷壶 20 金 — `给 2m 内作物浇水；选中后按左键使用`
   3. `carrot_seed` 胡萝卜种子 20 金 — `胡萝卜 ×1；10 秒成熟，5 秒窗口内可早收 45 金，否则变异；选中后按左键种植`
   4. `pumpkin_seed` 南瓜种子 30 金 — `南瓜 ×1；永不异变，成熟按品质收获 60 金起；未成熟时可套种胡萝卜；选中后按左键种植`；lock_hint `未解锁：获得基础核心后解锁`
   5. `boss_seed` 霸主种子 250 金 — `在霸主南瓜地举行破土仪式（仪式还需 1 个强化核心）；选中后按左键种下`；lock_hint `未解锁：获得强化核心后解锁`
   6. `pistol` 手枪 150 金 — `15 伤害 / 6 发 / 只能点按 / 换弹 1.2s；选中后按左键使用`
   7. `rifle` 步枪 300 金 — `15 伤害 / 30 发 / 可长按连发 / 换弹 1.6s；需 1 个基础核心（物品栏内，购买消耗）`
   8. `fertilizer` 肥料 10 金 — `选中后按左键对作物施肥：+15 品质（每株最多 2 次）`
   9. `medkit` 医疗包 30 金 — `选中后按左键使用：回复 50 HP`

   - 解锁：`pitchfork`/`watering_can` 始终可买；`pumpkin_seed`←首次获得基础核心；`boss_seed`←首次获得强化核心；其余始终可买（卖核心不重锁；reset 重锁）。
   - `buy_item` 校验顺序：未知 → `未知商品`；锁定 → lock_hint 原文；步枪先判 5 格内 base_core → 否则 `需要 1 个基础核心（放在物品栏内）才能购买步枪`；金币 → `金币不足（需要 %d 金）`；非步枪且无空槽 → `物品栏已满（5/5），无法购买（先丢弃或交付一件物品）`。全部通过：扣金币；步枪消耗 5 格内价值最低 base_core（同值任取；原 5 格满也可买）；新物品放第一个空槽；选中槽=新物品槽；emit `inventory_changed()` 一次；返回 `""`。**不检查已拥有**（可重复买）；买医疗包不再直接回血（改为物品）；买种子/工具/武器/肥料/医疗包均只入栏。成功提示沿用 `已购买：%s`。
   - `ShopPanel`：删除 `_inventory_panel_open` 与旧互斥（仅 visible/paused 守卫）；9 项顺序/文本/锁定灰显+禁用+条件提示；9 项在 1152×648 逻辑画布实测 Panel 1040×541（y 53..594，余 107 逻辑 px），不加 ScrollContainer；所有按钮单行，Message/Hint/CloseButton 不遮挡；购买后 `refresh()`；HUD 经 `inventory_changed` 在暂停中即时刷新槽位/ItemInfo/金币。

6. **HUD、`ItemIcon3D` 与视觉**

   - 删除 `Root/ToolBar`（4 槽）与整个 `Root/SeedBar`（SeedSlot/Count/SeedHint/SeedInfo）；新增 `Root/ItemBar`（HBoxContainer 底部居中，offset -250..250 × -128..-36、separation=10，逻辑 x=326..826、y=520..612），5 个 `ItemSlot1..5`（各 92×92、间隔 10、mouse_filter=IGNORE；x=326/428/530/632/734）。每槽：`Number`（常驻 1..5；相对 8,4 24×22；14px/outline 4）、`SeedBadge`（`种`；相对 58,4 28×22；仅 carrot_seed/pumpkin_seed/boss_seed 非空槽显示；mouse_filter=IGNORE）、`Icon`（ItemIcon3D 懒创建；空槽**移除并释放** Icon 与 SubViewport；同槽换物复用同一 Icon 再 `setup(new_id)`；`Icon` 始终 `move_child(icon, 0)` 位于 Number/SeedBadge 之下；5 槽最多 5 个 Icon/5 个 SubViewport）。
   - 槽位样式沿用 D-024 色值：选中（含空槽）=橙金 `Color(1, 0.88, 0.4)` 边框 2 + 略亮底；非选中非空=normal；非选中空槽=empty/dark；空槽仍显示序号；初始 5 空、第 1 格 selected。
   - 新增 `Root/ItemInfo`（Label，左下锚点；逻辑 x=16..316、y=510..604，300×94；font 14、outline 3、autowrap WORD_SMART、浅色字、mouse_filter=IGNORE）：空槽 `当前物品：空`；非空两行 `当前物品：%s` + `RunState.get_item_use_hint` 第二行（逐字：草叉 `左键：近战攻击`、喷壶 `左键：给作物浇水`、手枪 `左键：射击（15 伤害 / 6 发）`、步枪 `左键：射击（15 伤害 / 30 发）`、胡萝卜种子 `左键：种植 / 套种胡萝卜`、南瓜种子 `左键：种植南瓜`、霸主种子 `左键：在霸主南瓜地种下`、胡萝卜 `价值 45 金 · 交给阿豆（F）`、南瓜 `价值 %d 金 · 交给阿豆（F）`、蘑菇 `价值 20 金 · 交给阿豆（F）`、基础核心 `价值 %d 金 · 可买步枪 / 交给阿豆（F）`、强化核心 `价值 %d 金 · 可喂霸主南瓜 / 交给阿豆（F）`、肥料 `左键：对作物施肥（+15 品质，每株最多 2 次）`、医疗包 `左键：回复 50 HP`）。
   - `Root/Controls` 逐字：`WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`；13px、单行、不换行、居中、y=618..640；实测文本宽 576.0 ≤ 1120，不截断；无 Tab。
   - 保留原位/原样：HPBar(16..248×12..42)/HPText、TimerLabel(y=48)、Debug(y=78, F3 默认隐藏)、Prompt(顶 -172/底 -142)、AmmoInfo、GoldLabel、BossBar、CropInfo、Crosshair、Toast、HitFlash；HUD layer 10 / SpeechBubble layer 9；`SpeechBubble.BOTTOM_RESERVED=184` 不变；全部 HUD Control `mouse_filter=IGNORE`；HUD 不做鼠标交互/拖拽/点击。
   - 刷新：HUD 只订阅 `RunState.inventory_changed`（及 `health_changed`）；`_on_inventory_changed` 立即刷新 5 格/高亮/图标/角标/ItemInfo/金币（暂停中的自动售货机购买也立即生效）；金币 `_process` 兜底保留。`AmmoInfo` 由 PlayerTool 依当前选中手枪/步枪更新（`%s %d/%d`；换弹 `%s 换弹中…`；非枪械/空槽隐藏；PlayerTool 亦订阅 `inventory_changed` 在暂停时即时刷新）。
   - 只读测试接口：`get_item_slot_state(slot)`（slot 1..5；13 键：slot,item_id,item_name,empty,selected,has_icon,icon_item,icon_is_fallback,number,style,is_seed,seed_badge_visible,seed_badge_text；越界 {}；`seed_badge_text` 恒为节点文本 `种`，可见性看 `seed_badge_visible`）、`get_item_info_text()`、`get_controls_text()`；旧 `get_tool_slot_state`/`get_seed_slot_state`/`get_seed_info_text` 与旧工具栏/种子栏字段/常量全删。
   - `ItemIcon3D`：`ITEM_CONFIGS` 扩到 14 个 item_id；既有 4 武器（pitchfork .90/yaw0/exposure1.05、watering_can .86/0/1.0、pistol .88/0/1.38、rifle .88/-75°/pitch14/1.45）与 carrot(.88/yaw24/1.0)、pumpkin(.88/yaw10/0.86) 原配置不变；carrot_seed=Crops/Carrot/Carrot.glb(yaw24, fill .68, exp1.0, symbol 萝种)、pumpkin_seed=Crops/Pumpkin/Pumpkin.glb(yaw10, fill .68, exp0.86, symbol 瓜种)、boss_seed=Boss/Pumpkin/Pumpkin.glb(yaw10, fill .70, exp1.0, symbol 霸种)、fertilizer=Items/Fertilizer/FertilizerBag.glb(yaw20, fill .80, exp1.0, symbol 肥)、medkit=Items/Medkit/FirstAidKit.glb(yaw20, fill .80, exp1.0, symbol 医)；mushroom/base_core/elite_core path=""，配置存在、走 2D Fallback，符号 菇/核/强（非 `?`）；未知 item 仍 `?`；缺失 override 安全回退；11 个非空模型路径（9 个唯一 GLB + 2 复用）；每槽至多 1 个 SubViewport（256×256、透明、独立世界、正交 3/4 相机 32°/22°、灯光、AABB 投影归一、静态姿势、UPDATE_ONCE 一次性渲染、不每帧/不使用 UPDATE_ALWAYS、同 item 幂等、切换清理）。旧 6 映射/6 视口/种子缓存口径作废。
   - `ViewModel`：选中 4 个工具/武器时按原模型显示；其它/空槽隐藏；`arch_layers_test` 的 TOOL_MODELS 手枪 yaw=90 守卫保留。
   - 所有地面掉落物为 3D：`ItemPickup` 按 item_id 构建 `Visual`（GLB/蘑菇/核心内置造型/回退；种子/肥料/医疗包缩小约 0.28–0.30m，工具/武器约 0.42–0.85m；底部落地、轻微旋转、不阻挡）；核心/蘑菇 3D 表现沿用（基础青球/强化更大橙金球）；Q 丢核心/蘑菇/作物/肥料/医疗包等均可见 3D 物品。

7. **新素材（`Assets/_inbox/` 已下载；D-025 接入两件）**

   - 复制：`Assets/Models/Items/Medkit/FirstAidKit.glb` ← `Assets/_inbox/First Aid Kit by Quaternius - wP00rePSRD.glb`（Quaternius，Public domain/CC0）；探针：754 tris、3 材质（Red/Black/White）、0 贴图、0 动画、原始 AABB≈0.0037m 级（最长边≈0.0079m；由 AABB 归一）。用途：医疗包 HUD 图标 + `ItemPickup` 地面/掉落 3D 模型。
   - 复制：`Assets/Models/Items/Fertilizer/FertilizerBag.glb` ← `Assets/_inbox/Bag Open by Quaternius - rJuZexcuhU.glb`（Quaternius，Public domain/CC0）；探针：280 tris、2 材质（Bag/Bag_Inside）、0 贴图、0 动画、原始 AABB≈0.002m 级（最长边≈0.0020m；由 AABB 归一）。用途：肥料 HUD 图标 + `ItemPickup` 地面/掉落 3D 模型。
   - `Assets/_inbox/Vending Machine by J-Toastie - ZhziWexNWk.glb`（J-Toastie，CC-BY 3.0）：本轮**不接入**，不改 ShopTerminal/Level01 外观，保留 `_inbox`；ASSET_LIST 记「已下载未使用，留待 M4」；**不写入 CREDITS**。
   - CREDITS 逐件登记 First Aid Kit、Bag Open（许可=Public domain/CC0、来源 URL、日期 2026-12-15、用途、存放路径）并在「必须展示的署名」与 README 许可段补礼节性署名；无新音效/粒子（拾取/交付沿用 `Sfx.play_recycle()`）；二进制 `Assets/**` 不入 git（D-003），仅提交 CREDITS/README 文档。

8. **DevTools / `tools/dev.ps1`（仅调试/截图；带 `--shot` 时生效）**

   - 新增：`--grant-items=<item_id[=value],...>`（dev.ps1 `-GrantItems`；全部 14 种 id；value 省略用调试默认；超 5 格/未知项 WARNING 忽略不中断；全部加完后自动选中最后成功加入槽）、`--select-slot=<1..5>`（`-SelectSlot`；空槽可选；在所有授权与 `--seed`/`--tool` 之后最后覆盖）、`--drop-item`（`-DropItem`；约第 20 帧 `PlayerTool.debug_drop_item()`）、`--deliver-item`（`-DeliverItem`；约第 16 帧 `debug_deliver()`）。
   - 适配：`--grant-tools`（逐件加工具/武器，不 dedup；自动选中最后加入项）、`--give-seeds`/`--grant-seeds`（`carrot:2,pumpkin:1` 映射为对应数量种子物品；自动选中最后加入项；同义）、`--seed=<carrot|pumpkin|boss>`（选第一个对应种子槽；兼容完整 id）、`--tool=<id>`（选第一个对应工具/武器槽）、`--cores=<n>`（n 个 base_core v=150）、`--elite-cores=<n>`（n 个 elite_core v=450）、`--boss-seed`（加 boss_seed 并置 `guide_elite_core_obtained=true`；即使栏满也保留解锁标记）、`--ritual`（按 BossPlot `_ritual` 阶段补/选霸主种子→喷壶→肥料→强化核心，逐一调用 `plant_boss_seed/water_crop/fertilize_crop/feed_elite_core`，再 `debug_advance_ritual(5.1)`；补不进 WARNING 跳过；不再用旧 E/F 流程）、`--use-tool`（约第 14 帧 `debug_use_tool()` = 使用当前选中物品）。
   - 删除 `--fertilize`/`-Fertilize` 与全部旧库存/旧 E/F/旧 API 逻辑。授权严格按 CLI 参数顺序执行；随后 `--seed` → `--tool` → `--select-slot`（最后）→ `--guide-group`；每次成功 `add_item` 后自动选中该槽。保留 `--interact`(10 帧)/`--interact-count`、`--grow-plots`(12)、`--boss-telegraph`/`--boss-phase2`(16)、`--result`/`--failure`(18)、`--tutorial`/`--guide-group` 语义。全部仅带 `--shot` 生效；无 `--shot` 零副作用（不解析副作用/不应用覆盖/不帧触发/set_process(false)）。`--guide-group` 仍只置标记、不自动冒泡。
   - dev.ps1 保持 UTF-8 BOM，帮助注释/参数/Run-Shot 签名/分发同步；`-Seed`、`-Tool`、`-UseTool`、`-Harvest`、`-Cores`、`-BossSeed`、`-Ritual` 等保留并对接新流程；`-Resolution` 不变。

9. **测试与验收**

   - 测试文件仍 **15 个**、不增删；旧 3448 断言作废，按 D-025 重写/适配，删除旧交付面板/旧 Tab/旧种子栏/旧工具栏/旧库存 API 断言，不为凑旧数保留旧行为。`m5_inventory_test` 与 `m5_hud_test` 重写；`m5_tutorial_test` 重写/大改；其余适配。最终各测试断言数（Lead 最终全量，15 个测试串行通过 `tools/dev.ps1 check -Scene ... -Frames 900 -NoImport`）：m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=102、m4_boss=41、m4_result=66、m5_run_flow=121、m5_tutorial=1633、m5_inventory=1837、m5_hud=2326、arch_layers=202；合计 **7991**，0 FAIL；`check` PASS（0 project errors、1 条证书白名单噪声）。15 个测试：m1_movement、m2_growth、m2_plot、m3_combat、m3_economy、m3_coplant、m3_loop、m4_ritual、m4_boss、m4_result、m5_run_flow、m5_tutorial、m5_inventory、m5_hud、arch_layers。
   - 真实窗口探针 `Tests/_tmp/d025_window_probe`（不入 git；真实窗口 1280×720 两次 + 1920×1080 一次）：**114 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖：初始 HUD/布局/旧元素清理；真实 1–5 选格（含空槽）；真实 Tab 无任何效果；真实 F 在阿豆旁交付蘑菇（+20 金，不暂停/不改鼠标/不开面板，组 1 第 1 句气泡自动显示）；真实 E 打开商店 + 真实鼠标点击（满格拒绝、步枪扣最低价值基础核心且原满格可买、重复买步枪、暂停中 HUD/ItemInfo/金币即时刷新、5 模型图标/5 SubViewport 全部 UPDATE_ONCE、无 UPDATE_ALWAYS、AmmoInfo 只随枪械显示）；真实 F 远处无动作；真实 F 在地块旁不施肥；真实 Q 丢枪生成 ItemPickup→真实 E 拾回（保留 6 发弹药）；真实 E 拾取基础核心 135/蘑菇 20；满格 E 拾取拒绝且实体保留；真实左键种子/浇水/肥料/医疗包、真实 E 收获胡萝卜入栏；真实左键霸主仪式四步（E 不推进、基础核心拒绝、选中强化核心投喂、5s 破土 HP3000）。性能记录：FPS 约 200+（探针窗口）、draw calls 114–117、primitives 4430；5 槽图标视口数 ≤5、全部 `UPDATE_ONCE`、无 `UPDATE_ALWAYS`。
   - 验收截图 9 张（1920×1080 为主 + 1280×720 密排；已落盘 `docs/images/`，旧截图不重拍；命令见 HANDOFF/TECH_SPEC）：`m3_d025_hud_initial.png`、`m3_d025_hud_items.png`、`m3_d025_hud_values.png`、`m3_d025_hud_1280.png`、`m3_d025_new_assets.png`、`m3_d025_shop.png`、`m3_d025_drop.png`、`m3_d025_deliver.png`、`m3_d025_harvest.png`。临时探针 `Tests/_tmp/d025_new_assets_probe`、`d025_harvest_probe`、`d025_window_probe` 不入 git。
   - 提交（本地）：① `d31f442`（`feat(m3): D-025 五格实体物品栏与统一拾取/丢弃/使用/交付（RunState/玩家/地块/阿豆/商店/HUD/DevTools；含医疗包/肥料素材接入与 CREDITS/ASSET_LIST）`：代码/场景/工具 + 新素材登记）；② `8ba7c35`（`test(m3): D-025 重写物品栏与 HUD 测试并适配全量 15 测试`：15 个测试）；③ docs 交接收尾（本文件所在提交：D-025 决策、全部现行文档、9 张 `m3_d025_*` 截图与许可同步）。

10. **不做 / 待办**：不做 MainMenu/PauseMenu/音频总线/正式音频/动画大改；不加关卡/存档/联机/新武器/新作物/新配方；不接入 Vending Machine；不新下载素材；不改等级/敌人数值；不保留旧 Tab/旧面板/旧库存兼容层；旧截图不重拍；D-019 肥料（10 金/+15）仍为待试玩调参项；M4 Art Pass/用户布局未开始；M5/M6 其余（NPC 动画、Credits 页、构建打包等）未做；下一步决策编号 **D-026**。

**红线**：标题/project/exe/仓库目录名不变；只移除 Level01 的 InventoryPanel，其余节点/坐标/碰撞不动；不改 D-001~D-024 原文、`docs/audits/*`、旧截图；不 force push；不联网下载素材；旧仓只读；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM（D-006）；`Assets/**` 二进制不入 git；全部 HUD Control `mouse_filter=IGNORE`；三层架构与数值守卫不回归；所有旧称只允许出现在 DECISIONS 旧条目/D-025 取代关系/历史标注/旧审计中。


## D-026 新素材替换与「霸主核心」通关流程（D-025 增补；用户拍板，2026-12-15）

> 关联：D-019 数值 / D-023 气泡与解锁 / D-025 五格物品栏；本条目只记录 D-025 之后的增量与取代关系，D-001~D-025 原文不改。

### 1. 用户拍板（2026-12-15）

1. 接入四件新美术资源：**Mushrooms** 替换蘑菇占位建模、**Gem** 替换基础核心、**Gem Green** 替换强化核心、**Jewel** 作为新物品「霸主核心」模型；`Vending Machine` 继续不接入、不写 CREDITS、原包留 `_inbox`。
2. 「霸主核心」是**第 15 个 item_id**：`boss_core` / 名称 `霸主核心`。击败霸主南瓜后掉落 1 个；必须 **E 拾取、占 1 格、带回阿豆处按 F 交付**才能结算；交付后直接显示通关结算；它不是金币出售物（不折金币、不进自动售货机、不在金币可交付集/价值物品表）。
3. 所有非工具物品都要有第一人称手持模型（医疗包、肥料、三种种子、两种作物、蘑菇、基础核心、强化核心、霸主种子、霸主核心）；工具/武器沿用现有模型。
4. 许可按 `Assets/_inbox/SOURCE.txt` 2026-12-15 12:53 四行登记：Gem / Jewel / Mushrooms 为 **CC-BY 3.0（必须署名）**；Gem Green（Quaternius）SOURCE 无 [CC-BY] 标记，归 **Public domain / CC0（保留礼节署名）**。
5. D-025 基线原计划先推送 GitHub；本机推送因 `SEC_E_NO_CREDENTIALS` 失败，用户指示**先跳过推送、继续 D-026，推送由用户稍后处理**。因此本条目与 D-026 提交均为本地提交，未 force push、未改写历史。
6. D-026 不新增素材以外的下载、不新增音效/粒子（拾取/交付沿用 `Sfx`）；不新增关卡/存档/联机/武器/作物/数值；不改 D-001~D-025 原文、旧审计、旧截图。

### 2. 「霸主核心」物品与通关流程（取代 D-023 Q11 / D-025 阶段 4 旧流程）

- **物品定义**：`RunState.ITEM_NAMES` 增 `"boss_core": "霸主核心"`（共 **15** 个 item_id）。不在 `SHOP_ITEMS`、不在 `VALUED_ITEM_DEFAULTS`、不在 `DELIVERABLE_ITEM_IDS`；`is_valued_item("boss_core") == false`、`is_deliverable("boss_core") == false`，无金币价值；`add_item("boss_core")` 正常放第一个空槽、不堆叠，`value=-1`、`ammo=-1`，不改变任何 guide 标记；`get_item_use_hint("boss_core") == "带回阿豆（F）结算"`；拾取提示 `按 E 拾取 霸主核心`、拾取 toast `拾取 霸主核心`、丢弃 toast `丢弃 霸主核心`；E 拾取/Q 丢弃/R 清空/5 格满保留规则同其它物品。
- **左键提示（PlayerTool）**：选中 boss_core 按左键只 toast 逐字 `霸主核心：带回阿豆（F）结算`（不消耗，无其它用途）。
- **击败掉落（BossPlot.on_boss_defeated）**：保持 `boss_defeated=true`、`run_active=false`（停表）、清空地块/BOSS；**不打开 ResultPanel**；toast 逐字改为 `霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付`（旧 `回阿豆那里按 E 结算吧` 全文替换）；额外生成**恰好 1 个** `ItemPickup`，item 数据 `{item_id:"boss_core", name:"霸主核心", value:-1, ammo:-1}`，生成点靠玩家一侧约 1.6–2.4m 的可达地面（优先地块与玩家之间；无玩家/物理射线失败退回地块中心），使玩家靠近时 HUD 显示 `按 E 拾取 霸主核心` 而非地块提示。`_boss_core_spawned` 本地守卫防止 `on_boss_defeated` 重复调用掉多个核心；R 重开/场景重载随场景清空掉落物。
- **`guide_group`/「!」**：`guide_group` 仍由 `boss_defeated` 进入组 4；「!」条件保持 `not guide_met` / 当前组未读 / `boss_defeated and not boss_result_shown`；E 读最后一句会把组 4 标已读，但交付前 `!` 仍因未结算保持。**D-026 补充**：`boss_defeated and boss_result_shown` 时 `has_unread_guide_content()` 无条件返回 false，即使玩家从未按 E 与阿豆聊过（例如直接 F 交付霸主核心），交付结算后「!」必须熄灭。
- **交付前 E（boss_result_shown=false）**：在阿豆旁按 E 只显示/轮播组 4 最后一句，**绝不打开 ResultPanel**（即使气泡可见）；首次 E 置 `guide_met=true` 语义不变。气泡提示 `按 E 继续 ▸`；气泡可见时 HUD 提示 `按 E 继续 · 按 F 交付选中物品`。`GuideNPC._current_hint` / `get_prompt` 的组 4「结算」分支以 `RunState.boss_result_shown` 为闸门：未结算显示「继续」，已结算才显示「结算」。
- **F 交付霸主核心（GuideNPC.secondary_interact，先于通用金币交付判断）**：在阿豆 ≤2.8m 内（PlayerTool 判定）、当前选中槽 `boss_core`、无暂停/阻挡面板时：先确认存在 `result_panel`（缺失则 toast `结算面板未加载（场景缺少 ResultPanel）`，**不消耗核心**，返回 true）；否则移除选中的那枚霸主核心（不折金币、不加金币、不发 `交付 +N 金` toast、不触发 `mushroom_delivered`，按自动选槽规则选中下一非空槽）→ `RunState.mark_guide_group_seen(4)` → 收起气泡 → 立即 `ResultPanel.open()`（置 `boss_result_shown=true`、暂停、鼠标可见、`run_active=false`），「!」熄灭；**不需要再按 E**；最后一句未看也照样结算（组 4 视为已读）。其余金币可交付物（基础/强化核心、蘑菇、胡萝卜、南瓜）的 F 流程保持 D-025 不变；`RunState.deliver_selected_item()` 仍只处理金币可交付物。F 不在范围/暂停或面板打开：返回 false 无动作（沿用 D-025 保护）。
- **结算打开后（boss_result_shown=true）**：ESC 关闭后组 4 气泡提示恢复 `按 E 结算 ▸`、气泡可见时 HUD 提示恢复 `按 E 结算 · 按 F 交付选中物品`；E 可重看最后一句，再按 E 重新打开 ResultPanel（E 打开条件加 `RunState.boss_result_shown`；已结算过才可重开）。`boss_result_shown` 在 `reset_run()` 中重置；`boss_defeated`/阶段规则不变。
- **调试路径**：`DevTools --result` 仍可直开 ResultPanel；`--guide-group=4` 只置 `boss_defeated=true`/`run_active=false` 等标记，**不生成霸主核心、不自动结算**，也不再足以用 E 结算；`--deliver-item` 在阿豆旁且选中 boss_core 时走上面的 F 交付结算流程。正常通关验证必须走“击败→掉核心→E 拾取→阿豆旁 F 交付”。

### 3. 美术替换、模型映射与许可

- 复制（保留 `_inbox` 原包；`Assets/**` 二进制不入 git）：`Mushrooms by Danni Bittman - f35tumnmt3N.glb` → `Assets/Models/Items/Mushroom/Mushrooms.glb`；`Gem by Poly by Google - 09p9-Mnp4Sc.glb` → `Assets/Models/Items/BaseCore/Gem.glb`；`Gem Green by Quaternius - kbgiCMzdxg.glb` → `Assets/Models/Items/EliteCore/GemGreen.glb`；`Jewel by Zsky - KfOELiDp7l.glb` → `Assets/Models/Items/BossCore/Jewel.glb`。
- probe 实测：Mushrooms 1200 tris / 3 材质 / 0 贴图 / 0 动画 / 原始 AABB 约 0.64m；Gem 1126 tris / 1 材质 / 0 贴图 / 0 动画 / 原始 AABB 约 221493 单位；GemGreen 62 tris / 1 材质（Atlas）/ 1 贴图 / 0 动画 / 原始 AABB 约 0.0056m；Jewel 92 tris / 1 材质 / 0 贴图 / 0 动画 / 原始 AABB 约 5.75m。**全部按可见网格 AABB 归一，不直接用原始尺寸**。
- **Mushroom.tscn/gd**：移除场景内旧程序化 Stem/Cap 占位节点；`Visual` 运行时加载 `Mushrooms.glb`，AABB 归一到约 **0.42m**、底部贴地、Visual 轻微旋转；模型缺失/失败时程序化蘑菇回退（仅 fallback，正常运行只显示新模型）。Area3D 逻辑根、layer 2、`mushrooms`/`interactables` 组、interaction_range 2.0、E 拾取/满格行为、MushroomSpawner 规则（3 朵/8s/上限 6/避障/20 金）全部不变。
- **CorePickup.tscn/gd**：场景改为 `Visual` 节点（旧 `Mesh` 移除）；正常外观基础=`Gem.glb`（归一约 0.32m）、强化=`GemGreen.glb`（目标尺寸约 0.416m，`ELITE_SCALE=1.3`），以模型原材质为主、不强制 material_override 旧颜色；AABB 归一后居中于根（沿用原核心在根位置悬浮的手感）；模型缺失/失败时退回旧青/橙金发光球（仅 fallback）。`setup(value, kind)`、基础/强化区分、`cores`/`interactables` 组、Area3D 根、layer 2、interaction_range 2.0、E 拾取、满格保留、提示/价值/guide 标记逻辑全部不变。
- **ItemPickup.gd**：`VISUAL_CONFIGS` 扩到 **15** 项，全部为 GLB 模型路径，移除蘑菇/核心 builtin 正常路径；`mushroom`→`Items/Mushroom/Mushrooms.glb`（size 0.40）、`base_core`→`Items/BaseCore/Gem.glb`（0.32）、`elite_core`→`Items/EliteCore/GemGreen.glb`（0.42，约 1.3×）、`boss_core`→`Items/BossCore/Jewel.glb`（0.38）；AABB 归一、落地、轻微旋转、不阻挡、不自动吸附、模型缺失/未知安全 fallback 保留；boss_core 的 ItemPickup 保存 value=-1/ammo=-1。全部 15 个 item_id 均有可见 3D 表现。
- **ItemIcon3D.gd**：`ITEM_CONFIGS` 扩到 **15** 项；4 武器与 carrot/pumpkin 原配置保持；3 种子/肥料/医疗包既有配置保留；`mushroom`→`Mushrooms.glb`（yaw 18、fill .88）、`base_core`→`Gem.glb`（fill .84）、`elite_core`→`GemGreen.glb`（fill .86）、`boss_core`→`Jewel.glb`（fill .86、symbol 霸核）；这四项不再是空路径 2D 回退，但 fallback 符号 `菇`/`核`/`强`/`霸核` 保留给模型缺失/缺失 override/未知 item。透明 SubViewport 256×256、正交 3/4 相机、`UPDATE_ONCE`、懒加载/空槽释放/同槽复用/最多 5 组件 5 视口、HUD 布局/操作行/ItemInfo 位置全部沿用 D-025。
- **ViewModel.gd**：沿用 `TOOL_MODELS` 常量并扩到全部 **15** 个 item_id；现有 4 工具/武器配置不变（保留手枪 yaw=+90 的 D-020 守卫）。新增非工具 11 项映射与第一人称配置：`carrot_seed`→Carrot.glb、`pumpkin_seed`→Pumpkin.glb（普通）、`boss_seed`→Boss/Pumpkin/Pumpkin.glb、`carrot`→Carrot.glb、`pumpkin`→Pumpkin.glb（普通）、`mushroom`→Mushrooms.glb、`base_core`→Gem.glb、`elite_core`→GemGreen.glb、`boss_core`→Jewel.glb、`fertilizer`→FertilizerBag.glb、`medkit`→FirstAidKit.glb。非工具项用 `normalize`（目标 AABB 最长边米数：0.10/0.10/0.12/0.19/0.16/0.15/0.11/0.143/0.16/0.15/0.13）动态归一，并有 yaw/pitch/roll、`center`+`target_center`、`recoil=false`；`boss_core` 用 yaw 50°/pitch -15°/roll 15° 展示宝石切面。按选中 item_id 切换；空槽/未知/资源缺失隐藏且不报错；同时只保留 1 个显示模型；纯视觉、只读 `RunState`（D-008），`tool_used` 后坐力仍只作用于工具/武器（手枪/步枪 recoil=true）。
- **许可**：四件逐件登记 `Assets/Licenses/CREDITS.md`（2026-12-15；路径同 §2.1/§3）并在「必须展示的署名」与 README 许可段追加：
  - `Gem by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/09p9-Mnp4Sc)`（CC-BY 3.0，必须）
  - `Jewel by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/KfOELiDp7l)`（CC-BY 3.0，必须）
  - `Mushrooms by Danni Bittman [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/f35tumnmt3N)`（CC-BY 3.0，必须）
  - `Gem Green by Quaternius (https://poly.pizza/m/kbgiCMzdxg)`（Public domain / CC0；保留礼节署名）
- 无新音效/粒子素材；拾取/沿用现有 Sfx；`Vending Machine` 仍不接入、不登记 CREDITS。

### 4. 逐字文案（D-026 新增/修改）

- 击败提示：`霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付`
- 霸主核心：ItemInfo `当前物品：霸主核心` + 第二行 `带回阿豆（F）结算`；左键提示 `霸主核心：带回阿豆（F）结算`；拾取提示 `按 E 拾取 霸主核心`；拾取 toast `拾取 霸主核心`；丢弃 toast `丢弃 霸主核心`。
- F 不可交付列表：`%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）`
- 组 4 结算前（boss_result_shown=false）：气泡提示 `按 E 继续 ▸`；气泡可见时阿豆提示 `按 E 继续 · 按 F 交付选中物品`。
- 组 4 结算后（boss_result_shown=true）：气泡提示 `按 E 结算 ▸`；气泡可见时阿豆提示 `按 E 结算 · 按 F 交付选中物品`。
- 结算面板缺失：`结算面板未加载（场景缺少 ResultPanel）`。
- 其余 HUD 5 格/ItemInfo/Controls/阿豆其它提示/ItemIcon3D fallback 符号沿用 D-025；不新增操作键、不改操作行。

### 5. 代码改动清单

- `Scripts/autoload/RunState.gd`：boss_core 定义/提示/列表关系；`has_unread_guide_content()` 结算后无条件熄灭「!」；`reset_run()` 已重置 boss_result_shown 与 boss_core 槽位。
- `Scripts/world/GuideNPC.gd`：提示常量/不可交付列表；`get_prompt`/`_current_hint` 用 `boss_result_shown` 闸门；E 打开结算条件加 `boss_result_shown`；`secondary_interact` 新增 boss_core 结算分支（先查面板→移除核心→mark 组 4→收气泡→`open()`；缺失面板只 toast 不消耗）；金币可交付流程不变。
- `Scripts/world/BossPlot.gd`：`on_boss_defeated` 幂等掉 1 个 boss_core ItemPickup + 新 toast；落点函数（靠玩家一侧 1.6–2.4m、地面射线/净空、无玩家或失败退回地块中心）；不再打开结算。
- `Scripts/world/Mushroom.gd`/`Scenes/Props/Mushroom.tscn`、`Scripts/world/CorePickup.gd`/`Scenes/Props/CorePickup.tscn`、`Scripts/world/ItemPickup.gd`：新模型加载/AABB 归一/安全回退与 15 项视觉配置。
- `Scripts/ui/ItemIcon3D.gd`：15 配置；`Scripts/ui/ResultPanel.gd` 注释同步；`Scripts/player/PlayerTool.gd` boss_core 左键提示；`Scripts/player/ViewModel.gd` 15 配置/归一/单模型/隐藏。
- `Scripts/autoload/DevTools.gd`/`tools/dev.ps1`（文档/注释）：--grant-items 支持 15 项（boss_core 无 value 默认、value=-1）；--guide-group=4 只置标记、不生成核心、不自动结算；--deliver-item 选中 boss_core 走新 F 交付；参数语义/帧触发不变；`.ps1` 保持 UTF-8 BOM。
- 不修改 `Level01.tscn` 布局/节点坐标/碰撞；不修改商店 9 项；`Vending Machine` 不接入。

### 6. 取代/修改关系与未变项

- **D-025 的 14 个 item_id → 15 个**（新增 boss_core）；D-025 的“mushroom/base_core/elite_core 空路径 2D Fallback”“ItemPickup 蘑菇/核心内置造型”“ViewModel 仅 4 工具、非工具隐藏”均被 D-026 取代（保留 fallback 仅作缺失回退）；D-025 的 5 格物品栏、商店 9 项、选中物品左键、E 拾取/收获、Q 丢弃、F 金币交付、HUD 5 格 + ItemInfo + 操作行全部保留。
- **D-023 Q11 / D-025 阶段 4 的“击败后回阿豆 E 最后一句 → 再 E 结算”** 被 D-026 取代为：击败→掉 1 个霸主核心→E 拾取→阿豆旁 F 交付→直接结算；E 在交付前不再开结算，结算后保留 E 重看/重开；旧击败 toast 与组 4 提示条款由 §4 更新；`--result` 直开与 `--guide-group=4` 调试路径语义按 §2 调整；旧测试中相关断言删除/改写，不保留旧行为。
- **未变项**：D-019 全部数值（生长/品质/血量/伤害/评级/种子价格/作物价格/核心价值/老板 HP 3000 等）、自动售货机 9 项与解锁、武器数值/换弹、BOSS 招式/阶段、蘑菇刷新规则（3/8s/上限 6/避障/20 金）、HUD 布局/操作行/无 Tab、输入键位（WASD/Shift/Space/E/左键/1-5/Q/F/ESC/R/F3）、三层架构/纯视觉 D-008、HUD layer 10/SpeechBubble layer 9/全部 HUD Control mouse_filter=IGNORE、金币经济/商店不出售 boss_core、无新关卡/存档/联机/新武器/新作物/新数值。

### 7. 测试、真实窗口验收、截图与提交

- **测试仍 15 个文件，不增删**；D-026 重写/适配并重算断言，未沿用旧数、未保留旧行为断言。全量结果：m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=128、m5_tutorial=1774、m5_inventory=1927、m5_hud=2476、arch_layers=458；合计 **8654 断言、0 FAIL、15/15 PASS**；`check` PASS（0 project errors、1 条证书白名单噪声）。
- 重点：`m5_tutorial_test` 阶段 4 重写（掉核心/无结算/新 toast/`!`/交付前 E 不结算/“继续”提示/F 立即结算/不折金币/ESC 后重看重开/未看最后一句也可交付/F 距离暂停面板保护/`--guide-group` 不再能结算）；`m5_inventory_test` 15 项/boss_core 拾取/满格/丢弃/价值/非金币交付/缺失面板；`m5_hud_test` 15 配置/4 新 3D 模型图标/5 视口全 UPDATE_ONCE/新 toast 单行宽度；`arch_layers_test` ViewModel 15 配置与实际切换、Mushroom/CorePickup/ItemPickup/GuideNPC/BossPlot 新契约；`m4_*`/`m5_run_flow`/`m3_*` 等最小适配并保留原数值/经济/战斗断言。
- 真实窗口探针 `Tests/_tmp/d026_window_probe`（不入 git；1280×720 与 1920×1080 真实窗口、真实键鼠）：**1280×720：121 checks / 0 failed；1920×1080：121 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。perf（1280×720 探针窗口，5 个新模型 HUD 图标 + 选中医疗包）：1280×720：avg_fps 300.0 / Engine fps 119 / draw calls 123 / primitives 5130；1920×1080：avg_fps 300.0 / Engine fps 139 / draw calls 121 / primitives 5130；活动粒子 0（不同会话 Engine fps 瞬时值 95–139 波动；draw calls 123、primitives 5130、活动粒子 0；5 SubViewport 全部 UPDATE_ONCE/无 UPDATE_ALWAYS）。覆盖：新模型真实加载、世界蘑菇/CorePickup 模型、HUD 5 图标、ViewModel 全部 11 非工具物品实切 + 空槽隐藏；Boss 全程真实左键仪式/击败掉核心/满格 E 失败/E 拾取/交付前 E/真实 F 立即结算/`!` 熄灭/ESC 后 E 重看重开；真实商店点击购买/种植浇水施肥医疗包/收获/Q 丢弃 E 拾回/F 蘑菇组 0→1；`--guide-group=4` 调试路径；性能与视口预算。
- 验收截图 7 张（新拍，已落盘 `docs/images/`；旧 `m3_d025_*` 等保留历史不重拍）：`m3_d026_mushrooms.png`（1920×1080，世界新蘑菇 + E 拾取提示 + HUD 蘑菇 3D 图标）、`m3_d026_cores.png`（1920×1080，Gem/GemGreen 核心拾取物 + HUD 3D 原子图标 + 手持 Gem）、`m3_d026_hold_medkit.png`（1920×1080，第一人称医疗包 + ItemInfo）、`m3_d026_hold_fertilizer.png`（1280×720，第一人称肥料 + ItemInfo）、`m3_d026_boss_core_drop.png`（1920×1080，击败后新 toast + Jewel 掉落 + `按 E 拾取 霸主核心` + 无 ResultPanel）、`m3_d026_boss_final_line.png`（1920×1080，阿豆组 4 最后一句 + `按 E 继续 ▸` + 选中霸主核心 HUD/手持 Jewel）、`m3_d026_boss_settle.png`（1920×1080，F 交付后直接 ResultPanel）。命令/探针见 HANDOFF/TECH_SPEC。
- 提交（本地，默认不推送；D-025 基线未从本环境推送，待用户处理）：① `3c81cf4`（feat(m3): D-026 新素材替换（蘑菇/Gem/GemGreen/Jewel）、全物品手持模型与霸主核心通关流程）；② `292b094`（test(m3): D-026 适配物品/HUD/ViewModel/Boss 流程测试并重算全量断言）；③ docs 交接收尾（本条目所在提交：DECISIONS/README/TECH_SPEC/HANDOFF/NEXT_SESSION_PROMPT/VS_PLAN/ARCH_LAYERS/ASSET_LIST/CREDITS 与 7 张 `m3_d026_*` 截图）。
- 下一步：**D-027** 待用户试玩 D-026 反馈；M4 Art Pass/环境套件/自动售货机外观（Vending Machine 未接入）等仍待用户授权。

## D-027 自动售货机外观接入 Vending Machine（2026-12-15，用户请求）

> 关联：D-008 三层拆分 / D-025 五格物品栏与自动售货机 9 项 / D-026 新素材；本条目只记录 Vending Machine 外观接入，D-001~D-026 原文不改。

### 1. 用户请求与范围

1. 用户请求（2026-12-15）：**“我下载了vendingmachine的美术资源，把它加载到商店上。”**
2. 本轮只做**自动售货机世界外观**：`Scenes/Props/ShopTerminal.tscn` + `Scripts/world/ShopTerminal.gd` 加载 `VendingMachine.glb`；不重做 `ShopPanel` UI，不改 9 项商品/顺序/价格/解锁/步枪核心规则、不改金币/交互距离/键位/提示文案、不改 `Body/Shape` 碰撞、不改 Level01 布局与节点坐标。
3. 这取代 D-025 Q13 与 D-026 中「Vending Machine 本轮/继续不接入、不写 CREDITS」的**当时状态**（旧条目原文不改；D-027 起该素材已接入并登记）。不改 D-026 的霸主核心/新素材/手持/HUD 规则。
4. 不新增测试文件、不改测试文件数（仍 15 个）；不新增关卡/存档/联机/武器/作物/数值；不联网下载素材；二进制素材不入 git。

### 2. 素材与许可

- 源：`Assets/_inbox/Vending Machine by J-Toastie - ZhziWexNWk.glb`（原始包保留在 `_inbox`）；复制到 `Assets/Models/Props/VendingMachine/VendingMachine.glb`（本地，不入 git）。
- `SOURCE.txt` 原文：`Vending Machine by J-Toastie [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/ZhziWexNWk)` → **J-Toastie / CC-BY 3.0（必须署名）**；D-027 已登记 `Assets/Licenses/CREDITS.md`、README 与 `ASSET_LIST.md`，并加入必须展示的署名原文。
- 探针（`tools/probe_glb.gd`）：`PackedScene`；2 个网格节点；5 surfaces、2383 triangles；4 材质（`VendingMachine_Albedo` / `Metal` / `Numbers` / `Black`）；1 贴图；0 动画。未修改模型，仅运行时缩放/朝向。
- 原始世界 AABB（含 GLB 节点变换）约 **2.172 × 3.212 × 1.087m**；运行时按网格 AABB 高度归一到 **2.0m**（与旧黄色长方体占位高度一致），底部 y=0、水平居中原点；归一后未旋转 footprint 约 1.352 × 0.677m；正面（模型局部 +Z）绕 Y 旋转 **-63.4°**，朝向 Level01 玩家出生点方向 `(0,1.05,13)`；旋转后的世界包围盒约 1.211 × 2.0 × 1.512m。
- 旧外观回退：旧黄色长方体（`0.8×2.0×0.4`、中心 y=1）在模型缺失/load 失败时由 `_build_fallback_visual()` 运行时构建；正常环境不显示，旧场景节点 `Mesh`/`BoxMesh` 已移除；干净 clone 无 Assets 仍安全启动。
- `_inbox` 当前全部原始包均已登记/接入；原候选 Vending Machine 不再列为「待评估」。

### 3. 实现（`Scenes/Props/ShopTerminal.tscn` / `Scripts/world/ShopTerminal.gd`）

- 场景：根 `Node3D`（脚本不变）+ `Visual`（Node3D，空容器）+ `Body`（StaticBody3D）+ `Shape`（CollisionShape3D，BoxShape3D `0.8×2.0×0.4`、位置 y=1）；移除旧 `Mesh`/`Mesh_shop`/`Mat_shop`。原碰撞层/位置/尺寸/交互距离不变。
- `ShopTerminal.gd`：
  - 常量 `MODEL_PATH`（`res://Assets/Models/Props/VendingMachine/VendingMachine.glb`）、`TARGET_HEIGHT=2.0`、`MODEL_YAW_DEGREES=-63.4`、`FALLBACK_SIZE=(0.8,2.0,0.4)`、`FALLBACK_COLOR`。
  - `_ready()` 保留原提示设置（`自动售货机：按 E 打开（购买种子/武器/补给）`）并 `_build_visual()`；`interact()` 逻辑完全不变（查找 `shop_panel` → `open()`，缺失仍 toast）。
  - `_try_load_model()`：`ResourceLoader.exists` + `load` + `instantiate` + 类型检查，任何失败返回 null；`_collect_mesh_aabb()` 合并所有可见 MeshInstance3D 的 AABB（含节点变换）→ `_attach_normalized()` 用枢轴 `Visual/Model` 做高度归一、底部贴 y=0、水平居中；`content.rotation_degrees.y = -63.4`。统一在 `Visual` 下运行时构建，不把 GLB 写入 `.tscn`（D-003）。
  - 缺失/加载失败 → `_build_fallback_visual()` 建 `FallbackBox`；`_visual_mode` 供只读查询（`model`/`fallback`），`_model_path_loaded` 记录实际模型路径；公开只读测试接口 `get_visual_mode()` / `get_model_path()` / `is_visual_fallback()` / `get_visual_node()`。
  - `_build_visual(path_override="")` 支持测试/调试注入缺失路径；正常 `_ready()` 不传 override。
- 视觉朝向只影响 `Visual/Model`，不改根/碰撞/Level01 transform；玩家靠近时提示仍为 `自动售货机：按 E 打开（购买种子/武器/补给）`，E 仍打开原 9 项面板。

### 4. 测试与验收

- 测试文件仍 **15 个，不增删**。`arch_layers_test` 新增 `ShopTerminal` 契约（+38 断言，458→**496**）：逻辑根 Interactable/组/提示逐字；旧 Mesh/BoxMesh 移除；Body/Shape 尺寸/位置/阻挡保留；模型路径/常量/存在性；`Visual/Model` 与至少 2 个网格；AABB 高度≈2.0m、底部 y≈0、水平居中、水平包围盒合理；模型缺失注入→fallback 模式/FallbackBox 尺寸/Yellow Box/Visual 无碰撞；重建恢复模型；运行时安全加载与 `interact()` 仍打开 `shop_panel`。`HISTORY_MARKERS` 增 `D-027`（文档扫描）。
- 全量 15 测试：**15/15 PASS、断言总数 8692、0 FAIL**（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=128、m5_tutorial=1774、m5_inventory=1927、m5_hud=2476、arch_layers=496）；`check` PASS（0 project errors、1 条证书噪声）。D-026 的 8654 与 D-025 的 7991 均仅历史。
- 真实窗口探针 `Tests/_tmp/d027_shop_probe`（不入 git）：**1280×720：29 checks / 0 failed；1920×1080：29 checks / 0 failed**；真实键鼠验证：Level01 中 ShopTerminal 位置/模型模式/模型路径/模型网格/材质数/AABB 高度/底部/居中、Body/Shape 不变、HUD 提示逐字、真实 E 打开 9 项 ShopPanel（暂停、鼠标可见）、真实 ESC 关闭（恢复未暂停/鼠标捕获）、缺失模型路径 → fallback + FallbackBox 尺寸/位置 + 无碰撞、重建恢复模型；日志仅证书白名单噪声、0 SCRIPT ERROR。
- 验收截图 2 张（`docs/images/`）：`m3_d027_shop_terminal.png`（1920×1080，玩家在 `(0.6,1.05,13.7)`、Yaw -39.4、Pitch -19 看向自动售货机；Vending Machine 正面 + 提示 `自动售货机：按 E 打开（购买种子/武器/补给）`）、`m3_d027_shop_terminal_1280.png`（1280×720，同视角缩放验证）。旧截图不重拍。
- 提交（本地，默认不推送；D-025/D-026 基线尚未从本环境推送，待用户处理）：① `e00f16e`（feat(m3): D-027 接入自动售货机 Vending Machine 外观）；② `b34868e`（test(m3): D-027 增加 ShopTerminal 模型/回退契约测试）；③ docs 交接收尾（本条目所在提交）。

### 5. 未变项 / 待办

- 未变：自动售货机 9 项（草叉 20 / 喷壶 20 / 胡萝卜种子 20 / 南瓜种子 30 / 霸主种子 250 / 手枪 150 / 步枪 300 / 肥料 10 / 医疗包 30）、顺序/解锁/步枪核心/满格/重复购买规则、`ShopPanel` UI 与 `shop_panel` 组、E 提示、`Body/Shape` 碰撞、Level01 位置 `(2,0,12)`、D-026 全物品/手持/霸主核心规则、D-019 数值、D-025 HUD/物品栏、无 Tab/无旧面板。
- 待办：用户实机试玩 D-027 外观与朝向（如需调整只改 `ShopTerminal.gd` 的 `TARGET_HEIGHT` / `MODEL_YAW_DEGREES` 或模型缩放，不改碰撞/布局）；D-028 待用户任务；D-025/D-026/D-027 提交的 GitHub 推送由用户自行处理（不 force push）。

## D-028 用现有物块重排 Level01 布局与永久取消环境套件（用户亲手设计，2026-12-15）

> 关联：D-009 布局由用户亲手设计 / D-008 三层拆分 / D-019 数值 / D-023 气泡与解锁 / D-025 五格物品栏 / D-026 新素材与霸主核心 / D-027 自动售货机外观。本条目只记录 D-028 增量，D-001~D-027 原文、旧审计、旧截图不改。

### 1. 用户拍板（2026-12-15）

1. **Level01 最终布局即工作区版本**：删除 `Geometry/CoverA`、`CoverB`、`CoverC`、`CoverD`、`CoverE`、`CoverF`，只保留 `CoverG`（`(-3, 0.3, 11)`）；`BossPlot` 移到 `(4.8138185, 0, 0)`；`ShopTerminal` 移到 `(-5.269635, 0, 10.200746)`；其余节点不动。最终基线：`Player (0,1.05,13)`（初始 yaw 0，朝 -Z）、`Plot01 (-10,0,-3)`、`Plot02 (-6,0,-3)`、`Plot03 (-10,0,1)`、`Plot04 (-6,0,1)`、`BossPlot (4.8138185,0,0)`、`CrashedShip (-5.8,0,13)`、`GuideNPC (-1.8,0,11.9)`、`CoverG (-3,0.3,11)`；四墙、`PlatformA/B`、`StepA/B` 不变。
2. **售货机朝向**：背靠飞船「瓜豆号」，正面与玩家初始朝向相同（世界 **-Z**）；`ShopTerminal.gd` 的 `MODEL_YAW_DEGREES` 改为 **180.0**，取消 D-027 的 `-63.4`；**不要**改成自动面向玩家/出生点，也不要改回 -63.4。
3. **D-028 独立提交**：布局变更不能混进 D-027；D-027 已按原基准独立提交（feat `e00f16e`、test `b34868e`、docs `7bd12f8`）。
4. **补回 `Level01/Props/BossPlot` 的 `plot_id = "boss"`**：仅补回场景覆盖值；`BossPlot.gd` 未新增 `plot_id` 属性（不动其它脚本），测试验证 Level01.tscn 的 BossPlot 节点块包含该行。`BossPlot.gd` 仍 `extends Interactable`，不改变行为/碰撞/组/节点。
5. **环境套件永久取消**：以后都不加环境套件；同时取消 HDRI、不导入新美术素材；**永久取消，不是暂缓**。只用现有灰盒物块和已接入 Prop；`Scenes/World/LevelArtRoot.tscn` 保留为未使用历史文件，不实例化。此前 `ASSET_LIST` / `ENVIRONMENT_SLOTS` / `VS_PLAN` 的环境套件 P0、HDRI M4 计划全部作废；`CREDITS` 无新素材、不变。
6. **未变项**：D-019 数值、D-025 5 格物品栏与 HUD、D-026 15 item_id/霸主核心/全物品手持、D-027 自动售货机模型/许可/9 项商品面板、碰撞语义、交互距离、键位、文案；不新增关卡/存档/联机/武器/作物/数值；不新增/删除测试文件（仍 15 个）；不导入新素材。
7. **project.godot**：编辑器重排 InputEventKey 序列化仅为格式噪声，已还原，**不提交**；`Level01.tscn` 保留编辑器写入的 `uid` 与每节点 `unique_id`，不重排整个场景。

### 2. 实现

- **`Scenes/World/Level01.tscn`**：保留用户最终布局（删 CoverA–F、留 CoverG、BossPlot/ShopTerminal 新位置），在 `Props/BossPlot` 实例补回 `plot_id = "boss"`。未移动任何其它节点，未改碰撞/几何/脚本/组；未重排场景（保留编辑器格式）。`project.godot` 的格式改动已 `git restore`，不进提交。
- **`Scripts/world/ShopTerminal.gd`**：`const MODEL_YAW_DEGREES := 180.0`；同步注释为 D-028 新位置/背靠飞船/正面 -Z（删除 D-027 的 (2,0,12)/朝出生点/-63.4 说明）。`MODEL_PATH`、`TARGET_HEIGHT=2.0`、AABB 归一/贴地/居中、缺失回退黄色长方体、`Body/Shape`、交互与 9 项面板逻辑全部不变。180° 下实测 AABB 1.353×0.677m（未旋转 footprint；高度 2.0m），仍满足 2.0m 高度/底 y=0/居中。
- **D-027 历史值**：D-027 的 ShopTerminal 位置 `(2,0,12)`、朝向 `-63.4°` 与两张 `m3_d027_*` 截图所依据的位置仅属于 D-027 历史；由 D-028 取代，旧条目原文保留。D-028 的 `ShopTerminal` 正面朝 -Z、背面朝 +Z（飞船方向）。

### 3. 测试与验收

- **测试文件仍 15 个，不增不删**：
  - `Tests/m5_tutorial_test.gd`：Level01 六条旧坐标断言更新为 D-028 最终基线（Player、ShopTerminal、Plot01、BossPlot、CrashedShip、GuideNPC；标签改为“D-028 baseline”）；新增 Plot02/Plot03/Plot04 坐标（3 条）、BossPlot `plot_id="boss"`（1 条，Level01.tscn 节点块源断言）、CoverG 存在（1 条，含 (-3,0.3,11) 位置）、CoverA–CoverF 不存在（1 条聚合）；0 失败，1780 断言。
  - `Tests/arch_layers_test.gd`：ShopTerminal 常量断言改为 `MODEL_YAW_DEGREES=180`；新增 1 条实际模型内容 `rotation_degrees.y≈180°` 断言；AABB 标签改为“含 180° 朝向投影”，水平范围按实测 1.353×0.677m；0 失败，497 断言。
  - 其余 13 个测试不改断言语义，但按 D-028 布局全量回归；`m3_economy_test` 障碍数（4 墙 + 2 高台 + 2 台阶 + CoverG = 9）与可刷点 >40 通过；`m1_movement_test` 的 Level01 加载/出生点落地通过。
- **全量 15 测试**：**15/15 PASS、断言总数 8699、0 FAIL**（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=128、m5_tutorial=1780、m5_inventory=1927、m5_hud=2476、arch_layers=497）；`check` PASS（0 project errors、1 条证书白名单噪声）。D-027 的 8692、D-026 的 8654、D-025 的 7991 均为历史。
- **真实窗口验收**：探针 `Tests/_tmp/d028_layout_probe`（不入 git）：**1280×720：146 checks / 0 failed；1920×1080：146 checks / 0 failed**。覆盖：九处最终坐标/CoverA–F 缺失/CoverG/BossPlot `plot_id` 源断言；开局蘑菇真实 3 朵且不在障碍；ShopTerminal 模型模式/路径/实际 180°/AABB 高度 2.0m/底 y=0/居中/Body/Shape 不变；新位置真实 E 打开 9 项 ShopPanel + 真实 ESC；出生点→阿豆开场气泡/E；新 BossPlot 位置提示与真实左键仪式→击败掉核→E 拾取→交付前 E 不结算→F 立即结算→ESC 后 E 重看/重开；旧功能回归（1-5/E/左键/Q/F/商店/农务等）；日志仅证书白名单噪声、0 SCRIPT ERROR。perf：1280×720 avg_fps 300.0 / Engine fps 136 / draw_calls 115 / primitives 5034；1920×1080 avg_fps 300.0 / Engine fps 102 / draw_calls 113 / primitives 5034；活动粒子 0；5 图标/5 SubViewport 全 `UPDATE_ONCE`。
- **验收截图（4 张，1920×1080，新拍；旧图不重拍）**：`m4_d028_layout_overview.png`（Level01 内置 OverviewCamera 俯视总览；临时探针隐藏 HUD/SpeechBubble、停用 spawner 以清除遮挡；四块田、BossPlot、CoverG、飞船旁售货机）、`m4_d028_spawn_view.png`（站在出生点后约 1.5m 的第一人称，`-PlayerPos "0,1.05,14.5" -Yaw 55 -Pitch -8`，阿豆/飞船/售货机/田可见）、`m4_d028_shop_front.png`（`-PlayerPos "-5.27,1.05,7.2" -Yaw 180 -Pitch -8`，售货机正面朝 -Z、背后是飞船）、`m4_d028_boss_arena.png`（`-PlayerPos "4.81,1.05,4.5" -Yaw 0 -Pitch -15`，开阔 Boss 场）。`m3_d027_*`、`m3_d026_*`、`m3_d025_*` 及更早截图保留历史。
- **提交（本地，不 push）**：D-027：`e00f16e`（feat）；`b34868e`（test）；`7bd12f8`（docs）。D-028：`7025af0`（feat(m4)）；`bec0ca4`（test(m4)）；docs 交接收尾（本条目所在提交）。`project.godot` 未提交；D-028 提交不含 D-027 文件。

### 4. 未变项 / 取代关系 / 待办

- **取代关系**：D-027 的“Level01 位置 (2,0,12) 不变 / `MODEL_YAW_DEGREES=-63.4` 朝出生点 / D-027 两张截图所依据位置”由 D-028 取代；D-025/D-026/D-027 时代锁定的 Level01 旧坐标断言由 D-028 新基线取代；`ENVIRONMENT_SLOTS` / `ASSET_LIST` / `VS_PLAN` 的“环境套件 P0 待下载 / HDRI M4”计划作废（永久取消）；`D-009` 用户亲手设计布局不变，本次即其落地。
- **未变**：D-019/D-025/D-026/D-027 玩法、数值、15 item_id、霸主核心流程、商店 9 项、HUD、碰撞语义、交互距离、键位、提示、素材与许可（CREDITS 不变）；无新素材；15 个测试文件不增删。
- **注意**：`BossPlot.gd` 未导出 `plot_id`，该场景覆盖值当前无运行时消费者；按用户要求仅补回场景值并做 Level01.tscn 源断言，不改脚本。`Scenes/World/LevelArtRoot.tscn` 保留但未使用/未实例化；环境套件与 HDRI 永久取消，`_inbox` 不再导入新美术素材。
- **待办**：用户实机检查最终布局与售货机朝向；D-029 待用户任务；GitHub 推送由用户自行处理（不 force push、不改写历史）。**下一步决策编号 D-029**。

## D-029 游戏外壳：MainMenu / PauseMenu / 设置 / 操作说明 / 制作名单 + 音频总线（用户拍板，2026-12-15）

> 关联：D-009 主场景布局 / D-019 数值 / D-025 HUD 与 5 格物品栏 / D-026 霸主核心通关 / D-027 自动售货机外观 / D-028 最终布局与环境套件永久取消。本条目只记录 D-029 增量，D-001~D-028 原文、旧审计、旧截图不改。

### 1. 用户拍板（2026-12-15）

1. **M4 关闭（缩减范围）**：布局已由用户在编辑器亲手定稿（D-028）；光照/雾/后处理**跳过/不做**，保留现有 WorldEnvironment/Sun/glow；环境套件/HDRI 仍永久取消，以后也不加。
2. **M5 第一个任务 = 游戏外壳**：MainMenu、PauseMenu、Settings、操作说明（Controls）、制作名单（Credits）。
3. **启动流程**：MainMenu 作为项目主场景；保留 `--shot`/开发直进 Level01 的旁路，不破坏现有截图/测试/探针流程。
4. **本轮只搭音频系统**：`default_bus_layout.tres`（Master/Music/SFX 三条总线）+ 音量设置 + Sfx 走 SFX 总线；**不下载/不接入正式音效或音乐**（占位 SFX 继续用；Music 总线先留空，素材以后由用户提供）。
5. **设置只做**：Master/Music/SFX 音量滑条、全屏开关、操作说明；鼠标灵敏度/画质/语言/存档等不做。
6. **决策编号 D-029**；不改 D-019/D-025/D-026/D-027/D-028 玩法数值、15 item_id、霸主核心流程、商店 9 项、HUD 布局/文案、键位（ESC 语义由新外壳接管）、交互距离、Level01 布局；不加新关卡/存档/联机/武器/作物/数值；测试文件仍 15 个。
7. 已知 D-027 已提交（feat `e00f16e`、test `b34868e`、docs `7bd12f8`）且 D-028 已提交（feat `7025af0`、test `bec0ca4`、docs `f6cee95`），D-029 在其之后另做独立 feat/test/docs 提交。

### 2. 实现

- **启动/主场景**：`project.godot` 的 `run/main_scene` 改为 `res://Scenes/UI/MainMenu.tscn`，`[autoload]` 追加 `GameSettings="*res://Scripts/autoload/GameSettings.gd"`；InputEvent 序列化未重排。正常启动 MainMenu（鼠标可见）；开始游戏 = `RunState.reset_run()` → 取消暂停 → `change_scene_to_file("res://Scenes/World/Level01.tscn")`，由 Player 捕获鼠标。
- **新增场景/脚本**：`Scenes/UI/MainMenu.tscn`/`Scripts/ui/MainMenu.gd`、`Scenes/UI/PauseMenu.tscn`/`Scripts/ui/PauseMenu.gd`、`Scenes/UI/{SettingsPanel,ControlsPanel,CreditsPanel}.tscn` + 对应脚本、`Scripts/autoload/GameSettings.gd`、工程根 `default_bus_layout.tres`；新增 `.gd.uid` 随脚本入库；无二进制/新素材/新字体。`Level01.tscn` 根下只追加 `PauseMenu` 实例（ext_resource），D-028 锁定的坐标/几何/其它节点不动。
- **MainMenu**：CanvasLayer layer 40、`main_menu` 组；Root/Title 逐字 `Sow Melons, Reap Beans!`；按钮 `开始游戏`/`设置`/`操作说明`/`制作名单`/`退出游戏`；三个共享子面板默认隐藏并位于 Root 最后，打开时盖住菜单内容（菜单标题/按钮隐藏）；子面板不暂停/不改鼠标；主菜单根 ESC 不做任何事；ESC 仅在子面板可见时关闭并 `set_input_as_handled`。
- **PauseMenu**：CanvasLayer layer 40、`pause_menu` 组、`process_mode=ALWAYS`、初始隐藏；Root/Title `已暂停`、Hint `按 ESC 继续`；按钮 `继续游戏`/`设置`/`操作说明`/`制作名单`/`返回主菜单`/`退出游戏`；三个共享子面板实例位于 Root 下。`open()` 在已可见/树已暂停/有可见的 `shop_panel` 或 `result_panel` 时拒绝；成功时关闭子面板、显示菜单内容、暂停、鼠标可见。`close()` 关闭子面板、隐藏、取消暂停、鼠标捕获。`return_to_main_menu()` 关闭子面板、隐藏、取消暂停、鼠标可见、`RunState.reset_run()`、切回 MainMenu；`quit_game()` 退出。子面板在暂停树中因 process_mode 继承 ALWAYS 仍可交互。
- **ESC 优先级（PauseMenu._unhandled_input）**：① 本菜单可见：子面板可见 → 关闭子面板；否则 `close()`；两种情况都 `set_input_as_handled()`。② 本菜单不可见：`get_tree().paused` 为真 → 直接 return，不处理/不标记（ShopPanel/ResultPanel/失败面板自行处理）；存在可见的 `shop_panel`/`result_panel` → 直接 return；否则 `open()` 并标记。删除 `PlayerController._unhandled_input` 的临时 ESC 鼠标切换分支（注释一并删除），保留鼠标视角；失败面板仍不可 ESC 关闭，通关面板/自动售货机面板 ESC 行为不变。
- **共享面板**：SettingsPanel/ControlsPanel/CreditsPanel 均为全屏 Control 根、初始隐藏、`mouse_filter=STOP`，不自行暂停/恢复/改鼠标、不处理 ESC（由父菜单统一处理）；名称精确：SettingsPanel（Title、MasterSlider/MasterValue、MusicSlider/MusicValue、SfxSlider/SfxValue、FullscreenToggle、ResetButton、BackButton；滑条 0..100 step 1；标签逐字 `主音量：%d%%`/`音乐音量：%d%%`/`音效音量：%d%%`；`全屏`/`恢复默认`/`返回`）、ControlsPanel（Title、ControlsText、BackButton；12 行操作说明逐字）、CreditsPanel（Title、CreditsText、BackButton；可滚动；CREDITS.md 全部 18 条必须展示署名逐字）。设置面板只调用 GameSettings；HUD 底部操作行保持 D-025 原文。
- **GameSettings**：默认 Master/Music/SFX=1.0、fullscreen=false；`user://settings.cfg` 保存 `audio/{master,music,sfx}` 与 `display/fullscreen`；`_ready` 读取并应用；缺失/非法值回默认并钳制 0..1；API `get_volume_linear`/`set_volume_linear`/`get_fullscreen`/`set_fullscreen`/`reset_to_defaults`/`load_settings`/`save_settings`；音量立即 `AudioServer.set_bus_volume_db`（0 用 clampf 0.0001 下限，避免 -inf/NaN）；全屏在 headless 只记录偏好、真实窗口才调用 `DisplayServer.window_set_mode`；`reset_to_defaults` 立即应用并存盘。设置文件是配置，不是游戏存档。
- **音频**：`default_bus_layout.tres` 总线顺序 Master(0)/Music(1)/SFX(2)，Music/SFX send 到 Master，无效果器；`Sfx.gd` 的 6 个池播放器全部 `bus="SFX"`；4 个占位音效/音量/池/未知名警告不变；不新增音频文件、正式素材或音乐播放器。
- **DevTools/dev.ps1**：新增只读 `is_shot_mode()`/`should_skip_menu()`；解析 `--keep-menu`、`--open-menu=<pause|settings|controls|credits>`（均仅 `--shot` 生效；未知值/无 pause_menu 时 WARNING 跳过；有 pause-menu 时第 8 帧打开 PauseMenu 及子面板）。主菜单等待：`--shot` 且当前场景在 `main_menu` 组且未传 `--keep-menu` 时，不累加 `_frame_count`、不应用开发覆盖、不打印覆盖相关 ERROR；Level01 成为当前场景并 ready 后才应用覆盖并开始计数；`--keep-menu` 保留菜单且不应用开发覆盖、帧计数/截图照常；`-Scene` 探针场景行为保持；`_apply_dev_overrides()` 仍可直接调用。MainMenu 自动旁路把换场景延后到场景树安全时机（修复 `_ready` 中直接 change_scene 的 remove_child busy 错误）。`dev.ps1` 新增 `-KeepMenu`/`-OpenMenu` 与帮助，保持 UTF-8 BOM。
- **未变**：D-019/D-025/D-026/D-027/D-028 的玩法、数值、15 个 item_id、自动售货机 9 项、霸主核心流程、HUD 布局/操作行、键位（除 ESC 由暂停菜单接管）、交互距离、碰撞、模型/回退、布局/售货机朝向/plot_id；无新关卡/存档/联机/武器/作物/数值；测试文件仍 15 个；环境套件/HDRI 不恢复；`LevelArtRoot.tscn` 不实例化。

### 3. 测试与验收

- **测试文件仍 15 个，不增删**。D-029 新增/适配：
  - `Tests/arch_layers_test.gd`（497→**675**）：MainMenu/PauseMenu/共享面板场景与类型/layer/组/process_mode/逐字文本、Level01 的 PauseMenu 实例（源断言 + m5_tutorial 实例断言）、CREDITS.md 18 条逐条、音频总线与 Sfx 池全部 SFX、GameSettings autoload/API/默认/clamp/保存/清理、PlayerController 去临时 ESC 分支、DevTools/dev.ps1 新参数、project.godot 主场景/autoload。
  - `Tests/m5_run_flow_test.gd`（128→**220**）：PauseMenu open/close/已暂停拒绝、真实子面板与 ESC 优先级辅助路径、ShopPanel/ResultPanel 阻挡、MainMenu 打开/关闭共享面板、SettingsPanel 真实滑条/全屏/恢复默认/刷新/保存、Controls 12 行、Credits 打开/关闭、测试清理（暂停/RunState/GameSettings/删除 settings.cfg）。
  - `Tests/m5_hud_test.gd`（2476→**2478**）：project.godot 主场景 MainMenu 与 GameSettings autoload；HUD 布局/Controls 逐字回归继续通过。
  - `Tests/m5_tutorial_test.gd`（1780→**1802**）：HISTORY_MARKERS 加 `D-029`；DevTools 新方法/默认/源码守卫；Level01 PauseMenu 实例（隐藏/layer 40/ALWAYS/共享面板）；文档扫描通过。
  - 其余 11 个测试文件不改断言语义但全量回归；未保留被取代的旧断言。
- **全量 15 测试**：**15/15 PASS、断言总数 8993、0 FAIL**（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=220、m5_tutorial=1802、m5_inventory=1927、m5_hud=2478、arch_layers=675）；`check` PASS（0 project errors、1 条证书白名单噪声）。D-028 的 8699、D-027 的 8692 等仅历史。
- **真实窗口验收**：探针 `Tests/_tmp/d029_menu_probe`（不入 git，持久根驱动 + 真实鼠标/键盘）：**1280×720：89 checks / 0 failed；1920×1080：89 checks / 0 failed**。覆盖 MainMenu 标题/按钮/真实点击开始→Level01 未暂停/鼠标捕获/真实 W 可移动；真实 ESC 开/关暂停、继续按钮；设置三路真实滑条/AudioServer dB/GameSettings 一致、全屏开/关恢复、恢复默认、操作说明 12 行、制作名单 18 条；子面板/ShopPanel/失败面板 ESC 优先级、R 重开、暂停→返回主菜单；5 HUD 图标/5 SubViewport 全 `UPDATE_ONCE`；日志仅证书白名单噪声、0 SCRIPT ERROR。perf：1280×720 avg_fps 322.6 / Engine fps 107 / draw_calls 130 / primitives 23506；1920×1080 avg_fps 326.1 / Engine fps 115 / draw_calls 130 / primitives 24082；活动粒子 0。
- **旧命令回归**：不传 `-KeepMenu` 的旧 D-026（`boss_core` 交付结算）与 D-028 截图命令（不带 `-Scene`）仍自动进入 Level01 并生成正确截图；`-KeepMenu` 真实主场景启动显示 MainMenu；`-OpenMenu pause|settings|controls|credits` 均正常打开。
- **验收截图（5 张，1920×1080，新拍）**：`m5_d029_main_menu.png`、`m5_d029_pause_menu.png`、`m5_d029_settings.png`、`m5_d029_controls.png`、`m5_d029_credits.png`；已落盘 `docs/images/`；旧 `m4_d028_*`、`m3_d027_*` 等不重拍。
- **提交（本地，默认不推送）**：D-029 `27ca304`（feat(m5)：游戏外壳/音频总线/GameSettings）、`ede2930`（test(m5)）、docs 交接收尾（本条目所在提交）。D-027 `e00f16e`/`b34868e`/`7bd12f8`；D-028 `7025af0`/`bec0ca4`/`f6cee95`。`project.godot` 仅 D-029 必需改动（主场景、GameSettings autoload），InputEvent 序列化未重排；未提交任何探针/日志/未登记二进制。

### 4. 取代关系 / 未变 / 待办

- **取代关系**：此前现行文档中的 “MainMenu/PauseMenu 未做/待 M5”、“M4 未开始”、“光照/雾/后处理待做”等表述由 D-029 取代/更新；M4 按缩减范围关闭（布局仍以 D-028 为准；光照/雾/后处理跳过，不是完成）；环境套件/HDRI 永久取消不变；D-027/D-028 的视觉/布局/朝向/商店状态不变；D-028 布局断言保留。
- **未变/注意**：无新美术/音频素材、无新字体；`default_bus_layout.tres` 是配置不是素材；正式音乐/音效仍是 M5 后续（待用户下载到 `_inbox` + SOURCE 后再登记/接入）；HUD 操作行、自动售货机 9 项、霸主核心/15 item_id、D-028 布局/碰撞不变；`GameSettings` 文件是配置，**不是存档**；headless 下全屏只记录偏好。
- **待办**：用户实机试玩游戏外壳与设置；决定是否/何时提供正式音乐/音效素材；GitHub 推送由用户自行处理（不 force push、不改写历史）；**下一步决策编号 D-030**。

## D-030 Boss 招式中度重做：一阶段拍地→地刺、二阶段固定循环 + 震地、强化萝卜怪、孢子弹幕提速、Antler 地刺美术（用户拍板，2026-12-15）

> 关联：D-008 三层拆分 / D-019 数值与强化萝卜怪 / D-020 朝向 / D-023 击败延后 / D-025 5 格物品栏 / D-026 霸主核心通关 / D-027 自动售货机 / D-028 最终布局 / D-029 游戏外壳与 CreditsPanel。本条目只记录 D-030 增量，D-001~D-029 原文、旧审计、旧截图不改。

### 1. 用户拍板（2026-12-15）

1. **顺序**：D-029（M5 游戏外壳）先完成并提交（`27ca304` feat / `ede2930` test / `fcd4539` docs）；D-030 在其后独立 feat/test/docs 提交，不混入 D-029 文件。
2. **一阶段（HP 100%~50%）**：删除拍地（slam）及其 20 伤害 / 3m 圈；招式改为 `ATTACKS_P1 = ["charge", "spikes"]`（冲撞 ↔ 地刺轮换）；每招后破绽 3.0s 再追击 1.2s。
3. **二阶段（HP ≤ 50%）**：固定循环 `ATTACKS_P2 = ["spikes", "spores", "quake"]`（地刺 → 孢子弹幕 → 震地），每招后破绽 1.8s，循环往复；不再随机交替。
4. **转阶段**：中断当前招式/破绽、清空预警、进入 1.0s 转阶段空档 SHIFT（无攻击/无位移/无重力角力、可被普通伤害 ×1）、`phase = 2`、重置攻击序列、从地刺起手；召唤 2 只强化萝卜怪（仅一次）；二阶段 toast 逐字改为 `霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！`（旧文案废弃）。
5. **地刺（一二阶段共用）**：3 个点 = 玩家目标点 + `(1.3, 0, 0.6)` + `(-0.9, 0, 1.2)`；命中半径 1.2m、预警红圈 1.3m、15 伤害、0.8s 预警、ACTIVE 0.1s；**按表面判定**（`_floor_height_at(x, z)` 物理射线解析表面；同层高度差 ≤0.25m 才命中；可生成在高台/台阶/掩体等任意脚下表面）；**跳跃不免疫、只要求走出红圈**（删除旧的 `airborne_height` 跳跃免疫）；使用 Antler 模型，一二阶段都用。
6. **震地（二阶段第三招）**：预警 3.0s（ACTIVE 0.1s）；Boss 根节点（连同碰撞/视觉）0→1.0s 升到约 4.0m、1.0→2.5s 滞空、2.5→3.0s 砸回地面（落地 y 精确恢复）；**只有落地瞬间站在两座高台（PlatformA/B）顶面才安全**（`is_on_floor()` 且 `_floor_height_at(player.x, player.z) >= 1.5 - 0.05`），地面/台阶 0.5m/掩体 CoverG 0.6m/跳起均 **50 伤害**（沿用 `take_damage` 与玩家 0.35s 无敌帧，不绕过）；跳起期间 Boss 可被伤害（无额外无敌）；震地只判定玩家、不伤害强化萝卜怪；预警期间屏幕中间字幕全程显示 3.0s，逐字 `霸主南瓜高高跃起 —— 登上高台躲避震地！`；红区：除两座高台外地面全红、高台加绿色安全标记（BossVisual 按关卡 StaticBody3D 盒体顶面分类，不新增素材）。
7. **强化萝卜怪 ×2**：二阶段转阶段召唤，沿用 D-019 数值（HP 200 / 伤害 20 / 攻击冷却 1.0s / 移速 2.6 / 1.5m 近战）；挂在 Boss 父节点（不在 plot 名下 → 无地块/无掉落），持续到被打死；**修复怪物近战只看水平距离的 bug**：Monster.gd 增加垂直容差 `MELEE_VERTICAL_TOLERANCE := 1.0`（`absf(player.y - monster.y) > 1.0` 本次不攻击、继续追击；地面可被啃、+1.5m 高台与约 +1.2m 跳跃不被近战命中）。
8. **孢子弹幕**：`SporeProjectile.SPEED` 5.0 → **7.5 m/s**；仍 5 发 × 10 伤害、寿命 3.5s、命中半径 0.7、散布 `(index-2)*0.09`；补 0.8s 可见前摇（BossVisual 5 条贴地扇形红条）。
9. **Antler 新素材**：仅接入用户已下载的 `Assets/_inbox/Antler by Poly by Google - bZJwq9J1glX.glb` → 复制到 `Assets/Models/Props/Antler/Antler.glb`（二进制不入 git，原包留 `_inbox`）；许可 **CC-BY 3.0（必须署名）**（`SOURCE.txt` 第 11 行 CC-BY 段；后面的 Public domain 段属于 Quaternius 等素材，不适用于 Antler）；署名原文 `Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/bZJwq9J1glX)`；登记 CREDITS 登记表 +「必须展示的署名」+ README + ASSET_LIST + 游戏内 CreditsPanel（18 → 19 条）并补测试。
10. **HUD 屏幕中间字幕**：`Root/BossWarning` Label（隐藏、`mouse_filter=IGNORE`、横向居中、26px + 描边、不遮准星/Toast/Prompt/ItemBar）；`HUD.show_boss_warning(text, duration=3.0)` 以 delta 计时显示满 duration 秒、`clear_boss_warning()` 立即隐藏；`show_toast` 不覆盖/不提前隐藏；不暂停、不改鼠标、不拦截输入；HUD layer 仍 10、原节点/布局/操作行不变。
11. **保留**：Boss HP 3000、50% 转阶段、破绽伤害 ×3、破绽时长 P1 3.0s / P2 1.8s、冲撞参数（1.0s 预警 / 15m/s / 2.4m / 20 伤害 / 站在 y>1.8 可躲）；D-019 经济、D-025/D-026 物品与霸主核心结算流程、D-027 ShopTerminal、D-028 最终布局、D-029 菜单/设置/总线、15 个测试文件（不增删）、CI/CLI 约定（`.ps1` UTF-8 BOM、不开 GUI 编辑器、不联网、二进制不入 git、不 push）。
12. 决策编号 D-030；不改 D-001~D-029 原文。

### 2. 实现

- **Boss.gd（逻辑层，D-008）**：新增常量 `PHASE_SHIFT_TIME := 1.0`、`QUAKE_JUMP_HEIGHT := 4.0`、`QUAKE_DAMAGE := 50`、`QUAKE_WARNING_TEXT`（逐字）、`QUAKE_SAFE_HEIGHT := 1.5 - 0.05`、`QUAKE_RISE_TIME := 1.0`、`QUAKE_HANG_END_TIME := 2.5`、`SPIKE_OFFSETS`、`SPIKE_HIT_RADIUS := 1.2`、`SPIKE_DAMAGE := 15`、`SPIKE_SURFACE_TOLERANCE := 0.25`、`SPIKE_WARNING_TEXT`（执行会话补充的地刺短字幕，用户只逐字规定震地字幕）、`PHASE_TWO_TOAST`（逐字）、`PHASE_TWO_MONSTER_KIND := "carrot_monster_elite"`、`PHASE_TWO_MONSTER_HP := 200`；`ATTACKS_P1/ATTACKS_P2/TELEGRAPH_TIME/ACTIVE_TIME` 按拍板替换（无 slam）；新增信号 `spikes_telegraph(points: Array)` / `spikes_emerged(points: Array)`；`enum State` 增加 `SHIFT`，`get_state_name()` 返回列表含 `"SHIFT"`；新增只读 `get_pending_attack()` / `get_spike_points()`。
  - 状态机：CHASE/TELEGRAPH/ACTIVE/EXPOSED 保持 + 新增 SHIFT（1.0s，无攻击/无位移，结束后 `CHASE 1.2s` 再按 `ATTACKS_P2[0]` 出招）；`_begin_telegraph` 先清旧 HUD 警告/发 `telegraph_cleared`，记录玩家目标点与水平 `_charge_dir`；地刺按 `_compute_spike_points` 计算 3 个表面点并发 `spikes_telegraph`；震地记录 `_quake_ground_y` 并显示 HUD 字幕 3.0s；`_begin_active` 落地时把根节点 y 精确恢复并发 `telegraph_cleared`、清 HUD 警告、分发 spikes/spores/quake；`_spike_damage` 发 `spikes_emerged` 后按「水平距离 ≤1.2 且 `absf(player_floor - spike.y) <= 0.25`」结算一次 15 伤害（`player_floor` 为玩家 xz 处的 `_floor_height_at`，腾空不影响）；`_quake_damage` 仅对玩家：`is_on_floor()` 且脚下表面 ≥1.45 安全，否则 `take_damage(50, Vector3.ZERO)`；`_floor_height_at` 从 y=20 向 y=-5 射线（`collision_mask=1`、`collide_with_areas=false`、排除 Boss/玩家/所有 `monsters` 组），无命中回退 0.0。
  - 震地跳跃：`_quake_jump_height(elapsed)` 0→1.0s ease-out 到 4.0m、1.0→2.5s 保持、2.5→3.0s ease-in 回 0；`_update_state` 在 TELEGRAPH 每步更新根节点 `global_position.y = _quake_ground_y + height`，期间 `_physics_process` 跳过常规重力/`move_and_slide`（碰撞与视觉随根节点升降）；`_debug_telegraph` 仅用于截图钩子（不移动 Boss、不进入战斗循环）。
  - 伤害/阶段：`take_damage` 先判 `hp <= 0 → _die()` 再判 50% 转阶段（致命伤害不召唤小怪）；`_enter_phase_two` 仅一次：`phase=2` + `phase_changed(2)`、若在破绽则 `exposed_changed(false)`、清空 `_pending`/`_spike_points`/`_attack_index=0`、发 `telegraph_cleared`、清 HUD 警告、`State.SHIFT` + `PHASE_SHIFT_TIME`、`_summon_phase_two_elites()`（`_summoned_phase_two` 守卫；`MONSTER_SCENE.instantiate()` 挂 Boss 父节点、`setup("carrot_monster_elite", 200, null)`、位置 Boss + `(±3, 1.0, 0)`）、新 toast 逐字；`_die` 清空 `_pending`/`_spike_points`、发 `telegraph_cleared`、清 HUD 警告，再走现有 `died`/`plot.on_boss_defeated`/`queue_free`；`debug_enter_phase_two()` 走同一路径；`debug_show_telegraph(kind)` 支持 charge/spikes/spores/quake（spikes 表面点 + 红圈 + 地刺字幕；quake 红区 + 字幕保持；不移动 Boss/不造成伤害）；新增 `debug_trigger_active()` 供截图/探针触发 ACTIVE。
  - HUD 调用：`_show_hud_warning/_clear_hud_warning`（`has_method` 守卫），震地 `show_boss_warning(QUAKE_WARNING_TEXT, 3.0)`、地刺 `show_boss_warning(SPIKE_WARNING_TEXT, 0.8)`；每次 `_begin_telegraph` 先 `clear_boss_warning`，`_begin_active`/`_begin_exposed`/`_enter_phase_two`/`_die` 清理。
- **BossVisual.gd（纯视觉）**：删除 slam 分支与旧 spikes 在 y=0 固定画圈；`on_telegraph_requested` 仅处理 charge（红线）/spores（5 条贴地扇形红条，与 5 发弹幕对应、长 10m、宽 0.4m、散布 0.09，`telegraph_cleared` 隐藏）/quake（`QuakeGroundWarning`：枚举当前场景物理层 1 的 StaticBody3D+BoxShape3D，最大 XZ 盒体为地面铺红、高出 ≤1.0m 的低矮表面（StepA/B、CoverG）顶面铺红、高 1.45~1.6m 的高台（PlatformA/B）顶面不红并加绿色安全标记、>1.6m 高障碍物顶面不铺红；只复用现有红色预警材质 + 代码内绿色材质，不新增素材）；`on_spikes_telegraph(points)` 按点表面 +0.03 画 3 个 1.3m 红圈；`on_spikes_emerged(points)` 隐藏红圈并为每点生成 1 个 Antler（`ANTLER_PATH := "res://Assets/Models/Props/Antler/Antler.glb"`、`ANTLER_TARGET_HEIGHT := 1.2`；`ResourceLoader.exists + load + as PackedScene`，缺失/失败只不生成 Antler、无 SCRIPT ERROR；按网格 AABB 高度归一 1.2m、底部对齐地刺点表面、水平居中；冒出 0.12s / 停留 0.35s / 缩回 0.18s、总寿命 0.65s < 1.0s，Tween 结束 `queue_free`；`top_level=true` 世界锚定；yaw 轮换 `[25, 105, -65]` 度；holder 带 meta `antler_spike` 供测试计数）；`on_telegraph_cleared` 隐藏所有预警与红区；新增只读/调试 `ANTLER_PATH`、`ANTLER_TARGET_HEIGHT`、`SPIKE_WARNING_RADIUS`、`SPORE_WARNING_*`、`ANTLER_*`、`debug_set_antler_path`、`has_antler_scene`。
- **VisualController.gd**：`EVENT_SIGNALS` 追加 `&"spikes_telegraph"`、`&"spikes_emerged"`（1 参数 → `on_<event>` 分发）。
- **SporeProjectile.gd**：`SPEED := 7.5`；LIFETIME 3.5 / DAMAGE 10 / HIT_RADIUS 0.7 不变；Boss 仍 5 发、`(index - 2) * 0.09` 散布不变。
- **Monster.gd**：`MELEE_VERTICAL_TOLERANCE := 1.0`；近战前 `var vertical_gap := absf(_player.global_position.y - global_position.y)`，仅 `distance <= attack_range and _attack_timer <= 0.0 and vertical_gap <= MELEE_VERTICAL_TOLERANCE` 才攻击；仍持续追击；地面/冷却/伤害/移速不变。
- **HUD（HUD.tscn + HUD.gd）**：`Root/BossWarning` Label（anchor 居中、offset -480..480 / -100..-46 → 逻辑 1152×648 下 96..1056 × 224..278、`visible=false`、`mouse_filter=2`、26px、outline 6、橙黄字、居中）；`_boss_warning_timer` + `_process` delta 计时；`show_boss_warning(text, duration=3.0)`、`clear_boss_warning()`、只读 `get_boss_warning_text()`/`is_boss_warning_visible()`；不暂停/不改鼠标/不拦截输入；layer 10 与原 HUD 节点/布局/操作行不变。
- **DevTools.gd**：新增 `BOSS_TELEGRAPH_VALUES := ["charge", "spikes", "spores", "quake"]`；`--boss-telegraph=<kind>` 仅接受这 4 种（旧 slam 删除；未知值在 `--shot` 下 WARNING 跳过）；第 16 帧触发不变；`--boss-phase2` 调 `debug_enter_phase_two()`（走新转阶段路径）；帮助注释同步。
- **CreditsPanel.gd**：`CREDITS_ENTRIES` 18 → 19（末尾追加 Antler 署名原文）、`CREDITS_HEADER` 改为 `全部 19 条必须展示署名`、注释同步；不打开浏览器/不发网络请求/不改鼠标/不处理 ESC 不变。
- **Antler 素材与许可**：`Assets/Models/Props/Antler/Antler.glb`（从 `Assets/_inbox/Antler by Poly by Google - bZJwq9J1glX.glb` 复制，二进制不入 git）；`tools/probe_glb.gd` 验收：1 网格节点、1 surface、**424 tris**、1 材质 `lambert2SG`、0 贴图、0 动画、原始 AABB pos=(-1.61858, -1.356474, -1.965068) size=(22.29147, 40.70784, 21.08491)；未修改模型，仅缩放/朝向。`Assets/Licenses/CREDITS.md` 登记表新增一行（作者 Poly by Google、来源 https://poly.pizza/m/bZJwq9J1glX、**CC-BY 3.0（必须署名）**、用途「**地刺** 一二阶段世界视觉」、存放路径 + 源包）、「必须展示的署名」追加原文、许可完整性说明记录 SOURCE 第 11 行 CC-BY 段（Public domain 段不适用）；README 许可段、docs/ASSET_LIST.md 同步。
- **未改动**：`Scenes/World/Level01.tscn`、`Scenes/Props/Boss.tscn`、`Scenes/Props/BossPlot.tscn`、`SporeProjectile.tscn`、`Monster.tscn` 均未改；不修改 D-019 经济、D-025/D-026 物品与霸主核心结算、D-027 自动售货机、D-028 布局、D-029 外壳/总线/设置；无新音效/粒子/其它素材；未联网。

### 3. 测试与验收

- **测试文件仍 15 个，不增删**。D-030 新增/适配（实测逐测试）：
  - `Tests/m4_boss_test.gd`（49 → **315**，+266）：改为异步（`await physics_frame`）+ 自包含 StaticBody3D 竞技场（地面 30×30×0.5、高台 3×1.5×3、台阶 1.5×0.5×1.5、掩体 1×0.6×1）+ `Tests/boss_test_player.gd`（假玩家加胶囊碰撞/重力/`is_on_floor` 可站立、记录每次伤害与击退）。覆盖：常量/招式表（无 slam）；一阶段 charge→spikes 顺序、冲撞 1.0s/0.7s/20 伤害、破绽 3.0s/×3、spikes 0.8s/0.1s/15 伤害/3 点坐标与表面；跳跃不免疫；走出红圈安全；另一层表面安全；Platform 顶面生成地刺并命中；无地板回退 0.0；spikes_telegraph/spikes_emerged 信号；二阶段转阶段（中断 TELEGRAPH、SHIFT 1.0s、pending/点数清空、telegraph_cleared、旧警告清理、新 toast 逐字、恰好 2 只 `carrot_monster_elite` HP 200/位置/父节点/无 plot、仅一次、debug_enter_phase_two 幂等）；破绽中转入二阶段（exposed_changed(false)）；致命伤害（跨 50% 与 0）直接死亡不转阶段/不召唤；SHIFT 内 ×1；SHIFT→CHASE 1.2s→spikes 起手；循环顺序 spikes→spores→quake→spikes、各招 telegraph/active/1.8s 破绽；孢子 5 发；震地 3.0s/4.0m 滞空/2.5s/落地 y 精确恢复/跳起可伤害 ×1/地面 50/高台安全/台阶/掩体/跳起 50/HUD 字幕逐字与清理/不伤强化萝卜怪/1.8s 破绽；真实 `Player.tscn` 验证震地沿用 0.35s 无敌帧（不绕过）；强化萝卜怪地面 20 伤害 vs 高台玩家不被啃（垂直容差）；D-023/D-026 击败与 BossPlot 流程（无 plot 安全、有 plot 停表/不弹结算/掉 1 个霸主核心/toast/物品栏保持）。
  - `Tests/arch_layers_test.gd`（675 → **845**，+170）：新增 `_check_d030_boss_contract`：Boss 新信号/方法/常量/源码契约（无 slam、spikes 发射、`_floor_height_at` 射线与排除、表面容差、震地安全与 50 伤害、不触碰 `_invulnerable`、跳跃函数、致命伤害顺序、SHIFT/重置/召唤守卫/新 toast、`_die` 清理、HUD 警告 helper、孢子 5 发与散布）、VisualController 新信号；BossVisual 回调/常量/无 slam 分支/on_telegraph_requested 仅 charge+spores+quake/Antler 加载器与归一/红圈与震地红区实现；行为：debug_show_telegraph("spikes") 经 VisualController 显示 3 红圈（1.3m、表面 +0.03）与清理、Antler 工作区存在时 3 个 AntlerSpike（高度 1.2m、底对齐、初始埋地）与缺失路径安全回退（0 个）、debug quake 不移动 Boss；HUD `Root/BossWarning` Label（默认隐藏/IGNORE/居中/26px/描边/文本不溢出）、`show_boss_warning`/`clear_boss_warning` 行为（1.5s/2.9s 仍显示、3.0s 后隐藏、toast 不覆盖、clear 立即隐藏、不暂停）、原 HUD 节点/操作行/layer 10/全部 Control IGNORE；Monster `MELEE_VERTICAL_TOLERANCE` 与代码顺序、精英数值不变；SporeProjectile 7.5/3.5/10/0.7；DevTools `BOSS_TELEGRAPH_VALUES` 4 种、无 slam、unknown WARNING；CREDITS.md 19 条逐条 + 最后一条为 Antler、CreditsPanel 19 条 + header、README/ASSET_LIST 的 Antler 登记。
  - `Tests/m5_hud_test.gd`（2478 → **2521**，+43）：`Root/BossWarning` 节点/类型/默认隐藏/Label/鼠标 IGNORE/逻辑矩形 96..1056 × 224..278/不遮准星/Toast/Prompt/ItemBar/字号 26/描边/居中/文本单行不溢出；`show_boss_warning` 显示满 3.0s（1.5s、2.9s 仍显示，3.1s 隐藏）/`show_toast` 不覆盖/默认 3.0s/`clear_boss_warning` 立即隐藏并清文本；不暂停/不改鼠标；HUD layer 10/无按钮/操作行/全部 Control mouse_filter IGNORE 回归；新增 `_test_boss_warning()`。
  - `Tests/m5_tutorial_test.gd`（1802 → **1829**，+27）：`HISTORY_MARKERS` 加 `D-030`；`_test_devtools_d030()`：`BOSS_TELEGRAPH_VALUES` 4 种、无 slam、源码白名单校验与第 16 帧触发守卫；行为：`_boss_telegraph="spikes"` 第 16 帧调真实 Boss.debug_show_telegraph（TELEGRAPH/spikes + HUD 地刺字幕）、`_force_boss_phase2` 第 16 帧调 debug_enter_phase_two（phase 2/SHIFT/2 只精英 HP 200/新 toast/HUD 警告清理）；测试后清理新增精英/孢子/Boss 并恢复 DevTools 字段；现行文档扫描继续通过。
  - 其余 11 个测试不改断言语义全量回归；`m3_coplant/m3_combat` 等不因 Monster 垂直容差失败。未保留被取代的旧断言（旧拍地、旧地刺跳跃免疫、旧普通萝卜怪召唤、旧孢子 5.0、旧 toast、旧 18 条均已替换）。
- **全量 15 测试**：**15/15 PASS、断言总数 9499、0 FAIL**（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=315、m4_result=68、m5_run_flow=220、m5_tutorial=1829、m5_inventory=1927、m5_hud=2521、arch_layers=845；2026-12-15 全量复跑）。D-029 的 8993、D-028 的 8699 等仅历史。`check` PASS（0 project errors、1 条证书白名单噪声）。
- **真实窗口验收**：探针 `Tests/_tmp/d030_boss_probe`（不入 git；真实窗口加载真实 Level01/Player/BossPlot/GuideNPC/PauseMenu；真实 E/F/ESC 键事件；真实 Boss 由 BossPlot 仪式召唤，Boss 物理关闭后由 debug_step 同步推进计时，玩家/怪物/孢子物理真实）：**1280×720：239 checks / 0 failed；1920×1080：239 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR/project errors。覆盖：一阶段 charge→spikes 顺序/伤害/破绽 ×3、地刺 0.8s/3 点/15 伤害/表面红圈（1.3m、表面 +0.03）/Antler 3 个（世界锚定在表面点、AABB 高 1.2m、0.22s 内冒出到表面并底对齐、1.1s 内全部释放）/HUD 地刺字幕/跳跃不免疫/走出红圈安全/PlatformA 顶面生成地刺并命中且 Antler 出现在高台；二阶段转阶段（中断地刺预警、SHIFT 1.0s、旧红圈与 HUD 警告清理、新 toast 逐字、2 只强化萝卜怪 kind/HP 200/父节点 Props/无 plot/±(3,1,0)/仅一次/落地、SHIFT 内 ×1、SHIFT→CHASE 1.2s→spikes 起手、循环 spikes→spores→quake→spikes、telegraph/active 时间、破绽 1.8s）；孢子 5 发与脚本常量 7.5/3.5/10/0.7、真实 0.25s 位移 ≈1.875m；孢子 0.8s 5 条扇形前摇可见；震地 3.0s：`QuakeGroundWarning` 存在、红色 4 片（地面 30×30 y=0.03 + StepA/StepB/CoverG）、绿色安全 2 片（PlatformA/B 顶面 y=1.53、3×3）、HUD 字幕逐字且真实时间约 2.6s 仍可见、Boss 1.0s 升到 4.0m/滞空到 2.5s/总 3.0s/落地 y 精确恢复/xz 不变、跳起期间 take_damage 有效 ×1、落地后红区移除与 HUD 警告隐藏、精英 HP 400 不变；震地各场景：地面 50、PlatformA 0、PlatformB 0、StepA 50、CoverG 50、地面跳起 50、高台跳起 50；强化萝卜怪近战：地面 20 伤害、高台玩家（水平 0.7m ≤1.5、垂直 1.6m >1.0）0 伤害；现实流程回归：击败→1 个霸主核心→真实 E 拾取→交付前 E 不结算（重复 2 次）→真实 F 立即打开 ResultPanel（boss_result_shown、组 4、精英清掉、不折金币、! 熄灭）→ESC 关闭→E 重看最后一句（按 E 结算 ▸）→E 重开→ESC 关闭；D-029 回归冒烟：音频总线 3 条、PauseMenu 打开/关闭（visible/paused/mouse）、SettingsPanel、CreditsPanel 19 条且第 19 条为 Antler 原文、MainMenu 标题/5 按钮/Credits 19 条。perf：1280×720 three_antlers avg_fps 312.5 / Engine fps 108 / draw_calls 118 / primitives 10508、quake_warning_overlay avg_fps 309.3 / fps 278 / draw_calls 125 / primitives 9752；1920×1080 three_antlers avg_fps 315.8 / fps 92 / draw_calls 111 / primitives 4582、quake_warning_overlay avg_fps 309.3 / fps 278 / draw_calls 118 / primitives 3826；活动粒子 0（均在预算内）。
- **验收截图（5 张，新拍；旧图不重拍）**：`m5_d030_spikes_antlers.png`（地刺 ACTIVE：3 个 Antler 从地面冒出，探针相机在走廊地面看向 BossPlot；1920×1080）、`m5_d030_spikes_platform.png`（真实玩家站 PlatformA 顶面中心，`debug_show_telegraph("spikes")` 3 个表面红圈在 PlatformA 顶面 + HUD 地刺字幕；探针自由相机侧上方拍摄；1920×1080）、`m5_d030_quake_warning.png`（玩家站 PlatformB 顶面，`debug_show_telegraph("quake")`：地面/台阶/掩体红、两座高台绿色安全标记 + HUD 字幕逐字；1920×1080）、`m5_d030_phase2_elites_spores.png`（`debug_enter_phase_two` 后 2 只强化萝卜怪站位于 Boss 两侧 + `debug_show_telegraph("spores")` 5 条扇形前摇 + 新 toast；1920×1080）、`m5_d030_quake_warning_1280.png`（同震地预警，1280×720 验证字幕不截断）。截图命令与探针细节见 docs/TECH_SPEC.md §10。
- **提交（本地，默认不推送）**：D-030 `2ba2d40`（feat(m5)：Boss 招式重做/视觉/HUD/DevTools/CreditsPanel）、`4b42750`（test(m5)）、docs 交接收尾（本条目所在提交，含 Antler 许可登记 CREDITS/README/ASSET_LIST、全部现行文档同步与 5 张截图）。D-029 `27ca304`/`ede2930`/`fcd4539`。未提交二进制 Antler/`_inbox`/临时探针/日志；未 push/force/改写历史。

### 4. 取代关系 / 未变 / 待办

- **取代关系**：D-030 取代此前的拍地（slam，3m 圈/20 伤害）、旧二阶段随机交替（spores/spikes）、旧地刺「跳跃免疫（`airborne_height`）」为「地刺按表面判定、跳跃不免疫、只走位」、旧二阶段召唤 2 只 `carrot_monster`（HP 30）为强化萝卜怪（`carrot_monster_elite`，HP 200）、旧孢子速度 5.0（→7.5）、旧二阶段 toast `霸主南瓜进入二阶段：召唤萝卜怪 + 孢子弹幕 + 地刺！`（→新逐字文案）、旧「制作名单 18 条」（→19 条含 Antler）；旧 `m3_d0xx`/`m4_d028_*`/`m5_d029_*` 截图与 D-001~D-029 条目保留历史。
- **未变**：HP 3000、50% 转阶段、破绽伤害 ×3、破绽时长 3.0s/1.8s、追击 1.2s、移速 1.6、冲撞 1.0s/15m/s/2.4m/20 伤害/y>1.8 可躲；D-019 经济与强化萝卜怪数值（200/20/1.0s/2.6/1.5m）；D-025 5 格物品栏与商店、D-026 15 item_id/霸主核心流程、D-027 自动售货机、D-028 最终布局（Level01 未改）、D-029 菜单/设置/总线/CreditsPanel 交互；HUD 原节点/布局/操作行；D-008 分层（Boss 逻辑只发信号、导航/视觉都在 BossVisual）；15 个测试文件；无新关卡/存档/联机/武器/作物/数值/音效/粒子；无新下载素材（仅接入用户已下载的 Antler）。
- **执行会话补充（用户未逐字规定、可按需改文案）**：地刺预警的 HUD 屏幕中间字幕 `地刺来袭 —— 离开红圈，跳跃无效！`（0.8s）；Antler Yaw `[25, 105, -65]` 度、高度 1.2m、冒出/停留/缩回 0.12/0.35/0.18s；震地红区按 StaticBody3D 盒体分类（地面+台阶+掩体 4 片红、两座高台 2 片绿）。
- **待办**：用户实机试玩新 Boss 招式（重点：3.0s 震地站高台节奏、地刺只走位、二阶段精英+弹幕压力）与调参反馈；GitHub 推送由用户自行处理（不 force push、不改写历史）；**下一步决策编号 D-031**（待用户任务：M5 后续/音频/动画/手感等）。

## D-031 商店文本改版 + 阿豆台词更新（用户拍板，2026-12-15）

> 关联：D-019 数值 / D-023 气泡 5 组 / D-025 5 格物品栏与自动售货机 9 项 / D-026 阶段 4 / D-030 Boss（不改）。本条目只记录 D-031 增量；D-001~D-030 原文、旧审计、旧截图不改。

### 1. 用户拍板（2026-12-15）

1. **商店文本**：S01–S06、S08、S09 只改描述；名称、实际价格、解锁提示、顺序与购买规则不变。S07（步枪）改价格展示文本与描述；实际价格仍为 300 金，购买时仍需物品栏内至少 1 个基础核心并消耗价值最低者 1 个；规则不变，只改显示。新文案逐字使用（不加句号或空格，不改大小写和标点；S07 描述里的 `boss` 保持小写）。
2. **阿豆台词**：只改 `GROUP_LINES` 的句子文本；组名（阶段 1「落地」· 初见 / 阶段 1「落地」· 交付蘑菇后 / 阶段 2「变异与套种」/ 阶段 3「霸主计划」/ 阶段 4「通关后」）与触发（组 0 开局、组 1 首次交付蘑菇、组 2 首次获得基础核心、组 3 首次获得强化核心、组 4 击败霸主南瓜）不变；句数 4/5/3/3/1（原 3/3/3/3/1；组 0 为 4 句、组 1 为 5 句；总 16 句）。第 4 句（组 0）仅在句末补一个句号以通过现有每句结尾守卫，其余逐字。不改 `GUIDE_NAME`、`SHIP_NAME`、`GROUP_NAMES`、触发/最高组逻辑、气泡/提示（`按 E 继续 ▸` 等）、交付 toast、`get_group_count/get_group_name/get_group_sentences/get_sentence/get_sentence_count/get_speaker_title` API 行为；不新增/删除组；不改 `GuideNPC.gd`、`SpeechBubble`、`RunState` 阶段逻辑；台词无占位符、无基础操作键名教学、无旧术语。
3. **边界**：本轮 = D-031（D-030 已是 Boss 重做；下一编号 D-032）。不改 Boss/D-030/D-029 的代码与配置、不改关卡/玩法数值/机制、不加素材/许可变更（CREDITS 不动）；不改 HUD/ItemInfo/物品使用提示/操作行/菜单/设置/音频；不改 `ShopPanel` 布局/按钮/关闭/暂停逻辑；不改 `buy_item`、解锁、错误/成功文案、步枪核心消耗；测试文件仍 15 个，不增不删；不联网、不开 GUI 编辑器、不 push、不改写历史。
4. **文案注记（不改文案、不改机制，仅记录）**：用户已明确“不浇水/不杀害虫会停止生长的设定，下一次再改”；本轮只改文本，不改机制，也不改“停止生长”这两句的措辞，不补写新句；后续设定调整另行决策。新流程仍未明确提示购买喷壶（组 0 第 4 句只提到草叉），本轮按用户文本保留。
5. 决策编号 D-031；下一步 D-032。

### 2. 实现

- **`RunState.SHOP_ITEMS`（9 项描述逐字；名称/实际价格/解锁提示/顺序不变）**：

| 编号 | item_id | 名称 | 实际价格 | 新描述（逐字） | 价格展示 |
|---|---|---|---|---|---|
| S01 | `pitchfork` | 草叉 | 20 | `反正是用来对付作物的` | 不变 `20 金` |
| S02 | `watering_can` | 喷壶 | 20 | `给作物浇水，快快长高` | 不变 `20 金` |
| S03 | `carrot_seed` | 胡萝卜种子 | 20 | `在这个星球上，胡萝卜似乎产生了意想不到的变化……` | 不变 `20 金` |
| S04 | `pumpkin_seed` | 南瓜种子 | 30 | `南瓜一般不会变异，但万一跟胡萝卜种在一起……？` | 不变 `30 金`；lock_hint 不变 |
| S05 | `boss_seed` | 霸主种子 | 250 | `好吧，这是不一般的南瓜` | 不变 `250 金`；lock_hint 不变 |
| S06 | `pistol` | 手枪 | 150 | `七步之内，枪有准又快` | 不变 `150 金` |
| S07 | `rifle` | 步枪 | 300（实际不变） | `我建议最终boss前带上这个` | 新增 `300金且物品栏内至少有一个基础核心` |
| S08 | `fertilizer` | 肥料 | 10 | `作物施点肥能卖更贵一些` | 不变 `10 金` |
| S09 | `medkit` | 医疗包 | 30 | `紧急状态下使用` | 不变 `30 金` |

  - 仅 `rifle` 增加可选字段 `"price_text": "300金且物品栏内至少有一个基础核心"`；实际 `"price": 300` 不变；其它字段（`name`/`price`/`lock_hint`/顺序）不变。
  - 9 项完整商品对象以 `RunState.SHOP_ITEMS` 为准；`get_item_name`/`get_shop_item_lock_hint`/`is_shop_item_unlocked`/`buy_item` 未改。
- **`ShopPanel._item_text(item_id, item)`**：价格展示 = 非空 `price_text`（若有）否则 `"%d 金" % price`；格式仍为 `"%s    %s    —  %s" % [name, price_display, desc]`；锁定时仍追加 `"    · %s" % lock_hint`（四空格 + 中点）。步枪按钮逐字 `步枪    300金且物品栏内至少有一个基础核心    —  我建议最终boss前带上这个`；其余按钮仍为 `<名称>    <N> 金    —  <新描述>`（如草叉 `草叉    20 金    —  反正是用来对付作物的`）。未改布局/字体/按钮构建/解锁灰显/open/close/购买消息/ESC；未改 `ShopPanel.tscn`。
- **`TutorialDialogue.GROUP_LINES`（5 组 16 句）**：仅更新句子文本；`GROUP_NAMES` 不变。逐字：
  - 组 0（4 句）：① `咳……船员！我是阿豆。我们的飞船不小心坠毁了，我们必须重新搜集足够多的能源才能启动飞船！` ② `这个星球具有特殊的环境，部分作物如果种下之后不及时收割，会发生变异！我们或许可以从这些变异的作物里收集能源……` ③ `先去采点蘑菇给我，我给你钱之后，可以去自动售货机换种子种地。` ④ `最好再买一些防身的东西，比如草叉。`
  - 组 1（5 句）：① `好了，现在赶紧去自动售货机买点胡萝卜种子吧！` ② `种下胡萝卜种子后，需要用喷壶给它浇水。如果不这么做，它会停止生长。` ③ `也可以给它施肥，提高它的品质，这样能卖更多钱。` ④ `植物周围偶尔会出现害虫，用任意一种武器杀死它！不然植物也会停止生长。` ⑤ `胡萝卜成熟后可以直接收获，不过我不建议你那么做。或许你可以等它变异后击败它，看看会发生什么！`
  - 组 2（3 句）：① `是的是的，就是这个！基础核心里面蕴含着宝贵的能源，但还不够……` ② `自动售货机现在已经解锁了南瓜种子，你赶紧去种一下。它不会变异，但如果在同一块地上先种南瓜再种胡萝卜，或许会发生什么意想不到的事情……` ③ `也可以顺带用这些核心升级一下你的武器哦！`
  - 组 3（3 句）：① `这个核心蕴藏着远超基础核心的能量，但怎么还是不够，难道……` ② `霸主种子解锁了，但种下它可能发生一些极度危险的事……` ③ `可事到如今也只能这样了，种下霸主种子，浇水，施肥，然后用强化核心激活它吧！`
  - 组 4（1 句）：① `干得漂亮，船员！能源够了，我们可以回家了！`
- **未改动**：`GuideNPC.gd`、`SpeechBubble.gd/.tscn`、`RunState` 阶段/解锁/buy_item 逻辑、`Level01.tscn`、Boss/BossPlot/Monster/SporeProjectile、HUD/HUD.tscn、ViewModel/ItemIcon3D/ItemPickup、菜单/设置/音频/GameSettings、`project.godot`、素材与许可（CREDITS 不变）；无新增素材、无二进制提交。

### 3. 测试与验收

- **测试文件仍 15 个，不增删**；所有旧描述/旧台词断言已替换，不保留旧行为：
  - `Tests/m3_economy_test.gd`（539 断言不变）：9 项 `desc` 改为新文案逐字；新增步枪 `price_text` 逐字与仅步枪有 `price_text` 的检查；删除旧的 desc 内容包含断言（如 `15 伤害`/`6 发`/`只能点按`/`换弹`/`30 发`/`可长按连发`/`10 秒`/`永不异变`/`60 金`/`套种胡萝卜`/`强化核心`/`+15`/`50 HP` 等）；旧术语扫描纳入 `price_text`；保留全部价格/解锁/购买/步枪核心/满格/金币不足/未知商品断言。
  - `Tests/m3_coplant_test.gd`（464 → **465**，+1）：草叉/喷壶/霸主种子/步枪 desc 逐字更新；`rifle desc base core` 改为检查 `price_text` 含基础核心；删除旧的控制说明包含断言；保留旧术语不出现与锁提示检查。
  - `Tests/m3_combat_test.gd`（147 → **148**，+1）：步枪基础核心改由 `price_text` 断言，并断言新 `desc` 不再包含“基础核心”。
  - `Tests/m5_inventory_test.gd`（1927 → **1936**，+9）：`SHOP_EXPECT` 9 项 `desc` 更新、`rifle` 增加 `price_text` 期望；`_shop_catalog` 每项增加 `price_text` 期望断言（其余 8 项为空）；保留购买/核心消耗/错误文案/锁定/满格断言。
  - `Tests/m5_tutorial_test.gd`（1829 → **1856**，+27）：`rifle desc uses 基础核心` 改为 `price_text` 断言；`_shop_items_text()` 纳入 `price_text`；新增 `get_item_text("rifle")` 逐字断言与步枪实际价格 300、1 个基础核心前提、金币不足原文 `金币不足（需要 300 金）` 与消耗 1 个基础核心的断言；`KEY_PHRASES` 更新为 16 句新关键短语；句数期望 `[3,3,3,3,1]` → `[4,5,3,3,1]`，16 句独立；`D031_G0_LINE3`/`D031_G1_LINE2` 逐字锁定（仅保留原有级别整句锁定，不写死全部 16 句）；组 0 翻页/循环改为 4 句，组 1 按 5 句翻转；旧“科研计划/经费/科研数据/不包含在科研计划”等断言删除并改为新台词对应断言；旧术语/无占位符/无基础操作教学/组名/触发/最高组/reset 等断言保持；`HISTORY_MARKERS` 加 `D-031`，现行 9 份文档旧称扫描通过。
  - 其它 10 个测试文件不做对话数据断言、未改语义，全量回归通过。
- **全量 15 测试**：**15/15 PASS、断言总数 9537、0 FAIL**（m1=16、m2_growth=94、m2_plot=177、m3_combat=148、m3_economy=539、m3_coplant=465、m3_loop=226、m4_ritual=111、m4_boss=315、m4_result=68、m5_run_flow=220、m5_tutorial=1856、m5_inventory=1936、m5_hud=2521、arch_layers=845；2026-12-15 全量复跑）。`check` PASS（0 project errors、1 条证书白名单噪声）。D-030 的 9499 及更早断言总数仅历史。
- **真实窗口验收（D-031）**：探针 `Tests/_tmp/d031_text_probe`（不入 git；真实窗口加载真实 Level01/HUD/ShopPanel/GuideNPC/SpeechBubble + 真实 E/F 键与真实鼠标点击）：
  - **1280×720：134 checks / 0 failed；1920×1080：134 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。
  - ShopPanel：真实 E 打开；9 项新描述/步枪价格展示文本逐字可见；9 项按钮/文字都在面板与视口内、不截断/不溢出（锁定与全解锁两态，autowrap WORD_SMART）；真实鼠标点击锁定商品无效、购买草叉（20 金）成功、0 金点手枪错误文案不变、ESC 关闭、解锁后重新打开、步枪 299 金且持有 1 个核心时金币不足原文 `金币不足（需要 300 金）`、330 金购买步枪扣 300 且消耗 1 个基础核心、30 金购买南瓜种子、关闭按钮关闭；步枪按钮文本逐字不变。
  - 阿豆气泡：组名/句数 4/5/3/3/1、16 句逐字；真实 E 翻开组 0 四句（第 2/3/4 句正确）并循环；真实 F 交付蘑菇触发组 1 第 1 句，真实 E 逐句翻完 5 句（含喷壶/停止生长、害虫句）并循环；真实获得基础核心触发组 2 并显示新第 1 句；真实获得强化核心触发组 3 并显示新第 2 句；`BossPlot.on_boss_defeated()`（真实击败回调）触发组 4 并显示第 1 句；气泡显示在屏幕上、说话人“阿豆”、提示 `按 E 继续 ▸` 与 HUD 提示均为 `继续`，不暂停/不改鼠标/不打开结算。
- **回归冒烟**：重跑 `Tests/_tmp/d030_boss_probe`（不入 git）——1280×720 / 1920×1080 各 **239 checks / 0 failed**，日志仅证书噪声、0 SCRIPT ERROR；覆盖 D-030 Boss 全流程与 D-029 PauseMenu/Settings/Credits 19 条/MainMenu/音频总线冒烟。D-029 探针（历史，18 条 Credits 时代）未重跑；D-028/D-027/D-026 探针保留历史。
- **验收截图（7 张，新拍；旧图不重拍）**：`docs/images/m5_d031_shop_texts.png`（1920×1080，9 项新描述 + 步枪价格展示文本）、`m5_d031_shop_texts_1280.png`（1280×720 同内容，验证不截断）、`m5_d031_dialogue_g0.png`（组 0 第 4 句 `最好再买一些防身的东西，比如草叉。`）、`m5_d031_dialogue_g1_water.png`（组 1 第 2 句 喷壶/停止生长）、`m5_d031_dialogue_g1_pests.png`（组 1 第 4 句 害虫）、`m5_d031_dialogue_g2.png`（组 2 第 1 句 基础核心能源）、`m5_d031_dialogue_g3.png`（组 3 第 2 句 霸主种子危险）；均用 DevTools 既有 `-InteractCount`/`-GuideGroup`/`-Tutorial`/`-Yaw` 参数拍摄，未改对话系统。旧 `m5_d030_*`、`m5_d029_*` 等保留历史。
- **边界复核**：未改 Boss/D-030/D-029 代码与配置、关卡/玩法数值/机制、HUD/ItemInfo/物品使用提示/操作行/菜单/设置/音频、`ShopPanel` 布局与购买逻辑、素材/许可；`.ps1` 未改；二进制资产未入 git；临时探针/日志未入 git。

### 4. 提交与后续

- **提交（本地，默认不推送）**：`02ff737`（feat(m5)：D-031 商店商品描述与步枪价格展示文本调整、阿豆台词更新——RunState.gd / ShopPanel.gd / TutorialDialogue.gd）；`376bf10`（test(m5)：D-031 适配商店/阿豆文案断言并重算全量断言——Tests/*.gd）；docs 收尾（本条目所在提交，含 docs 同步与 7 张 `m5_d031_*` 截图）。未 push/force/改写历史。
- **下一步**：**D-032** 待用户任务；其中用户已计划“不浇水/不杀害虫会停止生长”的设定调整，另行决策与实现。用户实机确认新文案、是否补喷壶购买提示、GitHub 推送待用户处理。

## D-032 作物成长硬暂停 + 害虫 Ladybug 视觉（用户拍板，2026-12-15；下一编号 D-033）

> 关联：D-019 植物/数值 / D-025 物品栏与交互 / D-028 布局与环境套件永久取消 / D-030 Boss 与 Antler 第 19 条 / D-031 文案（不改）。本条目合并用户同轮拍板的两项：A. 不浇水 / 害虫未清除 → 作物停止生长；B. 用户新下载的害虫美术 Ladybug 加载到 Pest 模型（纯视觉，旧红球 fallback）。D-032 是 D-028「新美术素材导入/下载永久取消」的**单项例外**；D-001~D-031 原文、旧审计、旧截图不改；D-031 台词与商店文本不改。

### 1. 用户拍板与机制口径

1. **A. 不浇水 / 害虫未清除 → 作物停止生长**：让 D-031 组 1 第 2/4 句（喷壶浇水 / 清除害虫，否则停止生长）成为真实机制；不改 D-031 任何台词或商店文本。
2. **只在成长阶段（GROWING）受约束**：发芽（GERMINATING）仍按 5s 照常推进；进入成长后条件不足才停住。MATURE / 异变预警（MUTATING）/ 怪物时间线不变。
3. **成长推进条件**：`water_units >= data.water_required` 且 `pest_count == 0`。任一不满足时 `growth_elapsed` 不增加、状态保持 GROWING、进度/HUD 百分比冻结；不产生新状态，不改品质结算。`get_progress()` 因 `growth_elapsed` 冻结而自然停住。`state_time += delta` 与浇水冷却倒计时保持原行为（暂停不冻结冷却）。
4. **完全取消旧“成熟时缺水 → 成长耗时 ×1.5（只罚一次）”**，无任何兜底：删除 `water_penalty_applied` 字段及 `plant()`/`tick()`/`_reset()`/`compute_care_score()` 中全部引用/判断；不修改 `growth_total`、不留 ×1.5；不浇水或害虫未清完的作物无限期停在 GROWING，不会因等待而成熟。浇水并清完害虫后从冻结进度原速继续，不重算、不额外加时。`watered_ok` 保留（到达成熟点时置 true）。
5. **虫害来源不变**：仍在进入 GROWING 时由 Plot 按既有概率掷一次；概率、数量、HP、武器、击杀逻辑不改。没有生成害虫就没有虫害暂停。
6. **暂停显示（标签四态）**：`CropGrowth.get_state_label()` 在 GROWING 且暂停时返回——只缺水 `缺水暂停`、只有害虫 `虫害暂停`、两者都有 `缺水+虫害暂停`；条件都满足返回 `成长中`。新增只读查询 `is_growth_paused()`（非 GROWING 或 data null → false；否则同判定）。现有 `Plot.get_prompt()` / `get_crop_status_text()` 已读取该标签，交互提示与顶部作物信息自动显示；未新增 HUD 节点/信号/toast，未改 HUD 布局/字体/autowrap/场景。
7. **数值与规则不变**：care 仍为 40 基础 + 水 20 + 肥料每次 15（最多 30）+ 无虫 20（上限 100），只删除已废除惩罚字段的判断；胡萝卜 45 / 南瓜 82·90、生长 10s/15s、发芽 5s、成熟窗口 5s、预警 5s、浇水冷却 5s、水需求 1、肥料 2 次/价格、害虫概率/数量全不改；不改 `Resources/Crops/*.tres`、`CropData.gd`；不新增枚举/数据字段。暂停期间仍可浇水/施肥/套种（现有规则不变）。
8. **BossPlot 不适用**：霸主养育仪式/BOSS/D-030 全部不变。
9. **DevTools**：`--grow-plots` / `Plot.debug_advance` 语义不改（只推进时间），但不会自动浇水/清虫；未浇水/有虫作物会停在 GROWING，调试/截图需真实照料或测试显式布置。

### 2. 素材与害虫视觉（Ladybug）

- **来源/许可**：`Assets/_inbox/Ladybug by Poly by Google - 0k_YwE0g_C9.glb`（原始包保持不动、不入 git）；`Assets/_inbox/SOURCE.txt` 第 12 行 CC-BY 段原文 `Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)`；**CC-BY 3.0，必须署名**，用途仅作害虫世界视觉。复制到 `Assets/Models/Props/Pest/Ladybug.glb`（运行时加载路径；本地保留，不入 git）；未修改模型内容/贴图/材质，不换材质、不加动画/音效/Collision，仅运行时缩放/居中。
- **引擎 probe 实测**（`tools/probe_glb.gd` 对 `res://Assets/Models/Props/Pest/Ladybug.glb`）：PackedScene；根 `Ladybug`（Node3D）子节点 1；1 个 glTF 节点/场景、1 网格节点、1 网格、2 primitives/surfaces、**760 tris**、691 顶点（初查）、2 材质 `lambert2SG`/`lambert3SG`、1 张内嵌 PNG 贴图（`ladyBugTxt`）、0 动画、0 骨骼（动画计数 0）；原始世界 AABB `pos=(-0.699212,-0.074549,-0.585715)` `size=(1.398424,0.519094,1.25082)`（约 1.398×0.519×1.251m）。
- **实现**：`Scenes/Props/Pest.tscn` 保留根 Area3D、CollisionShape3D（SphereShape3D radius 0.18、layer 2、mask 0、monitoring false、monitorable true）与 `Visual`；给 `Visual` 挂新脚本 `Scripts/view/PestVisual.gd`（+ `.gd.uid` 随脚本提交）；保留 `Visual/Body` 旧红球**仅作 fallback**。`PestVisual`（Node3D，纯视觉，无逻辑/无碰撞）：`MODEL_PATH := "res://Assets/Models/Props/Pest/Ladybug.glb"`、`TARGET_SIZE := 0.30`；`_ready()` 调 `_build_visual(MODEL_PATH)`；`_build_visual(path)` 先清理旧 `Model` 并恢复 fallback，再以 `ResourceLoader.exists` + `ResourceLoader.load` + `as PackedScene` + `instantiate()` 安全加载，任何一步失败只显示旧红球、不抛 SCRIPT ERROR；正常时在 `Visual/Model` 枢轴下实例化并隐藏 `Visual/Body`；合并子树可见 `MeshInstance3D` 的 AABB（应用节点变换），将最长边缩放到 0.30m，AABB 三轴居中到 Visual 原点（不贴地；旧红球/碰撞球心都在根节点中心）；初始不改朝向（未加 `MODEL_YAW_DEGREES`），不加飞行动画/朝向跟随；只读 `get_visual_mode()`（`"model"`/`"fallback"`）、`get_model_path()`（仅 model 返回 `MODEL_PATH`）、`is_visual_fallback()`；`_build_visual(missing)` 可测试安全回退与重建。视觉层无 CollisionShape/Area/StaticBody。
- **逻辑不变**：`Pest.gd` 不加载模型、不改碰撞；仅更新顶部注释。HP 5、`_radius=0.55`、`_height=0.35`、`_speed=0.8`、`setup()` 入 `pests` 组、`take_damage`→`plot.on_pest_killed`、`get_aim_plot`、绕圈/瞄准/生成数量与概率全部不变；`Plot._spawn_pests`/`_clear_pests`/`on_pest_killed` 不改。
- **D-028 关系**：D-028 的永久取消对其它新美术仍有效；本轮仅接入用户新下载并明确要求的 Ladybug，是**单项例外**，不借本轮恢复环境套件/HDRI/其它新美术导入。`docs/ASSET_LIST.md` 的 P1 害虫模型行改为 D-032 已接入（保留 D-028 历史与其它素材永久取消）。

### 3. Credits / 许可（19 → 20）

- `Assets/Licenses/CREDITS.md`：登记表追加 Ladybug 行（`Ladybug.glb`、Poly by Google、`https://poly.pizza/m/0k_YwE0g_C9`、**CC-BY 3.0（必须署名）**、用途“**害虫** Pest 世界视觉（PestVisual 运行时加载；按 AABB 最长边归一 0.30m、三轴居中；旧红球 fallback）”、下载日期 2026-12-15、路径 `Assets/Models/Props/Pest/`、原包 `_inbox/...`、probe 数据）；「必须展示的署名」末尾逐字追加：`Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)`；「许可信息完整性说明」追加 D-032（用户新下载并明确要求接入、SOURCE.txt 第 12 行 CC-BY 段须署名、D-028 单项例外、当前完整署名数 20）；顶部日期/状态更新至 D-032。
- `Scripts/ui/CreditsPanel.gd`：`CREDITS_HEADER := "素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）"`；`CREDITS_ENTRIES` 末尾追加 Ladybug 原文（第 20 条）；原 19 条不改、不重排（第 19 条仍 Antler）；注释中 19/18 旧计数更新为 20。未改面板布局/按钮/交互/其它许可条目。
- `README.md`：CC-BY 3.0 列表加入 `Ladybug（Poly by Google，害虫）`；D-032 许可段加入 Ladybug 必须展示署名原文；更新“当前制作名单 20 条”的现行表述；D-030 的 Antler 第 19 条与历史记录保留。
- `docs/ASSET_LIST.md`：顶部/§0 状态、Ladybug 到货/接入行（源、许可、probe、路径、fallback）、P1 害虫模型行改为 D-032 已接入、D-028 例外说明、当前无未登记候选；其它素材永久取消保留。`_inbox/SOURCE.txt`、原始包、其它许可条目不改。

### 4. 测试与验收

- **仍 15 个测试文件，不增不删**；旧断言替换而非保留：
  - `Tests/m2_growth_test.gd`（94 → **185**）：删除旧“缺水 ×1.5、约 12.5s 成熟、growth_total=7.5、干作物 watered_ok=false 可成熟”段（`_test_water_penalty`）；新增 D-032 纯逻辑：只缺水/只有害虫/双条件的冻结（≥100s）、标签四态与 `is_growth_paused()` 一致、发芽 5s 照常、浇水/清虫后按剩余 5.0s 成熟且不重置、成熟窗口 5s/预警 5s/怪物时间线保持、无 ×1.5/`growth_total` 不变、南瓜 15s 成熟永不变异与门槛、混种共享一份水/虫门槛、care 80/95/100 与价格 45/82/90；既有 `_test_timeline` 保持 5s 成长总时长。
  - `Tests/m2_plot_test.gd`（177 → **272**）：旧快进改为进入成长先清随机虫再推进；新增真实 Plot 集成——缺水暂停（标签/Prompt/CropInfo 缺水暂停 + `水 0/1`、`虫 0`；真实 E 不收获/不改状态/库存；浇水恢复 成长中 并按剩余 5.0s 成熟）；真实 Pest 节点路径（成长入口布置 2 只，4 伤害存活仍暂停、第 5 伤害经 `on_pest_killed` 击杀、清一只仍暂停、清完恢复成熟且不重置进度；HP 5/layer 2/model 视觉）；混种双条件（暂停中仍可套种/施肥、等待不消耗物品/不加冷却、只浇水仍 虫害暂停、清虫后恢复并进入异变预警）。
  - `Tests/m3_coplant_test.gd`（465 → **507**）：删除 dry carrot ×1.5 段，改为缺水暂停/浇水后剩余 5.0s 成熟；新增南瓜/混种共享水+虫门槛纯逻辑（标签四态与恢复）；既有场景快进改为进入成长清虫。
  - `Tests/m5_inventory_test.gd`（1936 → **1964**）：`_advance_clean` 改为进入成长时清虫后再推进剩余时间（不自动浇水/不绕过暂停）；新增真实 Plot 缺水暂停/真实 E 不消耗/等待不改库存/浇水恢复 5.0s 成熟/E 收获 45 流程；所有依赖快进成熟/预警的用例保持原期望。
  - `Tests/m5_run_flow_test.gd`（220 → **223**）：CreditsPanel header 改为 `全部 20 条必须展示署名`，新增 Ladybug 原文与 Antler 第 19 条断言；打开/关闭与 Vending Machine 等条目保持。
  - `Tests/arch_layers_test.gd`（845 → **930**）：CropGrowth 静态守卫（不再含 `water_penalty_applied`、无 ×1.5、GROWING 先判水/虫再 `growth_elapsed += delta`、care 去掉旧判断）+ 标签/is_growth_paused 行为；Pest 契约（Area3D、唯一 CollisionShape3D SphereShape3D 0.18、layer 2/mask 0/monitoring false/monitorable true、HP 5、0.55/0.35/0.8、pests 组、4+1 伤害经 `on_pest_killed`）；PestVisual（Visual 脚本、MODEL_PATH、TARGET_SIZE 0.30、安全加载链、正常 model/Model 有 mesh/Body 隐藏/无碰撞/AABB 0.30m 三轴居中、缺失路径 fallback 旧红球无 Model→重建 model、get_model_path、无动画/粒子/碰撞）；Pest.gd 逻辑函数无模型/碰撞改动；Credits 20 条逐条、第 19 Antler、第 20 Ladybug、header/source/注释 20、旧 19/18 头删除、README/ASSET_LIST/ARCH_LAYERS 登记、D-028 单项例外；D-030 Antler 第 19 条断言保留。
  - `Tests/m5_tutorial_test.gd`（保持 1856）：`HISTORY_MARKERS`/`HISTORY_MARKER_DOC` 加 `D-032`；F3 成熟前置改为先浇水→推进 5.1s→清虫→推进 5.1s；现行 9 份文档扫描通过，未放宽真正旧称守卫。
  - `m3_combat_test` / `m3_loop_test` 等 `debug_advance` 调用改为先满足水并在进入成长后清虫再推进；`m2_growth` 等保留并确认不回归的旧断言（时间线、施肥、虫率、品质、价格、商店、D-031 文案、D-030 Boss、D-028 布局、D-029 外壳等）。测试 helper 仅模拟正常玩家（浇水/清虫）再推进，不绕过暂停；随机虫害不决定测试结果。
- **全量 15 测试**：**15/15 PASS、断言总数 9881、0 FAIL**（m1=16、m2_growth=185、m2_plot=272、m3_combat=148、m3_economy=539、m3_coplant=507、m3_loop=226、m4_ritual=111、m4_boss=315、m4_result=68、m5_run_flow=223、m5_tutorial=1856、m5_inventory=1964、m5_hud=2521、arch_layers=930；2026-12-15 全量复跑）。`check` PASS（0 project errors、1 条证书白名单噪声）。D-032 增量：m2_growth +91、m2_plot +95、m3_coplant +42、m5_run_flow +3、m5_inventory +28、arch_layers +85（合计 +344）；D-031 的 9537、D-030 的 9499 等仅历史。
- **真实窗口验收（D-032）**：探针 `Tests/_tmp/d032_growth_probe`（不入 git；真实窗口加载真实 Level01/HUD/Plot01–04/Pest/PauseMenu/CreditsPanel；真实按键选中种子/喷壶/肥料、真实左键种植/浇水/套种/施肥、真实 E；在 Plot 成长入口强制生成真实 Pest 节点，不改正式概率/生产代码；真实 ESC 与鼠标点制作名单）：**1280×720：118 checks / 0 failed；1920×1080：118 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖见 README「D-032」与 TECH_SPEC §8。perf：1280×720 avg_fps 298.9 / Engine fps 116 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 300.2 / Engine fps 102 / draw_calls 115 / primitives 6250。
- **HUD 文案实测**：最长混种双条件 Prompt 宽 739 逻辑像素 < 800 固定宽；CropInfo 文本 702 逻辑像素，Label 因最小尺寸自适应向左扩展至 x=434..1136（视口 1152 内），不截断/不溢出/不与 HPBar/TimerLabel/ItemBar 重叠；两分辨率实拍 0 截断；未改 HUD 布局、字体、autowrap 或节点。
- **回归探针**：D-030 `Tests/_tmp/d030_boss_probe` 的 Credits 断言 19→20，新增第 20 条 Ladybug 与 header 20 检查；两分辨率各 **240 checks / 0 failed**（D-031 后为 239；D-030 Boss/Antler 仍通过）；D-031 `Tests/_tmp/d031_text_probe` 两分辨率各 **134 checks / 0 failed**（D-031 文案未改）；D-029 探针的历史 18 条不为当前基线。
- **验收截图（5 张，新拍；旧图不重拍）**：`docs/images/m5_d032_water_paused.png`（1920×1080，未浇水胡萝卜 缺水暂停、水 0/1、进度冻结 10%）、`m5_d032_pest_paused.png`（1920×1080，已浇水胡萝卜 + 可见 Ladybug 害虫 虫害暂停、水 1/1、虫 1）、`m5_d032_both_paused_1280.png`（1280×720，混种双条件 缺水+虫害暂停 最长文案）、`m5_d032_resumed_mature.png`（1920×1080，浇水+清虫后恢复并成熟可收割）、`m5_d032_credits_ladybug.png`（1920×1080，CreditsPanel 滚动至第 20 条 Ladybug，Antler 第 19 条仍在上方）。D-031/D-030/D-029 及更早截图保留历史。

### 5. 取代关系、边界与后续

- **取代关系**：D-032 废除 D-019 的“成熟时缺水 → 成长耗时 ×1.5（只罚一次）”与“害虫只影响品质（不影响成长）”旧规则；D-019 其余数值/规则、D-025 物品栏/交互、D-030 Boss/Antler、D-031 文案保持不变；D-001~D-031 原文不改。
- **未改**：D-031 任何台词/商店文案/价格/解锁/购买/核心消耗/错误与成功文案；HUD 布局/场景布局/坐标/字体/autowrap；Boss/D-030/D-029、关卡、怪物、武器、音频、菜单、设置（CreditsPanel 内容/计数除外）；成长时间、发芽/窗口/预警、水需求/冷却、虫害概率/数量、肥料、价格、品质加成、核心回收、`.tres`；`Pest.gd` 逻辑/碰撞/HP/绕圈/瞄准、害虫生成概率；模型文件/材质/贴图；未新增状态枚举/数据字段/测试文件/素材/动画/音效/特效；不补喷壶购买提示；不重开其它新美术导入。D-028 的永久取消对其它新素材仍有效，Ladybug 为单项例外。
- **提交（本地，默认不推送）**：`4a0d633`（feat(m5)：CropGrowth 成长硬暂停 + PestVisual/Ladybug + Credits 20）、`79d7af5`（test(m5)：D-032 测试/旧快进与 Credits 19 适配，15 测试 9881 断言）、docs 收尾（本条目所在提交，含 docs/README/CREDITS 与 5 张 `m5_d032_*` 截图）；未提交 `_inbox/`、`Ladybug.glb`、`.import`、临时探针/日志/任何二进制；未 push/force/改写历史。
- **下一步**：**D-033** 待用户任务；喷壶购买提示仍待用户另行决定；D-032 真实窗口探针与 5 张截图已收尾，用户实机试玩与 GitHub 推送待用户处理。


## D-033 商店文本修正 + 水肥成功文本 + 肥料一次性 +30 + 核心死亡位置（用户拍板，2026-12-16；下一编号 D-034）

> 关联：D-019 作物/品质/肥料 / D-025 物品栏与核心掉落的 E 拾取 / D-026 霸主核心通关 / D-030 Boss / D-031 商店与阿豆文本 / D-032 成长硬暂停。用户已确认 D-032 试玩手感通过；本轮只做用户确认的 4 组修正（两项商店描述、普通地块成功文本、肥料一次性 +30 与连带台词/提示、核心死亡位置落点），不改 M6 打包、PLAY.txt、正式音频、NPC 动画或其它新内容。D-001~D-032 原文、旧审计、旧截图不改。

### 1. 商店文本与物品提示（逐字）

- **自动售货机仅改两项描述**：S01 `pitchfork` 草叉（20 金）`可以用来对付害虫，也可以用来对付作物`（原文 `反正是用来对付作物的`）；S06 `pistol` 手枪（150 金）`七步之内，枪又准又快`（原文 `七步之内，枪有准又快`，只把“有”改为“又”）。两条均无句末标点。
- **未改**：其余 7 项描述、全部 9 项名称/实际价格/顺序/解锁/购买规则/步枪 `price_text`（`300金且物品栏内至少有一个基础核心`）、`ShopPanel.gd` 逻辑/布局/场景、错误与成功文案均不变。
- **`RunState.get_item_use_hint("fertilizer")`**：改为逐字 `左键：对作物施肥（每株最多 1 次，收获售价 +30）`（旧 `左键：对作物施肥（+15 品质，每株最多 2 次）` 作废）；其余 14 个 item_id 的用途提示不变。
- **阿豆台词**：仅把组 1 第 3 句替换为逐字 `也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。`；句数/组名/触发/API/其它 15 句不变（仍 4/5/3/3/1、共 16 句）。组 0、组 1 其它句、组 2/3/4 与 `GuideNPC`/`SpeechBubble` 逻辑不改。
- **普通地块成功文本**：浇水成功返回逐字 `浇水成功！`；施肥成功返回逐字 `施肥成功！`。BossPlot 仪式成功文案维持逐字 `仪式 1/3 完成：已浇水` / `仪式 2/3 完成：已施肥`；失败提示不变（普通地块第 2 次施肥上限自然变为 `施肥已达上限（1/1）`；水量已够仍为 `水量已够（1/1）`）。

### 2. 肥料机制（一次性 +30，不动品质基础公式）

- **次数**：任何作物（含混种体）每株只能施肥 1 次。`Resources/Crops/carrot.tres` 与 `pumpkin.tres` 的 `fertilize_max` 2 → 1；`CropData.gd` 默认值同步为 1。`CropGrowth.fertilize()` 仍保留状态限制与 `fertilized_count >= data.fertilize_max` 判断；第 2 次失败且不消耗肥料；混种体共享同一份 `fertilized_count`（套种不重置，仍只 1 次）。
- **删除旧肥料品质加成**：删除 `CropGrowth.FERTILIZE_BONUS`（15）与 `FERTILIZE_BONUS_CAP`（30），`compute_care_score()` 只保留原基础公式 `clamp(40 + 水达标 20 + 无虫害 20, 0, 100)`。D-032 后水 + 无虫条件已强制满足，正常成熟作物 care 仍为 **80**，施肥不再把 care 变为 95/100。品质基础计算、`quality_multiplier()`（`0.8 + clamp(care,0,100)/100×0.7`）与南瓜基础品质价（60 × 品质倍率：care80→82）保留，不整体删除品质系统。
- **新增统一加算常量**：`CropGrowth.FERTILIZE_VALUE_BONUS := 30`；只在最终结算值上加一次，不进入品质倍率/公式，不改变核心基础价值公式，不改变品质显示数值。
- **直接收获**：`get_harvest_price()` 与 `harvest_early()` 都在原有基础/品质价结算完成后，若 `fertilized_count > 0` 再加 30（两函数结果一致）。未施肥返回原价；已施肥：胡萝卜 45→**75**、南瓜（care 80）82→**112**。`harvest_early()` 在 `_reset()` 清空施肥计数之前完成加算；`harvested` 信号的 care 仍为 80。
- **变异掉核**：`Plot.on_monster_killed()` 先按既有 `RunState.core_value(base_price, care)` 得基础值，若 `_crop.fertilized_count > 0` 再加 30（基础/强化都适用）；不改 `RunState.core_value()` 公式。未施肥/已施肥：普通基础核心 136/**166**；混种强化核心 408/**438**。混种体允许施肥（1 次共享），其 +30 加在强化核心价值上。未施肥核心值不变（136 / 408）。
- **霸主核心不适用**：BossPlot 的 `boss_core` 是通关任务物品，`value=-1` / `ammo=-1`，**不 +30**；BossPlot 不接入作物肥料规则。
- **成功才消耗**：`Plot.fertilize_crop()` 仍只在成功时消耗选中肥料并自动选槽、emit `fertilized`；失败/上限/未选中/空地/怪物/霸主地不消耗。`get_crop_status_text()` 的 `肥 n/max` 自然显示 `肥 1/1`。

### 3. 核心死亡位置落点

- **普通/强化核心**：`Plot.on_monster_killed(monster)` 在 `_crop.reset_after_monster()` 之前记录 `monster.global_position`（回调时 monster 仍有效；实例异常时用最后已知位置，绝不退回田地中心）。生成 `CorePickup` 后：xz 始终等于死亡 xz；在死亡 xz 从死亡位置上方朝下对物理层 1 的 body 求地面（忽略 Area，排除玩家/怪物/霸主），命中则 `y = 地面 y + 0.35`；无物理世界/无命中（测试/无地面）时保留死亡 xz，`y = 死亡全局 y + 0.35`。删除旧 `global_position + (0,0.35,0)` 田地中心落点。普通胡萝卜萝卜怪掉基础核心，混种体掉强化核心；掉落类型/数量/价值公式不变。
- **霸主核心**：`Boss._die()` 调用 `plot.on_boss_defeated(global_position)`，传入死亡瞬间位置（保留 `plot` 判空与 `_boss_core_spawned` 守卫）。`BossPlot.on_boss_defeated(death_position: Vector3 = Vector3.INF)` 接收并使用死亡位置；未传入时用仍有效的 `_boss.global_position`，都没有时才用 BossPlot 自身位置。`BossPlot` 生成恰好 1 个 `BossCorePickup` 时使用死亡 xz + 地面 + 0.35；Boss 在空中（震地跳起）死亡也按死亡 xz 落到对应地面；无地面时保留死亡 xz 兜底。
- **删除旧路径**：BossPlot 的 `_find_boss_core_drop_position()` 玩家侧候选逻辑与 `_ground_position_at()` 旧实现整体删除，不再存在旧调用路径；不再使用「田地中心 / 玩家侧附近」旧落点。
- **未改**：死亡回调时序（`monster`/`boss` 回调期间仍可用）、核心掉落类型/数量/概率、二阶段召唤的强化萝卜怪仍无 plot/无任何核心掉落（D-030 既有规则不变）、`CorePickup`/`ItemPickup` 的 E 拾取方式与范围、Boss 击败回调的 toast/标记/停表/结算流程。

### 4. 测试与验收

- **测试文件仍 15 个，不增不删**；旧断言全量替换而非保留：
  - `m2_growth_test` 185→**198**：删旧 care 95/100、肥料 +15 与两次施肥成功断言；新增 D-033 一次性、care 仍 80、第 2 次失败、直接收获 45/75 与 82/112、`FERTILIZE_VALUE_BONUS=30`、`fertilize_max=1`、混种共享仍 80。
  - `m2_plot_test` 272→**303**：普通地块水/肥成功文本、第 2 次失败不消耗、`肥 1/1`；南瓜 112 收获、`harvested` care 80；无地面普通怪死亡位置核心 166（xz=死亡 xz、非田地中心、y=死亡 y+0.35）；有地面（测试 StaticBody）混种体空中死亡核心 438（y=地面+0.35）；未施肥 408、未施肥/已施肥 136/166 与 408/438；混种体第 2 次施肥失败。
  - `m3_economy_test` 539→**541**：D-033 草叉/手枪描述逐字、旧描述不再出现、肥料提示逐字。
  - `m3_coplant_test` 507→**510**：套种流程改施肥 1 次 + 第 2 次失败不消耗（仍保留 1 个肥料）、混种 care 80、强化核心 438；pistol 新描述断言。
  - `m3_loop_test` 保持 **226**：普通地块浇水成功断言改为 `浇水成功！`。
  - `m4_ritual_test` 111→**113**：BossPlot 击败核心 xz=Boss 死亡 xz；无地面时 y=死亡 y+0.35。
  - `m4_boss_test` 315→**324**：Boss 核心落点 = Boss 死亡 xz 地面+0.35、非旧玩家侧/地块中心；Boss 空中（4.6m）死亡也落到死亡 xz 对应地面；二阶段召唤精英击杀无核心/无掉落。
  - `m5_inventory_test` 1964→**1962**：商店新描述、肥料提示、南瓜 112/care80、第 2 次施肥失败不消耗与 `肥 1/1`、浇水成功文本；旧 care100/90 断言删除。
  - `m5_hud_test` 保持 **2521**：肥料 ItemInfo 新提示逐字；HUD 布局/节点数不变。
  - `m5_tutorial_test` 1856→**1859**：组 1 第 3 句逐字与 KEY_PHRASES 更新、`HISTORY_MARKERS`/`HISTORY_MARKER_DOC` 加 D-033、生产脚本/场景旧 D-033 文本扫描项、F2 肥料状态 0/1→1/1 与新成功文本。
  - `arch_layers_test` 930→**993**：D-033 契约（RunState 描述/提示、阿豆逐字、`fertilize_max=1`、无旧肥料常量、care 仅水+无虫、get_harvest_price/harvest_early 加算顺序、Plot 成功文本/死亡位置落点/射线层与排除、Boss 传参、BossPlot 死亡位置解析/旧方法删除/boss_core -1、行为值 45/75、82/112、136/408、166/438）。
  - 其余 `m1_movement_test` 16、`m3_combat_test` 148、`m4_result_test` 68、`m5_run_flow_test` 223 不变。
- **全量 15 测试**：**15/15 PASS、断言总数 10005、0 FAIL**（m1=16、m2_growth=198、m2_plot=303、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993；2026-12-16 全量复跑）。D-033 增量：m2_growth +13、m2_plot +31、m3_economy +2、m3_coplant +3、m4_ritual +2、m4_boss +9、m5_tutorial +3、m5_inventory −2、arch_layers +63（合计 +124）；D-032 的 9881 等仅历史。
- **真实窗口验收（D-033）**：新探针 `Tests/_tmp/d033_probe`（不入 git；真实窗口加载真实 Level01/HUD/Plot01–04/BossPlot/ShopPanel/GuideNPC/SpeechBubble/CreditsPanel；真实按键选种子/喷壶/肥料、真实左键种植/浇水/施肥、真实 E/F、真实鼠标点 ShopPanel 购买/关闭）在 1280×720 与 1920×1080：**均 156 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖：ShopPanel 9 项（S01/S06 新描述逐字可见、布局不截断、锁定/购买/步枪核心规则/关闭按钮）；普通地块 `浇水成功！` 与第 2 次 `水量已够（1/1）`；南瓜成熟后真实施肥成功、HUD `肥 1/1`/`品质 80，价值 112 金`、第 2 次 `施肥已达上限（1/1）` 不消耗、E 收获 112；直接收获 45/82/75/112；普通怪死亡位置基础核心 166（不落田地中心、y=地面 0+0.35、真实 E 拾取）；混种体强化核心 438（死亡 xz）；BossPlot 仪式文案不变；二阶段召唤精英击杀无掉落；Boss 空中 4.6m 死亡 → `BossCorePickup` 在死亡 xz 地面 0.35、value/ammo=-1、真实 E 拾取、旧玩家侧/地块中心落点不再使用；阿豆组 1 第 3 句新文本（真实 F 触发组 1 + 真实 E 翻页）；HUD 肥料提示逐字且自动换行后不截断；Credits 仍 20 条；HUD 根 15 节点/操作行/布局不变。
- **回归探针（更新后重跑，两分辨率）**：`Tests/_tmp/d031_text_probe` 已更新草叉/手枪描述、草叉按钮逐字、组 1 第 3 句 → 各 **134 checks / 0 failed**；`Tests/_tmp/d032_growth_probe` 已更新水/肥成功文本与 `肥 1/1` 状态 → 各 **118 checks / 0 failed**（perf：1280×720 avg_fps 301.8 / Engine fps 105 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 302.9 / Engine fps 138 / draw_calls 115 / primitives 6250）；`Tests/_tmp/d030_boss_probe` 已更新霸主核心死亡位置预期 → 各 **242 checks / 0 failed**（D-030 当时 239、D-032 后 240 为历史）。旧 D-032 截图在回归时未被改动（恢复原图，保留历史）。
- **验收截图（5 张，新拍 1920×1080；旧图不重拍）**：`docs/images/m5_d033_shop_texts.png`（自动售货机内草叉/手枪新描述 + 9 项布局）、`m5_d033_water_success.png`（普通地块 `浇水成功！` + 水 1/1）、`m5_d033_fertilize_pumpkin_112.png`（`施肥成功！` + `肥 1/1` + 成熟南瓜 `品质 80，价值 112 金`）、`m5_d033_core_death_drop.png`（基础核心 166 位于萝卜怪死亡位置、不在田地中心）、`m5_d033_boss_core_death.png`（霸主核心位于 Boss 空中死亡 xz 对应的地面位置，不在旧玩家侧/BossPlot 落点）。

### 5. 取代关系、边界与后续

- **取代关系**：D-019「肥料每次 +15 品质、每株最多 2 次」旧规则被本轮取代（D-019 的基础 care/品质公式、南瓜基础品质价与其余数值保留）；D-031 的草叉/手枪描述、阿豆组 1 第 3 句与肥料物品提示被本轮更新（D-031 其余文案、9 项其它描述、16 句结构与组名/触发保持）；D-025/D-026/D-030 的核心落点旧口径（地块中心 / 玩家侧附近）更新为死亡位置 xz + 地面 +0.35；D-032 成长硬暂停/标签/Ladybug/Credits 20 不变；D-001~D-032 原文不改。
- **未改**：D-032 成长暂停/发芽/成熟/异变节奏、水需求/冷却、虫害概率/数量、Boss 招式/HP/阶段、商店价格/解锁/购买/步枪核心规则、HUD 布局/节点数、Credits 20 条、素材/许可、15 个测试文件数量、Level01 布局、D-030 Antler、D-032 Ladybug、M6 打包/PLAY.txt/正式音频/NPC 动画；不新增/减少核心掉落类型或数量，不改二阶段召唤精英无掉落规则，不给霸主核心 +30。
- **提交（本地，默认不推送）**：`c8887aa`（feat(m5)：商店文本/水肥成功提示/肥料一次性 +30/核心死亡位置落点）· `ed4652a`（test(m5)：文本/肥料/掉落位置断言适配并重算全量断言）· docs 交接收尾（本条目所在提交，含 docs/README 与 5 张 `m5_d033_*` 截图）；未提交 `_inbox/`、临时探针/日志/二进制；未 push/force/改写历史。
- **下一步**：**D-034** 待用户任务；M6 打包仍未开始，随后由用户决定音频/发布口径；D-033 真实窗口探针与 5 张截图已收尾，用户实机确认新数值/落点与 GitHub 推送待用户处理。

## D-034 M5 缩减范围收口 + M6 作品集打包/发布（用户确认并授权，2026-12-16；下一编号 D-035）

> 关联：D-003（二进制不入 git）/ D-019（数值与作物规则）/ D-029（游戏外壳与音频总线）/ D-033（最后一轮玩法内容）。本轮用户明确确认：4 个占位 SFX（无音乐）作为最终音频、不补喷壶购买提示、跳过 NPC 动画、D-033 实机确认通过、进入 M6；并要求直接完成 M5 收口、M6 打包与 zip、本地提交、GitHub 推送与 Release。D-001~D-033 原文、旧审计与旧截图不改；源码许可仍待定，**不擅自添加项目源码许可**；M6 不改玩法、数值、关卡、HUD、美术、Credits 或测试文件数量。

### 1. 版本与范围决定

- 发布版本/标签：`v1.0.0-demo`；zip 文件名：`SowMelons-win64-v1.0.0-demo.zip`；只做 GitHub Release，不做 itch.io。
- M5 最终范围：4 个占位 SFX 定稿（`hurt.wav` / `kill_it.ogg` / `recycle.wav` / `shot.wav`，Music 总线留空）；不新增正式音乐/音效；不补喷壶购买提示；跳过 NPC 动画；不新增关卡/存档/联机；源码许可待定。
- D-034 是打包与发布决策，不改变 D-019/D-021/D-025/D-026/D-029/D-030/D-031/D-032/D-033 的任何玩法/数值/布局/文本行为。15 个测试文件仍不增不删。

### 2. M6 打包、README 与展示素材

- **`tools/build_exe.ps1`**：`PLAY.txt` 更新为当前 12 项操作（WASD/鼠标/Shift/Space/E/左键/1–5/Q/F/ESC/R/F3）；zip 先 staging 到 `build/package`，打包 `SowMelons.exe`、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v<Version>.md`、`Assets/Licenses/CREDITS.md`、`GODOT_LICENSE.txt`；任一必需文件缺失即构建失败；默认 `-Version 1.0.0-demo` 不变。D-034 曾修正编辑后的 `.ps1` 必须为 UTF-8 BOM（Windows PowerShell 5.1 解析要求）。
- **导出修正**：`export_presets.cfg` 的 `exclude_filter` 增加 `build/*,dist/*,logs/*,tools/*,Tests/*,docs/*,_inbox/*`，避免开发工具、引擎编辑器缓存、测试、打包中间文件和原始素材混入 PCK（试构建曾包含 `tools/engine/editor_data/cache`，已排除并复验）。该改动只影响发布内容，不改变场景/脚本资源与玩法。
- **引擎许可**：新增根 `GODOT_LICENSE.txt`（Godot Engine 4.8 MIT，版权 Godot Engine contributors、Juan Linietsky、Ariel Manzur），随 zip 与 Release 下载包提供；它不是项目源码许可。
- **README**：顶部增加下载/运行/操作入口、GIF 与 6 张展示截图（主菜单、阿豆阶段对话、浇灌/施肥与 112 金南瓜、自动售货机、霸主南瓜震地、制作名单 20 条）；更新 M3/M5/M6 状态、当前基线、用户确认、测试计数、占位音频定稿、引擎许可与发布包说明；源码许可保持“待定”。
- **Release Notes**：新增 `docs/RELEASE_NOTES_v1.0.0-demo.md`，随 zip 作为 `RELEASE_NOTES_v1.0.0-demo.md` 提供，并用于 GitHub Release 正文；内容包含下载/运行、玩法、12 项控制、范围说明、许可入口与验证记录。
- **展示 GIF**：`docs/images/m6_gameplay.gif`，960×540、33.93 秒循环、15,944,348 bytes（约 15.2 MB）；由不入 git 的临时探针 `Tests/_tmp/m6_demo` 驱动真实 MainMenu/Level01 录制（Movie Maker 15 fps 源帧），部分段落使用调试快进与直接状态设置，**不是连续手打通关录像**；截图仍沿用既有真实截图并保留历史图，不重拍。
- **测试**：仅在既有 `Tests/m5_tutorial_test.gd` 的 `HISTORY_MARKERS` / `HISTORY_MARKER_DOC` 增加 `D-034`（现行文档扫描允许新的发布/历史行），不改断言行为；15 个测试文件数量不变。

### 3. 验证结果（2026-12-16）

- **`tools/dev.ps1 check`**：PASS（0 project errors；1 条证书白名单噪声）。
- **全量 15 测试**：全部退出码 0、`RESULT: PASS`；断言总数 **10005**（m1=16、m2_growth=198、m2_plot=303、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993）；D-033 的 10005 断言基线保持。
- **完整构建**：`tools/build_exe.ps1` 完成 headless 导入、release 导出、窗口冒烟实拍与 zip；导出 exe 108,625,400 bytes（103.59 MB），冒烟日志仅证书白名单噪声、0 工程错误；zip 38.48 MB（40,344,997 bytes），SHA256 `05D5E811D3CACD08590622DE265FFF62CE08EFE6E2EED19F67212FF8723CC6D2`。
- **zip 清单**：恰好 6 个条目——`SowMelons.exe`、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.0.0-demo.md`、`GODOT_LICENSE.txt`、`Assets\Licenses\CREDITS.md`；无 `tools/`、`Tests/`、`docs/`、`build/`、`dist/`、`logs/`、`_inbox/` 进入发布包。
- **隔离验证**：zip 解压到独立临时目录、使用独立 APPDATA 启动；真实窗口截图确认主菜单 1280×720、Level01 1280×720 与 1920×1080；日志 0 条非白名单错误。已人工查看三张截图（标题/菜单、Level01 出生视角、HUD/资源显示正常）。
- **探针回归**：D-033 真实窗口探针（1280×720 / 1920×1080 各 156 checks / 0 failed）与 D-032 118×2、D-031 134×2、D-030 242×2 为 D-033 后已有回归证据；D-034 未改游戏运行逻辑，未新写或重跑这些探针。测试与构建证据日志在 `logs/m6_final_*`、`logs/export_*`、`logs/export_smoke*`（均 gitignored）。

### 4. Git 与 GitHub Release

- **提交**：`2f9272a`（feat(m6)：D-034 打包与发布——发布包/许可/GIF/README/导出过滤/测试标记）· 本条所在 docs 收尾提交（D-034 决策、交接、构建证据与发布记录）；D-001~D-033 历史提交一起随 `main` 首次推送；未 force push、未改写历史。
- **发布**：`origin` 为 `https://github.com/Lemon-507/sow-melons-reap-beans.git`（public）；推送 `main` 与标签 `v1.0.0-demo`；GitHub Release：[v1.0.0-demo](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.0-demo)，上传同一 `SowMelons-win64-v1.0.0-demo.zip`。本地发布产物 `build/SowMelons.exe` 与 `dist/SowMelons-win64-v1.0.0-demo.zip` 均 gitignore，不入 git。
- **发布授权**：用户本轮明确授权直接执行 push 与 GitHub Release；此前 D-025~D-033 的“由用户自行推送”历史记录保留为历史。后续任何新 push、标签移动或重新 Release 仍需用户明确授权。

### 5. 已知问题与后续

- **D-035 待用户给任务**；源码许可仍待定。M5 的占位音频/无喷壶提示/无 NPC 动画按 D-034 用户拍板保留，不作为缺陷；正式音乐/音效、NPC 动画、自动保留按钮等以后如需再做，按新任务处理。
- **发现但未改的 D-033 显示问题（保持冻结范围）**：已施肥胡萝卜的成熟提示仍显示基础价 `45` 金，而实际 E 收获为 `75` 金（提示文本取基础价字段；肥料结算本身正确）。D-034 未改该行为；是否另立 D-035 修复由用户决定。该问题已记录在 `docs/NEXT_SESSION_PROMPT.md`，不应误认为 D-034 引入。
- **边界**：不改 D-028 最终布局与素材导入限制；之后如做正式音频/新内容需用户提供素材、许可与明确范围；不得把本次发布当作可随意推送/改标签的授权。

## D-035 源码许可 All rights reserved + 已施肥胡萝卜提示价修复（用户拍板，2026-12-16；下一编号 D-036）

> 关联：D-033（肥料一次性 +30 与提示文本）/ D-034（M6 发布）。用户在 D-034 发布后明确选择源码许可 **All rights reserved**，并要求修复“已施肥胡萝卜成熟提示仍显示 45 金，实际 E 收获 75 金”的显示问题。D-035 不改玩法数值、关卡、HUD 布局、美术、Credits，不增删测试文件，也不移动 `v1.0.0-demo` 标签或改动既有 Release 资产。

### 1. 源码许可（All rights reserved）

- 新增根目录 `LICENSE`：`Copyright (c) 2026 Lemon-507. All rights reserved.`。项目原创源码、场景、脚本、工具与文档仅作作品集展示，未经版权人书面许可不得复制、修改、合并、发布、分发、再许可、销售或以其它方式使用；**非开源许可**。
- 适用范围明确区分：第三方模型/音频等仍按 [Assets/Licenses/CREDITS.md](../Assets/Licenses/CREDITS.md) 各自许可；Godot 引擎仍按 `GODOT_LICENSE.txt` 的 MIT 许可。README 的当前源码许可段改为 All rights reserved，并在顶部注明 D-035 尚未发布。
- D-034 的决策/README/交接历史、`v1.0.0-demo` 发布包内的 README/Release Notes 仍保留当时的“待定”说明；这些是历史，不追溯改写。D-034 标签与资产保持不变。D-035 暂未改动 `tools/build_exe.ps1` 与 zip；若发布包含 D-035 的新版本，应将 `LICENSE` 纳入发布包并另写该版本 Release Notes。

### 2. 已施肥胡萝卜提示价 bug

- **原因**：D-033 在 `CropGrowth.get_harvest_price()` / `harvest_early()` 中加入“已施肥 +30”，实际 E 收获 45→75；但 `Plot._carrot_prompt()` 的 MATURE / MUTATING 分支仍用基础字段 `_crop.data.early_harvest_price`，所以提示继续显示 45。D-033 当时未覆盖该显示路径；D-034 记录为“发现但未改”的冻结项，现在由用户要求修复。
- **修复**：`Scripts/world/Plot.gd` 的胡萝卜成熟与异变预警提示改用 `_crop.get_harvest_price()`（南瓜已有同样口径）。未施肥胡萝卜仍显示 `价值 45 金`；已施肥显示 `价值 75 金`。收获/核心结算、care/品质、水肥规则、BossPlot 提示与其它文本均不变。
- **明确的行为**：E 收获仍由 `plot.interact` / `harvest_early()` 结算，修复前后实际数值都为 45/75；D-035 只修正提示显示，使 UI 与 D-033 已批准的“+30”规则一致。

### 3. 测试与验证（2026-12-16）

- **测试文件仍 15 个，不增删**。`Tests/m2_plot_test.gd` 303→**309** 断言：新增 6 条（2 条布置校验 + 成熟/异变预警各 2 条）；原“已施肥场景成熟提示价值 45”断言改为 75（该断言原先实际锁住了 bug）。`Tests/m5_tutorial_test.gd` 仅在 `HISTORY_MARKERS` / `HISTORY_MARKER_DOC` 增加 `D-035`，不改断言行为。
- **全量结果**：`check` PASS（0 project errors、1 条证书噪声）；**15/15 PASS、断言总数 10011、0 FAIL**（m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993）。
- D-035 未改真实窗口探针脚本，也未重跑 D-033/D-032/D-031/D-030 探针；其此前记录仍是 D-033 后证据。D-033 的 10005 断言与 D-034 发布包验证为历史。

### 4. Git、发布与后续

- **提交（本地）**：`95c0eb7`（fix(m5)：D-035 源码许可 All rights reserved 与已施肥胡萝卜提示价修复——`LICENSE` / `Plot.gd` / 两个测试文件）· 本条所在 docs 收尾提交（README、HANDOFF、NEXT_SESSION_PROMPT、TECH_SPEC、VS_PLAN、ARCH_LAYERS、ASSET_LIST、本决策）。**未 push、未创建新标签、未创建或修改 Release**。
- **发布状态**：`v1.0.0-demo` 仍是当前公开 Release，zip 仍是 D-034 的 `05D5E811...`（不含 `LICENSE` 和 D-035 提示修复），不得覆盖其标签/资产。是否将 D-035 作为新版本发布（建议 `v1.0.1-demo`，并 push）需用户明确确认；届时再更新 `build_exe.ps1` 的发布包清单、撰写 `RELEASE_NOTES_v1.0.1-demo.md`、重新构建并验证。
- **D-036** 待用户给任务；源码许可不再是未决项。正式音乐/音效、NPC 动画、自动保留按钮等仍不纳入本版；后续任何 push/发布/许可变更均需用户明确授权。

## D-036 v1.0.1-demo 补丁发布（用户授权，2026-12-16；下一编号 D-037）

> 关联：D-035（源码许可 All rights reserved + 已施肥胡萝卜提示价修复）/ D-034（`v1.0.0-demo` 发布）。用户明确指示“推送并发布 v1.0.1-demo”：本轮只将 D-035 的两项后续改动作为补丁版本发布，不改玩法、数值、关卡、HUD/UI、美术、音频、Credits，不增删测试文件；保留 `v1.0.0-demo` 的标签、Release 与资产不动。D-001~D-035 的历史决策原文不改。

### 1. 发布范围与打包

- **版本**：tag/Release `v1.0.1-demo`，附件 `SowMelons-win64-v1.0.1-demo.zip`；只发布 GitHub Release（不做 itch.io）。
- **`tools/build_exe.ps1`**：默认 `-Version` 由 `1.0.0-demo` 改为 `1.0.1-demo`；zip staging 清单加入根 `LICENSE`；文件头注释同步为 7 项发布包内容。未经改动的打包校验仍要求所有必需文件存在。
- **发布包**：zip 恰好 7 个条目——`SowMelons.exe`、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.0.1-demo.md`、`LICENSE`、`GODOT_LICENSE.txt`、`Assets\Licenses\CREDITS.md`；不含 `tools/`、`Tests/`、`docs/`、`build/`、`dist/`、`logs/`、`_inbox/`。
- **Release Notes**：新增 [RELEASE_NOTES_v1.0.1-demo.md](RELEASE_NOTES_v1.0.1-demo.md)，随 zip 提供并作为 GitHub Release 正文；说明源码许可、提示价修复、相对 `v1.0.0-demo` 的未改项、操作、范围、许可与验证记录。
- **`export_presets.cfg`**：Windows `application/file_version` 与 `application/product_version` 由 `1.0.0.0` 改为 `1.0.1.0`，使 exe 版本属性与补丁发布一致；不涉及导出资源、玩法或 PCK 内容。
- **README**：标题、下载入口、zip 名与发布包清单更新为 `v1.0.1-demo`；顶部说明 D-035 两项改动已随补丁发布；更新 M6 状态、D-035 发布状态与新增 D-036 小节；当前验收基线、文档索引与测试行同步。D-034 的 `v1.0.0-demo` 历史记录保留。
- **测试标记**：`Tests/m5_tutorial_test.gd` 的 `HISTORY_MARKERS` / `HISTORY_MARKER_DOC` 增加 `D-036`（允许带 `D-036` 的现行文档历史行），不改断言行为；测试文件仍 15 个。

### 2. 验证（2026-12-16）

- **静态检查**：`tools/dev.ps1 check` PASS（0 project errors；1 条证书白名单噪声）。
- **全量测试**：15/15 PASS、**10011** 断言、0 FAIL（m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993）；D-036 未改运行时代码，计数保持 D-035 基线。
- **完整构建**：`tools/build_exe.ps1`（`logs/m6_d036_build3.txt`，gitignored）完成 headless 导入、release 导出、窗口冒烟与 zip；冒烟日志仅证书白名单噪声、0 工程错误。exe 108,625,400 bytes（103.59 MB），文件/产品版本 `1.0.1.0`。
- **zip**：40,347,744 bytes（38.48 MB），SHA256 `FFFA38D111A9CB0F592085538C9960CBD3320076FA71F4FB79A47ED226672751`；7 个条目（见 §1）。
- **隔离启动**：zip 解压到 `Tests/_tmp/d036_final`（gitignored），以独立空 APPDATA 启动；主菜单 1280×720、Level01 1280×720 与 1920×1080 均 exit=0 并生成截图；日志中仅 6 次证书白名单噪声，无 `SCRIPT ERROR` / `Parse Error` / `USER ERROR`；已查看三张截图，标题/菜单、出生视角、HUD 与资源显示正常。
- **历史资产**：`v1.0.0-demo` 的标签与 Release 保持 D-034 状态（标签解引用仍指向 `34e8ff5`；zip 仍 40,344,997 bytes、SHA256 `05D5E811...`），未移动或覆盖。

### 3. Git 与 GitHub Release

- **提交**：`f5affe7`（feat(m6)：D-036 v1.0.1-demo 补丁发布——`LICENSE` 入包、版本信息 1.0.1.0 与发布说明；含 README、Release Notes、打包脚本、导出预设与测试标记）· 本条所在 docs 收尾提交（DECISIONS / HANDOFF / NEXT_SESSION_PROMPT / TECH_SPEC / VS_PLAN / ARCH_LAYERS / ASSET_LIST）。
- **推送与标签**：推送 `main` 与 `v1.0.1-demo`；标签 `v1.0.1-demo` 指向本轮 docs 收尾提交。未 force push、未改写历史、未移动既有 `v1.0.0-demo` 标签。
- **Release**：[GitHub Release v1.0.1-demo](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.1-demo)，上传同一 `SowMelons-win64-v1.0.1-demo.zip`；GitHub 返回资产大小 40,347,744 bytes、摘要 `sha256:fffa38d111a9cb0f592085538c9960cbd3320076fa71f4fb79a47ed226672751`，与本地一致。
- **授权边界**：D-036 的推送与发布授权仅针对 `v1.0.1-demo`；后续新的 push、标签移动或 Release 仍需用户明确授权。

### 4. 后续

- **D-037** 待用户给任务；本轮没有新增未决问题。D-034/D-035 的音频、NPC 动画、喷壶提示等范围决定保持，正式音乐/音效/NPC 动画等仍需用户另行提供素材与任务；不要重开 D-028 的素材导入限制。

## D-037 ViewModel 四件物品使用动画（2026-12-17，用户请求；下一编号 D-038）

> 关联：D-008（三层拆分/纯视觉）/ D-026（15 物品手持）/ D-036（当前公开 Release `v1.0.1-demo`）。用户要求：使用草叉时添加挥舞动画，浇水时水壶前倾，施肥时肥料袋前倾，使用医疗包时医疗包向后；并强调尽量小幅度且迅速地完成。本轮只改 ViewModel / PlayerTool / arch_layers_test 与文档，不改玩法数值、判定、冷却、命中/结算时机、HUD、关卡、素材、许可或游戏外壳；不增删测试文件，未 push、未发布新 Release。
> **用户复核修订（2026-12-17）**：草叉必须指向玩家正前方，动画改为前刺、幅度更大、时长 0.4s。最终实现：`TOOL_MODELS["pitchfork"]` 的 yaw=180°、pitch=0°（叉头朝前）；`USE_ANIMATIONS["pitchfork"]` 为 0.4s、无旋转、位移 `(0, 0, -0.34)`；其余三件物品动画不变。

### 1. 实现

- **`Scripts/player/ViewModel.gd`**：新增 `USE_ANIMATIONS`（四项，只作用于 Mount 视觉变换）：
  - `pitchfork`：0.4s，无旋转，位移 `(0, 0, -0.34)`（正前方前刺；静止姿态 yaw=180°、pitch=0°）；
  - `watering_can`：0.28s，旋转 `(-30°, 0°, 0°)`，位移 `(0, -0.015, -0.01)`；
  - `fertilizer`：0.28s，旋转 `(-30°, 0°, 0°)`，位移 `(0, -0.015, -0.01)`；
  - `medkit`：0.26s，旋转 `(+28°, 0°, 0°)`，位移 `(0, 0, +0.04)`（向后）。
- **播放**：`sin(πt)` 的 0→峰值→0 一次性动画；以物品 AABB 中心（`target_center`）为枢轴旋转并叠加小位移（避免长柄物品被甩出画面）；根节点 bob/后坐力不变；动画期间延迟模型切换，使消耗类物品（肥料/医疗包）自动选中下一件后仍能完成原物品动画；结束时 Mount 回到单位变换。新增只读查询 `is_use_animation_active()` / `get_use_animation_config()`；不改模型、素材、输入或逻辑状态。
- **触发**：`PlayerTool.tool_used` 在以下时机 emit：草叉每次有效近战出手（0.6s 冷却允许时，在命中判定前；未命中也有动画；枪械逻辑不变）；`Plot.water_crop()` 返回 `浇水成功！` 时 `watering_can`；`Plot.fertilize_crop()` 返回 `施肥成功！` 时 `fertilizer`；医疗包成功消耗并回复 HP 后 `medkit`。无目标/冷却/失败/满血不触发。
- **未改**：`RunState`、数值、冷却、命中与伤害、作物/核心结算、HUD、关卡、模型/资源、Credits、输入与所有 D-001~D-036 行为；无新 Tween/AnimationPlayer/音频/场景文件。

### 2. 测试与验证（2026-12-17）

- **测试文件仍 15 个**。`Tests/arch_layers_test.gd` 新增 `_check_d037_use_animations()` 的 4 条断言（四配置与方向/时长、PlayerTool emit、四件物品实际播放并归零、消耗后延迟切换），993→**997**；`Tests/m5_tutorial_test.gd` 的 `HISTORY_MARKERS` / `HISTORY_MARKER_DOC` 增加 `D-037`（不增加断言）。
- **静态检查**：`tools/dev.ps1 check` PASS（0 project errors、1 条证书噪声）。
- **全量测试**：15/15 PASS、**10015** 断言、0 FAIL（m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=997）；D-037 之后测试计数为 10011→10015。
- **真实窗口视觉探针（不入 git）**：`Tests/_tmp/d037_vm_probe.tscn/.gd` 在 1280×720 下输出四件物品 rest/peak 截图（`Tests/_tmp/d037_shots/`）并人工查看接触表：四件物品均保持画面内，喷壶/肥料袋前倾、医疗包向后、草叉朝正前方并在 0.4s 内前刺 0.34m；日志仅证书白名单噪声、无 SCRIPT ERROR。未新增 docs/images 交付截图，也未提交临时探针。
- **未发布**：最新 Release 仍为 `v1.0.1-demo`（D-036）；本轮未 push、未创建/移动标签或 Release。

### 3. 提交与后续

- **提交**：`10ffa47`（feat(m5)：D-037 ViewModel 物品使用动画——草叉挥舞、喷壶/肥料袋前倾、医疗包向后）· `47cfca5`（fix(m5)：D-037 草叉朝向正前方并改为 0.4s 前刺）· 本条所在 docs 收尾提交（DECISIONS / HANDOFF / NEXT_SESSION_PROMPT / TECH_SPEC / VS_PLAN / ARCH_LAYERS / ASSET_LIST）。未提交任何临时探针/日志/二进制。
- **D-038** 待用户给任务；如未来发布 D-037 之后的版本，需另行获得明确授权并更新版本/Release 文档，不移动既有 `v1.0.0-demo`、`v1.0.1-demo` 标签与资产。
