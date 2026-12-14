# HANDOFF — 现状快照（2026-12-14，D-024 后）

> 给下一位执行 AI：先读本文件，再读 `docs/NEXT_SESSION_PROMPT.md`（可直接粘贴给新会话的完整启动上下文）。
> 项目：Sow Melons, Reap Beans! — 作品集/求职展示用垂直切片（Godot 4.8，单关）。
> 工作区（唯一根目录）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。

## 里程碑状态

| 里程碑 | 状态 |
|---|---|
| M0 基建 | ✅ 固定 Godot 4.8.stable 便携引擎 + dev.ps1/build_exe.ps1 4.8 白名单 + git 基线 |
| M1 移植 | ✅ 旧仓 v0.5.0 逻辑/场景/资源/10 测试移植（后扩为 15 测试体系，check PASS） |
| M2 美术管线 Spike | ✅ 四件套（枪/作物 4 阶段/萝卜怪/VFX+音效）+ 三层拆分（D-008）+ 试玩修复 + **风格冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 🚧 进行中：武器链/BOSS/普通南瓜/宇航员/飞船资产 ✅；D-015 玩法改版 ✅；D-017 武器调参 ✅；D-018 蘑菇避障+E 键采集 ✅；D-019 南瓜/套种/强化萝卜怪/强化核心 ✅；D-020 模型朝向修正 ✅；D-021 阿豆（坠毁飞船+NPC）接管交付 ✅；D-022 物品栏（Tab）与选择性交付（F 打开交付面板）✅；D-023 阿豆 2D 气泡阶段对话（4 阶段 5 组）+ 自动售货机种子解锁 + 通关延后结算 ✅；**D-024 HUD 界面优化（工具快捷栏 / 单槽种子栏 / 基础操作行 / 3D 微缩图标）✅**；环境套件暂缓 |
| M4 Art Pass | ⏸ 未开始（**主场景布局由用户亲手设计**，D-009；AI 只做资产接线/回归/截图；D-021 的 NPC/飞船默认摆位待用户重摆） |
| M5 打磨 / M6 包装 | 🚧 渐进中：D-021 阿豆、D-022 物品栏/交付、D-023 气泡对话/解锁/通关流程、**D-024 HUD 优化与基础操作行（Q5 关闭）**已落地；NPC 动画待定；自动保留按钮以后再加；其余打磨、MainMenu/PauseMenu、M6 包装未开始 |

## 当前玩法规则（D-015 + D-017 + D-018 + D-019；D-020 仅视觉；D-021 阿豆；D-022 物品栏/交付；D-023 气泡/解锁/延后结算；D-024 仅 HUD/信号）

- **设定（D-023）**：货船「瓜豆号」坠毁 → 必须重新搜集足够多的能源才能启动飞船 → 科研计划正常进行 → 基础核心 / 南瓜 / 套种 / 强化核心 → 霸主种子不在科研计划内 → 击败霸主南瓜 → 能源够了回家。保留船名「瓜豆号」、说话人标题「阿豆 · 货船「瓜豆号」」（`TutorialDialogue.SHIP_NAME` / `get_speaker_title()`；气泡名字标只显示“阿豆”）。
- **命名 / 术语（D-023）**：作物 = **胡萝卜**（carrot.tres）/ **南瓜**（pumpkin.tres）；怪物 = **萝卜怪**（carrot_monster）/ **强化萝卜怪**（carrot_monster_elite）；核心 = **基础核心** / **强化核心**；自动售货机（可简称售货机）；工具 = **喷壶**；BOSS 正名 **霸主南瓜**；NPC = **阿豆**（`GUIDE_NAME`）。内部标识符 / 文件名 / 节点名 / 组名（`core_values` / `add_core` / `ShopTerminal` / `ShopPanel` / `shop_panel` 等）不改；现行文档与玩家可见文本统一新术语，旧称只留在 DECISIONS 旧条目与 D-023 的取代关系说明中。
- **开局**：0 金；初始草叉+喷壶；HUD 底部工具快捷栏 4 格 1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪（1/2 初始有 3D 微缩图标，3/4 空槽仅数字；D-024）；地上随机刷蘑菇（8s/次、上限 6、开局 3 朵；避障 + 间距 2.0m/玩家 2.5m），靠近后按 E 采集（交互 2.0m），**按 F 在交付面板勾选后卖给阿豆**，每朵 20 金。标题 **"Sow Melons, Reap Beans!" 保留**；project/export/exe/目录名不改。
- **HUD（D-024 改版；`Scenes/UI/HUD.tscn` + `Scripts/ui/HUD.gd`；HUD layer 10、`SpeechBubble` layer 9）**：
  - **画布与左上**：画布为 **1152×648 逻辑像素**（`canvas_items` 拉伸，1280×720 与 1920×1080 等比缩放）。`Root/HPBar` + `HPText` 移到左上、位于 `TimerLabel` 正上方；**HP 条宽度由 260 收窄为 232（x=16..248、y=12..42，高 30）是为在 1152 逻辑宽下与 640 宽居中的 `BossBar`（逻辑 x=256 起）留 8px 间隙、避免重叠**；HP 文本/样式/高度/受击红闪逻辑不变。`TimerLabel` 在 HP 下方（y=48）；`Debug`（F3 切换、默认隐藏）在用时下方（y=78）。**既有布局说明**：`BossBar` 与 `CropInfo`（右上）同显时本来就会重叠（D-023 既有布局、同显极少），本轮按要求保持原位不改。
  - **底部工具快捷栏**：`Root/ToolBar` 居中，`ToolSlot1..4` 每格 92×92、间隔 10、底 -36；每格常驻数字 `Number`（1–4），已拥有时含 `Icon`（`ItemIcon3D`）；顺序固定 草叉/喷壶/手枪/步枪；1/2 初始有模型，3/4 空槽仅数字。状态：已拥有未选中 = normal；选中 = 橙金 `Color(1, 0.88, 0.4)` 描边 + 略亮底；空槽 = dark + 低透明描边且**永不选中**。未拥有的 3/4 按 1–4 仍 toast「未拥有该装备（自动售货机购买）」，HUD 不高亮。工具栏不响应鼠标；所有 HUD `Control` `mouse_filter=IGNORE`。
  - **基础操作行**：`Root/Controls`（保留节点名）在工具栏正下方（底 -8、字号 13px、小号灰字、单行居中、不换行），逐字：`WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互 · 左键 使用工具 · 1-4 切换工具 · Q 切换种子 · F 施肥/交付 · Tab 物品栏`；旧灰盒占位提示整行删除（已清理）。`Root/Prompt` 移到工具栏上方（**顶 -172 / 底 -142**；上移 6px 以避开 `AmmoInfo` 的 y=508..538 矩形，与 `ToolBar` 顶 y=520 间距 14）。
  - **右侧单槽种子栏**：`Root/SeedBar/SeedSlot`（84×84，**贴右 16 逻辑 px**（约 18px@1280）、垂直略偏上；@1152 时 Slot x=1052..1136；`Icon_carrot`/`Icon_pumpkin` 二选一缓存显示 + `Count` `×N`，`×1` 也显示）+ 下方 `Root/SeedBar/SeedHint`（宽 108、居中于槽；逐字 `按Q切换种子`）。只显示当前选中种子；显示条件：两种库存都 > 0 → 当前选中种 + 数量 + 提示；只有一种 → 显示该种（当前选中已空时兜底唯一有库存的种）+ `×N` 并隐藏 Q 提示；两种都 0 → 空槽（`Count` 隐藏且文本为空、`SeedHint` 隐藏、无霸主种子；空槽 dark、非空 normal；图标缓存不影响空槽可见性）；Q 切换模型/数量同步；选中种用完由 `consume_seed` 自动切换（都没有则空槽）；霸主种子不在此栏（仍在 Tab 物品栏/自动售货机/霸主地块）；不遮挡右下 `AmmoInfo`/`GoldLabel`、右上 `CropInfo`、顶部 `BossBar`。
  - **保留/删除**：`AmmoInfo`/`GoldLabel`（右下）、`BossBar`（顶部居中 640 宽）、`CropInfo`（右上）、`Crosshair`、`Toast`、`HitFlash` 原位/原样；旧底部种子信息行已删除，基础/强化核心、蘑菇、肥料计数不再常驻 HUD，改由 **Tab 物品栏**查看。
  - **`ItemIcon3D`**（`Scripts/ui/ItemIcon3D.gd`，`class_name ItemIcon3D`，`extends Control`，**纯代码单文件、无独立 `.tscn`**）：透明 SubViewport（256×256、`own_world_3d` 独立世界）+ 正交 Camera3D（统一 3/4 视角：yaw 32°/仰角 22°）+ 灯光（WorldEnvironment 环境光 + 主光 + 补光）+ 运行时加载既有 GLB（`ResourceLoader.exists` 检查；缺失/失败回退 2D 占位 `Fallback` 子节点，不报错）；同 item 幂等；静态姿势、不播动画；**一次性渲染**（`UPDATE_ONCE`，非 `UPDATE_ALWAYS`，不每帧重渲；4.8 中属性保持 1、不自动回写 0）；懒加载（HUD 首次拥有/有库存才创建）；上限 **6 个**视口（4 工具 + 2 种子缓存；`reset_run` 后工具图标移除、种子图标缓存隐藏但保留）；AABB（顶点投影包围）归一 + 统一 3/4 视角，各物品 `fill` 0.86–0.90；映射 `pitchfork→Pitchfork.glb`、`watering_can→WaterCan.glb`、`pistol→Pistol.glb`、`rifle→Assault_Rifle.glb`、`carrot→Carrot.glb`、`pumpkin→Pumpkin.glb`；API `setup(item_id, override_path="")->bool`、`has_model()`、`is_fallback()`、`get_item_id()`、`get_model_path()`、`get_model()`、`get_subviewport()`；复用已有素材、无新下载、**CREDITS 不变**。HUD 只读测试接口（仅测试/自动化）：`get_tool_slot_state(slot)`、`get_seed_slot_state()`、`get_controls_text()`。
  - **`RunState` 信号**：新增 `tools_changed()`（买手枪/步枪、`select_tool`/`select_tool_by_id` 实际改变 current 时、`reset_run` 时 emit）；`seed_changed` 在 `buy_item` 买到任意种子（胡萝卜/南瓜/霸主）时也 emit；买胡萝卜/南瓜种子后若 `seed_count(selected_seed_id) <= 0` 则自动选中刚买的种子（买霸主种子不自动选中）；`consume_seed` 自动切换沿用。HUD 订阅 `seed_changed`/`tools_changed` 并在回调中同步金币，**暂停面板（自动售货机）里购买后立即刷新**（不只靠 `_process`）；未新增 `gold_changed` 信号。价格/解锁/玩法/D-022 最低价值消耗/D-023 解锁/气泡/通关流程不变。
  - **`SpeechBubble`**：底部 `BOTTOM_RESERVED` 由 150 调大到 **184**（Prompt 顶边距底 172；气泡底 ≤ 底-184，留约 12px）；`SpeechBubble` 仍 layer 9 < HUD 10；`arch_layers_test` 不变通过（129 断言；`BOTTOM_RESERVED` 无单独测试断言，属代码常量/文档约定）。
  - **DevTools / dev.ps1**：`--grant-tools=<id,id>`（`-GrantTools`；授予并自动选中最后一把新工具，可被 `--tool` 覆盖）、`--grant-seeds=<id>:<n>,...`（`-GrantSeeds`；既有 `--give-seeds` 的别名；授予后若当前选中种子无库存则自动选中 Q 循环内第一种有库存的种子；`--give-seeds` 共用该逻辑）、shot `-Resolution <WxH>`（默认 `1280x720`，如 `1920x1080`）；均为截图流程参数（带 `--shot`），不破坏现有 `--shot`/`--tutorial`/check 流程。
  - **测试**：新增 `Tests/m5_hud_test.gd/.tscn`（第 15 个测试，811 断言；`Tests/m5_hud_test.gd.uid` 随 import 生成并提交）；`m3_coplant_test`（283，不变）/`m3_economy_test`（264，不变）/`m5_inventory_test`（495→493，−2）/`m5_tutorial_test`（1058→1060，+2）适配旧 HUD 断言（旧种子信息文本节点/API 不保留）；`arch_layers_test` 未改（129）；全量 15/15 PASS、3448 断言（Lead 最终全量）。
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
  - **互斥/输入**：自动售货机/结算/物品栏任一暂停面板打开时 Tab/E/F 不叠开另一个；`InventoryPanel` 与自动售货机/结算/自身互斥，不再引用旧对话组；`InputMap` 新增 `inventory`=Tab（4194306），其它键位不变；HUD 底部操作行含 `Tab 物品栏`，核心/蘑菇/肥料计数由 Tab 物品栏查看（D-024）；`InventoryPanel` 属 UI 层（CanvasLayer layer 28，组 `inventory_panel`，PROCESS_MODE_ALWAYS，有 `opened`/`closed` 信号）。
- **自动售货机解锁（D-023 Q2）**：南瓜种子 ← 首次获得基础核心；霸主种子 ← 首次获得强化核心；永久（卖核心不重锁；R 重开才重置）。锁住商品灰显/禁用 + 提示「未解锁：获得基础核心后解锁」/「未解锁：获得强化核心后解锁」；`RunState.buy_item()` 同步拒绝并返回提示原文、**不扣钱**；面板打开/刷新按最新解锁显示；解锁后可买。其它商品始终可买（价格/条件不变；步枪仍 300 金 + 1 基础核心；强化核心不能买步枪；Q 仍只在胡萝卜↔南瓜间循环）。
- **胡萝卜**：种子 20 金；10s 成熟（5+5）→ 5s 窗口可按 E 早收 45 → 5s 预警（仍可早收 45）→ 20s 萝卜怪（HP30 / 伤害8 / 移速3.5 / 距离1.5 / 冷却1.0）；缺水成长 ×1.5 → 12.5s 成熟；杀怪掉基础核心（基础 100）。
- **南瓜**：种子 30 金（需先获得基础核心解锁）；15s 成熟（5+10）；**永不变异**；成熟后按 E 收获按品质结算（基础 60 × 品质倍率：care 80→82、100→90、40→65）；成熟后不能套种。
- **套种**：仅南瓜未成熟（发芽/成长中）且选中胡萝卜可 E 套种（消耗 1 胡萝卜种子）；混种体沿用南瓜进度与照料、等效一株（单进度/单份水肥虫/品质），不可采收；15s 到成熟点跳过 MATURE 直接 5s 异变预警（不可 E 收获）→ 20s 强化萝卜怪（HP200 / 伤害20 / 移速2.6 / 距离1.5 / 冷却1.0）；两株一起消失；击杀掉**强化核心**（基础 300）并清空地块。套种时机（0s/8s）不影响 15s/20s 时间点。
- **核心**：基础核心 = 步枪门槛（购买消耗 1 个，优先最低价值）/ 交付面板勾选卖钱；强化核心 = **霸主南瓜仪式第 3 步投喂**（消耗 1 个，优先最低价值，基础核心不能顶替）/ 交付面板勾选卖钱。基础/强化核心、蘑菇、肥料计数不再常驻 HUD（D-024），按 Tab 物品栏查看；拾取物青=基础、橙金=强化（更大）。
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

当前：`check` PASS（0 project errors、1 条证书噪声）；**15/15 测试 PASS，3448 断言 / 0 FAIL**（分项：m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1060、m5_inventory=493、arch_layers=129、m5_hud_test=811；D-024 后，**Lead 最终全量**）。
测试名（15）：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / m5_tutorial（D-023 重写；D-024 适配 HUD 断言）/ m5_inventory（D-024 适配）/ **m5_hud（D-024 新增，第 15 个）** / arch_layers（D-024 未改实体契约）。
重点分项：`m5_hud_test` = 811、`m5_tutorial_test` = 1060、`m5_inventory_test` = 493、`arch_layers_test` = 129。变化：`m5_inventory_test` 495→493（−2）、`m5_tutorial_test` 1058→1060（+2）、`m5_hud_test` 新增 811；总 2637→3448（+811；4 个旧测试内部替换净 0）。
D-024 验收：`check` PASS；15/15 测试全绿（3448 断言、0 FAIL，Lead 最终全量）；真实窗口验收：D-024 临时探针 `Tests/_tmp/d024_window_probe` + 真实窗口 1280×720：**75 checks / 0 failed**；icon-dev 组件探针 headless 275 / 真实窗口 394 checks 全过；BossBar 实拍探针 `overlap=false`；日志仅证书噪声、0 SCRIPT ERROR；截图 6 张已落盘 `docs/images/`：`m3_d024_hud_initial.png`、`m3_d024_hud_tools.png`、`m3_d024_hud_seeds.png`、`m3_d024_hud_seed_carrot.png`、`m3_d024_hud_1280.png`、`m3_d024_hud_bossbar.png`；1920×1080 与 1280×720 实拍自查；旧截图不重拍；用户实机试玩待办。
D-023 验收（历史）：`check` PASS；14/14 测试全绿（2637 断言、0 FAIL，Lead 最终全量）；真实窗口自动探针 **166 checks / 0 failed**（visual-qa：真实 E/F/Tab/Enter/ESC/R + 鼠标点击自动售货机购买；日志仅证书噪声、0 SCRIPT ERROR；含 R 修复后复测）；9 张截图已落盘 `docs/images/m3_d023_*`。

D-024 截图命令（6 张，已落盘 `docs/images/`；1920×1080 与 1280×720 实拍；旧截图不重拍）：
```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d024_hud_initial -Resolution "1920x1080" -ShotFrames 70
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d024_hud_tools -Resolution "1920x1080" -GrantTools "pistol,rifle" -ShotFrames 70
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d024_hud_seeds -Resolution "1920x1080" -GrantSeeds "carrot:2,pumpkin:1" -Seed pumpkin -ShotFrames 70
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d024_hud_seed_carrot -Resolution "1280x720" -GrantSeeds "carrot:2" -ShotFrames 70
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d024_hud_1280 -Resolution "1280x720" -GrantTools "pistol,rifle" -GrantSeeds "carrot:2,pumpkin:1" -Seed pumpkin -ShotFrames 70
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d024_boss_hud_probe.tscn -Name m3_d024_hud_bossbar -Resolution "1920x1080" -ShotFrames 120
```
对应文件名：`m3_d024_hud_initial.png`（1920×1080 初始：HP/用时/工具栏 1·2 图标 + 3·4 空槽/种子空槽/Prompt/操作行/金币）、`m3_d024_hud_tools.png`（1920×1080 四工具图标，槽 4 步枪橙金选中；`-GrantTools "pistol,rifle"`）、`m3_d024_hud_seeds.png`（1920×1080 两种种子库存，选中南瓜 ×1 + Q 提示）、`m3_d024_hud_seed_carrot.png`（1280×720 仅胡萝卜 ×2，无 Q 提示）、`m3_d024_hud_1280.png`（1280×720 密排：四工具 + 步枪选中 + 两种种子 + 南瓜选中 + Q 提示 + Prompt + Ammo/Gold，验证不溢出/不重叠）、`m3_d024_hud_bossbar.png`（1920×1080 BossBar 实拍：HP 条右缘 248 逻辑 / BossBar 左缘 256 逻辑，8px 间隙、不重叠；临时探针 `Tests/_tmp/d024_boss_hud_probe`，不入 git）。

D-023 截图命令（历史；旧截图不重拍；9 张已落盘 `docs/images/`；**拍气泡必须让阿豆入镜：`-Yaw 58`**；`-Tutorial` 只保证逻辑自动首显，不面向阿豆时截图仍看不到气泡）：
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

已接入：Pistol、Assault_Rifle、Pitchfork、WateringCan、Carrot、CarrotCharacter（萝卜怪/强化萝卜怪）、Pumpkin（CreativeTrio，霸主南瓜）、Pumpkin（Quaternius，普通南瓜）、Astronaut（Quaternius，NPC 阿豆）、Spaceship（Quaternius，坠毁飞船）、Kenney spark_04、Kenney kill_it.ogg。**D-023/D-024 无新素材 / CREDITS 不变**；`SpeechBubble` 沿用现有深色面板 + 橙金描边与中文字体；`ItemIcon3D` 复用既有武器/作物 GLB（无新下载、不改 CREDITS）。
原始包留 `Assets/_inbox/`（含 `.gdignore`）；许可全部登记 `Assets/Licenses/CREDITS.md`（含 Astronaut/Spaceship 与两条 Pumpkin 署名）。
待用户：环境套件（暂缓，M4 布局前下载）；可选害虫低模；可选普通南瓜替换。

## 文档索引

`docs/VS_PLAN.md`（里程碑/范围/D-024 验收摘要）· `docs/TECH_SPEC.md`（工程约定/命令/测试矩阵/DevTools 参数）· `docs/DECISIONS.md`（D-001~D-024；D-019 植物、D-020 朝向、D-021 阿豆、D-022 物品栏/选择性交付、D-023 气泡阶段对话/自动售货机解锁/通关延后结算、**D-024 HUD 界面优化**）·
`docs/ARCH_LAYERS.md`（三层拆分/迁移状态/UI 元素说明）· `docs/ART_BIBLE.md`（已冻结风格 B）· `docs/ART_PIPELINE.md`（资产管线）·
`docs/ASSET_LIST.md`（到货/来源/许可）· `docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）· `docs/images/`（验收截图；D-024 规划 `m3_d024_*`，D-023 为 `m3_d023_*`，D-022 为 `m3_d022_*`，D-021 为 `m3_d021_*`，D-019 为 `m3_d019_*`）。

## 下一步（建议顺序）

1. **已完成收尾（Lead）**：D-024 断言数/分项已填（3448；分项见 [TECH_SPEC.md](TECH_SPEC.md) §8；`m5_hud_test`=811、`m5_tutorial_test`=1060、`m5_inventory_test`=493、`arch_layers_test`=129）；D-024 提交哈希已记录（见“最近提交”：`f5c5351` 代码+测试、`adf7b05` 6 张截图；docs 收尾为本文件所在提交）；6 张截图已落盘 `docs/images/`；`check` + 15 测试全绿；真实窗口探针 75 checks / 0 failed。
2. **用户试玩 D-024（连同 D-023 流程）**：无参数 `dev.ps1 run` → 确认左上 HP（用时正上方）/用时/Debug（F3）；底部 4 格工具快捷栏（1/2 有 3D 微缩模型、3/4 空槽仅数字；选中橙金描边；按 3/4 未拥有 toast 且不高亮）；工具栏下方操作行逐字文案、交互提示在工具栏上方；右侧单槽种子栏（两种种子都有库存时显示 `按Q切换种子`、`×N`、Q 切换同步；只有一种时隐藏提示；都为 0 时空槽；霸主种子不显示）；核心/蘑菇/肥料计数在 Tab 物品栏查看；购买手枪/步枪/种子后（含自动售货机暂停时）HUD 立即刷新；买胡萝卜/南瓜种子在当前选中无库存时自动选中；采蘑菇→F 交付→卖 ≥1 朵蘑菇后关闭面板自动显示组 1 第 1 句；获得基础核心后南瓜种子解锁、获得强化核心后霸主种子解锁；击败霸主南瓜 → 不弹结算、停表、回阿豆按 E 看最后一句、再按 E 开结算、ESC 后可重复；R 重开不自动冒泡、初始「!」不亮、解锁重锁。收集问题按 D-024/D-023 反馈；不要擅自改 D-019 数值。
3. **基础操作展示（Q5）**：已随 **D-024** 关闭（HUD 底部操作行 + 工具栏/种子栏上线）；阿豆台词仍不含 WASD/E/Tab 等操作说明（“不由阿豆教”口径不变）；后续若再调整文案/布局，另开任务并同步文档/测试。
4. **以后再加（D-022 Q6）**：自动保留按钮（本次不做）；买回/容量/拖拽/使用丢弃均不做。
5. **阿豆台词（用户可改）**：只改 `Scripts/systems/TutorialDialogue.gd`（`GROUP_NAMES`/`GROUP_LINES`/`GUIDE_NAME`/`SHIP_NAME`）；测试只锁组结构/触发/关键短语（改到关键短语/组名/触发时才需同步 `m5_tutorial_test`）→ check + 全量 15 测试 → commit。
6. **可选 NPC 动画**：待定；默认静态 Idle（保留 AnimationPlayer）；Idle 循环/靠近 Wave 由逻辑信号 + VisualController 驱动（D-008）。
7. **M4**：用户亲手设计/重摆（含 GuideNPC/CrashedShip 默认位、环境套件）；AI 跑 check + 15 测试 + 截图 + 性能预算后 commit。
8. **环境套件**：用户下载 → 探针验收 → CREDITS → 接入 `Scenes/World/LevelArtRoot.tscn` 插槽（碰撞留在 Level01）。
9. **M5/M6**：其余动画/VFX/音频/菜单（MainMenu/PauseMenu 未做；HUD 目标线不做；HUD 不做鼠标交互/拖拽/图标动画）→ `build_exe.ps1` 实测、README/录屏/GIF、Release、许可清单定稿。D-019 肥料（10 金/+15）仍是待调参项。

## 已知坑 / 实现注意

- **气泡镜头**：`GuideNPC.is_npc_in_camera_view()` 与 `SpeechBubble` 投影判定一致（相机后方 / NPC 本体不在视口 → 隐藏；headless/无相机返回 true）。**真实出生视角阿豆在画面左侧外**：自动首显照常在约 0.75s 发生（逻辑 active），但投影不可见、HUD 提示为正常「按 E 与阿豆对话」；转向阿豆后气泡立即出现、提示变「按 E 继续」。镜头遮挡**不**收起逻辑气泡、不重置进度、不解除自动首显；**背对按 E 不跳句**（`get_prompt`/`interact` 以 `is_bubble_on_screen()` 判定“显示中”）。自动首显不要求镜头入镜（此前一版曾要求，已按 Lead 最终口径改回逻辑 active）。
- **自动首显**：只发生一次（`guide_auto_shown`，不随 `reset_run` 重置）；`guide_met` 只在阿豆旁首次按 E 置 true（不重置）；到点若被面板/距离挡住则每 0.25s 重试，组变/met/已显示则放弃。headless 默认跳过（测试用 `allow_headless_auto_open=true`）；`--shot` 默认跳过（`is_tutorial_suppressed()`）；`--tutorial` 强制（delay 0）；`--tutorial` 下同样要阿豆在镜头内才看到气泡（拍图用 `-Yaw`/`-Camera` 让阿豆入镜）。
- **组 0→1 自动显示**：由 `InventoryPanel` 的 `opened`/`closed` 信号驱动；`opened` 记录当时组；`closed` 时若 `get_guide_group()==1` 且之前是 0、未暂停/无面板、玩家在 `bubble_visible_range` 内 → 显示组 1 第 1 句；否则只亮「!」。只卖核心不触发（`guide_mushroom_delivered` 只在卖出蘑菇时置 true）；`deliver_cores_and_mushrooms()`/`deliver()` 卖蘑菇也会触发。
- **组切换**：`_process`/`refresh_state` 检测 `get_guide_group()` 变化 → 句子进度归 0、隐藏气泡；除 Q7 外不自动显示。卖掉核心不清解锁/阶段（`add_core`/`add_elite_core` 只置 true，`deliver_selected`/`sell_mushrooms` 不清）；**卖掉唯一强化核心不加兜底句**。
- **阶段 4 / 结算**：`BossPlot.on_boss_defeated()` 不再调 `ResultPanel.open()`；只置 `boss_defeated`/`run_active=false` 并 toast；`ResultPanel.open()` 成功才置 `boss_result_shown`（`open_failure()` 不置）；ESC 关闭后可重复流程；`m4_ritual_test` 不再期待“击败即弹结算”；`DevTools --result` 直开保留。
- **自动售货机解锁**：`RunState.is_shop_item_unlocked()`（`pumpkin_seed`←`guide_base_core_obtained`；`boss_seed`←`guide_elite_core_obtained`；其余合法商品 true；未知 false）；`buy_item()` 先判解锁，返回 `get_shop_item_lock_hint()` 原文且不扣钱；`SHOP_ITEMS[*].lock_hint` 供 UI；`--boss-seed` 顺带置 `guide_elite_core_obtained=true`；`--cores` 走 `add_core`、`--elite-cores` 走 `add_elite_core`、`--ritual` 经 `add_elite_core`；`reset_run` 重锁。
- **DevTools 参数**：`--guide-group=<0..4>` 仅在截图流程（带 `--shot`）应用，无 `--shot` 不生效（`_apply_dev_overrides` 仅截图时调用）；`--guide-group` 只置阶段/解锁标记、**不自动冒泡**，配合 `--interact`/`--interact-count`；`--interact` 第 10 帧触发一次 E；`--interact-count=<n>`（dev.ps1 `-InteractCount`，1..10）第 10 帧连续触发 n 次 E（遇到暂停即停）——组 4 用 `-GuideGroup 4 -InteractCount 2`（最后一句→结算）、组 2 第 2 句长文案用 `-GuideGroup 2 -InteractCount 2`；`--boss-seed` 现在顺带解锁霸主种子；`--tutorial` 语义 = 强制气泡自动首显（不暂停），**只保证逻辑首显，不面向阿豆时截图仍看不到气泡；拍气泡截图统一加 `-Yaw 58`（出生视角阿豆在画面左侧外）**；拍自动售货机用 `-PlayerPos "2,1.05,14" -Interact`（解锁再加 `-GuideGroup 2` / `-GuideGroup 3`；不自动冒泡）。D-024 新增：`--grant-tools=<id,id>`（dev.ps1 `-GrantTools`；授予并自动选中最后一把新工具，可被 `--tool` 覆盖；只接受 `RunState.TOOL_SLOTS` 内 id）、`--grant-seeds=<id>:<n>,...`（dev.ps1 `-GrantSeeds`；`--give-seeds` 的别名；授予后若当前选中种子无库存则自动选中 Q 循环内第一种有库存的种子；`--give-seeds` 保留并共用该逻辑）、`dev.ps1 shot -Resolution <WxH>`（默认 `1280x720`，如 `1920x1080`；非法格式 FAIL）；三者均仅在带 `--shot` 的截图流程生效，不破坏旧 `--shot`/`--tutorial`/check 流程。`DevTools` 为 `PROCESS_MODE_ALWAYS`，面板暂停期间仍可截图/退出。
- **物品栏输入（D-022 继承）**：`InventoryPanel._handle_input` 同时挂 `_input` 与 `_unhandled_input`；`_opened_frame` 首帧保护；隐藏时仅响应 `inventory` 动作且未暂停/无其它面板；可见时 ESC/Tab 关闭、交付模式 Enter 确认；Tab 在交付模式等同取消（不改数据）；**不再有旧对话组互斥/引用**（`ShopPanel` 与 `InventoryPanel` 各自只判 paused/inventory 等）。
- **空确认 / 索引 / 最低价值**：`InventoryPanel.confirm()` 空选择 → toast、保持打开、不改数据；交付行按价值降序显示但带原数组索引，确认用原索引交 `RunState.deliver_selected`；`consume_core/consume_elite_core` 取最小值索引 `remove_at`（不是 pop_back）。
- **HUD（D-024）**：画布 1152×648 逻辑像素（1280×720 / 1920×1080 等比缩放）。最终逻辑坐标：`HPBar` 16..248 × 12..42（宽 232、高 30；为在 1152 逻辑宽下与 640 宽居中的 `BossBar`（x=256 起）留 8px 间隙；HP 文本/样式/高度/受击红闪逻辑不变）；`TimerLabel` y=48；`Debug` y=78（默认隐藏、F3）；`ToolBar` 375..777 × 520..612（4 格 92×92、间隔 10）；`Controls` 16..1136 × 618..640（底 -8、字号 13、单行居中不换行）；`Prompt` 476..506（顶 -172 / 底 -142；避开 `AmmoInfo` 的 y=508..538，与 `ToolBar` 顶 y=520 间距 14）；`SeedSlot` (1052,252)-(1136,336)（84×84 贴右 16 逻辑 px、垂直略偏上），`SeedHint` (1040,340)-(1148,362)（宽 108 居中于槽）；`AmmoInfo` (892,508)-(1136,538)；`GoldLabel` (892,544)-(1136,574)；`BossBar` (256,10)-(896,34)；`CropInfo` (592,12)-(1136,40)；`BOTTOM_RESERVED=184`（Prompt 顶边距底 172）。**既有布局**：`BossBar` 与 `CropInfo` 同显重叠属 D-023 既有布局（同显极少），本轮保持原位不改；`BossBar` 实拍探针 `overlap=false`。旧底部种子信息节点与 `RunState` 旧种子信息文本 API 已删除，勿再引用；核心/蘑菇/肥料计数改由 Tab 物品栏查看。
- **HUD 刷新（D-024）**：HUD 在 `seed_changed` / `tools_changed` 回调中同步刷新工具栏、种子栏与金币——自动售货机等暂停面板中 `_process` 停止，购买后仍会立即刷新；不要改回只靠 `_process`；未新增 `gold_changed` 信号。
- **种子栏 / 自动选中（D-024）**：`buy_item` 买胡萝卜/南瓜种子后，仅当 `seed_count(selected_seed_id) <= 0` 才把 `selected_seed_id` 设为刚买的种子（霸主种子不自动选中、不参与 Q/单槽显示）；`consume_seed` 耗尽时 `cycle_seed()` 自动切到有库存的种子（都无则空槽）；`SeedHint` 仅在胡萝卜与南瓜库存都 > 0 时显示；`SeedSlot` 只显示当前选中种子（当前选中已空时兜底唯一有库存的种）+ `×N`（`×1` 也显示），霸主种子不在此栏；空槽时 `Count` 隐藏且文本为空、`SeedHint` 隐藏，空槽 dark / 非空 normal，种子图标缓存不影响空槽可见性（图标隐藏但缓存保留）。`tools_changed` 只在 current 实际改变/拥有变化/reset 时 emit（`select_tool` 重复选中同一把不 emit）。
- **`ItemIcon3D`（D-024）**：`Scripts/ui/ItemIcon3D.gd`（`class_name ItemIcon3D`，`extends Control`，无独立 `.tscn`）——透明 SubViewport（256×256、独立世界）+ 正交 3/4 相机（+Z 偏 +X 32°、抬高 22°）+ 灯光（WorldEnvironment + 主光/补光）+ 运行时加载既有 GLB（`ResourceLoader.exists` 检查，缺失回退 2D 占位 `Fallback`，不报错）；同 item 幂等；静态姿势、不播动画（6 个 GLB 均无 AnimationPlayer；组件仍对自带 AnimationPlayer 做停止/暂停兜底）；**一次性渲染**（`UPDATE_ONCE`，非 `UPDATE_ALWAYS`，不每帧重渲；4.8 中属性保持 1、不自动回写 0）；懒加载；上限 6 个 SubViewport（4 工具 + 2 种子缓存；`reset_run` 后工具图标移除、种子图标缓存隐藏但保留）；异常构建分支释放临时视口；AABB（顶点投影紧致包围）归一 + 统一 3/4 视角，各物品 `fill` 0.86–0.90、`symbol`（叉/壶/枪/步/萝/瓜；未知 `?`）、`exposure`（草叉 1.05 / 喷壶 1.00 / 手枪 1.38 / 步枪 1.45 / 胡萝卜 1.00 / 南瓜 0.86），步枪 `yaw -75° / pitch +14°`；映射 pitchfork/watering_can/pistol/rifle/carrot/pumpkin → 既有 GLB；HUD 不操作 SubViewport 内部动画；headless 无错误。
- **HUD 鼠标 / 输入（D-024）**：所有 HUD `Control` `mouse_filter=IGNORE`（工具栏/种子栏不响应鼠标）；不新增输入动作（`inventory`=Tab 等不变）；未拥有的 3/4 按 1–4 仍 toast、HUD 不高亮，空槽永不选中。
- **真实窗口输入探针**：`Tests/_tmp/d022_input_probe.gd/.tscn`（不入 git）为 D-022 历史探针（Tab/F/Enter/ESC 与 `Input.mouse_mode`）；D-023 截图/验收探针放 `Tests/_tmp/d023_*`；D-024 HUD 截图/验收探针放 `Tests/_tmp/d024_*`。
- **R 输入处理顺序（D-023 真实窗口修复）**：`ResultPanel._unhandled_input` 的 R 分支先 `get_viewport().set_input_as_handled()` 再 `_restart_run()`；原顺序在 `reload_current_scene()` 后旧节点离树、`get_viewport()` 为 null，真实按 R 会报 `SCRIPT ERROR: Cannot call method 'set_input_as_handled' on a null value`。仅调整调用顺序，**不改 R 重开流程 / `reset_run` 语义 / UI / 面板职责**（`ResultPanel` 仍只按 Q11 由阿豆第二次 E 调 `open()`）；**非玩法改动，测试数不变、无需改断言**。
- **HUD 调试行健壮性（D-023/D-024）**：`HUD.gd` 仅在 `_debug.visible` 时读取 `_player.get("is_sprinting")`（测试假玩家桩缺该属性按 false 处理，不抛类型转换 SCRIPT ERROR）；**非玩法改动**，只为测试/健壮性；D-024 起 `Debug` 移到用时下方（y=78）、默认隐藏、F3 切换。
- 旧坑仍有效：模型运行时 `load` + exists + 占位回退；PowerShell 批量替换含引号文本慎用；`dev.ps1` 为 UTF-8 BOM，其余无 BOM；`Tests/_tmp/` 探针不入 git；旧对话面板已删勿再引用；旧底部种子信息节点/旧 HUD 文本已清理，现行文档/代码勿再引用；旧称只在 DECISIONS 旧条目与 D-023/D-024 取代关系中出现。

## 红线

旧仓只读；不开 GUI 编辑器；不联网下载素材；只收 CC0/明确 CC-BY；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM；
每节点 check PASS → 中文 commit → 中文四问汇报（做了什么/现在能玩/下一步/需要用户做什么）；不擅自扩范围/改数值；
标题与工程/exe/目录名不改；历史审计与 DECISIONS 旧条目原文不改；二进制资产不进 git；旧交付站与旧对话面板均已删除，勿再引用；
D-023 不改植物/套种/武器/怪物数值与 D-018 蘑菇逻辑；不改 Level01 其它物体/布局（仅移除旧对话面板、加入 SpeechBubble）；
D-024 只改 HUD 展示/`ItemIcon3D`/`RunState` 信号与自动选种/`SpeechBubble` 底部预留/DevTools，不改价格/解锁/玩法/气泡/通关流程与数值，不新增素材/不改 CREDITS/不改 Level01 布局；旧 HUD 文本/旧节点/旧种子信息 API 已清理，勿再引用；
`GuideNPC`/`BossPlot`/`ResultPanel` 等既有位置与碰撞不变；术语只改可见文本；不做自动保留/买回/容量/拖拽/使用丢弃；基础操作展示（Q5）已随 D-024 完成（阿豆台词仍不含操作教学）。

## 最近提交

`df17b20` D-022 物品栏与选择性交付（RunState/InventoryPanel/F 交付/Tab/最低价值消耗/测试） · `587ba74` D-022 文档与交接 · `a71593b` D-021 提交哈希记录 · `2b052a6` D-021 文档同步 · `34ea0e4` D-021 教程/阿豆/回收站替换 · `501e58b` D-019 提交哈希记录 · `7da16af` D-019 文档同步 · `451ee6e` D-019 植物改版 · `da7a05b` D-018 蘑菇 · `602c2f8` D-020 朝向（原记 D-019） · `7c1b12f` D-017 武器调参 · `14cf5c9` D-015 玩法改版。
D-023 提交：`d69523f`（逻辑/UI/测试/文档同步） · `49707bf`（气泡视觉/截图） · docs 交接收尾。
D-024 提交：`f5c5351`（feat(m3): D-024 HUD 布局重排与 3D 物品图标 —— 逻辑/UI/测试/工具） · `adf7b05`（docs(m3): D-024 HUD 验收截图 —— 6 张截图） · docs 交接收尾（本文件所在提交）。
