# 环境美术插槽（ENVIRONMENT_SLOTS，M4 布局用）

> 目的：让**你（用户）在 M4 亲手设计/摆放环境美术**时，与玩法碰撞、逻辑对象彻底解耦：
> 碰撞和玩法实例留在 `Level01` 的 `Geometry` / `Props`，美术模型放进 `LevelArtRoot` 的命名插槽。
> 状态：插槽场景已建（2026-12-13）；环境套件（P0）待下载后接入。D-021 新增的 CrashedShip / GuideNPC 是 `Level01/Props` 下的玩法/展示对象（默认摆在出生点旁），M4 可由用户重摆；对话/交付均由阿豆负责（D-023 起 E 为 2D 气泡翻页；D-025 起 F 在阿豆旁直接交付当前选中物品，无 Tab、无旧物品栏/交付面板）。D-027 起 `Props/ShopTerminal` 运行时加载 VendingMachine.glb 作外观（仍在 Props，不属 LevelArtRoot 环境插槽；碰撞/位置不变）。

## 1. 插槽场景

`Scenes/World/LevelArtRoot.tscn`（纯视觉 Node3D，无碰撞/无脚本）：

```text
LevelArtRoot (Node3D)
├── Ground        ← 地面/地表美术（草地、泥土、石板）
├── Walls         ← 围墙/边界美术
├── Covers        ← 掩体美术（对应 Level01 Geometry/CoverA..G）
├── Platforms     ← 高台/台阶美术（对应 PlatformA/B、StepA/B）
├── Interactables ← 自动售货机/阿豆/地块的外观装饰（逻辑实例仍留在 Props；D-023 术语）
└── Decor         ← 纯装饰（植被、石头、货箱、灯）
```

## 2. 使用流程（M4 Art Pass）

1. 在 `Level01` 根下实例化 `LevelArtRoot.tscn`（或你设计的新关卡场景）；
2. 按 `Level01/Geometry` 的碰撞位置，把环境套件模型放进对应插槽（模型位置/旋转自由，**碰撞不动**）；
3. 需要换环境风格时只替换插槽内的模型/材质，不碰 `Geometry`（碰撞）与 `Props`（玩法实例）；
4. 改完通知 AI 做回归：`dev.ps1 check` + 全量 15 个测试（含 `arch_layers_test`、`m3_coplant_test`、`m5_tutorial_test`、`m5_inventory_test`、`m5_hud_test`）+ 截图对比 + 性能预算检查。
5. D-021 的 `Props/GuideNPC`（阿豆）与 `Props/CrashedShip`（瓜豆号）默认位于出生点旁；M4 重摆时可直接移动这两个节点的 transform（NPC 视觉仍自动面向出生点，必要时改 `face_target`；飞船碰撞在 `CrashedShip/Collision` 随节点移动）。D-023 的 `BubbleAnchor`（约 2.3m）是 GuideNPC 子节点，随节点移动；气泡投影自动跟随（无需单独摆位）。
6. D-023 的 `SpeechBubble` 是 Level01 根下的 CanvasLayer（UI，不参与美术布局/碰撞）；D-025 起旧的物品栏/交付面板已删除（无背包、无 Tab；HUD 为 5 格物品栏 + 左下 ItemInfo + 新操作行），M4 不需要摆任何 UI。`SpeechBubble` 不改变相机/鼠标/暂停；拍验收截图时注意阿豆需在镜头内（`-Yaw 58`）。

## 3. 硬性约束（保证玩法判定不变）

| 项 | 约束 |
|---|---|
| 碰撞 | 玩法碰撞全部留在 `Level01/Geometry`（layer 1）与地块 `AimArea`（layer 4）；**ArtRoot 内不得放碰撞体** |
| 高度语义 | 地面顶面 y=0；围墙 ≥1.5m（> 跳高 1.2m 防跳出）；boss 高台 1.5m、台阶 0.5m；掩体 0.5–1m |
| 尺寸 | 环境套件模型尺寸与原灰盒不一致时，**缩放视觉模型**适配，不缩放碰撞（保持交互距离/判定） |
| 性能 | 1080p 60FPS；单场景 draw call <800；每模型材质 ≤2、贴图 ≤1024²；粒子同时 <300 |
| 风格 | 必须符合 [ART_BIBLE.md](ART_BIBLE.md)（路线 B：Low-poly 低模平色，已冻结） |
| 许可 | 每件环境资产登记 [CREDITS.md](../Assets/Licenses/CREDITS.md)（CC0 / 明确 CC-BY） |

## 4. AI 的职责边界

- **不做**：替你决定关卡布局/美术构图（M4 由你亲手设计，D-009）；
- **做**：资产导入/验收/登记、Visual 插槽接线、碰撞与逻辑保持、回归测试、截图、性能预算检查、commit。

## 5. 当前状态 / 待办

- [x] 插槽场景 `LevelArtRoot.tscn` 建立（空插槽，等待美术）
- [ ] P0 环境套件下载（见 [ASSET_LIST.md](ASSET_LIST.md) §6；D-019 后用户暂缓，M4 布局前再下载）
- [ ] 环境套件接入：先用灰盒尺寸比对 → 填插槽 → 截图与 60FPS/预算检查
- [ ] M4：你亲手布局（含 GuideNPC / CrashedShip 重摆）→ AI 回归验证
- [x] 阿豆台词（D-023 4 阶段 5 组；组 0 第 3 句 / 组 1 第 2 句已按 D-025 更新）已定稿（`Scripts/systems/TutorialDialogue.gd`；用户可逐句改字，测试只锁组结构/触发/关键短语，改到关键短语/组名/触发时再同步测试）；NPC 动画待定
- [x] 基础操作界面展示（Q5）：已完成（D-024 底部基础操作行 + HUD 改版）；D-025 起 HUD 为 5 格物品栏 + 左下 ItemInfo + 新操作行（`WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`），Tab 已删除且无效果，无背包/交付面板；阿豆台词仍不含基础操作教学
- [x] 新素材（D-025/D-027）：`FirstAidKit.glb`（医疗包）与 `FertilizerBag.glb`（肥料）已接入 HUD 图标与 `ItemPickup` 地面模型，不属环境插槽；`Vending Machine.glb`（J-Toastie，CC-BY 3.0）已于 D-027 接入 `ShopTerminal` 世界外观并登记 CREDITS（仍属 Props，不占 LevelArtRoot 插槽）
