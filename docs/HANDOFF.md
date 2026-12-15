# HANDOFF — 现状快照（2026-12-15，D-025 后）

> 给下一位执行 AI：先读本文件，再读 `docs/NEXT_SESSION_PROMPT.md`（可直接粘贴给新会话的完整启动上下文）。
> 项目：Sow Melons, Reap Beans! — 作品集/求职展示用垂直切片（Godot 4.8，单关）。
> 工作区（唯一根目录）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。
> 更新：2026-12-15（D-025 后）。D-025 = 5 格实体物品栏重构；当前权威口径以本文件 + `DECISIONS.md` D-025 + `Tests/_tmp/D025_CONTRACT.md`（临时）为准。

## 里程碑状态

| 里程碑 | 状态 |
|---|---|
| M0 基建 | ✅ 固定 Godot 4.8.stable 便携引擎 + dev.ps1/build_exe.ps1 4.8 白名单 + git 基线 |
| M1 移植 | ✅ 旧仓 v0.5.0 逻辑/场景/资源/10 测试移植（后扩为 15 测试体系，check PASS） |
| M2 美术管线 Spike | ✅ 四件套（枪/作物 4 阶段/萝卜怪/VFX+音效）+ 三层拆分（D-008）+ 试玩修复 + **风格冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 🚧 进行中：武器链/BOSS/普通南瓜/宇航员/飞船/医疗包/肥料资产 ✅；D-015 玩法改版 ✅；D-017 武器调参 ✅；D-018 蘑菇避障 + E 拾取 ✅；D-019 南瓜/套种/强化萝卜怪/强化核心 ✅；D-020 模型朝向修正 ✅；D-021 阿豆（坠毁飞船 + NPC）接管交付 ✅；D-023 阿豆 2D 气泡阶段对话（4 阶段 5 组）+ 自动售货机种子解锁 + 通关延后结算 ✅；D-024 HUD 界面优化（旧 HUD 口径已被 D-025 取代）✅；**D-025 5 格实体物品栏重构（无背包；Tab 已删除；14 个 item_id；自动售货机 9 项；选中物品左键使用；E 拾取/收获物品化；Q 丢弃 + ItemPickup；F 直接交付；HUD 5 格 + ItemInfo + 新操作行；ItemIcon3D 14 配置；医疗包/肥料新素材）✅（2026-12-15）**；环境套件暂缓 |
| M4 Art Pass | ⏸ 未开始（**主场景布局由用户亲手设计**，D-009；AI 只做资产接线/回归/截图；D-021 的 NPC/飞船默认摆位待用户重摆） |
| M5 打磨 / M6 包装 | 🚧 渐进中：D-021 阿豆、D-023 气泡/解锁/通关流程、D-024 HUD 优化（基础操作行 Q5 关闭）、**D-025 5 格物品栏与 F 直接交付**已落地；NPC 动画待定；自动保留按钮以后再加；其余打磨、MainMenu/PauseMenu、M6 包装未开始 |

## 当前玩法规则（D-025 权威；D-019 数值不变）

- **设定（D-023）**：货船「瓜豆号」坠毁 → 重新搜集足够多的能源才能启动飞船 → 科研计划正常进行 → 基础核心 / 南瓜 / 套种 / 强化核心 → 霸主种子不在科研计划内 → 击败霸主南瓜 → 能源够了回家。保留船名「瓜豆号」、说话人标题「阿豆 · 货船「瓜豆号」」（`TutorialDialogue.SHIP_NAME` / `get_speaker_title()`；气泡名字标只显示“阿豆”）。
- **命名 / 术语（D-023 起；D-025 延续）**：作物 = **胡萝卜**（carrot.tres）/ **南瓜**（pumpkin.tres）；怪物 = **萝卜怪**（carrot_monster）/ **强化萝卜怪**（carrot_monster_elite）；核心 = **基础核心** / **强化核心**；自动售货机（可简称售货机）；工具 = **喷壶**；BOSS 正名 **霸主南瓜**；NPC = **阿豆**（`GUIDE_NAME`）；库存 = **物品栏**（5 格，无背包）。内部标识符 / 文件名 / 节点名 / 组名不改；现行文档与玩家可见文本统一新术语，旧称只留在 DECISIONS 旧条目与带 `D-025`/`历史标注` 的取代关系段。
- **开局（D-025）**：0 金、HP 100、**5 格全空、selected=0、无草叉/喷壶/任何武器/种子**；初始不再自带工具；草叉/喷壶在自动售货机各 20 金出售。标题 **"Sow Melons, Reap Beans!" 保留**；project/export/exe/目录名不改。
- **键位（D-025）**：

| 操作 | 按键 | 说明 |
|---|---|---|
| 移动 / 冲刺 / 跳跃 | `WASD` / `Shift` / `Space` | 走速 4.5 m/s；冲刺 ×1.6；跳高 1.2 m（含 coyote / 缓冲）；数值不变 |
| 交互 / 拾取 | `E` | 阿豆对话（气泡翻页；阶段 4 打开结算）、自动售货机、成熟收获（E 只收获）、地面拾取（蘑菇/核心/ItemPickup）；**E 不种植/不套种/不投喂/不推进仪式** |
| 使用物品 | 鼠标左键 | 使用当前选中物品：草叉近战 / 喷壶浇水 / 手枪点按 / 步枪长按 / 种子种植或套种 / 霸主种子 / 强化核心投喂 / 肥料 / 医疗包 / 基础核心·作物·蘑菇提示用途 |
| 选格 | `1` `2` `3` `4` `5` | 选第 1–5 格（空槽也可选，无提示）；选中槽橙金描边；`hotbar_1..5` |
| 丢弃 | `Q` | 丢弃当前选中物品到面前可达地面（生成 `ItemPickup`，保留 value/ammo）；空槽无动作无提示；`drop_item` |
| 交付 | `F` | 与阿豆距离 ≤2.8m 时直接交付当前选中可交付物（不暂停/不改鼠标/不开面板）；不在范围无动作无提示；`deliver` |
| 关闭 / 取消面板 | `ESC` | 关闭自动售货机 / 通关结算（失败面板不可关闭） |
| 重开整局 | `R` | 死亡 / 通关后重置整局并重载关卡（不自动显示阿豆气泡、初始「!」不再亮；阶段/解锁/句子进度重置） |
| 调试信息 | `F3` | 左上用时下方显示/隐藏 FPS 与移动状态（默认隐藏） |
| （无功能） | `Tab` | **D-025 已删除、无任何效果**；无背包、无任何交付面板 |

- **14 个 item_id**：

| item_id | 名称 | 获取/用途 | 槽位额外字段 |
|---|---|---|---|
| `pitchfork` | 草叉 | 自动售货机 20 金；左键近战 10 伤害 / 2.2m / 0.6s | value/ammo=-1 |
| `watering_can` | 喷壶 | 自动售货机 20 金；左键给 2.0m 内最近作物浇水（不消耗） | -1 |
| `pistol` | 手枪 | 自动售货机 150 金；左键点按 15 伤害 / 6 发 / 换弹 1.2s | ammo=当前弹药（新购 6） |
| `rifle` | 步枪 | 自动售货机 300 金 + 栏内 1 个基础核心（购买消耗最低价值者）；左键长按 15 伤害 / 30 发 / 0.2s / 换弹 1.6s | ammo=当前弹药（新购 30） |
| `carrot_seed` | 胡萝卜种子 | 自动售货机 20 金；左键 2.5m 内最近普通地块种植/套种（成功消耗） | -1 |
| `pumpkin_seed` | 南瓜种子 | 自动售货机 30 金（基础核心解锁）；左键种植（成功消耗） | -1 |
| `boss_seed` | 霸主种子 | 自动售货机 250 金（强化核心解锁）；左键 2.5m 内最近霸主地 `plant_boss_seed()` | -1 |
| `carrot` | 胡萝卜 | E 收获入栏，value=45；F 可交付阿豆换金币 | value=45 |
| `pumpkin` | 南瓜 | E 收获入栏，value=60×品质倍率（82/90 等）；F 可交付 | value=实际 |
| `mushroom` | 蘑菇 | E 拾取入栏，value=20；F 交付（唯一触发组 0→1 的交付物） | value=20 |
| `base_core` | 基础核心 | E 拾取入栏，value=实际（100 基价，108–150）；买步枪消耗 / F 可交付 | value=实际 |
| `elite_core` | 强化核心 | E 拾取入栏，value=实际（300 基价，324–450）；霸主仪式投喂 / F 可交付 | value=实际 |
| `fertilizer` | 肥料 | 自动售货机 10 金；左键 2.0m 内最近作物施肥 +15 品质（每株最多 2 次，成功消耗选中 1 个） | -1 |
| `medkit` | 医疗包 | 自动售货机 30 金；左键 +50 HP（满血拒绝不消耗，成功消耗） | -1 |

- **自动售货机 9 项（顺序固定；可重复购买、不检查已拥有）**：1 草叉 20 / 2 喷壶 20 / 3 胡萝卜种子 20 / 4 南瓜种子 30（基础核心解锁；`未解锁：获得基础核心后解锁`）/ 5 霸主种子 250（强化核心解锁；`未解锁：获得强化核心后解锁`）/ 6 手枪 150 / 7 步枪 300 / 8 肥料 10 / 9 医疗包 30。`buy_item` 校验顺序：未知→锁定→步枪核心→金币→非步枪满格；步枪需 5 格内 1 个 `base_core` 并消耗价值最低者（同值任取；**原 5 格全满也可买**，消耗腾位放步枪）；非步枪满 5 格拒绝且不扣钱；成功扣钱 + 放第一个空槽 + 自动选中新槽 + emit `inventory_changed` 一次；错误原文：`未知商品`、lock_hint 原文、`需要 1 个基础核心（放在物品栏内）才能购买步枪`、`金币不足（需要 %d 金）`、`物品栏已满（5/5），无法购买（先丢弃或交付一件物品）`。购买成功提示 `已购买：%s`。解锁：南瓜种子←首次获得基础核心（`guide_base_core_obtained`）；霸主种子←首次获得强化核心（`guide_elite_core_obtained`）；永久（卖核心不重锁；reset 重锁）。
- **左键（选中物品；`PlayerTool.debug_use_tool()` 共用入口）**：见上表；距离：喷壶/肥料 2.0m；种子/霸主种子/强化核心 2.5m；空槽/暂停 → false 无动作无提示。**强化核心只消耗选中的那一枚**（不是最低价值全局替换；`BossPlot.feed_elite_core()` 校验当前选中物）；基础核心不能投喂；霸主种子只认最近 `boss_plots`，普通种子遇霸主地由 PlayerTool 拒绝（`霸主南瓜地只能种霸主种子（选中霸主种子按左键）`）；普通种子 2.5m 内无地块 `靠近地块 2.5m 内才能种植`；boss 种子无地 `靠近霸主南瓜地 2.5m 内才能使用霸主种子`；强化核心无地 `靠近霸主南瓜地 2.5m 内才能投喂强化核心`；浇水/施肥无地块 `靠近地块 2m 内才能浇水` / `靠近作物 2m 内才能施肥`；医疗包满血 `生命值已满，不需要使用医疗包`（不消耗）。
- **E（`InteractionComponent` 最近 Interactable）**：阿豆对话、自动售货机、成熟收获、地面拾取（蘑菇/核心/`ItemPickup`）。普通地块 E 只在 `_crop.can_harvest()` 时收获（成熟/预警胡萝卜、成熟南瓜），其余只 toast 提示、不改状态、不消耗；**霸主地 E 永远只提示、不推进/不消耗**；E 不再种植/套种/投喂。`GuideNPC` 的 E 规则（D-023）与 `ResultPanel` 打开逻辑不变。
- **作物物品化（D-025）**：E 收获成功 → 胡萝卜 45 / 南瓜 60×品质倍率（care 80→82、100→90、40→65）入第一个空槽、不自动选中、**不加金币**；满 5 格拒绝（`物品栏已满（5/5），无法收获（先丢弃或交付一件物品）`）且作物保持原状态；混种不可收获；成功 toast `提前收割 胡萝卜：价值 45 金（已放入物品栏）` / `收获 南瓜：价值 %d 金 · 品质 %d（已放入物品栏）`；`harvested` 信号值/品质语义不变；`get_crop_status_text()` 成熟南瓜追加 ` · 可收获（品质 %d，价值 %d 金）`。
- **Q 丢弃**：`RunState.remove_item_at(selected)` + 自动选槽；在玩家前方约 0.9–1.2m 可达地面生成 `ItemPickup`（保存 value/ammo；14 类物品均可丢）；toast `丢弃 %s`；空槽无动作无提示；丢枪终止该枪换弹并保留当时弹药、重拾保留；掉落物不自动吸附/不消失/可 E 拾回；满格拾取失败并保留实体。
- **F 交付**：`PlayerTool` 只按与 `guide_npc` 组距离 ≤ `interaction_range`（2.8m）判定最近阿豆 → `GuideNPC.secondary_interact(player)`；不要求阿豆是最近可交互对象、不经过 `InteractionComponent`；直接调 `RunState.deliver_selected_item()`；仅可交付 `base_core`/`elite_core`/`mushroom`/`carrot`/`pumpkin`；成功按 value 加金 + 自动选槽 + toast `交付 %s：+%d 金（当前金币 %d）` + `Sfx.play_recycle()`；空槽 toast `请先选中要交付的物品（1-5 选择物品栏）`；不可交付 toast `%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜）`；不在范围无动作/无提示；F 不暂停/不改鼠标/不开面板；旧 `GuideNPC.deliver()` 兼容入口已删除（D-025）；`_blocking_panel_open()` 只查 `shop_panel`/`result_panel`。
- **组 0→1 自动显示（D-025 改信号）**：`RunState.mushroom_delivered()` 在成功交付蘑菇时 emit；`GuideNPC` 监听（防重复连接）：此前组 0 且当前组 1、非暂停/无面板阻挡、玩家在 `bubble_visible_range`（3.6m）内 → 组 1 第 1 句自动显示；远离/被挡只亮「!」；已在组 1 再次卖蘑菇不重复；只卖核心/作物不触发（不 emit）；`guide_met` 保持 false（自动组 1 不置 `guide_met`）；`guide_auto_shown` 不变。
- **阿豆气泡（D-023 主体保留）**：`SpeechBubble`（CanvasLayer layer 9 < HUD 10，组 `speech_bubble`，纯展示 3 Label、`mouse_filter=IGNORE`、不暂停不改鼠标；宽 600、正文 19px、深色面板+橙金描边、`BOTTOM_RESERVED=184`）；`bubble_visible_range=3.6`、`auto_open_delay=0.75`、`interaction_range=2.8`；E 规则（隐藏→显示当前句 / 显示→下一句 / 末句循环 / 组 4 且气泡有效可见再 E → 打开结算）；首次自动显示（新进程约 0.75s、不置 `guide_met`、`guide_auto_shown=true`、只一次；headless 与 `--shot` 跳过、`--tutorial` 强制、测试 `allow_headless_auto_open=true`）；镜头遮挡只投影隐藏（进度保留、背对 E 不跳句）；提示常量：`按 E 与%s对话 · 按 F 交付选中物品` / `按 E 继续 · 按 F 交付选中物品` / `按 E 结算 · 按 F 交付选中物品`；头顶「!」= `has_unread_guide_content()` 且气泡未在屏幕上显示。
- **阶段 4 / 通关（D-023 保留）**：击败霸主南瓜 → 不弹结算、`boss_defeated=true`、`run_active=false`（停表，评级按击杀时用时）、toast 引导回阿豆、「!」亮 → 回阿豆 E 显示最后一句（「按 E 结算 ▸」）→ 再 E 打开 `ResultPanel.open()`（置 `boss_result_shown=true`、「!」熄灭）→ ESC 后可重复；死亡仍即时失败面板（不可 ESC 关闭）；`--result` 直开保留。
- **霸主仪式（D-025 选中物品 + 左键）**：选霸主种子左键 `plant_boss_seed()`（消耗选中那枚，`种下霸主种子（仪式 1/3：浇水）`）→ 选喷壶左键 `water_crop()`（不消耗，`仪式 1/3 完成：已浇水`）→ 选肥料左键 `fertilize_crop()`（成功消耗，`仪式 2/3 完成：已施肥`）→ 选强化核心左键 `feed_elite_core()`（只消耗选中的那枚，`强化核心投喂完成！霸主南瓜将在 5 秒后破土`）→ 5s 破土 → 两阶段 Boss（HP 3000，二阶段召唤萝卜怪；破绽期伤害 ×3）→ 击败后按阶段 4 流程结算。基础核心不能投喂；E 只提示不推进；`boss_plots` 组由 BossPlot `_ready` 加入（仍保留 `plots`）。
- **胡萝卜**：种子 20 金；10s 成熟（5+5）→ 5s 窗口可按 E 早收 45 → 5s 预警（仍可 E 早收 45）→ 20s 萝卜怪（HP30 / 伤害8 / 移速3.5 / 距离1.5 / 冷却1.0）；缺水成长 ×1.5 → 12.5s 成熟；杀怪掉基础核心（基础 100）。
- **南瓜**：种子 30 金（需先获得基础核心解锁）；15s 成熟（5+10）；**永不变异**；成熟后按 E 收获按品质结算（基础 60 × 品质倍率：care 40–100 → 65–90）；成熟后不能套种。
- **套种**：仅南瓜未成熟（发芽/成长中）且当前选中胡萝卜种子 + 左键（`Plot.use_seed("carrot_seed")`）可套种（成功消耗 1 个胡萝卜种子）；混种体沿用南瓜进度与照料、等效一株（单进度/单份水肥虫/品质），不可采收；15s 到成熟点跳过 MATURE 直接 5s 异变预警（不可 E 收获）→ 20s 强化萝卜怪（HP200 / 伤害20 / 移速2.6 / 距离1.5 / 冷却1.0）；两株一起消失；击杀掉**强化核心**（基础 300）并清空地块；套种时机（0s/8s）不影响 15s/20s 时间点。
- **核心**：基础核心 = 步枪门槛（购买消耗栏内价值最低者 1 个；原 5 格满也可买）/ 可交付阿豆换金币；强化核心 = 霸主仪式第 3 步投喂（只消耗选中的那枚；基础核心不能顶替）/ 可交付阿豆换金币。核心拾取：E（`CorePickup`，基础青/强化更大橙金；无自动吸附/自动入包；满格保留；成功入栏并置 guide 标记 `guide_base_core_obtained`/`guide_elite_core_obtained`）。`get_slot` 返回副本；`add_item` 不自动选中；`reset_run` 清 5 格/selected/金币/阶段/解锁/通关、保留 `guide_met`/`guide_auto_shown`。
- **武器**：草叉 10 伤害/2.2m/0.6s；手枪 150 金（15 伤害/6 发/只能点按/换弹 1.2s）；步枪 300 金 + 1 个基础核心（15 伤害/30 发/0.2s 可长按/换弹 1.6s；强化核心不能买步枪）；弹药存槽位 `item.ammo`（`RunState.set_slot_ammo` 静默改，不 emit）；`AmmoInfo` 只在选中手枪/步枪时显示（`%s %d/%d` / `换弹中…`），其余 12 类与空槽隐藏。
- **肥料 / 医疗包**：肥料 10 金 / 每次 +15 品质（每株最多 2 次；成功才消耗选中 1 个）；医疗包 30 金 / +50 HP（满血拒绝不消耗；上限 100；成功消耗选中 1 个）；care = clamp(40 + 水 20 + min(肥次数×15,30) + 无虫 20, 0, 100)；品质倍率统一 `CropGrowth.quality_multiplier()`。
- **自动售货机**：见上 9 项（D-025 新增草叉/喷壶各 20 金）；Q 已改为丢弃（不再切换种子）。
- **经济闭环（D-025 新流程）**：采蘑菇（E 拾取）→ F 交付阿豆卖钱（20/朵）→ 买草叉/喷壶/种子 → 选种左键种植/套种 → 喷壶左键浇水 / 肥料左键施肥 → 击杀萝卜怪/强化萝卜怪 → 核心 E 拾取 → 买手枪 → 解锁南瓜种子 → 套种得强化核心 → 解锁霸主种子 → 买步枪（消耗基础核心）→ 选物品左键完成霸主仪式 → 击败霸主南瓜 → 回阿豆按 E 结算回家。**收割的胡萝卜/南瓜不再是直接金币，而是物品**：入选中的物品栏，可 F 交付阿豆换金币，或留作它用。

## HUD（D-025；`Scenes/UI/HUD.tscn` + `Scripts/ui/HUD.gd`；逻辑画布 1152×648，1280×720/1920×1080 等比缩放）

- **层级/保留**：HUD layer 10、`SpeechBubble` layer 9；保留 `HPBar`+`HPText`（16..248 × 12..42，在用时正上方）、`TimerLabel`（y=48）、`Debug`（y=78，F3 默认隐藏）、`Prompt`（顶 -172 / 底 -142 = 476..506）、`AmmoInfo`（892..1136 × 508..538）、`GoldLabel`（892..1136 × 544..574）、`BossBar`（256..896 × 10..34）、`CropInfo`（592..1136 × 12..40）、`Crosshair`、`Toast`（256..896 × 372..408）、`HitFlash` 原位/原样；所有 HUD `Control` `mouse_filter=IGNORE`；不做拖拽/点击。
- **5 格物品栏**：`Root/ItemBar`（HBoxContainer，底部居中：x=326..826、y=520..612；5 个 `ItemSlot1..5`，各 92×92、间隔 10、底 -36）。每槽：`Number`（槽内 8,4 / 24×22，1–5 常驻）、`SeedBadge`（槽内 58,4 / 28×22，文本 `种`，仅 `carrot_seed`/`pumpkin_seed`/`boss_seed` 且槽非空时可见）、`Icon`（`ItemIcon3D`，非空槽懒创建 1 个、空槽释放，子序 `Icon(0) < Number(1) < SeedBadge(2)`）。样式：选中（含空槽）= 橙金 `Color(1, 0.88, 0.4)` 边框 2 + 略亮底；非选中非空 normal；非选中空槽 empty；数字常驻；初始 5 空、第 1 格 selected。**空槽释放 Icon/视口；同槽非空换物复用同一 Icon 再 `setup(new_id)`；5 槽最多 5 组件/5 SubViewport。**
- **左下 `Root/ItemInfo`**：16..316 × 510..604（300×94、14px、autowrap、outline 3、vertical TOP）：空槽 `当前物品：空`；非空 `当前物品：<名>` + 换行 + `RunState.get_item_use_hint(item_id, value)`（如 `当前物品：草叉\n左键：近战攻击`；`当前物品：蘑菇\n价值 20 金 · 交给阿豆（F）`；`当前物品：基础核心\n价值 135 金 · 可买步枪 / 交给阿豆（F）`；`当前物品：强化核心\n价值 360 金 · 可喂霸主南瓜 / 交给阿豆（F）`）。
- **底部操作行 `Root/Controls`**：16..1136 × 618..640（13px、单行居中不换行、实测文本宽 576<1120 不截断）：逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`。
- **刷新与接口**：HUD 只订阅 `RunState.inventory_changed`（`_on_inventory_changed` 同步 5 格/高亮/图标/角标/ItemInfo/金币；暂停中购买也立即刷新）与 `health_changed`；金币另有 `_process` 兜底；`AmmoInfo` 由 PlayerTool 更新并订阅 `inventory_changed`（选中枪械显示、其它隐藏）。只读测试接口：`get_item_slot_state(slot)`（1..5；13 键：`slot,item_id,item_name,empty,selected,has_icon,icon_item,icon_is_fallback,number,style,is_seed,seed_badge_visible,seed_badge_text`；越界 `{}`）、`get_item_info_text()`、`get_controls_text()`；旧 `get_tool_slot_state`/`get_seed_slot_state` 已删除（D-025）。
- **`seed_badge_text` 约定**：SeedBadge 节点文本恒为「种」（非种子只隐藏、不改文本）→ `seed_badge_text` 对所有槽恒返回「种」；是否显示看 `seed_badge_visible`（仅非空且 3 种子为 true；carrot/pumpkin 收获物不算种子）。
- **`ItemIcon3D`（14 配置）**：透明 SubViewport 256×256 + 正交 3/4 相机（yaw 32°/仰角 22°）+ 灯光；`UPDATE_ONCE` 一次性渲染（非 `UPDATE_ALWAYS`）；`ResourceLoader.exists` + 失败安全回退 `Fallback`；4 武器与 carrot/pumpkin 原配置不变；`carrot_seed`=Crops/Carrot/Carrot.glb（fill 0.68、yaw 24、exp 1.0）、`pumpkin_seed`=Crops/Pumpkin/Pumpkin.glb（fill 0.68、yaw 10、exp 0.86）、`boss_seed`=Boss/Pumpkin/Pumpkin.glb（fill 0.70、yaw 10、pitch 0、exp 1.0）、`fertilizer`=Items/Fertilizer/FertilizerBag.glb（fill 0.80、yaw 20）、`medkit`=Items/Medkit/FirstAidKit.glb（fill 0.80、yaw 20）；`mushroom`/`base_core`/`elite_core` 的 `path=""`，Fallback 符号 菇/核/强（`setup` 返回 false、无 SubViewport）；未知 item 仍 `?`；11 个非空模型路径（9 个唯一 GLB + 2 复用）；种子 fill 明显小于收获物 0.88。图标观感参数为首版值（`boss_seed` 正脸 yaw 等需实拍确认）。
- **自动售货机面板（`ShopPanel`）**：9 项动态构建（顺序同 `SHOP_ITEMS`）；锁定商品灰显/禁用 + 条件提示原文；`open()` 仅 visible 或 `get_tree().paused` 时拒绝（旧物品栏互斥已删；D-025）；购买成功立即 `refresh()`；9 项在逻辑 1152×648 实测面板 1040×541（y=53..594；Items y155..473、Message y483..505、Hint y515..533、CloseButton y543..574）、全部单行可点、不遮挡 Message/CloseButton；**未加 ScrollContainer**；只读 API `get_item_button(s)` / `is_item_locked` / `get_item_lock_hint` / `get_item_text` / `get_item_state` / `refresh` 保留。

## 素材（D-025 新增两件 CC0；其余沿用）

- 已接入：Pistol、Assault_Rifle、Pitchfork、WaterCan、Carrot、CarrotCharacter（萝卜怪/强化萝卜怪）、Pumpkin（CreativeTrio，霸主南瓜）、Pumpkin（Quaternius，普通南瓜）、Astronaut（Quaternius，NPC 阿豆）、Spaceship（Quaternius，坠毁飞船）、Kenney spark_04、Kenney kill_it.ogg；**D-025 新增**：`Assets/Models/Items/Medkit/FirstAidKit.glb`（Quaternius，CC0，来自 `Assets/_inbox/First Aid Kit by Quaternius - wP00rePSRD.glb`，poly.pizza `https://poly.pizza/m/wP00rePSRD`；754 tris、3 材质 Red/Black/White、无贴图/动画，原始 AABB≈0.0079m）与 `Assets/Models/Items/Fertilizer/FertilizerBag.glb`（Quaternius，CC0，来自 `Assets/_inbox/Bag Open by Quaternius - rJuZexcuhU.glb`，poly.pizza `https://poly.pizza/m/rJuZexcuhU`；280 tris、2 材质 Bag/Bag_Inside、无贴图/动画，原始 AABB≈0.002m）；用途：医疗包/肥料的 HUD 图标与 3D 掉落模型、`ItemPickup` 地面模型；由 AABB 归一。已登记 `Assets/Licenses/CREDITS.md` 并加入礼节署名。`Vending Machine by J-Toastie`（CC-BY 3.0）已下载未使用、未接入、**不入 CREDITS**，留 `_inbox` 待 M4（见 ASSET_LIST §6）。
- 原始包留 `Assets/_inbox/`（含 `.gdignore`）；许可全部登记 `Assets/Licenses/CREDITS.md`（含两条 Pumpkin、D-025 两件新素材）。
- 待用户：环境套件（暂缓，M4 布局前下载）；可选害虫低模；可选普通南瓜替换。

## DevTools / dev.ps1（D-025）

- 新参数：`--grant-items=<item_id[=value],...>`（`-GrantItems`）、`--select-slot=<1..5>`（`-SelectSlot`）、`--drop-item`（`-DropItem`）、`--deliver-item`（`-DeliverItem`）；旧 `--fertilize`/`-Fertilize` 删除（D-025）。
- 适配：`--grant-tools` 逐件加 4 工具/武器（不 dedup）并自动选中最后加入项；`--give-seeds`/`--grant-seeds` 映射为种子物品（`carrot:2,pumpkin:1,boss:1`）并自动选中最后加入项；`--seed`/`--tool` 选中第一个对应槽；`--cores`（+n base_core，value 150）/`--elite-cores`（+n elite_core，value 450）/`--boss-seed`（加 boss_seed 并置 `guide_elite_core_obtained=true`）入栏并自动选中；`--use-tool` 第 14 帧 = 使用当前选中物品；`--ritual` 新流程：必要时补件 → 选中对应物品调用 `plant_boss_seed()` → `water_crop()` → `fertilize_crop()` → `feed_elite_core()` → `debug_advance_ritual(5.1)`；`--interact` 第 10 帧、`--grow-plots`/`--ritual` 第 12 帧、`--boss-telegraph`/`--boss-phase2`/`--deliver-item` 第 16 帧、`--harvest`/`--result`/`--failure` 第 18 帧、`--drop-item` 第 20 帧。
- 执行顺序：授权类参数按 CLI 顺序逐件入栏（每成功 add 后自动选中该槽）→ `--seed` → `--tool` → `--select-slot`（最后覆盖）→ `--guide-group`。未知项/满格忽略并打印 WARNING（不 `push_error`）、不中断。
- 守卫：全部仅带 `--shot` 生效；无 `--shot` 零副作用（`set_process(false)`）；暂停时 `PlayerTool.debug_use_tool()/debug_drop_item()/debug_deliver()` 返回 false 不生效；`DevTools` 为 `PROCESS_MODE_ALWAYS`，面板暂停时仍可截图/退出；`--tutorial` 强制气泡自动首显、`--shot` 默认抑制自动气泡、`--guide-group` 只置标记不自动冒泡；`--interact-count` 遇暂停停止。
- `dev.ps1` 必须 UTF-8 with BOM；`-Resolution` 仅窗口尺寸；`-SelectSlot` 传 0 表示未指定。

## 验收基线（2026-12-15，D-025 后）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                          # 期望 RESULT: PASS (0 project errors)
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
```

当前：`check` PASS（0 project errors、1 条证书噪声）；**15/15 测试 PASS、断言总数 7991 / 0 FAIL**（分项：m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=102、m4_boss=41、m4_result=66、m5_run_flow=121、m5_tutorial=1633、m5_inventory=1837、m5_hud=2326、arch_layers=202；以上为 2026-12-15 全量复跑结果）。测试文件仍 15 个、不增删，全部按 D-025 重写/适配（旧 3448 断言作废；见 TECH_SPEC §8）。
测试名（15）：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / m5_tutorial / m5_inventory / m5_hud / arch_layers。
- **真实窗口验收（D-025）**：探针 `Tests/_tmp/d025_window_probe`（不入 git）：**114 checks / 0 failed**（1280×720 两次 + 1920×1080 一次均 PASS）；perf：FPS ~200+（探针所在窗口）、draw calls 114–117、primitives 4430；5 个模型图标时 5 个 SubViewport 全部 `UPDATE_ONCE`、无 `UPDATE_ALWAYS`；真实按键/鼠标覆盖：1-5 含空槽、Tab 无效、F 交付蘑菇 + 组 1 气泡、商店真实点击（满格拒绝/步枪扣最低价值核心/原满格可买/重复买步枪/暂停即时刷新/5 模型图标/AmmoInfo）、F 远处无动作、F 地块旁不施肥、Q 丢枪→ItemPickup→E 拾回保留弹药、真实 E 拾取核心 135/蘑菇 20、满格 E 拒绝保留实体、左键种子/浇水/施肥/医疗包、真实 E 收获胡萝卜入栏、左键霸主仪式四步 + E 不推进 + 基础核心拒绝 + 选中强化核心投喂 + 破土 3000HP；日志仅证书白名单噪声、0 SCRIPT ERROR；用户实机试玩待办。
- **历史标注（D-025 已取代）**：D-023 为 14/14、2637 断言、真实窗口 166 checks / 0 failed；D-024 为 15/15、3448 断言（`m5_hud_test` 811、`m5_tutorial_test` 1060、`m5_inventory_test` 493、`arch_layers_test` 129）、真实窗口探针 75 checks / 0 failed；旧数字不再作为当前基线。

## D-025 截图（9 张；已落盘 `docs/images/`；旧截图不重拍）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_hud_initial -Resolution "1920x1080" -ShotFrames 70
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_hud_items -Resolution "1920x1080" -GrantItems "pitchfork,rifle,carrot_seed,pumpkin_seed,boss_seed" -SelectSlot 1 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_hud_values -Resolution "1920x1080" -GrantItems "base_core=135,elite_core=360,carrot=45,pumpkin=82,mushroom=20" -SelectSlot 1 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_hud_1280 -Resolution "1280x720" -GrantItems "pistol,rifle,carrot_seed,pumpkin_seed,base_core=120" -SelectSlot 2 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d025_new_assets_probe.tscn -Name m3_d025_new_assets -Resolution "1920x1080" -ShotFrames 70
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_shop -Resolution "1920x1080" -PlayerPos "2,1.05,14" -Interact -ShotFrames 80
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_drop -Resolution "1920x1080" -GrantItems "pistol,medkit,carrot_seed,pumpkin_seed" -SelectSlot 1 -DropItem -Pitch -55 -ShotFrames 80
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_deliver -Resolution "1920x1080" -GrantItems "mushroom" -DeliverItem -Yaw 58 -ShotFrames 80
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d025_harvest_probe.tscn -Name m3_d025_harvest -Resolution "1920x1080" -Interact -ShotFrames 70
```

对应文件与内容：`m3_d025_hud_initial.png`（初始：HP/用时/5 格空槽 + 序号/ItemInfo「当前物品：空」/操作行/金币）、`m3_d025_hud_items.png`（5 格：草叉/步枪/3 种子带「种」角标，选中草叉）、`m3_d025_hud_values.png`（基础核心/强化核心/胡萝卜/南瓜/蘑菇；选中基础核心；ItemInfo 价值 135；核心/蘑菇 2D 符号 核/强/菇）、`m3_d025_hud_1280.png`（1280×720 密排：5 格 + ItemInfo + Prompt + Controls + Ammo 步枪 30/30 + Gold）、`m3_d025_new_assets.png`（临时探针：槽位医疗包/肥料图标 + 地面 3D 医疗包/肥料 ItemPickup）、`m3_d025_shop.png`（9 项、草叉/喷壶 20 金在顶、锁定灰显 + 解锁提示；Panel 1040×541 无溢出）、`m3_d025_drop.png`（Q 丢手枪→地面 3D 手枪 + `按 E 拾取 手枪` + `丢弃 手枪` + 自动选医疗包）、`m3_d025_deliver.png`（F 交付蘑菇：`交付 蘑菇：+20 金（当前金币 20）` + 组 1 第 1 句气泡自动显示 + `按 E 继续 · 按 F 交付选中物品`；无面板/未暂停）、`m3_d025_harvest.png`（临时探针：E 收获成熟胡萝卜→入栏 + toast + ItemInfo 胡萝卜 45 金）。
历史截图（不重拍）：`m3_d024_*`（6 张）、`m3_d023_*`（9 张）、`m3_d022_*`、`m3_d021_*`、`m3_d019_*`、`m1_*` 等保留于 `docs/images/`，仅作历史（D-025 已取代旧 HUD/旧物品栏/旧交付口径）。临时探针/截图（`Tests/_tmp/d025_*`、`qa_d025_*.png`）不入 git、不列交付截图。

## 已知坑 / 实现注意

- **F 距离判定不走 `InteractionComponent`**：`PlayerTool` 直接找 `guide_npc` 组中距离 ≤ `interaction_range`（2.8m）的最近阿豆 → `GuideNPC.secondary_interact(player)`；不要求阿豆是最近可交互对象；附近有掉落物/作物时仍按距离交付；F 不暂停/不改鼠标/不开面板；不在范围无动作无提示；F 在地块旁不施肥（施肥是选中肥料 + 左键）。`GuideNPC.secondary_interact` 自身不检查距离。
- **E 不推进**：普通地块 E 只在成熟/预警胡萝卜、成熟南瓜时收获，其余只提示；霸主地 E 永远只提示不推进/不消耗；种植/套种/投喂/施肥全走左键；`E 键拾取` 统一走蘑菇/核心/`ItemPickup`。
- **满格保留**：E 拾取（蘑菇/核心/`ItemPickup`）、E 收获、非步枪购买在满 5 格时拒绝且不扣钱/不消耗/实体或作物保持；步枪购买是特例（消耗栏内最低价值基础核心腾位，原 5 格全满也可买）；`物品栏已满（5/5），无法拾取` / `…无法收获（先丢弃或交付一件物品）` / `…无法购买（先丢弃或交付一件物品）`。
- **自动选槽**：当前选中槽被使用/丢弃/交付/消耗变空 → 从该槽起按 +1 循环找最近非空槽；全空停留原槽；移除未选中槽不因该移除跳转（但买步枪成功后新步枪自动选中）；`add_item` 不自动选中；拾取/收获不改变当前选中槽（除非当前选中的就是被填入的空槽）。
- **步枪购买最低价值与满格特例**：`buy_item("rifle")` 校验顺序：未知→锁定→5 格内有 `base_core`（否则 `需要 1 个基础核心（放在物品栏内）才能购买步枪`）→金币→（非步枪才判满格）；消耗 5 格内价值最低的 `base_core`（同值任取）；新步枪放第一个空槽并自动选中；不消耗 `elite_core`；`buy_item` 只 emit `inventory_changed` 一次；不检查已拥有、可重复购买。
- **组 0→1 改信号**：`RunState.mushroom_delivered()` 在交付蘑菇成功时 emit（`deliver_selected_item()` 内）；`GuideNPC._ready` 连接（防重复）；`_on_mushroom_delivered` 只在「此前组 0 且当前组 1、非暂停/无面板、范围内」时自动显示组 1 第 1 句；远离/被挡只亮「!」；已在组 1 再卖不重复；只卖核心/作物不 emit；`guide_met`/`guide_auto_shown` 不变；`reset_run` 不重置这两个；旧面板关闭触发已删除。
- **D-025：旧 API/旧 HUD/旧输入全删**：旧 RunState 字段/API（`core_values`、`seed_stock`、`TOOL_SLOTS`、`seed_changed`、`tools_changed`、`select_tool`、`consume_seed`、`get_tool_slot_state`/`get_seed_slot_state` 等）已删除；旧 HUD 节点（`ToolBar`/`SeedBar`/`SeedSlot`/`SeedHint` 等）与旧只读 API 已删除；旧输入动作 `seed_cycle`/`fertilize`/`inventory` 已删除；旧 `InventoryPanel` 文件与 Level01 实例已删除；旧 `GuideNPC.deliver()` 已删除；旧 `try_secondary_interact` 已删除；`Tab` 无任何效果。现行代码/文档勿再引用（历史/测试扫描见 TECH_SPEC §8）。
- **`seed_badge_text` 约定**：恒为「种」；可见性看 `seed_badge_visible`；空槽无图标、无角标。
- **空槽释放 `Icon`**：空槽立即 `remove_child` + `queue_free`（`get_node_or_null("Root/ItemBar/ItemSlotN/Icon") == null`），不是保留隐藏；同槽非空换物复用同一 Icon 实例并 `setup(new_id)`；最多 5 组件/5 SubViewport；`reset_run` 后 0/0。
- **新素材原始 AABB 极小**：FirstAidKit≈0.008m、FertilizerBag≈0.002m（Boss/Pumpkin≈0.003m）；`ItemIcon3D` 按投影包围归一、`ItemPickup` 按 AABB 归一落地；不要用原始单位判断尺寸。
- **`--shot` 抑制自动气泡**：headless（`check`/测试）与 `--shot` 默认跳过自动冒泡；`--tutorial`/`-Tutorial` 强制；拍气泡需阿豆入镜（`-Yaw 58`）；`--guide-group` 只置标记不自动冒泡；`--guide-group` 仅带 `--shot` 生效；`--interact-count` 遇暂停停止。
- **旧截图历史**：D-021/D-022/D-023/D-024 截图不重拍、不作当前交付截图；D-025 交付截图为 9 张 `m3_d025_*`。
- **测试仍 15 个文件**：不新增/删除；全部按 D-025 重写/适配；断言总数 7991 / 分项见 TECH_SPEC §8（m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=102、m4_boss=41、m4_result=66、m5_run_flow=121、m5_tutorial=1633、m5_inventory=1837、m5_hud=2326、arch_layers=202）；旧 3448/2637 仅历史。
- **headless 视口**：默认 visible rect 为 1152×1152；要按 1152×648 断言坐标，测试先 `get_window().size = Vector2i(1280, 720)` 并 await 1–2 帧（`m5_hud_test` 已如此）。HUD 坐标见上（ItemBar 326..826 × 520..612；ItemInfo 16..316 × 510..604；Controls 16..1136 × 618..640，文本宽 576）。
- **ShopPanel**：9 项无 ScrollContainer；`open()` 仅 visible/paused 拒绝；购买后立即 `refresh()`；HUD 自己经 `inventory_changed` 刷新；`AmmoInfo` 由 PlayerTool 订阅 `inventory_changed` 即时刷新；自动售货机打开时暂停、鼠标可见、ESC/关闭按钮退出。
- **HUD 刷新**：只订阅 `inventory_changed` + `health_changed`（不要改回只靠 `_process`；金币有 `_process` 兜底）；暂停时 `_process` 停但信号回调仍执行。
- **气泡/阶段 4 历史坑（仍有效）**：真实出生视角阿豆在画面左侧外 → 自动首显照常（逻辑 active）但投影不可见、HUD 正常提示，转向阿豆才看到；镜头遮挡只投影隐藏、背对 E 不跳句（`get_prompt`/`interact` 以 `is_bubble_on_screen()` 判定“显示中”）；`GuideNPC.is_npc_in_camera_view()` 与 `SpeechBubble` 投影判定一致；headless/无相机视为在镜头内；`BossPlot` 击败不弹结算、`ResultPanel.open()` 才置 `boss_result_shown`；`ResultPanel` 的 R 分支先 `set_input_as_handled()` 再 `_restart_run()`；`HUD.gd` 调试行仅在 `_debug.visible` 时读 `is_sprinting`（假玩家桩不报错）；headless 下 `Input.mouse_mode` 不可观测（用 `last_mouse_mode` + 真实窗口探针）。
- 旧坑仍有效：模型运行时 `load` + exists + 占位回退；PowerShell 批量替换含引号文本慎用；`dev.ps1` 为 UTF-8 BOM，其余无 BOM；`Tests/_tmp/` 探针不入 git；`ShopTerminal` 外观不改。

## 下一步（建议顺序）

1. **用户试玩 D-025**（无参数 `dev.ps1 run`）：确认 5 格物品栏（1–5 选格含空槽、左键使用、Q 丢弃、F 交付）、自动售货机 9 项（草叉/喷壶 20 金、可重复购买、步枪核心/原满格可买、满格拒绝）、E 拾取/收获物品化、HUD 5 格 + 左下 ItemInfo + 新操作行 + 3D 图标、新素材医疗包/肥料；并连同 D-023 气泡/解锁/阶段 4/R 重开与 D-019 数值一起确认。收集问题按 D-025 反馈；不要擅自改 D-019 数值。
2. **已完成收尾（Lead）**：D-025 断言数/分项已填（7991；m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=102、m4_boss=41、m4_result=66、m5_run_flow=121、m5_tutorial=1633、m5_inventory=1837、m5_hud=2326、arch_layers=202）与提交哈希已记录（`d31f442` 代码/素材/CREDITS/ASSET_LIST、`8ba7c35` 全量 15 测试、docs 交接收尾为本文件所在提交）；9 张 `m3_d025_*` 截图已落盘 `docs/images/` 且文件名与文档一致；`check` + 15 测试全绿；真实窗口探针 114 checks / 0 failed。
3. **遗留微调（可选）**：图标观感参数（`boss_seed` 正脸 yaw、`medkit`/`fertilizer` yaw、种子 fill 0.68/0.70）按实拍微调，只改 `ItemIcon3D.ITEM_CONFIGS`；`ShopPanel` 无滚动（如未来加商品再评估）。
4. **以后再加（D-022 Q6）**：自动保留按钮；买回/容量/拖拽不做（使用/丢弃已由 D-025 提供）。
5. **阿豆台词（用户可改）**：只改 `Scripts/systems/TutorialDialogue.gd`（`GROUP_NAMES`/`GROUP_LINES`/`GUIDE_NAME`/`SHIP_NAME`）；D-025 只改组 0 第 3 句、组 1 第 2 句，其余 11 句不变；测试只锁组结构/触发/关键短语 → check + 全量 15 测试 → commit。
6. **可选 NPC 动画**：待定；默认静态 Idle（保留 AnimationPlayer）；Idle 循环/靠近 Wave 由逻辑信号 + VisualController 驱动（D-008）。
7. **M4**：用户亲手设计/重摆（含 GuideNPC/CrashedShip 默认位、环境套件）；AI 跑 check + 15 测试 + 截图 + 性能预算后 commit。`Vending Machine` 已下载未使用，留待 M4 评估（当前 `ShopTerminal` 外观不改）。
8. **环境套件**：用户下载 → 探针验收 → CREDITS → 接入 `Scenes/World/LevelArtRoot.tscn` 插槽（碰撞留在 Level01）。
9. **M5/M6**：其余动画/VFX/音频/菜单（MainMenu/PauseMenu 未做；HUD 目标线不做；HUD 不做鼠标交互/拖拽/图标动画）→ `build_exe.ps1` 实测、README/录屏/GIF、Release、许可清单定稿。D-019 肥料（10 金/+15）仍是待调参项。

## 红线

旧仓只读；不开 GUI 编辑器；不联网下载素材；只收 CC0/明确 CC-BY；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM；
每节点 check PASS → 中文 commit → 中文四问汇报（做了什么/现在能玩/下一步/需要用户做什么）；不擅自扩范围/改数值；
标题与工程/exe/目录名不改；历史审计与 DECISIONS 旧条目原文不改；二进制资产不进 git；旧物品栏/旧交付面板/旧对话面板/旧 `deliver()` 入口均已删除，勿再引用；`Tab` 已删除、无任何效果；无背包、无任何交付面板；基础操作展示（Q5）已随 D-024 完成并在 D-025 更新文案（阿豆台词仍不含操作教学）；`GuideNPC`/`BossPlot`/`ResultPanel` 等既有位置与碰撞不变（D-025 仅 Level01 移除旧物品栏实例）；D-025 只改库存/键位/交付入口/HUD 展示/新素材/DevTools，不改 D-019 生长/品质/血量/伤害/评级等数值（除新增草叉/喷壶各 20 金）；术语只改可见文本。

## 文档索引

`docs/VS_PLAN.md`（里程碑/范围/D-025 验收摘要）· `docs/TECH_SPEC.md`（工程约定/命令/测试矩阵/DevTools 参数）· `docs/DECISIONS.md`（D-001~D-025；D-025 = 5 格实体物品栏重构）· `docs/ARCH_LAYERS.md`（三层拆分/迁移状态/UI 元素说明）· `docs/ART_BIBLE.md`（已冻结风格 B）· `docs/ART_PIPELINE.md`（资产管线）· `docs/ASSET_LIST.md`（到货/来源/许可；D-025 新增医疗包/肥料）· `docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）· `docs/images/`（验收截图；D-025 为 `m3_d025_*` 9 张，D-024 `m3_d024_*`、D-023 `m3_d023_*`、D-022 `m3_d022_*`、D-021 `m3_d021_*`、D-019 `m3_d019_*` 为历史）。

## 最近提交

D-025：`d31f442`（feat(m3): D-025 五格实体物品栏与统一拾取/丢弃/使用/交付；含医疗包/肥料素材接入与 CREDITS/ASSET_LIST）· `8ba7c35`（test(m3): D-025 重写物品栏与 HUD 测试并适配全量 15 测试）· docs 交接收尾（本文件所在提交）。
历史：D-024 `f5c5351`（feat(m3): D-024 HUD 布局重排与 3D 物品图标 —— 逻辑/UI/测试/工具）· `adf7b05`（docs(m3): D-024 HUD 验收截图 —— 6 张）· D-023 `d69523f`（逻辑/UI/测试/文档同步）· `49707bf`（气泡视觉/截图）· D-022 `df17b20`（物品栏与选择性交付）· `587ba74`（文档与交接）· D-021 `a71593b`/`2b052a6`/`34ea0e4` · D-019 `501e58b`/`7da16af`/`451ee6e` · D-018 `da7a05b` · D-020 `602c2f8` · D-017 `7c1b12f` · D-015 `14cf5c9`。
