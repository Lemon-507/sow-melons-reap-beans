# HANDOFF — 现状快照（2026-12-14，D-022 后）

> 给下一位执行 AI：先读本文件，再读 `docs/NEXT_SESSION_PROMPT.md`（可直接粘贴给新会话的完整启动上下文）。
> 项目：Sow Melons, Reap Beans! — 作品集/求职展示用垂直切片（Godot 4.8，单关）。
> 工作区（唯一根目录）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。

## 里程碑状态

| 里程碑 | 状态 |
|---|---|
| M0 基建 | ✅ 固定 Godot 4.8.stable 便携引擎 + dev.ps1/build_exe.ps1 4.8 白名单 + git 基线 |
| M1 移植 | ✅ 旧仓 v0.5.0 逻辑/场景/资源/10 测试移植（后扩为 14 测试体系，check PASS） |
| M2 美术管线 Spike | ✅ 四件套（枪/作物 4 阶段/萝卜怪/VFX+音效）+ 三层拆分（D-008）+ 试玩修复 + **风格冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 🚧 进行中：武器链/BOSS/普通南瓜/宇航员/飞船资产 ✅；D-015 玩法改版 ✅；D-017 武器调参 ✅；D-018 蘑菇避障+E 键采集 ✅；D-019 南瓜/套种/强化萝卜怪/强化核心 ✅；D-020 模型朝向修正 ✅；D-021 新手教程（坠毁飞船+阿豆）+ 阿豆接管回收站 ✅；**D-022 物品栏（Tab）与选择性交付（F 打开交付面板；修改 D-021 的 F 一键交付）✅**；环境套件暂缓 |
| M4 Art Pass | ⏸ 未开始（**主场景布局由用户亲手设计**，D-009；AI 只做资产接线/回归/截图；D-021 的 NPC/飞船默认摆位待用户重摆） |
| M5 打磨 / M6 包装 | 🚧 渐进中：D-021 新手教程已落地（D-022 更新交付/Tab 文案与菜单动作项）；NPC 动画（Idle 循环/Wave）仅预留；其余打磨、MainMenu/PauseMenu、M6 包装未开始 |

## 当前玩法规则（D-015 + D-017 + D-018 + D-019；D-020 仅视觉；D-021 教程/NPC；D-022 物品栏/选择性交付）

- **命名**：作物 = **胡萝卜**（carrot.tres）/ **南瓜**（pumpkin.tres）；怪物 = **萝卜怪**（carrot_monster）/ **强化萝卜怪**（carrot_monster_elite）；核心 = **普通核心** / **强化核心**；BOSS 正名 **霸主南瓜**；NPC = **阿豆**（`TutorialDialogue.GUIDE_NAME`）、货船 = **瓜豆号**（`SHIP_NAME`）。标题 **"Sow Melons, Reap Beans!" 保留**；project/export/exe/目录名不改。
- **开局**：0 金；初始草叉+喷壶；快捷栏 1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪；地上随机刷蘑菇（8s/次、上限 6、开局 3 朵；避障 + 间距 2.0m/玩家 2.5m），靠近后按 E 采集（交互 2.0m），**按 F 在交付面板勾选后卖给阿豆**，每朵 20 金。
- **物品栏/交付（D-022）**：
  - **Tab**：随时打开只读物品栏（`InventoryPanel` 查看模式；暂停 + 鼠标可见；Tab/ESC/关闭按钮退出）：金币、种子（胡萝卜/南瓜/霸主种子）、肥料、普通核心逐条价值、强化核心逐条价值、蘑菇数量、装备（草叉/喷壶/手枪/步枪：已拥有/当前/未拥有）、核心用途提示、可卖范围提示；空状态 0/无；无出售/使用/丢弃按钮。
  - **阿豆旁 F** 或 **对话菜单 ⑦ 交付物品**：打开交付模式：每个普通核心一行（`普通核心 · 价值 X 金`）、每个强化核心一行（`强化核心 · 价值 X 金`）、蘑菇一行（`蘑菇 ×N · 每朵 20 金（共 T 金）`，整组全卖/不卖）；**默认全不勾选**；显示顺序价值降序（同值按原索引升序），每行保留原数组索引，确认按原索引删除；实时「已选：N 项 · 合计：X 金」；按钮 全选 / 清空 / 取消 (ESC) / 确认交付 (Enter)；**无单独一键全卖**（全卖 = 全选 → 确认）；Enter 确认 / ESC 取消 / Tab 关闭（=取消）；空选择确认 → 不关闭 + toast「未选择要交付的物品…」；确认 → `RunState.deliver_selected` → 关闭 + 恢复 + 捕获鼠标 + `Sfx.play_recycle()` + toast 明细「交付 普通核心 N（+A 金）、强化核心 M（+B 金）、蘑菇 K（+C 金）：共 +X 金（当前金币 Y）」；取消/ESC/Tab 不改数据。
  - **可卖** = 普通核心 + 强化核心 + 蘑菇；种子/肥料/霸主种子不回收。无可卖物时 F /「交付物品」不打开面板，toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」。
  - **最低价值消耗**：`consume_core()` / `consume_elite_core()` 移除**价值最低**的核心（同值任取）；步枪（300 金 + 1 普通核心）与霸主仪式（1 强化核心）自动消耗最低价值；旧结算 API（`recycle_cores` / `recycle_elite_cores` / `sell_mushrooms` / `deliver_cores_and_mushrooms`）保留（`deliver_cores_and_mushrooms` 委托 `deliver_selected` 全选；F 不再调用）。
  - **互斥/输入**：对话/商店/结算/物品栏任一暂停面板打开时 Tab/E/F 不叠开另一个；`InputMap` 新增 `inventory`=Tab（4194306），其它键位不变；HUD SeedInfo 末尾 `[Tab] 物品栏`；`InventoryPanel` 属 UI 层（CanvasLayer layer 28，组 `inventory_panel`，PROCESS_MODE_ALWAYS）。
- **教程（D-021；D-022 更新文案）**：首次进 Level01 约 0.75s 后自动弹开场（3 页 → 菜单；ESC 可立即跳过）；`RunState.guide_met` 标记已见过（**`reset_run()` 不重置**，R 重开不再自动弹；新启动才弹）；之后靠近阿豆按 E 打开主题菜单重读（① 操作 ② 种地 ③ 套种 ④ 核心/钱/武器 ⑤ 霸主南瓜 ⑥ 现在该做什么（动态） ⑦ **交付物品（动作项）** ⑧ 再见）。数字键 1–8 / 鼠标选；E/空格/回车/左键继续；Backspace 回菜单；ESC 关闭。⑦ 交付物品：有可卖物 → 关闭对话打开交付面板（交付后恢复游戏、不自动回对话）；无货 → toast 并留在菜单。头顶「!」在 `guide_met=false` 显示、首次打开即隐藏。文案为**草案**，全在 `Scripts/systems/TutorialDialogue.gd`；价格/时间/数值动态读取；`ACTION_TOPICS=["deliver"]`、`has_topic/is_action_topic`、`get_pages("deliver")=[]`。D-022 文案：controls 加 Tab/F 交付面板；farming 蘑菇改“按 F 打开交付面板（可选择卖哪些）”；cores_weapons 删除一键卖光、改为勾选/默认不勾/Tab 看价值/留 1 普通核心 + 留 1 强化核心/蘑菇整组；next_step “按 F 交付时别勾选要留的…”；bye/next_step 不再暗示一键全卖。
- **阿豆 = 回收站入口（D-021；F 机制 D-022 更新）**：E = 对话；F = 打开交付面板（不直接卖）；`GuideNPC.secondary_interact()` 返回 true（不触发施肥）；`GuideNPC.deliver()` 仅兼容/调试（F 不调用）；提示保持「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」。
- **胡萝卜**：种子 20 金；10s 成熟（5+5）→ 5s 窗口可按 E 早收 45 → 5s 预警（仍可早收 45）→ 20s 萝卜怪（HP30 / 伤害8 / 移速3.5 / 距离1.5 / 冷却1.0）；缺水成长 ×1.5 → 12.5s 成熟；杀怪掉普通核心（基础 100）。
- **南瓜**：种子 30 金；15s 成熟（5+10）；**永不变异**；成熟后按 E 收获按品质结算（基础 60 × 品质倍率：care 80→82、100→90、40→65）；成熟后不能套种。
- **套种**：仅南瓜未成熟（发芽/成长中）且选中胡萝卜可 E 套种（消耗 1 胡萝卜种子）；混种体沿用南瓜进度与照料、等效一株（单进度/单份水肥虫/品质），不可采收；15s 到成熟点跳过 MATURE 直接 5s 异变预警（不可 E 收获）→ 20s 强化萝卜怪（HP200 / 伤害20 / 移速2.6 / 距离1.5 / 冷却1.0）；两株一起消失；击杀掉**强化核心**（基础 300）并清空地块。套种时机（0s/8s）不影响 15s/20s 时间点。
- **核心**：普通核心 = 步枪门槛（购买消耗 1 个，优先最低价值）/ 交付面板勾选卖钱；强化核心 = **霸主南瓜仪式第 3 步投喂**（消耗 1 个，优先最低价值，普通核心不能顶替）/ 交付面板勾选卖钱。HUD 同时显示两类数量；拾取物青=普通、橙金=强化（更大）。
- **武器**：草叉 10 伤害/2.2m/0.6s；手枪 150 金（15 伤害/6 发/只能点按/换弹 1.2s）；步枪 300 金 + 1 个普通核心（15 伤害/30 发/0.2s 可长按/换弹 1.6s；强化核心不能买步枪）。
- **肥料**：10 金 / 每次 **+15 品质**（每株最多 2 次）；care = clamp(40 + 水 20 + min(肥次数×15,30) + 无虫 20, 0, 100)；品质倍率统一 `CropGrowth.quality_multiplier()`。
- **商店**：胡萝卜种子 20 / 南瓜种子 30 / 霸主种子 250（仪式还需 1 强化核心）/ 手枪 150 / 步枪 300（+普通核心）/ 肥料 10 / 医疗包 30（`RunState.MEDKIT_HEAL=50`）；Q 在胡萝卜↔南瓜循环（boss 种子不参与）。
- **霸主南瓜仪式**：E 种霸主种子 → 喷壶浇水 → F 施肥 → E 投喂 1 个强化核心 → 5s 破土 → 两阶段战斗（HP 3000，二阶段召唤萝卜怪；破绽期伤害 ×3）。
- **经济闭环**：采蘑菇 → 交付面板卖钱 → 买种 → 种植/套种 → 击杀萝卜怪/强化萝卜怪 → 核心 → 买手枪 → 普通核心门槛买步枪 → 强化核心 → 霸主种子 → 霸主南瓜 → 评级。

## 验收基线

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                          # 期望 RESULT: PASS (0 project errors)
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
```
当前：`check` PASS；**14/14 测试 PASS，1589 断言 / 0 FAIL**。
测试名：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / m5_tutorial / **m5_inventory（D-022 新增）** / arch_layers。
分项断言（D-022 后）：m1=4、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=139、m3_coplant=224、m3_loop=27、m4_ritual=29、m4_boss=10、m4_result=12、m5_run_flow=23、m5_tutorial=518、m5_inventory=377、arch_layers=89。

## 资产状态（本地 Assets/**，按 D-003 不入 git）

已接入：Pistol、Assault_Rifle、Pitchfork、WateringCan、Carrot、CarrotCharacter（萝卜怪/强化萝卜怪）、Pumpkin（CreativeTrio，霸主南瓜）、Pumpkin（Quaternius，普通南瓜）、Astronaut（Quaternius，NPC 阿豆）、Spaceship（Quaternius，坠毁飞船）、Kenney spark_04、Kenney kill_it.ogg。D-022 **无新素材 / CREDITS 不变**。
原始包留 `Assets/_inbox/`（含 `.gdignore`）；许可全部登记 `Assets/Licenses/CREDITS.md`（含 Astronaut/Spaceship 与两条 Pumpkin 署名）。
待用户：环境套件（暂缓，M4 布局前下载）；可选害虫低模；可选普通南瓜替换。

## 文档索引

`docs/VS_PLAN.md`（里程碑/范围）· `docs/TECH_SPEC.md`（工程约定/命令/测试矩阵/InputMap `inventory`）· `docs/DECISIONS.md`（D-001~D-022；D-019 植物、D-020 朝向、D-021 教程/NPC、**D-022 物品栏/选择性交付**）·
`docs/ARCH_LAYERS.md`（三层拆分/迁移状态/UI 面板说明）· `docs/ART_BIBLE.md`（已冻结风格 B）· `docs/ART_PIPELINE.md`（资产管线）·
`docs/ASSET_LIST.md`（到货/来源/许可）· `docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）· `docs/images/`（验收截图；D-022 为 `m3_d022_*.png`，D-021 为 `m3_d021_*.png`，D-019 为 `m3_d019_*.png`）。

## 下一步（建议顺序）

1. **用户改教程文案**：只改 `Scripts/systems/TutorialDialogue.gd`（const 文案/`GUIDE_NAME`/`SHIP_NAME`）；D-022 已更新 F/Tab/交付文案。改后跑 `m5_tutorial_test`/`m5_inventory_test`（关键词断言可能需同步）→ check + 全量 14 测试 → commit。不要把大段文案硬编码进测试。
2. **用户试玩 D-022**：Tab 查看（空/有物品/装备/用途提示）、F 交付勾选/合计/确认/取消、Enter/ESC/Tab、保留 1 个普通核心后买步枪（自动消耗最低价值核心）、保留 1 个强化核心做仪式、蘑菇整组、无货提示、对话 ⑦ 交付物品、对话/商店/物品栏互斥、鼠标恢复；旧自动开场仍只首次弹一次。收集问题按 D-022 反馈；不要擅自改 D-019 数值。
3. **以后再加（用户 Q6）**：自动保留按钮（本次不做）；买回/容量/拖拽/使用丢弃均不做。
4. **M4**：用户亲手设计/重摆（含 GuideNPC/CrashedShip 默认位、环境套件）；AI 跑 check + 14 测试 + 截图 + 性能预算后 commit。
5. **环境套件**：用户下载 → 探针验收 → CREDITS → 接入 `Scenes/World/LevelArtRoot.tscn` 插槽（碰撞留在 Level01）。
6. **M5/M6**：NPC 动画（可选，D-008 逻辑信号+VisualController）、其余动画/VFX/音频/菜单（MainMenu/PauseMenu 未做；HUD 目标线不做）→ `build_exe.ps1` 实测、README/录屏/GIF、Release、许可清单定稿。D-019 肥料（10 金/+15）仍是待调参项。

## 已知坑 / 实现注意

- **物品栏输入**：`InventoryPanel._handle_input` 同时挂 `_input` 与 `_unhandled_input`（`_input` 先拿到 Tab，避免被焦点机制吞掉；`_unhandled_input` 兼容测试直接调用）。`_input`/`_unhandled_input` 都会 `set_input_as_handled`；`_opened_frame` 首帧保护；隐藏时仅响应 `inventory` 动作且 `get_tree().paused == false` 且无其它面板；可见时 ESC/Tab 关闭、交付模式 Enter 确认。Tab 在交付模式等同取消（不改数据）。
- **互斥**：`InventoryPanel._can_open()` 拒绝 `visible/paused/其它面板可见`；`DialoguePanel.open()` 拒绝 `result_panel` 或 `inventory_panel` 可见；`ShopPanel.open()` 增加 `paused`/inventory 守卫（注意：`m5_tutorial_test` 的商店互斥用例是在未暂停时 `shop.open()` 再被对话接管，仍通过）。`dialogue.select_topic("deliver")` 先 `close()` 再 `inventory.open_deliver()`。
- **空确认**：`InventoryPanel.confirm()` 无选择 → toast「未选择要交付的物品…」、保持打开、不改数据；空确认/取消/ESC/Tab 都不改数据。无可卖物：`open_deliver()` 返回 false 并 toast；`GuideNPC.secondary_interact` 与对话动作也有各自无货 toast。
- **索引映射**：交付行按价值降序显示但带原数组索引；确认用原索引交给 `RunState.deliver_selected`（重建数组保留未选中的相对顺序）；测试含索引映射与越界/重复/非数字守卫。
- **最低价值消耗**：`consume_core/consume_elite_core` 找最小值的索引并 `remove_at`（同值任取）；步枪/仪式路径已测（保留高值核心）。
- **HUD**：`RunState.get_seed_info_text()` 末尾 `[Tab] 物品栏`；1280 宽不溢出（截图确认）。
- **真实窗口输入探针**：`Tests/_tmp/d022_input_probe.gd/.tscn`（不入 git）用真实 `InputEventKey` 验证 Tab/F/Enter/ESC 与 `Input.mouse_mode`（打开 0=VISIBLE、关闭 2=CAPTURED）；headless 下 `Input.mouse_mode` 不可观测，测试同时断言面板记录 `last_mouse_mode`。
- 旧坑仍有效：headless 与 `--shot` 默认跳过自动开场（`--tutorial`/`-Tutorial` 强制）；GuideNPC 用 `opened` 信号隐藏「!」；模型运行时 `load` + exists + 占位回退；PowerShell 批量替换含引号文本慎用；`dev.ps1` 为 UTF-8 BOM，其余无 BOM；`Tests/_tmp/` 探针不入 git。

## 红线

旧仓只读；不开 GUI 编辑器；不联网下载素材；只收 CC0/明确 CC-BY；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM；
每节点 check PASS → 中文 commit → 中文四问汇报（做了什么/现在能否玩/下一步/需要用户做什么）；不擅自扩范围/改数值；
标题与工程/exe/目录名不改；历史审计与 DECISIONS 旧条目原文不改；二进制资产不进 git；RecycleStation 已删勿再引用；
D-022 不改植物/武器/蘑菇逻辑与数值（仅最低价值消耗 + 物品栏/交付/文案）；不做自动保留/买回/容量/拖拽/使用丢弃。

## 最近提交

`df17b20` D-022 物品栏与选择性交付（RunState/InventoryPanel/F 交付/Tab/最低价值消耗/测试） · `587ba74` D-022 文档与交接 · `a71593b` D-021 提交哈希记录 · `2b052a6` D-021 文档同步 · `34ea0e4` D-021 教程/阿豆/回收站替换 · `501e58b` D-019 提交哈希记录 · `7da16af` D-019 文档同步 · `451ee6e` D-019 植物改版 · `da7a05b` D-018 蘑菇 · `602c2f8` D-020 朝向（原记 D-019） · `7c1b12f` D-017 武器调参 · `14cf5c9` D-015 玩法改版。
