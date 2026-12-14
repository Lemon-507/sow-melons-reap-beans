# 垂直切片计划（VS_PLAN）

> 项目：Sow Melons, Reap Beans! — 作品集 / 求职展示用垂直切片（Godot 4.8）
> 更新：2026-12-14（D-022 后） · 依据：旧仓 `D:\GameDev\sow-melons\docs\VSLICE_BOOTSTRAP.md`（只读）
> 相关：[TECH_SPEC.md](TECH_SPEC.md)（技术规格）· [DECISIONS.md](DECISIONS.md)（决策编号）

## 1. 定位与范围

**一句话**：在 Godot 4.8 上把旧仓 v0.5.0 的 1 关核心循环忠实移植进新工程，只替换美术、补简单 UI 与音效，
做成可玩、可录屏、可展示的垂直切片。

- **是**：作品集 / 求职展示；完整可玩闭环 + 成套美术 + 简单 UI + 音效 + 工程与许可文档。
- **不是**：完整游戏、商业发行、第 2 关、剧情、存档、联机、局外成长、新武器 / 新作物。

**红线（不随里程碑改变）**：
1. **玩法零改动**：金币 / 价格 / 生长 / 品质 / 血量 / 伤害 / 评级等所有数值与判定不得改；
   表现层（动画 / 音频）不得反过来推进逻辑状态。
2. **范围零扩张**：不加关卡 / 剧情 / 存档 / 联机 / 新内容；任何扩范围先问用户。
3. **素材只收 CC0 或明确 CC-BY**：禁止 NC / ND / 来源不明；逐文件登记 `Assets/Licenses/CREDITS.md`。
4. **不联网下载素材**（用户浏览器下载到 `Assets/_inbox/`）；不打开 GUI 编辑器；旧仓只读。

## 2. 里程碑总览

| 里程碑 | 目标 | 时间盒 | 状态 |
|---|---|---|---|
| M0 基建 | 工程骨架、固定引擎、`dev.ps1` / `build_exe.ps1`、git 基线 | 0.5–1 天 | ✅ 完成 |
| M1 玩法移植 | 逻辑 / 资源 / 测试 / 灰盒关卡按 v0.5.0 移植 | 1–2 天 | ✅ 完成（commit `4790c96`） |
| M2 美术管线 Spike | 四件套验证管线（1 枪 viewmodel + 胡萝卜 4 阶段 + 1 萝卜怪 + 1 VFX + 1 音效）+ 逻辑/视觉/碰撞三层拆分（D-008） | 2–4 天 | ✅ 完成（2026-12-13）：四件套 4/4 + 音效接入、试玩反馈已修；**风格已冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 工具 / 作物 / 怪物 / 霸主南瓜 / 环境 / UI 成套资产 + 登记；**含 D-015 / D-019 玩法改版与 D-021 教程/NPC、D-022 物品栏/交付** | 1–2 周 | 🚧 进行中：D-015 改版（武器链草叉→手枪→步枪、删霰弹枪/肉瓜/瓜怪、蘑菇经济、步枪核心门槛）；武器/霸主南瓜/普通南瓜/宇航员/飞船资产已接入；D-017 武器调优；D-018 蘑菇避障+E 键采集；D-019 南瓜/套种/强化萝卜怪/强化核心；D-020 模型朝向修正；D-021 新手教程（坠毁飞船+阿豆）与阿豆接管回收站；**D-022 物品栏（Tab）与选择性交付（F 打开交付面板；修改 D-021 一键交付）**（2026-12-14 完成，14/14 PASS、1589 断言）；环境套件暂缓 |
| M4 场景 Art Pass | 灰盒坐标 → 美术布局，光照 / 雾 / 后处理 / HDRI | 3–5 天 | ⏳ 未开始 |
| M5 体验打磨 | 动画 / VFX / 音频接入、武器手感、菜单 / Credits；**D-021 新手教程 / D-022 物品栏与交付** | 3–5 天 | 🚧 渐进中：D-021 新手教程（自动开场/主题对话/动态建议）与 D-022 物品栏/选择性交付已落地；NPC 动画仅预留；自动保留按钮以后再加；其余打磨、MainMenu/PauseMenu、Credits 未开始 |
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
   掩体 / 高台 / 回收站 / 商店；**回收站为 M1 当时状态，D-021 已移除，现由阿豆接管交付**）、`m1_spawn_view.png`（出生第一视角）、`m1_interact_plot.png`（交互提示）。
5. 完整玩法闭环由 `m3_loop`（端到端经济）、`m4_ritual` / `m4_boss`（仪式 + 两阶段 BOSS）、
   `m5_run_flow`（reset / 失败结算）覆盖。
6. 待用户实机手感试玩：`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run`（数值 / 判定未改，风险低）。

**测试结果**：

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

**当前状态**：M2 已完成并冻结风格；M3/M5 进行中——D-015 玩法改版、D-017 武器调参、D-018 蘑菇刷新避障与 E 键采集、**D-019 南瓜/套种/强化萝卜怪/强化核心**、D-020 模型朝向修正、D-021 新手教程（坠毁飞船+阿豆）与阿豆接管回收站、**D-022 物品栏（Tab）与选择性交付（F 打开交付面板；修改 D-021 的一键交付）**均已完成并回归全绿（**14/14 PASS、1589 断言**）；武器链/霸主南瓜/普通南瓜/宇航员/飞船资产已接入；环境套件按用户要求暂缓；下一步：用户改文案/试玩（D-022 物品栏/交付）→ M4 Art Pass（用户亲手布局/重摆）。

## 5. M1 移植映射表（与 BOOTSTRAP §3.1 对应）

| 旧仓（`Scripts/` 等，只读参考） | 新工程 | 说明 |
|---|---|---|
| `Scripts/world/crop_data.gd` | `Scripts/systems/CropData.gd` | 原样 |
| `Scripts/world/crop_growth.gd` | `Scripts/systems/CropGrowth.gd` | 原样，一行不改（纯 RefCounted 状态机） |
| `Scripts/autoload/dev_tools.gd` | `Scripts/autoload/DevTools.gd` | 保留截图 / 自动验收协议 |
| `Scripts/autoload/run_state.gd` | `Scripts/autoload/RunState.gd` | 原样；数值常量保留 |
| `Scripts/autoload/sfx.gd` | `Scripts/autoload/Sfx.gd` | 保持旧实现；wav 路径改 `Assets/Audio/SFX/`（D-007） |
| `Scripts/player/interaction_component.gd` | `Scripts/player/InteractionComponent.gd` | 原样 |
| `Scripts/player/player_controller.gd` | `Scripts/player/PlayerController.gd` | 原样（手感参数不动） |
| `Scripts/player/player_tool.gd` | `Scripts/player/PlayerTool.gd` | 逻辑原样 |
| `Scripts/world/{interactable,plot,boss_plot,monster,boss,pest,spore_projectile,core_pickup,recycle_station,shop_terminal}.gd` | `Scripts/world/{Interactable,Plot,BossPlot,Monster,Boss,Pest,SporeProjectile,CorePickup,ShopTerminal}.gd`（D-021 删除 RecycleStation，由 GuideNPC 接管） | M1 时逻辑原样；D-015/D-019/D-021 有改版；程序化几何暂留 |
| `Scripts/ui/{hud,shop_panel,result_panel}.gd` | `Scripts/ui/{HUD,ShopPanel,ResultPanel}.gd` | 字段名保留，节点路径适配 |
| `Scenes/World/level_01.tscn` | `Scenes/World/Level01.tscn` | 灰盒关卡重建（坐标照抄） |
| `Scenes/Player/player_fp.tscn` | `Scenes/Player/Player.tscn` | 旧结构（胶囊 + 头 + 相机） |
| `Scenes/Props/*.tscn` | `Scenes/Props/<PascalCase>.tscn` | 灰盒 primitive |
| `Scenes/UI/*.tscn` | `Scenes/UI/<PascalCase>.tscn` | 灰盒 UI |
| `Resources/Crops/{bean,melon}.tres` | 现为 `carrot.tres` + `pumpkin.tres` | M1 原样移植；D-015 删 melon；D-019 改名 bean→carrot 并新增南瓜（数值见 D-019） |
| `Tests/*.gd` `*.tscn`（10 个）+ `boss_test_player.gd` | `Tests/`（现 14 个测试） | 文件名保持旧小写，仅改 preload 路径（D-005）；新增 `arch_layers_test`、`m3_coplant_test`、`m5_tutorial_test`、`m5_inventory_test` |

## 6. M2–M6 验收要点

- **M2（已完成 2026-12-13）**：四件套跑通 GLB 导入规范 / 动画命名 / 材质与贴图预算 / 许可登记；按 D-008 完成
  「逻辑实例 / Visual 子场景 / 碰撞」三层拆分与 `VisualController` 信号桥（脚手架已落地：
  `Scripts/view/VisualController.gd` + `PlotVisual` + `Tests/arch_layers_test`，契约见
  [`docs/ARCH_LAYERS.md`](ARCH_LAYERS.md)）；产出 `docs/ART_BIBLE.md`、
  `docs/ART_PIPELINE.md` 与灰盒 vs 美术对比截图；本阶段结束前**冻结风格**。
  下载清单、到货状态与候选来源见 [`docs/ASSET_LIST.md`](ASSET_LIST.md)（用户浏览器下载 → `Assets/_inbox/<pack名>/` + `SOURCE.txt`）。
- **M3**：玩家 4 工具 viewmodel、胡萝卜 / 南瓜双作物 + 套种混种体、萝卜怪 / 强化萝卜怪、害虫、霸主南瓜、环境套件、地块 / 道具、UI 美术；逐类截图 + 60 FPS 预算内。**D-019 已落地**：胡萝卜/南瓜/套种/强化怪/强化核心/普通核心/商店与提示文案；**D-021 已落地**：坠毁飞船「瓜豆号」+ NPC 阿豆 + 新手教程 + 阿豆接管回收站；**D-022 已落地**：物品栏（Tab 只读查看）+ 选择性交付（F/对话「交付物品」→ 逐条勾选核心/蘑菇、默认不勾、最低价值消耗；测试 14/14、1589 断言）；环境套件待用户下载；普通南瓜（Quaternius）、Astronaut、Spaceship 已接入。
- **M4**：灰盒坐标转美术布局（碰撞体尺寸 / 位置不变 → 玩法判定不变；**布局由用户亲手设计，D-009**，
  AI 负责 `check` + 14 测试回归 + 截图）；D-021 的 GuideNPC/CrashedShip 默认摆位待用户重摆；光照 / 雾 / 后处理 / HDRI；回归测试全绿。
- **M5**：动画 / VFX / 音频全接入、武器手感（克制）、菜单 / 暂停 / 设置 / 操作说明 / Credits；**D-021 新手教程 / D-022 物品栏与交付已落地**（文案草案待用户改；NPC 动画仅预留；自动保留按钮以后再加）；
  试玩三问 + 60 FPS + 0 错误。MainMenu/PauseMenu 未做；HUD 目标线不做。
- **M6**：`SowMelons-win64-v1.0.0-demo.zip` 干净机器解压即玩；README / CREDITS 完整；
  30–60 秒 GIF + 4–6 张截图；GitHub Release（或 itch.io）。

## 7. 风险与对策（摘要）

| 风险 | 对策 |
|---|---|
| 公共素材风格不统一（最致命） | M2 只选 1 套主风格 + 统一色板 / 光照；不为单件素材破坏风格，宁可换件 |
| 没有 FPS 手臂 / 作物 4 阶段 / BOSS 模型 | 默认枪-only viewmodel；缩放 / 换材质 / 节点组合出阶段；BOSS 用大型怪物 + 程序化动作 |
| 引擎被 Steam 自动升级 | 工程内固定 4.8 便携版 + 每次运行版本校验（D-002） |
| 移植后数值漂移 / 改版回归 | 旧仓 10 测试 + `arch_layers_test` + `m3_coplant_test` + `m5_tutorial_test` + `m5_inventory_test` 共 14 个为硬门槛：M1 当时 10/10 全绿（57/57 逐字节一致）；D-015/D-017/D-018/D-019/D-020/D-021/D-022 后当前 14/14 PASS、1589 断言；M3 / M4 每次回归 |
| 教程自动开场挡住自动化 | headless（check/测试）与 `--shot` 默认跳过；`--tutorial`/`-Tutorial` 强制；`m5_tutorial_test` 验证两路径 |
| 物品栏/交付与其它面板叠开 / 删错核心 | InventoryPanel 拒绝 paused/其它面板打开；对话/商店守卫；首帧保护；行保留原数组索引，按原索引删除；`m5_inventory_test` 覆盖索引映射、互斥、真实输入探针 |
| 范围/数值被擅自改动 | 设计变更须用户明确授权并记入 DECISIONS（D-015/D-017/D-018/D-019 先例）；标题/工程名/目录名不改；D-019 中肥料数值标注为待试玩调参项 |
| 素材许可踩坑 | 只收 CC0 / CC-BY，逐文件登记，原包留档 `Assets/_inbox/`（二进制不入 git，见 D-003） |

## 8. 汇报与提交节奏

每个里程碑：`check` PASS → 截图 → commit（`feat(m1): ...` / `art(m3): ...` / `fix(...)`）→ 中文四问汇报
（做了什么 / 现在能否玩 / 下一步 / 需要用户做什么）。玩法或范围变更必须先问用户。
