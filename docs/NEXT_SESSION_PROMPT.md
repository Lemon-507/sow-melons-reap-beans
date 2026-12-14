# 新会话启动提示词（直接复制粘贴给下一个会话）

> 用途：新会话/上下文爆掉后，把下面 `---` 之间的整段内容发给新会话，即可无损续接项目。
> 本文件保存在仓库里，任何会话都可读取最新版本。

---

你是 Sow Melons 作品集垂直切片项目的执行 AI。工作区（可写、唯一根目录）：`D:\GameDev\sow-melons-reap-beans`。旧仓（只读参考/历史回归基准，禁止修改）：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。git 分支 main，当前工作区应干净。

## 第一步：先读这些文件（按顺序）
1. `docs/HANDOFF.md`（现状快照，2026-12-14 D-023 后）
2. `docs/VS_PLAN.md`（里程碑/范围/当前状态/D-023 验收摘要）
3. `docs/TECH_SPEC.md`（工程约定/CLI 命令/测试矩阵/DevTools 参数）
4. `docs/DECISIONS.md`（D-001~D-023；重点：D-003 二进制不入 git、D-008 三层拆分、D-009 主场景由用户亲手设计、D-013 风格冻结、D-015 玩法改版、D-017 武器调参、D-018 蘑菇、D-019 植物改版、D-020 模型朝向、D-021 阿豆、D-022 物品栏与选择性交付、**D-023 阿豆 2D 气泡对话 / 自动售货机种子解锁 / 通关延后结算**）
5. `docs/ARCH_LAYERS.md`（三层契约；GuideNPC/CrashedShip；§5.1 UI 元素）、`docs/ART_BIBLE.md`、`docs/ART_PIPELINE.md`
6. `docs/ASSET_LIST.md`（到货状态）、`docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）
7. `Assets/Licenses/CREDITS.md`（素材许可登记；D-023 未改）

然后先跑基线确认：
`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`
期望 `RESULT: PASS (0 project errors)`；再跑全量 14 个测试（命令见 TECH_SPEC §8），
期望 **14/14 PASS、2637 断言 0 FAIL**（D-023 后，Lead 最终全量；分项见 TECH_SPEC §8 / HANDOFF）。

## 项目状态（截至 2026-12-14，D-023 后）
- 引擎：固定 Godot **4.8.stable.steam.6b1d9928d** 便携版在 `tools/engine/`（不入 git）；`dev.ps1`/`build_exe.ps1` 每次校验 4.8.*；日志噪声白名单 6 条。
- 编号现状：**D-019 = 植物改版、D-020 = 模型朝向（原记 D-019）、D-021 = 阿豆（NPC/坠毁飞船/接管交付）、D-022 = 物品栏与选择性交付、D-023 = 阿豆 2D 气泡阶段对话（4 阶段 5 组）/ 自动售货机种子解锁 / 通关延后结算**；旧条目原文不改。
- M0/M1/M2 已完成；M3 进行中（环境套件暂缓；M4 布局由用户亲手设计）；M5 渐进中（D-021/D-022/D-023 已落地；基础操作界面展示后续另做；MainMenu/PauseMenu 等未做）。
- **新设定（D-023）**：货船「瓜豆号」坠毁 → 搜集能源 → 科研计划 → 基础核心 / 南瓜 / 套种 / 强化核心 → 霸主种子不在科研计划内 → 击败霸主南瓜 → 能源够了回家。保留船名「瓜豆号」与说话人标题「阿豆 · 货船「瓜豆号」」（`TutorialDialogue.SHIP_NAME` / `get_speaker_title()`）。旧设定不再有效（只留在 DECISIONS 旧条目中）。
- **术语（D-023）**：现行文本/文档/测试统一 **基础核心 / 强化核心 / 自动售货机（简称售货机）/ 喷壶**；`金币` UI 与阿豆口里“经费”保留；内部标识符/文件名/节点名/组名不改；旧称只在 DECISIONS 旧条目与 D-023 取代关系说明中出现。
- **D-019（植物，数值不变）**：胡萝卜（种子 20 / 10s / 早收 45 / 萝卜怪 HP30）与南瓜（种子 30 / 15s / 永不变异 / 品质收获 65–90）；套种（15s 直接 5s 预警；20s 强化萝卜怪 HP200 / 伤害20 / 移速2.6；掉强化核心 300 基价）；基础核心 = 步枪门槛（300+1）/ 强化核心 = 霸主仪式投喂；肥料 10 金/+15 品质（上限 2）；品质倍率统一；Q 切胡萝卜↔南瓜；D-017 武器数值不变。
- **D-020 模型朝向（不变）**：Pistol yaw +90、MonsterVisual Model yaw +90、BossVisual.model_yaw_degrees=180（仅视觉包装层）。
- **D-021 阿豆（有效；E 交互/自动开场被 D-023 取代）**：阿豆接管交付；Astronaut/Spaceship 资产与默认摆位 GuideNPC (-1.8,0,11.9)、CrashedShip (-5.8,0,13)；`GUIDE_NAME="阿豆"` / `SHIP_NAME="瓜豆号"`；E/F 交互与 `secondary_interact`/`deliver()` 兼容入口、F 优先级、三层拆分与 `arch_layers_test` 契约保留。
- **D-022 物品栏与选择性交付（有效；菜单交付入口被 D-023 删除）**：
  - **Tab**（InputMap `inventory`=physical_keycode 4194306）打开 `InventoryPanel` 查看模式：只读显示金币/种子（胡萝卜/南瓜/霸主）/肥料/基础核心逐条价值/强化核心逐条价值/蘑菇/装备/核心用途提示/可卖范围；无出售/使用/丢弃按钮；Tab/ESC/关闭按钮关闭；空状态 0/无。
  - **阿豆旁 F（唯一交付入口）** → 交付模式（标题**「交付给阿豆」**；旧「交付物品（阿豆）」字样已清理，D-022 其余 UI 不变）：基础核心逐条一行 + 价值、强化核心逐条一行 + 价值、蘑菇一行（整组全卖/不卖）；默认全不勾选；价值降序显示但保留原数组索引；实时「已选：N 项 · 合计：X 金」；全选/清空/取消/确认交付；Enter 确认、ESC 取消、Tab 关闭（=取消）；空确认不关闭 + toast；确认 → `RunState.deliver_selected` → 关闭 + 恢复 + 捕获鼠标 + `Sfx.play_recycle()` + toast 明细；取消/ESC/Tab 不改数据；无可卖物不打开面板 + toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」。
  - **可卖** = 基础核心 + 强化核心 + 蘑菇；种子/肥料/霸主种子不回收。**无自动保留**（Q6 以后再加）；全卖 = 全选 → 确认。
  - **RunState**：`deliver_selected(normal_indices, elite_indices, sell_mushrooms)`（越界/重复/非数字忽略；原索引删除；返回明细）；旧 `recycle_cores/recycle_elite_cores/sell_mushrooms` 保留；`deliver_cores_and_mushrooms` 委托新逻辑（F 不调用）；`consume_core/consume_elite_core` 移除**价值最低**核心（同值任取）。
  - **InventoryPanel**：layer 28、组 `inventory_panel`、`PROCESS_MODE_ALWAYS`、`opened`/`closed` 信号；与自动售货机/结算/自身互斥；**不再引用旧对话组**；`ShopPanel.open()` 有 paused/inventory 守卫；输入同时挂 `_input` 与 `_unhandled_input`；`_opened_frame` 首帧保护；关闭后 paused=false、mouse_mode=CAPTURED（真实窗口探针验证 0→2，探针在 `Tests/_tmp/d022_input_probe.*`，历史）。
- **D-023 阿豆 2D 气泡阶段对话（新增，权威口径）**：
  - **呈现**：`SpeechBubble`（`Scripts/ui/SpeechBubble.gd` + `Scenes/UI/SpeechBubble.tscn`，CanvasLayer layer 9 < HUD 10，组 `speech_bubble`，`PROCESS_MODE_ALWAYS`，默认隐藏，加入 Level01 根）。只含三个 Label：名字标「阿豆」+ 正文 + 提示「按 E 继续 ▸」（阶段 4 最后一句为「按 E 结算 ▸」）；无标题/页码/菜单/按钮/页脚，全部 `mouse_filter=IGNORE`、不可点击；不暂停、不改鼠标；深色面板+橙金描边（宽 600、正文 19px、自动换行）；跟随 `GuideNPC/BubbleAnchor`（y≈2.3m）投影；相机后方/NPC 不在视口 → 投影响应隐藏；headless 内层安全隐藏。
  - **范围**：`bubble_visible_range=3.6`；离开范围、打开自动售货机/物品栏/交付/结算任一暂停面板、死亡/失败面板、切场景 → 隐藏并收起（`bubble_active=false`，进度保留；回来按 E 重新显示当前句）；不设超时。
  - **镜头遮挡（真实窗口）**：阿豆不在镜头内/相机后方 → 只**投影隐藏**（逻辑 `_bubble_active` 保留，不重置进度、不解除自动首显）；此时 HUD 显正常提示「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」、头顶「!」按未读条件可见；转向阿豆后气泡立即出现、提示变「按 E 继续」。**背对阿豆按 E 不跳句**（按“隐藏→显示当前句”处理、不前进）。headless/无相机视为在镜头内（测试不受影响）。只读接口：`is_bubble_visible()`（逻辑 active）、`is_bubble_on_screen()`（有效可见）、`is_npc_in_camera_view()`。
  - **E 规则**：气泡隐藏 → 显示当前句（不前进）；显示中（按有效可见判定）→ 下一句；组内末句 → 第 1 句循环；切组句子进度归 0；首次在阿豆旁按 E 置 `guide_met=true`（自动首显不算）；组 4 且气泡有效可见时再按 E → 打开通关结算；E 不暂停、不改鼠标。
  - **首次自动显示**：新进程开局约 0.75s 自动显示组 0 第 1 句（逻辑气泡打开）；不暂停、可走开；不置 `guide_met`；`guide_auto_shown=true`；只发生一次（R 重开不自动显示；新启动才再发生）。**出生默认视角阿豆在画面左侧外**：自动首显照常发生，但投影不可见、HUD 正常提示；转向阿豆即可看到气泡。headless（`check`/测试）与 `--shot` 默认跳过；`--tutorial`/`-Tutorial` 强制（delay 0）；测试可 `allow_headless_auto_open=true`。
  - **头顶「!」**：条件 = `not guide_met` 或 当前组 > `guide_group_seen` 或 `boss_defeated and not boss_result_shown`；实际可见 = `has_unread_guide_content()` 且气泡未在屏幕上显示；显示任一句 → `mark_guide_group_seen()`（`max`，只增不减）；首次 E 后熄灭；阶段 4 保持到结算打开。
  - **4 阶段 5 组**（组名/句数 3/3/3/3/1；当前组=最高命中）：0 阶段 1「落地」· 初见（开局）；1 阶段 1「落地」· 交付蘑菇后（首次卖出 ≥1 朵蘑菇；只卖核心不触发）；2 阶段 2「变异与套种」（首次获得基础核心）；3 阶段 3「霸主计划」（首次获得强化核心）；4 阶段 4「通关后」（击败霸主南瓜）。获得=首次入包；卖核心不清解锁、阶段不倒退；卖掉唯一强化核心不加兜底句。
  - **台词**：全文以 `Scripts/systems/TutorialDialogue.gd` 的 `GROUP_LINES` 为准（`GROUP_NAMES` / `GROUP_LINES`；`get_group_count/get_group_name/get_group_sentences/get_sentence/get_sentence_count`；`get_speaker_title()`）；D-023 记录交付时的 13 句逐字快照（含标点）；不含 WASD/E/Tab 等基础操作教学（Q5）；无占位符。以后用户可只改该文件逐句改字，测试只锁组结构/触发/关键短语（改到关键短语/组名/触发时才需同步 `m5_tutorial_test`）。
  - **组切换自动显示**：只 组 0→1 且是 `InventoryPanel` 打开到关闭期间发生 + 关闭后无暂停/无面板 + 玩家在 `bubble_visible_range` 内 → 自动显示组 1 第 1 句（不在范围或面板仍开 → 只亮「!」）；其它组切换只亮「!」；由 `opened`/`closed` 驱动。
  - **R 重开**：重置 `guide_group_seen`/`guide_mushroom_delivered`/`guide_base_core_obtained`/`guide_elite_core_obtained`/`boss_defeated`/`boss_result_shown`；**不重置** `guide_met`/`guide_auto_shown`（R 后不自动冒泡、初始「!」不再亮）。
  - **通关流程（Q11）**：① 击败霸主南瓜 → 不弹结算、`boss_defeated=true`、`run_active=false`（停表，评级按击杀时用时）、toast 引导回阿豆、「!」亮、可自由走动；② 回阿豆按 E → 阶段 4 最后一句 + 「按 E 结算 ▸」；③ 再按 E → 关闭气泡 + `ResultPanel.open()`（用时/评级）+ `boss_result_shown=true`、「!」熄灭；④ ESC 关闭可重复（E 最后一句 → E 再结算）；⑤ 死亡仍立即失败面板；`--result` 直开保留。
  - **自动售货机解锁（Q2）**：南瓜种子←首次获得基础核心；霸主种子←首次获得强化核心；永久（卖核心不重锁；R 重开才重置）；锁定商品灰显/禁用 + 提示「未解锁：获得基础核心后解锁」/「未解锁：获得强化核心后解锁」；`buy_item` 同步拒绝返回提示原文、不扣钱；其它商品始终可买（价格/条件不变；步枪仍 300 金 + 1 基础核心）。
  - **F / Tab**：F 在阿豆旁打开交付面板（唯一交付入口）；Tab 物品栏；旧对话面板与菜单交付入口已删除（旧对话组不存在）。
  - **DevTools / dev.ps1**：`--tutorial`（`-Tutorial`）强制气泡自动首显（延迟 0）；`--guide-group=<0..4>`（`-GuideGroup`）置累积阶段/解锁标记（1 卖过蘑菇 / 2 基础核心 / 3 强化核心 / 4 击败霸主；不自动冒泡；仅在带 `--shot` 的截图流程应用）；`--interact` 第 10 帧触发一次 E；`--interact-count=<n>`（`-InteractCount`，1..10，隐含 `--interact`）连续触发 n 次 E（遇暂停即停；组 4 用 `-GuideGroup 4 -InteractCount 2`、组 2 第 2 句用 `-GuideGroup 2 -InteractCount 2`）；`--boss-seed` 顺带置强化核心已获得（解锁霸主种子）；`--cores` 走 `add_core`、`--elite-cores` 走 `add_elite_core`、`--ritual` 经 `add_elite_core`。`DevTools` 为 `PROCESS_MODE_ALWAYS`，面板暂停时仍可截图/退出。
  - **测试**：无新增测试文件；`m5_tutorial_test` 重写（关键短语断言，13 句逐字由 Lead 一次性核对）、其余按新规则/术语适配。全量 **14/14 PASS、2637 断言、0 FAIL**（`m5_tutorial_test` = 1058、`m5_inventory_test` = 495、`arch_layers_test` = 129；分项 m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1058、m5_inventory=495、arch_layers=129；Lead 最终全量）。
- **资产**：无新增（D-023 未改 CREDITS）：Pistol / Assault_Rifle / Pitchfork / WateringCan / Carrot / CarrotCharacter / Pumpkin（CreativeTrio 霸主南瓜）/ Pumpkin（Quaternius 普通南瓜）/ Astronaut + Spaceship（Quaternius）/ Kenney spark_04 / kill_it.ogg。`SpeechBubble` 用现有深色面板 + 橙金描边 + 中文字体。
- **现有文档清理约定**：现行文档（README、TECH_SPEC、ARCH_LAYERS、HANDOFF、NEXT_SESSION_PROMPT、VS_PLAN、ASSET_LIST、ENVIRONMENT_SLOTS）统一使用新术语（基础核心 / 自动售货机 / 喷壶），不得出现已清理的旧称；旧称只在 DECISIONS 旧条目与 D-023 取代关系段出现。`docs/ART_BIBLE.md`、`docs/ART_PIPELINE.md` 暂不在 D-023 清理范围（如需清理请先问 Lead/用户）。
- **未开始 / 待办**：基础操作界面展示（Q5，后续另做）；用户试玩 D-023；D-023 截图 `docs/images/m3_d023_*`（9 张，已落盘 `docs/images/`：`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`、`m3_d023_result.png`、`m3_d023_shop_locked.png`、`m3_d023_shop_pumpkin_unlocked.png`、`m3_d023_shop_boss_unlocked.png`；拍气泡需面向阿豆 `-Yaw 58`）；M4 Art Pass（用户亲手布局/重摆）；自动保留按钮以后再加；NPC 动画待定；M5 其余打磨（动画、音频总线、MainMenu/PauseMenu 等）；M6（`build_exe.ps1` 尚未实测）。
- 最近提交：`df17b20`(D-022 物品栏与选择性交付) `587ba74`(D-022 文档与交接) `a71593b`(D-021 提交哈希记录) `34ea0e4`(D-021 阿豆/接管交付) `2b052a6`(D-021 文档同步) `451ee6e`(D-019 植物改版) `da7a05b`(D-018 蘑菇) `602c2f8`(D-020 朝向，原记 D-019) `7c1b12f`(D-017) `14cf5c9`(D-015)；D-023 提交：`d69523f`(逻辑/UI/测试/文档同步) `49707bf`(气泡视觉/截图)，docs 交接收尾（本文件所在提交）。

## 接下来该做什么（先问用户再动手）
1. **等用户试玩 D-023 的反馈**：气泡显示/翻页/自动首显（出生视角需转向阿豆才看到气泡；背对 E 不跳句）、组 0→1 自动显示、自动售货机解锁（南瓜/霸主种子灰显→解锁）、阶段 4 流程（击败 BOSS 停表→回阿豆 E 最后一句→E 结算→ESC 可重复）、R 重开不自动冒泡、术语与设定。不要擅自改 D-019 数值；改台词只改 `Scripts/systems/TutorialDialogue.gd`（测试只锁关键短语，改到关键短语/组名/触发时再同步 `m5_tutorial_test`）。
2. **基础操作界面展示（Q5）**：本轮不做；后续另做时更新 README/文档/测试，且不改阿豆台词中的“不教操作”口径。
3. **已完成的收尾（Lead）**：断言数/分项已填（2637；分项见 TECH_SPEC §8；`m5_tutorial_test`=1058、`m5_inventory_test`=495、`arch_layers_test`=129）；D-023 提交哈希已记录（HANDOFF/NEXT“最近提交”）；9 张截图已落盘 `docs/images/` 且文件名与文档一致；`check` + 14 测试全绿；CREDITS 无需更新（本轮无新素材）。
4. **以后再加（D-022 Q6）**：自动保留按钮；未列入：买回、容量、拖拽、使用/丢弃。
5. **可选 NPC 动画**：待定（默认静态 Idle，保留 AnimationPlayer；Idle 循环/靠近 Wave 按 D-008 逻辑信号 + VisualController 驱动）。
6. **用户下载环境套件** → 探针 → CREDITS → 接 `Scenes/World/LevelArtRoot.tscn`（碰撞留 Level01）。
7. **M4**：用户亲手设计/重摆（含 GuideNPC/CrashedShip 位置、`BubbleAnchor` 随节点移动）→ AI check + 14 测试 + 截图 + 性能预算 → commit。
8. **M5/M6**：其余打磨（MainMenu/PauseMenu 未做；HUD 目标线不做）→ `build_exe.ps1` 实测、README/录屏/GIF、Release、许可定稿。D-019 肥料（10 金/+15）仍是待调参项。

## 红线与工作方式
- 旧仓只读；AI **不开 GUI 编辑器**，全部 CLI（`--headless`/`--import`/`--quit-after`）。
- 不联网下载素材：用户浏览器下载到 `Assets/_inbox/`（有 `.gdignore`）；AI 只做导入/整理/登记。
- 素材只收 CC0/Public domain 或明确 CC-BY；每件在 `Assets/Licenses/CREDITS.md` 登记；二进制资产不入 git（D-003）；`tools/engine/` 不入 git。
- 编码：`.ps1` UTF-8 **with BOM**；`.gd/.tscn/.tres/.md` UTF-8 **无 BOM**；日志/临时输出走 `logs/`、`Tests/_tmp/`（gitignored）。
- 每个节点：`tools/dev.ps1 check` PASS → 按逻辑中文 commit → **中文四问汇报**（做了什么 / 现在能否玩 / 下一步 / 需要用户做什么）。
- 不擅自扩范围/改数值/改标题/改关卡布局/改武器数值/改蘑菇规则；历史审计 `docs/audits/*.md` 与 DECISIONS 旧条目原文不改；不做自动保留/买回/容量/拖拽/使用丢弃；不做基础操作界面展示（Q5）；D-023 不改 Level01 其它物体/布局、`GuideNPC`/`BossPlot`/`ResultPanel` 既有位置与碰撞不变。
- 关键架构契约：三层拆分（逻辑根 / Visual 子场景无碰撞 / Collision+AimArea+锚点），逻辑只发信号、VisualController 驱动视觉/音频；视觉只读逻辑；模型运行时 load + exists + 占位回退；UI 元素（SpeechBubble/InventoryPanel/ShopPanel/ResultPanel/HUD）为 CanvasLayer、不属实体三层契约；SpeechBubble 纯展示、mouse_filter=IGNORE、不暂停不改鼠标；GuideNPC 逻辑根不操作 Visual、只通过 SpeechBubble 公开 API 更新文本；UI PROCESS_MODE_ALWAYS（暂停时仍可输入/截图）。
- 已知坑：真实出生视角阿豆在画面左侧外 → 自动首显照常（逻辑 active）但投影不可见、HUD 正常提示，转向阿豆才看到气泡；镜头遮挡只投影隐藏（不置 `bubble_active=false`）、背对 E 不跳句；`get_prompt`/`interact` 以 `is_bubble_on_screen()` 判定“显示中”；`HUD.gd` 调试行仅在 `_debug.visible` 时读取 `is_sprinting`（假玩家桩不报 SCRIPT ERROR；非玩法改动）；`ResultPanel` 的 R 分支先 `get_viewport().set_input_as_handled()` 再 `_restart_run()`（避免 reload 后旧场景离树、`get_viewport()` 为 null 的 SCRIPT ERROR；非玩法改动，R 流程/重置语义/UI 不变）；`--guide-group` 只在带 `--shot` 时应用；`--interact-count` 遇暂停停止；Q7 自动显示只由 InventoryPanel 关闭触发；`guide_met`/`guide_auto_shown` 不随 reset 重置；卖掉唯一强化核心无兜底句；`BossPlot` 击败不弹结算；`ResultPanel.open()` 才置 `boss_result_shown`；`ShopPanel` 锁定商品禁用+提示、`buy_item` 锁定不扣钱；headless 下 `Input.mouse_mode` 不可观测（测试用 `last_mouse_mode` + 真实窗口探针）；Tab 用 `_input` 先拿（焦点）；首帧保护；`InventoryPanel.confirm()` 空选择保持打开；`deliver_selected` 用原索引（显示降序）；`consume_core/consume_elite_core` 取最低值；`ShopPanel.open()` 有 paused/inventory 守卫；PowerShell 批量替换含引号文本慎用；`dev.ps1` 为 UTF-8 BOM；`Tests/_tmp/` 探针不入 git。
- 测试：`m5_tutorial_test`（1058）核对 5 组结构/句数/组名/关键短语（不写死整句；交付时 13 句逐字由 Lead 用一次性校验核对，含标点）；气泡/自动首显/「!」/阶段 4/解锁/清理；`m5_inventory_test`（495）为物品栏/交付/互斥；`arch_layers_test`（129）含 `BubbleAnchor` 与 `SpeechBubble` 非实体守卫；headless 自动首显测试显式 `allow_headless_auto_open=true`；m1/m3_economy 等实例化 Level01 依赖 headless 默认不自动冒泡。

## 常用命令
```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 试玩（全新启动约 0.75s 自动显示；出生视角阿豆在画面左侧外，转向阿豆即可看到气泡）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name>      # 截图（默认不自动显示气泡）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g0 -Tutorial -Yaw 58  # 强制首显 + 面向阿豆，拍组 0 气泡
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g3 -GuideGroup 3 -Interact -Yaw 58  # 组 3 气泡
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name result -GuideGroup 4 -InteractCount 2 -Yaw 58  # 阶段 4 真流程：E 最后一句 → E 打开结算（或 -Result 直开 02:03）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name shop_locked -PlayerPos "2,1.05,14" -Interact  # 自动售货机锁定（解锁再加 -GuideGroup 2/3）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name> -Scene res://Tests/_tmp/<probe>.tscn -ShotFrames 40
tools/engine/godot.exe --headless --path . --script res://tools/probe_glb.gd -- res://Assets/.../x.glb
```
测试列表（14）：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / m5_tutorial / m5_inventory / arch_layers。
DevTools 仅测试/截图参数：`--give-seeds=<id>:<n>,...`、`--elite-cores=<n>`、`--tutorial`、`--guide-group=<0..4>`、`--interact-count=<n>`（`--ritual` 自动补 1 个强化核心；`--boss-seed` 顺带解锁霸主种子；`--seed=carrot|pumpkin` 需先有种子；`--guide-group` 只在带 `--shot` 时应用）。

## 现在开始
先读 HANDOFF 与上述文档、跑一次 `check` + 全量 14 测试确认基线，然后**等待用户给出本轮具体任务**（D-023 试玩反馈 / 基础操作界面展示 / 环境套件到货 / 开始 M4），不要自行开工大改。

---
