# HANDOFF — 现状快照（2026-12-14，D-023 后）

> 给下一位执行 AI：先读本文件，再读 `docs/NEXT_SESSION_PROMPT.md`（可直接粘贴给新会话的完整启动上下文）。
> 项目：Sow Melons, Reap Beans! — 作品集/求职展示用垂直切片（Godot 4.8，单关）。
> 工作区（唯一根目录）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。

## 里程碑状态

| 里程碑 | 状态 |
|---|---|
| M0 基建 | ✅ 固定 Godot 4.8.stable 便携引擎 + dev.ps1/build_exe.ps1 4.8 白名单 + git 基线 |
| M1 移植 | ✅ 旧仓 v0.5.0 逻辑/场景/资源/10 测试移植（后扩为 14 测试体系，check PASS） |
| M2 美术管线 Spike | ✅ 四件套（枪/作物 4 阶段/萝卜怪/VFX+音效）+ 三层拆分（D-008）+ 试玩修复 + **风格冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 🚧 进行中：武器链/BOSS/普通南瓜/宇航员/飞船资产 ✅；D-015 玩法改版 ✅；D-017 武器调参 ✅；D-018 蘑菇避障+E 键采集 ✅；D-019 南瓜/套种/强化萝卜怪/强化核心 ✅；D-020 模型朝向修正 ✅；D-021 阿豆（坠毁飞船+NPC）接管交付 ✅；D-022 物品栏（Tab）与选择性交付（F 打开交付面板）✅；**D-023 阿豆 2D 气泡阶段对话（4 阶段 5 组）+ 自动售货机种子解锁 + 通关延后结算 ✅**；环境套件暂缓 |
| M4 Art Pass | ⏸ 未开始（**主场景布局由用户亲手设计**，D-009；AI 只做资产接线/回归/截图；D-021 的 NPC/飞船默认摆位待用户重摆） |
| M5 打磨 / M6 包装 | 🚧 渐进中：D-021 阿豆、D-022 物品栏/交付、D-023 气泡对话/解锁/通关流程已落地；**基础操作界面展示后续另做（Q5）**；NPC 动画待定；自动保留按钮以后再加；其余打磨、MainMenu/PauseMenu、M6 包装未开始 |

## 当前玩法规则（D-015 + D-017 + D-018 + D-019；D-020 仅视觉；D-021 阿豆；D-022 物品栏/交付；D-023 气泡/解锁/延后结算）

- **设定（D-023）**：货船「瓜豆号」坠毁 → 必须重新搜集足够多的能源才能启动飞船 → 科研计划正常进行 → 基础核心 / 南瓜 / 套种 / 强化核心 → 霸主种子不在科研计划内 → 击败霸主南瓜 → 能源够了回家。保留船名「瓜豆号」、说话人标题「阿豆 · 货船「瓜豆号」」（`TutorialDialogue.SHIP_NAME` / `get_speaker_title()`；气泡名字标只显示“阿豆”）。
- **命名 / 术语（D-023）**：作物 = **胡萝卜**（carrot.tres）/ **南瓜**（pumpkin.tres）；怪物 = **萝卜怪**（carrot_monster）/ **强化萝卜怪**（carrot_monster_elite）；核心 = **基础核心** / **强化核心**；自动售货机（可简称售货机）；工具 = **喷壶**；BOSS 正名 **霸主南瓜**；NPC = **阿豆**（`GUIDE_NAME`）。内部标识符 / 文件名 / 节点名 / 组名（`core_values` / `add_core` / `ShopTerminal` / `ShopPanel` / `shop_panel` 等）不改；现行文档与玩家可见文本统一新术语，旧称只留在 DECISIONS 旧条目与 D-023 的取代关系说明中。
- **开局**：0 金；初始草叉+喷壶；快捷栏 1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪；地上随机刷蘑菇（8s/次、上限 6、开局 3 朵；避障 + 间距 2.0m/玩家 2.5m），靠近后按 E 采集（交互 2.0m），**按 F 在交付面板勾选后卖给阿豆**，每朵 20 金。标题 **"Sow Melons, Reap Beans!" 保留**；project/export/exe/目录名不改。
- **阿豆 2D 气泡对话（D-023）**：
  - **呈现**：`SpeechBubble`（CanvasLayer layer 9 < HUD 10；组 `speech_bubble`；`process_mode=ALWAYS`；默认隐藏；加入 Level01 根）。内容只有三个 Label：名字标「阿豆」+ 正文 + 提示「按 E 继续 ▸」（阶段 4 显示最后一句时「按 E 结算 ▸」）；无标题/页码/菜单/按钮/页脚；全部 `mouse_filter=IGNORE`、不可点击；不暂停、不改鼠标。跟随 `GuideNPC/BubbleAnchor`（Node3D，y≈2.3m）投影；宽 600、正文 19px、自动换行、深色面板+橙金描边；不做打字机。
  - **范围**：`bubble_visible_range=3.6`（interaction_range 2.8 + 约 0.8，可导出）。玩家离开范围、打开自动售货机 / 物品栏 / 交付 / 结算任一暂停面板、死亡（失败面板）/ 切场景 → 气泡隐藏并收起（`bubble_active=false`，进度保留；回来按 E 重新显示当前句）；不设超时。
  - **镜头遮挡（真实窗口）**：阿豆不在镜头内 / 在相机后方 → 只是**投影隐藏**（视觉隐藏；逻辑 `_bubble_active` 保留，不重置进度、不解除自动首显）；此时 HUD 显正常提示「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」、头顶「!」按未读条件可见；转向阿豆后气泡立即出现、提示变「按 E 继续」（组 4 为「按 E 结算」）。headless / 无相机视为在镜头内（内层仍安全隐藏，测试不受影响）。只读接口：`is_bubble_visible()`（逻辑 active）、`is_bubble_on_screen()`（有效可见）、`is_npc_in_camera_view()`。
  - **E 规则**：隐藏 → 显示当前句（**不前进**）；显示中（按有效可见判定）→ 下一句；组内末句 → 第 1 句循环；切组句子进度归 0 并隐藏气泡。**首次在阿豆旁按 E 置 `guide_met=true`**（自动首显不算聊过）。**背对阿豆（气泡未投影）时按 E 不跳句**：按“隐藏→显示当前句”处理、不前进，逻辑气泡保持打开，转向阿豆即可看到当前句。组 4 且气泡有效可见时再按 E → 打开通关结算。E 不暂停、不改鼠标；暂停面板期间 E 不响应。
  - **首次自动显示**：全新进程进关约 0.75s 自动显示组 0 第 1 句；不暂停、可走开、不改鼠标；不置 `guide_met`；置 `guide_auto_shown=true`；只发生一次（新启动才再发生；R 重开不自动显示）。**出生默认视角阿豆在画面左侧外**：自动首显照常发生（逻辑气泡打开），但投影不可见、HUD 为正常提示；转向阿豆即可看到气泡。headless（`check`/测试）与 `--shot` 默认跳过；`--tutorial` / `-Tutorial` 强制（延迟 0）；测试 `allow_headless_auto_open=true`。
  - **头顶「!」**：`not guide_met` 或 当前组 > `guide_group_seen` 或 `boss_defeated and not boss_result_shown` → 条件成立；实际可见 = `has_unread_guide_content()` 且气泡**未在屏幕上显示**（逻辑打开但投影不可见 / 背对时可见）。自动首显后 `guide_met` 仍 false；首次按 E 后熄灭；阶段 4 保持到结算打开（`boss_result_shown=true`）。显示任一句 → `mark_guide_group_seen()`（`max`，只增不减）。
  - **4 阶段 5 组**（当前组 = 命中条件最高组；获得 = 首次入包；卖掉核心不清解锁、阶段不倒退；**卖掉唯一强化核心不加兜底句**，靠自动售货机锁定提示与霸主南瓜地“需要 1 个强化核心”提示兜底）：

| 组 | 组名 | 触发 | 句数 |
|---|---|---|---|
| 0 | 阶段 1「落地」· 初见 | 开局 | 3 |
| 1 | 阶段 1「落地」· 交付蘑菇后 | 首次成功卖出 ≥1 朵蘑菇（只卖核心不触发） | 3 |
| 2 | 阶段 2「变异与套种」 | 首次获得基础核心（`add_core`） | 3 |
| 3 | 阶段 3「霸主计划」 | 首次获得强化核心（`add_elite_core`） | 3 |
| 4 | 阶段 4「通关后」 | 击败霸主南瓜（`boss_defeated`） | 1 |

    台词全文以 `Scripts/systems/TutorialDialogue.gd` 的 `GROUP_LINES` 为准（`GROUP_NAMES` / `GROUP_LINES`；只读 API `get_group_count/get_group_name/get_group_sentences/get_sentence/get_sentence_count`）；D-023 记录了交付时的 13 句逐字快照（含标点）；以后用户可只改该文件逐句改字，测试只锁组结构/触发/关键短语（改到关键短语/组名/触发时才需同步测试）。
  - **组切换自动显示**：只 **组 0→1** 且是 `InventoryPanel` 从打开到关闭期间发生 + 关闭后无暂停/无面板 + 玩家在 `bubble_visible_range` 内 → 自动显示组 1 第 1 句（若此时阿豆不在镜头内只是投影隐藏，转向即可看到）；不在范围或面板仍开 → 只亮「!」。其它组切换（核心/通关）只亮「!」。
  - **R 重开**：重置 `guide_group_seen` / `guide_mushroom_delivered` / `guide_base_core_obtained` / `guide_elite_core_obtained` / `boss_defeated` / `boss_result_shown`；**不重置** `guide_met` / `guide_auto_shown` → R 后不自动冒泡、初始「!」不再亮；阶段/解锁/句子进度/「!」读状态重置。
  - **F / Tab**：F 在阿豆旁打开交付面板（**唯一交付入口**）；Tab 物品栏不变；原对话面板与旧菜单交付入口已随 D-023 删除（旧对话组不存在）。
- **阶段 4 / 通关流程（D-023 Q11，延后结算）**：
  1. 击杀霸主南瓜：`BossPlot.on_boss_defeated()` 置 `boss_defeated=true`、`run_active=false`（停表，评级按击杀时用时）、清空地块/BOSS；**不打开 ResultPanel**；toast「霸主南瓜被击败！能源够了 —— 回阿豆那里按 E 结算吧」；「!」亮；玩家可继续自由走动（已无敌/不计时语义保持）。
  2. 回阿豆按 E：显示阶段 4 唯一一句，提示「按 E 结算 ▸」；「!」保持。
  3. 再按 E：隐藏气泡并 `ResultPanel.open()`（用时/评级）；`boss_result_shown=true`；「!」熄灭。
  4. ESC 关闭后可继续走；再按 E 重看最后一句、再按 E 重开结算（可重复）；`open_failure()` 不置 `boss_result_shown`。
  5. 死亡仍立即失败面板（不可 ESC 关闭）；`DevTools --result` 直开结算路径保留。
- **物品栏/交付（D-022；D-023 仅删菜单入口）**：
  - **Tab**：随时打开只读物品栏（`InventoryPanel` 查看模式；暂停 + 鼠标可见；Tab/ESC/关闭按钮退出）：金币、种子（胡萝卜/南瓜/霸主种子）、肥料、基础核心逐条价值、强化核心逐条价值、蘑菇数量、装备（草叉/喷壶/手枪/步枪：已拥有/当前/未拥有）、核心用途提示、可卖范围提示；空状态 0/无；无出售/使用/丢弃按钮。
  - **阿豆旁 F**：打开交付模式（标题**「交付给阿豆」**；旧「交付物品（阿豆）」字样已清理，F 仍是唯一交付入口，D-022 其余 UI 不变）：每个基础核心一行（`基础核心 · 价值 X 金`）、每个强化核心一行（`强化核心 · 价值 X 金`）、蘑菇一行（`蘑菇 ×N · 每朵 20 金（共 T 金）`，整组全卖/不卖）；**默认全不勾选**；显示顺序价值降序（同值按原索引升序），每行保留原数组索引，确认按原索引删除；实时「已选：N 项 · 合计：X 金」；按钮 全选 / 清空 / 取消 (ESC) / 确认交付 (Enter)；**无单独一键全卖**（全卖 = 全选 → 确认）；Enter 确认 / ESC 取消 / Tab 关闭（=取消）；空选择确认 → 不关闭 + toast「未选择要交付的物品…」；确认 → `RunState.deliver_selected` → 关闭 + 恢复 + 捕获鼠标 + `Sfx.play_recycle()` + toast 明细「交付 基础核心 N（+A 金）、强化核心 M（+B 金）、蘑菇 K（+C 金）：共 +X 金（当前金币 Y）」；取消/ESC/Tab 不改数据。首次卖蘑菇后关闭面板若在阿豆旁 → 组 0→1 自动显示组 1 第 1 句。
  - **可卖** = 基础核心 + 强化核心 + 蘑菇；种子/肥料/霸主种子不回收。无可卖物时 F 不打开面板，toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」。
  - **最低价值消耗**：`consume_core()` / `consume_elite_core()` 移除**价值最低**的核心（同值任取）；步枪（300 金 + 1 基础核心）与霸主仪式（1 强化核心）自动消耗最低价值；旧结算 API（`recycle_cores` / `recycle_elite_cores` / `sell_mushrooms` / `deliver_cores_and_mushrooms`）保留（`deliver_cores_and_mushrooms` 委托 `deliver_selected` 全选；F 不调用）。
  - **互斥/输入**：自动售货机/结算/物品栏任一暂停面板打开时 Tab/E/F 不叠开另一个；`InventoryPanel` 与自动售货机/结算/自身互斥，不再引用旧对话组；`InputMap` 新增 `inventory`=Tab（4194306），其它键位不变；HUD SeedInfo 末尾 `[Tab] 物品栏`；`InventoryPanel` 属 UI 层（CanvasLayer layer 28，组 `inventory_panel`，PROCESS_MODE_ALWAYS，有 `opened`/`closed` 信号）。
- **自动售货机解锁（D-023 Q2）**：南瓜种子 ← 首次获得基础核心；霸主种子 ← 首次获得强化核心；永久（卖核心不重锁；R 重开才重置）。锁住商品灰显/禁用 + 提示「未解锁：获得基础核心后解锁」/「未解锁：获得强化核心后解锁」；`RunState.buy_item()` 同步拒绝并返回提示原文、**不扣钱**；面板打开/刷新按最新解锁显示；解锁后可买。其它商品始终可买（价格/条件不变；步枪仍 300 金 + 1 基础核心；强化核心不能买步枪；Q 仍只在胡萝卜↔南瓜间循环）。
- **胡萝卜**：种子 20 金；10s 成熟（5+5）→ 5s 窗口可按 E 早收 45 → 5s 预警（仍可早收 45）→ 20s 萝卜怪（HP30 / 伤害8 / 移速3.5 / 距离1.5 / 冷却1.0）；缺水成长 ×1.5 → 12.5s 成熟；杀怪掉基础核心（基础 100）。
- **南瓜**：种子 30 金（需先获得基础核心解锁）；15s 成熟（5+10）；**永不变异**；成熟后按 E 收获按品质结算（基础 60 × 品质倍率：care 80→82、100→90、40→65）；成熟后不能套种。
- **套种**：仅南瓜未成熟（发芽/成长中）且选中胡萝卜可 E 套种（消耗 1 胡萝卜种子）；混种体沿用南瓜进度与照料、等效一株（单进度/单份水肥虫/品质），不可采收；15s 到成熟点跳过 MATURE 直接 5s 异变预警（不可 E 收获）→ 20s 强化萝卜怪（HP200 / 伤害20 / 移速2.6 / 距离1.5 / 冷却1.0）；两株一起消失；击杀掉**强化核心**（基础 300）并清空地块。套种时机（0s/8s）不影响 15s/20s 时间点。
- **核心**：基础核心 = 步枪门槛（购买消耗 1 个，优先最低价值）/ 交付面板勾选卖钱；强化核心 = **霸主南瓜仪式第 3 步投喂**（消耗 1 个，优先最低价值，基础核心不能顶替）/ 交付面板勾选卖钱。HUD 同时显示两类数量；拾取物青=基础、橙金=强化（更大）。
- **武器**：草叉 10 伤害/2.2m/0.6s；手枪 150 金（15 伤害/6 发/只能点按/换弹 1.2s）；步枪 300 金 + 1 个基础核心（15 伤害/30 发/0.2s 可长按/换弹 1.6s；强化核心不能买步枪）。
- **肥料**：10 金 / 每次 **+15 品质**（每株最多 2 次）；care = clamp(40 + 水 20 + min(肥次数×15,30) + 无虫 20, 0, 100)；品质倍率统一 `CropGrowth.quality_multiplier()`。
- **自动售货机**：胡萝卜种子 20 / 南瓜种子 30（基础核心解锁）/ 霸主种子 250（强化核心解锁；仪式还需 1 强化核心）/ 手枪 150 / 步枪 300（+1 基础核心）/ 肥料 10 / 医疗包 30（`RunState.MEDKIT_HEAL=50`）；Q 在胡萝卜↔南瓜循环（boss 种子不参与）。
- **霸主南瓜仪式**：E 种霸主种子 → 喷壶浇水 → F 施肥 → E 投喂 1 个强化核心 → 5s 破土 → 两阶段战斗（HP 3000，二阶段召唤萝卜怪；破绽期伤害 ×3）→ 击败后按阶段 4 流程结算。
- **经济闭环**：采蘑菇 → 交付面板卖钱 → 买种 → 种植/套种 → 击杀萝卜怪/强化萝卜怪 → 核心 → 买手枪 → 解锁南瓜种子 → 套种得强化核心 → 解锁霸主种子 → 买步枪 → 霸主南瓜 → 回阿豆结算回家。

## 验收基线

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                          # 期望 RESULT: PASS (0 project errors)
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
```

当前：`check` PASS；**14/14 测试 PASS，2637 断言 / 0 FAIL**（分项：m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1058、m5_inventory=495、arch_layers=129；D-023 后，**Lead 最终全量**）。
测试名（14，无新增文件）：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / **m5_tutorial（D-023 重写，关键短语断言）** / m5_inventory（D-023 适配） / arch_layers（D-023 适配）。
重点分项：`m5_tutorial_test` = 1058、`m5_inventory_test` = 495、`arch_layers_test` = 129。
D-023 验收：`check` PASS；14/14 测试全绿（2637 断言、0 FAIL，Lead 最终全量）；真实窗口自动探针 **166 checks / 0 failed**（visual-qa：真实 E/F/Tab/Enter/ESC/R + 鼠标点击自动售货机购买；日志仅证书噪声、0 SCRIPT ERROR；含 R 修复后复测）；9 张截图已落盘 `docs/images/m3_d023_*`；用户实机试玩待办。

D-023 截图命令（9 张，**已落盘 `docs/images/`**；**拍气泡必须让阿豆入镜：`-Yaw 58`**；`-Tutorial` 只保证逻辑自动首显，不面向阿豆时截图仍看不到气泡）：
```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g0 -Tutorial -Yaw 58
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g1 -GuideGroup 1 -Interact -Yaw 58
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g2 -GuideGroup 2 -Interact -Yaw 58
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g3 -GuideGroup 3 -Interact -Yaw 58
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g4_settle -GuideGroup 4 -Interact -Yaw 58
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name result -GuideGroup 4 -InteractCount 2 -Yaw 58   # 或 -Result 直开 02:03
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name shop_locked -PlayerPos "2,1.05,14" -Interact
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name shop_pumpkin_unlocked -GuideGroup 2 -PlayerPos "2,1.05,14" -Interact
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name shop_boss_unlocked -GuideGroup 3 -PlayerPos "2,1.05,14" -Interact
```
对应已落盘文件名：`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`、`m3_d023_result.png`、`m3_d023_shop_locked.png`、`m3_d023_shop_pumpkin_unlocked.png`、`m3_d023_shop_boss_unlocked.png`（`docs/images/`）；组 2 第 2 句长文案可用 `-GuideGroup 2 -InteractCount 2 -Yaw 58`。

## 资产状态（本地 Assets/**，按 D-003 不入 git）

已接入：Pistol、Assault_Rifle、Pitchfork、WateringCan、Carrot、CarrotCharacter（萝卜怪/强化萝卜怪）、Pumpkin（CreativeTrio，霸主南瓜）、Pumpkin（Quaternius，普通南瓜）、Astronaut（Quaternius，NPC 阿豆）、Spaceship（Quaternius，坠毁飞船）、Kenney spark_04、Kenney kill_it.ogg。**D-023 无新素材 / CREDITS 不变**；`SpeechBubble` 沿用现有深色面板 + 橙金描边与中文字体，无新素材。
原始包留 `Assets/_inbox/`（含 `.gdignore`）；许可全部登记 `Assets/Licenses/CREDITS.md`（含 Astronaut/Spaceship 与两条 Pumpkin 署名）。
待用户：环境套件（暂缓，M4 布局前下载）；可选害虫低模；可选普通南瓜替换。

## 文档索引

`docs/VS_PLAN.md`（里程碑/范围/D-023 验收摘要）· `docs/TECH_SPEC.md`（工程约定/命令/测试矩阵/DevTools 参数）· `docs/DECISIONS.md`（D-001~D-023；D-019 植物、D-020 朝向、D-021 阿豆、D-022 物品栏/选择性交付、**D-023 气泡阶段对话/自动售货机解锁/通关延后结算**）·
`docs/ARCH_LAYERS.md`（三层拆分/迁移状态/UI 元素说明）· `docs/ART_BIBLE.md`（已冻结风格 B）· `docs/ART_PIPELINE.md`（资产管线）·
`docs/ASSET_LIST.md`（到货/来源/许可）· `docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）· `docs/images/`（验收截图；D-023 规划 `m3_d023_*`，D-022 为 `m3_d022_*`，D-021 为 `m3_d021_*`，D-019 为 `m3_d019_*`）。

## 下一步（建议顺序）

1. **收尾（Lead）**：断言数已填（2637；分项 m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1058、m5_inventory=495、arch_layers=129；`m5_tutorial_test`=1058、`m5_inventory_test`=495、`arch_layers_test`=129）；待 Lead 提交后回填 `{{D023_COMMIT_HASHES}}`（本文件与 NEXT_SESSION_PROMPT 的“最近提交”）；9 张截图已落盘 `docs/images/` 且文件名与文档一致；确认 `check` + 14 测试全绿。
2. **用户试玩 D-023**：无参数 `dev.ps1 run` → 约 0.75s 自动冒泡（出生视角阿豆在画面左侧外，转向阿豆才看到；HUD 提示正常/继续切换）；按 E 翻页/循环、离开范围/开面板隐藏、不暂停不改鼠标；首次 E 后「!」熄灭；采蘑菇→F 交付→卖 ≥1 朵蘑菇后关闭面板自动显示组 1 第 1 句；获得基础核心后南瓜种子解锁（自动售货机灰显→可买）、获得强化核心后霸主种子解锁；可买步枪（消耗最低价值基础核心）；击败霸主南瓜 → 不弹结算、停表、回阿豆按 E 看最后一句、再按 E 开结算、ESC 后可重复；死亡仍立即失败面板；R 重开不自动冒泡、初始「!」不亮、解锁重锁。收集问题按 D-023 反馈；不要擅自改 D-019 数值。
3. **基础操作界面展示（Q5，后续另做）**：本轮不做；阿豆台词不含 WASD/E/Tab 等操作说明；后续做玩家界面操作展示时另开任务并更新文档/测试。
4. **以后再加（D-022 Q6）**：自动保留按钮（本次不做）；买回/容量/拖拽/使用丢弃均不做。
5. **阿豆台词（用户可改）**：只改 `Scripts/systems/TutorialDialogue.gd`（`GROUP_NAMES`/`GROUP_LINES`/`GUIDE_NAME`/`SHIP_NAME`）；测试只锁组结构/触发/关键短语（改到关键短语/组名/触发时才需同步 `m5_tutorial_test`）→ check + 全量 14 测试 → commit。
6. **可选 NPC 动画**：待定；默认静态 Idle（保留 AnimationPlayer）；Idle 循环/靠近 Wave 由逻辑信号 + VisualController 驱动（D-008）。
7. **M4**：用户亲手设计/重摆（含 GuideNPC/CrashedShip 默认位、环境套件）；AI 跑 check + 14 测试 + 截图 + 性能预算后 commit。
8. **环境套件**：用户下载 → 探针验收 → CREDITS → 接入 `Scenes/World/LevelArtRoot.tscn` 插槽（碰撞留在 Level01）。
9. **M5/M6**：其余动画/VFX/音频/菜单（MainMenu/PauseMenu 未做；HUD 目标线不做）→ `build_exe.ps1` 实测、README/录屏/GIF、Release、许可清单定稿。D-019 肥料（10 金/+15）仍是待调参项。

## 已知坑 / 实现注意

- **气泡镜头**：`GuideNPC.is_npc_in_camera_view()` 与 `SpeechBubble` 投影判定一致（相机后方 / NPC 本体不在视口 → 隐藏；headless/无相机返回 true）。**真实出生视角阿豆在画面左侧外**：自动首显照常在约 0.75s 发生（逻辑 active），但投影不可见、HUD 提示为正常「按 E 与阿豆对话」；转向阿豆后气泡立即出现、提示变「按 E 继续」。镜头遮挡**不**收起逻辑气泡、不重置进度、不解除自动首显；**背对按 E 不跳句**（`get_prompt`/`interact` 以 `is_bubble_on_screen()` 判定“显示中”）。自动首显不要求镜头入镜（此前一版曾要求，已按 Lead 最终口径改回逻辑 active）。
- **自动首显**：只发生一次（`guide_auto_shown`，不随 `reset_run` 重置）；`guide_met` 只在阿豆旁首次按 E 置 true（不重置）；到点若被面板/距离挡住则每 0.25s 重试，组变/met/已显示则放弃。headless 默认跳过（测试用 `allow_headless_auto_open=true`）；`--shot` 默认跳过（`is_tutorial_suppressed()`）；`--tutorial` 强制（delay 0）；`--tutorial` 下同样要阿豆在镜头内才看到气泡（拍图用 `-Yaw`/`-Camera` 让阿豆入镜）。
- **组 0→1 自动显示**：由 `InventoryPanel` 的 `opened`/`closed` 信号驱动；`opened` 记录当时组；`closed` 时若 `get_guide_group()==1` 且之前是 0、未暂停/无面板、玩家在 `bubble_visible_range` 内 → 显示组 1 第 1 句；否则只亮「!」。只卖核心不触发（`guide_mushroom_delivered` 只在卖出蘑菇时置 true）；`deliver_cores_and_mushrooms()`/`deliver()` 卖蘑菇也会触发。
- **组切换**：`_process`/`refresh_state` 检测 `get_guide_group()` 变化 → 句子进度归 0、隐藏气泡；除 Q7 外不自动显示。卖掉核心不清解锁/阶段（`add_core`/`add_elite_core` 只置 true，`deliver_selected`/`sell_mushrooms` 不清）；**卖掉唯一强化核心不加兜底句**。
- **阶段 4 / 结算**：`BossPlot.on_boss_defeated()` 不再调 `ResultPanel.open()`；只置 `boss_defeated`/`run_active=false` 并 toast；`ResultPanel.open()` 成功才置 `boss_result_shown`（`open_failure()` 不置）；ESC 关闭后可重复流程；`m4_ritual_test` 不再期待“击败即弹结算”；`DevTools --result` 直开保留。
- **自动售货机解锁**：`RunState.is_shop_item_unlocked()`（`pumpkin_seed`←`guide_base_core_obtained`；`boss_seed`←`guide_elite_core_obtained`；其余合法商品 true；未知 false）；`buy_item()` 先判解锁，返回 `get_shop_item_lock_hint()` 原文且不扣钱；`SHOP_ITEMS[*].lock_hint` 供 UI；`--boss-seed` 顺带置 `guide_elite_core_obtained=true`；`--cores` 走 `add_core`、`--elite-cores` 走 `add_elite_core`、`--ritual` 经 `add_elite_core`；`reset_run` 重锁。
- **DevTools 参数**：`--guide-group=<0..4>` 仅在截图流程（带 `--shot`）应用，无 `--shot` 不生效（`_apply_dev_overrides` 仅截图时调用）；`--guide-group` 只置阶段/解锁标记、**不自动冒泡**，配合 `--interact`/`--interact-count`；`--interact` 第 10 帧触发一次 E；`--interact-count=<n>`（dev.ps1 `-InteractCount`，1..10）第 10 帧连续触发 n 次 E（遇到暂停即停）——组 4 用 `-GuideGroup 4 -InteractCount 2`（最后一句→结算）、组 2 第 2 句长文案用 `-GuideGroup 2 -InteractCount 2`；`--boss-seed` 现在顺带解锁霸主种子；`--tutorial` 语义 = 强制气泡自动首显（不暂停），**只保证逻辑首显，不面向阿豆时截图仍看不到气泡；拍气泡截图统一加 `-Yaw 58`（出生视角阿豆在画面左侧外）**；拍自动售货机用 `-PlayerPos "2,1.05,14" -Interact`（解锁再加 `-GuideGroup 2` / `-GuideGroup 3`；不自动冒泡）。`DevTools` 为 `PROCESS_MODE_ALWAYS`，面板暂停期间仍可截图/退出。
- **物品栏输入（D-022 继承）**：`InventoryPanel._handle_input` 同时挂 `_input` 与 `_unhandled_input`；`_opened_frame` 首帧保护；隐藏时仅响应 `inventory` 动作且未暂停/无其它面板；可见时 ESC/Tab 关闭、交付模式 Enter 确认；Tab 在交付模式等同取消（不改数据）；**不再有旧对话组互斥/引用**（`ShopPanel` 与 `InventoryPanel` 各自只判 paused/inventory 等）。
- **空确认 / 索引 / 最低价值**：`InventoryPanel.confirm()` 空选择 → toast、保持打开、不改数据；交付行按价值降序显示但带原数组索引，确认用原索引交 `RunState.deliver_selected`；`consume_core/consume_elite_core` 取最小值索引 `remove_at`（不是 pop_back）。
- **HUD**：`RunState.get_seed_info_text()` 末尾 `[Tab] 物品栏`、核心名“基础核心”；1280 宽不溢出；`HUD` layer 10 在 `SpeechBubble`(9) 之上，气泡底部预留 `BOTTOM_RESERVED=150`，不遮交互提示。
- **真实窗口输入探针**：`Tests/_tmp/d022_input_probe.gd/.tscn`（不入 git）为 D-022 历史探针（Tab/F/Enter/ESC 与 `Input.mouse_mode`）；D-023 截图/验收探针放 `Tests/_tmp/d023_*`。
- **R 输入处理顺序（D-023 真实窗口修复）**：`ResultPanel._unhandled_input` 的 R 分支先 `get_viewport().set_input_as_handled()` 再 `_restart_run()`；原顺序在 `reload_current_scene()` 后旧节点离树、`get_viewport()` 为 null，真实按 R 会报 `SCRIPT ERROR: Cannot call method 'set_input_as_handled' on a null value`。仅调整调用顺序，**不改 R 重开流程 / `reset_run` 语义 / UI / 面板职责**（`ResultPanel` 仍只按 Q11 由阿豆第二次 E 调 `open()`）；**非玩法改动，测试数不变、无需改断言**。
- **HUD 调试行健壮性（D-023）**：`HUD.gd` 仅在 `_debug.visible` 时读取 `_player.get("is_sprinting")`（测试假玩家桩缺该属性按 false 处理，不抛类型转换 SCRIPT ERROR）；**非玩法改动**，只为测试/健壮性。
- 旧坑仍有效：模型运行时 `load` + exists + 占位回退；PowerShell 批量替换含引号文本慎用；`dev.ps1` 为 UTF-8 BOM，其余无 BOM；`Tests/_tmp/` 探针不入 git；旧对话面板已删勿再引用；旧称只在 DECISIONS 旧条目与 D-023 取代关系中出现。

## 红线

旧仓只读；不开 GUI 编辑器；不联网下载素材；只收 CC0/明确 CC-BY；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM；
每节点 check PASS → 中文 commit → 中文四问汇报（做了什么/现在能玩/下一步/需要用户做什么）；不擅自扩范围/改数值；
标题与工程/exe/目录名不改；历史审计与 DECISIONS 旧条目原文不改；二进制资产不进 git；旧交付站与旧对话面板均已删除，勿再引用；
D-023 不改植物/套种/武器/怪物数值与 D-018 蘑菇逻辑；不改 Level01 其它物体/布局（仅移除旧对话面板、加入 SpeechBubble）；
`GuideNPC`/`BossPlot`/`ResultPanel` 等既有位置与碰撞不变；术语只改可见文本；不做自动保留/买回/容量/拖拽/使用丢弃；本轮不做基础操作界面展示（Q5）。

## 最近提交

`df17b20` D-022 物品栏与选择性交付（RunState/InventoryPanel/F 交付/Tab/最低价值消耗/测试） · `587ba74` D-022 文档与交接 · `a71593b` D-021 提交哈希记录 · `2b052a6` D-021 文档同步 · `34ea0e4` D-021 教程/阿豆/回收站替换 · `501e58b` D-019 提交哈希记录 · `7da16af` D-019 文档同步 · `451ee6e` D-019 植物改版 · `da7a05b` D-018 蘑菇 · `602c2f8` D-020 朝向（原记 D-019） · `7c1b12f` D-017 武器调参 · `14cf5c9` D-015 玩法改版。
D-023 提交：{{D023_COMMIT_HASHES}}（待 Lead 提交后回填；建议 2–3 个中文 commit：逻辑/UI/测试；气泡视觉/截图；文档与交接）。
