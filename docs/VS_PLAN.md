# 垂直切片计划（VS_PLAN）

> 项目：Sow Melons, Reap Beans! — 作品集 / 求职展示用垂直切片（Godot 4.8）
> 更新：2026-12-16（D-033 后） · 依据：旧仓 `D:\GameDev\sow-melons\docs\VSLICE_BOOTSTRAP.md`（只读）
> 相关：[TECH_SPEC.md](TECH_SPEC.md)（技术规格）· [DECISIONS.md](DECISIONS.md)（决策编号）

## 1. 定位与范围

**一句话**：在 Godot 4.8 上把旧仓 v0.5.0 的 1 关核心循环忠实移植进新工程，只替换美术、补简单 UI 与音效，
做成可玩、可录屏、可展示的垂直切片。

- **是**：作品集 / 求职展示；完整可玩闭环 + 成套美术 + 简单 UI + 音效 + 工程与许可文档。
- **不是**：完整游戏、商业发行、第 2 关、剧情、存档、联机、局外成长、新武器 / 新作物。

**红线（不随里程碑改变）**：
1. **玩法零改动**：金币 / 价格 / 生长 / 品质 / 血量 / 伤害 / 评级等所有数值与判定不得改；
   表现层（动画 / 音频）不得反过来推进逻辑状态。（D-025 的库存/键位/交付重构与 D-026 的霸主核心通关流程为用户明确授权的玩法改版，其余数值不变。）
2. **范围零扩张**：不加关卡 / 剧情 / 存档 / 联机 / 新内容；任何扩范围先问用户。
3. **素材只收 CC0 或明确 CC-BY**：禁止 NC / ND / 来源不明；逐文件登记 `Assets/Licenses/CREDITS.md`。
4. **不联网下载素材**（用户浏览器下载到 `Assets/_inbox/`）；不打开 GUI 编辑器；旧仓只读。

## 2. 里程碑总览

| 里程碑 | 目标 | 时间盒 | 状态 |
|---|---|---|---|
| M0 基建 | 工程骨架、固定引擎、`dev.ps1` / `build_exe.ps1`、git 基线 | 0.5–1 天 | ✅ 完成 |
| M1 玩法移植 | 逻辑 / 资源 / 测试 / 灰盒关卡按 v0.5.0 移植 | 1–2 天 | ✅ 完成（commit `4790c96`） |
| M2 美术管线 Spike | 四件套验证管线（1 枪 viewmodel + 胡萝卜 4 阶段 + 1 萝卜怪 + 1 VFX + 1 音效）+ 逻辑/视觉/碰撞三层拆分（D-008） | 2–4 天 | ✅ 完成（2026-12-13）：四件套 4/4 + 音效接入、试玩反馈已修；**风格已冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 工具 / 作物 / 怪物 / 霸主南瓜 / 已接入 Prop / UI 成套资产 + 登记；**含 D-015 / D-019 玩法改版、D-021 阿豆、D-022 物品栏/交付、D-023 气泡/解锁、D-024 HUD、D-025 5 格物品栏、D-026 四件新素材 + 霸主核心 + 全物品手持、D-027 自动售货机外观、D-028 最终布局；D-029 环境套件/HDRI 永久取消、M4 缩减关闭；D-032 Ladybug 为单项例外；D-033 商店文本/肥料/核心落点（无新素材）** | 1–2 周 | 🚧 进行中：D-015～D-033 已落地；D-033 后当前 15/15 PASS、10005 断言、arch_layers 993；D-031 文本 + D-032 成长硬暂停与害虫 Ladybug 视觉（AABB 0.30m、旧红球 fallback、Credits 20）+ D-033 商店草叉/手枪描述/水肥成功文本/肥料一次性 +30/核心死亡位置已落地；D-027 自动售货机 + D-028 最终布局/朝向 180°/plot_id 保留；环境套件/HDRI/其它新美术导入永久取消；D-029 无新素材；普通南瓜、Astronaut、Spaceship、FirstAidKit、FertilizerBag、Mushrooms/Gem/GemGreen/Jewel、Vending Machine、Antler、Ladybug 已接入 |
| M4 场景 Art Pass | 用户亲手用现有灰盒物块定稿 Level01 最终布局；光照/雾/后处理与美术 Art Pass 按 D-029 缩减范围关闭 | 3–5 天 | ✅ **按缩减范围关闭（D-029）**：D-028 布局定稿保留（删 CoverA–F、只留 CoverG、BossPlot (4.8138185,0,0)、ShopTerminal (-5.269635,0,10.200746) 背靠飞船/正面 -Z、补 plot_id="boss"）；**光照/雾/后处理跳过（不做）**；环境套件/HDRI/新美术导入永久取消、只用现有灰盒物块与已接入 Prop；无环境 Art Pass |
| M5 体验打磨 | 游戏外壳（MainMenu/PauseMenu/设置/操作说明/制作名单/音频总线）+ 动画 / VFX / 音频素材接入、武器手感、菜单 / Credits | 3–5 天 | 🚧 渐进中：D-021 阿豆、D-023 2D 气泡/解锁、D-025 5 格物品栏与 F 直接交付、D-026 霸主核心直接结算与 15 项第一人称手持、D-027 自动售货机外观、D-028 最终布局、**D-029 游戏外壳/音频总线/M4 缩减关闭**、**D-030 Boss 招式中度重做（地刺/震地/强化萝卜怪/孢子提速/Antler/HUD 字幕）**、**D-031 自动售货机 9 项新描述/步枪价格展示文本 + 阿豆 5 组 16 句（4/5/3/3/1）**、**D-032 成长硬暂停 + Ladybug 害虫视觉 + Credits 20**、**D-033 商店文本修正 + 水肥成功文本 + 肥料一次性 +30 + 核心死亡位置**已完成；正式音乐/音效素材未接入（Music 留空）、NPC 动画待定、自动保留按钮以后再加；其余打磨、M6 包装未开始 |
| M6 作品集包装 | 构建 zip、README、GIF / 截图、Release | 2–3 天 | ⏳ 未开始 |

## 3. M0 基建（已完成）

- commit `ba2b198`：目录骨架按 BOOTSTRAP §2 创建；`project.godot`（4.8 / Forward+ / Jolt / D3D12 / 输入映射）；
  固定 Godot 4.8.stable 便携版到 `tools/engine/`（本机复制，不入 git）；`.gitignore` / `.gitattributes` / `.editorconfig`。
- 工具链：`tools/dev.ps1`（check / run / shot / import / clean、4.8 白名单、版本校验、APPDATA 重定向）；
  `tools/build_exe.ps1`（图标 → 导入 → 导出 → 冒烟实拍 → 打 zip）。
- 验收：`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check` → `RESULT: PASS (0 project errors)`；
  git 基线干净。
- 后续：M1 已验收并提交（`4790c96`），见 §4。

## 4. M1 玩法移植（已完成）

**目标**：把旧仓 v0.5.0（tag `v0.5.0`）的逻辑、灰盒几何、资源、测试搬入新工程并重建灰盒关卡；
视觉重建（美术 / 动画 / VFX）不在本阶段。

**策略（D-004）**：**忠实移植**旧逻辑与灰盒几何，Plot / Boss 等程序化几何暂留；本阶段**不做**逻辑 / 视觉解耦，
不引入 `VisualController`。解耦与视觉桥放到 M2 美术管线 Spike 的四件套验证时再做。
理由：灰盒阶段删除程序化几何会破坏可玩性与 10 个测试的回归基准。

**完成内容（commit `4790c96`）**：`Scripts/` 全部 GDScript（PascalCase 重命名）、`Scenes/Player|Props|UI|World` 灰盒场景、
`Resources/Crops/{bean,melon}.tres`（M1 时；D-015 删 melon、D-019 将 bean 改名 `carrot.tres` 并新增 `pumpkin.tres`）、`Tests/` 10 个测试 + `boss_test_player.gd`、`Assets/Audio/SFX/` 3 个占位 wav；
autoload `DevTools` / `RunState` / `Sfx` 已注册；灰盒关卡 `Level01.tscn` 按旧仓坐标重建。引擎实测
`4.8.stable.steam.6b1d9928d`（`tools/engine` 便携版）；未改任何玩法数值 / 判定，仅做文件名的 PascalCase、
引用路径与 wav 路径适配。

**验收结果（已达成）**：
1. `tools/dev.ps1 check`：import exit=0 + 主场景 60 帧 exit=0，工程错误 0 条，`RESULT: PASS (0 project errors)`；
   唯一噪声为白名单内 `Failed to read the root certificate store`。
2. 10/10 headless 测试 PASS，共 **178 条断言 OK、0 FAIL**（命令见 [TECH_SPEC.md](TECH_SPEC.md) §8）。
3. 保真度审计：57/57 个移植文件做"反向路径还原"后与旧仓 v0.5.0 对应文件逐字节一致；
   `CropGrowth.gd` / `CropData.gd` / `RunState.gd` 的 SHA256 与旧仓完全相同（满足"原样 / 一行不改"）。
4. 灰盒可视验收：窗口渲染成功，截图已提交 `docs/images/m1_overview.png`（俯视：4 普通地 + boss 地 +
   掩体 / 高台 / 交付点 / 自动售货机；**为 M1 当时灰盒状态，D-021 起交付由阿豆接管，D-025 起由阿豆旁 F 直接交付选中物品**）、`m1_spawn_view.png`（出生第一视角）、`m1_interact_plot.png`（交互提示）。
5. 完整玩法闭环由 `m3_loop`（端到端经济）、`m4_ritual` / `m4_boss`（仪式 + 两阶段 BOSS）、
   `m5_run_flow`（reset / 失败结算）覆盖。
6. 待用户实机手感试玩：`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run`（数值 / 判定未改，风险低）。

**测试结果（M1 历史）**：

| 测试场景 | 断言数 | 结果 |
|---|---|---|
| `m1_movement_test` | 4 | PASS |
| `m2_growth_test` | 36 | PASS |
| `m2_plot_test` | 17 | PASS |
| `m3_combat_test` | 15 | PASS |
| `m3_economy_test` | 26 | PASS |
| `m3_loop_test` | 20 | PASS |
| `m4_ritual_test` | 19 | PASS |
| `m4_boss_test` | 9 | PASS |
| `m4_result_test` | 12 | PASS |
| `m5_run_flow_test` | 20 | PASS |
| **合计** | **178** | **10/10 PASS，0 FAIL** |

**当前状态（2026-12-16，D-033 后）**：M2 已完成并冻结风格；M3/M5 进行中——D-015 玩法改版、D-017 武器调参、D-018 蘑菇、D-019 南瓜/套种/强化核心、D-020 朝向修正、D-021 阿豆、D-023 气泡/解锁、D-024 HUD 优化、D-025 5 格物品栏、D-026 四件新素材+霸主核心通关+全物品手持、D-027 自动售货机外观、D-028 最终布局、**D-029 游戏外壳 + M4 缩减关闭**、**D-030 Boss 招式中度重做（Antler 地刺、HUD 字幕、Credits 19）**、**D-031 自动售货机 9 项新描述/步枪价格展示文本 + 阿豆台词 5 组 16 句**、**D-032 作物成长硬暂停（缺水/害虫未清 → 暂停；删除 ×1.5）+ 害虫 Ladybug 视觉（PestVisual/AABB 0.30m/旧红球 fallback）+ Credits 20（第 19 Antler、第 20 Ladybug；D-028 单项例外）**、**D-033 商店草叉/手枪描述 + 普通地块水肥成功文本 + 肥料一次性 +30（care 仍 80）+ 核心死亡位置落点**均已完成并回归全绿（**15/15 PASS、断言 10005**；分项见 [TECH_SPEC.md](TECH_SPEC.md) §8；D-033 探针 156×2、D-032 回归 118×2、D-030 回归 242×2、D-031 回归 134×2）；下一步：用户试玩 D-033、用户自行处理 GitHub 推送 → 正式音频素材/M5 后续/M6。

## 5. M1 移植映射表（与 BOOTSTRAP §3.1 对应）

| 旧仓（`Scripts/` 等，只读参考） | 新工程 | 说明 |
|---|---|---|
| `Scripts/world/crop_data.gd` | `Scripts/systems/CropData.gd` | 原样 |
| `Scripts/world/crop_growth.gd` | `Scripts/systems/CropGrowth.gd` | 原样，一行不改（纯 RefCounted 状态机） |
| `Scripts/autoload/dev_tools.gd` | `Scripts/autoload/DevTools.gd` | 保留截图 / 自动验收协议；D-025 适配新物品栏参数 |
| `Scripts/autoload/run_state.gd` | `Scripts/autoload/RunState.gd` | 原样；数值常量保留；D-025 改为 5 格物品栏模型（旧字段/API 已删） |
| `Scripts/autoload/sfx.gd` | `Scripts/autoload/Sfx.gd` | 保持旧实现；wav 路径改 `Assets/Audio/SFX/`（D-007） |
| `Scripts/player/interaction_component.gd` | `Scripts/player/InteractionComponent.gd` | 原样；D-025 只负责 E 最近可交互对象（旧次级交互入口已删） |
| `Scripts/player/player_controller.gd` | `Scripts/player/PlayerController.gd` | 原样（手感参数不动）；D-025 移动/冲刺/跳跃不变 |
| `Scripts/player/player_tool.gd` | `Scripts/player/PlayerTool.gd` | 逻辑原样；D-025 改为「选中物品 + 左键 / Q 丢弃 / F 交付」入口 |
| `Scripts/world/{interactable,plot,boss_plot,monster,boss,pest,spore_projectile,core_pickup,recycle_station,shop_terminal}.gd` | `Scripts/world/{Interactable,Plot,BossPlot,Monster,Boss,Pest,SporeProjectile,CorePickup,ShopTerminal,GuideNPC,ItemPickup}.gd`（D-021 删除 RecycleStation，由 GuideNPC 接管；D-025 新增 ItemPickup） | M1 时逻辑原样；D-015/D-019/D-021/D-025 有改版；程序化几何暂留 |
| `Scripts/ui/{hud,shop_panel,result_panel}.gd` | `Scripts/ui/{HUD,ShopPanel,ResultPanel,SpeechBubble,ItemIcon3D}.gd`（D-025 删除旧 InventoryPanel） | 字段名保留，节点路径适配；HUD 布局按 D-025 改版（5 格物品栏 / 左下 ItemInfo / 操作行） |
| `Scenes/World/level_01.tscn` | `Scenes/World/Level01.tscn` | 灰盒关卡重建（坐标照抄）；D-025 仅移除旧物品栏实例 |
| `Scenes/Player/player_fp.tscn` | `Scenes/Player/Player.tscn` | 旧结构（胶囊 + 头 + 相机） |
| `Scenes/Props/*.tscn` | `Scenes/Props/<PascalCase>.tscn` | 灰盒 primitive |
| `Scenes/UI/*.tscn` | `Scenes/UI/<PascalCase>.tscn` | 灰盒 UI |
| `Resources/Crops/{bean,melon}.tres` | 现为 `carrot.tres` + `pumpkin.tres` | M1 原样移植；D-015 删 melon；D-019 改名 bean→carrot 并新增南瓜（数值见 D-019） |
| `Tests/*.gd` `*.tscn`（10 个）+ `boss_test_player.gd` | `Tests/`（现 15 个测试） | 文件名保持旧小写，仅改 preload 路径（D-005）；新增 `arch_layers_test`、`m3_coplant_test`、`m5_tutorial_test`、`m5_inventory_test`、`m5_hud_test`；D-025 全部重写/适配为物品栏新规则 |

D-021～D-025 新增（非旧仓映射）：`Scripts/world/GuideNPC.gd`、`Scenes/Props/GuideNPC.tscn` 与 `CrashedShip`、`Scripts/ui/SpeechBubble.gd`、`Scenes/UI/SpeechBubble.tscn`、`Scripts/ui/ItemIcon3D.gd`（D-024 3D 微缩图标，无独立 `.tscn`）、`Scripts/systems/TutorialDialogue.gd`（D-023 5 组数据）、`Scripts/world/ItemPickup.gd` + `Scenes/Props/ItemPickup.tscn`（D-025 新实体）、`Assets/Models/Items/{Medkit/FirstAidKit.glb,Fertilizer/FertilizerBag.glb}`（D-025 新素材）、`Tests/{m3_coplant_test,m5_tutorial_test,m5_inventory_test,m5_hud_test,arch_layers_test}`；D-025 删除了旧 InventoryPanel（`Scripts/ui/InventoryPanel.gd`、`Scenes/UI/InventoryPanel.tscn` 及 Level01 实例），旧对话面板相关文件已删除（D-023）。

## 6. M2–M6 验收要点

- **M2（已完成 2026-12-13）**：四件套跑通 GLB 导入规范 / 动画命名 / 材质与贴图预算 / 许可登记；按 D-008 完成
  「逻辑实例 / Visual 子场景 / 碰撞」三层拆分与 `VisualController` 信号桥（脚手架已落地：
  `Scripts/view/VisualController.gd` + `PlotVisual` + `Tests/arch_layers_test`，契约见
  [`docs/ARCH_LAYERS.md`](ARCH_LAYERS.md)）；产出 `docs/ART_BIBLE.md`、
  `docs/ART_PIPELINE.md` 与灰盒 vs 美术对比截图；本阶段结束前**冻结风格**。
  下载清单、到货状态与候选来源见 [`docs/ASSET_LIST.md`](ASSET_LIST.md)（用户浏览器下载 → `Assets/_inbox/<pack名>/` + `SOURCE.txt`）。
- **M3**：玩家 4 工具 viewmodel、胡萝卜 / 南瓜双作物 + 套种混种体、萝卜怪 / 强化萝卜怪、害虫、霸主南瓜、地块 / 道具、UI 美术；逐类截图 + 60 FPS 预算内。**D-019 已落地**；**D-021 已落地**；**D-023 已落地**（气泡 4 阶段 5 组、种子解锁；旧通关流程由 D-026 更新，历史标注）；**D-025 已落地**；**D-026 已落地**；**D-027 已落地**；**D-028 已落地**（最终 Level01 布局/售货机 180°/永久取消环境套件）；**D-029 已落地**（游戏外壳/音频总线/无新素材、M4 缩减关闭）；**D-030 已落地**（Boss 招式中度重做：地刺/震地/强化萝卜怪/孢子提速/Antler/HUD 字幕）；**D-031 已落地**（自动售货机 9 项新描述/步枪价格展示文本 + 阿豆 5 组 16 句；仅文本变化）；**D-032 已落地**（成长硬暂停 + 害虫 Ladybug 视觉 AABB 0.30m/旧红球 fallback + Credits 20；D-028 单项例外）；**D-033 已落地**（草叉/手枪新描述、普通地块水肥成功文本、肥料一次性 +30、核心死亡位置落点；无新素材）；测试 15/15、断言 10005；普通南瓜（Quaternius）、Astronaut、Spaceship、FirstAidKit、FertilizerBag、Mushrooms/Gem/GemGreen/Jewel、Vending Machine、Antler、Ladybug 已接入。
- **M4**：用户已亲手用现有灰盒物块定稿最终布局（D-028）；删 CoverA–F、只留 CoverG、BossPlot (4.8138185,0,0)、ShopTerminal (-5.269635,0,10.200746) 且背靠飞船/正面 -Z、补回 plot_id="boss"；**按缩减范围关闭（D-029）：光照/雾/后处理跳过（不是完成）**；环境套件/HDRI/新美术素材导入永久取消，只保留现有灰盒物块与已接入 Prop；D-021 的 GuideNPC/CrashedShip 最终摆位 (-1.8,0,11.9)/(-5.8,0,13)；不再有环境 Art Pass。
- **M5**：动画 / VFX / 音频全接入、武器手感（克制）、菜单 / 暂停 / 设置 / 操作说明 / Credits；**D-029 游戏外壳（MainMenu/PauseMenu/设置/操作说明/制作名单/音频总线）已落地**；**D-030 Boss 招式中度重做已落地**（一阶段 冲撞↔地刺；二阶段 固定循环 地刺→孢子弹幕→震地 + 转阶段 SHIFT 1.0s/强化萝卜怪 ×2；震地 3.0s 仅两座高台安全 + HUD 屏幕中间字幕；地刺表面判定/跳跃不免疫/可上高台 + Antler 视觉；孢子 7.5 m/s + 0.8s 扇形前摇；Monster 近战垂直容差 1.0m）；**D-031 自动售货机 9 项描述/步枪价格展示文本与阿豆台词 5 组 16 句（4/5/3/3/1）已落地**；**D-032 成长硬暂停（缺水/害虫未清 → 停住）+ Ladybug 害虫视觉 + Credits 20 已落地**；**D-033 商店草叉/手枪描述 + 普通地块水肥成功文本 + 肥料一次性 +30 + 核心死亡位置落点已落地**；D-021 阿豆 / D-023 气泡 / D-024 HUD / D-025 5 格物品栏与 F 交付 / D-026 霸主核心与全物品手持 / D-027 自动售货机外观 / D-028 最终布局与朝向已落地（台词按 D-031 最新定稿；正式音乐/音效素材未接入、Music 留空；NPC 动画待定；自动保留按钮以后再加；基础操作行已随 D-024 完成并在 D-025 更新文案，Q5 关闭）；试玩三问 + 60 FPS + 0 错误。HUD 目标线不做。
- **M6**：`SowMelons-win64-v1.0.0-demo.zip` 干净机器解压即玩；README / CREDITS 完整；
  30–60 秒 GIF + 4–6 张截图；GitHub Release（或 itch.io）。

### 6.1 D-023 验收摘要（2026-12-14；历史标注，D-025 已取代其中旧交付入口/旧物品栏/旧 HUD 口径）

- 【历史标注｜D-025 已取代】摘要：① 阿豆对话从暂停式对话面板改为 2D 头顶投影气泡（4 阶段 5 组台词，E 翻页/组内循环/不暂停/不切鼠标/首次自动显示/「!」）；② 自动售货机南瓜种子（←基础核心）与霸主种子（←强化核心）解锁制，锁定商品灰显禁用 + 条件提示；③ 击败霸主南瓜后不立即结算，回阿豆按 E 看最后一句、再按 E 打开通关结算（ESC 后可重复）；④ 术语统一为基础核心 / 自动售货机 / 喷壶，新设定（飞船坠毁→搜集能源→科研计划→基础核心/南瓜/套种/强化核心→霸主种子不在计划内→击败霸主南瓜→能源够了回家）取代旧设定；⑤ 旧对话面板/旧菜单/旧开场/旧术语清理，`SpeechBubble` 加入 Level01；D-023 当时 F 为唯一交付入口（打开旧交付面板；D-025 已改为直接交付）。
- 【历史标注｜D-025 已取代】验收命令（当时）：`dev.ps1 check` PASS；全量 14 个测试；真实窗口 `dev.ps1 run`（约 0.75s 自动显示；出生视角阿豆在画面左侧外，转向阿豆看到气泡；背对 E 不跳句）；截图命令（拍气泡统一 `-Yaw 58`：组 0 `-Tutorial -Yaw 58`、组 1–4 `-GuideGroup N -Interact -Yaw 58`、组 4 结算 `-GuideGroup 4 -InteractCount 2 -Yaw 58` 或 `-Result`；自动售货机 `-PlayerPos "2,1.05,14" -Interact`，解锁加 `-GuideGroup 2`/`3`）。
- 【历史标注｜D-025 已取代】测试与断言（当时）：14/14 PASS、2637 断言、0 FAIL（`m5_tutorial_test` 重写 = 1058、`m5_inventory_test` = 495、`arch_layers_test` = 129；分项 m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1058、m5_inventory=495、arch_layers=129；Lead 当时最终全量）。
- 【历史标注｜D-025 已取代】真实窗口验收（当时）：visual-qa 自动窗口探针 **166 checks / 0 failed**（真实 InputEventKey E/F/Tab/Enter/ESC/R + 真实鼠标点击自动售货机购买；日志仅证书白名单噪声、0 SCRIPT ERROR；R 修复后复测；用户实机试玩待办）。
- 【历史标注｜D-025 已取代】截图（当时 9 张，已落盘 `docs/images/`）：`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`、`m3_d023_result.png`、`m3_d023_shop_locked.png`、`m3_d023_shop_pumpkin_unlocked.png`、`m3_d023_shop_boss_unlocked.png`；旧 D-021/D-022 截图 `m3_d021_*` / `m3_d022_*` 保留为历史。
- 【历史标注｜D-025 已取代】已完成收尾（当时）：D-023 提交已记录（`d69523f` 逻辑/UI/测试/文档同步、`49707bf` 气泡视觉/截图）；9 张截图已落盘 `docs/images/` 且文件名与文档一致。**待办**：用户试玩验收；基础操作行已由 D-024 补上（Q5 关闭）。

### 6.2 D-024 验收摘要（2026-12-14；历史标注，D-025 已取代旧 HUD 布局/旧物品栏/旧操作行）

- 【历史标注｜D-025 已取代】摘要：① HUD 改版（画布 1152×648 逻辑像素）：HP 左上（用时正上方；宽由 260 收窄为 232（x=16..248）以在 1152 宽下与 640 宽居中的 `BossBar`（x=256 起）留 8px 间隙；样式/高度/受击逻辑不变）→ 用时 → Debug（F3）；底部居中 4 格工具快捷栏（草叉/喷壶/手枪/步枪，3D 微缩图标，选中橙金、空槽永不选中、不响应鼠标）；工具栏正下方基础操作行（旧逐字文案含 `1-4 切换工具`、`Q 切换种子`、`F 施肥/交付`、`Tab 物品栏`，D-025 已替换）；`Prompt` 移到工具栏上方（顶 -172 / 底 -142，避开 `AmmoInfo`）；右侧中部单槽种子栏（84×84 贴右 16、垂直略偏上；当前选中种子的 3D 模型 + `×N`，Q 切换提示仅两种种子都有库存时显示；空槽/单种/两种三态；空槽 `Count` 隐藏且文本空）；旧底部种子信息行删除；`AmmoInfo`/`GoldLabel`/`BossBar`/`CropInfo`/`Crosshair`/`Toast`/`HitFlash` 原位/原样；② 新增 `Scripts/ui/ItemIcon3D.gd`（无独立 `.tscn`；透明 SubViewport 256×256 + 正交 3/4 相机 + 灯光；一次性渲染 `UPDATE_ONCE` + 懒加载 + 6 SubViewport 上限 + `Fallback` 回退 + AABB 归一；复用既有 GLB，无新素材）；③ `RunState` 新增 `tools_changed()`、买任意种子 emit `seed_changed`、买胡萝卜/南瓜种子自动选中（霸主种子不参与），HUD 订阅后暂停面板购买即时刷新；④ `SpeechBubble` 底部预留 `BOTTOM_RESERVED` 150→184；⑤ DevTools/dev.ps1 新增旧工具/种子参数与 `shot -Resolution`；旧 HUD 文本清理。
- 【历史标注｜D-025 已取代】验收命令（当时）：`dev.ps1 check` PASS（0 project errors、1 条证书噪声）；全量 15 个测试；截图 6 张 `m3_d024_hud_*`。
- 【历史标注｜D-025 已取代】测试与断言（当时）：15/15 PASS、3448 断言、0 FAIL（分项：m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1060、m5_inventory=493、arch_layers=129、m5_hud_test=811；总 2637→3448；Lead 当时最终全量）。
- 【历史标注｜D-025 已取代】真实窗口验收（当时）：D-024 探针 `Tests/_tmp/d024_window_probe` + 真实窗口 1280×720：**75 checks / 0 failed**（真实按键 2/3 未拥有 toast 不切 / 1、真实 E 打开自动售货机、真实鼠标点击购买手枪/步枪/胡萝卜×2/南瓜、暂停期间 HUD 刷新、真实 ESC 关闭、真实 Q 三次切换、真实 1–4 与 AmmoInfo、布局不重叠、6 个图标视口且非 `UPDATE_ALWAYS`；日志仅证书噪声、0 SCRIPT ERROR）；icon-dev 组件探针 headless 275 / 真实窗口 394 checks 全过；BossBar 实拍探针 `overlap=false`；用户实机试玩待办。
- 【历史标注｜D-025 已取代】截图（当时 6 张，已落盘 `docs/images/`）：`m3_d024_hud_initial.png`、`m3_d024_hud_tools.png`、`m3_d024_hud_seeds.png`、`m3_d024_hud_seed_carrot.png`、`m3_d024_hud_1280.png`、`m3_d024_hud_bossbar.png`；1920×1080 与 1280×720 实拍自查；旧截图不重拍。
- 【历史标注｜D-025 已取代】已完成收尾（当时）：D-024 提交已记录——`f5c5351`（feat(m3): D-024 HUD 布局重排与 3D 物品图标 —— 代码+测试/工具）、`adf7b05`（docs(m3): D-024 HUD 验收截图 —— 6 张图）；6 张截图已落盘 `docs/images/` 且文件名与文档一致。

### 6.3 D-025 验收摘要（2026-12-15，历史标注；D-026 已取代其中 14 个 item_id / 3 项 Fallback / ViewModel 仅工具 / 旧阶段 4 流程）

- **D-025 摘要**：① 无背包：5 格实体物品栏 = 玩家全部家当，每格 1 件、不堆叠；初始 0 金、5 格全空、无草叉/喷壶；自动售货机新增草叉/喷壶各 20 金；**Tab 已删除、无任何效果；旧 InventoryPanel 与交付面板全部删除**。② 14 个 item_id：`pitchfork` 草叉、`watering_can` 喷壶、`pistol` 手枪、`rifle` 步枪、`carrot_seed` 胡萝卜种子、`pumpkin_seed` 南瓜种子、`boss_seed` 霸主种子、`carrot` 胡萝卜、`pumpkin` 南瓜、`mushroom` 蘑菇、`base_core` 基础核心、`elite_core` 强化核心、`fertilizer` 肥料、`medkit` 医疗包；槽位字典 `{item_id,name,value,ammo}`。③ 键位：`WASD` 移动、`Shift` 冲刺、`Space` 跳跃、`E` 交互/拾取、`左键` 使用当前选中物品、`1-5` 选格（空槽也可选）、`Q` 丢弃当前选中、`F` 在阿豆旁直接交付当前选中可交付物、`ESC` 关面板/鼠标、`R` 重开、`F3` Debug；`Tab` 无功能。④ 商店 9 项固定顺序：草叉 20 / 喷壶 20 / 胡萝卜种子 20 / 南瓜种子 30（基础核心解锁）/ 霸主种子 250（强化核心解锁）/ 手枪 150 / 步枪 300 / 肥料 10 / 医疗包 30；可重复购买；步枪需栏内 1 个基础核心并消耗价值最低者（原 5 格满也可买）；非步枪满 5 格拒绝且不扣钱；买到的物品直接进第一个空槽并自动选中。⑤ 左键（选中物品）：草叉近战 / 喷壶 2.0m 最近地块浇水 / 手枪点按 / 步枪长按（弹药存槽位、新购满弹）/ 胡萝卜种子·南瓜种子 2.5m 最近地块种植或套种 / 霸主种子 2.5m 最近霸主地种下 / 强化核心 2.5m 最近霸主地投喂（只消耗选中那枚）/ 肥料 2.0m 最近地块施肥（成功消耗选中 1 个）/ 医疗包 +50HP（满血拒绝，成功消耗）/ 基础核心·蘑菇·胡萝卜·南瓜仅提示用途不消耗。⑥ E：阿豆对话、自动售货机、成熟收获、地面拾取（蘑菇/核心/`ItemPickup`）；E 不再种植/套种/投喂；普通地块 E 只在成熟/预警胡萝卜、成熟南瓜时收获，其余只提示；霸主地 E 永远不推进。⑦ 作物物品化：E 收获成功 → 物品入栏（胡萝卜 45；南瓜 = 60×品质倍率），不再直接加金币；满 5 格拒绝且作物保持；混种不可收获；交付阿豆只是按 value 换金币。⑧ F：只按与阿豆距离 ≤ 2.8m 判定，不要求阿豆是最近可交互对象、不经过 `InteractionComponent`；直接交付当前选中；不暂停/不改鼠标/不开面板；不在范围无动作无提示；旧 `GuideNPC.deliver()` 入口已删。⑨ 组 0→1 自动显示改由 `RunState.mushroom_delivered()` 信号触发（成功交付蘑菇时 emit）；`GuideNPC` 监听；远离/被挡只亮「!」；已在组 1 再次卖蘑菇不重复；只卖核心/作物不触发。⑩ HUD：删除旧 `ToolBar`/`SeedBar`/旧 API；5 格 `Root/ItemBar/ItemSlot1..5`（每格 92×92、间隔 10、底 -36、居中；x=326..826、y=520..612）；`Number` 常驻 1–5；`SeedBadge`「种」仅 3 种子；`Icon`（`ItemIcon3D` 懒创建，每槽最多 1 个、最多 5 个/5 个 SubViewport，空槽释放，同槽换物复用，一次性 `UPDATE_ONCE`）；`Root/ItemInfo` 左下 16..316 × 510..604；`Root/Controls` 逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`（13px、单行、y=618..640、实测文本宽 576<1120）；保留 HPBar/HPText/TimerLabel/Debug/Prompt/AmmoInfo/GoldLabel/BossBar/CropInfo/Crosshair/Toast/HitFlash 原位/原样；HUD layer 10、`SpeechBubble` layer 9、`BOTTOM_RESERVED=184`；全部 HUD Control `mouse_filter=IGNORE`；只读接口 `get_item_slot_state(slot)`（13 键；`seed_badge_text` 固定「种」，可见看 `seed_badge_visible`）、`get_item_info_text()`、`get_controls_text()`；HUD 只订阅 `inventory_changed` + `health_changed`，暂停中购买即时刷新。⑪ `ItemIcon3D`：`ITEM_CONFIGS` 14 项；4 武器与 carrot/pumpkin 原配置不变；`carrot_seed`=Crops/Carrot/Carrot.glb、`pumpkin_seed`=Crops/Pumpkin/Pumpkin.glb、`boss_seed`=Boss/Pumpkin/Pumpkin.glb（fill 0.68/0.68/0.70 < 收获物 0.88）；`fertilizer`=Items/Fertilizer/FertilizerBag.glb（fill 0.80、yaw 20）、`medkit`=Items/Medkit/FirstAidKit.glb（fill 0.80、yaw 20）；`mushroom`/`base_core`/`elite_core` 空路径 Fallback 符号 菇/核/强；11 个非空模型路径（9 个唯一 GLB + 2 复用）；未知 item `?`。⑫ `ItemPickup` 新实体：根 Node3D、Interactable、无碰撞、`item_pickups`/`interactables` 组、`interaction_range=2.0`、E 拾取保留 value/ammo、满格保留；`CorePickup` 改 `extends Interactable`、E 拾取、删除自动吸附/自动入包；`Mushroom` E 拾取、满格保留；`MushroomSpawner` 不改；`InteractionComponent` 只负责 E 最近可交互对象（旧次级交互入口已删）；`ViewModel` 按选中 item_id 切换；`Level01.tscn` 仅移除旧物品栏实例与 ext_resource。⑬ 新素材：`Assets/Models/Items/Medkit/FirstAidKit.glb`（Quaternius，CC0，754 tris、3 材质、无贴图/动画，原始 AABB≈0.0079m）与 `Assets/Models/Items/Fertilizer/FertilizerBag.glb`（Quaternius，CC0，280 tris、2 材质、无贴图/动画，原始 AABB≈0.002m）；由 AABB 归一；已登记 CREDITS。`Vending Machine` 已下载未使用，留 `_inbox`，不入 CREDITS。⑭ DevTools/dev.ps1：新增 `--grant-items`、`--select-slot`、`--drop-item`、`--deliver-item`（`-GrantItems`/`-SelectSlot`/`-DropItem`/`-DeliverItem`）；`--grant-tools`/`--give-seeds`/`--grant-seeds`/`--seed`/`--tool`/`--cores`/`--elite-cores`/`--boss-seed`/`--ritual` 全部走物品栏新流程；`--fertilize`/`-Fertilize` 删除；`--use-tool` = 使用选中物品；帧触发 10/12/14/16/18/20；仅带 `--shot` 生效、无 `--shot` 零副作用；旧 API 全删（`core_values`、`seed_stock`、`TOOL_SLOTS`、`seed_changed`、`tools_changed`、`select_tool`、`consume_seed`、`get_tool_slot_state`/`get_seed_slot_state` 等）。
- **验收命令**：`dev.ps1 check` PASS（0 project errors、1 条证书噪声）；15 个测试（文件不变、全部重写/适配）：`dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport`。
- **测试与断言**：15/15 PASS、断言总数 7991、0 FAIL（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=102、m4_boss=41、m4_result=66、m5_run_flow=121、m5_tutorial=1633、m5_inventory=1837、m5_hud=2326、arch_layers=202）；旧 3448 断言作废，仅作历史（D-025 已取代）。
- **D-025 真实窗口验收**：探针 `Tests/_tmp/d025_window_probe`（不入 git）：**114 checks / 0 failed**（1280×720 两次 + 1920×1080 一次均 PASS）；perf：FPS ~200+（探针所在窗口）、draw calls 114–117、primitives 4430；5 个模型图标时 5 个 SubViewport 全部 `UPDATE_ONCE`、无 `UPDATE_ALWAYS`；真实按键/鼠标覆盖：1-5 含空槽、Tab 无效、F 交付蘑菇 + 组 1 气泡、商店真实点击（满格拒绝/步枪扣最低价值核心/原满格可买/重复买步枪/暂停即时刷新/5 模型图标/AmmoInfo）、F 远处无动作、F 地块旁不施肥、Q 丢枪→ItemPickup→E 拾回保留弹药、真实 E 拾取核心 135/蘑菇 20、满格 E 拒绝保留实体、左键种子/浇水/施肥/医疗包、真实 E 收获胡萝卜入栏、左键霸主仪式四步 + E 不推进 + 基础核心拒绝 + 选中强化核心投喂 + 破土 3000HP；日志仅证书白名单噪声、0 SCRIPT ERROR；用户实机试玩待办。
- **截图**（9 张，已落盘 `docs/images/`；旧截图不重拍）：
  - `m3_d025_hud_initial.png`：`shot -Name m3_d025_hud_initial -Resolution "1920x1080" -ShotFrames 70`
  - `m3_d025_hud_items.png`：`shot -Name m3_d025_hud_items -Resolution "1920x1080" -GrantItems "pitchfork,rifle,carrot_seed,pumpkin_seed,boss_seed" -SelectSlot 1 -ShotFrames 90`（5 格：草叉/步枪/3 种子带「种」角标，选中草叉）
  - `m3_d025_hud_values.png`：`shot -Name m3_d025_hud_values -Resolution "1920x1080" -GrantItems "base_core=135,elite_core=360,carrot=45,pumpkin=82,mushroom=20" -SelectSlot 1 -ShotFrames 90`（基础核心+强化核心+胡萝卜+南瓜+蘑菇；选中基础核心；ItemInfo 价值 135；核心/蘑菇 2D 符号 核/强/菇）
  - `m3_d025_hud_1280.png`：`shot -Name m3_d025_hud_1280 -Resolution "1280x720" -GrantItems "pistol,rifle,carrot_seed,pumpkin_seed,base_core=120" -SelectSlot 2 -ShotFrames 90`（密排：5 格+ItemInfo+Prompt+Controls+Ammo 步枪 30/30+Gold）
  - `m3_d025_new_assets.png`：`shot -Scene res://Tests/_tmp/d025_new_assets_probe.tscn -Name m3_d025_new_assets -Resolution "1920x1080" -ShotFrames 70`（临时探针：槽位医疗包/肥料图标 + 地面 3D 医疗包/肥料 ItemPickup；探针不入 git）
  - `m3_d025_shop.png`：`shot -Name m3_d025_shop -Resolution "1920x1080" -PlayerPos "2,1.05,14" -Interact -ShotFrames 80`（9 项、草叉/喷壶 20 金在顶、锁定灰显+解锁提示、解锁态实测 Panel 1040×541、无溢出；无 ScrollContainer）
  - `m3_d025_drop.png`：`shot -Name m3_d025_drop -Resolution "1920x1080" -GrantItems "pistol,medkit,carrot_seed,pumpkin_seed" -SelectSlot 1 -DropItem -Pitch -55 -ShotFrames 80`（Q 丢手枪→地面 3D 手枪 + `按 E 拾取 手枪` + `丢弃 手枪` + 自动选医疗包）
  - `m3_d025_deliver.png`：`shot -Name m3_d025_deliver -Resolution "1920x1080" -GrantItems "mushroom" -DeliverItem -Yaw 58 -ShotFrames 80`（F 交付蘑菇：`交付 蘑菇：+20 金（当前金币 20）` + 组 1 第 1 句气泡自动显示 + `按 E 继续 · 按 F 交付选中物品`；无面板/未暂停）
  - `m3_d025_harvest.png`：`shot -Scene res://Tests/_tmp/d025_harvest_probe.tscn -Name m3_d025_harvest -Resolution "1920x1080" -Interact -ShotFrames 70`（临时探针：E 收获成熟胡萝卜→入栏+toast+ItemInfo 胡萝卜 45 金；探针不入 git）
- **已完成收尾（Lead）**：D-025 提交 `d31f442`（feat：5 格物品栏与统一拾取/丢弃/使用/交付，含医疗包/肥料素材与 CREDITS/ASSET_LIST）、`8ba7c35`（test：重写物品栏与 HUD 测试并适配全量 15 测试）、docs 交接收尾（本文件所在提交）；断言数 7991 / 分项 15 项（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=102、m4_boss=41、m4_result=66、m5_run_flow=121、m5_tutorial=1633、m5_inventory=1837、m5_hud=2326、arch_layers=202）；9 张截图已落盘 `docs/images/`、文件名与文档一致。

### 6.4 D-026 验收摘要（2026-12-15，历史标注）

- **D-026 摘要**：① 四件新素材：Mushrooms（蘑菇，Danni Bittman，CC-BY 3.0）替换旧蘑菇占位；Gem（基础核心，Poly by Google，CC-BY 3.0）替换旧青球；GemGreen（强化核心，Quaternius，CC0）替换旧橙金球（视觉约 1.3×）；Jewel（Zsky，CC-BY 3.0）作为新物品霸主核心模型；旧占位只留模型缺失回退；全部 AABB 归一。② 第 15 个 item_id `boss_core` 霸主核心：击败霸主掉 1 个（`ItemPickup`，value=-1/ammo=-1）、不自动拾取，E 拾取占 1 格、满 5 格失败留地；不在商店/价值物品/金币可交付集；不折金币；左键只提示 `霸主核心：带回阿豆（F）结算`；F 不可交付列表含霸主核心。③ 通关：击败不打开结算、停表、新 toast `霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付`；交付前 E 只显示/轮播组 4 最后一句（`按 E 继续 ▸` / HUD `按 E 继续 · 按 F 交付选中物品`），绝不结算；F 在阿豆旁交付霸主核心（ResultPanel 缺失只 toast 不消耗）→ 移除核心、标组 4 已读、收气泡、立即 `ResultPanel.open()`（`boss_result_shown=true`、暂停、`!` 熄灭、不折金币、无金币 toast、不触发 `mushroom_delivered`）；未看最后一句也可直接交付；ESC 后 E 重看最后一句（`按 E 结算 ▸`）→ 再 E 重开。④ 全物品手持：`ViewModel.TOOL_MODELS` 15 项（4 工具/武器原配置不变），11 个非工具物品动态 AABB 归一 + 朝向/位置，`recoil=false`；空槽/未知/缺失隐藏；同时只显示 1 个模型。⑤ HUD/图标：`ItemIcon3D` 15 配置全部模型路径，4 个新模型路径；fallback 符号 菇/核/强/霸核 只给缺失 override/未知；5 个图标 5 个 SubViewport 全部 `UPDATE_ONCE`；新 toast 单行宽高落入 Toast 标签。⑥ ItemPickup 15 项全部 GLB；Mushroom/CorePickup 新模型加载与回退。⑦ DevTools：`--grant-items` 15 项；`--guide-group=4` 只置标记、不生成核心、不自动结算、E 不再能结算；`--deliver-item` 选中 boss_core 走新 F 流程；`--result` 仍调试直开。
- **测试与断言**：15/15 PASS、断言总数 **8654**、0 FAIL（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=128、m5_tutorial=1774、m5_inventory=1927、m5_hud=2476、arch_layers=458）；D-025 的 7991/3448/2637 断言仅历史。
- **D-026 真实窗口验收**：探针 `Tests/_tmp/d026_window_probe`（不入 git）：**1280×720：121 checks / 0 failed；1920×1080：121 checks / 0 failed**；perf：探针 avg_fps 300.0 / Engine fps 95–139、draw calls 121–123、primitives 5130、活动粒子 0；5 个图标 5 个 SubViewport 全部 `UPDATE_ONCE`；真实窗口/真实键鼠覆盖新模型加载、HUD 5 图标、ViewModel 11 个非工具物品实切、Boss 全程（真实左键仪式→击败掉核→新 toast→无结算→满格 E 失败→E 拾取→交付前 E→F 立即结算→ESC 后 E 重看/重开）、商店/种植/收获/Q-E/F 组 0→1、`--guide-group=4` 调试路径；日志仅证书白名单噪声、0 SCRIPT ERROR。用户实机试玩待办。
- **截图**：7 张已落盘 `docs/images/`：`m3_d026_mushrooms.png`、`m3_d026_cores.png`、`m3_d026_hold_medkit.png`、`m3_d026_hold_fertilizer.png`、`m3_d026_boss_core_drop.png`、`m3_d026_boss_final_line.png`、`m3_d026_boss_settle.png`；旧截图不重拍；命令见 TECH_SPEC §10/HANDOFF。
- **已完成收尾（Lead）**：D-026 提交 3c81cf4（feat）、292b094（test）、docs 交接收尾（本文件所在提交）；D-025 基线（26d9f89）因本机 GitHub 认证失败未推送，用户指示先跳过、自行处理；D-026 提交默认留在本地等用户指示推送。

### 6.5 D-027 验收摘要（2026-12-15，历史标注；D-028 已取代其位置/朝向与测试基线）

- **D-027 摘要**：自动售货机 `ShopTerminal` 接入 `VendingMachine.glb`（J-Toastie，CC-BY 3.0），只改世界外观：`ShopTerminal.tscn` 移除旧黄色 `Mesh`/`BoxMesh`，新增 `Visual` 空容器；`ShopTerminal.gd` 运行时 exists/load/instantiate 并收集所有网格 AABB，高度归一到 2.0m、底部 y=0、水平居中、正面（局部 +Z）绕 Y -63.4° 朝玩家出生点；模型缺失回退旧黄色长方体（`FallbackBox`、无碰撞）；`Body/Shape`（0.8×2.0×0.4、中心 y=1）、位置 `(2,0,12)`、交互距离 2.5m、E 提示与 9 项商品面板/价格/解锁规则不变。
- **素材**：复制到 `Assets/Models/Props/VendingMachine/VendingMachine.glb`（原包留 `_inbox`）；探针 2 网格、5 surfaces、2383 tris、4 材质、1 贴图、0 动画；原始世界 AABB≈2.17×3.21×1.09m，归一后未旋转 footprint≈1.35×0.68m，旋转后世界 AABB≈1.21×2.0×1.51m；已登记 CREDITS + 必须署名。
- **测试与断言**：15/15 PASS、断言总数 **8692**、0 FAIL（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=128、m5_tutorial=1774、m5_inventory=1927、m5_hud=2476、arch_layers=496）；D-026 的 8654/7991 等仅历史。
- **真实窗口验收**：探针 `Tests/_tmp/d027_shop_probe`（不入 git）：**1280×720 与 1920×1080 各 29 checks / 0 failed**（模型/碰撞/提示、真实 E 打开 9 项面板、ESC 关闭、缺失回退与重建）；日志仅证书白名单噪声、0 SCRIPT ERROR。用户实机试玩待办。
- **截图**：2 张已落盘 `docs/images/`：`m3_d027_shop_terminal.png`（1920×1080）、`m3_d027_shop_terminal_1280.png`（1280×720）；旧截图不重拍；命令见 TECH_SPEC §10/HANDOFF。
- **已完成收尾（Lead）**：D-027 提交 e00f16e（feat）、b34868e（test）、7bd12f8（docs）；D-025/D-026 提交与 D-027 提交均未从本环境推送，用户自行处理 GitHub 认证/推送（不 force push）。

### 6.6 D-028 验收摘要（2026-12-15，历史标注；布局结论仍有效，测试/探针基线由 D-029 更新）

- **D-028 摘要**：用户亲手定稿 Level01 最终布局——删 CoverA–F、只留 CoverG (-3,0.3,11)、BossPlot (4.8138185,0,0) 并补回场景 `plot_id="boss"`、ShopTerminal (-5.269635,0,10.200746)、其余节点不动；`ShopTerminal.gd` `MODEL_YAW_DEGREES=180`（背靠飞船、正面朝 -Z，与玩家初始朝向一致）；环境套件/HDRI/新美术素材导入永久取消（不是暂缓），只用现有灰盒物块与已接入 Prop，`LevelArtRoot.tscn` 保留但不实例化；`project.godot` 编辑器格式重排已还原、不提交；`Level01.tscn` 保留编辑器 uid/unique_id。
- **测试与断言**：15/15 PASS、断言总数 **8699**、0 FAIL（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=128、m5_tutorial=1780、m5_inventory=1927、m5_hud=2476、arch_layers=497）；`check` PASS（0 project errors、1 条证书噪声）；D-027 的 8692、D-026 的 8654 仅历史。
- **真实窗口验收**：探针 `Tests/_tmp/d028_layout_probe`（不入 git）：**1280×720 与 1920×1080 各 146 checks / 0 failed**（最终坐标/CoverA–F 缺失/CoverG/BossPlot plot_id 源断言、开局蘑菇 3 朵不卡障碍、售货机实际 180°/AABB/碰撞、新位置真实 E 开 9 项面板/ESC、阿豆组 0、新 BossPlot 位置与霸主核心全流程、旧功能回归）；perf avg_fps 300.0 / Engine fps 102–136 / draw_calls 113–115 / primitives 5034 / 活动粒子 0；5 图标 5 SubViewport 全 `UPDATE_ONCE`；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **截图**：4 张已落盘 `docs/images/`：`m4_d028_layout_overview.png`、`m4_d028_spawn_view.png`、`m4_d028_shop_front.png`、`m4_d028_boss_arena.png`；旧 `m3_d027_*` 等保留历史、不重拍；命令见 TECH_SPEC §10/HANDOFF。
- **已完成收尾（Lead）**：D-027 提交 `e00f16e`/`b34868e`/`7bd12f8`；D-028 提交 `7025af0`（feat）、`bec0ca4`（test）、`f6cee95`（docs）；`project.godot` 不提交；D-025/D-026/D-027/D-028 均在本地未推送，由用户处理 GitHub（不 force push）。

### 6.7 D-029 验收摘要（2026-12-15，历史标注；D-030 后见 6.8、D-031 后见 6.9、D-032 后见 6.10）

- **D-029 摘要**：M5 游戏外壳——MainMenu 为项目主场景（layer 40/`main_menu` 组；开始游戏→`RunState.reset_run()`→取消暂停→Level01）；`PauseMenu` 作为 Level01 根实例（layer 40/`pause_menu` 组/ALWAYS/初始隐藏）；共享 Settings/Controls/Credits 面板默认隐藏、暂停中可交互；GameSettings（`user://settings.cfg`；三路音量+全屏；API、clamp、headless 安全）与 `default_bus_layout.tres`（Master/Music/SFX；Sfx 走 SFX；Music 留空）；PlayerController 临时 ESC 鼠标切换分支删除；DevTools `--keep-menu`/`--open-menu` 与主菜单等待；制作名单显示 CREDITS.md 18 条逐字（D-029 当时；D-030 起 19 条含 Antler）；无新素材/字体；`project.godot` 只改主场景与 autoload；M4 按缩减范围关闭（光照/雾/后处理跳过，环境套件/HDRI 永久取消）；Level01 其它节点/坐标/D-028 布局不变。
- **测试与断言（D-029 当时；历史标注）**：15/15 PASS、断言总数 **8993**、0 FAIL（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=220、m5_tutorial=1802、m5_inventory=1927、m5_hud=2478、arch_layers=675）；`check` PASS（0 project errors、1 条证书噪声）；D-028 8699、D-027 8692、D-026 8654 仅历史；D-030 后为 9499 断言（见 6.8）。
- **真实窗口验收**：`Tests/_tmp/d029_menu_probe`（不入 git，持久根驱动 + 真实键鼠）1280×720 / 1920×1080 各 **89 checks / 0 failed**；覆盖 MainMenu 标题/按钮/真实点击开始→Level01 可移动、ESC 暂停/继续、设置三路滑条/AudioServer/GameSettings 一致、全屏开/关恢复、恢复默认、操作说明 12 行、制作名单 18 条（D-029 当时；D-030 起 19 条）、子面板/ShopPanel/失败面板 ESC 优先级、R 重开、暂停→返回主菜单、5 图标 `UPDATE_ONCE`；日志仅证书白名单噪声、0 SCRIPT ERROR；perf：1280 avg_fps 322.6 / Engine fps 107 / draw_calls 130 / primitives 23506；1920 avg_fps 326.1 / Engine fps 115 / draw_calls 130 / primitives 24082；活动粒子 0。旧 D-028 探针各 146 checks 作为布局基线保留。
- **截图**：5 张已落盘 `docs/images/`：`m5_d029_main_menu.png`、`m5_d029_pause_menu.png`、`m5_d029_settings.png`、`m5_d029_controls.png`、`m5_d029_credits.png`；旧 `m4_d028_*` 等保留历史、不重拍；命令见 TECH_SPEC §10/HANDOFF。
- **已完成收尾（Lead）**：D-029 提交 `27ca304`（feat）、`ede2930`（test）、docs 交接收尾（本文件所在提交）；`project.godot` 仅必需改动；未新增/提交任何素材、探针或日志；D-025~D-028 与 D-029 均在本地未推送，由用户处理 GitHub（不 force push）；D-029 当时下一步为 D-030。

### 6.8 D-030 验收摘要（2026-12-15，历史标注；D-031 后测试/探针/截图见 6.9）

- **D-030 摘要**：用户拍板 Boss 招式中度重做——一阶段删除拍地（slam），改为 `ATTACKS_P1 = ["charge", "spikes"]`（冲撞↔地刺）；二阶段固定循环 `ATTACKS_P2 = ["spikes", "spores", "quake"]`（地刺→孢子弹幕→震地），每招后 1.8s 破绽；转阶段中断当前招式/破绽 → 1.0s SHIFT（无攻击/无位移、可被普通伤害 ×1）→ 重置序列从地刺起手，仅一次召唤 2 只强化萝卜怪（`carrot_monster_elite`，HP 200，挂 Boss 父节点、无 plot/无掉落）；二阶段 toast 逐字 `霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！`。地刺（一二阶段共用）：3 点=玩家目标点 + `(1.3,0,0.6)` + `(-0.9,0,1.2)`，0.8s 预警（红圈 1.3m）、命中半径 1.2m、15 伤害；`_floor_height_at` 射线解析表面（可生成在高台/台阶/掩体），同层 ±0.25m 才命中；**跳跃不免疫、只走位**；新信号 `spikes_telegraph`/`spikes_emerged` 驱动 BossVisual 画表面红圈 + Antler 从地底冒出（每刺 3 个，冒出 0.12s/停留 0.35s/缩回 0.18s，总寿命 0.65s<1s；模型缺失安全不生成）。震地（二阶段第三招）：预警 3.0s，Boss 根节点 1.0s 升 4.0m、滞空至 2.5s、3.0s 砸回并精确恢复 y，跳起期间可被伤害（无额外无敌）；落地仅判定玩家：`is_on_floor()` 且脚下表面 ≥1.45（两座高台 1.5m 顶面）安全，地面/台阶 0.5m/CoverG 0.6m/跳起 50 伤害（沿用 `take_damage` 与 0.35s 无敌帧，不绕过），不伤害强化萝卜怪；BossVisual 红区（地面+StepA/B+CoverG 红、PlatformA/B 顶面不红+绿色安全标记）；HUD `Root/BossWarning` 屏幕中间字幕全程 3.0s 逐字 `霸主南瓜高高跃起 —— 登上高台躲避震地！`（`show_boss_warning(text, duration=3.0)` delta 计时、`clear_boss_warning()`；`show_toast` 不覆盖、不暂停/不改鼠标/不拦截输入）。孢子弹幕 `SPEED 7.5`（5 发×10 伤害、3.5s、0.7、散布 `(index-2)*0.09` 不变）+ 0.8s 可见前摇（5 条贴地扇形红条）。Monster 近战垂直容差 `MELEE_VERTICAL_TOLERANCE = 1.0`（高台/跳跃不被啃、仍追击）。DevTools `--boss-telegraph` 支持 charge/spikes/spores/quake（slam 删除；未知值 WARNING）、`--boss-phase2` 走新转阶段；第 16 帧不变。Antler：`Assets/Models/Props/Antler/Antler.glb`（CC-BY 3.0，必须署名；probe 424 tris/1 材质/0 贴图/0 动画/原始 AABB 22.29×40.71×21.08m，归一 1.2m；仅地刺视觉）；CREDITS/README/ASSET_LIST 登记 + 游戏内 CreditsPanel 18→19 条。未改 `Level01/Boss/BossPlot/SporeProjectile/Monster` 场景；未改 D-019 经济、D-025/D-026 物品与霸主核心流程、D-027 自动售货机、D-028 布局、D-029 外壳；无新音效/粒子/新下载素材；测试文件仍 15 个。
- **测试与断言**：15/15 PASS、断言总数 **9499**、0 FAIL（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=315、m4_result=68、m5_run_flow=220、m5_tutorial=1829、m5_inventory=1927、m5_hud=2521、arch_layers=845）；`check` PASS（0 project errors、1 条证书噪声）；D-030 增量：m4_boss +266、arch_layers +170、m5_hud +43、m5_tutorial +27；D-029 的 8993、D-028 的 8699 等仅历史。
- **真实窗口验收**：`Tests/_tmp/d030_boss_probe`（不入 git；真实窗口加载真实 Level01/Player/BossPlot/GuideNPC/PauseMenu；真实 E/F/ESC 键事件）1280×720 / 1920×1080 各 **239 checks / 0 failed**；覆盖一阶段 charge→spikes、地刺表面红圈/Antler/跳跃不免疫/高台命中、二阶段 SHIFT/2 只强化萝卜怪/新 toast/固定循环/1.8s 破绽、震地 3.0s 红区（红 4 片/绿 2 片）+ 字幕逐字 3.0s + 跳起 4m/可伤害/落地恢复/地面/台阶/掩体/跳起 50、两座高台 0/不伤精英/不绕过 0.35s 无敌帧、孢子 5 发 7.5 m/s/扇形前摇、强化萝卜怪近战垂直容差、击败→掉核→E→交付前 E 不结算→F 结算→ESC 后 E 重看/重开、D-029 PauseMenu/Settings/Credits 19 条/MainMenu/音频总线冒烟；perf：1280×720 three_antlers avg_fps 312.5 / draw_calls 118 / primitives 10508、quake_warning_overlay avg_fps 309.3 / draw_calls 125 / primitives 9752；1920×1080 three_antlers avg_fps 315.8 / draw_calls 111 / primitives 4582、quake avg_fps 309.3 / draw_calls 118 / primitives 3826；活动粒子 0；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **截图**：5 张已落盘 `docs/images/`：`m5_d030_spikes_antlers.png`、`m5_d030_spikes_platform.png`、`m5_d030_quake_warning.png`、`m5_d030_phase2_elites_spores.png`、`m5_d030_quake_warning_1280.png`；旧 `m5_d029_*`、`m4_d028_*` 等保留历史、不重拍；命令/探针见 TECH_SPEC §10/HANDOFF。
- **提交（本地，不推送）**：D-030 `2ba2d40`（feat）、`4b42750`（test）、docs 交接收尾（本文件所在提交）；未提交二进制 Antler/`_inbox`/临时探针/日志；当时下一步决策编号 D-031（已完成，见 6.9）。

### 6.9 D-031 验收摘要（2026-12-15，历史标注；D-032 后见 6.10）

- **D-031 摘要**：用户拍板——自动售货机 9 项描述改版（S01–S06、S08、S09 只改描述；S07 步枪描述改 + 价格展示 `300金且物品栏内至少有一个基础核心`；名称/实际价格/解锁提示/顺序/购买规则不变；步枪实际 300 金、购买仍需栏内 1 个基础核心并消耗价值最低者 1 个）与阿豆 `GROUP_LINES` 5 组 16 句（4/5/3/3/1；组 0 4 句、组 1 5 句；组 0 第 4 句仅补句末句号；组名/触发/最高组/API/气泡/阶段逻辑不变）；`ShopPanel._item_text` 仅增加价格展示分支；不改 Boss/D-030/D-029、HUD/ItemInfo/物品使用提示/操作行/菜单/设置/音频、关卡/玩法数值/机制、素材/许可（CREDITS 不动）；测试仍 15 个。
- **测试与断言**：15/15 PASS、断言总数 **9537**、0 FAIL（m1=16、m2_growth=94、m2_plot=177、m3_combat=148、m3_economy=539、m3_coplant=465、m3_loop=226、m4_ritual=111、m4_boss=315、m4_result=68、m5_run_flow=220、m5_tutorial=1856、m5_inventory=1936、m5_hud=2521、arch_layers=845）；`check` PASS（0 project errors、1 条证书噪声）；D-031 增量：m3_combat +1、m3_coplant +1、m5_inventory +9、m5_tutorial +27；D-030 的 9499 等仅历史。
- **真实窗口验收**：`Tests/_tmp/d031_text_probe`（不入 git）1280×720 / 1920×1080 各 **134 checks / 0 failed**；覆盖 9 项新描述/步枪价格展示文本逐字可见且不截断（锁定与全解锁两态）、真实鼠标锁定/购买/0 金错误/ESC/关闭/解锁重开、步枪 300 金且消耗 1 个基础核心与金币不足原文 `金币不足（需要 300 金）`；阿豆 5 组 16 句逐字、真实 E 翻组 0 四句/组 1 五句并循环、真实 F 交付蘑菇→组 1、获得基础核心→组 2、获得强化核心→组 3、BossPlot 击败回调→组 4、组名/提示不变；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **D-030/D-029 回归冒烟**：重跑 `Tests/_tmp/d030_boss_probe` 两分辨率各 **239 checks / 0 failed**（D-030 Boss 全量 + D-029 PauseMenu/Settings/Credits 19 条/MainMenu/音频总线冒烟）；日志仅证书噪声、0 SCRIPT ERROR。D-029 历史探针（18 条 Credits 时代）未重跑。
- **文案注记**：用户已明确“不浇水/不杀害虫会停止生长”的设定下一次再改；本轮只改文本、不改机制、不改这两句措辞、不补写新句；新流程仍未明确提示购买喷壶（组 0 第 4 句只提到草叉），按用户文本保留。
- **截图**：7 张已落盘 `docs/images/`：`m5_d031_shop_texts.png`、`m5_d031_shop_texts_1280.png`、`m5_d031_dialogue_g0.png`、`m5_d031_dialogue_g1_water.png`、`m5_d031_dialogue_g1_pests.png`、`m5_d031_dialogue_g2.png`、`m5_d031_dialogue_g3.png`；D-030/D-029 及更早截图保留历史、不重拍。
- **提交（本地，不推送）**：D-031 `02ff737`（feat）、`376bf10`（test）、docs 交接收尾（本文件所在提交）；未提交临时探针/日志/二进制；**下一步决策编号 D-032**（待用户任务；含用户计划中的“不浇水/不杀害虫停止生长”设定调整）。

### 6.10 D-032 验收摘要（2026-12-15，历史标注；D-033 后见 6.11）

- **D-032 摘要**：用户拍板并合并两项——A. 不浇水 / 害虫未清除 → 作物停止生长（D-031 组 1 第 2/4 句成为真实机制；D-031 台词与商店文本不改）；B. 用户新下载的 Ladybug 加载到 Pest 视觉（纯视觉，旧红球 fallback）。`CropGrowth.gd`：只在 GROWING 受约束；门槛 = 水达标且无虫，否则 `growth_elapsed` 不增、进度冻结、状态保持 GROWING；发芽 5s 照常；删除 ×1.5 与 `water_penalty_applied` 及全部引用，无兜底；浇水并清完害虫后从冻结进度继续，不重算/不额外加时；`is_growth_paused()`；标签四态（缺水暂停/虫害暂停/缺水+虫害暂停/成长中）经 Plot 现有 Prompt/CropInfo 链路自动显示，未改 HUD 布局/字体/autowrap/节点；`watered_ok` 保留；care/价格/生长/水冷/肥料/虫率数值全不变；暂停中仍可浇水/施肥/套种、冷却照常走；BossPlot 不走 CropGrowth，D-030 不变；`--grow-plots` 只推进时间不照料。`PestVisual.gd`（新增，纯视觉 Node3D、无碰撞）+ `Pest.tscn`（Visual 挂脚本；旧 `Visual/Body` 红球保留 fallback）+ `Pest.gd`（仅顶部注释更新）：源 `_inbox/Ladybug by Poly by Google - 0k_YwE0g_C9.glb` → `Assets/Models/Props/Pest/Ladybug.glb`（Poly by Google，CC-BY 3.0 必须署名，SOURCE 第 12 行）；probe 实测 1 个 glTF 节点/场景、1 网格节点、2 surfaces、760 tris、2 材质 lambert2SG/lambert3SG、1 贴图 ladyBugTxt、0 动画、0 骨骼、原始 AABB 1.398×0.519×1.251m（初查 691 顶点）；`PestVisual` 安全加载（exists+load+as PackedScene+instantiate）→ `Visual/Model` 枢轴；合并可见 MeshInstance3D AABB 最长边归一到 **0.30m**、三轴居中到 Visual 原点；正常隐藏旧红球；缺失/失败只显示旧红球（无 Model、0 SCRIPT ERROR）；`_build_visual(missing)`/`_build_visual()` 回退/重建；`get_visual_mode()`/`get_model_path()`/`is_visual_fallback()`；未加动画/粒子/音效/碰撞/朝向 yaw；`Pest.gd` HP 5/`_radius=0.55`/`_height=0.35`/`_speed=0.8`/layer 2/SphereShape3D 0.18/受击 `on_pest_killed`/`get_aim_plot` 均不变。Credits 19→20（第 19 条仍 Antler，第 20 条 Ladybug；header `全部 20 条必须展示署名`；不重排/不改旧署名）；README/ASSET_LIST/ARCH_LAYERS 同步；D-028 对其它新美术的永久取消不变，Ladybug 是用户新下载并明确要求的**单项例外**；D-031 文本/商店/价格/解锁/购买/核心消耗不改；喷壶购买提示仍未补；测试仍 15 个。
- **测试与断言**：15/15 PASS、断言总数 **9881**、0 FAIL（m1=16、m2_growth=185、m2_plot=272、m3_combat=148、m3_economy=539、m3_coplant=507、m3_loop=226、m4_ritual=111、m4_boss=315、m4_result=68、m5_run_flow=223、m5_tutorial=1856、m5_inventory=1964、m5_hud=2521、arch_layers=930）；`check` PASS（0 project errors、1 条证书噪声）；D-032 增量：m2_growth +91、m2_plot +95、m3_coplant +42、m5_run_flow +3、m5_inventory +28、arch_layers +85（合计 +344）；测试文件数不变；旧缺水 ×1.5/干作物成熟/旧 Credits 19 等断言已替换，未为凑数保留旧行为断言。
- **真实窗口验收**：`Tests/_tmp/d032_growth_probe`（不入 git；真实窗口 + 真实 Level01/HUD/Plot01–04/Pest/PauseMenu/CreditsPanel；真实按键选种子/喷壶/肥料、真实左键种植/浇水/套种/施肥、真实 E；成长入口强制生成真实 Pest，不改正式概率/生产代码）：1280×720 / 1920×1080 各 **118 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR；perf：1280×720 avg_fps 298.9 / Engine fps 116 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 300.2 / Engine fps 102 / draw_calls 115 / primitives 6250。覆盖缺水暂停/冻结/真实 E 不收获/真实浇水 5.0s 成熟/E 收获 45；真实 Pest 虫害暂停/4+1 伤害经回调击杀/清完恢复成熟/Ladybug 视觉与 fallback；混种双条件最长 Prompt/CropInfo（Prompt 739px<800；CropInfo 702px 自适应左扩至 x=434..1136，视口 1152 内、不截断不重叠）；暂停中套种/施肥正常、浇水冷却 2.1s 内约 5.0→2.8、真实 E 不消耗库存；Plot04 只清虫仍 缺水暂停→浇水恢复；Credits 20 条滚动至第 20 条、真实 ESC 关子面板/暂停菜单。
- **回归探针**：D-030 `Tests/_tmp/d030_boss_probe`（Credits 断言改 20 + Ladybug 检查）两分辨率各 **240 checks / 0 failed**；D-031 `Tests/_tmp/d031_text_probe` 两分辨率各 **134 checks / 0 failed**；D-032 未改 D-031 文案/商店文本，D-030 Boss/Antler 第 19 条均保留。
- **截图**：5 张新落盘 `docs/images/`：`m5_d032_water_paused.png`、`m5_d032_pest_paused.png`、`m5_d032_both_paused_1280.png`、`m5_d032_resumed_mature.png`、`m5_d032_credits_ladybug.png`；D-031/D-030/D-029 及更早截图保留历史、不重拍。
- **提交（本地，不推送）**：D-032 feat/test/docs 提交见 HANDOFF「最近提交」；未提交 `_inbox/`、`Ladybug.glb`、`.import`、临时探针/日志/任何二进制；**下一步决策编号 D-033**（待用户任务；喷壶购买提示仍待用户决定）。

### 6.11 D-033 验收摘要（2026-12-16，当前）

- **D-033 摘要**：用户已确认 D-032 试玩手感通过；本轮只做 4 组修正：①商店草叉 `pitchfork` 描述 `可以用来对付害虫，也可以用来对付作物`、手枪 `pistol` 描述 `七步之内，枪又准又快`（其余 7 项描述/名称/价格/顺序/解锁/购买/步枪 `price_text` 不变）；②普通地块成功文本 `浇水成功！` / `施肥成功！`（BossPlot 仪式文案维持 `仪式 1/3 完成：已浇水` / `仪式 2/3 完成：已施肥`；第 2 次施肥 `施肥已达上限（1/1）`、水量已够 `水量已够（1/1）`）；③肥料每株 1 次（`fertilize_max` 与 `CropData` 默认 2→1，混种共享不重置，第 2 次失败不消耗），删除 `FERTILIZE_BONUS`/`FERTILIZE_BONUS_CAP`，care 只保留 40+水20+无虫20=80（不再 95/100），`FERTILIZE_VALUE_BONUS=30` 只在最终值上 +30（`get_harvest_price()`/`harvest_early()` 与 `Plot.on_monster_killed()`；不进品质倍率、不改 `RunState.core_value()` 公式）；未施肥/施肥：直接收获 45/75、82/112；掉核 136/166、408/438；霸主核心 -1 不 +30；肥料提示 `左键：对作物施肥（每株最多 1 次，收获售价 +30）`；阿豆组 1 第 3 句 `也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。`（句数 4/5/3/3/1、16 句、组名/触发/API/其它 15 句不变）；④核心落点改为死亡位置 xz 的地面 +0.35（`Plot.on_monster_killed()` 在重置前记录怪物位置，向下射线层 1/忽略 Area/排除玩家怪物霸主；无地面回退 y=死亡 y+0.35；`Boss._die()` 传 `global_position` 给 `BossPlot.on_boss_defeated(death_position := Vector3.INF)`，空中死亡也按 xz 落地；删除旧田地中心与 `_find_boss_core_drop_position()` 玩家侧逻辑；二阶段召唤精英仍无掉落）；不改品质/care 基础公式与 `quality_multiplier()`、南瓜基础品质价、掉落类型/数量、商店规则、Boss 招式/HP/阶段、关卡/HUD 布局、Credits 20、素材/许可；测试仍 15 个。
- **测试与断言**：15/15 PASS、断言总数 **10005**、0 FAIL（m1=16、m2_growth=198、m2_plot=303、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993）；`check` PASS（0 project errors、1 条证书噪声）；D-033 增量：m2_growth +13、m2_plot +31、m3_economy +2、m3_coplant +3、m4_ritual +2、m4_boss +9、m5_tutorial +3、m5_inventory −2、arch_layers +63（合计 +124）；D-032 的 9881 仅历史。
- **真实窗口验收**：`Tests/_tmp/d033_probe`（不入 git；真实窗口加载真实 Level01/HUD/Plot01–04/BossPlot/ShopPanel/GuideNPC/SpeechBubble/CreditsPanel；真实键鼠）：1280×720 / 1920×1080 各 **156 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖 S01/S06 新描述/9 项布局/锁定/购买/步枪规则、`浇水成功！`/`水量已够（1/1）`、`施肥成功！`/`肥 1/1`/`施肥已达上限（1/1）` 不消耗、成熟南瓜 `品质 80，价值 112 金`、直接收获 45/75/82/112、普通怪死亡位置核心 166、混种核心 438、Boss 仪式文案不变、Boss 空中 4.6m 死亡霸主核心落在死亡 xz 地面 0.35（value/ammo=-1、真实 E 拾取、旧玩家侧落点不再使用）、二阶段召唤精英无掉落、阿豆新句、HUD 肥料提示（300×94 自动换行 3 行不截断）、Credits 20 条、HUD 布局/节点数不变。
- **回归探针（更新后重跑，两分辨率）**：D-031 `d031_text_probe` 各 **134 checks / 0 failed**；D-032 `d032_growth_probe` 各 **118 checks / 0 failed**；D-030 `d030_boss_probe` 各 **242 checks / 0 failed**（D-032 时 240、D-030 时 239 为历史）。
- **截图**：5 张新落盘 `docs/images/`（1920×1080）：`m5_d033_shop_texts.png`、`m5_d033_water_success.png`、`m5_d033_fertilize_pumpkin_112.png`、`m5_d033_core_death_drop.png`、`m5_d033_boss_core_death.png`；D-032 的 5 张 `m5_d032_*` 与更早截图保留历史、不重拍。
- **提交（本地，不推送，D-033）**：`c8887aa`（feat(m5)：商店文本/水肥成功提示/肥料一次性 +30/核心死亡位置落点）· `ed4652a`（test(m5)：文本/肥料/掉落位置断言适配并重算全量断言）· docs 交接收尾（本文件所在提交，含 5 张 `m5_d033_*` 截图）；未提交临时探针/日志/二进制；**下一步决策编号 D-034**（待用户任务；M6 打包仍未开始）。

## 7. 风险与对策（摘要）

| 风险 | 对策 |
|---|---|
| 公共素材风格不统一（最致命） | M2 只选 1 套主风格 + 统一色板 / 光照；不为单件素材破坏风格，宁可换件 |
| 没有 FPS 手臂 / 作物 4 阶段 / BOSS 模型 | 默认枪-only viewmodel；缩放 / 换材质 / 节点组合出阶段；BOSS 用大型怪物 + 程序化动作 |
| 引擎被 Steam 自动升级 | 工程内固定 4.8 便携版 + 每次运行版本校验（D-002） |
| 移植后数值漂移 / 改版回归 | 15 个测试 + `arch_layers_test` 为硬门槛：M1 当时 10/10 全绿（57/57 逐字节一致）；D-033 后当前 15/15 PASS、断言 10005；M3 / M4 / M5 每次回归 |
| 气泡自动首显挡住自动化 / 镜头遮挡 | headless（check/测试）与 `--shot` 默认跳过；`--tutorial`/`-Tutorial` 强制（逻辑首显）；拍气泡截图加 `-Yaw 58` 面向阿豆；D-026 组 4 交付前 E 只轮播最后一句、不结算，结算用 `-GrantItems "boss_core" -GuideGroup 4 -DeliverItem -Yaw 58`；`m5_tutorial_test` 覆盖自动首显等规则；镜头遮挡只投影隐藏 / 背对 E 不跳句列入真实窗口验收 |
| 霸主核心通关 / 新素材 / 全物品手持（D-026） | `m5_tutorial_test` 全流程（掉核/无结算/新 toast/满格/交付前 E/缺失面板/F 立即结算/不折金币/ESC 后 E/未看最后一句/`--guide-group=4` 不结算）；`m5_inventory_test` 15 项与 boss_core 拾取/满格/丢弃/提示/缺面板；`m5_hud_test` 15 配置/新模型图标/5 视口/新 toast 单行；`arch_layers_test` ViewModel 15 配置实切、Mushroom/CorePickup/ItemPickup/GuideNPC/BossPlot 契约；`m4_*` 掉核与新 toast；真实窗口探针 121 checks / 0 failed（真实键鼠全流程 + 世界蘑菇/核心/掉落物截图） |
| Boss 招式中度重做（D-030） | 用户拍板；`m4_boss_test` 315 断言覆盖一阶段 charge→spikes、二阶段 SHIFT/强化萝卜怪/固定循环、地刺表面/跳跃不免疫/高台、震地 3.0s/50/仅两座高台安全/跳起可伤害/不伤精英/不绕过 0.35s 无敌帧、致命伤害不转阶段、击败流程；`m4_boss_test` 324（D-033 后；D-030 当时 315）；`arch_layers_test` D-033 后 993 断言守 Boss 常量/无 slam/新信号/BossVisual 红圈/Antler 加载/缺失回退/震地红区/HUD BossWarning/Credits 20 条（第 19 Antler、第 20 Ladybug）；真实窗口探针 `d030_boss_probe` D-033 后各 242 checks/0 failed（D-032 后 240、D-030 当时 239；含 perf、真实 E/F/ESC 流程回归、D-029/D-032 冒烟、D-033 霸主核心死亡位置预期）；截图 5 张 `m5_d030_*`（历史）；无新音效/粒子；`Level01/Boss/BossPlot/SporeProjectile/Monster` 场景未改 |
| 自动售货机文本与阿豆台词（D-031） | 用户拍板；`m3_economy` 9 项 desc 逐字并把 price_text 纳入旧术语扫描（539 断言）；`m3_combat` 148、`m3_coplant` 465、`m5_inventory` 1936 覆盖步枪 `price_text` 与 9 项 desc；`m5_tutorial` 1856 覆盖 `KEY_PHRASES` 16 句、4/5/3/3/1 句数/组 0 四句循环、`D031_G0_LINE3`/`D031_G1_LINE2` 逐字、`get_item_text("rifle")` 逐字、步枪实际 300 金/需并消耗 1 个基础核心/金币不足原文；`d031_text_probe` 两分辨率各 134 checks/0 failed；D-030 回归探针各 239/0；7 张 `m5_d031_*` 截图；不改机制/数值/素材/许可；用户已计划下次调整“不浇水/不杀害虫停止生长”设定 |
| **D-032 成长硬暂停 + Ladybug 害虫视觉（2026-12-15，用户拍板，两项合并）** | 用户拍板；`m2_growth_test` 185 覆盖缺水/害虫/双条件冻结（≥100s）、标签四态、is_growth_paused、发芽照常、无 ×1.5、浇水/清虫后按剩余时间恢复、南瓜/混种共享门槛；`m2_plot_test` 272、`m3_coplant_test` 507 覆盖真实 Plot 路径（真实 Pest 节点受击回调、暂停中套种/施肥、双条件恢复、既有快进先清虫）；`m5_inventory_test` 1964 覆盖缺水暂停 E 不消耗/恢复后收获 45；`m5_run_flow_test` 223 覆盖 CreditsPanel header 20/Antler 19/Ladybug 20；`arch_layers_test` 930 覆盖 CropGrowth 静态守卫、Pest 契约、PestVisual 正常/AABB 0.30m 三轴居中/缺失 fallback→重建、Pest.gd 逻辑不变、Credits 20/README/ASSET_LIST/ARCH 登记、D-028 单项例外；真实窗口 `d032_growth_probe` 两分辨率各 **118 checks/0 failed**（D-033 后回归；perf 1280 avg 301.8 / 1920 avg 302.9，draw_calls 115 / primitives 6250）；5 张 `m5_d032_*` 截图（D-033 起历史）；D-030 回归 242×2（D-033 后）、D-031 回归 134×2；`Pest.gd`/模型/材质/贴图未改；无新动画/音效/粒子；D-032 成长暂停/Ladybug/Credits 20 记录保持；D-033 已改肥料与核心落点（见下 D-033 行） |
| **D-033 商店文本修正 + 水肥成功文本 + 肥料一次性 +30 + 核心死亡位置（2026-12-16，用户拍板）** | 用户已确认 D-032 手感通过；S01/S06 新描述、普通地块 `浇水成功！`/`施肥成功！`、BossPlot 仪式文案不变；肥料每株 1 次（`fertilize_max=1`、第 2 次失败不消耗、混种共享不重置）、care 仅 40+水20+无虫20=80、`FERTILIZE_VALUE_BONUS=30` 只加最终值（收获 45/75、82/112；掉核 136/166、408/438；霸主核心 -1 不 +30）、品质公式/`quality_multiplier()` 保留；肥料提示与阿豆组 1 第 3 句新文本；核心落点=死亡 xz 地面 +0.35（无地面回退死亡 y+0.35；`Boss._die()` 传死亡位置；旧玩家侧/田地中心落点删除；二阶段召唤精英无掉落）；`m2_growth 198`、`m2_plot 303`、`m3_economy 541`、`m3_coplant 510`、`m4_ritual 113`、`m4_boss 324`、`m5_tutorial 1859`、`m5_inventory 1962`、`arch_layers 993`；真实窗口 `d033_probe` 两分辨率各 **156 checks / 0 failed**；D-031 回归 134×2、D-032 118×2、D-030 242×2；5 张 `m5_d033_*` 截图；日志仅证书噪声、0 SCRIPT ERROR；下一步 D-034 |
| 自动售货机 Vending Machine 外观（D-027 接入；D-028 位置/朝向更新） | `arch_layers_test` 当前 993 断言（含 ShopTerminal、D-029 外壳、D-030 Boss 招式/Antler/HUD BossWarning、D-032 成长暂停/PestVisual/Credits 20 与 D-033 文本/肥料/核心落点契约；ShopTerminal 专项 +38 后 D-028 增实际 180° 朝向）：Interactable/组/提示逐字、旧 Mesh/BoxMesh 移除、Body/Shape 尺寸/位置/阻挡保留、模型路径/常量/存在性、AABB 高度≈2.0m/贴地/居中、缺失注入→FallbackBox/无碰撞/重建恢复、interact 仍开 shop_panel；D-028 位置 (-5.269635,0,10.200746)、`MODEL_YAW_DEGREES=180`（背靠飞船、正面 -Z）、AABB 1.353×0.677m；`d028_layout_probe` 各 146 checks/0 failed（新位置真实 E 开 9 项面板/ESC，仍为布局基线）；VendingMachine 许可登记 CC-BY 3.0 |
| D-028 最终布局 / 售货机朝向 / 环境套件永久取消（历史标注；布局结论仍有效） | D-028 当时 `arch_layers_test` 497、`m5_tutorial_test` 1780（9 处最终坐标、Plot02–04、BossPlot plot_id 源断言、CoverG 存在、CoverA–F 缺失）、`d028_layout_probe` 各 146 checks/0 failed；D-029 后总断言 8993、D-030 后 9499（arch 845、tutorial 1829）；`LevelArtRoot.tscn` 不实例化；环境套件/HDRI/新美术导入永久取消；`project.godot` 编辑器噪声不提交 |
| D-029 游戏外壳 / ESC 优先级 / 音频总线 / 设置 | `arch_layers_test` 675 断言（D-029 当时；D-030 后 845；D-032 后 930；D-033 后 993）、MainMenu/PauseMenu/共享面板/layer/组/ALWAYS、GameSettings API/默认/clamp/保存/清理、Master/Music/SFX 与 Sfx 池、CREDITS 20 条（D-032 起；D-030 时 19 含 Antler；D-029 时 18 历史）、DevTools/dev.ps1、PlayerController 去 ESC 临时分支；`m5_run_flow_test` 223 断言（D-030 时 220；PauseMenu open/close/暂停拒绝/ESC 优先级、MainMenu 子面板、Settings 滑条/全屏/恢复默认、Controls/Credits 含 Ladybug、清理）；真实窗口探针 D-029 当时各 89 checks/0 failed、D-032 后 D-030 回归各 240 checks×2（真实键鼠、全屏开/关恢复、返回主菜单、R 重开、性能）；无新音频/美术素材；settings.cfg 只在测试/探针清理，正式音乐/音效仍待用户提供 |
| 5 格物品栏 / 商店 9 项 / F 金币交付（D-025，D-026 延续） | 单测与真实窗口双覆盖：`m5_inventory_test` 覆盖初始 5 空/选格/自动选槽/不堆叠/信号、商店 9 项与购买规则、三类 E 拾取、收获物品化、左键全规则、Q 丢弃与 ItemPickup、F 金币交付、旧 API 清理；`m5_hud_test` 覆盖 HUD 5 格/ItemInfo/Controls/暂停中购买；`m5_tutorial_test` 覆盖 F 金币交付与组 0→1 信号；真实窗口探针 121 checks / 0 failed（D-026） |
| 物品栏满格 / 核心消耗 / 自动选槽回归（D-025/D-026） | 满格：E 拾取（含 boss_core）/收获/非步枪购买拒绝且实体/作物/金币不变；步枪购买即使原 5 格全满也可买；自动选槽：选中槽被使用/丢弃/交付/消耗变空 → 从该槽起 +1 循环找最近非空槽，全空停留原槽；boss_core 被 F 交付后自动选下一非空槽；`m5_inventory_test` / `m3_economy_test` / `m4_ritual_test` / `m5_tutorial_test` 覆盖 |
| 阶段/解锁/通关流程回归（D-023/D-025/D-026） | `guide_met` 首次 E 置位、`guide_auto_shown` 不重置；组 0→1 仅由 `RunState.mushroom_delivered()` 触发；卖核心不清解锁/阶段；D-026 击败不弹结算但生成 1 个 boss_core 掉落+新 toast，交付前 E 不结算，F 交付立即 `ResultPanel.open`（boss_result_shown、! 熄灭、组 4 已读、不折金币），ESC 后 E 重看/重开；`--guide-group=4` 不生成核心、E 不再结算；`reset_run` 重置规则；`m5_tutorial_test` / `m5_run_flow_test` / `m4_*` 覆盖 |
| 旧称/旧设定/旧文档残留（D-023/D-024/D-025/D-026/D-027/D-028/D-029/D-030/D-031/D-032/D-033） | 现行文档与玩家可见文本统一 **基础核心 / 强化核心 / 霸主核心 / 自动售货机 / 喷壶 / 物品栏**；现行文档不再描述旧物品栏、旧交付面板、旧 HUD、旧键位、旧 API、旧 14 项、3 项 Fallback、ViewModel 仅工具、旧阶段 4 结算与旧击败 toast、旧 Level01 坐标/售货机 -63.4°、旧“MainMenu/PauseMenu 未做/待 M5”“M4 未开始”口径、旧 Boss 拍地/二阶段随机交替/地刺跳跃免疫/孢子 5.0/旧二阶段 toast/18 条署名（D-030 取代）、旧 13 句台词与旧商品描述（D-031 取代）、旧缺水 ×1.5/12.5s/water_penalty_applied、旧“Pest 灰盒红球/P1 永久取消”与旧 19 条 Credits（D-032 取代）、旧草叉/手枪商店描述、旧水肥成功文本、旧肥料 +15 品质/最多 2 次/care 95/100、旧肥料提示与阿豆组 1 第 3 句、旧田地中心/玩家侧核心落点（D-033 取代）；旧称只留在 DECISIONS 旧条目与带 `D-025`/`D-026`/`D-027`/`D-028`/`D-029`/`D-030`/`D-031`/`D-032`/`D-033`/`历史标注` 的取代关系段；`m5_tutorial_test` 逐行扫描 9 份现行文档与生产脚本（D-033 旧文本/旧肥料/旧落点加入生产脚本/场景扫描）；`m5_hud_test` 扫描 HUD/ItemIcon3D/ShopPanel 无旧标识符/旧文案 |
| HUD 5 格 / `ItemInfo` / 操作行 / 3D 图标回归（D-025/D-026） | `m5_hud_test` 覆盖 HUD 节点/布局、槽位与角标、`ItemIcon3D` 15 配置（全部模型路径、四个新模型、fallback 符号仅缺失 override 显示、5 视口上限、一次性 UPDATE_ONCE）、只读 API、暂停中购买即时刷新、新击败 toast 单行宽高、旧 HUD 清理；`arch_layers_test` 守 ViewModel 15 配置实切与 HUD boss_core 图标接线；1920×1080 与 1280×720 实拍自查 |
| 新素材 AABB 差异极大与许可（D-025/D-026/D-030/D-032） | D-026：Gem 原始 AABB≈22 万、Jewel≈5.75m、Mushrooms≈0.64m、GemGreen≈0.0056m；Mushroom/CorePickup 世界归一 0.42/0.32(×1.3=0.416)m，ItemPickup 0.38–0.42m，ViewModel normalize 0.10–0.19；四件均未修改模型、仅缩放/朝向；Gem/Jewel/Mushrooms 为 CC-BY 3.0 必须署名、GemGreen（Quaternius，SOURCE 无 [CC-BY]）为 CC0 礼节署名；`Vending Machine` 原为未接入候选；**D-027 已接入并登记 CREDITS/必须署名（J-Toastie，CC-BY 3.0）**；**D-030：Antler 仅地刺视觉（CC-BY 3.0 必须署名，probe 424 tris、原始 AABB 22.29×40.71×21.08m → 归一 1.2m；缺失不生成 Antler、无 SCRIPT ERROR）**；**D-032：Ladybug 仅害虫世界视觉（Poly by Google，CC-BY 3.0 必须署名，SOURCE 第 12 行；probe 760 tris/2 surfaces/2 材质/1 贴图 ladyBugTxt/0 动画/原始 AABB 1.398×0.519×1.251m；合并 AABB 最长边归一 0.30m、三轴居中；旧红球 fallback；Credits 当前 20 条，第 19 Antler、第 20 Ladybug）**；D-028 对其它新美术的永久取消不变，Ladybug 为单项例外 |
| 真实窗口/CLI 验收（D-026/D-027/D-028/D-029/D-030/D-031/D-032/D-033） | **D-033 探针 `Tests/_tmp/d033_probe`（不入 git）1280×720 / 1920×1080 各 156 checks / 0 failed**（真实键鼠商店文本/购买/锁定/步枪规则；普通地块 `浇水成功！`/`水量已够（1/1）`；`施肥成功！`/`肥 1/1`/`施肥已达上限（1/1）` 不消耗；南瓜 `品质 80，价值 112 金`；直接收获 45/75/82/112；普通怪死亡位置核心 166、混种 438；Boss 仪式文案不变；Boss 空中死亡霸主核心落在死亡 xz 地面 0.35、value/ammo=-1、真实 E 拾取；二阶段召唤精英无掉落；阿豆新句；HUD 肥料提示；Credits 20 条；HUD 布局/节点数不变）；D-032 回归 `d032_growth_probe` 各 118 checks / 0 failed；D-031 回归 `d031_text_probe` 各 134 checks / 0 failed（已更新新描述/新句）；D-030 回归 `d030_boss_probe` 各 242 checks / 0 failed（D-033 新增加霸主核心死亡位置断言）；D-029 探针各 89 checks / 0 failed（历史标注）；日志均仅证书白名单噪声、0 SCRIPT ERROR；旧 D-028 探针各 146 checks（布局基线）、D-027 29、D-026 121、D-025 114 checks/0 failed 均保留历史；`--shot` 旧 D-026/D-028 无 -Scene 命令仍自动进 Level01；用户实机试玩待办 |
| 范围/数值被擅自改动 | 设计变更须用户明确授权并记入 DECISIONS（D-015/D-017/D-018/D-019/D-025/D-026/D-027/D-028/D-029 先例）；标题/工程名/目录名不改；D-025 只改库存/交付/HUD/素材，D-026 只改新素材/霸主核心通关/手持/图标/DevTools，D-027 只改 ShopTerminal 外观/模型/许可，D-028 只改用户布局/售货机朝向/plot_id 并永久取消环境套件，D-029 只加游戏外壳/音频总线/设置、关闭 M4 缩减范围，D-030 只改 Boss 招式/视觉/Antler 地刺/孢子提速/怪物近战垂直容差/HUD 字幕/Credits，D-031 只改 9 项商品描述/步枪价格展示文本与 `GROUP_LINES` 文本，D-032 只加成长硬暂停（GROWING 水/虫门槛、删除 ×1.5）+ Ladybug 害虫视觉 + Credits 20，D-033 只改两项商店描述、普通地块水肥成功文本、肥料一次性 +30（care 仍 80、不改品质基础公式/倍率）与核心死亡位置落点，未改价格、成长总时长/发芽/窗口/预警、水需求/冷却、虫率/数量、血量/伤害/评级/购买规则等数值；D-030 仅新增震地 50、地刺 15 等拍板数值；**D-033 后肥料（10 金/每株 1 次/最终售价或核心价值 +30）已按用户口径定稿，D-019 肥料旧待调参项关闭** |
| 素材许可踩坑 | 只收 CC0 / CC-BY，逐文件登记，原包留档 `Assets/_inbox/`（二进制不入 git，见 D-003） |

## 8. 汇报与提交节奏

每个里程碑：`check` PASS → 截图 → commit（`feat(m1): ...` / `art(m3): ...` / `fix(...)`）→ 中文四问汇报
（做了什么 / 现在能否玩 / 下一步 / 需要用户做什么）。玩法或范围变更必须先问用户。

**下一步（2026-12-16，D-033 后）**：
1. 用户实机试玩 D-033（`dev.ps1 run`）：自动售货机确认 S01 草叉 `可以用来对付害虫，也可以用来对付作物` 与 S06 手枪 `七步之内，枪又准又快`；普通地块浇水/施肥确认 `浇水成功！` / `施肥成功！`，第 2 次施肥 `施肥已达上限（1/1）` 不消耗、HUD `肥 1/1`；成熟南瓜施肥后 `品质 80，价值 112 金`，胡萝卜 45/75、南瓜 82/112，普通核心 136/166、混种核心 408/438、霸主核心 -1；普通怪/Boss 核心落在死亡位置（不落田地中心/旧玩家侧），Boss 空中死亡也落地；二阶段召唤精英无掉落；阿豆组 1 第 3 句与肥料提示新文本；同轮复核 D-032 成长暂停/Ladybug、D-031 其余文案、D-030 Boss、D-029 外壳/设置、D-028 布局/售货机朝向、D-026/D-025/D-023/D-019 其余玩法与占位 SFX；确认是否补喷壶购买提示。
2. D-033 验收记录已收尾：断言 10005（分项见 [TECH_SPEC.md](TECH_SPEC.md) §8；m2_growth 198、m2_plot 303、m3_economy 541、m3_coplant 510、m4_ritual 113、m4_boss 324、m5_tutorial 1859、m5_inventory 1962、arch_layers 993 等）、`d033_probe` 各 156 checks / 0 failed（1280×720 与 1920×1080）、D-032 回归各 118 checks / 0 failed、D-031 回归各 134 checks / 0 failed、D-030 回归各 242 checks / 0 failed、5 张 `m5_d033_*` 截图、D-033 feat/test/docs 提交哈希（`c8887aa`/`ed4652a`/docs 收尾）见 HANDOFF 文末；D-025 `26d9f89`、D-026、D-027、D-028、D-029、D-030、D-031、D-032、D-033 均在本地，GitHub 推送待用户自行处理（不 force push）。
3. **M4 已按缩减范围关闭（D-029）**：D-028 布局保留；光照/雾/后处理跳过（不做）；环境套件/HDRI 永久取消，不再有环境 Art Pass。后续 M5：正式音乐/音效素材（待用户提供并登记）、NPC 动画、喷壶购买提示是否补（用户另决）等；M6 包装与 Release 仍待做（本轮未开始）。
4. 素材：环境套件/HDRI/其它新美术导入永久取消（D-028）；`Vending Machine` 已由 D-027 接入并登记；D-030 只接入用户已下载的 Antler（仅地刺视觉，CC-BY 3.0）；**D-032 只接入用户新下载并明确要求的 Ladybug（仅害虫世界视觉，CC-BY 3.0，D-028 单项例外）并使当前 Credits 20 条（第 20 Ladybug）；D-033 无新素材/字体/音频，Credits 仍 20 条不变**；正式音乐/音效素材未接入（Music 留空），由用户后续提供；**D-033 已按用户口径把肥料定为 10 金/每株 1 次/最终售价或核心价值 +30（取代 D-019 +15 品质/2 次），旧肥料待调参项关闭**；D-030 补充文案/时长（`SPIKE_WARNING_TEXT`、Antler yaw/时长）可按实拍微调并同步测试/文档；D-032 Ladybug 尺寸/朝向若需微调只在视觉层（`PestVisual.TARGET_SIZE`/视觉 yaw）并同步测试/文档，不得改 Pest.gd 逻辑/旧红球语义；D-026 图标/手持与 D-028 售货机朝向参数按需微调（朝向当前锁定 180°，不回改 -63.4）。
5. 下一步决策编号 **D-034**（待用户任务：M6 打包/音频/动画/手感等；是否补喷壶购买提示仍待用户决定）；D-033 收尾后不要擅自重摆布局、改机制、扩美术导入或开工 M6/M5 大改，先等用户试玩反馈与任务。
