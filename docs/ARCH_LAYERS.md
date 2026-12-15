# 三层拆分架构（ARCH_LAYERS，D-008 / BOOTSTRAP §4）

> 目的：把每个可交互 / 战斗实体拆成「**逻辑实例 / Visual 子场景 / 碰撞**」三层，让美术替换、用户亲手设计场景与玩法逻辑彻底解耦。
> 当前状态（2026-12-15，D-025 后）：Plot / Monster / Boss / Pest / Mushroom / **GuideNPC（D-021；D-023 气泡交互；D-025 F 直接交付）** / **CorePickup（D-025 改 Interactable、E 拾取）** / **ItemPickup（D-025 新增）** 已按三层契约落地（M2/M3；D-019 扩展 Plot 双作物视觉与 Monster 强化怪外观）；**旧 RecycleStation 已移除（D-021，交付由 GuideNPC 接管；D-025 起 F 直接交付当前选中物品，无物品栏面板、无 Tab）**；CrashedShip 为纯视觉+碰撞（无逻辑脚本）；**BossPlot 击败后按 D-023 不直接打开结算**（逻辑层置 `RunState.boss_defeated` / 停表，结算由 GuideNPC 阶段 4 的 E 调 `ResultPanel.open()`）；**D-025：BossPlot 仪式改为「选中物品 + 左键」四步、E 永远只提示不推进**；其余实体（BossPlot / ShopTerminal）可后置。**UI 元素（SpeechBubble / ShopPanel / ResultPanel / HUD）为 CanvasLayer，不属实体三层契约**（见 §5.1）；D-025 起旧 InventoryPanel 与旧对话面板均已删除，HUD 为 5 格物品栏 + 左下 ItemInfo + 操作行。
> 关联：[DECISIONS.md](DECISIONS.md) D-008 / D-021 / D-022 / D-023 / D-024 / D-025 · [TECH_SPEC.md](TECH_SPEC.md) §3 · [VS_PLAN.md](VS_PLAN.md) M2。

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
7. **UI 不是实体**：`SpeechBubble` / `ShopPanel` / `ResultPanel` / `HUD` 为 `CanvasLayer`，
   不参与实体三层契约，也不参与实体表/碰撞/布局（见 §5.1）；`ItemIcon3D` 为 HUD 内 `Control`；D-025 起旧 InventoryPanel 与旧对话面板已删除。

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
| `Plot`（地块） | ✅ 已完成（M2；D-019 双作物 / 混种；D-025 选中物品 + 左键种植、E 只收获） | 视觉 = `CarrotRoot`（Carrot.glb 4 阶段：发芽 0.30 / 成长 0.40→1.0 / 成熟 1.0 / 预警抖动泛红）+ `PumpkinRoot`（运行时加载普通南瓜 `Assets/Models/Crops/Pumpkin/Pumpkin.glb`，归一到成熟高 0.9m；回退链 普通→BOSS→程序化占位球）。单作只显示对应模型；混种（`get_visual_state().mixed`）两株同显并跟随同一进度；预警双株泛红抖动；收获/异变/击杀隐藏（混种异变时两株一起消失）；AimArea 仍由逻辑层 `_ready` 创建；`get_visual_state()` 增加 `crop_id` / `mixed`。D-025：种植/套种走 `use_seed(seed_item_id)`（选中种子 + 左键）；E 只在可收获（成熟/预警胡萝卜、成熟南瓜）时收获，其余只提示；收获成功把胡萝卜 45 / 南瓜品质价放入 5 格物品栏（不再直接加金币），满格拒绝且作物保持；施肥成功才消耗选中 1 个肥料；混种不可收获。 |
| `Monster`（萝卜怪 / 强化萝卜怪） | ✅ 已完成（M2；D-019 强化怪 / D-020 朝向） | 视觉=Carrot Character + 程序化动作 + KillBurst 死亡粒子 + 击杀音效（`VisualController.event_sfx`）；视觉层只读 owner `kind`：`carrot_monster_elite` → 放大 1.25× + 橙红染色 + 更久受击闪红；D-020：`Model` 包装层 yaw +90°（脸在局部 +X）使萝卜怪面向玩家；已删除瓜怪 `melon_monster`；D-025：击杀掉落的 `CorePickup` 由玩家按 E 拾取（不再自动吸附/自动入包）。 |
| `BossPlot` | ⏳ 待迁移（种子球视觉仍在逻辑脚本内） | D-019 起第 3 步投喂改为强化核心（数值不变）；**D-023：`on_boss_defeated()` 置 `boss_defeated=true` / `run_active=false`（停表）、清空地块、toast 引导回阿豆，不打开结算**；结算由 GuideNPC 阶段 4 的第二次 E 调 `ResultPanel.open()`。**D-025**：`_ready` 加 `boss_plots` 组（仍保留 `plots`）；仪式全部改为「选中物品 + 左键」：`plant_boss_seed()`（选中霸主种子，消耗选中那枚）→ `water_crop()`（选中喷壶，不消耗）→ `fertilize_crop()`（选中肥料，成功消耗）→ `feed_elite_core()`（选中强化核心，只消耗选中的那枚）→ 5s 破土 → 两阶段 Boss 3000HP；**E 永远只提示、绝不推进/不消耗**；基础核心不能投喂；普通种子遇霸主地由 PlayerTool 拒绝。 |
| `Boss`（霸主南瓜） | ✅ 已完成（M3：正式模型已接入；D-019 正名） | `BossVisual` 运行时加载 `Pumpkin.glb`（CreativeTrio，霸主南瓜，自动归一 2.6m + 贴地 + 材质染色：阶段/暴露/受击）+ 信号驱动贴地预警/死亡粒子；占位胶囊保留为资产缺失回退；D-020：`model_yaw_degrees=180`（南瓜脸在局部 +Z）让表情对准玩家；逻辑零改动；D-025 未改 Boss 数值/阶段。 |
| `Pest`（害虫） | ✅ 已完成（M3） | `Scenes/Props/Pest.tscn`：Area3D 逻辑根（layer 2）+ Visual 红球；Plot 改为实例化场景 |
| `CorePickup`（基础 / 强化核心） | ⏳ 轻量实体（未拆 Visual 子场景，可后置；D-025 改为 Interactable + E 拾取） | 根 `Area3D`（layer 2，保留 `cores` 组、发光球外观：基础=青色、强化=更大橙金）；**D-025：`extends Interactable`**（经 `super._ready()` 加入 `interactables` 组）、`interaction_range = 2.0`（tscn 配置）、`get_prompt` 用 `RunState.format_pickup_prompt(item_id, value)`；`interact(_player)` 走 E 拾取：满格 toast `物品栏已满（5/5），无法拾取` 并保持原地；成功 `RunState.add_item("base_core"/"elite_core", value)`（置 guide 标记）、`Sfx.play_recycle()`、移出 `cores`/`interactables` 组并 `queue_free()`；**删除自动吸附/自动入包/ATTRACT_RADIUS/PICKUP_RADIUS**；`_physics_process` 只保留自转；`kind`/`value` 与核心价值公式不变。 |
| `Mushroom`（小蘑菇） | ✅ 已完成（M3 改版；D-018 E 采集；D-025 E 拾取物品化） | 轻量采集物：Area3D 逻辑根（layer 2，继承 `Interactable` → `interactables` 组，另保留 `mushrooms` 组）+ Visual；靠近 ≤2.0m 按 E 拾取；`MushroomSpawner` 随机刷新时做障碍探测（layer 1 静态体）与间距约束，不刷入障碍。**D-025**：E 成功才 `RunState.add_item("mushroom", RunState.MUSHROOM_PRICE=20)`；满格 toast `物品栏已满（5/5），无法拾取` 且实体留在原地（不移组、不 queue_free）；成功移出 `mushrooms`/`interactables` 组、toast 用 `RunState.format_pickup_toast("mushroom", 20)`、`queue_free()`；提示用 `format_pickup_prompt("mushroom", 20)`（→ `按 E 拾取 蘑菇（价值 20 金）`）；不再有“按 E 采集”的旧文案。 |
| **`ItemPickup`（D-025 新增：Q 丢弃的地面物品）** | ✅ 已完成（三层轻量实体；D-025） | `Scenes/Props/ItemPickup.tscn`：仅根 `Node3D`（名字 `ItemPickup`）+ `Scripts/world/ItemPickup.gd`（`extends Interactable`，`_ready` 调 `super._ready()` 并加入 `item_pickups` 组；`interaction_range = 2.0`）；**无碰撞、不阻挡**；`setup(item)` 保存 item 的 `item_id/name/value/ammo`，运行时构建 `Visual` 子节点：14 种 id 的 3D 视觉（11 个 GLB + 蘑菇/基础核心/强化核心内置造型 + 加载失败安全回退，按 AABB 自动归一与落地；`_process` 轻微绕 Y 旋转）；E 拾取 → `RunState.add_item(item_id, value, ammo)`（保留价值/弹药；满格 toast `物品栏已满（5/5），无法拾取` 并保留实体；成功移出 `interactables`/`item_pickups` 并 `queue_free()`）；`get_prompt`/toast 用 `RunState.format_pickup_prompt/format_pickup_toast`（用保存的 value）；**不自动吸附/不自动消失**；由 PlayerTool 的 Q 在玩家前方约 0.9–1.2m 可达地面生成。 |
| `RecycleStation`（历史标注；D-025 已由 F 直接交付取代） | 🗑️ 已移除（D-021） | 场景/脚本与 Level01 实例已删除；交付由 `GuideNPC` 接管；`RunState` 的旧结算 API 仅兼容测试保留，D-025 起 `deliver_selected_item()` 为唯一交付入口（F 直接交付当前选中可交付物，无面板）。 |
| `GuideNPC`（NPC 阿豆；D-021；D-023 2D 气泡阶段对话；**D-025 F 直接交付**） | ✅ 已完成 | `Scenes/Props/GuideNPC.tscn`：逻辑根 Node3D（`GuideNPC.gd`，extends Interactable，interactables/guide_npc 组，interaction_range 2.8，`bubble_visible_range=3.6`，`auto_open_delay=0.75`，`process_mode=ALWAYS`）；**E = 气泡翻页**（隐藏→显示当前句 / 显示中→下一句 / 组内循环；组 4 且气泡实际可见时再按 E → `ResultPanel.open()`；首次 E 置 `guide_met`；不暂停不改鼠标）；**F = `secondary_interact(_player)` 直接交付**：暂停/面板打开返回 false；调用 `RunState.deliver_selected_item()`，成功 `Sfx.play_recycle()` + toast `交付 %s：+%d 金（当前金币 %d）`，空槽 toast `请先选中要交付的物品（1-5 选择物品栏）`，不可交付 toast `%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜）`；**不检查与阿豆距离（由 PlayerTool 的 F 入口按 ≤ interaction_range 2.8m 判定）、不要求自己是最近可交互对象、不暂停/不改鼠标/不开面板**；D-025 删除旧 `deliver()` 兼容入口；`_blocking_panel_open()` 只检查 `shop_panel`、`result_panel`。就绪约 0.75s 首次自动显示组 0 第 1 句（不暂停、不置 `guide_met`；headless/`--shot` 跳过、`--tutorial` 强制、`allow_headless_auto_open` 测试）；离开范围/暂停面板/结算 → 收起气泡（`bubble_active=false`，进度保留）；**镜头遮挡只投影隐藏（逻辑保留）**；组切换归 0 且只亮「!」，唯一例外是 **`RunState.mushroom_delivered()` 信号触发的组 0→1 自动显示（D-025；成功交付蘑菇时 emit）**；头顶「!」= `has_unread_guide_content()` 且气泡未在屏幕上显示；提示常量 `按 E 与%s对话 · 按 F 交付选中物品` / `按 E 继续 · 按 F 交付选中物品` / `按 E 结算 · 按 F 交付选中物品`；`BubbleAnchor`（Node3D，y=2.3）供 `SpeechBubble` 投影；Visual=Astronaut + AnimationPlayer（运行时加载/回退，1.85m，Idle 静态站姿，面向出生点，隐藏随包 Pistol）；`Collision` StaticBody3D layer 1（Capsule）防穿模并纳入蘑菇避障；VFXAnchor/AudioAnchor/VisualController；逻辑不直接操作 Visual 动画；`arch_layers_test` 已覆盖（含 `BubbleAnchor`）。 |
| `CrashedShip`（坠毁货船「瓜豆号」，D-021） | ✅ 已完成（纯视觉+碰撞，无逻辑脚本） | `Scenes/Props/CrashedShip.tscn`：根 Node3D 无脚本；`Visual`（`CrashedShipVisual.gd`，运行时加载 Spaceship/回退，4.6m，半埋+倾斜，冻结动画）；`Collision` StaticBody3D layer 1（Box 4.4×1.35×2.9）；不进 arch 实体表（无逻辑层），`Visual` 无碰撞 |
| `ShopTerminal` | ⏳ 可后置 | 纯交互站，无动画需求；结构补齐即可；自动售货机功能不变；D-023 起南瓜种子/霸主种子按 `RunState.is_shop_item_unlocked()` 在 `ShopPanel` 灰显/禁用并显示解锁条件；**D-025：商品改为 9 项（新增草叉/喷壶各 20 金），可重复购买、不检查已拥有；步枪需栏内 1 个基础核心并消耗价值最低者（原 5 格满也可买）；非步枪满 5 格拒绝且不扣钱；买到即入第一个空槽并自动选中；`ShopPanel.open()` 只拒绝 visible/paused（不再有旧物品栏互斥）**。 |
| 玩家 `ViewModel` | ✅ 已完成（D-015 武器链；D-020 朝向；D-025 按选中物品切换） | `Scripts/player/ViewModel.gd` 的 `TOOL_MODELS` 映射：pitchfork（草叉）/ pistol（手枪）/ rifle（步枪）/ watering_can（喷壶）；纯视觉，挂相机下，不属实体三层结构；D-020：手枪 yaw +90°（枪口局部 +X → -Z）；D-025：ViewModel 按 `RunState.get_selected_item_id()` 切换模型（4 工具/武器），非工具/空槽隐藏；仍读 `TOOL_MODELS`，不再读旧 `current_tool_id` 字段（旧字段已删除）。 |

### 5.1 UI 元素（非实体；D-021/D-022/D-023/D-024/D-025）

`SpeechBubble`（D-023 阿豆 2D 气泡）、`ShopPanel`、`ResultPanel`、`HUD` 均为 `CanvasLayer`（`HUD`/`SpeechBubble` 不暂停；`ShopPanel`/`ResultPanel` 打开时暂停且 `process_mode=ALWAYS`），**不属于 D-008 实体三层契约**（不进 `arch_layers_test` 的实体表）；它们通过分组与明确 API 与逻辑/实体交互。旧对话面板已按 D-023 删除，旧对话组不再存在；**D-025：旧 InventoryPanel（查看/交付面板）已删除，无背包、无 Tab、无任何交付面板**；`ItemIcon3D`（D-024；D-025 扩到 14 配置）是挂 HUD 内的 `Control` 子控件（3D 微缩图标），同样不属于实体三层契约。

- `SpeechBubble`（D-023；layer 9 < HUD 10，组 `speech_bubble`，`PROCESS_MODE_ALWAYS`，默认隐藏，加入 `Level01` 根）：**纯展示 UI**，只含三个 Label（名字标「阿豆」/ 正文 / 提示「按 E 继续 ▸」或「按 E 结算 ▸」）；全部 `mouse_filter=IGNORE`、无按钮、不可点击；不暂停、不改鼠标、不读写逻辑状态。每帧把 `GuideNPC/BubbleAnchor`（约 2.3m）世界坐标用 `Camera3D.unproject_position` 投到屏幕，屏幕边缘夹取、底部预留 HUD 交互提示区（`BOTTOM_RESERVED=184`；D-024 由 150 调大）；相机不存在 / headless / 相机后方 / NPC 本体不在视口 → 内层内容安全隐藏（`CanvasLayer.visible` = 逻辑显示，`is_projected_visible()` = 投影可见）；`GuideNPC` 只调用 `show_bubble()/hide_bubble()`。`arch_layers_test` 有非实体 UI 守卫（CanvasLayer / 纯 Label 无按钮 / `mouse_filter=IGNORE` / 不属实体组 / 无旧对话组，见 §6）。
- `GuideNPC` 与气泡联动：气泡对玩家“有效可见” = 逻辑 active 且阿豆在镜头内（`is_bubble_on_screen()`；headless/无相机视为在镜头内）；此时 HUD 提示为「按 E 继续 · 按 F 交付选中物品」（组 4「按 E 结算 · 按 F 交付选中物品」），否则为正常提示「按 E 与阿豆对话 · 按 F 交付选中物品」。镜头遮挡只投影隐藏（逻辑 active 保留、进度保留、不解除自动首显）；**背对时按 E 不跳句**（按“隐藏→显示当前句”处理）。离开范围 / 暂停面板 / 结算 → 收起气泡（`bubble_active=false`，进度保留）。组切换：句子进度归 0、隐藏气泡、只亮「!」；唯一例外 = **D-025 起由 `RunState.mushroom_delivered()` 信号（成功交付蘑菇时 emit）触发的组 0→1 自动显示**（范围内且未被暂停/面板阻挡 → 显示组 1 第 1 句；远离/被挡只亮「!」；`guide_met` 保持 false）。头顶「!」= `RunState.has_unread_guide_content()` 且气泡未在屏幕上显示。`process_mode=ALWAYS`（暂停时也能刷新 Marker/隐藏气泡），但不暂停游戏。
- `ShopPanel`（layer 20，组 `shop_panel`）：自动售货机面板；打开暂停 + 鼠标可见，ESC/关闭按钮退出；D-023 起未解锁商品（南瓜种子←基础核心；霸主种子←强化核心）灰显/禁用 + 条件提示，刷新时读最新 `RunState.is_shop_item_unlocked()` / `get_shop_item_lock_hint()`；`buy_item()` 锁定拒绝返回提示原文且不扣钱。**D-025**：按 `RunState.SHOP_ITEMS.keys()` 动态构建 9 项按钮（顺序 草叉/喷壶/胡萝卜种子/南瓜种子/霸主种子/手枪/步枪/肥料/医疗包）；`open()` 仅 visible 或 `get_tree().paused` 时拒绝（删除与旧物品栏的互斥）；购买成功立即 `refresh()`，HUD 自己订阅 `RunState.inventory_changed` 在暂停中即时刷新；9 项在 1152×648 逻辑画布内实测面板 1040×541、无需 ScrollContainer；只读 API 保留 `get_item_button(s)` / `is_item_locked` / `get_item_lock_hint` / `get_item_text` / `get_item_state` / `refresh`。
- `ResultPanel`（layer 30，组 `result_panel`）：通关 `open()` 置 `RunState.boss_result_shown=true`（由 GuideNPC 阶段 4 的 E 调用；`DevTools --result` 直开仍可用）；失败 `open_failure()` 不置 `boss_result_shown`、不可 ESC 关闭；通关 ESC 关闭后可重复 `open()`；R = `reset_run()` + 重载场景；暂停/鼠标/评级文案不变。
- `HUD`（layer 10；D-025 物品栏重构，逻辑画布 1152×648，1280×720/1920×1080 等比缩放）：**左上** `HPBar`+`HPText`（232×30，x=16..248、y=12..42；与 640 宽居中的 `BossBar`（x=256 起）留 8px 间隙）在用时 `TimerLabel`（y=48）正上方，`Debug`（F3、默认隐藏、y=78）在用时下方；**底部居中** `Root/ItemBar`（HBoxContainer：x=326..826、y=520..612；5 个 `ItemSlot1..5`，各 92×92、间隔 10、底 -36、居中、不响应鼠标）。每槽：`Number`（1–5 常驻，左上）、`SeedBadge`（右上角小号角标，文本 `种`，仅 `carrot_seed`/`pumpkin_seed`/`boss_seed` 且槽非空时显示）、`Icon`（`ItemIcon3D`，仅非空槽懒创建 1 个，空槽释放并移除，图标在 Number/SeedBadge 之下）；状态：选中（含空槽）= 橙金 `Color(1, 0.88, 0.4)` 边框 2 + 略亮底、非选中非空 normal、非选中空槽 empty、数字常驻；初始 5 格空、第 1 格选中。**左下** `Root/ItemInfo`（16..316 × 510..604，300×94，14px、自动换行、浅色字 + outline 3）：空槽 `当前物品：空`；非空 = `当前物品：<名>` + 换行 + `RunState.get_item_use_hint(item_id, value)`（逐字见 TECH_SPEC §8 / 契约 §6）。**底部操作行** `Root/Controls`（16..1136 × 618..640，13px 单行居中不换行，实测文本宽 576<1120）：逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`。`Prompt`（顶 -172 / 底 -142 = 476..506）、`AmmoInfo`（892..1136 × 508..538）、`GoldLabel`（892..1136 × 544..574）、`BossBar`（256..896 × 10..34）、`CropInfo`（592..1136 × 12..40）、`Crosshair`、`Toast`、`HitFlash` 原位/原样；`SpeechBubble` 在其下层（layer 9 < 10，底部预留 `BOTTOM_RESERVED=184`）。**刷新**：HUD 只订阅 `RunState.inventory_changed` 与 `health_changed`（`_on_inventory_changed` 内同步 5 格/高亮/图标/角标/ItemInfo/金币；暂停中购买也立即刷新）；所有 HUD `Control` `mouse_filter=IGNORE`，不做拖拽/点击。只读测试接口：`get_item_slot_state(slot)`（1..5；13 键：`slot,item_id,item_name,empty,selected,has_icon,icon_item,icon_is_fallback,number,style,is_seed,seed_badge_visible,seed_badge_text`）、`get_item_info_text()`、`get_controls_text()`；D-025 删除旧 `get_tool_slot_state`/`get_seed_slot_state` 及旧 HUD 字段/常量。
- `ItemIcon3D`（D-024 引入；**D-025 扩到 14 配置**；`Scripts/ui/ItemIcon3D.gd`，`class_name ItemIcon3D`，`extends Control`，纯代码单文件无独立 `.tscn`，挂 HUD 槽位内）：透明 SubViewport（256×256、`own_world_3d` 独立世界）+ 正交 Camera3D（统一 3/4 视角：yaw 32°/仰角 22°）+ 灯光（WorldEnvironment 环境光 + 主光 + 补光/轮廓光）+ 运行时加载 GLB（`ResourceLoader.exists` 检查；缺失/空路径安全回退 2D 占位 `Fallback`，不报错）；同 item 幂等；静态姿势、不播动画；**一次性渲染**（`UPDATE_ONCE`，非 `UPDATE_ALWAYS`，不每帧重渲）；懒加载（HUD 首次出现该物品才创建）；每槽最多 1 个组件，HUD 最多 5 个组件/5 个 SubViewport（D-025 取消旧的 6 视口/种子缓存口径）；AABB（顶点投影包围）归一 + 统一 3/4 视角。**D-025 14 项映射**：既有 4 武器与 carrot/pumpkin 原配置不变；`carrot_seed`=Crops/Carrot/Carrot.glb（fill 0.68）、`pumpkin_seed`=Crops/Pumpkin/Pumpkin.glb（fill 0.68）、`boss_seed`=Boss/Pumpkin/Pumpkin.glb（fill 0.70）、`fertilizer`=Items/Fertilizer/FertilizerBag.glb（fill 0.80、yaw 20）、`medkit`=Items/Medkit/FirstAidKit.glb（fill 0.80、yaw 20）；`mushroom`/`base_core`/`elite_core` 的 `path=""`，Fallback 符号 菇/核/强（`setup` 返回 false、无 SubViewport）；未知 item 仍 `?`；共 11 个非空模型路径（9 个唯一 GLB + 2 复用），全部 `ResourceLoader.exists` 为 true。
- 守卫：`m5_tutorial_test`（D-025 重写：5 组数据/气泡/自动首显/「!」/组切换/阶段 4/解锁/F 直接交付/组 0→1 信号触发/旧称清理/文档扫描）、`m5_inventory_test`（D-025 重写：5 格物品栏/选格/自动选槽/商店 9 项与购买规则/三类 E 拾取/收获物品化/选中物品左键使用/Q 丢弃与 ItemPickup/F 交付/旧 API 清理）、`m5_hud_test`（D-025 重写：HUD 新结构/ItemBar/ItemInfo/Controls/ItemIcon3D 14 配置/只读 API/暂停中购买刷新/旧 HUD 清理）、`arch_layers_test`（D-025 适配：GuideNPC F 直接交付、ItemPickup/CorePickup E 拾取契约、无 InventoryPanel 等）与其余 11 个重写/适配测试；全量 15/15 PASS、断言总数 7991（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=102、m4_boss=41、m4_result=66、m5_run_flow=121、m5_tutorial=1633、m5_inventory=1837、m5_hud=2326、arch_layers=202）。**历史（D-025 前，仅作历史标注）**：D-023 为 14/14、2637 断言；D-024 为 15/15、3448 断言（`m5_tutorial_test` 1060 / `m5_inventory_test` 493 / `m5_hud_test` 811 / `arch_layers_test` 129）——D-025 全部重写/适配后旧数字不再适用。

## 6. 回归守卫

```powershell
# 结构契约守卫（Plot / Monster / Boss / Pest / Mushroom / GuideNPC / CorePickup / ItemPickup + D-019 双作物视觉 + D-020 朝向 + D-023 BubbleAnchor/SpeechBubble + D-025 F 直接交付与 E 拾取契约）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/arch_layers_test.tscn -Frames 300 -NoImport

# 玩法回归（15 个测试，见 TECH_SPEC §8）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m2_plot_test.tscn -Frames 900 -NoImport
```

`Tests/arch_layers_test`（M2 新增；D-021 后 89 断言；D-023 增 `BubbleAnchor` 与 `SpeechBubble` 非实体 UI 守卫，断言数 = 129；**D-025 适配：GuideNPC 的 F 直接交付契约、ItemPickup/CorePickup 的 E 拾取契约、无 InventoryPanel、旧 `deliver()` 入口已删除**；断言数 202，见 TECH_SPEC §8）守：逻辑根是 Node3D、四个结构子节点存在、Visual 无碰撞且脚本不同、
AimArea 在 layer 4、`get_visual_state()` 可调用、Plot 事件信号齐全；PlotVisual 有 `CarrotRoot`/`PumpkinRoot`、
`PumpkinRoot` 已加载/回退模型、`get_visual_state()` 含 `crop_id`/`mixed`；Monster 默认 `kind=carrot_monster` 且
STATS 含普通/强化萝卜怪、无瓜怪；**GuideNPC 继承 Interactable、在 interactables 组、提示为 `按 E 与%s对话 · 按 F 交付选中物品`（含“按 E”与“按 F”）、`secondary_interact` 直接交付、无旧 `deliver()` 入口（D-025 已删除）、有 Marker（!，Label3D）与 `BubbleAnchor`、碰撞为 StaticBody3D layer 1、Visual 含模型且无碰撞、监听 `RunState.mushroom_delivered`**；
**`ItemPickup`：根 Node3D、继承 Interactable、`item_pickups`/`interactables` 组、无物理阻挡、`interaction_range=2.0`、提示含 `按 E 拾取`、有 3D 视觉/回退**；**`CorePickup`：继承 Interactable、在 `cores`/`interactables` 组、layer 2、提示含 `按 E 拾取`、无自动吸附/自动入包常量与物理**；**`Mushroom`：继承 Interactable、在 `interactables`/`mushrooms` 组、提示含 `按 E 拾取`**；
**`SpeechBubble` 为 CanvasLayer、纯 Label / 无按钮、`mouse_filter=IGNORE`、不属实体表、无旧对话组**；
**D-025：`Level01.tscn` 无 InventoryPanel；`Scenes/UI/InventoryPanel.tscn`/`Scripts/ui/InventoryPanel.gd` 不存在**；
D-020 朝向（手枪 yaw=+90、MonsterVisual Model yaw=+90、BossVisual model_yaw=180）；
D-023 术语清理（基础核心）。新增迁移实体只需追加对应检查。
`m5_tutorial_test` 进一步守 GuideNPC 的 E 气泡翻页、**F 直接交付选中物品（不暂停/不改鼠标/不开面板/不要求最近对象）**、自动首显（约 0.75s、不置 `guide_met`）、头顶「!」、组切换与 **D-025 组 0→1 信号触发（`mushroom_delivered`）**、阶段 4 结算流程（击败不弹 / 回阿豆两次 E）、自动售货机解锁与旧称清理（D-025 重写；镜头遮挡/背对不跳句与真实窗口行为列入真实窗口验收）；
`m5_inventory_test` 守 5 格物品栏与选格/自动选槽、商店 9 项与购买规则、三类 E 拾取（蘑菇/核心/ItemPickup）、收获物品化、选中物品左键使用、Q 丢弃与 ItemPickup、F 交付与旧 API 清理（D-025 重写，见 TECH_SPEC §8）。
`m5_hud_test` 守 HUD 新结构/布局（`ItemBar` 5 槽、`ItemInfo`、`Controls`、保留元素、旧节点删除）、槽位状态与角标、`ItemIcon3D` 14 配置（11 模型 + 3 Fallback、5 视口上限、空槽释放/同槽换物复用、一次性渲染）、只读 API、暂停中购买即时刷新与旧 HUD 清理（D-025 重写，见 TECH_SPEC §8）。
