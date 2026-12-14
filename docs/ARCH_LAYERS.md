# 三层拆分架构（ARCH_LAYERS，D-008 / BOOTSTRAP §4）

> 目的：把每个可交互 / 战斗实体拆成「**逻辑实例 / Visual 子场景 / 碰撞**」三层，让美术替换、用户亲手设计场景与玩法逻辑彻底解耦。
> 当前状态：Plot / Monster / Boss / Pest / Mushroom / **GuideNPC（D-021）** 已按三层契约落地（M2/M3；D-019 扩展 Plot 双作物视觉与 Monster 强化怪外观）；**RecycleStation 已移除（D-021，由 GuideNPC 接管；D-022 起 F 改为打开 InventoryPanel 交付模式、E 仍为对话）**；CrashedShip 为纯视觉+碰撞（无逻辑脚本）；其余实体（BossPlot / CorePickup / 交互站）可后置。**UI 面板（DialoguePanel / InventoryPanel / ShopPanel / ResultPanel / HUD）为 CanvasLayer，不属实体三层契约**（见 §5.1）。
> 关联：[DECISIONS.md](DECISIONS.md) D-008 · [TECH_SPEC.md](TECH_SPEC.md) §3 · [VS_PLAN.md](VS_PLAN.md) M2。

## 1. 实体场景契约（所有实体统一）

```text
Entity (逻辑根: CharacterBody3D / Node3D, 挂逻辑脚本)
├── Visual              ← 实例化美术场景（模型 + AnimationPlayer + 材质），无任何碰撞
├── CollisionShape3D    ← 物理碰撞（玩家/怪物/实体用）
├── AimArea             ← 瞄准射线用碰撞（碰撞层 4；可在 _ready 程序化创建）
├── VFXAnchor           ← 粒子/贴花挂点（Node3D）
├── AudioAnchor         ← 3D 音效挂点（Node3D）
└── VisualController    ← 逻辑信号 → 视觉/音频 的通用桥（Node）
```

## 2. 硬性规则

1. **逻辑只发信号**：逻辑脚本禁止直接操作 `Visual` 下的 Mesh / AnimationPlayer / 粒子 / 音频节点；
   允许创建**碰撞层**节点（CollisionShape3D / AimArea）与生成玩法实体。
2. **视觉只读逻辑**：Visual 层不得修改逻辑状态、计时、判定；动画不得反向推进状态机（BOOTSTRAP §1.1）。
3. **Visual 层无碰撞**：美术场景内不得含 CollisionShape3D / CollisionObject3D（`arch_layers_test` 会拦截）。
4. **动画命名固定**：`idle` `move` `attack` `hit` `death` `grow`；阶段类动画 `stage_0..stage_n`；
   Visual 根为 `Node3D`、原点在脚底中心、-Z 为正面、缩放 1。
   模型局部正面因资产而异（D-020 四向 yaw 探针实测：Pistol 枪口 +X、CarrotCharacter 脸 +X、Pumpkin 脸 +Z），
   必须在 ViewModel 配置 / Visual 包装层转到 -Z；**不改模型文件**；`arch_layers_test` 有朝向守卫。
5. **锚点可空**：没有 VFX/音频需求时可留空节点，但结构保留（后续美术接入零改逻辑）。
6. **碰撞层约定**：实体物理碰撞 layer 1；地块瞄准层 4；害虫 layer 2；瞄准射线 mask = 2 | 4 = 6。

## 3. VisualController 用法

`Scripts/view/VisualController.gd`（`Node`，挂实体根下）会在 `_ready` 自动发现 `Visual` / `VFXAnchor` / `AudioAnchor`，
并订阅实体上存在的事件信号（`EVENT_SIGNALS`：`state_changed` / `crop_state_changed` / `crop_progress_changed` /
`hurt` / `died` / `watered` / `fertilized` / `harvested` / `mutated` / `monster_killed` / `exposed` / `phase_changed` / `spawned`），
然后按事件分发：

| 分发目标 | 配置 | 说明 |
|---|---|---|
| Visual 回调 | Visual 场景脚本实现 `on_<event>(...)` | 推荐：复杂表现写在 Visual 脚本里 |
| AnimationPlayer | `event_animations = { "hurt": "hit" }` | 事件 → 动画名 |
| VFX | `event_vfx = { "monster_killed": preload(...) }` | 实例化到 VFXAnchor |
| 音效 | `event_sfx = { "watered": "shot" }` | 走 `Sfx.play_by_name()`（headless 静音） |

示例（Plot，D-019）：逻辑发 `crop_state_changed` / `crop_progress_changed` → `PlotVisual` 回调里通过只读
`get_visual_state()`（state / progress / crop_id / mixed）刷新视觉；另每帧只读轮询以捕捉“套种瞬间”
（mixed 由 false→true）。视觉层不写任何逻辑状态；逻辑零改动。注意：`get_visual_state()` 等只读查询属于
允许的“视觉只读逻辑”，与信号并用不冲突。

## 4. 迁移一个实体（步骤）

1. 把原逻辑脚本里的 `Mesh/Material/Color/AnimationPlayer` 创建与更新代码删掉（碰撞层创建可保留）；
2. 新建 `Scenes/Props/Visual/<X>Visual.tscn`：根 `Node3D` + 模型/AnimationPlayer/VFX 节点（无碰撞）；
3. 实体 `.tscn` 改为契约结构（逻辑根 + Visual 实例 + 碰撞 + AimArea + VFXAnchor + AudioAnchor + VisualController）；
4. 逻辑脚本加事件信号 + 只读查询（如 `get_visual_state()`）；视觉脚本实现 `on_<event>`；
5. 把实体场景加入 `Tests/arch_layers_test.gd` 的 `ENTITY_SCENES`；
6. 回归：`dev.ps1 check` + 该测试 + 全量测试矩阵 + 截图对比。

## 5. 迁移状态

| 实体 | 状态 | 备注 |
|---|---|---|
| `Plot`（地块） | ✅ 已完成（M2；D-019 双作物 / 混种） | 视觉 = `CarrotRoot`（Carrot.glb 4 阶段：发芽 0.30 / 成长 0.40→1.0 / 成熟 1.0 / 预警抖动泛红）+ `PumpkinRoot`（运行时加载普通南瓜 `Assets/Models/Crops/Pumpkin/Pumpkin.glb`，归一到成熟高 0.9m；回退链 普通→BOSS→程序化占位球）。单作只显示对应模型；混种（`get_visual_state().mixed`）两株同显并跟随同一进度；预警双株泛红抖动；收获/异变/击杀隐藏（混种异变时两株一起消失）；AimArea 仍由逻辑层 `_ready` 创建；`get_visual_state()` 增加 `crop_id` / `mixed` |
| `Monster`（萝卜怪 / 强化萝卜怪） | ✅ 已完成（M2；D-019 强化怪 / D-020 朝向） | 视觉=Carrot Character + 程序化动作 + KillBurst 死亡粒子 + 击杀音效（`VisualController.event_sfx`）；视觉层只读 owner `kind`：`carrot_monster_elite` → 放大 1.25× + 橙红染色 + 更久受击闪红；D-020：`Model` 包装层 yaw +90°（脸在局部 +X）使萝卜怪面向玩家；已删除瓜怪 `melon_monster` |
| `BossPlot` | ⏳ 待迁移 | 种子球视觉仍在逻辑脚本内；D-019 起第 3 步投喂改为强化核心（流程/数值不变） |
| `Boss`（霸主南瓜） | ✅ 已完成（M3：正式模型已接入；D-019 正名） | `BossVisual` 运行时加载 `Pumpkin.glb`（CreativeTrio，霸主南瓜，自动归一 2.6m + 贴地 + 材质染色：阶段/暴露/受击）+ 信号驱动贴地预警/死亡粒子；占位胶囊保留为资产缺失回退；D-020：`model_yaw_degrees=180`（南瓜脸在局部 +Z）让表情对准玩家；逻辑零改动 |
| `Pest`（害虫） | ✅ 已完成（M3） | `Scenes/Props/Pest.tscn`：Area3D 逻辑根（layer 2）+ Visual 红球；Plot 改为实例化场景 |
| `CorePickup`（普通 / 强化核心） | ⏳ 轻量实体（未拆 Visual 子场景，可后置） | `Area3D` 逻辑根（layer 2）+ `Mesh`；D-019 新增 `kind`（normal/elite）：普通=青色小球、强化=更大橙金球（`_apply_kind_visual`），拾取按 kind 进 `core_values` / `elite_core_values`，toast 区分；吸附/拾取逻辑不变；组名保持 `cores` |
| `Mushroom`（小蘑菇） | ✅ 已完成（M3 改版；D-018 E 键采集） | 轻量采集物：Area3D 逻辑根（layer 2，继承 `Interactable` → `interactables` 组）+ Visual；靠近 ≤2.0m 按 E 拾取（不再自动拾取）；`MushroomSpawner` 随机刷新时做障碍探测（layer 1 静态体）与间距约束，不刷入障碍 |
| `RecycleStation` | 🗑️ 已移除（D-021） | 场景/脚本与 Level01 实例已删除；回收交付由 `GuideNPC` 接管；`RunState` 的 `recycle_cores` / `recycle_elite_cores` / `sell_mushrooms` / `deliver_cores_and_mushrooms` API 保留 |
| `GuideNPC`（NPC 阿豆，D-021；D-022 F 改为交付面板） | ✅ 已完成 | `Scenes/Props/GuideNPC.tscn`：逻辑根 Node3D（`GuideNPC.gd`，extends Interactable，interactables/guide_npc 组，interaction_range 2.8，E 对话；**F = `secondary_interact()` → 有可卖物时打开 InventoryPanel 交付模式，无货 toast；不再直接卖光**；旧 `deliver()` 仅兼容/调试；无货提示、自动开场+「!」）；Visual=Astronaut + AnimationPlayer（运行时加载/回退，1.85m，Idle 静态站姿，面向出生点，隐藏随包 Pistol）；`Collision` StaticBody3D layer 1（Capsule）防穿模并纳入蘑菇避障；VFXAnchor/AudioAnchor/VisualController；逻辑不直接操作 Visual 动画；`arch_layers_test` 已覆盖 |
| `CrashedShip`（坠毁货船「瓜豆号」，D-021） | ✅ 已完成（纯视觉+碰撞，无逻辑脚本） | `Scenes/Props/CrashedShip.tscn`：根 Node3D 无脚本；`Visual`（`CrashedShipVisual.gd`，运行时加载 Spaceship/回退，4.6m，半埋+倾斜，冻结动画）；`Collision` StaticBody3D layer 1（Box 4.4×1.35×2.9）；不进 arch 实体表（无逻辑层），`Visual` 无碰撞 |
| `ShopTerminal` | ⏳ 可后置 | 纯交互站，无动画需求；结构补齐即可；商店功能不变 |
| 玩家 `ViewModel` | ✅ 已完成（D-015 武器链；D-020 朝向） | `Scripts/player/ViewModel.gd` 的 `TOOL_MODELS` 映射：pitchfork（草叉，初始近战）/ pistol（手枪）/ rifle（步枪）/ watering_can（喷壶）；纯视觉，挂相机下，不属实体三层结构；D-020：手枪 yaw +90°（枪口局部 +X → -Z） |

### 5.1 UI 面板（非实体；D-021/D-022）

`DialoguePanel`（D-021 教程对话）、`InventoryPanel`（D-022 物品栏/交付）、`ShopPanel`、`ResultPanel`、`HUD` 均为 `CanvasLayer` + `process_mode=ALWAYS`，**不属于 D-008 实体三层契约**（不进 `arch_layers_test` 的实体表）；它们通过分组与明确 API 与逻辑/实体交互：
- `InventoryPanel`（layer 28，组 `inventory_panel`）：纯 UI；查看模式（Tab）只读 `RunState`；交付模式（阿豆旁 F / 对话「交付物品」）勾选后用 `RunState.deliver_selected()` 一次结算；自身暂停/恢复、鼠标可见/捕获、与对话/商店/结算互斥（`open()`/`open_view()`/`open_deliver()` 在树暂停或其它面板可见时返回 false；`DialoguePanel.open()` 检查物品栏；`ShopPanel.open()` 增加 paused/inventory 守卫）；不改任何逻辑数值/公式。
- `GuideNPC` 的 F 只负责“打开面板/无货提示”，真正出售在 `InventoryPanel.confirm()`；`PlayerTool`/`InteractionComponent` 的 F 优先级与暂停屏蔽仍按 D-021 的次级交互接口。
- 守卫：`m5_tutorial_test`（对话/自动开场/旧 F 交互适配）与 **`m5_inventory_test`（第 14 个测试：物品栏/选择性交付/最低价值消耗/互斥/F 优先级/InputMap）**；`arch_layers_test` 仍 89 断言（GuideNPC 结构契约未变）。

## 6. 回归守卫

```powershell
# 结构契约守卫（覆盖 Plot / Monster / Boss / Pest / Mushroom / GuideNPC + D-019 双作物视觉 + D-020 朝向）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/arch_layers_test.tscn -Frames 300 -NoImport

# 玩法回归（14 个测试，见 TECH_SPEC §8）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m2_plot_test.tscn -Frames 900 -NoImport
```

`Tests/arch_layers_test`（D-021 后 89 断言；D-022 未改实体契约，仍 89）守：逻辑根是 Node3D、四个结构子节点存在、Visual 无碰撞且脚本不同、
AimArea 在 layer 4、`get_visual_state()` 可调用、Plot 事件信号齐全；PlotVisual 有 `CarrotRoot`/`PumpkinRoot`、
`PumpkinRoot` 已加载/回退模型、`get_visual_state()` 含 `crop_id`/`mixed`；Monster 默认 `kind=carrot_monster` 且
STATS 含普通/强化萝卜怪、无瓜怪；**GuideNPC 继承 Interactable、在 interactables 组、提示含“按 E”与“按 F”、
有 secondary_interact/deliver、有 Marker（!，Label3D）、碰撞为 StaticBody3D layer 1、Visual 含模型且无碰撞**；
D-020 朝向（手枪 yaw=+90、MonsterVisual Model yaw=+90、BossVisual model_yaw=180）；
Mushroom 继承 Interactable 且提示含“按 E”。新增迁移实体只需追加对应检查。
`m5_tutorial_test` 进一步守 GuideNPC 的 E 对话、F 打开交付面板/无货 toast、自动开场、头顶「!」隐藏与 F 优先级（D-022 适配）；
`m5_inventory_test` 守 InventoryPanel 查看/交付、`deliver_selected`、最低价值消耗、面板互斥与 InputMap（见 TECH_SPEC §8）。
