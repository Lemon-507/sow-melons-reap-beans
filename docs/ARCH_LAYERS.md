# 三层拆分架构（ARCH_LAYERS，D-008 / BOOTSTRAP §4）

> 目的：把每个可交互 / 战斗实体拆成「**逻辑实例 / Visual 子场景 / 碰撞**」三层，让美术替换、用户亲手设计场景与玩法逻辑彻底解耦。
> 当前状态：**M2 脚手架已落地**；Plot 为参考实现，其余实体在 M2/M3 逐步迁移。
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
   模型局部正面因资产而异（D-019 四向 yaw 探针实测：Pistol 枪口 +X、CarrotCharacter 脸 +X、Pumpkin 脸 +Z），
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

示例（Plot）：逻辑发 `crop_progress_changed(state, progress)` → 控制器按信号元数分发给
`PlotVisual.on_crop_progress_changed(state, progress)` → 视觉层更新作物缩放/颜色；逻辑零改动。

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
| `Plot`（地块） | ✅ 已完成（M2） | 视觉=胡萝卜 4 阶段（`PlotVisual`，按逻辑信号缩放/换色）；AimArea 仍由逻辑层 `_ready` 创建 |
| `Monster`（豆怪/瓜怪） | ✅ 已完成（M2） | 视觉=Carrot Character + 程序化动作 + KillBurst 死亡粒子 + 击杀音效（`VisualController.event_sfx`）；D-019：`Model` 包装层 yaw +90°（脸在局部 +X）使豆怪面向玩家 |
| `BossPlot` | ⏳ 待迁移 | 种子球视觉仍在逻辑脚本内 |
| `Boss` | ✅ 已完成（M3：正式模型已接入） | `BossVisual` 运行时加载 `Pumpkin.glb`（霸主植物，自动归一 2.6m + 贴地 + 材质染色：阶段/暴露/受击）+ 信号驱动贴地预警/死亡粒子；占位胶囊保留为资产缺失回退；D-019：`model_yaw_degrees=180`（南瓜脸在局部 +Z）让表情对准玩家；逻辑零改动 |
| `Pest`（害虫） | ✅ 已完成（M3） | `Scenes/Props/Pest.tscn`：Area3D 逻辑根（layer 2）+ Visual 红球；Plot 改为实例化场景 |
| `CorePickup` | ⏳ 待迁移 | 简单发光球，可并入 M3 一批 |
| `Mushroom`（小蘑菇） | ✅ 已完成（M3 改版；D-018 E 键采集） | 轻量采集物：Area3D 逻辑根（layer 2，继承 `Interactable` → `interactables` 组）+ Visual；靠近 ≤2.0m 按 E 拾取（不再自动拾取）；`MushroomSpawner` 随机刷新时做障碍探测（layer 1 静态体）与间距约束，不刷入障碍 |
| `RecycleStation` / `ShopTerminal` | ⏳ 可后置 | 纯交互站，无动画需求；结构补齐即可 |
| 玩家 `ViewModel` | ✅ 已完成（D-015 武器链） | `Scripts/player/ViewModel.gd` 的 `TOOL_MODELS` 映射：pitchfork（草叉，初始近战）/ pistol（手枪）/ rifle（步枪）/ watering_can（喷壶）；纯视觉，挂相机下，不属实体三层结构；D-019：手枪 yaw +90°（枪口局部 +X → -Z） |

## 6. 回归守卫

```powershell
# 结构契约守卫（当前覆盖 Plot）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/arch_layers_test.tscn -Frames 120 -NoImport

# 玩法回归（10 个旧仓测试）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m2_plot_test.tscn -Frames 600 -NoImport
```

`Tests/arch_layers_test` 断言：逻辑根是 Node3D、四个结构子节点存在、Visual 无碰撞且脚本不同、
AimArea 在 layer 4、`get_visual_state()` 可调用、Plot 事件信号齐全。新增迁移实体只需追加进 `ENTITY_SCENES`。
