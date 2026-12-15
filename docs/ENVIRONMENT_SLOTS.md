# 环境美术插槽（ENVIRONMENT_SLOTS，已永久取消，D-028）

> **D-028（2026-12-15）用户拍板：以后都不加环境套件；同时取消 HDRI、不导入新美术素材。永久取消，不是暂缓。**
> **D-029（2026-12-15）M4 按缩减范围关闭（光照/雾/后处理跳过）；本永久取消结论不变。**
> **D-032（2026-12-15）仅用户新下载并明确要求的 Ladybug 接入害虫世界视觉（D-028 单项例外）；环境套件/HDRI/环境美术插槽仍永久取消，本文件结论不变。**
> 只用现有灰盒物块和已接入 Prop；`Scenes/World/LevelArtRoot.tscn` 保留为未使用历史文件，不实例化。本文件原有的 M4 环境美术插槽、使用流程、下载清单与待办全部作废，仅作历史存档。

## 1. 当前最终状态（D-028）

- **Level01 最终布局（用户亲手设计）**：删除 `Geometry/CoverA`–`CoverF`，只保留 `CoverG (-3,0.3,11)`；`Player (0,1.05,13)`、`Plot01 (-10,0,-3)`、`Plot02 (-6,0,-3)`、`Plot03 (-10,0,1)`、`Plot04 (-6,0,1)`、`BossPlot (4.8138185,0,0)`（场景 `plot_id="boss"`）、`CrashedShip (-5.8,0,13)`、`GuideNPC (-1.8,0,11.9)`、`ShopTerminal (-5.269635,0,10.200746)`；四墙、`PlatformA/B`、`StepA/B` 不变。
- **售货机朝向**：D-027 接入 VendingMachine.glb；D-028 固定 `MODEL_YAW_DEGREES=180`，背靠飞船、正面朝世界 -Z（与玩家初始朝向一致）；碰撞 `Body/Shape` 与位置不再由环境插槽控制。
- **环境美术**：不再下载/导入环境套件，不接 HDRI，不导入任何新美术素材；只用现有灰盒物块与已接入 Prop。`Assets/_inbox` 不再导入环境素材；`CREDITS` 在 D-028 当时无新增。**D-032 仅 Ladybug（害虫世界视觉）为单项例外并登记第 20 条；不属于环境套件/HDRI/环境插槽，本文件的无环境 Art Pass 结论不变。**
- **`Scenes/World/LevelArtRoot.tscn`**：保留为未使用历史文件，**不实例化**；其中的 Ground/Walls/Covers/Platforms/Interactables/Decor 插槽不再维护。

## 2. 历史插槽说明（仅存档，不再执行）

`Scenes/World/LevelArtRoot.tscn` 曾在 2026-12-13 建立为纯视觉 Node3D（无碰撞/无脚本），原计划供 M4 把环境美术模型放入命名插槽；其历史节点如下（不要求与实际文件保持维护）：

```text
LevelArtRoot (Node3D，历史未使用)
├── Ground / Walls / Covers / Platforms / Interactables / Decor
```

原约束（碰撞留在 `Level01/Geometry` 与地块 AimArea、ArtRoot 不带碰撞、环境模型不缩放碰撞、视觉插槽只读）仅保留为历史背景；D-028 后不再加入任何环境美术，因此没有新的插槽接线/下载/截图任务。

## 3. 已作废的 M4 计划（D-028 永久取消）

- ~~P0 环境套件下载（2026-12-13 暂缓，M4 布局前下载）~~ → **永久取消（D-028）**。
- ~~环境套件接入：灰盒尺寸比对 → 填插槽 → 截图与 60FPS/预算检查~~ → **永久取消（D-028）**。
- ~~HDRI / 天空 / 光照贴图（M4 光照用）~~ → **永久取消（D-028）**；保持现有光照/背景。
- 当前可用视觉资产仅限工程内现有灰盒物块与已接入 Prop（VendingMachine.glb 已在 D-027 接入）；不再新增。
- D-021/D-028 默认摆位已定稿：GuideNPC (-1.8,0,11.9)、CrashedShip (-5.8,0,13)、ShopTerminal (-5.269635,0,10.200746)；未来如要改动须用户新决策。
