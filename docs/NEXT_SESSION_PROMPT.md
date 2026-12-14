# 新会话启动提示词（直接复制粘贴给下一个会话）

> 用途：新会话/上下文爆掉后，把下面 `---` 之间的整段内容发给新会话，即可无损续接项目。
> 本文件保存在仓库里，任何会话都可读取最新版本。

---

你是 Sow Melons 作品集垂直切片项目的执行 AI。工作区（可写、唯一根目录）：`D:\GameDev\sow-melons-reap-beans`。旧仓（只读参考/历史回归基准，禁止修改）：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。git 分支 main，当前工作区应干净。

## 第一步：先读这些文件（按顺序）
1. `docs/HANDOFF.md`（现状快照）
2. `docs/VS_PLAN.md`（里程碑/范围/当前状态）
3. `docs/TECH_SPEC.md`（工程约定/CLI 命令/测试矩阵/InputMap `inventory`）
4. `docs/DECISIONS.md`（D-001~D-022；重点：D-003 二进制不入 git、D-008 三层拆分、D-009 主场景由用户亲手设计、D-013 风格冻结、D-015 玩法改版、D-017 武器调参、D-018 蘑菇、D-019 植物改版、D-020 模型朝向、D-021 教程/NPC 阿豆、**D-022 物品栏与选择性交付**）
5. `docs/ARCH_LAYERS.md`（三层契约；GuideNPC/CrashedShip；§5.1 UI 面板）、`docs/ART_BIBLE.md`、`docs/ART_PIPELINE.md`
6. `docs/ASSET_LIST.md`（到货状态）、`docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）
7. `Assets/Licenses/CREDITS.md`（素材许可登记；D-022 未改）

然后先跑基线确认：
`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`
期望 `RESULT: PASS (0 project errors)`；再跑全量 14 个测试（命令见 TECH_SPEC §8），
期望 **14/14 PASS、1589 断言 0 FAIL**。

## 项目状态（截至 2026-12-14，D-022 后）
- 引擎：固定 Godot **4.8.stable.steam.6b1d9928d** 便携版在 `tools/engine/`（不入 git）；`dev.ps1`/`build_exe.ps1` 每次校验 4.8.*；日志噪声白名单 6 条。
- 编号现状：**D-019 = 植物改版、D-020 = 模型朝向（原记 D-019）、D-021 = 新手教程/NPC、D-022 = 物品栏与选择性交付**；旧条目原文不改。
- M0/M1/M2 已完成；M3 进行中（环境套件暂缓；M4 布局由用户亲手设计）；M5 渐进中（D-021 教程、D-022 物品栏已落地；MainMenu/PauseMenu 等未做）。
- **D-019（植物，已完成，不变）**：胡萝卜（种子 20 / 10s / 早收 45 / 萝卜怪 HP30）与南瓜（种子 30 / 15s / 永不变异 / 品质收获 65–90）；套种（15s 直接 5s 预警；20s 强化萝卜怪 HP200 / 伤害20 / 移速2.6；掉强化核心 300 基价）；普通核心 = 步枪门槛（300+1）/ 强化核心 = 霸主仪式投喂；肥料 10 金/+15 品质（上限 2）；品质倍率统一；Q 切胡萝卜↔南瓜；D-017 武器数值不变。
- **D-020 模型朝向（不变）**：Pistol yaw +90、MonsterVisual Model yaw +90、BossVisual.model_yaw_degrees=180（仅视觉包装层）。
- **D-021 教程/NPC（有效；F 交付方式被 D-022 修改）**：故事（货船「瓜豆号」/阿豆/霸主南瓜吞跃迁核心）；`TutorialDialogue.gd` 文案（草案、动态数值）；`DialoguePanel`（开场 3 页→主题菜单；E/空格/回车/左键继续；数字键 1–8；ESC/Backspace；暂停+鼠标；首帧保护；与商店/结算/物品栏互斥）；自动开场 0.75s（`RunState.guide_met` 不随 reset_run 重置；headless/`--shot` 默认跳过；`--tutorial`/dev.ps1 `-Tutorial` 强制；测试用 `allow_headless_auto_open`）；「!」Marker；GuideNPC（E 对话，F 打开交付面板）；回收站已移除；Avatar/Ship 资产与默认摆位。
- **D-022 物品栏与选择性交付（新增，修改 D-021 的“F 一键交付”）**：
  - **Tab**（InputMap `inventory`=physical_keycode 4194306）打开 `InventoryPanel` 查看模式：只读显示金币/种子（胡萝卜/南瓜/霸主）/肥料/普通核心逐条价值/强化核心逐条价值/蘑菇/装备（已拥有/当前/未拥有）/核心用途提示/可卖范围；无出售/使用/丢弃按钮；Tab/ESC/关闭按钮关闭；空状态 0/无。
  - **阿豆旁 F / 对话菜单 ⑦ 交付物品** → 交付模式：普通核心逐条一行 + 价值、强化核心逐条一行 + 价值、蘑菇一行（整组全卖/不卖）；**默认全不勾选**；价值降序显示但保留原数组索引；实时「已选：N 项 · 合计：X 金」；全选/清空/取消/确认交付；Enter 确认、ESC 取消、Tab 关闭（=取消）；空确认不关闭 + toast；确认 → `RunState.deliver_selected` → 关闭 + 恢复 + 捕获鼠标 + `Sfx.play_recycle()` + toast 明细；取消/ESC/Tab 不改数据；无可卖物不打开面板 + toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」。
  - **可卖** = 普通核心 + 强化核心 + 蘑菇；种子/肥料/霸主种子不回收。**无自动保留**（用户 Q6 以后再加）；全卖 = 全选 → 确认。
  - **RunState**：新增 `deliver_selected(normal_indices, elite_indices, sell_mushrooms)`（越界/重复/非数字忽略；原索引删除；返回 normal_count/normal_gold/elite_count/elite_gold/mushroom_count/mushroom_gold/gold/gold_after）；旧 `recycle_cores/recycle_elite_cores/sell_mushrooms` 保留；`deliver_cores_and_mushrooms` 委托新逻辑（F 不调用）；`consume_core/consume_elite_core` 改为移除**价值最低**核心（同值任取；步枪/仪式已测）。
  - **GuideNPC**：`secondary_interact()` 打开交付面板（有可卖物）或 toast（无货），返回 true（不施肥）；旧 `deliver()` 仅兼容/调试；prompt 不变「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」。
  - **DialoguePanel**：菜单 8 项（⑦交付物品在“现在该做什么”后、“再见”前；动作项非文字页）；有可卖物 → 关闭对话 → 打开交付面板（交付关闭后不自动回对话）；无货 → 留在菜单 + toast；`has_topic("deliver")=true`、`is_action_topic("deliver")=true`、`get_pages("deliver")=[]`；数字键 1–8、按钮/测试共用 `select_topic("deliver")`。
  - **TutorialDialogue 文案**（草案，用户可改）：controls 加 Tab 物品栏、F 对作物施肥/阿豆旁 F 打开交付面板勾选（默认不勾）；farming 蘑菇按 F 打开交付面板（可选择卖哪些）；cores_weapons 删除“一次卖光”，改为交付面板勾选/默认不勾/Tab 看价值/留 1 普通核心买步枪 + 留 1 强化核心做仪式/蘑菇整组；next_step “按 F 交付时别勾选要留的核心/强化核心”；bye/next_step 不再暗示一键全卖；保留动态数值与 `{占位符}`。
  - **HUD**：`get_seed_info_text()` 末尾 `[Tab] 物品栏`（截图确认 1280 宽不溢出）。
  - **互斥**：`InventoryPanel._can_open()` 拒绝 visible/paused/其它面板；对话/商店打开时 Tab 无效；物品栏打开时 `DialoguePanel.open()`/`ShopPanel.open()` 拒绝叠开；`ShopPanel.open()` 增加 paused/inventory 守卫；物品栏输入同时挂 `_input`（避免 Tab 被焦点吞掉）和 `_unhandled_input`；`_opened_frame` 首帧保护；关闭后 paused=false、mouse_mode=CAPTURED（真实窗口探针验证 0→2）。
  - **真实输入探针**：`Tests/_tmp/d022_input_probe.gd/.tscn`（不入 git）验证真实 InputEventKey Tab/F/Enter/ESC 与 mouse_mode（Tab 打开/关闭、F 打开交付不卖、Enter 空确认/全选确认、ESC 取消）。
  - **测试**：新增 `m5_inventory_test`（377 断言，第 14 个测试）；`m5_tutorial_test` 适配（518）；`m3_coplant_test` 适配（224）；其余不变；全量 **14/14 PASS、1589 断言**（m1=4、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=139、m3_coplant=224、m3_loop=27、m4_ritual=29、m4_boss=10、m4_result=12、m5_run_flow=23、m5_tutorial=518、m5_inventory=377、arch_layers=89）。
- 资产：无新增（D-022 未改 CREDITS）：Pistol / Assault_Rifle / Pitchfork / WateringCan / Carrot / CarrotCharacter / Pumpkin（CreativeTrio 霸主南瓜）/ Pumpkin（Quaternius 普通南瓜）/ Astronaut + Spaceship（Quaternius）/ Kenney spark_04 / kill_it.ogg。
- 未开始：M4 Art Pass（用户亲手布局/重摆）；M5 其余打磨（动画、音频总线、MainMenu/PauseMenu 等）；M6（`build_exe.ps1` 尚未实测）。
- 最近提交：`df17b20`(D-022 物品栏与选择性交付：RunState/InventoryPanel/F 交付/Tab/最低价值消耗/测试) `587ba74`(D-022 文档与交接) `a71593b`(D-021 提交哈希记录) `34ea0e4`(D-021 教程/阿豆/回收站替换) `2b052a6`(D-021 文档同步) `451ee6e`(D-019 植物改版) `da7a05b`(D-018 蘑菇) `602c2f8`(D-020 朝向，原记 D-019) `7c1b12f`(D-017) `14cf5c9`(D-015)。

## 接下来该做什么（先问用户再动手）
1. **等用户对 D-022 的反馈/改文案**：文案全在 `Scripts/systems/TutorialDialogue.gd`；改后跑 `m5_tutorial_test`/`m5_inventory_test`（关键词断言可能需同步）、check + 14 测试。不要硬编码整段文案进测试。D-022 不改 D-019 数值/植物/武器/蘑菇逻辑（最低价值消耗除外，已定）。
2. **用户试玩 D-022**：Tab 查看/关闭；F 交付勾选/合计/确认/取消/Enter/ESC/Tab；保留 1 普通核心买步枪、保留 1 强化核心做仪式；蘑菇整组；无货提示；对话 ⑦ 交付物品；对话/商店/物品栏互斥；关闭后鼠标恢复；自动开场仍只首次弹一次；旧截图命令可用。收集交互/文案问题。
3. **以后再加（用户 Q6）**：自动保留按钮；未列入：买回、容量、拖拽、使用/丢弃。
4. **可选 NPC 动画**：默认静态 Idle（保留 AnimationPlayer）；Idle 循环/靠近 Wave 按 D-008 逻辑信号 + VisualController 驱动。
5. **用户下载环境套件** → 探针 → CREDITS → 接 `Scenes/World/LevelArtRoot.tscn`（碰撞留 Level01）。
6. **M4**：用户亲手设计/重摆（含 GuideNPC/CrashedShip 位置）→ AI check + 14 测试 + 截图 + 性能预算 → commit。
7. **M5/M6**：其余打磨（MainMenu/PauseMenu 未做；HUD 目标线不做）→ `build_exe.ps1` 实测、README/录屏/GIF、Release、许可定稿。D-019 肥料（10 金/+15）仍是待调参项。

## 红线与工作方式
- 旧仓只读；AI **不开 GUI 编辑器**，全部 CLI（`--headless`/`--import`/`--quit-after`）。
- 不联网下载素材：用户浏览器下载到 `Assets/_inbox/`（有 `.gdignore`）；AI 只做导入/整理/登记。
- 素材只收 CC0/Public domain 或明确 CC-BY；每件在 `Assets/Licenses/CREDITS.md` 登记；二进制资产不入 git（D-003）；`tools/engine/` 不入 git。
- 编码：`.ps1` UTF-8 **with BOM**；`.gd/.tscn/.tres/.md` UTF-8 **无 BOM**；日志/临时输出走 `logs/`、`Tests/_tmp/`（gitignored）。
- 每个节点：`tools/dev.ps1 check` PASS → 按逻辑中文 commit → **中文四问汇报**（做了什么 / 现在能否玩 / 下一步 / 需要用户做什么）。
- 不擅自扩范围/改数值/改标题/改关卡布局/改武器数值/改蘑菇规则；历史审计 `docs/audits/*.md` 与 DECISIONS 旧条目原文不改；不做自动保留/买回/容量/拖拽/使用丢弃。
- 关键架构契约：三层拆分（逻辑根 / Visual 子场景无碰撞 / Collision+AimArea+锚点），逻辑只发信号、VisualController 驱动视觉/音频；视觉只读逻辑；模型运行时 load + exists + 占位回退；UI 面板（DialoguePanel/InventoryPanel/ShopPanel/ResultPanel/HUD）为 CanvasLayer、不属实体三层契约；GuideNPC 的「!」用 `opened` 信号隐藏；UI 面板 PROCESS_MODE_ALWAYS（暂停时仍可输入/截图）。
- 已知坑：headless 下 `Input.mouse_mode` 不可观测（测试用 `last_mouse_mode` + 非 headless/真实窗口探针校验）；Tab 用 `_input` 先拿（焦点）；首帧保护；`InventoryPanel.confirm()` 空选择保持打开；`deliver_selected` 用原索引（显示降序）；`consume_core/consume_elite_core` 取最低值（不是 pop_back）；`ShopPanel.open()` 有 paused/inventory 守卫；`--shot` 默认跳过自动开场、`--tutorial` 强制；PowerShell 批量替换含引号文本慎用；`dev.ps1` 为 UTF-8 BOM。
- 测试：`m5_inventory_test`（377）、`m5_tutorial_test`（518）用关键词/动态值断言（不锁整段文案）；headless 自动开场测试显式 `allow_headless_auto_open=true`；m1/m3_economy 实例化 Level01 依赖 headless 默认不弹教程。

## 常用命令
```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 试玩（会自动弹开场；Tab 物品栏；阿豆旁 F 交付）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name>      # 截图（默认不弹教程）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name> -Tutorial  # 强制自动开场（教程截图）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name> -Scene res://Tests/_tmp/<probe>.tscn -ShotFrames 40
tools/engine/godot.exe --headless --path . --script res://tools/probe_glb.gd -- res://Assets/.../x.glb
```
测试列表（14）：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / m5_tutorial / m5_inventory / arch_layers。
DevTools 仅测试/截图参数：`--give-seeds=<id>:<n>,...`、`--elite-cores=<n>`、`--tutorial`（`--ritual` 自动补 1 个强化核心；`--seed=carrot|pumpkin` 需先有种子）。

## 现在开始
先读 HANDOFF 与上述文档、跑一次 `check` + 全量 14 测试确认基线，然后**等待用户给出本轮具体任务**（D-022 试玩反馈 / 改文案 / 环境套件到货 / 开始 M4），不要自行开工大改。

---
