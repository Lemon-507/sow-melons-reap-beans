# 垂直切片计划（VS_PLAN）

> 项目：Sow Melons, Reap Beans! — 作品集 / 求职展示用垂直切片（Godot 4.8）
> 更新：2026-12-14（D-024 后） · 依据：旧仓 `D:\GameDev\sow-melons\docs\VSLICE_BOOTSTRAP.md`（只读）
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
| M3 资产量产 | 工具 / 作物 / 怪物 / 霸主南瓜 / 环境 / UI 成套资产 + 登记；**含 D-015 / D-019 玩法改版与 D-021 阿豆、D-022 物品栏/交付、D-023 气泡阶段对话/解锁/延后结算、D-024 HUD 界面优化** | 1–2 周 | 🚧 进行中：D-015 改版（武器链草叉→手枪→步枪、删霰弹枪/肉瓜/瓜怪、蘑菇经济、步枪核心门槛）；武器/霸主南瓜/普通南瓜/宇航员/飞船资产已接入；D-017 武器调优；D-018 蘑菇避障+E 键采集；D-019 南瓜/套种/强化萝卜怪/强化核心；D-020 模型朝向修正；D-021 阿豆（坠毁飞船+NPC）接管交付；D-022 物品栏（Tab）与选择性交付（F 打开交付面板）；D-023 阿豆 2D 气泡阶段对话（4 阶段 5 组）+ 自动售货机种子解锁 + 通关延后结算；**D-024 HUD 界面优化（工具快捷栏 / 单槽种子栏 / 基础操作行 / 3D 微缩图标）**（2026-12-14；15/15 PASS、3448 断言；6 张截图 `m3_d024_hud_*`）；环境套件暂缓 |
| M4 场景 Art Pass | 灰盒坐标 → 美术布局，光照 / 雾 / 后处理 / HDRI | 3–5 天 | ⏳ 未开始 |
| M5 体验打磨 | 动画 / VFX / 音频接入、武器手感、菜单 / Credits；**D-021 阿豆 / D-022 物品栏与交付 / D-023 气泡对话 / D-024 HUD 优化** | 3–5 天 | 🚧 渐进中：D-021 阿豆、D-022 物品栏/选择性交付、D-023 2D 气泡/解锁/通关延后结算、**D-024 HUD 优化与基础操作行（Q5 关闭）**已落地；NPC 动画待定；自动保留按钮以后再加；其余打磨、MainMenu/PauseMenu、Credits 未开始 |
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
   掩体 / 高台 / 交付点 / 自动售货机；**为 M1 当时灰盒状态，D-021 起交付由阿豆接管，D-023 起交付入口为阿豆旁 F**）、`m1_spawn_view.png`（出生第一视角）、`m1_interact_plot.png`（交互提示）。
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

**当前状态**：M2 已完成并冻结风格；M3/M5 进行中——D-015 玩法改版、D-017 武器调参、D-018 蘑菇刷新避障与 E 键采集、**D-019 南瓜/套种/强化萝卜怪/强化核心**、D-020 模型朝向修正、D-021 阿豆（坠毁飞船+NPC）与接管交付、**D-022 物品栏（Tab）与选择性交付（F 打开交付面板）**、**D-023 阿豆 2D 气泡阶段对话（4 阶段 5 组）/ 自动售货机种子解锁 / 通关延后结算**、**D-024 HUD 界面优化（工具快捷栏 / 单槽种子栏 / 基础操作行 / 3D 微缩图标）**均已完成并回归全绿（**15/15 PASS、3448 断言**；分项见 [TECH_SPEC.md](TECH_SPEC.md) §8）；武器链/霸主南瓜/普通南瓜/宇航员/飞船资产已接入；环境套件按用户要求暂缓；下一步：用户试玩 D-024（HUD/工具栏/种子栏/操作行）→ M4 Art Pass（用户亲手布局/重摆）。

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
| `Scripts/ui/{hud,shop_panel,result_panel}.gd` | `Scripts/ui/{HUD,ShopPanel,ResultPanel}.gd` | 字段名保留，节点路径适配；HUD 布局按 D-024 改版（工具快捷栏/单槽种子栏/基础操作行） |
| `Scenes/World/level_01.tscn` | `Scenes/World/Level01.tscn` | 灰盒关卡重建（坐标照抄） |
| `Scenes/Player/player_fp.tscn` | `Scenes/Player/Player.tscn` | 旧结构（胶囊 + 头 + 相机） |
| `Scenes/Props/*.tscn` | `Scenes/Props/<PascalCase>.tscn` | 灰盒 primitive |
| `Scenes/UI/*.tscn` | `Scenes/UI/<PascalCase>.tscn` | 灰盒 UI |
| `Resources/Crops/{bean,melon}.tres` | 现为 `carrot.tres` + `pumpkin.tres` | M1 原样移植；D-015 删 melon；D-019 改名 bean→carrot 并新增南瓜（数值见 D-019） |
| `Tests/*.gd` `*.tscn`（10 个）+ `boss_test_player.gd` | `Tests/`（现 15 个测试） | 文件名保持旧小写，仅改 preload 路径（D-005）；新增 `arch_layers_test`、`m3_coplant_test`、`m5_tutorial_test`（D-023 重写）、`m5_inventory_test`、`m5_hud_test`（D-024） |

D-021～D-024 新增（非旧仓映射）：`Scripts/world/GuideNPC.gd`、`Scenes/Props/GuideNPC.tscn` 与 `CrashedShip`、`Scripts/ui/SpeechBubble.gd`、`Scenes/UI/SpeechBubble.tscn`、`Scripts/ui/InventoryPanel.gd`、`Scenes/UI/InventoryPanel.tscn`、`Scripts/ui/ItemIcon3D.gd`（D-024 3D 微缩图标，无独立 `.tscn`）、`Scripts/systems/TutorialDialogue.gd`（D-023 5 组数据）、`Tests/{m3_coplant_test,m5_tutorial_test,m5_inventory_test,m5_hud_test,arch_layers_test}`；旧对话面板相关文件已删除（D-023）。

## 6. M2–M6 验收要点

- **M2（已完成 2026-12-13）**：四件套跑通 GLB 导入规范 / 动画命名 / 材质与贴图预算 / 许可登记；按 D-008 完成
  「逻辑实例 / Visual 子场景 / 碰撞」三层拆分与 `VisualController` 信号桥（脚手架已落地：
  `Scripts/view/VisualController.gd` + `PlotVisual` + `Tests/arch_layers_test`，契约见
  [`docs/ARCH_LAYERS.md`](ARCH_LAYERS.md)）；产出 `docs/ART_BIBLE.md`、
  `docs/ART_PIPELINE.md` 与灰盒 vs 美术对比截图；本阶段结束前**冻结风格**。
  下载清单、到货状态与候选来源见 [`docs/ASSET_LIST.md`](ASSET_LIST.md)（用户浏览器下载 → `Assets/_inbox/<pack名>/` + `SOURCE.txt`）。
- **M3**：玩家 4 工具 viewmodel、胡萝卜 / 南瓜双作物 + 套种混种体、萝卜怪 / 强化萝卜怪、害虫、霸主南瓜、环境套件、地块 / 道具、UI 美术；逐类截图 + 60 FPS 预算内。**D-019 已落地**：胡萝卜/南瓜/套种/强化怪/强化核心/基础核心/自动售货机与提示文案；**D-021 已落地**：坠毁飞船「瓜豆号」+ NPC 阿豆 + 接管交付；**D-022 已落地**：物品栏（Tab 只读查看）+ 选择性交付（F 打开交付面板 → 逐条勾选核心/蘑菇、默认不勾、最低价值消耗）；**D-023 已落地**：阿豆 2D 头顶气泡阶段对话（4 阶段 5 组、按 E 翻页循环、不暂停、首次自动显示、「!」）、自动售货机种子解锁（基础核心→南瓜种子、强化核心→霸主种子）、通关延后结算（击败霸主南瓜不弹结算 → 回阿豆按 E 最后一句 → 再按 E 结算）；**D-024 已落地**：HUD 改版（HP 左上 232×30 与 `BossBar` 留 8px 间隙、用时、Debug F3；底部 4 格工具快捷栏 + 基础操作行 + Prompt 顶 -172/底 -142；右侧单槽种子栏贴右 16 + 条件性 Q 提示；旧底部种子信息行删除改由 Tab 查看；`ItemIcon3D` 3D 微缩图标；`RunState.tools_changed()`/买种自动选中；`SpeechBubble` 底部预留 184）；测试 15/15、3448 断言；环境套件待用户下载；普通南瓜（Quaternius）、Astronaut、Spaceship 已接入。
- **M4**：灰盒坐标转美术布局（碰撞体尺寸 / 位置不变 → 玩法判定不变；**布局由用户亲手设计，D-009**，
  AI 负责 `check` + 15 测试回归 + 截图）；D-021 的 GuideNPC/CrashedShip 默认摆位待用户重摆；光照 / 雾 / 后处理 / HDRI；回归测试全绿。
- **M5**：动画 / VFX / 音频全接入、武器手感（克制）、菜单 / 暂停 / 设置 / 操作说明 / Credits；**D-021 阿豆 / D-022 物品栏与交付 / D-023 气泡对话 / D-024 HUD 优化已落地**（台词已按 D-023 定稿；NPC 动画待定；自动保留按钮以后再加；**基础操作行已随 D-024 完成，Q5 关闭**）；
  试玩三问 + 60 FPS + 0 错误。MainMenu/PauseMenu 未做；HUD 目标线不做。
- **M6**：`SowMelons-win64-v1.0.0-demo.zip` 干净机器解压即玩；README / CREDITS 完整；
  30–60 秒 GIF + 4–6 张截图；GitHub Release（或 itch.io）。

### 6.1 D-023 验收摘要（2026-12-14）

- **摘要**：① 阿豆对话从暂停式对话面板改为 2D 头顶投影气泡（4 阶段 5 组台词，E 翻页/组内循环/不暂停/不切鼠标/首次自动显示/「!」）；② 自动售货机南瓜种子（←基础核心）与霸主种子（←强化核心）解锁制，锁定商品灰显禁用 + 条件提示；③ 击败霸主南瓜后不立即结算，回阿豆按 E 看最后一句、再按 E 打开通关结算（ESC 后可重复）；④ 术语统一为基础核心 / 自动售货机 / 喷壶，新设定（飞船坠毁→搜集能源→科研计划→基础核心/南瓜/套种/强化核心→霸主种子不在计划内→击败霸主南瓜→能源够了回家）取代旧设定；⑤ 旧对话面板/旧菜单/旧开场/旧术语清理，`SpeechBubble` 加入 Level01，F 为唯一交付入口。
- **验收命令**：`dev.ps1 check` PASS；全量 14 个测试 `-Scene res://Tests/<name>.tscn -Frames 900 -NoImport`；真实窗口 `dev.ps1 run`（约 0.75s 自动显示；出生视角阿豆在画面左侧外，转向阿豆看到气泡；背对 E 不跳句）；截图 `dev.ps1 shot ...`（自动显示保护默认开；**拍气泡统一 `-Yaw 58` 面向阿豆**：组 0 `-Tutorial -Yaw 58`、组 1–4 `-GuideGroup N -Interact -Yaw 58`、组 4 结算 `-GuideGroup 4 -InteractCount 2 -Yaw 58` 或 `-Result`；自动售货机 `-PlayerPos "2,1.05,14" -Interact`，解锁加 `-GuideGroup 2`/`3`；`-Tutorial` 只保证逻辑自动首显）。
- **测试与断言**：14/14 PASS、2637 断言、0 FAIL（`m5_tutorial_test` 重写 = 1058、`m5_inventory_test` = 495、`arch_layers_test` = 129；分项 m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1058、m5_inventory=495、arch_layers=129；Lead 最终全量）。
- **真实窗口验收**：visual-qa 自动窗口探针 **166 checks / 0 failed**（真实 InputEventKey E/F/Tab/Enter/ESC/R + 真实鼠标点击自动售货机购买；日志仅证书白名单噪声、0 SCRIPT ERROR；R 修复后复测；用户实机试玩待办）。
- **截图**（9 张，已落盘 `docs/images/`）：`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`（阶段 4 最后一句「按 E 结算 ▸」）、`m3_d023_result.png`（通关结算）、`m3_d023_shop_locked.png`（自动售货机锁定）、`m3_d023_shop_pumpkin_unlocked.png`（南瓜种子解锁）、`m3_d023_shop_boss_unlocked.png`（霸主种子解锁）；旧 D-021/D-022 截图 `m3_d021_*` / `m3_d022_*` 保留为历史。
- **已完成收尾**：D-023 提交已记录（`d69523f` 逻辑/UI/测试/文档同步、`49707bf` 气泡视觉/截图；docs 交接收尾为本文件所在提交）；9 张截图已落盘 `docs/images/` 且文件名与文档一致。**待办**：用户试玩验收；基础操作行已由 D-024 补上（Q5 关闭）。

### 6.2 D-024 验收摘要（2026-12-14）

- **摘要**：① HUD 改版（画布 1152×648 逻辑像素）：HP 左上（用时正上方；宽由 260 收窄为 232（x=16..248）以在 1152 宽下与 640 宽居中的 `BossBar`（x=256 起）留 8px 间隙；样式/高度/受击逻辑不变）→ 用时 → Debug（F3）；底部居中 4 格工具快捷栏（草叉/喷壶/手枪/步枪，3D 微缩图标，选中橙金、空槽永不选中、不响应鼠标）；工具栏正下方基础操作行（逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互 · 左键 使用工具 · 1-4 切换工具 · Q 切换种子 · F 施肥/交付 · Tab 物品栏`）；`Prompt` 移到工具栏上方（顶 -172 / 底 -142，避开 `AmmoInfo`）；右侧中部单槽种子栏（84×84 贴右 16、垂直略偏上；当前选中种子的 3D 模型 + `×N`，`按Q切换种子` 仅两种种子都有库存时显示；空槽/单种/两种三态；空槽 `Count` 隐藏且文本空）；旧底部种子信息行删除，基础/强化核心、蘑菇、肥料改由 Tab 物品栏查看；`AmmoInfo`/`GoldLabel`/`BossBar`/`CropInfo`/`Crosshair`/`Toast`/`HitFlash` 原位/原样（既有 `BossBar` 与 `CropInfo` 同显重叠属 D-023 既有布局、同显极少，保持原位不改）；② 新增 `Scripts/ui/ItemIcon3D.gd`（无独立 `.tscn`；透明 SubViewport 256×256 + 正交 3/4 相机 + 灯光；一次性渲染 `UPDATE_ONCE`（非 `UPDATE_ALWAYS`，不每帧重渲）+ 懒加载 + 6 SubViewport 上限 + `Fallback` 回退 + AABB（投影包围）归一；复用既有 GLB，无新素材）；③ `RunState` 新增 `tools_changed()`、买任意种子 emit `seed_changed`、买胡萝卜/南瓜种子自动选中（当前选中无库存时；霸主种子不参与），HUD 订阅后暂停面板购买即时刷新；④ `SpeechBubble` 底部预留 `BOTTOM_RESERVED` 150→184（Prompt 顶边距底 172）；⑤ DevTools/dev.ps1 新增 `--grant-tools` / `--grant-seeds=<id>:<n>,...` / `shot -Resolution <WxH>`；旧 HUD 文本清理。
- **验收命令**：`dev.ps1 check` PASS（0 project errors、1 条证书噪声）；全量 15 个测试 `-Scene res://Tests/<name>.tscn -Frames 900 -NoImport`；截图 6 张 `m3_d024_hud_*`（命令见 HANDOFF「D-024 截图命令」与 TECH_SPEC §10）。
- **测试与断言**：15/15 PASS、3448 断言、0 FAIL（分项：m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1060、m5_inventory=493、arch_layers=129、m5_hud_test=811；变化：`m5_inventory_test` 495→493、`m5_tutorial_test` 1058→1060、`m5_hud_test` 新增 811，总 2637→3448；Lead 最终全量）。
- **真实窗口验收**：D-024 探针 `Tests/_tmp/d024_window_probe`（不入 git）+ 真实窗口 1280×720：**75 checks / 0 failed**（真实按键 2/3 未拥有 toast 不切 / 1、真实 E 打开自动售货机、真实鼠标点击购买手枪/步枪/胡萝卜×2/南瓜、暂停期间 HUD 图标/高亮/种子栏/×N/Q 提示/金币立即刷新、真实 ESC 关闭、真实 Q 三次切换、真实 1–4 与 AmmoInfo（手枪 6/6、步枪 30/30）、布局不重叠、6 个图标视口且非 `UPDATE_ALWAYS`；日志仅证书噪声、0 SCRIPT ERROR）；icon-dev 组件探针 headless 275 / 真实窗口 394 checks 全过；BossBar 实拍探针 `overlap=false`；用户实机试玩待办。
- **截图**（6 张，已落盘 `docs/images/`）：`m3_d024_hud_initial.png`（1920×1080 初始：HP/用时/工具栏 1·2 图标 + 3·4 空槽/种子空槽/Prompt/操作行/金币）、`m3_d024_hud_tools.png`（1920×1080 四工具图标，槽 4 步枪橙金选中；`-GrantTools "pistol,rifle"`）、`m3_d024_hud_seeds.png`（1920×1080 两种种子库存，选中南瓜 ×1 + Q 提示）、`m3_d024_hud_seed_carrot.png`（1280×720 仅胡萝卜 ×2，无 Q 提示）、`m3_d024_hud_1280.png`（1280×720 密排：四工具 + 步枪选中 + 两种种子 + 南瓜选中 + Q 提示 + Prompt + Ammo/Gold）、`m3_d024_hud_bossbar.png`（1920×1080 BossBar 实拍：HP 条右缘 248 逻辑 / BossBar 左缘 256 逻辑，8px 间隙、不重叠；临时探针 `Tests/_tmp/d024_boss_hud_probe`，不入 git）；1920×1080 与 1280×720 实拍自查；旧截图不重拍。
- **已完成收尾**：D-024 提交已记录——`f5c5351`（feat(m3): D-024 HUD 布局重排与 3D 物品图标 —— 代码+测试/工具）、`adf7b05`（docs(m3): D-024 HUD 验收截图 —— 6 张图）、docs 交接收尾（本文件所在提交）；6 张截图已落盘 `docs/images/` 且文件名与文档一致。**待办**：用户试玩验收。

## 7. 风险与对策（摘要）

| 风险 | 对策 |
|---|---|
| 公共素材风格不统一（最致命） | M2 只选 1 套主风格 + 统一色板 / 光照；不为单件素材破坏风格，宁可换件 |
| 没有 FPS 手臂 / 作物 4 阶段 / BOSS 模型 | 默认枪-only viewmodel；缩放 / 换材质 / 节点组合出阶段；BOSS 用大型怪物 + 程序化动作 |
| 引擎被 Steam 自动升级 | 工程内固定 4.8 便携版 + 每次运行版本校验（D-002） |
| 移植后数值漂移 / 改版回归 | 旧仓 10 测试 + `arch_layers_test` + `m3_coplant_test` + `m5_tutorial_test` + `m5_inventory_test` + `m5_hud_test` 共 15 个为硬门槛：M1 当时 10/10 全绿（57/57 逐字节一致）；D-015/D-017/D-018/D-019/D-020/D-021/D-022/D-023/D-024 后当前 15/15 PASS、3448 断言；M3 / M4 每次回归 |
| 气泡自动首显挡住自动化 / 镜头遮挡 | headless（check/测试）与 `--shot` 默认跳过；`--tutorial`/`-Tutorial` 强制（逻辑首显）；拍气泡截图加 `-Yaw 58` 面向阿豆；`--guide-group`/`--interact-count` 供组 1–4 与通关结算截图；`m5_tutorial_test` 覆盖自动首显等规则；镜头遮挡只投影隐藏 / 背对 E 不跳句列入真实窗口验收 |
| 物品栏/交付与其它面板叠开 / 删错核心 | InventoryPanel 拒绝 paused/其它面板打开；与自动售货机/结算/自身互斥；首帧保护；行保留原数组索引，按原索引删除；`m5_inventory_test` 覆盖索引映射、互斥、真实输入探针（D-022 历史） |
| 阶段/解锁/通关流程回归（D-023） | `guide_met` 首次 E 置位、`guide_auto_shown` 不重置；组 0→1 仅由交付面板关闭触发；卖核心不清解锁/阶段；`BossPlot` 击败不弹结算；`ResultPanel.open()` 才置 `boss_result_shown`；`reset_run` 重置规则；`m5_tutorial_test` / `m5_run_flow_test` / `m4_*` 覆盖 |
| 旧称/旧设定残留（D-023/D-024） | 现行文档与玩家可见文本统一基础核心/自动售货机/喷壶；旧称只留在 DECISIONS 旧条目与 D-023/D-024 取代关系段；`m5_tutorial_test` 校验现行代码/文档无旧称（排除 DECISIONS 旧条目与 audits；ART_BIBLE/ART_PIPELINE 暂缓）；D-024 起现行文档不再描述旧 HUD 文本/旧节点 |
| HUD 布局/文案与 3D 图标回归（D-024） | `m5_hud_test` 覆盖 HUD 节点/布局、工具栏三态与颜色、种子栏三态/Q 提示/霸主不显示、`ItemIcon3D`（加载/回退/单次渲染/懒加载/6 上限）、暂停期间 `seed_changed`/`tools_changed` 即时刷新、买种自动选中与旧文本清理；`arch_layers_test` 守 `SpeechBubble` 非实体（D-024 未改；129 断言）；`BOTTOM_RESERVED=184` 为 SpeechBubble 代码常量/文档约定（Prompt 顶边距底 172），无单独测试；1920×1080 与 1280×720 实拍自查；旧 HUD 描述/旧节点引用在 6 份现行文档清理 |
| 范围/数值被擅自改动 | 设计变更须用户明确授权并记入 DECISIONS（D-015/D-017/D-018/D-019 先例）；标题/工程名/目录名不改；D-019 中肥料数值标注为待试玩调参项 |
| 素材许可踩坑 | 只收 CC0 / CC-BY，逐文件登记，原包留档 `Assets/_inbox/`（二进制不入 git，见 D-003） |

## 8. 汇报与提交节奏

每个里程碑：`check` PASS → 截图 → commit（`feat(m1): ...` / `art(m3): ...` / `fix(...)`）→ 中文四问汇报
（做了什么 / 现在能否玩 / 下一步 / 需要用户做什么）。玩法或范围变更必须先问用户。
