# SPEC — 玩法规则、数值与流程（复刻基线）

> 权威口径：旧仓库当前代码（D-037）+ README，以及本次新增需求（存档系统、Kenney Nature Kit 环境套件、交互音效）。本文与 `PRESENTATION.md`、`TEXTS.md` 一起构成新工程的规格；冲突时以旧仓库当前代码行为为准，再以本文为准。范围是**完整复刻 D-037 单关闭环，并新增存档系统、Nature Kit 环境套件（不再白模）与交互音效**：单机、单关、第一人称 3D、Godot 4.8、Windows x64。无音乐、无新关卡。

## 1. 工程结构与硬约束

- Godot `4.8.*` / GDScript / Forward Plus / Jolt；Windows 驱动 D3D12。主场景 `res://Scenes/UI/MainMenu.tscn`。`project.godot` 已提供：autoload 顺序 `DevTools → RunState → Sfx → GameSettings → SaveManager`；输入动作；`window/stretch/mode="canvas_items"`、`aspect="expand"`（基准逻辑画布 1152×648）。
- **必须保留供工具/测试使用的接口名与节点名**（旧自动化依赖）：
  - 场景：`res://Scenes/World/Level01.tscn`；`Level01` 下 `Player`、`Props/GuideNPC`、`Props/ShopTerminal`、`Props/Plot01..04`、`Props/BossPlot`、`Props/CrashedShip`、`Geometry/*`、`MushroomSpawner`、`HUD`、`ShopPanel`、`ResultPanel`、`SpeechBubble`、`PauseMenu`、`OverviewCamera`、`WorldEnvironment`、`Sun`。
  - `Player`（CharacterBody3D，组 `player`）子节点：`CollisionShape3D`、`Head/Camera3D/ViewModel`、`Interaction`、`PlayerTool`。
  - 分组：`player`、`plots`、`boss_plots`、`boss`、`guide_npc`、`mushrooms`、`item_pickups`、`cores`、`monsters`、`pests`、`spores`、`interactables`、`hud`、`shop_panel`、`result_panel`、`speech_bubble`、`save_panel`、`pause_menu`、`main_menu`、`mushroom_spawner`。
  - `RunState` 的公开常量/字段/方法（如 `ITEM_NAMES`、`TOOL_ITEM_IDS`、`SEED_ITEM_IDS`、`INVENTORY_SIZE`、`add_item`、`select_slot`、`find_item_slot` 等）尽量与 `Scripts/autoload/DevTools.gd` 引用的接口保持兼容；DevTools 已随工程提供，不得删除或破坏基础 `--shot` 截图能力。若修改 DevTools，必须保留其基础截图行为。其余历史截图参数只在不会拖累玩法实现时兼容，不是验收阻塞项。
  - 基础截图协议：`MainMenu` 在自己是当前场景且 `DevTools.should_skip_menu()` 为真时隐藏自己并切到 `Level01`（不 `reset_run`）；`GuideNPC` 的自动首显在 headless 下跳过，在 `DevTools.is_tutorial_suppressed()` 时跳过、`DevTools.is_tutorial_forced()` 时强制立即显示。
- **碰撞层语义**：位值 1 = 世界阻挡（地面/墙/高台/实体）；位值 2 = 可拾取 Area / 害虫（`collision_layer=2, mask=0`）；位值 4 = 地块 AimArea。武器射线 mask 全开、取最近碰撞体；瞄准信息射线 6m、mask=6；地面落点射线 mask=1、仅 body。
- **逻辑 / 视觉 / 碰撞分层**：Visual 子树不得有碰撞，不得反向推进玩法；模型运行时用 `ResourceLoader.exists` + `load` 安全加载并回退，缺失不产生 SCRIPT ERROR。例外：`Carrot.glb`、`CarrotCharacter.glb` 可静态引用（素材已就位）；缺素材时允许视觉缺失但逻辑必须可玩。
- 预算（防止重新臃肿）：游戏 GDScript 源码约 ≤ 10000 行；6 个验收测试脚本每个 ≤ 500 行、合计 ≤ 3000 行；不复制旧文档/旧测试/日志；新增设计写进本规格，不建 HANDOFF/DECISIONS。新美术只允许使用已就位的 Nature Kit，不新增其它模型/字体/音乐。
- 环境套件（新增）：Kenney Nature Kit 2.1（CC0）的 329 个 GLB 已原样复制到 `Assets/Models/Environment/NatureKit/`，许可文本在 `Assets/Licenses/KenneyNatureKit-License.txt`；游戏内制作名单必须展示 **22 条**（原 20 条 + Nature Kit + Kenney 音效组）。Level01 中所有此前可见的白模表面（Ground、Walls、Platform、Step、Cover、Plot/BossPlot 底图）都必须以 Kit 模型或同风格材质替换/覆盖并可加环境装饰，不能再只见灰盒；规则、碰撞形状、坐标、平台高度、交互距离、AI/生成逻辑均不变。Kit 装饰纯视觉、不加碰撞，不得改变蘑菇刷新避障、瞄准射线、武器射线或 Boss 震地安全判定。可为观感微调天空/环境光/日光，但不加入 HDRI、雾、新后处理或其它外部素材。

## 2. 玩家、输入与交互

键位（`project.godot` 已固定，全部物理键）：WASD 移动，Shift 冲刺，Space 跳跃，鼠标视角，鼠标左键使用选中物品，E 交互/拾取/收获，1–5 选槽，Q 丢弃，F 靠近阿豆交付，ESC 暂停/关闭已知面板，R 失败或通关后重开，F3 切换调试行（HUD 硬编码监听，不写入 InputMap）。鼠标只在 `MOUSE_MODE_CAPTURED` 时旋转视角；`PlayerController._ready()` 捕获鼠标。暂停时 E/Q/F/1–5/左键全部无效（`ui_cancel`/R 由菜单与结算面板处理）。

| 项目 | 数值 / 行为 |
|---|---|
| 行走 / 冲刺 | 4.5 m/s；按住 Shift 且有移动输入时 ×1.6 = 7.2 m/s；无加减速惯性，空中可完全控制，斜向归一化 |
| 跳跃 | 跳跃高度 1.2 m，起跳初速 `sqrt(2*9.8*2.2*1.2)≈7.193`；Coyote / 缓冲各 0.1 s；无蹲伏、无坠落伤害 |
| 重力 | `9.8*2.2=21.56 m/s²`；下落时 ×1.15；仅离地时施加 |
| 碰撞体 | 胶囊半径 0.35、高 1.8；Head +0.7；相机在 Head；眼高约 1.6 |
| 相机 | FOV 70，冲刺目标 76（lerp 速度 8）；鼠标灵敏度 0.0025 rad/px；俯仰限制 ±89°；无平滑 |
| 落地镜头 | `dip=clamp(fall_speed*0.012,0,0.12)`，相机 y 减 dip，按 `lerp(...,12*delta)` 恢复 |
| 生命 | 最大 100；受击无敌 0.35 s（无敌期间忽略伤害、击退与受击音）；受伤加 HUD 红闪 0.25 s；无自然回复 |
| 玩家身高/死亡 | HP≤0 且 `run_active` → 停表、清速度、打开失败结算；死亡保留物品栏 |

- **E 交互**（`Interaction` 组件）：每物理帧从 `interactables` 组取 3D 距离最近且在自身 `interaction_range` 内、`can_interact()` 为真的对象，显示其 `get_prompt(player)`；按 E 调 `interact(player)`。不看朝向/视线。距离：地块/霸主地/售货机 2.5m，阿豆 2.8m，蘑菇/核心/掉落物 2.0m。
- **左键与 F/Q/1–5** 由 `PlayerTool` 处理，暂停时提前返回。F 只找 `guide_npc` 组中距离 ≤ 阿豆 `interaction_range`(2.8m) 的最近者并调用 `secondary_interact(player)`；不要求阿豆是最近交互对象；范围外静默。
- **作物瞄准信息**：每物理帧从相机打 6m 射线（mask 6），命中带 `plot_ref`/可调用 `get_aim_plot` 的对象时把 `get_crop_status_text()` 推到 HUD 的 CropInfo；不显示怪物/核心信息。
- **受击**：`take_damage(amount, knockback)` 若 `amount<=0`、无敌中或 `run_active=false` 直接返回；否则扣血、加击退、播受击音并设无敌 0.35s。`RunState.damage` 本身不检查无敌。

## 3. 单局状态、结算与物品栏

### 3.1 RunState 初始/重置/计时

- 初始：`gold=0`、`hp=100`、5 格全空、`selected_slot=0`、`run_time=0`、`run_active=true`；无任何工具、武器、种子或核心。`guide_met=false`、`guide_auto_shown=false`、`guide_group_seen=0`、`guide_mushroom_delivered/guide_base_core_obtained/guide_elite_core_obtained/boss_defeated/boss_result_shown=false`。
- `reset_run()`（开始游戏、返回主菜单、R 重开时调用）：清零金币/时间/5 格/选中槽/HP，重置 `guide_group_seen`、`mushroom_delivered`、核心获得标记、`boss_defeated`、`boss_result_shown`，`run_active=true`；**不重置 `guide_met` 与 `guide_auto_shown`**（同一进程内重开不再自动首显气泡）；发出 `health_changed(100,100)` 与 `inventory_changed` 各一次。
- 信号：`inventory_changed()`、`mushroom_delivered()`、`health_changed(current,max_hp)`。`add_gold(amount)` 后金币不小于 0。可用调试 `RunState.run_time`、`run_active`、guide 字段（DevTools 使用）。
- 计时只由 HUD 的 `_process` 在 `run_active` 且场景未暂停时累加 `delta`；显示 `用时 mm:ss`（`format_run_time()` 用 `int(run_time)`）。任何暂停（暂停菜单/商店/结算）停表。击败霸主立即 `run_active=false` 停表；之后拾取核心、走回阿豆、F 交付都不计入用时。失败也停表。
- 评级 `compute_rating()`：`int(run_time) <= 360 → S`，`<= 480 → A`，`<= 720 → B`，其余 `C`。
- 结算：击败霸主**不**自动结算，只生成霸主核心并停表。玩家 E 拾取霸主核心、在阿豆 2.8m 内选中它按 F，移除核心（不折金币）→ 打开 `ResultPanel` 通关；同时 `boss_result_shown=true`。`ResultPanel` 打开即暂停、鼠标可见、`run_active=false`；通关显示 `通关！/用时/评级/按 R 重开整局 · ESC 暂时关闭`，ESC 可关闭，关闭后玩家仍可走动但 `run_active=false`（不再受伤、不再计时），在阿豆旁 E 可重看最后一句并再次打开结算。失败面板：`失败/用时/本局结束/按 R 重开整局`，ESC 无效，只能 R。R 在面板可见时：`reset_run()` → 取消暂停 → 鼠标捕获 → `reload_current_scene()`。
- 主菜单开始游戏：关闭子面板 → `reset_run()` → 取消暂停 → 切 `Level01`；暂停菜单“返回主菜单”：关面板 → `reset_run()` → 取消暂停 → 鼠标可见 → 切 `MainMenu`。切场景无转场。

### 3.2 五格物品栏（无堆叠、无背包）

- 槽位 1..5（索引 0..4），每格 1 件，空槽也可选中。`select_slot(i)` 合法返回 true，仅在值变化时 emit。
- `add_item(item_id, value=-1, ammo=-1)`：未知 id 或满格返回 -1，不 emit；否则放**第一个空槽**、**不自动选中**，emit 一次。成功加入 `base_core` / `elite_core` 时置对应“曾获得”标记（满格失败不置）。价值物品 `value<0` 用默认（调试用）值：mushroom 20、carrot 45、pumpkin 82、base_core 150、elite_core 450；武器 `ammo<0` 取满弹，否则 clamp；其它物品 value/ammo=-1，`boss_core` 恒 -1/-1。槽位保存 `{item_id,name,value,ammo}`。
- `remove_item_at(i)`：无效/空槽不 emit；成功清槽 emit；若移除选中槽，自动选中其右侧循环方向最近的非空槽，全空则停留原槽；移除非选中槽不改选中。玩家丢弃、交付、消耗、购买步枪消耗核心都遵循此规则。
- 丢弃（Q）：选中槽非空且未暂停时取消该槽换弹、移除、在玩家前方可达落点生成 `ItemPickup`（保留 value/ammo），toast `丢弃 <名>`；空槽无动作无提示。拾取（E）：仅当有空格时成功；成功入第一个空槽、不自动选中、toast + 音效、释放实体；满格失败不吞实体（toast `物品栏已满（5/5），无法拾取`）。购买成功是唯一自动选中新槽的入栏路径。
- F 通用交付：仅接受 `base_core, elite_core, mushroom, carrot, pumpkin`；按槽内 value 加金币、移除选中物并自动选下一非空槽、emit；阿豆 toast `交付 <名>：+<值> 金（当前金币 <金币>）`。蘑菇额外置 `guide_mushroom_delivered=true` 并 emit `mushroom_delivered`。交付/出售核心不撤销已获得标记。`boss_core` 不属于可交付列表，走阿豆专属结算分支（见 §3.1/§6）。
- 拾取 `boss_core`：提示 `按 E 拾取 霸主核心`，入栏不自动选中，value/ammo=-1；满格仍提示满格并保留地面。

### 3.3 15 种物品

| item_id | 名称 | 商店价 | 主要用途 / 数值 |
|---|---|---:|---|
| pitchfork | 草叉 | 20 | 左键近战：射线 2.2m、10 伤害、冷却 0.6s；不消耗 |
| watering_can | 喷壶 | 20 | 左键给 2.0m 内最近地块浇水（含霸主地）；不消耗。成功普通浇水提示 `浇水成功！` |
| pistol | 手枪 | 150 | 左键点半自动：15 伤害/发、6 发、间隔 0.18s、换弹 1.2s、射程 40m；新购满弹 |
| rifle | 步枪 | 300 | 按住连发：15 伤害/发、30 发、间隔 0.2s、换弹 1.6s、射程 40m；购买需 300 金 + 消耗 1 个基础核心（最低价值、同值最左）；新购满弹 |
| carrot_seed | 胡萝卜种子 | 20 | 左键种胡萝卜（2.5m 最近普通地块）；南瓜未成熟时可套种；成功才消耗 1 |
| pumpkin_seed | 南瓜种子 | 30 | 左键种南瓜；需曾获得基础核心解锁；成功才消耗 |
| boss_seed | 霸主种子 | 250 | 左键在 2.5m 内霸主地按仪式第 1 步种下；需曾获得强化核心解锁；成功才消耗 |
| carrot | 胡萝卜 | — | 收获物；F 交付换金；value=45（施肥 75）；左键只提示 |
| pumpkin | 南瓜 | — | 收获物；value=round(60×品质倍率)=82（施肥 112）；左键只提示 |
| mushroom | 蘑菇 | — | 场景刷新后 E 拾取，value=20；F 交付；左键只提示 |
| base_core | 基础核心 | — | 普通萝卜怪掉落，拾取 value 136（施肥 166）；F 换金；买步枪时消耗；解锁南瓜种子；左键只提示 |
| elite_core | 强化核心 | — | 强化萝卜怪掉落，拾取 value 408（施肥 438）；F 换金；投喂霸主仪式；解锁霸主种子；左键只提示 |
| fertilizer | 肥料 | 10 | 左键给 2.0m 内最近作物施肥：每株限 1 次，成功消耗 1；最终收获/核心价值 +30 |
| medkit | 医疗包 | 30 | 左键：HP<100 时消耗 1、回复 50（上限 100）；满血拒绝不消耗 |
| boss_core | 霸主核心 | — | 击败霸主掉落的通关物；只能 E 拾取后在阿豆旁 F 结算；不折金币 |

- 物品提示、商店描述、错误与 toast 文案精确见 `TEXTS.md`。
- 武器：槽位各自保存弹药；只能选中该枪时开火/换弹；丢弃正在换弹的槽会取消换弹；切换槽不取消换弹但换弹期间**所有枪**都不能开火；换弹完成只写回仍是同一把枪的原槽。手枪按住不连发，步枪按住连发且要求鼠标已捕获。无手动换弹键、无散布、无爆头、无穿透、无投掷物。射线只对最近碰撞体若有 `take_damage` 结算。瞄准信息射线与武器射线分离。Boss 仅 `EXPOSED` 状态受伤 ×3，其余状态乘 1。
- 枪械命中/草叉命中/空挥：草叉每次有效挥击（即使未命中）和枪每次成功开火都 emit `tool_used`；普通地块水成功/施肥成功、医疗包成功消耗也 emit；霸主仪式水/肥、种子、换弹、冷却被挡不 emit（ViewModel 动画据此触发，见 `PRESENTATION.md`）。
- 医疗包：HP=100 拒绝（`生命值已满，不需要使用医疗包`）；否则消耗 1（99 也消耗，回复后封顶 100）。
- 其他左键只提示的物品（基础核心、价值作物、霸主核心、种子被拒等）不消耗、不触发地块或交付。

## 4. 自动售货机与商店

商店固定顺序 9 项，全部可重复购买、不检查已拥有、无售罄：`pitchfork(20) → watering_can(20) → carrot_seed(20) → pumpkin_seed(30，解锁标志 guide_base_core_obtained) → boss_seed(250，解锁标志 guide_elite_core_obtained) → pistol(150) → rifle(300，购买时还需消耗 1 基础核心) → fertilizer(10) → medkit(30)`。各商品名称/描述/锁定提示在 `TEXTS.md`。

`buy_item(item_id)` 返回空串成功，否则玩家可读原因；校验顺序固定：**未知商品 → 未解锁（返回锁提示）→ 步枪检查栏内基础核心 → 金币不足 → 非步枪检查满格 → 扣金币/消耗/入栏**。步枪：选择栏内 `base_core` 中 value 最低者（同值最靠左）消耗；即使原先 5/5 满格也可买（消耗后腾槽）；不消耗强化核心。成功时新物品放第一个空槽（步枪按消耗后的空槽计算），**自动选中新槽**，新枪满弹，emit `inventory_changed`；购买医疗包不回血。非步枪满格错误 `物品栏已满（5/5），无法购买（先丢弃或交付一件物品）`。锁定只升不降，只有 `reset_run()` 清回锁定。

解锁标记在核心**成功入栏**时置位（E 拾取或购买步枪后填回等入栏路径），销毁/交付核心不撤销。商店 UI 暂停游戏、按 ESC 关闭（细节见 `PRESENTATION.md`）；世界交互范围 2.5m，提示 `自动售货机：按 E 打开（购买种子/武器/补给）`。除阿豆 F 交付和商店外没有其它金币来源/消费。

## 5. 种植、照料、变异与核心

### 5.1 作物数据与时间线

| 字段 | 胡萝卜 | 南瓜 |
|---|---:|---:|
| 商店价 / `price` | 20 | 30 |
| `grow_time`（含发芽） | 10 s | 15 s |
| 发芽 `GERMINATION_TIME` | 5 s | 5 s（成长实际 5 s / 10 s） |
| `water_required` | 1 | 1 |
| `fertilize_max` | 1 | 1 |
| `early_harvest_price` | 45 | 60（成熟品质价的基础） |
| `monster_kind` / HP | carrot_monster / 30 | 无（永不变异） |
| `base_recycle_price` | 100 | — |
| `co_plant_partner_id` | — | carrot（混种怪 kind=carrot_monster_elite / HP 200 / base_recycle_price=300） |
| 固化时间 | 成熟后 `MATURE_WINDOW=5.0s` → `MUTATION_WARNING=5.0s` → 怪物 | 成熟后永久可收 |

- 全局常量：`WATER_COOLDOWN=5.0s`、`FERTILIZE_VALUE_BONUS=30`。状态枚举：`EMPTY, GERMINATING, GROWING, MATURE, MUTATING, MONSTER`。
- 单作时间线（未断水/虫、无暂停）：胡萝卜 0–5s 发芽 → 5–10s 成长（需水达标且无虫）→ 10–15s MATURE（可 E 收 45）→ 15–20s MUTATING（可 E 收 45）→ 20s 变萝卜怪（HP 30）。南瓜 0–5s 发芽 → 5–15s 成长 → 15s 起永久 MATURE（可 E 收品质价）。套种（南瓜+胡萝卜）沿用南瓜进度：5s 发芽 → 15s 直接进 MUTATING（跳过 MATURE，不可收）→ 20s 变强化萝卜怪（HP 200）。套种不重置进度；混种共享一份水/肥/虫/品质。
- **成长硬暂停**：GROWING 时若 `water_units < water_required` 或 `pest_count > 0`，`growth_elapsed` 停止累加，进度冻结且不丢；发芽、成熟/异变计时仍照常，恢复条件后继续。状态标签按情况显示 缺水暂停/虫害暂停/缺水+虫害暂停（见 `TEXTS.md`）。发芽期也可浇水并计入门槛。
- 浇水：仅 GERMINATING/GROWING 可加（上限 `water_required=1`）；每株 5s 冷却（用于提示；水已满先拦截）；喷壶不消耗、不自动选下一个地块；只对 2.0m 内**最近**一个地块生效。
- 施肥：非 EMPTY/MONSTER 均可（含成熟/预警、混种），每株限 1 次，混种共享一次；成功消耗选中肥料；只加最终价值/核心价值 +30，不参与品质倍率；失败不消耗。只对 2.0m 内最近地块生效。
- 虫害：进入 GROWING 的瞬间对普通地块掷一次：`randf() > 0.4` 返回 0；否则 `randi_range(0,1)`。实际 1 只概率约 0.2。害虫 HP 5，只绕地块转、不攻击、不移动；击杀后计数 -1，清完才恢复成长；击杀无掉落。害虫实体详见 §7。
- 品质：`care = clamp(40 + (water_units>=water_required ? 20 : 0) + (pest_count<=0 ? 20 : 0), 0, 100)`；`quality_multiplier = 0.8 + clamp(care,0,100)/100.0*0.7`；`core_value(base,care)=int(round(base*quality_multiplier(care)))`。正常成熟/变异必为 care=80（水达标+无虫），倍率 1.36。肥料不影响 care。
- 收获（E，不是左键）：仅 `can_harvest()` 为真时成功——单作胡萝卜 MATURE 与 MUTATING 可收；单作南瓜仅 MATURE；混种恒不可收。先查空槽（满格拒绝且作物保持）；入栏第一个空槽、不自动选中；清空作物/害虫；不直接加金币。胡萝卜 value 固定 45（肥料 75，不乘品质）；南瓜 `int(round(60×倍率))`=82（肥料 112）。核心价值 `round(base×倍率)`：实战基础 136（肥料 166）、强化 408（肥料 438）；理论上限 150/450 只是 care=100 的数学极值，不是正常掉落。
- 套种：只有单作南瓜处于 GERMINATING/GROWING 且未混种时可用胡萝卜种子套种成功；南瓜 MATURE 后不可；混种后不可再种任何种子/收获；套种消耗 1 个胡萝卜种子。套种混种怪死亡掉强化核心；单作胡萝卜怪掉基础核心。
- 种植入口左键：种子用 2.5m 内最近普通地块（空地种、南瓜未成熟套种）；霸主种子用 2.5m 内最近霸主地；强化核心投喂用 2.5m 内最近霸主地；普通种子不可用于霸主地、霸主种子不可用于普通地/无霸主地。失败不消耗；成功才消耗种子。E 不推进种植/仪式，只显示当前提示。**每次成功种植/套种/种下霸主种子后都要立即覆盖自动存档**（成功后状态落盘，见 §10.4）。
- 怪物死亡掉核心：在**死亡位置的 xz** 用向下射线（mask=1、仅 body、排除玩家/怪物/当前 Boss 等动态碰撞体）取地面，落点 y=地面+0.35；无命中时固定回退到关卡地面 y=0.35，**不得使用死亡高度兜底**；生成 1 个 CorePickup（不自动入栏、不自动加金币、不吸附）；击杀时按当时 care/施肥计算 value。E 在 2m 内拾取，拾取成功才置 guide 标记。任何核心（基础/强化/霸主）都必须落在地面或平台顶面，不允许悬空。
- 蘑菇刷新：`MushroomSpawner` 就绪后第 2 个物理帧生成初始 3 朵；之后每 8.0s 若场上 `<6` 尝试生成 1 朵；范围以父节点本地 xz ±13、y=0.05；候选须距 `plots`/`interactables`/`mushrooms` 水平 >2.0m、距玩家 >2.5m、与层 1 障碍无重叠（半径 0.45 球，中心 y+0.45）；最多尝试 40 次，失败本次不刷。蘑菇 value=20，交互 2.0m。

## 6. 霸主南瓜地仪式与 Boss

### 6.1 仪式（BossPlot）

阶段：`EMPTY → PLANTED → WATERED → FERTILIZED → WAITING(5.0s) → BOSS`。全部经选中物品+左键推进，E 只提示当前步骤，不消耗：

1. EMPTY + 选中 `boss_seed` 左键（2.5m）：消耗 1 霸主种子 → PLANTED；提示 `种下霸主种子（仪式 1/3：浇水）`。
2. PLANTED + 选中喷壶左键（2.0m 最近地块）：不消耗 → WATERED；结果 `仪式 1/3 完成：已浇水`。
3. WATERED + 选中肥料左键（2.0m）：消耗 1 肥料 → FERTILIZED；结果 `仪式 2/3 完成：已施肥`。
4. FERTILIZED + 选中 `elite_core` 左键（2.5m）：只消耗选中的强化核心 → `WAITING`、`_wait_timer=5.0`；结果 `强化核心投喂完成！霸主南瓜将在 5 秒后破土`。基础核心不能顶替。
5. WAITING 5.0s 后（随场景暂停）生成 Boss 于 BossPlot `global_position+(0,1.6,0)`，toast `霸主南瓜破土！`。**Boss 初始化完成后立即覆盖自动存档**（视为“玩家召唤 Boss”；见 §10.4）。

失败/重复步骤都只提示、不消耗、不推进；提示文案见 `TEXTS.md`。仪式浇水/施肥返回的文本不是普通 `浇水成功！`/`施肥成功！`，不触发物品使用动画。Boss 死亡后 BossPlot 复位 EMPTY、清 boss、隐藏种子球，核心只生成一次（守卫）。

### 6.2 Boss（霸主南瓜）

- HP 3000；二阶段阈值 HP ≤ 1500；任何状态均可受伤；`EXPOSED` 时所有伤害 ×3；移动 1.6 m/s；冲撞 15 m/s，命中半径 2.4m，20 伤害 + 击退方向×8；一阶段暴露 3.0s、二阶段 1.8s；转阶段 SHIFT 1.0s；追击 1.2s；震地跳高 4.0m、50 伤害、安全高度 1.45（=1.5−0.05）；地刺 3 点、判定半径 1.2m、15 伤害、同表面容差 0.25m。
- 状态机：`CHASE(1.2s) → TELEGRAPH → ACTIVE → EXPOSED → CHASE`；转阶段进入 `SHIFT(1.0s)` 后 `CHASE`。一阶段招式循环 `charge → spikes`；二阶段循环 `spikes → spores → quake`。
  - `charge`：预警 1.0s（锁定方向）→ ACTIVE 0.7s；每帧若玩家全局 y>1.8 跳过，否则水平距离 ≤2.4m 且未命中过则造成 20 + `charge_dir×8`；每轮至多命中一次（即使被无敌挡住也标记已判定）。撞墙由移动碰撞决定，不会命中后立即停。
  - `spikes`：预警 0.8s；3 点为玩家 xz + (0,0,0)/(1.3,0,0.6)/(-0.9,0,1.2)，各从 y=20 向 y=-5 打层 1 仅 Body 射线取最高表面 y（排除 Boss/玩家/怪物；无命中取 0）；ACTIVE 开始判定一次：玩家当前 xz 与任一点水平距离 ≤1.2m 且玩家脚下表面（同样射线）与该点高度差 ≤0.25 则 15 伤害；跳跃不免疫（看脚下表面）；HUD 字幕 `地刺来袭 —— 离开红圈，跳跃无效！` 0.8s；红圈视觉半径 1.3m、实际判定 1.2m；Antler 视觉 0.12s 冒出/0.35s 停留/0.18s 缩回，无碰撞。
  - `spores`：预警 0.8s；ACTIVE 开始时生成 5 发，起点 Boss+(0,2.0,0)，方向按 ACTIVE 当刻玩家位置重新瞄准，再按 `(i-2)*0.09 rad`（i=0..4）绕 UP 展开；速度 7.5 m/s、寿命 3.5s、命中半径 0.7m、10 伤害；与玩家中心（根+0.9m）3D 距离 ≤0.7 即命中一次并自毁；穿墙、不可被攻击。
  - `quake`：预警 3.0s；Boss 升降动画 0–1.0s 升到 +4m、1.0–2.5s 悬停、2.5–3.0s 砸回；HUD 字幕 `霸主南瓜高高跃起 —— 登上高台躲避震地！` 3.0s；ACTIVE 开始判定一次：玩家 `is_on_floor()` 且当前 xz 地面射线高度 ≥1.45m 才安全，否则 50 伤害；跳跃/离地、台阶/低掩体不安全；只看脚下表面；全体玩家伤害无距离限制；Boss 跳起期间仍可受 ×1 伤害。
- 暴露开始 toast `霸主南瓜核心暴露！伤害 ×3（%.1fs）`。普通受伤不打断状态、不击退。
- 转阶段：受击后先判死亡；HP>0 且 phase=1 且 HP≤1500 时立即进入二阶段——清空当前征兆/攻击/暴露（可打断任意状态，包括震地升空）、phase=2、SHIFT 1.0s、立即在 Boss 位置 ±(3,1,0) 召唤恰好 2 只 `carrot_monster_elite`（HP 200、无 plot、无掉落）、toast `霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！`；只召唤一次；攻击序号归零，SHIFT 后再 CHASE 1.2s。
- 死亡：清空状态/字幕/征兆；调用 `BossPlot.on_boss_defeated(global_position)`；Boss 节点释放。BossPlot 标记 `_boss_core_spawned` 保证只生成一次；`boss_defeated=true`、`run_active=false`；**在 Boss 仍在 boss 组内时**用 Boss 死亡位置 xz 投向下射线取地面并排除 Boss 自身碰撞体（不依赖死亡高度），在**地面/平台顶面 +0.35** 生成恰好 1 个 `ItemPickup`（boss_core，value=-1、ammo=-1）；之后再移出 boss 组，避免把核心落在 Boss 碰撞体顶部或空中。toast `霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付`；不打开结算、不暂停。击败后伤害被屏蔽但玩家仍可行动/拾取/交付。

## 7. 敌人与害虫

| 单位 | HP | 移动 / 攻击 | 伤害 | 掉落 |
|---|---:|---|---:|---|
| 害虫 Pest | 5 | 绕地块固定轨道：中心=地块根+(0,0.3,0)，半径 0.55m，高 0.35m，角速度 0.8 rad/s；不追人不攻击 | 0 | 无 |
| 萝卜怪 carrot_monster | 30 | 直线追玩家 3.5 m/s；水平距离 ≤1.5m 且垂直差 ≤1.0m 时近战，冷却 1.0s | 8 | 地块来源掉基础核心（136/166） |
| 强化萝卜怪 carrot_monster_elite | 200 | 同上，速度 2.6 m/s、冷却 1.0s | 20 | 套种地块来源掉强化核心（408/438）；Boss 召唤物无掉落 |
| 孢子弹 SporeProjectile | 不可受伤 | 7.5 m/s 直线、寿命 3.5s、命中半径 0.7m | 10 | 无 |
| 霸主南瓜 Boss | 3000 | 见 §6.2 | 20/15/10/50 | 霸主核心 1 个（死亡位置） |

怪物根为 CharacterBody3D（胶囊 r=0.4、高 1.6），只按水平方向追击、无寻路无硬直；受击 emit `hurt`，HP≤0 emit `died` 并通知地块；无击退。怪物由地块生成在 `Plot + (0,0.8,0)`；Boss 二阶段精英无 plot、无核心；害虫由地块在进入 GROWING 时生成。核心掉落点与阻挡细节见 §5.1。

## 8. 阿豆、教学进度与通关交付

- 阿豆 `GuideNPC`（组 `guide_npc`，场景 `Props/GuideNPC`）：交互范围 2.8m、气泡显示范围 3.6m、头顶 `!` Label3D、`BubbleAnchor` y=2.3m。对话数据 5 组，句数 4/5/3/3/1，原文见 `TEXTS.md`。
- 组判定（最高优先）：`boss_defeated → 4`；`guide_elite_core_obtained → 3`；`guide_base_core_obtained → 2`；`guide_mushroom_delivered → 1`；否则 0。组只在核心**入栏/拾取成功**或**首次成功交付蘑菇**或**击败霸主**时推进；卖/花掉/丢弃不倒退；`reset_run` 全清。
- `guide_group_seen` 单调不减；显示任一句就把该组标记已读。`!` 可见条件：`boss_defeated && boss_result_shown → 不显示`；否则 `!guide_met` 或 `当前组 > guide_group_seen` 或（`boss_defeated && !boss_result_shown`）时显示；气泡实际可见时隐藏 `!`。
- 气泡：`Speaker=阿豆`，Hint 默认 `按 E 继续 ▸`，组 4 且已结算为 `按 E 结算 ▸`。显示由逻辑 active + 镜头内投影共同决定；无超时。按 E：若气泡实际可见 → 句索引 `(i+1) % 句数` 显示下一句；否则显示当前句不前进；首次按 E 置 `guide_met=true`，并标记该组已读。离开 3.6m、打开商店/结算/暂停、切组、结算打开、死亡/切场景时隐藏；隐藏保留句索引，之后不自动恢复，需再按 E。背对/离屏只隐藏投影、不丢 active。
- 自动首显：全新进程且 `guide_auto_shown=false` 时，Level01 就绪后约 0.75s 尝试显示组 0 第 1 句；需组=0、未 `guide_met`、无阻挡、玩家 ≤3.6m，否则每 0.25s 重试直到条件满足或放弃；成功只设 `guide_auto_shown=true`，不设 `guide_met`（此时 `!` 仍亮）。headless 默认跳过，`DevTools` `--shot` 默认抑制，`--tutorial` 强制立即显示；`reset_run` 不重置这两个标记。
- 组 0→1 特殊自动显示：仅当首次成功交付蘑菇、此前缓存组为 0、当前组=1、无阻挡、玩家 ≤3.6m 时，显示组 1 第 1 句并标记组 1 已读；其他组切换一律不自动显示。
- 组 4 且 `boss_defeated` 时：`boss_result_shown=false` 时按 E 只显示/轮播最后一句（Hint 仍为继续），绝不打开结算；只有选中 `boss_core` 在阿豆旁按 F 才打开结算并置已读/收气泡。结算后按 E 可显示 `按 E 结算 ▸`，再按 E 重开结算。
- F 交付：在 2.8m 内调用 `GuideNPC.secondary_interact(player)`；暂停或有可见 `shop_panel`/`result_panel` 时无效。非 boss_core：通用交付；空槽/不可交付只 toast；成功显示交付 toast，蘑菇 emit `mushroom_delivered`。boss_core：缺 `ResultPanel` 则 toast 且不消耗；存在则移除选中核心、不折金币、不 emit mushroom 信号、标记组 4 已读、收气泡、打开通关结算。
- 教学触发后玩家应能按 README 的完整闭环通关；所有对话、气泡/提示/交付文案逐字见 `TEXTS.md`。

## 9. 设置与音频（功能部分）

- `GameSettings`（autoload，配置不是存档）：文件 `user://settings.cfg`；段 `audio`（`master/music/sfx`，线性 0..1，默认 1.0）与 `display`（`fullscreen` bool，默认 false）。缺失/非法/非有限值回默认并 clamp；`set_volume_linear` 立即应用到 AudioServer（bus 缺失时忽略；0 用线性下限 0.0001 避免 −inf）并立刻保存；`reset_to_defaults` 应用并保存；headless 下全屏只记录偏好、不切窗口模式。音量总线 `Master/Music/SFX`（后者 send 到 Master），无音乐播放器。
- `Sfx`（autoload）：6 个 `AudioStreamPlayer` 池（全部 bus `SFX`），运行时加载 4 个旧流 + 11 个新增流；headless 跳过播放；池满抢 `_players[0]`；`play_by_name(name)` 支持全部 sound key，未知警告；`stop_all()` 退出时自动调用。旧触发点：成功开火→shot；玩家受伤→hurt；拾取/交付/购买成功→recycle；怪物死亡→kill_it。无音乐、无 UI 音。
- 新增交互/战斗音效（Kenney Impact Sounds 1.0 / Sci-Fi Sounds 1.0，CC0，原样复制到 `Assets/Audio/SFX/`）：`footstep`=`footstep_grass_000.ogg`、`plant`=`footstep_wood_003.ogg`、`pitchfork`=`impactPlank_medium_003.ogg`、`slime`=`slime_000.ogg`、`dialogue`=`impactGlass_light_000.ogg`、`vending`=`impactMetal_light_000.ogg`、`boss_spawn`=`explosionCrunch_004.ogg`、`boss_charge`=`laserLarge_000.ogg`、`boss_spikes`=`forceField_000.ogg`、`boss_spores`=`laserRetro_004.ogg`、`boss_quake`=`explosionCrunch_002.ogg`；音量依次 -16/-9/-7/-9/-9/-8/-3/-4/-5/-6/-2 dB。触发规则：脚步在地面且存在移动输入时开始播放，走路每 0.45s 一步，冲刺时节奏计时 ×1.25（约 0.36s/步，不改变音高），空中/静止/死亡/暂停静音；`plant` 在任意种子成功种下后播放（空地种胡萝卜/南瓜、南瓜未成熟套种胡萝卜、霸主南瓜地种下霸主种子），失败不播放；`pitchfork` 在草叉每次有效挥击时播放（冷却就绪，命中或空挥都播放），冷却中不播放；`slime` 在日常浇水或施肥成功后（含霸主仪式的水/肥），失败不播放；`dialogue` 在阿豆气泡每显示一句时（含自动首显与 E 推进）；`vending` 在自动售货机面板成功打开时；`boss_spawn` 在 BossPlot 真正生成 Boss 时；四类 Boss 招式音在进入 ACTIVE 时播放（冲撞开动/地刺破土/孢子发射/震地落砸），预警阶段不播放招式音；读档恢复不触发 Boss 出现或招式音。
- 原有的 4 个音频文件、19 个 GLB、8 张 PNG 不替换；新增 11 个 OGG 音效来自 Kenney Impact Sounds / Sci-Fi Sounds（CC0，原样复制），新增环境素材只来自 Nature Kit（329 个 GLB，原样复制）。无字体、无音乐、无更多素材。当前制作名单共 22 条。

## 10. 存档系统（新增需求，替代旧“无存档”）

### 10.1 架构与文件

- 新增全局 `SaveManager` autoload（`res://Scripts/autoload/SaveManager.gd`，已在 `project.godot` 注册，加载顺序在 `GameSettings` 之后）。它负责槽位元数据、JSON 读写与版本检查、原子写入、快照抓取/恢复调度、自动存档触发。设置（`GameSettings` 的 `user://settings.cfg`）独立，不混入存档。
- 存档目录 `user://saves/`，共 4 个槽：
  - 自动槽：`auto.json`，唯一；只能由自动触发覆盖，界面不提供手动写入。
  - 手动槽：`manual_1.json`、`manual_2.json`、`manual_3.json`；**最多 3 个手动存档**。已有手动槽由玩家选择覆盖。
- 每个存档为 UTF-8 JSON，包含 `version`（当前 1）、槽位类型/编号、保存时间戳、摘要（`run_time`、`gold`）与完整快照。写入采用临时文件再替换的方式；失败时保留旧文件并提示 `保存失败：无法写入存档`，不得崩溃。读取遇到损坏、缺字段或不受支持的版本时提示 `读取失败：存档损坏或版本不兼容`，不得半载入、不得崩溃、不得覆盖已有存档。
- 读档 = 用快照**替换**当前单局状态（不先自动保存当前未保存进度）。开始新游戏、退出游戏都不删除存档。设置与存档互不影响。
- 存档界面与摘要：槽名 `自动存档`、`手动存档 1`、`手动存档 2`、`手动存档 3`；空槽显示 `空`；非空摘要 `用时 %s · 金币 %d`（`%s` 为 mm:ss）。文件只需记录足够的摘要字段，不要求额外展示。

### 10.2 入口与界面行为

- 暂停菜单新增按钮 `存档`（位于“继续游戏”之后），打开 `SavePanel`：新建 `res://Scenes/UI/SavePanel.tscn`（CanvasLayer，组 `save_panel`，层级高于 40，`PROCESS_MODE_ALWAYS`，初始隐藏；由主菜单/暂停菜单/结算面板按需实例化）。面板标题 `存档`；列出自动槽+3 个手动槽：每槽显示槽名、空/摘要、`读取` 按钮；手动槽额外有 `保存`（空槽）或 `覆盖`（非空槽）按钮；自动槽没有保存/覆盖按钮。面板底部有 Message 与 `返回`（关闭面板回到来源菜单）。文案见 `TEXTS.md`。
- 保存成功后留在面板并提示 `已保存到 %s`；读取成功后关闭相关面板/结算、载入 `Level01`、恢复快照、取消暂停、鼠标捕获。从暂停菜单读取会替换当前单局；主菜单读取直接进入 `Level01`；死亡面板的 `从存档开始` 也会替换失败状态。
- 主菜单新增按钮 `读取存档`（位于“开始游戏”后）：打开 SavePanel 的读取模式，可读自动槽或手动槽。无存档时打开后提示 `暂无存档`；空槽的 `读取` 不可用或提示 `这个存档是空的`。
- 失败结算面板新增两个按钮 `重新开始`、`从存档开始`：`重新开始` 等价于原 R 重开（`reset_run` + 重载 Level01）；`从存档开始` 打开 SavePanel 读取模式；没有存档时提示 `暂无存档`。R 仍只在面板可见时直接重开；失败面板 ESC 仍无效。成功结算面板维持原行为（R/ESC），不新增读取入口。
- SavePanel/SaveManager 在暂停时仍能工作（ALWAYS）。保存可在任意能打开暂停菜单的时刻进行（包括 Boss 战期间），保存本身不改变游戏状态、不改变暂停/鼠标/计时。ESC 优先级：SavePanel 可见时先关 SavePanel 并消费 ESC，底层暂停菜单/失败面板保持；之后 ESC 才由底层菜单处理。
- 手动保存按钮的行为：空手动槽为 `保存`，已有手动槽为 `覆盖`（直接覆盖并提示成功）；自动槽玩家不能覆盖；读取空槽显示 `这个存档是空的`。存档文件读写失败显示 §10.1 的提示，不改变当前运行状态。

### 10.3 快照必须恢复的内容

保存/读取必须是完整单局快照；恢复后继续玩的结果与保存瞬间一致（随机数后续序列不要求一致）：

- `RunState` 全部状态：`gold`、`hp`、5 格物品栏（item_id/name/value/ammo）、选中槽、`run_time`、`run_active`、`guide_group_seen`、`guide_met`、`guide_auto_shown`、`guide_mushroom_delivered`、`guide_base_core_obtained`、`guide_elite_core_obtained`、`boss_defeated`、`boss_result_shown`。
- 玩家：位置、朝向、俯仰角；恢复后 HUD 与战斗状态同步。
- 普通地块：`plot_id`、作物/混种状态机（相位、`state_time`、`growth_elapsed`、水/冷却/施肥/虫害/套种伙伴等恢复所需字段）；场上害虫与地块怪物的类型、HP/max_hp、位置/角度、攻击冷却、与地块的绑定。
- 霸主南瓜地仪式：阶段、等待计时、boss 核心生成守卫；场上的 Boss（存在时）：HP、阶段、状态机状态与计时、招式序号、当前攻击锁定信息、已生成地刺点、场上孢子、召唤的精英及绑定；读取后必须能接着当前战斗状态继续（包括在 Boss 攻击过程中保存的情况），纯视觉预警按恢复后的逻辑重建。
- 动态实体：蘑菇、ItemPickup（含 value/ammo）、CorePickup（含 value/kind）、霸主核心、怪物、害虫、孢子弹、MushroomSpawner 计时与已生成蘑菇；位置、旋转、HP、归属与掉落权重要保持。**读档时世界中核心掉落物的 y 重新按 xz 贴地，兼容旧存档里可能悬空的 Boss 核心。**
- 不保存：打开的菜单/面板、暂停标志、鼠标模式、输入状态、音频播放进度、设置。读档后固定为未暂停、鼠标 CAPTURED；读档过程中禁止触发自动保存、结算/失败/商店弹窗、重复生成核心或物品。

### 10.4 自动存档触发

- 以下**成功完成**的事件后立即覆盖自动槽（只有一份，后一次覆盖前一次）：
  1. 每次成功种植：普通地块空地种下 `carrot_seed` 或 `pumpkin_seed`；南瓜未成熟时成功套种胡萝卜；在霸主南瓜地成功种下 `boss_seed`（仪式第 1 步）。先完成种子消耗和作物/仪式状态变更，再写盘；失败不消耗、不触发。
  2. 每次 Boss 被召唤：BossPlot 的 WAITING 计时结束并实际生成 Boss、初始化完成时。投喂强化核心本身不算召唤完成；若该时刻之前已有最近一次自动存档（例如种下霸主种子时的），会被本次覆盖。
- 自动保存静默进行，不暂停、不改鼠标/计时、不弹面板；写盘失败只记录警告，不打断游戏。读档恢复、测试/初始化构造出的场景不得误触发自动保存。
- 除此之外不新增自动保存点（浇水、施肥、收获、核心入栏、击败 Boss、结算、交付等不会自动保存）。

### 10.5 测试与清理

- 测试使用 dev.ps1 重定向的 `user://`（工程内 `.engine_data`）或独立临时用户目录；测试结束清理自己创建的存档，不能污染真实存档。
- 必须测试：三个手动槽上限/覆盖/自动槽只读、损坏与版本错误、摘要、完整状态往返（含 Boss 战中途）、所有自动触发、读档不误触发自动保存、死亡面板两条路径、主菜单/暂停菜单读取入口。

## 11. 范围之外 / 后续扩展注意

- 不实现：正式音乐、NPC 骨骼动画、新关卡、除 Nature Kit 之外的新素材、HDRI/新后处理套件、旧 `LevelArtRoot` 接入（旧工程未使用）、额外操作系统/平台。无存档限制已被 §10 取代。
- 后续新增内容时先改本规格与 `ACCEPTANCE.md`，再实现；沿用数据驱动/逻辑视觉分层、5 格物品栏模型与存档快照机制，不复制旧仓库的历史文档和巨型测试。
- 技术验收、UI 布局、文案与素材映射分别是 `PRESENTATION.md`、`TEXTS.md`、`ACCEPTANCE.md`。
