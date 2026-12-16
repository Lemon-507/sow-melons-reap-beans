# 三层拆分架构（ARCH_LAYERS，D-008 / BOOTSTRAP §4）

> 项目：Sow Melons, Reap Beans! — 逻辑 / Visual / 碰撞三层拆分架构契约与迁移状态。
> 更新：2026-12-16（D-036 后）。当前状态：M0/M1/M2 完成；M4 关闭（缩减范围，D-029）；M3/M5 按 D-034 收口，M6 打包/发布完成（D-029 游戏外壳/音频总线、D-030 Boss 招式中度重做、D-031 自动售货机文本/阿豆台词、D-032 成长硬暂停 + 害虫 Ladybug 视觉、D-033 商店文本/水肥成功文本/肥料一次性 +30/核心死亡位置已落地；D-036 发布 `v1.0.1-demo`）。实体覆盖 Plot / Monster / Boss / **Pest（D-032：PestVisual 加载 Ladybug.glb，AABB 0.30m 三轴居中；旧红球 fallback；Area3D/碰撞/HP/绕圈逻辑不变）** / Mushroom / **GuideNPC（D-021；D-023 气泡；D-025 F 金币交付；D-026 F 交付霸主核心直接结算；D-031 词句数据 5 组 16 句）** / **CorePickup（D-025 E 拾取；D-026 Gem/GemGreen 新模型 + 旧球回退）** / **Mushroom（D-025 E 拾取；D-026 Mushrooms.glb 新模型 + 程序化回退）** / **ItemPickup（D-025 新增；D-026 15 项全 GLB 视觉）** / **ShopTerminal（D-027 接入 Vending Machine 模型；D-028 位置 (-5.269635,0,10.200746)、yaw 180° 背靠飞船/正面 -Z；旧黄盒回退）** / **Boss（D-030：BossVisual 地刺红圈/Antler/孢子扇形/震地红区、新信号 spikes_telegraph/spikes_emerged）** / BossPlot；BossPlot 视觉仍待迁移。
> 关联：[DECISIONS.md](DECISIONS.md) D-008 / D-021 / D-023 / D-025 / D-026 / D-027 / D-028 / D-029 / D-030 / D-031 / D-032 / D-033 / D-034 / D-035 / D-036 · [TECH_SPEC.md](TECH_SPEC.md) §3 · [VS_PLAN.md](VS_PLAN.md) M2。

## 1. 实体场景契约（所有实体统一）

```text
<Entity>（逻辑根：Node3D / CharacterBody3D / Area3D）
├─ <逻辑脚本>            # 状态机 / 数值 / 信号；不直接操作 Visual 内部
├─ Visual/               # 纯视觉子节点或子场景（无碰撞、无逻辑）
├─ Collision*            # CollisionShape3D / StaticBody / AimArea（碰撞层；不阻挡的 Area 不算阻挡体）
├─ VFXAnchor / AudioAnchor（如需要）
└─ VisualController（如需要；把逻辑信号接到视觉/音频/粒子）
```

- 所有实体必须保持三层分离：逻辑根（`Scripts/world/*.gd`，`extends Interactable` 或节点）+ Visual（运行时加载模型或子场景，无碰撞、不参与判定）+ 碰撞（Layer 2 拾取 Area / Layer 4 瞄准 / Layer 1 阻挡；按实体语义分别配置）。
- `VisualController` 只读逻辑信号、驱动视觉；**不允许视觉/音频/动画反向推进逻辑或计时**（D-008）。
- 模型数据全部运行时加载：`ResourceLoader.exists` + `load` / `PackedScene.instantiate`，缺失/失败安全回退或隐藏，不产生 `SCRIPT ERROR`；干净 clone 无 `Assets` 时游戏与测试仍能启动。
- `.tscn` 只放逻辑根、碰撞、锚点与（可选）树；模型/材质/程序化网格由脚本在 `_ready` / `setup` 创建，避免二进制资产进场景（D-003）。
- 朝向：逻辑根 -Z 为正面；模型朝向差异必须在 ViewModel 配置 / Visual 包装层转到 -Z，不改模型文件（D-020；手枪 viewmodel yaw=+90 等由 `arch_layers_test` 守卫）。

## 2. 硬性规则

1. 逻辑层不做表现层的事（动画、粒子、音效、镜头）；表现层不反向推进逻辑状态（D-008）。
2. 模型加载失败、缺失、无网格、未知物品 → 安全回退（程序化旧外观/符号球/隐藏），不得 `push_error` 或产生 SCRIPT ERROR；`ItemPickup` 等不得因模型缺失丢失物品。
3. 碰撞/组/交互距离/三层结构不因美术替换改变：Mushroom 仍 Area3D + layer 2 + `mushrooms`/`interactables` + interaction_range 2.0；CorePickup 仍 Area3D + layer 2 + `cores`/`interactables` + range 2.0；ItemPickup 根 Node3D（无碰撞、不阻挡、`item_pickups`/`interactables`、range 2.0）。
4. 任何视觉替换不得改 Area3D 逻辑根、碰撞层、组、数值或交互规则；只改模型来源、归一/朝向/位置/回退。
5. 模型归一按**可见网格 AABB**（含各节点变换）最长边归一到目标尺寸并贴地/居中；不得直接使用原始单位（D-026 四件新素材原始 AABB 差异极大：Gem≈22 万、Jewel≈5.75m、Mushrooms≈0.64m、GemGreen≈0.0056m）。旧 D-025 的 AABB 极小素材（FirstAidKit≈0.008m、FertilizerBag≈0.002m）同理。
6. UI 不是实体：`SpeechBubble` / `ShopPanel` / `ResultPanel` / `HUD` 为 `CanvasLayer`，不参与实体三层契约/实体表/碰撞/布局（见 §5.1）；`ItemIcon3D` 为 HUD 内 `Control`；D-025 起旧 `InventoryPanel` 与旧对话面板已删除（历史标注）。
7. 纯视觉层（ViewModel / ItemIcon3D / ItemPickup 视觉 / 世界模型）只读逻辑状态，不写 `RunState`、不推进计时；D-026 ViewModel 仍只读 `RunState.get_selected_item_id()`，通过 `PlayerTool.tool_used` 接收后坐力事件。
8. D-026 新物品 `boss_core` 是逻辑物品（第 15 个 item_id），只通过 `RunState`/`GuideNPC`/`BossPlot` 逻辑处理；视觉只是模型/图标/手持，不参与结算判定。

## 3. VisualController 用法

- `VisualController` 挂实体 Visual 根；逻辑脚本在 `_ready` / 状态变化时 `emit` 信号，控制器把信号转给 `Visual`（AnimationPlayer / 粒子 / 音效 / 材质状态）。
- 逻辑层只读 `VisualController` 的公开接口用于同步（如 `BossVisual` 的 `model_yaw_degrees` / `GuideNPCVisual`），不得依赖其内部节点存在。
- 轻量实体（Mushroom、CorePickup、ItemPickup）不强制 VisualController；它们由脚本自建 `Visual` 并只做纯视觉旋转/缩放/回退，逻辑仍只在根脚本。
- VFX/音频锚点按需存在；`Visual` 必须无碰撞。`arch_layers_test._has_collision` 会检查 Visual 子树。

## 4. 迁移一个实体（步骤）

1. 逻辑脚本继承 `Interactable`（或节点）并先写清：组、碰撞层、交互距离、提示、交互/状态规则、信号；
2. 新建/确认场景：逻辑根 + Collision + Visual；不把模型塞进 `.tscn`（运行时加载 + 回退）；
3. 在 `Visual` 下实现模型加载/归一/朝向/回退/轻旋转；如需要再加 `VisualController`；
4. 在 `Tests/arch_layers_test.gd` 增加/更新结构、契约与静态守卫；
5. 跑 `check` + 全量 15 测试 + 真实窗口探针/截图；更新 ARCH_LAYERS / TECH_SPEC / HANDOFF 等文档；
6. 不改数值/组/碰撞/交互规则，除非用户明确授权。

## 5. 迁移状态（D-036 后）

> D-034 无架构/玩法改动；D-035 只决定源码许可（All rights reserved，根 `LICENSE`）并修复 `Plot._carrot_prompt()` 的成熟/异变预警显示价（读取最终收获价），三层架构与实体合同保持；D-036 将 D-035 作为 `v1.0.1-demo` 发布（打包/版本信息/README/Release Notes），不改架构与实体合同。

| 实体 | 状态 | 契约要点（D-036 现状） |
|---|---|---|
| `Plot`（地块） | ✅ 已完成（M2；D-019 双作物/混种；D-025 选中物品 + 左键种植、E 只收获；D-033 肥料 +30 与核心死亡位置） | 视觉 = `CarrotRoot`（Carrot.glb 4 阶段）+ `PumpkinRoot`（Quaternius Pumpkin.glb）；逻辑根 Node3D + AimArea(layer 4)；E 只收获成熟/预警胡萝卜、成熟南瓜；左键使用种子/喷壶/肥料；数值不变（D-033 肥料每株 1 次、最终收获售价 +30；普通地块 `浇水成功！`/`施肥成功！`）；`on_monster_killed()` 在 `_crop.reset_after_monster()` 前记录 `monster.global_position`，核心 xz=死亡 xz、向下射线层 1（忽略 Area、排除玩家/怪物/霸主）命中 y=地面+0.35，无地面回退 y=死亡 y+0.35；已施肥核心在 `RunState.core_value(base_price, care)` 后 +30；旧田地中心落点/旧核心公式不变 |
| `Monster`（萝卜怪 / 强化萝卜怪） | ✅ 已完成（M2；D-019 强化怪；D-020 朝向） | 视觉 = CarrotCharacter + 程序化动作 + KillBurst 粒子 + 击杀音效；VisualController 驱动；E 不直接交互（由战斗击杀）；D-025 掉核心改为 E 拾取；D-030：近战垂直容差 `MELEE_VERTICAL_TOLERANCE = 1.0`（高台/跳跃不被啃、仍追击） |
| `BossPlot` | ⏳ 待迁移（种子球视觉仍在逻辑脚本内；D-026 起击败掉核逻辑在逻辑脚本；D-033 接收 Boss 死亡位置） | 继承 Interactable，`plots`/`boss_plots` 组；D-025 选中物品 + 左键仪式（`plant_boss_seed`/`water_crop`/`fertilize_crop`/`feed_elite_core`），E 只提示；5s 破土 → Boss；**D-026 `on_boss_defeated(death_position: Vector3 = Vector3.INF)` 幂等生成恰好 1 个 `boss_core` ItemPickup（value=-1/ammo=-1、不 +30）+ 新 toast、不打开结算**；`_boss_core_spawned` 守卫；**D-033：优先用传入死亡位置，未传用有效 `_boss.global_position`，否则 BossPlot 自身；核心在死亡 xz 的地面 +0.35（空中死亡也落地；无地面回退死亡 y+0.35）；旧 `_find_boss_core_drop_position()`/`_ground_position_at()` 玩家侧代码已删除** |
| `Boss`（霸主南瓜） | ✅ 已完成（M3；D-019 正名；D-030 招式中度重做） | 逻辑 CharacterBody3D（`Boss.gd`，`boss` 组）：常量 `ATTACKS_P1=[charge,spikes]`、`ATTACKS_P2=[spikes,spores,quake]`、`TELEGRAPH_TIME/ACTIVE_TIME`、`PHASE_SHIFT_TIME=1.0`、`QUAKE_*`、`SPIKE_*`、`PHASE_TWO_TOAST`；状态 CHASE/TELEGRAPH/ACTIVE/EXPOSED/**SHIFT**；信号 phase_changed/exposed_changed/hurt/died/telegraph_requested/telegraph_cleared/**spikes_telegraph(points)/spikes_emerged(points)**（后两个由 VisualController.EVENT_SIGNALS 订阅）；`_floor_height_at(x,z)` 射线表面（mask 1、排除 Boss/玩家/monsters 组、无命中回退 0.0）；`_spike_damage` 仅水平 ≤1.2 且同表面（±0.25m）15 伤害；`_quake_damage` 仅玩家（is_on_floor 且脚下表面 ≥1.45 安全，否则 50，走 take_damage 不绕过无敌帧），跳起期间根节点 y 0→1.0s 升 4.0m/滞空至 2.5s/3.0s 回落；转阶段 SHIFT + 重置序列 + 召唤 2 只 `carrot_monster_elite`（HP 200，无 plot/无掉落）；HUD 字幕经 `show_boss_warning/clear_boss_warning`。BossVisual 运行时加载 CreativeTrio Pumpkin.glb（归一 2.6m、贴地、阶段/暴露/受击染色）+ 信号驱动预警/死亡粒子：charge 红线、spikes 按点表面红圈 1.3m（`on_spikes_telegraph`）、spikes 破土 Antler（`on_spikes_emerged`；`ANTLER_PATH`/`ANTLER_TARGET_HEIGHT=1.2`，ResourceLoader.exists+load+instantiate 缺失回退、冒出 0.12s/停留 0.35s/缩回 0.18s、总寿命 0.65s）、spores 5 条贴地扇形红条、quake `QuakeGroundWarning`（物理层 1 StaticBody3D+BoxShape3D 分类：地面+低矮表面红、高台顶面绿安全标记、高障碍不铺红）；无 slam/旧 y=0 spikes 分支；`died` → `BossPlot.on_boss_defeated(global_position)`（D-033 传死亡瞬间位置；`_die` 仍先清警告/发 died，再调用 plot，随后 queue_free） |
| **`Pest`（害虫；D-032 新视觉）** | ✅ 视觉已接入（逻辑/碰撞/绕圈不变） | 逻辑根 Area3D（layer 2、`CollisionShape3D` SphereShape3D radius 0.18、`pest` 由 setup 加入 `pests` 组；`take_damage`/`get_aim_plot`）；D-032 `Visual` 挂 `PestVisual.gd`（纯视觉 Node3D、无碰撞）：运行时安全加载 `Ladybug.glb`（`MODEL_PATH`、`TARGET_SIZE=0.30`），按可见 MeshInstance3D 合并 AABB 最长边归一到 0.30m、三轴居中到 Visual 原点（不贴地），正常模式 `Visual/Model` 存在且旧红球 `Visual/Body` 隐藏；模型缺失/失败回退旧红球（无残留 Model、0 SCRIPT ERROR、`get_visual_mode()`/`get_model_path()`/`is_visual_fallback()`），再次构建可恢复；HP 5 / `_radius=0.55` / `_height=0.35` / `_speed=0.8` / 受击 → `plot.on_pest_killed` 全部不变；不加动画/粒子/碰撞；不属 D-030 Boss。 |
| `CorePickup`（基础/强化核心） | ⏳ 轻量实体（未拆 Visual 子场景；D-025 Interactable + E 拾取；D-026 新模型；D-033 落点由 Plot 计算） | 根 Area3D（layer 2、`cores`/`interactables`、range 2.0）；`setup(value, kind)`；Visual 运行时加载 Gem.glb（基础，AABB≈0.32m）/GemGreen.glb（强化，≈0.416m，ELITE_SCALE=1.3），以模型原材质为主、不强制 material_override；模型缺失退回旧青/橙金发光球；E 拾取成功才入栏并置 guide 标记，满格保留、不自动吸附/自动消失；D-033 掉落的 xz/y 由 `Plot` 按死亡位置 + 地面 +0.35 计算（本身拾取逻辑不变） |
| `Mushroom`（小蘑菇） | ✅ 已完成（M3；D-018；D-025 E 拾取；D-026 新模型） | Area3D 逻辑根（layer 2、`mushrooms`/`interactables`、range 2.0）+ Visual；D-026 移除旧 Stem/Cap 节点，Visual 运行时加载 Mushrooms.glb（AABB≈0.42m、贴地、轻微旋转）；缺失才程序化蘑菇回退；E 拾取蘑菇（20 金），满格保留；MushroomSpawner 规则不变 |
| **`ItemPickup`（D-025 新增）** | ✅ 已完成（三层轻量实体；D-026 15 项全 GLB） | 仅根 Node3D（`ItemPickup`）+ 脚本；`extends Interactable`、`interactables`/`item_pickups` 组、range 2.0、无碰撞不阻挡；`setup(item)` 保存 item_id/name/value/ammo（boss_core 为 -1/-1）；E 拾取走 `RunState.add_item` 保留 value/ammo，满格保留；Q 丢弃 15 类均生成；`VISUAL_CONFIGS` 15 项全部 GLB（蘑菇/基础/强化/霸主核心用 D-026 新模型；size 0.28–0.85），AABB 归一落地、轻微旋转；模型缺失/未知回退符号球，不报错 |
| `RecycleStation` | 🗑️ 已移除（D-021；历史标注） | 场景/脚本与 Level01 实例已删除；交付由 GuideNPC 接管；旧结算 API 不再作为现行入口 |
| `GuideNPC`（阿豆） | ✅ 已完成（D-021；D-023 气泡；D-025 F 金币交付；D-026 霸主核心结算） | 逻辑根 Node3D（`GuideNPC.gd`，extends Interactable，`interactables`/`guide_npc` 组、interaction_range 2.8）+ Visual（Astronaut 归一约 1.85m，默认 Idle）+ Collision(layer 1) + Marker(`!`) + BubbleAnchor(2.3m)；E 气泡翻页/自动首显/`guide_met`；D-026：交付前 E 只显示/轮播组 4 最后一句（绝不结算；仅 `boss_result_shown=true` 才重开结算）；`secondary_interact` 先判断 boss_core → 先确认 ResultPanel 存在（缺失只 toast 不消耗）→ 移除核心（不折金币/不触发 `mushroom_delivered`）→ 标组 4 已读 → 收气泡 → `ResultPanel.open()`；金币可交付物仍走 `deliver_selected_item()` |
| `ShopTerminal` | ✅ 已完成（D-027 模型外观；D-028 位置/朝向更新；逻辑/碰撞保持） | 逻辑根 Node3D（`ShopTerminal.gd`，extends Interactable，`interactables` 组、interaction_range 2.5）+ `Visual` 运行时加载 VendingMachine.glb（2 网格/5 surfaces/2383 tris/4 材质/1 贴图/0 动画；AABB 高度归一 2.0m、底部 y=0、水平居中；D-028 位置 (-5.269635,0,10.200746)、`MODEL_YAW_DEGREES=180`（背靠飞船、正面朝世界 -Z；实测 AABB 1.353×0.677m）；`Visual/Model` 枢轴）+ `Body` StaticBody3D + `Shape` BoxShape3D（0.8×2.0×0.4，中心 y=1；与原场景一致）。旧 `Mesh`/`BoxMesh` 移除；模型缺失/失败回退旧黄色 `FallbackBox`（无碰撞、不报错）；E 仍打开 ShopPanel 9 项；D-023 种子解锁/ShopPanel 灰显、D-025 9 项、D-026 不出售 boss_core 均不变；运行时 `get_visual_mode()`/`get_model_path()`/`is_visual_fallback()` 只读查询 |
| `CrashedShip`（坠毁飞船） | ✅ 已完成（D-021） | `CrashedShipVisual` 运行时加载 Spaceship.glb（归一约 4.6m、半埋/倾斜）；碰撞在 CrashedShip 根下单独提供 |
| 玩家 `ViewModel` | ✅ 已完成（D-015 武器链；D-020 朝向；D-025 按选中 item_id 切换；D-026 15 项全手持） | `Scripts/player/ViewModel.gd` 的 `TOOL_MODELS` 覆盖 15 个 item_id；4 工具/武器原配置不变（手枪 yaw=+90 守卫）；11 个非工具物品 `normalize` 目标 AABB 最长边 0.10–0.19 + yaw/pitch/roll + `center`/`target_center`、`recoil=false`；选中切换、空槽/未知/缺失隐藏、同时最多 1 个模型；纯视觉只读 |
| `Boss` 之外的 `BossVisual` 等 | ✅/⏳ | 见上；`Visual` 不参与逻辑 |

### 5.1 UI 元素（非实体；D-021/D-023/D-024/D-025/D-026/D-029 游戏外壳；D-030 HUD BossWarning；D-031 文本/数据字段）

`SpeechBubble`（D-023 阿豆 2D 气泡）、`ShopPanel`、`ResultPanel`、`HUD`、**`MainMenu`/`PauseMenu`（D-029）** 均为 `CanvasLayer`（`HUD`/`SpeechBubble` 不暂停；`ShopPanel`/`ResultPanel` 打开时暂停且 `PROCESS_MODE_ALWAYS`，`ShopPanel` layer 20、`ResultPanel` layer 30、`HUD` layer 10、`SpeechBubble` layer 9；MainMenu/PauseMenu layer 40、PauseMenu ALWAYS 并初始隐藏、MainMenu 为项目主场景），不参与实体三层契约、实体表、实体组与碰撞。

- `SpeechBubble`（D-023；layer 9 < HUD 10，组 `speech_bubble`，默认隐藏）：纯展示 UI，只含三个 Label（名字标「阿豆」/ 正文 / 提示 `按 E 继续 ▸` 或 `按 E 结算 ▸`），无按钮、全部 `mouse_filter=IGNORE`；`BOTTOM_RESERVED=184`；不暂停、不改鼠标。D-026：组 4 在交付并打开过结算前只显示「继续」，已结算后显示「结算」。
- `GuideNPC` 与气泡联动：气泡对玩家“有效可见” = 逻辑 active 且阿豆在镜头内（`is_bubble_on_screen()`；headless/无相机视为在镜头内）；此时 HUD 提示为 `按 E 继续 · 按 F 交付选中物品` 或（组 4 且 `boss_result_shown=true`）`按 E 结算 · 按 F 交付选中物品`；交付前组 4 为「继续」。首次自动显示约 0.75s、不置 `guide_met`；自动首显被 headless（check/测试）与 `--shot` 默认抑制、`--tutorial` 强制。**D-031：`TutorialDialogue` 仍为纯只读数据（5 组 16 句、4/5/3/3/1；`GROUP_NAMES` 不变），不参与逻辑状态。**
- `ShopPanel`（layer 20，组 `shop_panel`）：自动售货机面板；打开暂停 + 鼠标可见，ESC/关闭按钮退出；解锁商品（南瓜种子←基础核心；霸主种子←强化核心）灰显/禁用 + 条件提示；9 项、无 ScrollContainer、无 boss_core；购买后 HUD 经 `inventory_changed` 在暂停中即时刷新。**D-031：`_item_text` 读取 `RunState.SHOP_ITEMS` 的可选 `price_text`（非空优先）否则 `%d 金`，格式 `%s    %s    —  %s`，锁定追加 `    · lock_hint`；仅 `rifle` 有 `price_text`，实际价格/购买/布局/场景不变。**
- `ResultPanel`（layer 30，组 `result_panel`）：通关 `open()` 置 `RunState.boss_result_shown=true`、暂停、鼠标可见、`run_active=false`（由 `GuideNPC` 的 F 交付霸主核心成功分支调用；`DevTools --result` 直开仍可用）；失败 `open_failure()` 不置 `boss_result_shown` 且不可 ESC 关闭；ESC 关闭通关面板后可重复 E 重开；R 重开接线先 `get_viewport().set_input_as_handled()` 再 `_restart_run()`。
- `HUD`（layer 10；逻辑画布 1152×648，1280×720/1920×1080 等比缩放）：左上 `HPBar`+`HPText`、`TimerLabel`、`Debug`（F3）；底部 `ItemBar` 5 槽（326..826 × 520..612，92×92、间隔 10）、`Controls`（618..640，逐字操作行）；左下 `ItemInfo`（16..316 × 510..604）；保留 `Prompt`/`AmmoInfo`/`GoldLabel`/`BossBar`/`CropInfo`/`Crosshair`/`Toast`/`HitFlash` 原位；全部 HUD Control `mouse_filter=IGNORE`；只订阅 `inventory_changed`/`health_changed`；只读接口 `get_item_slot_state`（13 键）/`get_item_info_text`/`get_controls_text`；boss_core 的 ItemInfo 第二行 `带回阿豆（F）结算`；D-026 新击败 toast 单行宽高实测落入 Toast 标签；不新增操作行/按键。**D-030：`Root/BossWarning`（96..1056 × 224..278、26px、outline 6、默认隐藏、IGNORE、居中）屏幕中间字幕，`show_boss_warning(text, duration=3.0)` 以 delta 计时显示满 duration 秒、`clear_boss_warning()` 立即隐藏；`show_toast` 不覆盖；不暂停/不改鼠标/不拦截输入。**
- **`MainMenu`（D-029）**：CanvasLayer layer 40、`main_menu` 组、mouse visible；Root/Title + 5 按钮（开始游戏/设置/操作说明/制作名单/退出游戏）+ 3 个共享子面板（默认隐藏、Root 最后）。开始游戏调用 `RunState.reset_run()` → `paused=false` → Level01；子面板不暂停/不改鼠标；ESC 只在子面板打开时关闭并标记 handled。`--shot` 默认旁路由 DevTools.should_skip_menu() + 本场景为 current_scene 双重守卫；自动换场景延后到场景树安全时机。
- **`PauseMenu`（D-029）**：Level01 根实例 `PauseMenu`（CanvasLayer layer 40、`pause_menu` 组、`PROCESS_MODE_ALWAYS`、初始隐藏）；Root/Title/Hint + 6 按钮 + 3 个共享子面板。open 在可见/树暂停/有可见 shop_panel 或 result_panel 时拒绝；close 取消暂停/捕获鼠标；ESC 优先级、子面板在暂停树中继承 ALWAYS 可交互；返回主菜单重置单局并切回 MainMenu。PlayerController 不再处理 ESC 鼠标切换。
- **共享面板（D-029）**：`SettingsPanel` / `ControlsPanel` / `CreditsPanel` 根为全屏 Control、默认隐藏、`mouse_filter=STOP`，由 MainMenu/PauseMenu 实例复用；不自行暂停/改鼠标/处理 ESC（父菜单统一处理）。SettingsPanel 只调用 GameSettings（三路滑条、全屏、恢复默认）；ControlsPanel 12 行操作说明；CreditsPanel 持有 CREDITS.md 的 **20 条**必须展示署名（D-032 起第 19 条 Antler、第 20 条 Ladybug；D-030 起 19 条；D-029 当时 18 条；逐字、可滚动）。节点名被 arch_layers_test 锁定。
- **GameSettings / 音频（D-029，非实体、非 UI 层）**：`GameSettings` 自动加载持有三路音量（Master/Music/SFX）与全屏偏好，`user://settings.cfg` 只是配置不是存档；`default_bus_layout.tres` 的 Master/Music/SFX 总线（无效果器），Sfx 6 个池全部 `bus="SFX"`、Music 留空；音量写入 AudioServer（0 用下限），headless 全屏只记录偏好；D-029 无新美术/音频素材。
- `ItemIcon3D`（D-024 引入；D-025 扩到 14 配置；**D-026 扩到 15 配置且全部为模型路径**；`class_name ItemIcon3D`，`extends Control`，纯代码单文件无独立 `.tscn`，挂 HUD 槽位内）：透明 SubViewport 256×256 + 正交 3/4 相机 + 灯光；`UPDATE_ONCE` 一次性渲染（非 `UPDATE_ALWAYS`）；懒加载、空槽释放、同槽换物复用、最多 5 组件/5 SubViewport；4 武器与 carrot/pumpkin 原配置不变，种子/肥料/医疗包原配置保留；D-026 四项 `mushroom`（Mushrooms.glb，yaw 18/fill .88/symbol 菇）、`base_core`（Gem.glb，fill .84/核）、`elite_core`（GemGreen.glb，fill .86/强）、`boss_core`（Jewel.glb，fill .86/霸核）；缺失 override/未知才显示 2D Fallback（符号保留，未知 `?`）；HUD/ItemIcon3D 不属实体层、不读逻辑状态以外的东西。
- 守卫：`arch_layers_test`（当前 **993** 断言；D-026 扩：ViewModel 15 配置/实际 15 项切换/空槽未知隐藏/纯视觉、Mushroom/CorePickup/ItemPickup 新模型契约、BossPlot 掉核与新 toast、GuideNPC boss_core 分支顺序与 `boss_result_shown` 闸门、ItemIcon3D 15 配置与 HUD boss_core 图标接线；**D-027 扩：ShopTerminal 逻辑/Visual/碰撞、模型路径/常量、AABB 高度≈2.0m/贴地/居中、网格/材质、缺失模型→FallbackBox/无碰撞/重建、interact 仍开 shop_panel**；**D-028 扩：MODEL_YAW_DEGREES=180 与模型内容实际 rotation.y≈180°、AABB 1.353×0.677m**；**D-029 扩：MainMenu/PauseMenu 类型/layer/组/ALWAYS/逐字文本、共享面板结构/mouse_filter、CREDITS.md 逐条、GameSettings API/默认/clamp/保存/清理、Master/Music/SFX 总线与 Sfx 池全部 SFX、PlayerController 去 ESC 临时分支、DevTools/dev.ps1 新参数**；**D-030 扩：Boss 招式表/SHIFT/地刺表面/震地/二阶段强化萝卜怪/BossVisual 地刺红圈/Antler 加载与缺失回退/孢子扇形/震地红区/无 slam 源码契约、HUD `Root/BossWarning` 节点+方法+计时+全部 Control IGNORE、Monster 垂直容差、Spore 7.5、DevTools BOSS_TELEGRAPH_VALUES、Credits 含 Antler 署名 + README/ASSET_LIST 登记**；**D-031 文本/字段由 `m3_combat`/`m3_economy`/`m3_coplant`/`m5_inventory`/`m5_tutorial_test` 守卫**；**D-032 扩：CropGrowth 成长门槛/标签/is_growth_paused/旧惩罚字段与 ×1.5 兜底清除、Pest 契约（Area3D/单球碰撞 0.18/layer 2/HP/半径/速度/受击回调）、PestVisual（Ladybug 路径/正常模型/AABB 0.30m 三轴居中/缺失→旧红球→重建恢复/安全加载链/无碰撞）、Credits 19→20（第 19 Antler、第 20 Ladybug）、CREDITS/README/ASSET_LIST/ARCH_LAYERS 登记**；**D-033 扩：RunState 草叉/手枪描述与肥料提示逐字、阿豆组 1 第 3 句、fertilize_max=1、无旧 FERTILIZE_BONUS/CAP、care 仅水+无虫、get_harvest_price/harvest_early 加算顺序、Plot 成功文本/死亡位置落点/射线层与排除、Boss 传参、BossPlot 死亡位置解析/旧方法删除/boss_core -1、行为值 45/75、82/112、136/408、166/438**）、`m5_tutorial_test`（阶段 4 全流程）、`m5_inventory_test`（15 项/boss_core/缺面板）、`m5_hud_test`（15 配置/5 视口/新 toast 单行）、`m4_*`（掉核/新 toast/不自动结算）。

## 6. 回归守卫

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/arch_layers_test.tscn -Frames 120 -NoImport
```

- 结构契约守卫（`arch_layers_test`）：Plot / Monster / Boss / BossPlot / Pest / Mushroom / GuideNPC / CorePickup / ItemPickup / **ShopTerminal** + D-019 双作物视觉 + D-020 朝向 + D-023 BubbleAnchor/SpeechBubble + D-025 F 直接交付与 ItemPickup 契约 + D-026 新模型/ViewModel 15 项/HUD 15 配置/GuideNPC boss_core 分支 + D-027 Vending Machine 模型/回退契约 + D-028 最终布局/售货机 180° 朝向契约 + **D-029 MainMenu/PauseMenu/共享面板/GameSettings/音频总线契约** + **D-030 Boss 招式/视觉新信号/Antler/HUD BossWarning/许可契约** + **D-032 成长硬暂停/PestVisual Ladybug 模型与旧红球回退/Credits 20 许可契约** + **D-033 商店文本/水肥成功文本/肥料一次性 +30/核心死亡位置落点契约**。
- 玩法回归（15 个测试，见 TECH_SPEC §8）：`m5_tutorial_test`（气泡/自动首显/组 4 全流程/DevTools/术语扫描）、`m5_inventory_test`（5 格/15 item_id/自动售货机/拾取/使用/丢弃/F/缺面板）、`m5_hud_test`（HUD/ItemIcon3D 15 配置/暂停刷新/AmmoInfo）、`m4_*`（仪式/Boss 招式重做/结算）、`m3_*`（经济/战斗/套种/循环）、`m2_*`/`m1_*`（数值/移动）。
- 模型加载/回退守卫：`arch_layers_test` 验证 Mushroom 无旧 Stem/Cap 节点、Mushrooms.glb 模型路径与 visual_mode、CorePickup Gem/GemGreen 路径与 ELITE_SCALE=1.3、ItemPickup VISUAL_CONFIGS 15 项全路径/符号/尺寸比/未知回退、HUD boss_core 图标模型路径、**ShopTerminal VendingMachine.glb 路径/常量/AABB 归一/网格/材质/缺失回退**；**D-030 Antler：BossVisual `ANTLER_PATH` 常量 / ResourceLoader.exists+load+PackedScene / 缺失路径不生成 Antler / AABB 归一 1.2m、表面锚定、初始埋地、0.22s 冒出、1.1s 内释放（真实窗口探针）**；**D-032 Ladybug：PestVisual `MODEL_PATH` 常量 / ResourceLoader.exists+load+PackedScene / 正常模式 `Visual/Model` + 旧 `Visual/Body` 隐藏 / AABB 0.30m 三轴居中 / 缺失路径回退旧红球并清掉 Model / 重建恢复 / Pest 逻辑 0.55/0.35/0.8/HP 5 与受击回调不变（真实窗口探针）**；`m5_hud_test` 验证四个新模型在缺失 override 时回退到 菇/核/强/霸核；headless/无 Assets 时启动安全。
- **D-033 真实窗口验收（`Tests/_tmp/d033_probe`，不入 git）**：1280×720 / 1920×1080 各 **156 checks / 0 failed**；真实窗口加载真实 Level01/HUD/Plot01–04/BossPlot/ShopPanel/GuideNPC/SpeechBubble/CreditsPanel + 真实键鼠；覆盖 S01/S06 新描述/9 项布局/锁定/购买/步枪规则、`浇水成功！`/`水量已够（1/1）`、`施肥成功！`/`肥 1/1`/`施肥已达上限（1/1）` 不消耗、成熟南瓜 `品质 80，价值 112 金`、直接收获 45/75/82/112、普通怪死亡位置核心 166、混种核心 438、Boss 仪式文案不变、Boss 空中死亡霸主核心落在死亡 xz 地面 0.35（value/ammo=-1、真实 E 拾取、旧玩家侧落点不再使用）、二阶段召唤精英无掉落、阿豆新句、HUD 肥料提示逐字（300×94 自动换行 3 行不截断）、Credits 20 条、HUD 布局/节点数不变；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **D-032 真实窗口验收（`Tests/_tmp/d032_growth_probe`，不入 git；D-033 后回归）**：1280×720 / 1920×1080 各 **118 checks / 0 failed**（探针已更新成功文本/肥 1/1）；日志仅证书白名单噪声、0 SCRIPT ERROR；perf：1280×720 avg_fps 301.8 / Engine fps 105 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 302.9 / Engine fps 138 / draw_calls 115 / primitives 6250；5 张 `m5_d032_*` 截图（D-033 起历史）见 TECH_SPEC §10。
- **D-031 真实窗口验收（`Tests/_tmp/d031_text_probe`，不入 git；D-033 后回归）**：1280×720 / 1920×1080 各 **134 checks / 0 failed**（探针已更新草叉/手枪新描述、草叉按钮逐字与组 1 第 3 句；真实窗口加载真实 Level01/HUD/ShopPanel/GuideNPC/SpeechBubble + 真实 E/F 与真实鼠标；9 项新描述/步枪价格展示文本可见且不截断；锁定/购买/ESC/关闭按钮；步枪 300 金与 1 个基础核心消耗、金币不足原文；阿豆 5 组 16 句真实 E/F 翻页、循环、触发、组名/提示）；日志仅证书噪声、0 SCRIPT ERROR。
- **D-030 真实窗口验收（`Tests/_tmp/d030_boss_probe`，不入 git；历史/回归）**：1280×720 / 1920×1080 各 242 checks / 0 failed（D-030 当时 239；D-032 后 240；D-033 后 242 = 新增霸主核心死亡位置预期；真实窗口 + 真实 Level01/Player/BossPlot/GuideNPC/PauseMenu + 真实 E/F/ESC；一阶段 charge→spikes、地刺表面红圈/Antler/跳跃不免疫/高台、二阶段 SHIFT/强化萝卜怪/新 toast/循环/1.8s 破绽、震地 3.0s 红区（红 4/绿 2）+ 字幕 3.0s + 跳起 4m/可伤害/落地恢复/各场景伤害 + 不伤精英/不绕过无敌帧、孢子 5 发 7.5 m/s、怪物近战垂直容差、击败→掉核→E→交付前 E→F 结算→ESC 后 E 重看/重开、D-029/D-032 冒烟；perf 在预算内、活动粒子 0）；日志仅证书噪声、0 SCRIPT ERROR。
- D-029 真实窗口验收（历史标注；`Tests/_tmp/d029_menu_probe`，不入 git）：1280×720 / 1920×1080 各 89 checks / 0 failed（真实键鼠 MainMenu→开始→Level01、ESC 暂停/继续、设置/说明/名单、音频设置、R 重开、返回主菜单、性能/5 图标 UPDATE_ONCE）；日志仅证书噪声、0 SCRIPT ERROR。
- D-028 真实窗口验收（`Tests/_tmp/d028_layout_probe`，不入 git，历史标注；布局基线）：1280×720 / 1920×1080 各 146 checks / 0 failed；覆盖最终布局坐标/Cover 缺失/ShopTerminal 180° 朝向与 AABB/碰撞、新位置真实 E 开 9 项面板/ESC、开局蘑菇、阿豆组 0、Boss 全程、旧功能；日志仅证书噪声、0 SCRIPT ERROR。D-027 探针（历史）各 29 checks / 0 failed；D-026 探针（历史）各 121 checks / 0 failed。
- 文档清理（D-036）：`m5_tutorial_test` 逐行扫描 9 份现行文档与生产脚本，旧称仅允许出现在含 `D-025`/`D-026`/`D-027`/`D-028`/`D-029`/`D-030`/`D-031`/`D-032`/`D-033`/`D-034`/`D-035`/`D-036`/`历史标注`/`历史说明`/`旧称对照` 的行；生产脚本/场景的 D-033 旧文案/旧肥料/旧落点扫描项已加入；D-001~D-032 DECISIONS 原文（D-033 为追加条目）、旧审计、旧截图不改。
- 当前基线（D-036）：`check` PASS（0 project errors、1 条证书噪声）；15/15 测试 PASS、断言 10011、0 FAIL（分项见 TECH_SPEC §8：m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993；D-032 的 9881、D-031 的 9537、D-030 的 9499、D-029 的 8993、D-028 的 8699、D-027 的 8692、D-026 的 8654 仅历史；D-035 新增 2 条布置 + 4 条提示价断言，m2_plot 303→309、总分 10005→10011；D-036 仅发布打包/文档，测试断言数不变）。
