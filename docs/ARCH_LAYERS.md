# 三层拆分架构（ARCH_LAYERS，D-008 / BOOTSTRAP §4）

> 目的：把每个可交互 / 战斗实体拆成「**逻辑实例 / Visual 子场景 / 碰撞**」三层，让美术替换、用户亲手设计场景与玩法逻辑彻底解耦。
> 当前状态：Plot / Monster / Boss / Pest / Mushroom / **GuideNPC（D-021；D-023 气泡交互）** 已按三层契约落地（M2/M3；D-019 扩展 Plot 双作物视觉与 Monster 强化怪外观）；**RecycleStation 已移除（D-021，交付由 GuideNPC 接管；D-023 起 E 为 2D 气泡翻页、F 仍打开 InventoryPanel 交付模式）**；CrashedShip 为纯视觉+碰撞（无逻辑脚本）；**BossPlot 击败后按 D-023 不直接打开结算**（逻辑层置 `RunState.boss_defeated` / 停表，结算由 GuideNPC 阶段 4 的 E 调 `ResultPanel.open()`）；其余实体（BossPlot / CorePickup / 交互站）可后置。**UI 元素（SpeechBubble / InventoryPanel / ShopPanel / ResultPanel / HUD）为 CanvasLayer，不属实体三层契约**（见 §5.1）；旧对话面板已按 D-023 删除。
> 关联：[DECISIONS.md](DECISIONS.md) D-008 / D-021 / D-022 / D-023 / D-024 · [TECH_SPEC.md](TECH_SPEC.md) §3 · [VS_PLAN.md](VS_PLAN.md) M2。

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
7. **UI 不是实体**：`SpeechBubble` / `InventoryPanel` / `ShopPanel` / `ResultPanel` / `HUD` 为 `CanvasLayer`，
   不参与实体三层契约，也不参与实体表/碰撞/布局（见 §5.1）。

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
| `BossPlot` | ⏳ 待迁移 | 种子球视觉仍在逻辑脚本内；D-019 起第 3 步投喂改为强化核心（流程/数值不变）；**D-023：`on_boss_defeated()` 置 `boss_defeated=true` / `run_active=false`（停表）、清空地块、toast 引导回阿豆，不打开结算**；结算改由 GuideNPC 阶段 4 的第二次 E 调 `ResultPanel.open()` |
| `Boss`（霸主南瓜） | ✅ 已完成（M3：正式模型已接入；D-019 正名） | `BossVisual` 运行时加载 `Pumpkin.glb`（CreativeTrio，霸主南瓜，自动归一 2.6m + 贴地 + 材质染色：阶段/暴露/受击）+ 信号驱动贴地预警/死亡粒子；占位胶囊保留为资产缺失回退；D-020：`model_yaw_degrees=180`（南瓜脸在局部 +Z）让表情对准玩家；逻辑零改动 |
| `Pest`（害虫） | ✅ 已完成（M3） | `Scenes/Props/Pest.tscn`：Area3D 逻辑根（layer 2）+ Visual 红球；Plot 改为实例化场景 |
| `CorePickup`（基础 / 强化核心） | ⏳ 轻量实体（未拆 Visual 子场景，可后置） | `Area3D` 逻辑根（layer 2）+ `Mesh`；D-019 新增 `kind`（normal/elite）：基础=青色小球、强化=更大橙金球（`_apply_kind_visual`），拾取按 kind 进 `core_values` / `elite_core_values`，toast 区分；吸附/拾取逻辑不变；组名保持 `cores`；D-023 仅术语（基础核心） |
| `Mushroom`（小蘑菇） | ✅ 已完成（M3 改版；D-018 E 键采集） | 轻量采集物：Area3D 逻辑根（layer 2，继承 `Interactable` → `interactables` 组）+ Visual；靠近 ≤2.0m 按 E 拾取（不再自动拾取）；`MushroomSpawner` 随机刷新时做障碍探测（layer 1 静态体）与间距约束，不刷入障碍 |
| `RecycleStation` | 🗑️ 已移除（D-021） | 场景/脚本与 Level01 实例已删除；交付由 `GuideNPC` 接管；`RunState` 的 `recycle_cores` / `recycle_elite_cores` / `sell_mushrooms` / `deliver_cores_and_mushrooms` API 保留 |
| `GuideNPC`（NPC 阿豆；D-021；D-022 F 交付面板；**D-023 2D 气泡阶段对话**） | ✅ 已完成 | `Scenes/Props/GuideNPC.tscn`：逻辑根 Node3D（`GuideNPC.gd`，extends Interactable，interactables/guide_npc 组，interaction_range 2.8，`bubble_visible_range=3.6`，`auto_open_delay=0.75`，`process_mode=ALWAYS`）；**E = 气泡翻页**（隐藏→显示当前句 / 显示中→下一句 / 组内循环；组 4 且气泡实际可见时再按 E → `ResultPanel.open()`；首次 E 置 `guide_met`；不暂停不改鼠标）；**F = `secondary_interact()` → 有可卖物时打开 InventoryPanel 交付模式，无货 toast；`deliver()` 仅兼容/调试**；就绪约 0.75s 首次自动显示组 0 第 1 句（不暂停、不置 `guide_met`；headless/`--shot` 跳过、`--tutorial` 强制、`allow_headless_auto_open` 测试）；离开范围/暂停面板/结算 → 收起气泡（`bubble_active=false`，进度保留）；**镜头遮挡只投影隐藏（逻辑保留）**；组切换归 0 且只亮「!」，唯一例外是 InventoryPanel 关闭触发组 0→1 自动显示（`opened`/`closed` 信号）；头顶「!」= `has_unread_guide_content()` 且气泡未在屏幕上显示；`BubbleAnchor`（Node3D，y=2.3）供 `SpeechBubble` 投影；Visual=Astronaut + AnimationPlayer（运行时加载/回退，1.85m，Idle 静态站姿，面向出生点，隐藏随包 Pistol）；`Collision` StaticBody3D layer 1（Capsule）防穿模并纳入蘑菇避障；VFXAnchor/AudioAnchor/VisualController；逻辑不直接操作 Visual 动画；`arch_layers_test` 已覆盖（含 `BubbleAnchor`） |
| `CrashedShip`（坠毁货船「瓜豆号」，D-021） | ✅ 已完成（纯视觉+碰撞，无逻辑脚本） | `Scenes/Props/CrashedShip.tscn`：根 Node3D 无脚本；`Visual`（`CrashedShipVisual.gd`，运行时加载 Spaceship/回退，4.6m，半埋+倾斜，冻结动画）；`Collision` StaticBody3D layer 1（Box 4.4×1.35×2.9）；不进 arch 实体表（无逻辑层），`Visual` 无碰撞 |
| `ShopTerminal` | ⏳ 可后置 | 纯交互站，无动画需求；结构补齐即可；自动售货机功能不变；D-023 起南瓜种子/霸主种子按 `RunState.is_shop_item_unlocked()` 在 `ShopPanel` 灰显/禁用并显示解锁条件 |
| 玩家 `ViewModel` | ✅ 已完成（D-015 武器链；D-020 朝向） | `Scripts/player/ViewModel.gd` 的 `TOOL_MODELS` 映射：pitchfork（草叉，初始近战）/ pistol（手枪）/ rifle（步枪）/ watering_can（喷壶）；纯视觉，挂相机下，不属实体三层结构；D-020：手枪 yaw +90°（枪口局部 +X → -Z） |

### 5.1 UI 元素（非实体；D-021/D-022/D-023/D-024）

`SpeechBubble`（D-023 阿豆 2D 气泡）、`InventoryPanel`（D-022 物品栏/交付）、`ShopPanel`、`ResultPanel`、`HUD` 均为 `CanvasLayer` + `process_mode=ALWAYS`，**不属于 D-008 实体三层契约**（不进 `arch_layers_test` 的实体表）；它们通过分组与明确 API 与逻辑/实体交互。旧对话面板已按 D-023 删除，旧对话组不再存在。`ItemIcon3D`（D-024）是挂 HUD 内的 `Control` 子控件（3D 微缩图标），同样不属于实体三层契约。

- `SpeechBubble`（D-023；layer 9 < HUD 10，组 `speech_bubble`，`PROCESS_MODE_ALWAYS`，默认隐藏，加入 `Level01` 根）：**纯展示 UI**，只含三个 Label（名字标「阿豆」/ 正文 / 提示「按 E 继续 ▸」或「按 E 结算 ▸」）；全部 `mouse_filter=IGNORE`、无按钮、不可点击；不暂停、不改鼠标、不读写逻辑状态。每帧把 `GuideNPC/BubbleAnchor`（约 2.3m）世界坐标用 `Camera3D.unproject_position` 投到屏幕，屏幕边缘夹取、底部预留 HUD 交互提示区；相机不存在 / headless / 相机后方 / NPC 本体不在视口 → 内层内容安全隐藏（`CanvasLayer.visible` = 逻辑显示，`is_projected_visible()` = 投影可见）；`GuideNPC` 只调用 `show_bubble()/hide_bubble()`。`arch_layers_test` 有非实体 UI 守卫（CanvasLayer / 纯 Label 无按钮 / `mouse_filter=IGNORE` / 不属实体组 / 无旧对话组，见 §6）。
- `GuideNPC` 与气泡/面板联动：气泡对玩家“有效可见” = 逻辑 active 且阿豆在镜头内（`is_bubble_on_screen()`；headless/无相机视为在镜头内）；此时 HUD 提示为「按 E 继续 · 按 F 交付核心/蘑菇」（组 4「按 E 结算 · …」），否则为正常提示「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」。镜头遮挡只投影隐藏（逻辑 active 保留、进度保留、不解除自动首显）；**背对时按 E 不跳句**（按“隐藏→显示当前句”处理）。离开范围 / 暂停面板 / 结算 → 收起气泡（`bubble_active=false`，进度保留）。组切换：句子进度归 0、隐藏气泡、只亮「!」；唯一例外 = `InventoryPanel` 的 `opened`/`closed` 触发的组 0→1 自动显示（关闭时仍在范围且无暂停/面板）。头顶「!」= `RunState.has_unread_guide_content()` 且气泡未在屏幕上显示。`process_mode=ALWAYS`（暂停时也能刷新 Marker/隐藏气泡），但不暂停游戏。
- `InventoryPanel`（layer 28，组 `inventory_panel`）：纯 UI；查看模式（Tab）只读 `RunState`；交付模式（阿豆旁 F，唯一交付入口）勾选后用 `RunState.deliver_selected()` 一次结算；自身暂停/恢复、鼠标可见/捕获、与自动售货机/结算/自身互斥（`open()`/`open_view()`/`open_deliver()` 在树暂停或其它面板可见时返回 false；`ShopPanel.open()` 有 paused/inventory 守卫；结算打开时物品栏不打开）；**不再引用旧对话组**；`opened`/`closed` 信号供 GuideNPC 联动组 0→1 自动显示；不改任何逻辑数值/公式。
- `ShopPanel`（layer 20，组 `shop_panel`）：自动售货机面板；打开暂停 + 鼠标可见，ESC/关闭按钮退出；D-023 起未解锁商品（南瓜种子←基础核心；霸主种子←强化核心）灰显/禁用 + 条件提示，刷新时读最新 `RunState.is_shop_item_unlocked()` / `get_shop_item_lock_hint()`；`buy_item()` 锁定拒绝返回提示原文且不扣钱；不改数值。
- `ResultPanel`（layer 30，组 `result_panel`）：通关 `open()` 置 `RunState.boss_result_shown=true`（由 GuideNPC 阶段 4 的 E 调用；`DevTools --result` 直开仍可用）；失败 `open_failure()` 不置 `boss_result_shown`、不可 ESC 关闭；通关 ESC 关闭后可重复 `open()`；R = `reset_run()` + 重载场景；暂停/鼠标/评级文案不变。
- `HUD`（layer 10；D-024 改版，逻辑画布 1152×648，1280×720/1920×1080 等比缩放）：**左上** `HPBar`+`HPText`（232×30，x=16..248、y=12..42；为在 1152 逻辑宽下与 640 宽居中的 `BossBar`（x=256 起）留 8px 间隙、避免重叠，由 260 收窄；HP 文本/样式/高度与受击红闪逻辑不变）在用时 `TimerLabel` 正上方（y=48），`Debug`（F3、默认隐藏、y=78）在用时下方；**底部居中** `Root/ToolBar/ToolSlot1..4`（每格 92×92、间隔 10、底 -36；`ToolBar` 375..777 × 520..612；顺序 草叉/喷壶/手枪/步枪；数字 1–4 常驻，1/2 初始有 `ItemIcon3D` 微缩模型、3/4 空槽仅数字；已拥有未选中 normal、选中橙金 `Color(1, 0.88, 0.4)` 描边 + 略亮底、空槽 dark + 低透明描边且永不选中；未拥有按 1–4 仍 toast，不高亮）；工具栏正下方 `Root/Controls` 基础操作行（底 -8、13px 小号灰字、单行居中、不换行；16..1136 × 618..640；逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互 · 左键 使用工具 · 1-4 切换工具 · Q 切换种子 · F 施肥/交付 · Tab 物品栏`），工具栏上方 `Root/Prompt` 交互提示（顶 -172 / 底 -142；避开右下 `AmmoInfo` 的 y=508..538）；**右侧中部** `Root/SeedBar/SeedSlot`（84×84、**贴右 16 逻辑 px**（约 18px@1280）、垂直略偏上；@1152 时 Slot x=1052..1136；当前选中种子 3D 微缩模型 + 右下角 `×N`，`×1` 也显示）与下方 `Root/SeedBar/SeedHint`（宽 108、居中于槽；`按Q切换种子`；仅胡萝卜库存 > 0 且南瓜库存 > 0 时显示；两种库存都为 0 → 空槽：`Count` 隐藏且文本为空、提示隐藏、无霸主种子；只有一种 → 显示该种 + 数量并隐藏提示；霸主种子不在此栏）；`AmmoInfo`/`GoldLabel`（右下）、`BossBar`（顶部居中 640 宽）、`CropInfo`（右上）、`Crosshair`、`Toast`、`HitFlash` 原位/原样（既有 `BossBar` 与 `CropInfo` 同显重叠属 D-023 既有布局、同显极少，本轮保持原位不改）；旧底部种子信息行已删除，基础/强化核心、蘑菇、肥料计数改由 Tab 物品栏查看。HUD 订阅 `RunState.seed_changed` / `tools_changed`，暂停面板（自动售货机）里购买也**立即刷新**（不只靠 `_process`）；所有 HUD `Control` `mouse_filter=IGNORE`（工具栏/种子栏不响应鼠标）。`SpeechBubble` 在其下层（layer 9 < 10），底部预留 `BOTTOM_RESERVED=184`（D-024，由 150 调大；Prompt 顶边距底 172，气泡底 ≤ 底-184，留约 12px），不遮 HUD。
- `ItemIcon3D`（D-024；`Scripts/ui/ItemIcon3D.gd`，`class_name ItemIcon3D`，`extends Control`，纯代码单文件无独立 `.tscn`，挂 HUD 内部）：透明 SubViewport（256×256、`own_world_3d` 独立世界）+ 正交 Camera3D（统一 3/4 视角：yaw 32°/仰角 22°）+ 灯光（WorldEnvironment 环境光 + 主光 + 补光）+ 运行时加载既有 GLB（`ResourceLoader.exists` 检查；缺失/失败回退 2D 占位子节点 `Fallback`）；同 item 幂等；静态姿势、不播动画；**一次性渲染**（`UPDATE_ONCE`，非 `UPDATE_ALWAYS`，不每帧重渲；4.8 中属性保持 1、不自动回写 0）；懒加载（HUD 首次拥有/有库存才创建）；上限 6 个视口（4 工具 + 2 种子缓存；`reset_run` 后工具图标移除、种子图标缓存隐藏但保留）；AABB（顶点投影包围）归一 + 统一 3/4 视角，各物品 `fill` 0.86–0.90、`symbol`（叉/壶/枪/步/萝/瓜）、`exposure`（草叉 1.05 / 喷壶 1.00 / 手枪 1.38 / 步枪 1.45 / 胡萝卜 1.00 / 南瓜 0.86），步枪 `yaw -75° / pitch +14°`；映射 pitchfork/watering_can/pistol/rifle/carrot/pumpkin → 既有 GLB；6 个 GLB 无 AnimationPlayer；复用素材、无新下载、CREDITS 不变；HUD 不操作 SubViewport 内部动画。HUD 的只读测试接口（仅测试/自动化，不参与玩法）：`get_tool_slot_state(slot)`（1..4：`owned`/`selected`/`has_icon`/`icon_item`/`icon_is_fallback`/`number`/`style` 等）、`get_seed_slot_state()`（`seed_id`/`count`/`empty`/`has_icon`/`icon_item`/`q_hint_visible`/`q_hint_text`/`style`/`cached_icon_ids`/`boss_shown`）、`get_controls_text()`。
- 守卫：`m5_tutorial_test`（D-023 重写：5 组数据/气泡/自动首显/「!」/组切换/阶段 4/解锁/清理/旧 API 回归；D-024 仅适配 HUD 相关断言；1060 断言）、**`m5_inventory_test`（第 14 个测试：物品栏/选择性交付/最低价值消耗/互斥/F 优先级/InputMap；D-023 适配，D-024 适配旧 HUD 断言；493 断言）**、**`m5_hud_test`（第 15 个测试，D-024：HUD 结构/布局、工具栏、种子栏、`ItemIcon3D`、暂停期间信号刷新、买种自动选中、旧文本清理；811 断言）** 与 `arch_layers_test`（GuideNPC 含 `BubbleAnchor`、`SpeechBubble` 非实体 UI 守卫；D-024 未改实体契约/断言数；断言数 = 129）。全量 15/15 PASS、3448 断言（分项见 [TECH_SPEC.md](TECH_SPEC.md) §8）。

## 6. 回归守卫

```powershell
# 结构契约守卫（Plot / Monster / Boss / Pest / Mushroom / GuideNPC + D-019 双作物视觉 + D-020 朝向 + D-023 BubbleAnchor/SpeechBubble；D-024 未改实体契约）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/arch_layers_test.tscn -Frames 300 -NoImport

# 玩法回归（15 个测试，见 TECH_SPEC §8）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m2_plot_test.tscn -Frames 900 -NoImport
```

`Tests/arch_layers_test`（D-021 后 89 断言；D-022 未改实体契约；**D-023 增 `BubbleAnchor` 与 `SpeechBubble` 非实体 UI 守卫，断言数 = 129**）守：逻辑根是 Node3D、四个结构子节点存在、Visual 无碰撞且脚本不同、
AimArea 在 layer 4、`get_visual_state()` 可调用、Plot 事件信号齐全；PlotVisual 有 `CarrotRoot`/`PumpkinRoot`、
`PumpkinRoot` 已加载/回退模型、`get_visual_state()` 含 `crop_id`/`mixed`；Monster 默认 `kind=carrot_monster` 且
STATS 含普通/强化萝卜怪、无瓜怪；**GuideNPC 继承 Interactable、在 interactables 组、提示含“按 E”与“按 F”、
有 secondary_interact/deliver、有 Marker（!，Label3D）与 `BubbleAnchor`、碰撞为 StaticBody3D layer 1、Visual 含模型且无碰撞**；
**`SpeechBubble` 为 CanvasLayer、纯 Label / 无按钮、`mouse_filter=IGNORE`、不属实体表、无旧对话组**；
D-020 朝向（手枪 yaw=+90、MonsterVisual Model yaw=+90、BossVisual model_yaw=180）；
Mushroom 继承 Interactable 且提示含“按 E”；D-023 术语清理（基础核心）。新增迁移实体只需追加对应检查。
`m5_tutorial_test` 进一步守 GuideNPC 的 E 气泡翻页、F 打开交付面板/无货 toast、自动首显（约 0.75s、不置 `guide_met`）、头顶「!」、组切换与组 0→1 自动显示、阶段 4 结算流程（击败不弹 / 回阿豆两次 E）、自动售货机解锁与清理（D-023 重写；镜头遮挡/背对不跳句与真实窗口行为列入真实窗口验收）；
`m5_inventory_test` 守 InventoryPanel 查看/交付、`deliver_selected`、最低价值消耗、面板互斥与 InputMap（D-023 适配，见 TECH_SPEC §8）。
`m5_hud_test` 守 HUD 结构/布局、工具快捷栏与状态色、单槽种子栏库存态/Q 提示/霸主种子不显示、`ItemIcon3D`（加载/回退/只渲染一次/懒加载/6 上限）、暂停期间 `seed_changed`/`tools_changed` 即时刷新、买种自动选中与旧文本/旧节点清理（D-024，见 TECH_SPEC §8）。
