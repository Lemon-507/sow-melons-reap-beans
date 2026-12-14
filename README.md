# Sow Melons, Reap Beans! — 垂直切片

> **作品集 / 求职展示用**的 1 关核心循环垂直切片：货船「瓜豆号」坠毁 → 与 NPC「阿豆」对话 → 采蘑菇换经费 → 自动售货机买种 → 种植照料 → 打虫 / 等变异 → 击杀回收（按 F 交给阿豆）→ 解锁南瓜 / 套种 / 强化核心 → 霸主南瓜 → 能源够了回家。
> **不是完整游戏**：只有 1 关、1 套美术、简单 UI 与音效；目标是展示完整可玩闭环与工程 / 美术管线能力。
> 标题保留 "Sow Melons, Reap Beans!"（“种瓜得豆”的荒诞感）；内部玩法按 D-019 为「胡萝卜 / 南瓜 / 套种」，D-021 引入 NPC 阿豆，D-022 引入物品栏（Tab）与选择性交付（F 打开交付面板逐条勾选），D-023 改为 2D 头顶气泡阶段对话（4 阶段 5 组）、自动售货机种子解锁与通关延后结算，**D-024 优化 HUD：底部 4 格工具快捷栏（3D 微缩图标）+ 右侧单槽种子栏 + 基础操作行**。

## 当前状态

| 里程碑 | 内容 | 状态 |
|---|---|---|
| M0 基建 | 固定 Godot 4.8 引擎、`dev.ps1` / `build_exe.ps1`、git 基线 | ✅ 完成（commit `ba2b198`，`check` PASS，0 project errors） |
| M1 玩法移植 | 旧仓 v0.5.0 逻辑 / 灰盒几何 / 资源 / 10 个测试移植 | ✅ 完成（commit `4790c96`：10/10 测试 PASS / 178 断言 / 0 FAIL，`check` PASS） |
| M2 美术管线 Spike | 四件套资产管线 + 逻辑/视觉/碰撞三层拆分（D-008） | ✅ 完成（四件套 4/4 + 音效接入；风格已冻结路线 B；试玩修复） |
| M3 资产量产 | 武器 / 作物 / 怪物 / BOSS / 环境 / UI 成套资产 + 玩法改版 | 🚧 进行中：武器链（草叉→手枪→步枪）与 BOSS 已接入；D-015 改版、D-017 武器调参、D-018 蘑菇、D-019 南瓜/套种/强化核心、D-020 朝向修正、D-021 阿豆、D-022 物品栏与选择性交付、D-023 阿豆 2D 气泡阶段对话 / 自动售货机解锁 / 通关延后结算、**D-024 HUD 界面优化（工具快捷栏 / 单槽种子栏 / 基础操作行 / 3D 微缩图标）**已完成；环境套件暂缓 |
| M4 Art Pass | 主场景布局（用户亲手设计，D-009）、光照 / 雾 / 后处理 | ⏳ 未开始 |
| M5 打磨 / M6 包装 | 动画 / VFX / 音效 / UI 打磨；构建 zip / README / 录屏 / Release | ⏳ 渐进中：D-021 阿豆、D-022 物品栏、D-023 气泡对话、D-024 HUD 优化已落地（基础操作行已补，Q5 关闭）；NPC 动画待定；其余打磨与 M6 未开始 |

**当前验收基线**：`check` PASS（0 project errors，1 条证书噪声）；**15/15 测试 PASS、3448 断言、0 FAIL**（`Tests/` 含 D-024 新增的 `m5_hud_test`（811 断言）与 D-024 适配后的 `m3_coplant_test` / `m3_economy_test` / `m5_inventory_test` / `m5_tutorial_test`；`m5_tutorial_test`=1060、`m5_inventory_test`=493、`arch_layers_test`=129；变化：`m5_inventory_test` 495→493、`m5_tutorial_test` 1058→1060、`m5_hud_test` 新增 811，总 2637→3448；Lead 最终全量）。分项见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md) §8。真实窗口验收：D-024 探针 **75 checks / 0 failed**（真实窗口 1280×720：真实按键/鼠标购买、暂停期间 HUD 即时刷新、真实 Q 切换、真实 1–4 与 AmmoInfo、布局不重叠、6 个图标视口；日志仅证书噪声、0 SCRIPT ERROR）；icon-dev 组件探针 headless 275 / 真实窗口 394 checks 全过；BossBar 实拍探针 `overlap=false`；D-023 的 visual-qa 自动窗口探针 166 checks / 0 failed 保留为历史；用户实机试玩待确认。

## D-024 HUD 界面优化（2026-12-14，用户拍板）

- **布局（`Scenes/UI/HUD.tscn` + `Scripts/ui/HUD.gd`）**：画布为 **1152×648 逻辑像素**（`canvas_items` 拉伸，1280×720 与 1920×1080 等比缩放）。**左上**：HP 条（`Root/HPBar` + `HPText`，宽由 260 收窄为 232（x=16..248、y=12..42）以在 1152 逻辑宽下与 640 宽居中的 `BossBar`（x=256 起）留 8px 间隙，样式/高度/受击红闪逻辑不变）在用时 `TimerLabel` 正上方（y=48）；`Debug`（F3 切换、默认隐藏，y=78）在用时下方。**底部居中**：4 格工具快捷栏 `Root/ToolBar/ToolSlot1..4`（每格 92×92、间隔 10、底 -36），顺序固定 **草叉 / 喷壶 / 手枪 / 步枪**，数字 1–4 常驻；1/2 初始有 3D 微缩模型，3/4 为空槽仅数字。**工具栏下方**：`Root/Controls` 单行小号灰字 13px、居中、不换行，逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互 · 左键 使用工具 · 1-4 切换工具 · Q 切换种子 · F 施肥/交付 · Tab 物品栏`。**交互提示** `Root/Prompt` 移到工具栏上方（顶 -172 / 底 -142；上移 6px 避开右下 `AmmoInfo`，与工具栏间距 14；原底部区域让位）。旧底部种子信息行已删除；基础/强化核心、蘑菇、肥料不再常驻 HUD，改由 **Tab 物品栏**查看。`AmmoInfo`/`GoldLabel`（右下）、`BossBar`（顶部居中）、`CropInfo`（右上）、`Crosshair`、`Toast`、`HitFlash` 原位/原样保留；`HUD` layer 10、`SpeechBubble` layer 9。所有 HUD `Control` `mouse_filter=IGNORE`（工具栏/种子栏不响应鼠标）。既有 `BossBar` 与 `CropInfo` 同显重叠（D-023 既有布局，同显场景极少）按要求保持原位不改。
- **工具快捷栏状态**：已拥有未选中 = normal；选中 = 橙金 `Color(1, 0.88, 0.4)` 描边 + 略亮底；空槽 = dark + 低透明描边且永不选中；未拥有按 1–4 仍 toast「未拥有该装备（自动售货机购买）」，HUD 不高亮。
- **单槽种子栏**：`Root/SeedBar/SeedSlot`（84×84，**贴右 16 逻辑 px**（约 18px@1280）、垂直略偏上；@1152 时 Slot x=1052..1136）只显示**当前选中种子**的 3D 微缩模型 + 右下角 `×N`（`×1` 也显示）；下方 `Root/SeedBar/SeedHint`（宽 108、居中于槽）文案 `按Q切换种子`，**仅当胡萝卜库存 > 0 且 南瓜库存 > 0** 时显示。两种库存都为 0 → 空槽（`Count` 隐藏且文本为空、`SeedHint` 隐藏、无霸主种子；空槽 dark、非空 normal）；只有一种库存 → 显示该种 + `×N` 并隐藏 Q 提示（当前选中已空时兜底显示唯一有库存的种）；两种都有 → 显示当前选中种 + 数量 + 提示；Q 切换模型/数量同步，选中种用完由 `consume_seed` 自动切换（都没有则空槽）；霸主种子不在此栏（仍在 Tab 物品栏/自动售货机/霸主地块）。不遮挡右下 `AmmoInfo`/`GoldLabel`、右上 `CropInfo`、顶部 `BossBar`。
- **3D 微缩图标 `ItemIcon3D`**：新增 `Scripts/ui/ItemIcon3D.gd`（`class_name ItemIcon3D`，`extends Control`，纯代码单文件、无新 `.tscn`）：透明 SubViewport（256×256、独立世界）+ 正交 Camera3D（统一 3/4 视角：yaw 32°/仰角 22°）+ 灯光 + 运行时加载既有模型（`ResourceLoader.exists` 检查；缺失回退 2D 占位 `Fallback`）；同 item 幂等；静态姿势、不播动画；**一次性渲染**（`UPDATE_ONCE`，非 `UPDATE_ALWAYS`，不每帧重渲；4.8 中属性保持 1、不自动回写 0）；懒加载（首次拥有/有库存才创建）；上限 6 个图标视口（4 工具 + 2 种子缓存；`reset_run` 后工具图标移除、种子图标缓存隐藏但保留）；AABB（投影包围）归一取景 + 统一 3/4 视角，各物品 fill 0.86–0.90；每物品另有 `exposure` 取景曝光增益（草叉 1.05 / 喷壶 1.00 / 手枪 1.38 / 步枪 1.45 / 胡萝卜 1.00 / 南瓜 0.86）与 2D 占位符号 `symbol`（叉/壶/枪/步/萝/瓜）。映射：草叉→`Pitchfork.glb`、喷壶→`WaterCan.glb`、手枪→`Pistol.glb`、步枪→`Assault_Rifle.glb`、胡萝卜→`Carrot.glb`、南瓜→`Pumpkin.glb`。复用已有素材，无新下载，**CREDITS 不变**。
- **`RunState` 小改动**：新增 `tools_changed()` 信号（买手枪/步枪、`select_tool`/`select_tool_by_id` 实际改变 current 时、`reset_run` 时 emit）；`seed_changed` 在 `buy_item` 买到任意种子（胡萝卜/南瓜/霸主）时也 emit；买胡萝卜/南瓜种子后若当前选中种子库存 ≤ 0 则自动选中刚买的种子（买霸主种子不自动选中）；`consume_seed` 自动切换沿用。HUD 订阅这两个信号，自动售货机（暂停面板）里购买后立即刷新（不只靠 `_process`）。价格/解锁/玩法/D-022 最低价值消耗/D-023 自动售货机解锁/气泡/通关流程不变。
- **气泡底部预留**：新底部工具栏更高，`SpeechBubble` 的 `BOTTOM_RESERVED` 由 150 调大到 **184**（Prompt 顶边距底 172；气泡底 ≤ 底-184，留约 12px），避免气泡被新 HUD 遮挡；`SpeechBubble` 仍 layer 9 < HUD 10，`arch_layers_test` 不变通过。
- **DevTools / 截图**：新增仅调试/截图 `--grant-tools=<id,id>`（授予并自动选中最后一把新工具，可被 `--tool` 覆盖；dev.ps1 `-GrantTools`）、`--grant-seeds=<id>:<n>,...`（既有 `--give-seeds` 的别名，授予后若当前选中种子无库存则自动选中 Q 循环内第一种有库存的种子（`--give-seeds` 共用同一逻辑）；dev.ps1 `-GrantSeeds`）、shot `-Resolution <WxH>`（默认 1280×720，用于 1920×1080 验证）；均为截图流程参数，不破坏现有 `--shot` / `--tutorial` / `check` 流程。
- **测试与验收**：新增 `Tests/m5_hud_test.gd/.tscn`（第 15 个测试，**811 断言**）；`m3_coplant_test`（283，不变）/ `m3_economy_test`（264，不变）/ `m5_inventory_test`（495→493）/ `m5_tutorial_test`（1058→1060）适配旧种子信息行与旧 HUD 断言（不保留旧节点）。全量 **15/15 PASS、3448 断言、0 FAIL**；`check` PASS、0 errors、1 条证书噪声。截图证据（6 张，已落盘 `docs/images/`）：`m3_d024_hud_initial.png`（1920×1080 初始）、`m3_d024_hud_tools.png`（1920×1080 四工具 + 槽 4 步枪橙金选中）、`m3_d024_hud_seeds.png`（1920×1080 两种种子 + Q 提示、选中南瓜 ×1）、`m3_d024_hud_seed_carrot.png`（1280×720 仅胡萝卜 ×2、无 Q 提示）、`m3_d024_hud_1280.png`（1280×720 密排：四工具 + 步枪选中 + 两种种子 + Q 提示 + Prompt + Ammo/Gold）、`m3_d024_hud_bossbar.png`（1920×1080 BossBar 实拍：HP 右缘 248 / BossBar 左缘 256、8px 间隙）；1920×1080 与 1280×720 实拍自查；旧截图不重拍。真实窗口验收：D-024 探针 **75 checks / 0 failed**；icon-dev 组件探针 headless 275 / 真实窗口 394 checks 全过；BossBar 探针 `overlap=false`；日志仅证书噪声、0 SCRIPT ERROR；用户实机试玩待办。
- **与旧决策的关系**：本决策只改 HUD 展示与少量信号/调试接口——D-021/D-023 的 HUD 常驻计数展示改为 Tab 物品栏查看；D-022 的旧底部种子信息行与 `RunState` 旧种子信息文本 API 删除、`Tab 物品栏` 提示移入基础操作行；D-023 §13 预留的基础操作展示已由本轮补上基础操作行（阿豆台词仍不含操作教学）；D-019/D-020/D-022/D-023 的玩法/价格/解锁/气泡/通关流程不变。旧条目原文不改。
- 详见 [docs/DECISIONS.md](docs/DECISIONS.md) **D-024**。

## D-023 阿豆气泡对话与阶段推进（2026-12-14，用户拍板）

- **新设定**：货船「瓜豆号」坠毁 → 必须重新搜集足够多的能源才能启动飞船 → 科研计划正常进行 → 基础核心 / 南瓜 / 套种 / 强化核心 → 霸主种子不在科研计划内 → 击败霸主南瓜 → 能源够了回家。保留船名「瓜豆号」与说话人标题「阿豆 · 货船「瓜豆号」」（`TutorialDialogue.SHIP_NAME` / `get_speaker_title()`；气泡名字标只显示“阿豆”）。
- **2D 头顶气泡**：`SpeechBubble`（CanvasLayer layer 9，低于 HUD 10）跟随阿豆头顶 `BubbleAnchor`（约 2.3m）投影到屏幕。内容只有三行：名字标「阿豆」+ 正文 + 提示「按 E 继续 ▸」（阶段 4 显示最后一句时「按 E 结算 ▸」）；无标题 / 页码 / 菜单 / 按钮 / 页脚，不可点击。深色面板 + 橙金描边，宽 600、正文 19px、自动换行；即时出现，不做打字机。不遮 HUD 交互提示。
- **镜头与范围**：只在阿豆约 **3.6m** 内显示（`bubble_visible_range`，interaction_range 2.8 + 约 0.8，可导出配置）。**真实窗口下阿豆不在镜头内 / 在相机后方时，气泡只是“投影隐藏”**（视觉隐藏；逻辑气泡保持打开、句子进度保留、不影响自动首显）；此时 HUD 仍显示正常提示「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」，头顶「!」按未读条件可见；**转向阿豆后气泡立即出现、提示变为「按 E 继续」/「按 E 结算」**。相机不存在或 headless 时视为在镜头内（内层内容仍安全隐藏，测试不受影响）。离开范围、打开自动售货机 / 物品栏 / 交付 / 结算任一暂停面板、死亡或切场景 → 气泡隐藏并收起（`bubble_active=false`，进度保留；回来后按 E 重新显示当前句）。**不暂停、不切鼠标**；F / Tab / 其它按键照旧；气泡不设超时。
- **按 E 规则**：气泡隐藏 → 显示当前句（不前进）；显示中 → 下一句；组内末句 → 第 1 句循环；切组时句子进度归 0。**第一次在阿豆旁按 E 才算聊过**（`RunState.guide_met=true`；自动显示不算）。**背对阿豆（气泡未投影出来）时按 E 不会跳过未读句**：按“隐藏→显示当前句”处理、不前进；逻辑气泡保持打开，转向阿豆后即可看到当前句。阶段 4 且气泡显示中再按 E → 打开通关结算（见下）。
- **首次自动显示**：全新进程进关约 **0.75s** 后自动显示组 0 第 1 句（逻辑气泡打开）；不暂停、可走开、不改鼠标；**只发生一次**（新启动才再发生；按 R 重开不自动显示）。**出生默认视角下阿豆在画面左侧外**：自动首显仍照常发生，只是气泡投影不可见、HUD 显示正常提示；转向阿豆后气泡立即出现。headless（`check`/测试）与 `--shot` 默认不自动显示；`--tutorial` / `-Tutorial` 强制（延迟归 0），测试用 `allow_headless_auto_open=true`；旧截图命令不受影响。
- **头顶「!」**：`not guide_met`（还没第一次按 E）或 当前组 > 已显示组 或 `boss_defeated and not boss_result_shown` 时亮；气泡**实际显示在屏幕上**时隐藏（逻辑打开但投影不可见 / 背对时按未读条件可见）；离开范围 / 关面板后重新亮，直到首次按 E 或结算打开。远程阶段推进（获得基础核心 / 强化核心等）只亮「!」，等玩家按 E 读新组；阶段 4 保持到通关结算打开。
- **4 阶段 5 组**（当前组 = 命中条件最高组；获得 = 首次入包；卖掉核心不清解锁、阶段不倒退；卖掉唯一强化核心**不加兜底句**，靠自动售货机锁定提示与霸主南瓜地提示兜底）：

| 组 | 组名 | 触发 | 句数 |
|---|---|---|---|
| 0 | 阶段 1「落地」· 初见 | 开局 | 3 |
| 1 | 阶段 1「落地」· 交付蘑菇后 | 首次成功卖出 ≥1 朵蘑菇（只卖核心不触发） | 3 |
| 2 | 阶段 2「变异与套种」 | 首次获得基础核心 | 3 |
| 3 | 阶段 3「霸主计划」 | 首次获得强化核心 | 3 |
| 4 | 阶段 4「通关后」 | 击败霸主南瓜 | 1 |

  组 0 第 1 句：`咳……船员！我是阿豆。我们的飞船不小心坠毁了，我们必须重新搜集足够多的能源才能启动飞船！`；组 4：`干得漂亮，船员！能源够了，我们可以回家了！`。台词全文以 `Scripts/systems/TutorialDialogue.gd` 的 `GROUP_LINES` 为准（[docs/DECISIONS.md](docs/DECISIONS.md) **D-023** 记录了交付时的逐字快照）；以后用户可只改该文件逐句改字，测试只锁组结构 / 触发 / 关键短语（改到关键短语 / 组名 / 触发时才需同步测试）。
- **组切换自动显示**：只有 **组 0 → 组 1** 在交付面板关闭时触发——若关闭时仍在阿豆旁且无面板打开 → 自动显示组 1 第 1 句；不在范围则只亮「!」。其它组切换（核心 / 通关）不自动显示，只亮「!」。
- **F / Tab**：F 在阿豆旁打开交付面板（**唯一交付入口**，交付模式标题「交付给阿豆」；无货 toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」）；Tab 物品栏不变；旧对话菜单及其中的交付入口已随 D-023 删除。
- **自动售货机解锁**：**南瓜种子** ← 首次获得基础核心；**霸主种子** ← 首次获得强化核心；永久（卖核心不重锁；R 重开才重置）。锁住商品灰显/禁用并显示「未解锁：获得基础核心后解锁」/「未解锁：获得强化核心后解锁」；`buy_item` 同步拒绝、不扣钱。其余商品始终可买（价格不变；步枪仍 300 金 + 1 基础核心）。
- **通关流程（Q11，延后结算）**：① 击败霸主南瓜 → **不弹结算**、停表（`run_active=false`，评级按击杀时用时）、toast 提示回阿豆处、「!」亮、可继续自由走动；② 回阿豆按 E → 显示阶段 4 最后一句，提示「按 E 结算 ▸」；③ 再按 E → 隐藏气泡并打开通关结算（用时 / 评级），「!」熄灭；④ ESC 关闭后可继续走，再按 E 重看最后一句、再按 E 重开结算（可重复）；⑤ 死亡仍立即失败面板；`--result` 直开结算保留。
- **自动售货机 / 术语**：现行术语统一为 **基础核心** / **强化核心** / **自动售货机**（可简称售货机）/ **喷壶**；`金币` UI 保留、阿豆口里的“经费”保留；内部文件名 / 节点名 / 组名（`ShopTerminal` / `ShopPanel` / `shop_panel`、`core_values` / `add_core` 等）不改；旧称只在 [docs/DECISIONS.md](docs/DECISIONS.md) 旧条目与 D-023 取代关系说明中出现。
- **按 R 重开**：重置阶段进度 / 解锁 / 句子进度 /「!」读状态 / 通关标记；**`guide_met` 与“自动显示已发生”标记不重置**（R 后不自动冒泡、初始「!」不再亮）。只有全新启动进程才再次自动显示。
- **基础操作展示（Q5）**：阿豆台词不含 WASD / E / Tab 等基础操作教学；玩家界面上的操作展示已由 **D-024** 补上底部基础操作行（见上）。
- 详见 [docs/DECISIONS.md](docs/DECISIONS.md) **D-023**（当前编号：D-019 植物、D-020 朝向、D-021 阿豆、D-022 物品栏/选择性交付、D-023 气泡/解锁/延后结算、D-024 HUD 界面优化；旧条目原文不改）。
- 说明：D-021 首次引入 NPC「阿豆」，D-022 引入物品栏与选择性交付；对话呈现 / 阶段台词 / 解锁 / 通关流程以 **D-023** 为准；HUD 布局与基础操作行以 **D-024** 为准（D-023 的 HUD 展示相关表述已被 D-024 更新）。

## D-022 物品栏与选择性交付（2026-12-14，用户补充拍板；D-023 起 F 为唯一交付入口）

- **Tab 查看物品栏**：随时按 Tab 打开只读物品栏（暂停 + 鼠标可见；Tab / ESC 关闭）。显示金币、种子（胡萝卜/南瓜/霸主种子）、肥料、**基础核心逐条价值**、**强化核心逐条价值**、蘑菇数量、装备（草叉/喷壶/手枪/步枪：已拥有/当前/未拥有）、核心用途提示（基础核心：步枪门槛 1 个 / 可交给阿豆出售；强化核心：霸主南瓜仪式 1 个 / 可交给阿豆出售）、可卖范围（种子/肥料/霸主种子不回收）。没有出售/使用/丢弃按钮。
- **F 打开交付面板**（阿豆旁）：交付模式标题为**「交付给阿豆」**（旧「交付物品（阿豆）」字样已清理；F 仍是唯一交付入口，D-022 其余 UI 不变）。逐条勾选基础核心/强化核心（每行显示 `价值 X 金`）；蘑菇一整行（`蘑菇 ×N · 每朵 20 金（共 T 金）`，整组全卖/不卖）；**默认全部不勾选**，可 全选 / 清空；实时显示「已选：N 项 · 合计：X 金」；按钮 取消 / 确认交付；Enter 确认、ESC 取消、Tab 关闭；确认后 toast 明细并播放回收音效，取消不改数据。没有单独的一键全卖（全卖 = 全选 → 确认）。
- **可卖范围**：基础核心 + 强化核心 + 蘑菇；种子 / 肥料 / 霸主种子不回收。没有可卖物时 F 不打开面板，toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」。
- **保留核心**：想留的核心不要勾选即可。**门槛消耗优先最低价值核心**：买步枪（300 金 + 1 基础核心）与霸主南瓜仪式（1 强化核心）会自动消耗你手里**价值最低**的那个（同值任取），请按此规划保留/出售；旧结算 API 仍保留（`deliver_cores_and_mushrooms` 仅测试/兼容用，F 不再调用）。
- **与 D-023 的联动**：首次在交付面板卖出 ≥1 朵蘑菇后，关闭面板时若仍在阿豆旁且无面板打开，会自动显示组 1 第 1 句（见上）；只卖核心不推进阶段。
- **互斥/输入**：物品栏 / 自动售货机 / 结算任一暂停面板打开时，Tab / E / F 不会叠开另一个；气泡在此期间隐藏（进度保留）；物品栏关闭后恢复游戏并捕获鼠标；不影响 1–4 等快捷键。InputMap 新增 `inventory` = Tab。
- **HUD（D-024 更新）**：`Tab 物品栏` 提示已移入底部基础操作行；旧底部种子信息行已删除，基础/强化核心、蘑菇、肥料计数改由 Tab 物品栏查看；详见上文 **D-024**。
- 详见 [docs/DECISIONS.md](docs/DECISIONS.md) **D-022**（修改 D-021 的交付方式；D-023 删除其菜单交付入口，D-024 更新 HUD 展示，其余规则继续有效）。

## 快速开始

要求 Windows 10/11 64 位；引擎为工程内固定便携版 `tools/engine/godot.exe`（Godot 4.8.stable，不入 git）。
全部操作走 CLI，不打开 GUI 编辑器。

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                  # 自检：导入 + 主场景 60 帧 + 日志
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 开窗口试玩（全新启动约 0.75s 自动显示；出生视角阿豆在画面左侧外，转向阿豆即可看到气泡）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name overview    # 截图到 Tests/_tmp/shots/（默认不自动显示气泡）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g0 -Tutorial -Yaw 58  # 强制首显 + 面向阿豆，拍组 0 气泡
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g3 -GuideGroup 3 -Interact -Yaw 58  # 置阶段标记后按 E 拍组 3 气泡
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name result -GuideGroup 4 -InteractCount 2 -Yaw 58  # 阶段 4 真流程：第 1 次 E 最后一句 → 第 2 次 E 打开通关结算（或 -Result 直开 02:03）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name shop_locked -PlayerPos "2,1.05,14" -Interact  # 自动售货机锁定（解锁：再加 -GuideGroup 2 / -GuideGroup 3）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name hud_tools -Resolution 1920x1080 -GrantTools "pistol,rifle" -ShotFrames 70  # D-024：四工具 + 选中步枪
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name hud_seeds -Resolution 1920x1080 -GrantSeeds "carrot:2,pumpkin:1" -Seed pumpkin -ShotFrames 70  # D-024：两种种子 + Q 提示
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_tutorial_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_inventory_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_hud_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1                  # 导出 + 冒烟 + 打 zip（M6 实测）
```

失败先看 `logs/` 下的 `*.log` 与 `*.stdout.txt`；测试矩阵与 4.8 白名单见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md)。
截图提示：拍阿豆气泡需让阿豆入镜（出生默认视角在画面左侧外，加 `-Yaw 58` 面向阿豆）；`-Tutorial` 只保证逻辑自动首显，不面向阿豆时截图仍看不到气泡。`-GuideGroup` 只在截图流程（带 `-shot`）应用；`-InteractCount 2` 用于组 4 两次 E 流程（最后一句 → 结算）与组 2 第 2 句长文案。
15 个测试：`m1_movement` / `m2_growth` / `m2_plot` / `m3_combat` / `m3_economy` / `m3_coplant` / `m3_loop` / `m4_ritual` / `m4_boss` / `m4_result` / `m5_run_flow` / `m5_tutorial` / `m5_inventory` / **`m5_hud`** / `arch_layers`。

## 操作键位

| 操作 | 按键 | 说明 |
|---|---|---|
| 移动 / 冲刺 / 跳跃 | `WASD` / `Shift` / `Space` | 走速 4.5 m/s；冲刺 ×1.6；跳高 1.2 m（含 coyote / 缓冲） |
| 交互 / 气泡翻页 / 拾取 | `E` | 与阿豆对话（气泡隐藏→显示当前句，显示中→下一句循环；阶段 4 再按 E 打开结算）、种植、套种、南瓜收获、胡萝卜早收、采集蘑菇、打开自动售货机、霸主南瓜仪式 |
| 物品栏 | `Tab` | 随时只读查看物品栏（Tab / ESC 关闭）；**基础/强化核心、蘑菇、肥料等计数在此查看**（D-024 起不再常驻 HUD）；交付模式下 Tab 等同取消；打开时游戏暂停、鼠标可见 |
| 交付 / 施肥 | `F` | 最近可交互对象是阿豆 → 打开交付面板（勾选要卖的核心/蘑菇，确认后结算；无货 toast）；否则靠近作物 2m 内施肥（+15 品质，每株最多 2 次） |
| 使用工具 | 鼠标左键 | 草叉近战 / 手枪 / 步枪 / 喷壶浇水 |
| 切换种子 | `Q` | 在胡萝卜 / 南瓜种子间循环（霸主种子不参与）；右侧单槽种子栏同步显示当前选中种子的 3D 模型与数量，两种种子都有库存时显示 `按Q切换种子` |
| 快捷栏 | `1` `2` `3` `4` | 底部工具快捷栏固定 4 格：草叉 / 喷壶 / 手枪 / 步枪（手枪需购买；步枪需 300 金 + 1 个基础核心）；选中槽橙金描边；未拥有按对应数字 toast「未拥有该装备（自动售货机购买）」，HUD 不高亮 |
| 调试信息 | `F3` | 左上用时下方显示/隐藏 FPS 与移动状态（默认隐藏） |
| 关闭 / 取消面板 | `ESC` | 关闭自动售货机 / 物品栏 / 通关结算（交付面板取消不改数据；失败面板不可关闭） |
| 重开整局 | `R` | 死亡 / 通关后重置整局并重载关卡（**不再自动显示阿豆气泡**、初始「!」不再亮；阶段 / 解锁 / 句子进度重置） |

**HUD 布局（D-024）**：左上 HP 条（用时正上方）→ 用时 → Debug（F3）；底部居中 4 格工具快捷栏，正下方为基础操作行（`WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互 · 左键 使用工具 · 1-4 切换工具 · Q 切换种子 · F 施肥/交付 · Tab 物品栏`），交互提示在工具栏上方；右侧中部为单槽种子栏（当前选中种子 + 数量，两种种子都有库存时显示 `按Q切换种子`）；右下弹药/金币、右上作物信息、顶部 BOSS 血条保持原位。工具栏/种子栏不响应鼠标；基础/强化核心、蘑菇、肥料等计数按 `Tab` 查看。

## 核心玩法（D-019 摘要 + D-023 解锁/通关）

- **胡萝卜**：种子 20 金；10 秒成熟（5s 发芽 + 5s 成长）→ 5 秒窗口内按 E 早收 **45 金** → 否则 5 秒异变预警 → **萝卜怪**（HP 30）；预警期仍可早收 45。
- **南瓜**：种子 30 金（**需先获得基础核心解锁**）；15 秒成熟；**永不变异**；成熟后按 E 收获，按品质结算（基础 60 金 × 品质倍率：care 40–100 → 65–90 金）。
- **套种**：南瓜未成熟（发芽 / 成长中）时选中胡萝卜按 E 套种（消耗 1 个胡萝卜种子）→ 混种体沿用南瓜进度与照料，**不可采收**；到 15s 成熟点直接进入 5s 异变预警 → 20s 生成 **强化萝卜怪**（HP 200 / 伤害 20 / 移速 2.6），两株一起消失。
- **核心**：萝卜怪掉 **基础核心**（基础 100；步枪门槛消耗 1 个 / 可在交付面板勾选卖给阿豆）；强化萝卜怪掉 **强化核心**（基础 300；**霸主南瓜破土仪式第 3 步投喂**消耗 1 个 / 可勾选卖给阿豆）。基础与强化库存分开，不能互相顶替；步枪门槛与仪式消耗优先移除**价值最低**的核心（D-022）。
- **武器/自动售货机**：草叉 10 伤害 / 手枪 150 金（15 伤害 / 6 发 / 只能点按）/ 步枪 300 金 + 1 个基础核心（15 伤害 / 30 发 / 可长按连发）；肥料 **10 金 / +15 品质**（每株最多 2 次）；医疗包 30 金；**霸主种子 250 金（需先获得强化核心解锁；仪式还需 1 个强化核心）**；蘑菇 20 金/朵（按 E 采，按 F 打开交付面板勾选卖出）。
- **解锁（D-023）**：南瓜种子 ← 首次获得基础核心；霸主种子 ← 首次获得强化核心；永久（卖核心不重锁；R 重开才重置）。锁住商品灰显/禁用 + 条件提示；`buy_item` 同步拒绝且不扣钱；其它商品（胡萝卜种子 / 手枪 / 步枪 / 肥料 / 医疗包）始终可买。
- **BOSS（霸主南瓜）**：正名 **霸主南瓜**（Pumpkin.glb，2.6m）；仪式流程：E 种霸主种子 → 喷壶浇水 → F 施肥 → E 投喂 1 个强化核心 → 5s 破土 → 两阶段战斗。**击败后不直接结算**：停表、回阿豆按 E 看最后一句、再按 E 打开通关结算（见 D-023 通关流程）。

## 技术亮点

- **固定引擎版本**：`dev.ps1` / `build_exe.ps1` 每次运行先校验版本前缀 `4.8.*`，不匹配直接 FAIL/throw，避免 Steam 自动升级打断工程。
- **Headless 测试矩阵**：15 个测试全部 CLI 运行、退出码即 CI 信号；`check` + 全量测试当前 **15/15 PASS、3448 断言、0 FAIL**；4.8 环境噪声白名单化，其余任何 ERROR 一律 FAIL。
- **HUD 3D 微缩图标（D-024）**：`Scripts/ui/ItemIcon3D.gd` 用透明 SubViewport + Camera3D + 灯光渲染既有 GLB 的静态缩略图，只渲染一次并缓存纹理；懒加载、最多 6 个（4 工具 + 2 种子）；模型缺失回退 2D 占位 `Fallback`；无新素材。
- **三层拆分（D-008）**：逻辑根 / Visual 子场景（无碰撞）/ 碰撞与锚点；逻辑只发信号，`VisualController` 驱动视觉音频；`arch_layers_test` 守卫结构、朝向、GuideNPC 契约（含 `BubbleAnchor`）与蘑菇交互契约，并守卫 `SpeechBubble` 为非实体纯展示 UI。NPC / 飞船 / 普通南瓜模型均运行时 `load` + 存在性检查 + 占位回退（干净 clone 无 Assets 也能启动）。
- **CLI-only 工作流**：不依赖 GUI 编辑器；`--log-file` + `cmd /c` 文件重定向 + `APPDATA` 重定向到 `.engine_data/`；headless 与 `--shot` 默认不自动显示气泡，`--tutorial` 强制，`--guide-group=<0..4>` 置阶段/解锁标记供截图，保证旧截图流程不被打断。
- **可追溯的素材与许可**：二进制素材**不进 git**（D-003），仓库只含代码 / 场景 / 数据 / 文档；第三方素材逐文件登记于 [CREDITS.md](Assets/Licenses/CREDITS.md)（只收 CC0 / 明确 CC-BY）。

## 文档与目录

| 路径 | 内容 |
|---|---|
| `docs/VS_PLAN.md` | 定位与红线、里程碑验收、M1 移植映射表、D-024 验收摘要、风险对策 |
| `docs/TECH_SPEC.md` | 引擎 / 目录 / 编码 / CLI 契约 / 测试矩阵 / 白名单 / 构建 |
| `docs/DECISIONS.md` | 关键决策 D-001 ~ D-024（D-019 植物；D-020 朝向；D-021 阿豆；D-022 物品栏与选择性交付；D-023 气泡阶段对话 / 自动售货机解锁 / 通关延后结算；**D-024 HUD 界面优化**） |
| `docs/ASSET_LIST.md` | 素材到货状态 / 来源 / 许可 / 下载清单（含 Astronaut / Spaceship / 普通南瓜） |
| `docs/HANDOFF.md` | 现状快照（给下一位执行 AI 的交接） |
| `docs/NEXT_SESSION_PROMPT.md` | 可直接粘贴给新会话的完整启动上下文 |
| `docs/ARCH_LAYERS.md` | 三层拆分架构契约（逻辑 / Visual / 碰撞，D-008）与迁移状态、UI 说明 |
| `docs/ART_BIBLE.md` / `docs/ART_PIPELINE.md` | 已冻结风格（路线 B）与资产管线 / 实测数据 |
| `docs/ENVIRONMENT_SLOTS.md` | M4 环境美术插槽（用户布局用） |
| `docs/audits/` | 独立验证报告（历史）：`M0_AUDIT.md` · `M1_AUDIT.md` |
| [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md) | 第三方素材许可清单（逐文件 + 必须展示的署名，含 Astronaut/Spaceship/两条 Pumpkin） |
| `Scripts/systems/TutorialDialogue.gd` | 阿豆 5 组气泡台词数据（D-023；用户逐句改字只改这里；`GROUP_NAMES` / `GROUP_LINES`；测试锁组结构 / 触发 / 关键短语） |
| `Scripts/ui/SpeechBubble.gd` · `Scenes/UI/SpeechBubble.tscn` | 阿豆 2D 头顶气泡（纯展示 UI；D-023；`BOTTOM_RESERVED` 按 D-024 调大） |
| `Scripts/ui/HUD.gd` · `Scenes/UI/HUD.tscn` | HUD（D-024：工具快捷栏 `ToolBar/ToolSlot1..4`、单槽种子栏 `SeedBar/SeedSlot` + `SeedHint`、基础操作行 `Controls`；HP 左上、Debug F3；核心/蘑菇/肥料计数改由 Tab 查看） |
| `Scripts/ui/ItemIcon3D.gd` | 3D 微缩图标控件（D-024，纯代码单文件无独立 `.tscn`；透明 SubViewport 单次渲染 + 缓存 + `Fallback` 占位） |
| `Scripts/ui/InventoryPanel.gd` · `Scenes/UI/InventoryPanel.tscn` | 物品栏（Tab 只读查看）与交付模式（逐条勾选核心/蘑菇；标题「交付给阿豆」；D-022 / D-023） |
| `Scripts/world/GuideNPC.gd` · `Scenes/Props/GuideNPC.tscn` | NPC 阿豆（E 气泡翻页 / F 打开交付面板 / 头顶「!」/ 首次自动显示 / `BubbleAnchor`；D-023） |
| `Scenes/Props/CrashedShip.tscn` · `Scenes/Props/Visual/GuideNPCVisual.tscn` | 坠毁飞船「瓜豆号」/ 阿豆视觉（运行时加载模型 + 占位回退） |
| `Scenes/` `Scripts/` `Resources/` | 场景、GDScript、作物数据 `.tres`（`carrot.tres` / `pumpkin.tres`） |
| `Assets/` | 美术 / 音频 / 许可；二进制仅本地保留（D-003），`_inbox/` 为原始素材包 |
| `Tests/` | 15 个 headless 测试（D-024 新增 `m5_hud_test`）；`Tests/_tmp/` 为临时输出（gitignore） |
| `tools/` | `dev.ps1` / `build_exe.ps1` / 固定引擎 / 图标与探针脚本 |
| `docs/images/` | 验收截图（D-024 共 6 张，已落盘 `docs/images/`：`m3_d024_hud_initial.png`、`m3_d024_hud_tools.png`、`m3_d024_hud_seeds.png`、`m3_d024_hud_seed_carrot.png`、`m3_d024_hud_1280.png`、`m3_d024_hud_bossbar.png`；D-021/D-022/D-023 旧截图保留为历史；D-023 共 9 张，已落盘 `docs/images/`：`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`、`m3_d023_result.png`、`m3_d023_shop_locked.png`、`m3_d023_shop_pumpkin_unlocked.png`、`m3_d023_shop_boss_unlocked.png`） |

## 许可与致谢

- **第三方素材**（详见 [CREDITS.md](Assets/Licenses/CREDITS.md)）：
  - CC-BY 3.0（必须署名）：Carrot（Poly by Google）、Assault Rifle（Zsky）、Pitchfork（Poly by Google）、Water Can（Zoe XR）；
  - Public domain / CC0（礼节性署名）：Pistol（Quaternius）、Carrot Character（Polygonal Mind）、Pumpkin（CreativeTrio，霸主南瓜）、Pumpkin（Quaternius，普通南瓜）、**Astronaut（Quaternius，阿豆）**、**Spaceship（Quaternius，瓜豆号）**；Kenney Particle Pack / Voiceover Pack: Fighter（CC0）。
- **源码许可**：待定（作品集展示用途，确定后补充）。
- **引擎**：Godot Engine 4.8（MIT）；引擎本体与导出模板不随仓库分发。
