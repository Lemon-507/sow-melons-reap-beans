# Sow Melons, Reap Beans! — 垂直切片 v1.0.1-demo

> **下载 / Download**：[GitHub Release v1.0.1-demo](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.1-demo) · Windows x64 · `SowMelons-win64-v1.0.1-demo.zip`（解压后双击 `SowMelons.exe`）

> **v1.0.1-demo（D-036）补丁发布**：源码许可为 **All rights reserved**（非开源许可，见 [LICENSE](LICENSE)）；修复已施肥胡萝卜成熟/异变预警提示仍显示基础价 45 金的问题，现与实际 E 收获一致显示 **75 金**。玩法、数值、关卡、UI、素材与 Credits 不变。历史版本 `v1.0.0-demo`（D-034）的标签与下载包保持原样，不包含这两项后续改动。

> **作品集 / 求职展示用**的 1 关核心循环垂直切片：货船「瓜豆号」坠毁 → 与 NPC「阿豆」对话 → E 拾取蘑菇 / 用 5 格物品栏装下全部家当 → 在阿豆旁按 F 直接交付换金币 → 自动售货机买草叉/喷壶/种子/武器 → 左键使用选中物品（种植 / 浇水 / 施肥 / 射击）→ E 收获作物入栏 → F 交付换金币 → E 拾取核心 → 解锁南瓜 / 套种 / 强化核心 → 霸主南瓜 → E 拾取霸主核心 → 回阿豆按 F 交付，立即通关结算。
> **不是完整游戏**：只有 1 关、1 套美术、简单 UI 与音效；目标是展示完整可玩闭环与工程 / 美术管线能力。
> 标题保留 "Sow Melons, Reap Beans!"（“种瓜得豆”的荒诞感）；内部玩法按 D-019 为「胡萝卜 / 南瓜 / 套种」，D-021 引入 NPC 阿豆，D-023 改为 2D 头顶气泡阶段对话（4 阶段 5 组）、自动售货机种子解锁与通关延后结算，D-025 重构为 5 格实体物品栏（无背包；自动售货机 9 项；选中物品左键使用；E 拾取/收获物品化；Q 丢弃 + ItemPickup；F 在阿豆旁直接交付；HUD 5 格 + 左下 ItemInfo + 新操作行；3D 图标），**D-026 新增第 15 个物品「霸主核心」（击败霸主→E 拾取→阿豆旁 F 交付→直接结算）、全非工具物品第一人称手持模型，并以四件新素材替换蘑菇/基础核心/强化核心外观、接入霸主核心模型；D-027 将 Vending Machine 美术资源接入自动售货机（ShopTerminal）世界外观并登记 CC-BY 署名；D-028 由用户亲手定稿 Level01 最终布局（删 CoverA–F、只留 CoverG、BossPlot/ShopTerminal 移位、售货机背靠飞船正面朝 -Z）并永久取消环境套件/HDRI；D-029 接入游戏外壳（MainMenu 主场景、ESC PauseMenu、设置/操作说明/制作名单、Master/Music/SFX 音频总线与 GameSettings 设置）并关闭 M4 缩减范围（光照/雾/后处理跳过）**；**D-030 中度重做 Boss 招式（一阶段冲撞↔地刺、二阶段固定循环 地刺→孢子弹幕→震地、震地 3.0s 高台安全 + 屏幕中间字幕、强化萝卜怪 ×2、孢子弹幕 7.5 m/s + 扇形前摇、Antler 地刺美术 CC-BY 3.0、HUD BossWarning、Credits 19 条）**；**D-031 更新自动售货机 9 项商品描述与步枪价格展示文本、阿豆 5 组台词扩为 16 句（4/5/3/3/1），价格/购买/解锁/机制不变**；**D-032 作物成长硬暂停（GROWING 阶段需水达标且无虫害才推进，发芽/成熟/预警/怪物时间线不变；不再有缺水 ×1.5；标签 缺水暂停/虫害暂停/缺水+虫害暂停/成长中）+ 害虫 Ladybug 新视觉（`PestVisual` 运行时加载 CC-BY 3.0 模型、AABB 0.30m 三轴居中、旧红球 fallback；Credits 20 条；D-028 新美术永久取消的单项例外）**；**D-033 修正草叉/手枪商店描述与普通地块水/肥成功文本，肥料改为每株 1 次、不再加 care/品质、最终收获售价或变异核心价值 +30（care 仍 80），核心改为落在怪物/Boss 死亡位置 xz 的地面 +0.35（霸主核心仍 value=-1，不 +30）**。

## 画面

![M6 gameplay preview](docs/images/m6_gameplay.gif)

| | |
|---|---|
| ![主菜单](docs/images/m5_d029_main_menu.png) | ![阿豆阶段对话](docs/images/m5_d031_dialogue_g0.png) |
| ![浇灌、施肥与成熟南瓜](docs/images/m5_d033_fertilize_pumpkin_112.png) | ![自动售货机](docs/images/m5_d033_shop_texts.png) |
| ![霸主南瓜震地预警](docs/images/m5_d030_quake_warning.png) | ![游戏内制作名单（20 条）](docs/images/m5_d032_credits_ladybug.png) |

## 下载与运行

- 从 [v1.0.1-demo Release](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.1-demo) 下载 `SowMelons-win64-v1.0.1-demo.zip`，解压后双击 `SowMelons.exe`；历史版本 [v1.0.0-demo](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.0-demo) 保留。
- 运行环境：Windows 10/11 64 位、支持 Direct3D 12 的显卡驱动（Godot Forward+ 渲染器）。
- 发布包随附 `PLAY.txt`、`README.md`、`Assets/Licenses/CREDITS.md`、`LICENSE`、`GODOT_LICENSE.txt` 与 `RELEASE_NOTES_v1.0.1-demo.md`。
- 操作：WASD 移动 · 鼠标视角 · Shift 冲刺 · Space 跳跃 · E 交互/拾取/收获 · 鼠标左键使用选中物品 · 1–5 选择物品栏 · Q 丢弃 · F 在阿豆旁交付 · ESC 暂停/关闭面板 · R 重开整局（失败/通关后）· F3 调试信息。
- 本版范围（v1.0.1-demo 发布包）：单关垂直切片；使用 4 个占位 SFX（无音乐）；无 NPC 动画；不提示购买喷壶；无局内存档；源码许可为 All rights reserved（见 [LICENSE](LICENSE)）；相对 `v1.0.0-demo` 仅新增 `LICENSE` 并修复已施肥胡萝卜提示价（75 金）。

## 当前状态

| 里程碑 | 内容 | 状态 |
|---|---|---|
| M0 基建 | 固定 Godot 4.8 引擎、`dev.ps1` / `build_exe.ps1`、git 基线 | ✅ 完成（commit `ba2b198`，`check` PASS，0 project errors） |
| M1 玩法移植 | 旧仓 v0.5.0 逻辑 / 灰盒几何 / 资源 / 10 个测试移植 | ✅ 完成（commit `4790c96`：10/10 测试 PASS / 178 断言 / 0 FAIL，`check` PASS；历史） |
| M2 美术管线 Spike | 四件套资产管线 + 逻辑/视觉/碰撞三层拆分（D-008） | ✅ 完成（四件套 4/4 + 音效接入；风格已冻结路线 B；试玩修复） |
| M3 资产量产 | 武器 / 作物 / 怪物 / BOSS / 已接入 Prop + 玩法改版 | ✅ 已收口（D-034）：武器链（草叉→手枪→步枪）、BOSS、普通南瓜、医疗包/肥料、**D-026 蘑菇/基础核心/强化核心/霸主核心四件新素材**已接入；D-015 改版、D-017 武器调参、D-018 蘑菇、D-019 南瓜/套种/强化核心、D-020 朝向修正、D-021 阿豆、D-023 气泡阶段对话 / 自动售货机解锁 / 通关延后结算、D-024 HUD 优化（旧口径已被 D-025 取代）、D-025 5 格实体物品栏重构（2026-12-15）、**D-026 霸主核心通关流程与全物品手持（2026-12-15）**、**D-027 自动售货机 Vending Machine 外观接入（2026-12-15）**已完成；**环境套件与 HDRI 永久取消（D-028）** |
| M4 Art Pass | 布局定稿（用户亲手设计，D-009 / D-028）；光照 / 雾 / 后处理（跳过） | ✅ **按缩减范围关闭（D-029）**：D-028 布局定稿保留；**光照/雾/后处理跳过（不做）**；**环境套件/HDRI 永久取消，不导入新美术素材**；只用现有灰盒物块与已接入 Prop |
| M5 体验打磨 | 游戏外壳（D-029）+ Boss 招式中度重做（D-030）+ 商店文本与阿豆台词（D-031）+ 成长硬暂停与 Ladybug（D-032）+ 商店/水肥文本与肥料一次性 +30（D-033） | ✅ 按 D-034 缩减范围完成：4 个占位 SFX（无音乐）定稿；不补喷壶购买提示；跳过 NPC 动画；其它 M5 打磨不纳入本版 |
| M6 作品集包装 | 构建 zip、README、GIF / 截图、Release | ✅ v1.0.0-demo（D-034）与 v1.0.1-demo（D-036）：本机打包、GitHub Release、README/GIF/展示截图；D-036 为源码许可与提示价修复的补丁发布 |

**当前验收基线（D-036 后）**：`check` PASS（0 project errors，1 条证书噪声）；**15/15 测试 PASS、断言总数 10011、0 FAIL**（分项：m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993；D-032 的 9881、D-031 的 9537、D-030 的 9499 及更早断言总数仅历史）；**D-033 真实窗口探针** `Tests/_tmp/d033_probe`（不入 git；真实窗口 + 真实 Level01/HUD/Plot01–04/BossPlot/ShopPanel/GuideNPC/SpeechBubble/CreditsPanel + 真实选中种子/喷壶/肥料、真实左键种植/浇水/施肥、真实 E/F、真实鼠标点商店按钮）：**1280×720：156 checks / 0 failed；1920×1080：156 checks / 0 failed**；覆盖 S01/S06 新描述可见且不截断、9 项布局/锁定/购买/步枪规则、`浇水成功！`/`水量已够（1/1）`、`施肥成功！`/`肥 1/1`/`施肥已达上限（1/1）` 不消耗、成熟南瓜 `品质 80，价值 112 金`、直接收获 45/75/82/112、普通怪死亡位置核心 166、混种体核心 438、Boss 仪式文案不变、二阶段召唤精英无掉落、Boss 空中死亡霸主核心落在死亡 xz 地面 0.35 且 value/ammo=-1、真实 E 拾取、阿豆组 1 第 3 句新文本、HUD 肥料提示、Credits 20 条、HUD 布局/节点数不变；日志仅证书白名单噪声、0 SCRIPT ERROR。**回归探针（更新后重跑）**：D-031 `d031_text_probe` 各 134 checks / 0 failed；D-032 `d032_growth_probe` 各 118 checks / 0 failed；D-030 `d030_boss_probe` 各 242 checks / 0 failed；D-029 89 / D-028 146 / D-027 29 / D-026 121 为历史基线。**D-033 验收截图 5 张 `m5_d033_*`**（`m5_d033_shop_texts.png`、`m5_d033_water_success.png`、`m5_d033_fertilize_pumpkin_112.png`、`m5_d033_core_death_drop.png`、`m5_d033_boss_core_death.png`，已落盘 `docs/images/`）；**D-032 的 5 张 `m5_d032_*`、D-031 的 7 张 `m5_d031_*`、D-030 的 5 张 `m5_d030_*`、D-029 的 5 张 `m5_d029_*` 与更早截图保留为历史、不重拍**；用户已确认 D-033 实机通过（D-034）。

**D-034 M6 打包与发布**：`check` PASS；15/15 测试 PASS、10005 断言；`tools/build_exe.ps1` 完成 headless 导入/导出、窗口冒烟实拍与 zip 打包；`dist/SowMelons-win64-v1.0.0-demo.zip` 已上传 GitHub Release 并完成隔离目录解压、独立 APPDATA、1280×720/1920×1080 启动验证。发布包内容、校验与截图见上方「下载与运行」；不改 D-033 玩法/数值/范围；源码许可仍待定。

**D-036 v1.0.1-demo 补丁发布**：用户授权后将 D-035 的源码许可与提示价修复作为新版本发布；`tools/build_exe.ps1` 默认版本改为 `1.0.1-demo` 并把根 `LICENSE` 纳入 zip；新增 [RELEASE_NOTES_v1.0.1-demo.md](docs/RELEASE_NOTES_v1.0.1-demo.md)；README 与项目文档同步更新。`v1.0.0-demo` 标签、Release 资产与历史记录保持不变；构建、zip 清单、SHA256 与隔离启动验证见 [docs/DECISIONS.md](docs/DECISIONS.md) D-036 与 [docs/HANDOFF.md](docs/HANDOFF.md)。

## D-025 5 格实体物品栏重构（2026-12-15，用户拍板）

- **无背包，5 格物品栏 = 玩家全部家当**：所有物品都是实体、每格 1 件、不堆叠；初始 **0 金、5 格全空、无草叉/喷壶**；`selected=0`；`Tab` 已删除、**无任何效果**；旧物品栏/交付面板（旧 InventoryPanel 等）全部删除（D-025）。
- **15 个 item_id**：`pitchfork` 草叉、`watering_can` 喷壶、`pistol` 手枪、`rifle` 步枪、`carrot_seed` 胡萝卜种子、`pumpkin_seed` 南瓜种子、`boss_seed` 霸主种子、`carrot` 胡萝卜、`pumpkin` 南瓜、`mushroom` 蘑菇、`base_core` 基础核心、`elite_core` 强化核心、`fertilizer` 肥料、`medkit` 医疗包、**`boss_core` 霸主核心（D-026 第 15 项）**。槽位字典 `{item_id,name,value,ammo}`（价值物品保存实际 value；武器保存当前弹药；其余 -1；boss_core 无价值/无弹药，value=-1/ammo=-1）。
- **键位（D-025；ESC 语义由 D-029 接管）**：`WASD` 移动、`Shift` 冲刺、`Space` 跳跃、`E` 交互/拾取、`左键` 使用当前选中物品、`1-5` 选格（空槽也可选）、`Q` 丢弃当前选中、`F` 在阿豆旁直接交付当前选中可交付物、`ESC` 暂停/关面板（D-029：Level01 内打开 PauseMenu；自动售货机/结算面板打开时由它们自己处理）、`R` 重开、`F3` Debug；`Tab` 无功能。详见下方「操作键位」。
- **自动售货机 9 项（顺序固定；可重复购买、不检查已拥有）**：草叉 20 / 喷壶 20 / 胡萝卜种子 20 / 南瓜种子 30（基础核心解锁）/ 霸主种子 250（强化核心解锁）/ 手枪 150 / 步枪 300 / 肥料 10 / 医疗包 30。步枪需栏内 1 个基础核心并消耗价值最低者（原 5 格满也可买、消耗腾位）；非步枪满 5 格拒绝且不扣钱；买到的物品直接进第一个空槽并自动选中；锁定商品灰显/禁用 + 条件提示原文。**D-031：9 项描述与步枪价格展示文本 `300金且物品栏内至少有一个基础核心` 更新，名称/实际价格/解锁/购买规则不变（见「D-031」节）；D-033 仅把草叉/手枪描述改为 `可以用来对付害虫，也可以用来对付作物` / `七步之内，枪又准又快`，其余 7 项描述、名称/价格/解锁/顺序/购买规则/步枪价格展示不变**。
- **左键（选中物品）**：草叉近战 10 伤害/2.2m/0.6s；喷壶 → 2.0m 内最近地块浇水（不消耗）；手枪点按 / 步枪长按（弹药存槽位、新购满弹 6/30、换弹 1.2s/1.6s）；胡萝卜种子/南瓜种子 → 2.5m 内最近普通地块种植或套种（成功消耗选中种子）；霸主种子 → 2.5m 内最近霸主地种下；强化核心 → 2.5m 内最近霸主地投喂（只消耗选中那枚）；**D-033：肥料 → 2.0m 内最近作物施肥（每株最多 1 次，不再加品质/ care，最终收获售价或变异核心价值 +30；成功消耗选中 1 个）**；医疗包 → 回复 50 HP（满血拒绝不消耗）；基础核心/蘑菇/胡萝卜/南瓜只提示用途不消耗；**霸主核心只 toast `霸主核心：带回阿豆（F）结算`（不消耗）**；空槽无动作无提示。
- **E（交互/拾取）**：阿豆对话、自动售货机、成熟收获、地面拾取（蘑菇/核心/ItemPickup）；**E 不再种植/套种/投喂**；普通地块 E 只在成熟/预警胡萝卜、成熟南瓜时收获，其余只提示；霸主地 E 永远只提示、不推进。
- **作物物品化**：E 收获成功 → 物品入栏（胡萝卜 45；南瓜 = 60×品质倍率 65–90），**不再直接加金币**；D-033：若该株已施肥 1 次，最终收获价值在原有计算值上再加 30（胡萝卜 75；南瓜 care80 → 82 + 30 = **112**，care 仍 80）；满 5 格拒绝且作物保持；混种不可收获；胡萝卜/南瓜/蘑菇/核心可交付阿豆，按物品 value 换金币。
- **Q 丢弃**：丢弃当前选中物品到面前可达地面（`ItemPickup`，保留 value/ammo），可 E 拾回；丢枪终止换弹并保留当时弹药，重拾保留；空槽无动作无提示；满格拾取失败、实体保留。
- **F 直接交付**：只在阿豆 ≤2.8m 内生效；金币可交付物（基础核心/强化核心/蘑菇/胡萝卜/南瓜）按 D-025 直接交付换金币，不暂停、不改鼠标、不开面板；不在范围无动作无提示；空槽/不可交付只 toast 原文（可交付列表已含“霸主核心”）；**D-026：选中 boss_core 时按下 F 先确认 ResultPanel 存在（缺失只 toast `结算面板未加载（场景缺少 ResultPanel）`、不消耗），再移除选中的霸主核心（不折金币、不加金币、不发金币 toast）、标组 4 已读、收起气泡并立即 `ResultPanel.open()` 直接通关**；旧 `GuideNPC.deliver()` 兼容入口已删除（D-025）。
- **组 0→1 自动显示改信号**：`RunState.mushroom_delivered()` 在成功交付蘑菇时 emit；`GuideNPC` 监听；范围内且未被暂停/面板阻挡 → 组 1 第 1 句自动显示；远离/被挡只亮「!」；已在组 1 再次卖蘑菇不重复；只卖核心/作物不触发。
- **HUD 5 格（`Scenes/UI/HUD.tscn` + `Scripts/ui/HUD.gd`；逻辑画布 1152×648，1280×720/1920×1080 等比缩放）**：底部居中 `Root/ItemBar`（x=326..826、y=520..612；5 个 92×92 槽、间隔 10、底 -36），每槽 `Number`（1–5 常驻）、`SeedBadge`（「种」，仅 3 种子非空槽）、`Icon`（`ItemIcon3D`，空槽释放 / 同槽换物复用 / 最多 5 个组件与 5 个 SubViewport / 一次性 `UPDATE_ONCE`）；选中（含空槽）橙金 `Color(1, 0.88, 0.4)` 边框 2 + 略亮底；**左下 `Root/ItemInfo`**（16..316 × 510..604；空槽 `当前物品：空`，非空 = `当前物品：<名>` + 换行 + `RunState.get_item_use_hint(item_id, value)`）；**操作行 `Root/Controls`**（16..1136 × 618..640，13px 单行、实测宽 576<1120）：逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`；保留 `HPBar/HPText`（16..248 × 12..42）、`TimerLabel`（y=48）、`Debug`（y=78，F3）、`Prompt`（476..506）、`AmmoInfo`（892..1136 × 508..538）、`GoldLabel`（892..1136 × 544..574）、`BossBar`（256..896 × 10..34）、`CropInfo`（592..1136 × 12..40）、`Crosshair`、`Toast`、`HitFlash` 原位/原样；HUD layer 10、`SpeechBubble` layer 9、`BOTTOM_RESERVED=184`；全部 HUD `Control` `mouse_filter=IGNORE`。HUD 只订阅 `RunState.inventory_changed` + `health_changed`，暂停中购买也**立即刷新**槽位/图标/选中/ItemInfo/金币；只读测试接口 `get_item_slot_state(slot)`（13 键；`seed_badge_text` 固定「种」，可见看 `seed_badge_visible`）、`get_item_info_text()`、`get_controls_text()`；旧 HUD 节点/旧只读 API 已删除（D-025）。
- **`ItemIcon3D` 15 配置**：既有 4 武器与 carrot/pumpkin 原配置不变；`carrot_seed`/`pumpkin_seed`/`boss_seed`、`fertilizer`、`medkit` 原配置保留；D-026 起 **15 个 item_id 全部为模型路径**（无空路径）：`mushroom`→`Items/Mushroom/Mushrooms.glb`（yaw 18、fill 0.88）、`base_core`→`Items/BaseCore/Gem.glb`（fill 0.84）、`elite_core`→`Items/EliteCore/GemGreen.glb`（fill 0.86）、`boss_core`→`Items/BossCore/Jewel.glb`（fill 0.86、symbol 霸核）；fallback 符号 菇/核/强/霸核仍保留给模型缺失/缺失 override/未知 item（未知仍 `?`）；种子 fill 明显小于收获物 0.88。
- **`ItemPickup` 新实体**：Q 丢弃生成的地面物品（根 Node3D、`extends Interactable`、`item_pickups`/`interactables` 组、`interaction_range=2.0`、无碰撞、不吸附/不消失；**D-026 起 15 种全部 GLB 3D 视觉**，蘑菇用 Mushrooms、核心用 Gem/GemGreen、霸主核心用 Jewel，模型缺失/未知安全符号球回退；E 拾取保留 value/ammo、满格保留）；`CorePickup` 改 Interactable、E 拾取、删除自动吸附/自动入包（D-026 起以 Gem/GemGreen 为正常外观，旧青/橙金球仅 fallback）；`Mushroom` E 拾取（D-026 起 Mushrooms.glb 为正常外观，旧程序化 Stem/Cap 仅 fallback）；`ViewModel` 按选中 item_id 切换（D-026 起 15 个 item_id 全部有配置）；`InteractionComponent` 只负责 E 最近对象（旧次级交互入口已删）；`Level01.tscn` 仅移除旧物品栏实例与 ext_resource。
- **新素材**：D-025 的 `FirstAidKit.glb`（医疗包，Quaternius，CC0）与 `FertilizerBag.glb`（肥料，Quaternius，CC0）；**D-026 新增** `Mushrooms.glb`（Danni Bittman，CC-BY 3.0）、`Gem.glb`（Poly by Google，CC-BY 3.0）、`GemGreen.glb`（Quaternius，CC0）、`Jewel.glb`（Zsky，CC-BY 3.0）；全部登记 [CREDITS.md](Assets/Licenses/CREDITS.md) 并加入必须展示的署名。
- **DevTools / 截图**：新增 `--grant-items=<item_id[=value],...>`（`-GrantItems`）、`--select-slot=<1..5>`（`-SelectSlot`）、`--drop-item`（`-DropItem`）、`--deliver-item`（`-DeliverItem`）；`--grant-tools`/`--give-seeds`/`--grant-seeds`/`--seed`/`--tool`/`--cores`/`--elite-cores`/`--boss-seed`/`--ritual` 全部走 5 格物品栏新流程；旧 `--fertilize`/`-Fertilize` 删除（D-025）；`--use-tool` = 使用选中物品；全部仅带 `--shot` 生效。详见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md) §10。
- **D-025 当时测试与验收（历史标注）**：15 个测试文件不增删，全部按 D-025 重写/适配；当时 15/15 PASS、断言 7991、0 FAIL；真实窗口探针 114 checks / 0 failed；D-025 截图 9 张（已落盘 `docs/images/`）：`m3_d025_hud_initial.png`、`m3_d025_hud_items.png`、`m3_d025_hud_values.png`、`m3_d025_hud_1280.png`、`m3_d025_new_assets.png`、`m3_d025_shop.png`、`m3_d025_drop.png`、`m3_d025_deliver.png`、`m3_d025_harvest.png`；旧截图 `m3_d023_*`/`m3_d024_*`/`m3_d022_*`/`m3_d021_*` 保留为历史、不重拍。
- **D-025 收尾记录（历史）**：D-025 提交 `d31f442`（feat：5 格物品栏与统一拾取/丢弃/使用/交付，含医疗包/肥料素材接入与 CREDITS/ASSET_LIST）、`8ba7c35`（test：重写物品栏与 HUD 测试并适配全量 15 测试）、docs 交接收尾（D-025 提交）；9 张 `m3_d025_*` 截图已落盘 `docs/images/`；旧截图与 D-023/D-024 历史记录保留在 `docs/DECISIONS.md` 与 `docs/images/` 历史说明中。
- **与旧决策的关系**：本决策只改库存模型 / 键位 / 交付入口 / HUD 展示 / 新素材 / 调试参数，不改 D-019 生长、品质、血量、伤害、评级等数值（除新增草叉/喷壶各 20 金）；D-022 的旧物品栏与勾选交付、D-024 的旧 HUD 布局、D-023 的旧交付入口与旧提示均已被 D-025 取代（旧条目原文不改，见 [docs/DECISIONS.md](docs/DECISIONS.md) **D-025** 与下方「历史决策沿革」）。

## D-026 新素材替换、全物品手持与霸主核心通关（2026-12-15，用户拍板）

- **四件新素材**：`Mushrooms.glb`（Danni Bittman，CC-BY 3.0）替换蘑菇旧占位建模；`Gem.glb`（Poly by Google，CC-BY 3.0）替换基础核心；`GemGreen.glb`（Quaternius，CC0）替换强化核心（视觉约 1.3×）；`Jewel.glb`（Zsky，CC-BY 3.0）作为第 15 个物品「霸主核心」模型。四件均按可见网格 AABB 归一，不直接使用原始尺寸；旧程序化蘑菇与青/橙金发光球只保留为模型缺失回退。`Vending Machine` 当时未接入（D-027 已接入并登记，见下）。
- **霸主核心（`boss_core`）与新通关流程**：击败霸主南瓜 → 停表、`boss_defeated=true`、不弹结算，**生成恰好 1 个** ItemPickup（`{item_id:"boss_core", name:"霸主核心", value:-1, ammo:-1}`）并 toast `霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付` → 靠近后 E 拾取（占 1 格；满 5 格失败、实体留地）→ 交付前在阿豆旁按 E 只显示/轮播组 4 最后一句（提示 `按 E 继续 ▸`，HUD `按 E 继续 · 按 F 交付选中物品`），**绝不打开结算** → 按 F 交付霸主核心（不折金币、不加金币、不发金币 toast、不触发 `mushroom_delivered`；不要求先看过最后一句，组 4 视为已读）→ 立即打开 `ResultPanel`（暂停、鼠标可见、`boss_result_shown=true`、「!」熄灭）→ ESC 后 E 恢复 `按 E 结算 ▸`，可重看最后一句再按 E 重开结算。
- **物品规则**：`boss_core` 是通关任务物品，不在自动售货机、无金币价值、不在金币可交付集；ItemInfo 第二行 `带回阿豆（F）结算`；左键提示 `霸主核心：带回阿豆（F）结算`；F 不可交付列表更新为 `%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）`；ResultPanel 缺失时 F 只 toast `结算面板未加载（场景缺少 ResultPanel）`、不消耗核心。
- **全物品第一人称手持**：`ViewModel` 的 `TOOL_MODELS` 扩到全部 15 个 item_id；4 工具/武器原配置不变（保留手枪 yaw=+90 守卫）；新增 11 个非工具物品映射与缩放/朝向/位置（医疗包 `FirstAidKit.glb`、肥料 `FertilizerBag.glb`、蔬菜/种子/核心/霸主核心等），动态 AABB 归一，`recoil=false`；选中任意 item_id 显示对应模型，空槽/未知/资源缺失隐藏，同时只显示 1 个模型，纯视觉只读 `RunState`。
- **HUD / 掉落物**：`ItemIcon3D.ITEM_CONFIGS` 扩到 15 项且全部为模型路径（四个新模型 `Mushrooms/Gem/GemGreen/Jewel`；fallback 符号 菇/核/强/霸核 仅模型缺失时显示）；5 个 SubViewport 全部 `UPDATE_ONCE`；`ItemPickup.VISUAL_CONFIGS` 15 项全部 GLB（蘑菇/基础核心/强化核心/霸主核心用新模型）；HUD 布局/操作行/ItemInfo 位置不变；新击败 toast 在 20px 单行下实测宽度 ≤ Toast 标签宽，不截断不溢出。
- **DevTools**：`--grant-items` 支持全部 15 项（`boss_core` 无 value 默认、保存 value=-1）；`--guide-group=4` 只置标记、不生成核心、不自动结算；`--deliver-item` 选中 `boss_core` 且位于阿豆旁时走新的 F 交付结算；`--result` 仍为调试直开；全部仅带 `--shot` 生效。
- **D-026 当时测试与验收（历史标注）**：`check` PASS（0 project errors、1 条证书噪声）；当时 **15/15 测试 PASS、断言总数 8654、0 FAIL**（D-027 后 arch_layers 为 496、总数为 8692，见上）；真实窗口探针 `Tests/_tmp/d026_window_probe`：**1280×720 121 checks / 0 failed、1920×1080 121 checks / 0 failed**，draw calls 121–123、primitives 5130、探针 avg_fps 300.0 / Engine fps 95–139、活动粒子 0、5 个图标 5 个 SubViewport 全部 `UPDATE_ONCE`；D-026 验收截图 7 张已落盘 `docs/images/`：`m3_d026_mushrooms.png`、`m3_d026_cores.png`、`m3_d026_hold_medkit.png`、`m3_d026_hold_fertilizer.png`、`m3_d026_boss_core_drop.png`、`m3_d026_boss_final_line.png`、`m3_d026_boss_settle.png`。
- **收尾记录**：D-026 提交 `3c81cf4`（feat）、`292b094`（test）、docs 交接收尾（本文件所在提交）；D-025 基线本地未推送（远端认证失败；用户指示先跳过、自行处理推送）；D-025 提交 `d31f442`/`8ba7c35` 与 9 张 `m3_d025_*` 截图保留为历史。

## D-027 自动售货机外观接入 Vending Machine（2026-12-15，用户请求；历史标注：位置与朝向已由 D-028 取代）

- **请求与范围（D-027 历史）**：用户要求把已下载的 Vending Machine 美术资源加载到自动售货机；本轮只改世界外观 `ShopTerminal.tscn` / `ShopTerminal.gd`，不动 `ShopPanel` UI、9 项商品/顺序/价格/解锁/步枪核心规则、交互距离/提示文案、`Body/Shape` 碰撞与 Level01 布局，也不改 D-026 的霸主核心/全物品规则。
- **素材与许可**：`Vending Machine by J-Toastie - ZhziWexNWk.glb`（CC-BY 3.0）复制到 `Assets/Models/Props/VendingMachine/VendingMachine.glb`（本地，不入 git；原包留 `_inbox`）；已登记 CREDITS 并加入必须展示署名 `Vending Machine by J-Toastie [CC-BY] ... via Poly Pizza (https://poly.pizza/m/ZhziWexNWk)`；旧 D-025/D-026 的「未接入」状态由 D-027 取代（旧条目原文不改）。
- **实现（D-027 历史）**：`ShopTerminal.tscn` 移除旧黄色 Mesh/BoxMesh，新增空 `Visual` 容器；`Body`/`Shape`（`0.8×2.0×0.4`、中心 y=1）保持原位。`ShopTerminal.gd` 运行时安全加载 GLB（exists/load/instantiate），收集全部可见网格 AABB（含 GLB 节点变换）后以 `Visual/Model` 枢轴把高度归一到 **2.0m**、底部贴 y=0、水平居中；D-027 当时正面（局部 +Z）绕 Y 旋转 **-63.4°** 朝向玩家出生点（D-028 已改为 180°）。模型缺失/失败时构建旧黄色长方体回退（`FallbackBox`，无碰撞、不报错），正常环境只显示新模型；提供只读接口 `get_visual_mode()` / `get_model_path()` / `is_visual_fallback()`。
- **素材探针数据（D-027 历史）**：2 个网格节点、5 surfaces、2383 tris、4 材质（VendingMachine_Albedo / Metal / Numbers / Black）、1 贴图、0 动画；原始 GLB 世界 AABB 约 2.17×3.21×1.09m；归一后未旋转 footprint 约 1.35×0.68m，D-027 朝向旋转后的世界包围盒约 1.21×2.0×1.51m。
- **D-027 当时测试与验收（历史标注；D-028 后总断言为 8699）**：测试仍 15 个文件；`arch_layers_test` 新增 ShopTerminal 契约（+38 → **496** 断言），当时全量 **15/15 PASS、总数 8692、0 FAIL**；`check` PASS（0 project errors、1 条证书噪声，仅证书白名单）。真实窗口探针 `Tests/_tmp/d027_shop_probe`：**1280×720：29 checks / 0 failed；1920×1080：29 checks / 0 failed**（真实模型/碰撞/提示、真实 E 打开 9 项面板、ESC 关闭、缺失模型回退与重建；日志 0 SCRIPT ERROR）。验收截图 2 张：`m3_d027_shop_terminal.png`（1920×1080）、`m3_d027_shop_terminal_1280.png`（1280×720），命令见 TECH_SPEC §10。
- **未变项**：自动售货机 9 项（草叉 20 / 喷壶 20 / 胡萝卜种子 20 / 南瓜种子 30 / 霸主种子 250 / 手枪 150 / 步枪 300 / 肥料 10 / 医疗包 30）、解锁、自动售货机面板 UI、金币、键位与 D-018/D-019/D-023/D-025/D-026 全部现行规则。
- **收尾记录**：D-027 提交 `e00f16e`（feat）、`b34868e`（test）、`7bd12f8`（docs）；D-025/D-026 提交均在本地未推送（用户稍后处理 GitHub）。

## D-028 Level01 最终布局与永久取消环境套件（2026-12-15，用户亲手设计）

- **最终布局**：删除 `Geometry/CoverA–CoverF`，只保留 `CoverG (-3,0.3,11)`；`BossPlot` 移到 `(4.8138185,0,0)`；`ShopTerminal` 移到 `(-5.269635,0,10.200746)`。最终基线：`Player (0,1.05,13)`（初始 yaw 0，朝 -Z）、`Plot01 (-10,0,-3)`、`Plot02 (-6,0,-3)`、`Plot03 (-10,0,1)`、`Plot04 (-6,0,1)`、`BossPlot (4.8138185,0,0)`、`CrashedShip (-5.8,0,13)`、`GuideNPC (-1.8,0,11.9)`；四墙、`PlatformA/B`、`StepA/B` 不变。其余节点不动。
- **售货机朝向（D-028）**：`ShopTerminal.gd` 的 `MODEL_YAW_DEGREES := 180.0`；模型背靠飞船「瓜豆号」，正面朝世界 **-Z**（与玩家初始朝向一致），不自动面向玩家/出生点；`TARGET_HEIGHT=2.0`、AABB 归一/贴地/居中、`Body/Shape`、提示、9 项面板与交互逻辑不变（D-027 的 -63.4° 与旧位置仅作历史）。
- **plot_id**：按用户要求补回 `Level01/Props/BossPlot` 的 `plot_id = "boss"`；`BossPlot.gd` 未新增该属性（不动其它脚本），测试验证 Level01.tscn 节点块包含该覆盖值。
- **环境套件永久取消**：以后都不加环境套件，同时取消 HDRI、不导入新美术素材（永久，不是暂缓）；只用现有灰盒物块和已接入 Prop。`Scenes/World/LevelArtRoot.tscn` 保留为未使用历史文件，不实例化；`ASSET_LIST` / `ENVIRONMENT_SLOTS` / `VS_PLAN` 的环境套件 P0 与 HDRI M4 计划作废；CREDITS 不变（无新素材）。
- **未变项**：D-019/D-025/D-026/D-027 全部玩法、数值、15 item_id、霸主核心流程、商店 9 项、HUD、碰撞语义、交互距离、键位、提示与素材；不新增关卡/存档/联机/武器/作物/数值；15 个测试文件不增删。
- **D-028 当时测试与验收（历史标注；D-029 后总数 8993）**：15/15 PASS、**8699** 断言、0 FAIL（m5_tutorial 1780、arch_layers 497，其余同 D-027）；`check` PASS（0 project errors、1 条证书噪声）。D-028 真实窗口探针 `Tests/_tmp/d028_layout_probe`：**1280×720：146 checks / 0 failed；1920×1080：146 checks / 0 failed**（九处坐标/CoverA–F 缺失/CoverG/BossPlot plot_id 源断言、售货机 180°/AABB/碰撞、新位置真实 E 开 9 项面板/ESC、开局蘑菇 3 朵不卡障碍、阿豆组 0、Boss 全程、旧功能、性能；perf avg_fps 300.0 / Engine fps 102–136 / draw calls 113–115 / primitives 5034 / 活动粒子 0；5 图标 5 SubViewport 全 `UPDATE_ONCE`；日志仅证书噪声、0 SCRIPT ERROR）。D-028 验收截图 4 张 `m4_d028_*`（见上/ TECH_SPEC §10）保留历史。
- **收尾记录**：D-027 提交 `e00f16e`（feat）、`b34868e`（test）、`7bd12f8`（docs）；D-028 提交 `7025af0`（feat）、`bec0ca4`（test）、docs 交接收尾（本文件所在提交）；`project.godot` 编辑器重排已还原、不提交；`Level01.tscn` 保留编辑器 uid/unique_id；D-025/D-026/D-027/D-028 提交均未推送（用户自行处理 GitHub）。下一步决策编号 **D-029**。

## D-029 游戏外壳：MainMenu / PauseMenu / 设置 / 操作说明 / 制作名单 + 音频总线（2026-12-15，用户拍板）

- **用户拍板与范围**：**M4 按缩减范围关闭**（D-028 布局定稿；光照/雾/后处理跳过，不做；环境套件/HDRI 永久取消，以后也不加）；M5 第一个任务 = 游戏外壳；MainMenu 为项目主场景；保留 `--shot`/开发直进 Level01 的旁路；本轮只搭音频系统（Master/Music/SFX 三条总线 + 音量设置 + Sfx 走 SFX），**不下载/不接入正式音效或音乐**；设置只做三路音量、全屏、操作说明；制作名单必须显示 CREDITS.md 的全部 18 条必须展示署名（D-029 当时；D-030 起 19 条，D-032 起 20 条）；不改 D-019/D-025/D-026/D-027/D-028 的玩法、数值、15 个 item_id、商店 9 项、HUD 布局/文案、键位、交互距离、Level01 布局；不新增关卡/存档/联机/武器/作物/数值；测试文件仍 15 个。
- **启动流程**：`project.godot` 的 `run/main_scene` 改为 `res://Scenes/UI/MainMenu.tscn`；正常启动显示 MainMenu（鼠标可见），开始游戏 → `RunState.reset_run()` → `get_tree().paused=false` → `change_scene_to_file("res://Scenes/World/Level01.tscn")`（由 Player 捕获鼠标）。MainMenu 根为 CanvasLayer layer 40、`main_menu` 组；PauseMenu 根为 CanvasLayer layer 40、`pause_menu` 组、`PROCESS_MODE_ALWAYS`、初始隐藏，并作为 `Level01.tscn` 根下 `PauseMenu` 实例（Level01 仅追加这一个根层实例，其余节点坐标/几何不动）。
- **`--shot` 旁路（DevTools）**：`is_shot_mode()`、`should_skip_menu()` 只读方法；仅当 `MainMenu._ready` 检测 `get_tree().current_scene == self` 且 `should_skip_menu()` 为真时自动旁路到 Level01（不显示菜单；换场景延后到场景树安全时机，避免 remove_child busy）。等待期间 DevTools 不累加 `_frame_count`、不应用开发覆盖、不打印覆盖 ERROR；Level01 成为当前场景并 ready 后才应用覆盖并开始计数。`--keep-menu` 保留主菜单且不应用开发覆盖；`--open-menu=pause|settings|controls|credits` 在 Level01 第 8 帧打开 PauseMenu（若未打开）及对应子面板。既有 `--shot` 帧触发语义与探针场景行为保持；`_apply_dev_overrides()` 仍可直接调用。
- **游戏外壳（新增文件）**：`Scenes/UI/MainMenu.tscn` + `Scripts/ui/MainMenu.gd`、`Scenes/UI/PauseMenu.tscn` + `Scripts/ui/PauseMenu.gd`、`Scenes/UI/{SettingsPanel,ControlsPanel,CreditsPanel}.tscn` + 对应脚本，`Scripts/autoload/GameSettings.gd`，工程根 `default_bus_layout.tres`；新增脚本的 `.gd.uid` 一并入库；无二进制/新素材/新字体。
  - **MainMenu**：标题逐字 `Sow Melons, Reap Beans!`；按钮 `开始游戏`/`设置`/`操作说明`/`制作名单`/`退出游戏`；三个共享子面板实例默认隐藏、位于 Root 末尾；打开子面板不暂停、不改鼠标；ESC 仅在子面板可见时关闭并标记已处理。
  - **PauseMenu**：标题 `已暂停`、提示 `按 ESC 继续`；按钮 `继续游戏`/`设置`/`操作说明`/`制作名单`/`返回主菜单`/`退出游戏`；`open()` 在已可见或树已暂停（或被可见 ShopPanel/ResultPanel 阻挡）时拒绝；`close()` 关闭子面板、隐藏、取消暂停并恢复鼠标捕获；子面板在暂停中仍可交互（process_mode 继承 ALWAYS）；返回主菜单会重置单局并切回 MainMenu（树不暂停、鼠标可见）。
  - **ESC 优先级**：PauseMenu 可见时，先关子面板（若开），否则关 PauseMenu，两种情况都标记输入已处理；PauseMenu 不可见时，若树已暂停 → 不处理（自动售货机面板/结算面板/失败面板自行处理），若存在可见的 `shop_panel`/`result_panel` → 不处理，否则打开 PauseMenu 并标记输入已处理。ESC 不再由 PlayerController 的临时鼠标切换分支处理（该分支已删除）；失败面板仍不可 ESC 关闭；自动售货机面板/通关面板的 ESC 行为不变。
  - **SettingsPanel**：滑条 0..100 step 1（默认 100）：标签逐字 `主音量：%d%%` / `音乐音量：%d%%` / `音效音量：%d%%`；`全屏`（CheckButton）、`恢复默认`、`返回`。只调用 GameSettings（不绕过它直接改 AudioServer），不暂停/恢复游戏、不改鼠标；打开时刷新。
  - **ControlsPanel**：标题 `操作说明`；`ControlsText` 含 12 行操作说明（`移动：WASD`、`视角：鼠标`、`冲刺：Shift`、`跳跃：Space`、`交互 / 拾取 / 收获：E`、`使用选中物品：鼠标左键`、`选择物品栏：1-5`、`丢弃选中物品：Q`、`交付选中物品：F（靠近阿豆）`、`暂停 / 关闭面板：ESC`、`重开整局（失败 / 通关后）：R`、`调试信息：F3`）；HUD 底部操作行保持 D-025 原文不变。
  - **CreditsPanel**：标题 `制作名单`；`CreditsText` 逐字显示 CREDITS.md 的全部 18 条必须展示署名（D-029 当时；D-032 起当前 20 条，第 19 Antler、第 20 Ladybug；含 CC-BY 链接/URL/许可说明；第 13 条 Particle/Voiceover 保持原排版），可滚动；不打开浏览器、不发网络请求。
- **音频与设置系统**：`default_bus_layout.tres` 为 Master(0)/Music(1)/SFX(2)，Music/SFX 发送到 Master，无效果器；`Sfx.gd` 的 6 个 AudioStreamPlayer 全部 `bus="SFX"`（4 个占位音效/音量/池不变；Music 总线留空，不新增音乐播放器/音频文件）。`GameSettings` 自动加载：默认 Master/Music/SFX=1.0、fullscreen=false；`user://settings.cfg` 的 `audio/{master,music,sfx}`、`display/fullscreen`；API `get_volume_linear`/`set_volume_linear`/`get_fullscreen`/`set_fullscreen`/`reset_to_defaults`/`load_settings`/`save_settings`；缺失/非法值回默认并钳制 0..1；音量立即写入 AudioServer（0 用 0.0001 下限避免 -inf/NaN）；全屏在 headless 只记录、真实窗口才应用。设置文件是玩家配置，不是游戏存档。
- **DevTools / dev.ps1**：新增 `--keep-menu`（dev.ps1 `-KeepMenu`）与 `--open-menu=<pause|settings|controls|credits>`（`-OpenMenu`），均仅 `--shot` 生效；未知值/无 pause_menu 时 WARNING 跳过；0 project errors 与旧截图命令已验证；`dev.ps1` 保持 UTF-8 BOM。
- **未变项**：玩法/数值、15 个 item_id、自动售货机 9 项、霸主核心流程、HUD 布局与操作行逐字、键位（仅 ESC 语义由新外壳接管）、D-028 布局坐标/售货机 180°/plot_id、D-027 模型/回退、所有此前契约；测试文件仍 15 个；无新美术/音频素材、无新字体；环境套件/HDRI 仍永久取消、`LevelArtRoot.tscn` 不实例化。
- **测试与验收**：`check` PASS（0 project errors、1 条证书噪声）；**15/15 PASS、断言总数 8993、0 FAIL**（m5_run_flow 128→220、m5_tutorial 1780→1802、m5_hud 2476→2478、arch_layers 497→675，其余不变；分项见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md) §8）。真实窗口探针 `Tests/_tmp/d029_menu_probe`（不入 git，持久根驱动）：**1280×720 / 1920×1080 各 89 checks / 0 failed**；真实鼠标/键盘覆盖 MainMenu→开始游戏→Level01 可移动、ESC 开/关暂停与继续按钮、三路音量真实滑条 + AudioServer/GameSettings 一致性、全屏开/关恢复、恢复默认、操作说明、18 条制作名单、子面板 ESC 优先级、ShopPanel/失败面板 ESC 优先级、R 重开、暂停→返回主菜单、5 图标/5 SubViewport `UPDATE_ONCE`；日志仅证书噪声、0 SCRIPT ERROR；perf 1280×720 avg_fps 322.6 / Engine fps 107 / draw_calls 130 / primitives 23506；1920×1080 avg_fps 326.1 / Engine fps 115 / draw_calls 130 / primitives 24082；活动粒子 0。旧 D-028 探针 146 / D-027 29 / D-026 121 仍保留为历史/布局基线。
- **验收截图（5 张，1920×1080，新拍；旧图不重拍）**：`m5_d029_main_menu.png`（真实主菜单，`-KeepMenu`）、`m5_d029_pause_menu.png`（`-OpenMenu pause`）、`m5_d029_settings.png`（`-OpenMenu settings`）、`m5_d029_controls.png`（`-OpenMenu controls`）、`m5_d029_credits.png`（`-OpenMenu credits`，显示署名列表部分；全文由测试/探针校验）。命令与构图见 TECH_SPEC §10。
- **提交（本地，默认不推送）**：D-027 `e00f16e`/`b34868e`/`7bd12f8`；D-028 `7025af0`/`bec0ca4`/`f6cee95`（docs 为 D-028 收尾）；D-029：`27ca304`（feat(m5)：游戏外壳 + 音频总线/GameSettings）· `ede2930`（test(m5)）· docs 交接收尾（本文件所在提交）。`project.godot` 仅改主场景与 GameSettings autoload，InputEvent 序列化未重排。

## D-030 Boss 招式中度重做（2026-12-15，用户拍板；D-031 后测试/截图见下）

- **用户拍板与范围**：一阶段删除拍地（slam），改为 冲撞 ↔ 地刺（`ATTACKS_P1 = ["charge", "spikes"]`）；二阶段改成固定循环 地刺 → 孢子弹幕 → 震地（`ATTACKS_P2 = ["spikes", "spores", "quake"]`），每招后 1.8s 破绽；转阶段中断当前招式/破绽 → 1.0s SHIFT（可被普通伤害 ×1）→ 重置序列从地刺起手，仅一次召唤 2 只强化萝卜怪；保留 HP 3000、50% 转阶段、破绽 ×3、P1 3.0s / P2 1.8s、冲撞参数；不改 D-019 经济、D-025/D-026 物品与霸主核心结算、D-027 自动售货机、D-028 布局、D-029 外壳；测试文件仍 15 个。
- **地刺（一二阶段共用）**：3 点 = 玩家目标点 + `(1.3,0,0.6)` + `(-0.9,0,1.2)`；0.8s 预警（红圈 1.3m）、命中半径 1.2m、15 伤害、ACTIVE 0.1s；`_floor_height_at(x,z)` 射线解析脚下表面（可生成在高台/台阶/掩体上），按表面判定（同层高度差 ≤0.25m 才命中）；**跳跃不免疫、只需走出红圈**；`spikes_telegraph(points)` / `spikes_emerged(points)` 新信号驱动 BossVisual 画 3 个表面红圈并让 Antler 从地底冒出（每刺 3 个；冒出 0.12s、停留 0.35s、缩回 0.18s，总寿命 0.65s < 1s；模型缺失/失败只不生成 Antler，无 SCRIPT ERROR）；HUD 地刺字幕 `地刺来袭 —— 离开红圈，跳跃无效！`（0.8s，执行会话补充文案）。
- **震地（二阶段第三招）**：预警 3.0s；Boss 根节点（碰撞/视觉一起）0→1.0s 升到 4.0m、1.0→2.5s 滞空、2.5→3.0s 砸回，落地恢复原 y；跳起期间可被伤害（无额外无敌）；落地瞬间只判定玩家：`is_on_floor()` 且脚下表面 ≥1.45（两座高台 1.5m 顶面）安全，地面/台阶 0.5m/CoverG 0.6m/跳起 50 伤害（沿用 `take_damage` 与玩家 0.35s 无敌帧）；不伤害强化萝卜怪；BossVisual 红区：地面+StepA/B+CoverG 铺红、PlatformA/B 顶面不红并有绿色安全标记（按关卡 StaticBody3D 盒体分类，不新增素材）；HUD 屏幕中间字幕 `Root/BossWarning` 全程显示 3.0s，逐字 `霸主南瓜高高跃起 —— 登上高台躲避震地！`（`show_boss_warning(text, duration=3.0)` / `clear_boss_warning()`，delta 计时，`show_toast` 不覆盖，不暂停/不改鼠标/不拦截输入）。
- **强化萝卜怪 ×2**：`setup("carrot_monster_elite", 200, null)` ×2，挂 Boss 父节点（无地块/无掉落），数值沿用 D-019（HP 200 / 伤害 20 / 冷却 1.0s / 移速 2.6 / 1.5m）；Monster.gd 修复近战只看水平距离：垂直容差 `MELEE_VERTICAL_TOLERANCE := 1.0`（高台 +1.5m / 跳跃约 +1.2m 不被啃）。
- **孢子弹幕**：`SporeProjectile.SPEED` 5.0 → **7.5 m/s**（5 发 × 10 伤害、寿命 3.5s、命中半径 0.7、散布 `(index-2)*0.09` 不变）；0.8s 可见前摇：BossVisual 5 条贴地扇形红条（长 10m、宽 0.4m，`telegraph_cleared` 隐藏）。
- **Antler 素材（CC-BY 3.0，必须署名）**：`Assets/Models/Props/Antler/Antler.glb`（从 `_inbox` 复制，本地不入 git）；probe：424 tris、1 surface、1 材质 `lambert2SG`、0 贴图/0 动画、原始 AABB 22.29×40.71×21.08m，按 AABB 高度归一到 1.2m；仅地刺视觉（纯视觉、无碰撞）；署名原文 `Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/bZJwq9J1glX)`；CREDITS 登记表 + 必须展示署名 + README + ASSET_LIST + 游戏内 CreditsPanel（18 → **19 条**）。
- **DevTools**：`--boss-telegraph` 支持 `charge|spikes|spores|quake`（删除 `slam`，未知值 WARNING 跳过）；`--boss-phase2` 调 `debug_enter_phase_two()` 走新转阶段；第 16 帧触发不变。
- **测试与验收（D-030 当时；历史标注；D-031 后见 D-031 节与当前基线）**：`check` PASS；**15/15 PASS、断言总数 9499、0 FAIL**（m4_boss 49→315、m5_tutorial 1802→1829、m5_hud 2478→2521、arch_layers 675→845，其余不变）；真实窗口探针 `Tests/_tmp/d030_boss_probe` 1280×720 / 1920×1080 各 **239 checks / 0 failed**（含 perf、真实 E/F/ESC 流程回归、D-029 冒烟）；验收截图 5 张 `m5_d030_*`；D-028/D-029 探针与旧截图保留历史。
- **提交（本地，不推送）**：`2ba2d40`（feat(m5)）、`4b42750`（test(m5)）、docs 交接收尾（本文件所在提交）。未提交二进制 Antler/`_inbox`/临时探针/日志。

## D-031 自动售货机文本改版与阿豆台词更新（2026-12-15，用户拍板）

- **范围**：只改自动售货机 9 项商品描述、步枪价格展示文本与阿豆 `GROUP_LINES` 台词；商品名称、实际价格、解锁提示、顺序与购买规则全部不变；不改 Boss/D-030/D-029、关卡/玩法数值/机制、HUD/ItemInfo/物品使用提示/操作行/菜单/设置/音频、`ShopPanel` 布局/按钮/关闭/暂停逻辑、`ShopPanel.tscn`、`buy_item`/解锁/错误与成功文案/步枪核心消耗、素材/许可（CREDITS 不动）；测试文件仍 15 个，不增不删。
- **自动售货机 9 项新描述（逐字；名称/实际价格/解锁/顺序不变）**：

| 编号 | item_id | 名称 | 实际价格 | 新描述（逐字） | 价格展示 |
|---|---|---|---|---|---|
| S01 | `pitchfork` | 草叉 | 20 | `反正是用来对付作物的` | 不变 `20 金` |
| S02 | `watering_can` | 喷壶 | 20 | `给作物浇水，快快长高` | 不变 `20 金` |
| S03 | `carrot_seed` | 胡萝卜种子 | 20 | `在这个星球上，胡萝卜似乎产生了意想不到的变化……` | 不变 `20 金` |
| S04 | `pumpkin_seed` | 南瓜种子 | 30 | `南瓜一般不会变异，但万一跟胡萝卜种在一起……？` | 不变 `30 金`；lock_hint 不变 |
| S05 | `boss_seed` | 霸主种子 | 250 | `好吧，这是不一般的南瓜` | 不变 `250 金`；lock_hint 不变 |
| S06 | `pistol` | 手枪 | 150 | `七步之内，枪有准又快` | 不变 `150 金` |
| S07 | `rifle` | 步枪 | 300（实际不变） | `我建议最终boss前带上这个` | 新增 `300金且物品栏内至少有一个基础核心` |
| S08 | `fertilizer` | 肥料 | 10 | `作物施点肥能卖更贵一些` | 不变 `10 金` |
| S09 | `medkit` | 医疗包 | 30 | `紧急状态下使用` | 不变 `30 金` |

- **价格展示规则**：`RunState.SHOP_ITEMS` 仅 `rifle` 增加可选字段 `"price_text": "300金且物品栏内至少有一个基础核心"`；实际 `"price": 300` 与“购买时需物品栏内至少 1 个基础核心并消耗价值最低者 1 个”的规则不变。`ShopPanel._item_text` 非空 `price_text` 优先，否则 `"%d 金" % price`；按钮格式仍为 `"%s    %s    —  %s"`，锁定时仍追加 `"    · %s" % lock_hint`。步枪按钮逐字 `步枪    300金且物品栏内至少有一个基础核心    —  我建议最终boss前带上这个`；草叉 `草叉    20 金    —  反正是用来对付作物的`。
- **阿豆台词**：组名（阶段 1「落地」· 初见 / 阶段 1「落地」· 交付蘑菇后 / 阶段 2「变异与套种」/ 阶段 3「霸主计划」/ 阶段 4「通关后」）、触发（组 0 开局、组 1 首次交付蘑菇、组 2 首次获得基础核心、组 3 首次获得强化核心、组 4 击败霸主南瓜）、最高组逻辑、`GUIDE_NAME`/`SHIP_NAME`/只读 API、气泡/提示（`按 E 继续 ▸` 等）、交付 toast 均不变；不改 `GuideNPC.gd`、`SpeechBubble`、`RunState` 阶段逻辑。组 0 由 3 句扩为 4 句、组 1 由 3 句扩为 5 句，句数为 **4/5/3/3/1**（共 16 句，原 13 句）。逐字如下（组 0 第 4 句句末句号用于通过现有结尾标点守卫，其余逐字）：
  - 组 0（4 句）：① `咳……船员！我是阿豆。我们的飞船不小心坠毁了，我们必须重新搜集足够多的能源才能启动飞船！` ② `这个星球具有特殊的环境，部分作物如果种下之后不及时收割，会发生变异！我们或许可以从这些变异的作物里收集能源……` ③ `先去采点蘑菇给我，我给你钱之后，可以去自动售货机换种子种地。` ④ `最好再买一些防身的东西，比如草叉。`
  - 组 1（5 句）：① `好了，现在赶紧去自动售货机买点胡萝卜种子吧！` ② `种下胡萝卜种子后，需要用喷壶给它浇水。如果不这么做，它会停止生长。` ③ `也可以给它施肥，提高它的品质，这样能卖更多钱。` ④ `植物周围偶尔会出现害虫，用任意一种武器杀死它！不然植物也会停止生长。` ⑤ `胡萝卜成熟后可以直接收获，不过我不建议你那么做。或许你可以等它变异后击败它，看看会发生什么！`
  - 组 2（3 句）：① `是的是的，就是这个！基础核心里面蕴含着宝贵的能源，但还不够……` ② `自动售货机现在已经解锁了南瓜种子，你赶紧去种一下。它不会变异，但如果在同一块地上先种南瓜再种胡萝卜，或许会发生什么意想不到的事情……` ③ `也可以顺带用这些核心升级一下你的武器哦！`
  - 组 3（3 句）：① `这个核心蕴藏着远超基础核心的能量，但怎么还是不够，难道……` ② `霸主种子解锁了，但种下它可能发生一些极度危险的事……` ③ `可事到如今也只能这样了，种下霸主种子，浇水，施肥，然后用强化核心激活它吧！`
  - 组 4（1 句）：① `干得漂亮，船员！能源够了，我们可以回家了！`
- **文案注记（不改文案、不改机制）**：用户已明确“不浇水/不杀害虫会停止生长的设定，下一次再改”；本轮只改文本，不改机制，也不改这两句的措辞，不补写新句；新流程仍未明确提示购买喷壶（组 0 第 4 句只提到草叉），按用户文本保留；后续设定调整另行决策。
- **测试与验收**：`check` PASS（0 project errors、1 条证书白名单噪声）；**15/15 测试 PASS、断言总数 9537、0 FAIL**（m3_combat 147→148、m3_coplant 464→465、m5_tutorial 1829→1856、m5_inventory 1927→1936，m3_economy 保持 539，其余不变）。真实窗口探针 `Tests/_tmp/d031_text_probe`（不入 git）在 1280×720 与 1920×1080 各 **134 checks / 0 failed**（9 项新描述/步枪价格文本可见且不截断；锁定/购买/关闭、步枪 300 金与 1 个基础核心规则；阿豆 4/5/3/3/1 组 16 句与真实 E/F 翻页、触发、组名、提示）；日志仅证书白名单噪声、0 SCRIPT ERROR。D-030 回归探针 `d030_boss_probe` 在 1280×720 / 1920×1080 各复跑 **239 checks / 0 failed**（Boss 与 D-029 主菜单/暂停/设置/Credits 19 条冒烟）。**D-031 验收截图 7 张**：`m5_d031_shop_texts.png`、`m5_d031_shop_texts_1280.png`、`m5_d031_dialogue_g0.png`、`m5_d031_dialogue_g1_water.png`、`m5_d031_dialogue_g1_pests.png`、`m5_d031_dialogue_g2.png`、`m5_d031_dialogue_g3.png`；D-030/D-029 及更早截图保留历史、不重拍。
- **提交（本地，默认不推送）**：`02ff737`（feat(m5)：D-031 商店商品描述与步枪价格展示文本调整、阿豆台词更新）· `376bf10`（test(m5)：D-031 适配商店/阿豆文案断言并重算全量断言）· docs 收尾（本文件所在提交）。下一步决策编号 **D-032**（待用户任务；含用户计划中的“不浇水/不杀害虫停止生长”设定调整）。

## D-032 作物成长硬暂停 + 害虫 Ladybug 视觉（2026-12-15，用户拍板；两项合并）

- **用户拍板（两项合并）**：A. 不浇水 / 害虫未清除时作物停止生长（让 D-031 组 1 第 2/4 句成为真实机制；D-031 台词与商店文本不改）；B. 将用户新下载的害虫美术 Ladybug 加载到 Pest 视觉（纯视觉，旧红球保留为 fallback）。仍为 15 个测试文件；D-032 是 D-028「新美术素材导入/下载永久取消」的**单项例外**，环境套件/HDRI/其它新美术导入仍永久取消；D-031 文本、D-030 Boss、D-029 外壳、D-028 布局均不变。
- **成长硬暂停（`Scripts/systems/CropGrowth.gd`）**：
  - **只在 GROWING 受约束**：发芽（GERMINATING）仍按 5s 照常推进；MATURE / MUTATING / MONSTER 时间线不变；BossPlot 不走 CropGrowth，霸主仪式/BOSS 不受影响。
  - **推进条件**：`water_units >= data.water_required` 且 `pest_count == 0`；任一不满足时 `growth_elapsed` 不增加、状态保持 GROWING、进度冻结；不产生新状态，不改品质结算。
  - **旧规则废除**：删除 D-019 的“成熟时缺水 → 成长耗时 ×1.5（只罚一次）”与 `water_penalty_applied` 字段及全部引用，不留兜底；浇水并清完害虫后从冻结进度继续，不重算、不额外加时。不浇水/有虫的作物不会因等待而成熟，`growth_total` 不被修改。
  - **标签四态**：`get_state_label()` 在 GROWING 且暂停时返回 `缺水暂停`（只缺水）/ `虫害暂停`（只有害虫）/ `缺水+虫害暂停`（两者都有）；条件满足返回 `成长中`。现有 Plot 交互提示与顶部作物信息读取该标签，HUD 布局/节点/信号/toast 不变；HUD 数字保持 `水 0/1`、`虫 1` 格式。`is_growth_paused()` 提供同判定只读查询。
  - **未改数值**：care 公式仍为 40 基础 + 水 20 + 肥料每次 15（最多 30）+ 无虫 20（上限 100），只删除已废除惩罚字段的判断；胡萝卜 45 / 南瓜 82·90、生长 10s/15s、发芽 5s、窗口 5s、预警 5s、浇水冷却 5s、水需求 1、肥料 2 次/价格、害虫概率与数量全部不变。`watered_ok` 保留（到达成熟点时置 true）；暂停期间仍可浇水/施肥/套种，不冻结浇水冷却。
  - **DevTools**：`--grow-plots` 只推进时间，不会自动浇水/清虫；未浇水作物会停在 GROWING（验收/截图必须经过真实照料或测试显式布置）。
- **害虫 Ladybug 视觉（`Scripts/view/PestVisual.gd` + `Scenes/Props/Pest.tscn`）**：
  - 素材：`Assets/Models/Props/Pest/Ladybug.glb`（从 `Assets/_inbox/Ladybug by Poly by Google - 0k_YwE0g_C9.glb` 复制；原包保留、不入 git）；**Poly by Google，CC-BY 3.0（必须署名）**，署名为 `Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)`；未修改模型/贴图/材质。
  - 引擎 probe 实测：1 个 glTF 节点/场景、1 网格节点、2 surfaces、**760 tris**、2 材质（lambert2SG、lambert3SG）、1 张内嵌 PNG 贴图（ladyBugTxt）、0 动画、0 骨骼；原始世界 AABB pos=(-0.699212,-0.074549,-0.585715) size=(1.398424,0.519094,1.25082)（约 1.398×0.519×1.251m）；初查 691 顶点。
  - `PestVisual`（纯视觉 Node3D、无碰撞）在 `_ready()` 安全加载（`ResourceLoader.exists` + `load` + `as PackedScene` + `instantiate()`），在 `Visual/Model` 枢轴下实例化；合并可见 `MeshInstance3D` AABB，按最长边归一到 **0.30m**，三轴居中到 Visual 原点（不贴地）；正常模式隐藏旧红球 `Visual/Body`。缺失/失败只显示旧红球（无残留 Model、0 SCRIPT ERROR）；`get_visual_mode()` / `get_model_path()` / `is_visual_fallback()` 只读查询，`_build_visual(missing)` 可验证回退与重建，`_build_visual()` 恢复模型。
  - `Pest.gd` 逻辑不变：HP 5、`_radius=0.55`、`_height=0.35`、`_speed=0.8`、Area3D layer 2、唯一碰撞 `SphereShape3D radius 0.18`、受击 → `on_pest_killed`、`get_aim_plot`、`pests` 组；不改生成概率/数量/瞄准/绕圈；不新增动画/粒子/音效/Collision。`Pest.gd` 仅更新过时顶部注释。
- **Credits 与文档**：`Assets/Licenses/CREDITS.md` 登记 Ladybug（作者/来源/许可/用途/日期/路径/原包/probe 数据），「必须展示的署名」新增第 20 条 Ladybug（第 19 条仍 Antler，不改旧署名）；`Scripts/ui/CreditsPanel.gd` 的 `CREDITS_HEADER` 为 `素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）`，`CREDITS_ENTRIES` 19 → 20（末尾追加 Ladybug 原文）；`docs/ASSET_LIST.md` 的 P1 害虫模型行改为 D-032 已接入（保留 D-028 历史与其它素材永久取消）；`docs/DECISIONS.md` 追加 D-032，D-001~D-031 原文不改。**当前制作名单 20 条**。
- **测试与验收（D-032 当时；历史标注；D-033 后当前见下节）**：`check` PASS（0 project errors、1 条证书白噪声）；**15/15 PASS、断言总数 9881、0 FAIL**（m2_growth 94→185、m2_plot 177→272、m3_coplant 465→507、m5_run_flow 220→223、m5_inventory 1936→1964、arch_layers 845→930，其余 9 个测试数不变：m1 16、m3_combat 148、m3_economy 539、m3_loop 226、m4_ritual 111、m4_boss 315、m4_result 68、m5_tutorial 1856、m5_hud 2521；原 D-031 断言 9537 仅历史）；测试文件仍 15 个、不增删。真实窗口探针 `Tests/_tmp/d032_growth_probe`（不入 git）在 1280×720 与 1920×1080 各 **118 checks / 0 failed**，日志仅证书白名单噪声、0 SCRIPT ERROR；perf：1280×720 avg_fps 298.9 / Engine fps 116 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 300.2 / Engine fps 102 / draw_calls 115 / primitives 6250。D-030 回归探针已把 Credits 断言 19 → 20 并新增 Ladybug 检查，两分辨率各 **240 checks / 0 failed**；D-031 文本探针两分辨率各 **134 checks / 0 failed**。**D-032 验收截图 5 张（旧图不重拍）**：`m5_d032_water_paused.png`（1920×1080）、`m5_d032_pest_paused.png`（1920×1080，Ladybug + 虫害暂停）、`m5_d032_both_paused_1280.png`（1280×720，混种双条件最长文案）、`m5_d032_resumed_mature.png`（1920×1080）、`m5_d032_credits_ladybug.png`（1920×1080，CreditsPanel 滚动至第 20 条 Ladybug）。
- **提交（本地，默认不推送）**：`4a0d633`（feat(m5)：CropGrowth 成长硬暂停 + PestVisual/Ladybug + Credits 20）· `79d7af5`（test(m5)：D-032 测试/旧快进与 Credits 19 适配并重算全量断言）· docs 收尾（本文件所在提交，含 docs/README/CREDITS 与 5 张 `m5_d032_*` 截图）。

## D-033 商店文本修正 + 水肥成功文本 + 肥料一次性 +30 + 核心死亡位置（2026-12-16，用户拍板）

- **用户确认与范围**：用户已确认 D-032 试玩手感通过；本轮只做 4 组修正：两项商店描述、普通地块水肥成功文本、肥料一次性 +30 与连带台词/提示、核心死亡位置落点。不改 M6 打包/PLAY.txt/正式音频/NPC 动画/菜单/设置/音频/Boss 招式/关卡布局/HUD 布局/Credits/许可/素材；测试仍 15 个文件。
- **自动售货机文本（仅 S01/S06，逐字）**：草叉 `pitchfork` 描述 `可以用来对付害虫，也可以用来对付作物`（原 `反正是用来对付作物的`）；手枪 `pistol` 描述 `七步之内，枪又准又快`（原文“有”改“又”）。其余 7 项描述、全部名称/实际价格/顺序/解锁/购买规则、步枪 `price_text` `300金且物品栏内至少有一个基础核心`、`ShopPanel` 逻辑/布局不变。
- **成功文本**：普通地块浇水成功 `浇水成功！`；施肥成功 `施肥成功！`；失败/冷却/已够水/空地等文案不变（第 2 次施肥上限自然为 `施肥已达上限（1/1）`，水量已够 `水量已够（1/1）`）。BossPlot 仪式成功文案保持 `仪式 1/3 完成：已浇水` / `仪式 2/3 完成：已施肥`。浇水/施肥成功提示不新增 HUD 节点、不改布局（HUD 根仍 15 节点）。
- **肥料（一次性 +30）**：`carrot.tres`/`pumpkin.tres` 的 `fertilize_max` 与 `CropData` 默认值 2 → **1**；每株（含混种体，1 次共享、套种不重置）只能施肥 1 次，第 2 次失败且不消耗。删除 `FERTILIZE_BONUS`/`FERTILIZE_BONUS_CAP`；`compute_care_score()` 只保留 `40 + 水达标 20 + 无虫 20`（上限 100），施肥不再增加 care/品质，正常成熟 care 仍 **80**（不再 95/100）；`quality_multiplier()` 与南瓜基础品质价 60×倍率等品质基础计算保留。新增 `CropGrowth.FERTILIZE_VALUE_BONUS := 30`：`get_harvest_price()` 与 `harvest_early()` 均在原有基础/品质价结算后，若已施肥再加 30（不进品质倍率）；`Plot.on_monster_killed()` 也在 `RunState.core_value(base_price, care)` 基础值上再加 30（基础/强化都适用；不改核心价值公式）。已施肥/未施肥结果：直接收获胡萝卜 45/75、南瓜（care80）82/112；变异掉核基础核心 136/166、混种强化核心 408/438；霸主核心 `value=-1` 不 +30，BossPlot 不接入肥料规则。`get_item_use_hint("fertilizer")` 改为 `左键：对作物施肥（每株最多 1 次，收获售价 +30）`；阿豆组 1 第 3 句改为 `也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。`（组名/句数 4/5/3/3/1、16 句、触发/API/其它 15 句不变）。
- **核心死亡位置落点**：普通/强化核心改为 `Plot.on_monster_killed()` 在重置地块前记录 `monster.global_position`，落点 xz 始终等于死亡 xz，从死亡位置朝下对物理层 1 的 body 求地面（忽略 Area，排除玩家/怪物/霸主），命中则 y=地面+0.35，无地面/无命中（测试）时 y=死亡 y+0.35；删除旧田地中心落点。霸主核心：`Boss._die()` 传 `global_position` 给 `BossPlot.on_boss_defeated(death_position := Vector3.INF)`（未传则用有效 `_boss.global_position`，否则 BossPlot 自身）；BossPlot 生成 1 个 `BossCorePickup` 用死亡 xz + 地面 +0.35，Boss 空中死亡也按死亡 xz 落地；彻底删除 `_find_boss_core_drop_position()` 旧玩家侧候选逻辑与 `_ground_position_at()`，不再有旧调用路径。掉落类型/数量/概率、二阶段召唤强化萝卜怪无 plot/无掉落、E 拾取方式与回调流程不变。
- **取代关系**：D-019 肥料每次 +15 品质/最多 2 次旧规则被取代（其余数值保留）；D-031 草叉/手枪描述、阿豆组 1 第 3 句与肥料提示更新（D-031 其余文案/16 句结构保持）；D-025/D-026/D-030 旧核心落点口径更新；D-032 成长硬暂停/标签/Ladybug/Credits 20 不变；D-001~D-032 原文不改。
- **测试与验收**：`check` PASS（0 project errors、1 条证书噪声）；**15/15 PASS、断言总数 10005、0 FAIL**（m1=16、m2_growth=198、m2_plot=303、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993；D-032 的 9881 仅历史）。真实窗口探针 `Tests/_tmp/d033_probe`（不入 git）在 1280×720 / 1920×1080 各 **156 checks / 0 failed**，日志仅证书白名单噪声、0 SCRIPT ERROR；覆盖商店新描述/9 项布局/购买/锁定/步枪规则、普通地块 `浇水成功！`/`水量已够（1/1）`、`施肥成功！`/`肥 1/1`/`施肥已达上限（1/1）`、南瓜 `品质 80，价值 112 金`、直接收获 45/75/82/112、普通核心 166、混种核心 438、Boss 核心 -1 且位于死亡 xz（Boss 空中 4.6m 死亡也落地）、二阶段精英无掉落、真实 E 拾取、阿豆新句、HUD 肥料提示、Credits 20、HUD 布局/节点数不变。回归探针（更新后重跑，两分辨率）：D-031 文本 134/0、D-032 成长 118/0、D-030 Boss 242/0。
- **验收截图（5 张，1920×1080，新拍；旧图不重拍）**：`m5_d033_shop_texts.png`（自动售货机草叉/手枪新描述）、`m5_d033_water_success.png`（普通地块 `浇水成功！`）、`m5_d033_fertilize_pumpkin_112.png`（`施肥成功！` + `肥 1/1` + 成熟南瓜 `品质 80，价值 112 金`）、`m5_d033_core_death_drop.png`（基础核心 166 位于死亡位置）、`m5_d033_boss_core_death.png`（霸主核心位于 Boss 死亡位置而非旧玩家侧/BossPlot 落点）。
- **提交（本地，默认不推送）**：`c8887aa`（feat(m5)：商店文本/水肥成功提示/肥料一次性 +30/核心死亡位置落点）· `ed4652a`（test(m5)：文本/肥料/掉落位置断言适配并重算全量断言）· docs 收尾（本文件所在提交，含 D-033 决策/交接/文档与 5 张 `m5_d033_*` 截图）；未提交临时探针/日志/二进制；未 push/force。下一步编号 **D-034**。

## D-034 M5 缩减范围收口 + M6 作品集打包/发布（2026-12-16，用户拍板）

- **用户确认**：占位音频（4 个占位 SFX、无音乐）为最终版本；不补喷壶购买提示；跳过 NPC 动画；D-033 实机确认通过；进入 M6，版本/标签 `v1.0.0-demo`，zip 名 `SowMelons-win64-v1.0.0-demo.zip`，只做 GitHub Release，不做 itch.io。源码许可仍按 README 待定，不擅自添加项目源码许可。
- **发布**：`v1.0.0-demo` 的 Windows x64 zip 上传至 [GitHub Release v1.0.0-demo](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.0-demo)；仓库同时推送本地 `main` 与标签。
- **M6 打包**：`tools/build_exe.ps1` 将 `PLAY.txt` 更新为当前 12 项操作；zip 含 `SowMelons.exe`、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.0.0-demo.md`、`Assets/Licenses/CREDITS.md` 与 `GODOT_LICENSE.txt`（Godot Engine 4.8 MIT 引擎许可）。导出预设排除 `build/*,dist/*,logs/*,tools/*,Tests/*,docs/*,_inbox/*`，避免把编辑器缓存、工具与开发文件打进 PCK。
- **展示素材**：`docs/images/m6_gameplay.gif` 为真实 MainMenu / Level01 引擎画面（960×540、约 34 秒、循环）；录制由不入 git 的临时探针驱动，部分段落使用调试快进与直接状态设置，不是连续手打通关录像。README 顶部增加 GIF、4–6 张展示截图与下载/操作入口。
- **范围不变**：D-001~D-033 的玩法、数值、关卡、HUD、美术、Credits、测试文件数（15 个）保持；M6 仅做打包、展示素材、发布与文档收口。

## D-035 源码许可 All rights reserved + 已施肥胡萝卜提示价修复（2026-12-16，用户拍板；随 v1.0.1-demo 发布）

- **源码许可**：用户选择 **All rights reserved**（非开源许可）。新增根目录 [LICENSE](LICENSE)：`Copyright (c) 2026 Lemon-507. All rights reserved.`；覆盖项目原创源码/场景/脚本/工具/文档，仅作作品集展示，不授权复制、修改、发布、再分发、再许可或商用等。第三方素材仍按 [CREDITS.md](Assets/Licenses/CREDITS.md)，Godot 引擎仍按 [GODOT_LICENSE.txt](GODOT_LICENSE.txt)。此前 D-034 和 `v1.0.0-demo` 发布包中的“源码许可待定”是当时状态的历史记录。
- **Bug 修复**：`Plot._carrot_prompt()` 的 MATURE / MUTATING 提示改用 `_crop.get_harvest_price()`，与 E 收获实际结算一致；未施肥胡萝卜仍显示 `45` 金，已施肥显示 `75` 金（+30）。不改任何提示其它文本、收取/核心结算或玩法数值。
- **测试**：`Tests/m2_plot_test.gd` 303→**309**（新增 6 条：2 条布置校验 + 成熟/异变预警各 2 条；原已施肥场景的成熟提示 45 断言改为 75），`Tests/m5_tutorial_test.gd` 仅将 D-035 加入文档扫描历史标记；15 个测试文件数量不变。当前全量 **15/15 PASS、10011 断言、0 FAIL**。
- **发布状态（D-036 更新）**：D-035 的源码许可与提示价修复已通过新版本 `v1.0.1-demo` 发布；`v1.0.0-demo` 的标签与 Release 资产未改动。发布包、校验与验证记录见下节及 [docs/DECISIONS.md](docs/DECISIONS.md) D-036。

## D-036 v1.0.1-demo 发布（2026-12-16，用户授权）

- **发布授权与范围**：用户明确指示“推送并发布 v1.0.1-demo”；本轮只发布 D-035 的源码许可与已施肥胡萝卜提示价修复，不改玩法、数值、关卡、UI、素材或 Credits；保留 `v1.0.0-demo` 的标签、Release 与资产不动。
- **版本与发布包**：tag/Release `v1.0.1-demo`，附件 `SowMelons-win64-v1.0.1-demo.zip`；`tools/build_exe.ps1` 默认 `-Version 1.0.1-demo`，zip staging 现包含 `SowMelons.exe`、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.0.1-demo.md`、`LICENSE`、`GODOT_LICENSE.txt` 与 `Assets/Licenses/CREDITS.md`；新增 [docs/RELEASE_NOTES_v1.0.1-demo.md](docs/RELEASE_NOTES_v1.0.1-demo.md)。
- **验证**：`check` PASS；15/15 测试 PASS、10011 断言；`build_exe.ps1` 完成导入、导出、窗口冒烟与 zip 打包；zip 解压到独立目录并用独立 APPDATA 启动 1280×720/1920×1080 验证。详细清单与 SHA256 见 [docs/DECISIONS.md](docs/DECISIONS.md) D-036 与 [docs/HANDOFF.md](docs/HANDOFF.md)。

## 阿豆气泡、解锁与通关（D-023 现行有效部分）

- **2D 头顶气泡**：`SpeechBubble`（CanvasLayer layer 9，低于 HUD 10）跟随阿豆头顶 `BubbleAnchor`（约 2.3m）投影到屏幕；内容只有三行：名字标「阿豆」+ 正文 + 提示 `按 E 继续 ▸`（D-026：组 4 在交付结算前仍显示「继续」；已交付并打开过结算后才显示 `按 E 结算 ▸`）；无标题/页码/菜单/按钮/页脚，不可点击；深色面板 + 橙金描边、宽 600、正文 19px、自动换行；不暂停、不改鼠标、不遮挡 HUD 交互提示（`BOTTOM_RESERVED=184`）。
- **范围与镜头**：阿豆约 **3.6m** 内显示（`bubble_visible_range`，interaction_range 2.8 + 0.8）；真实窗口下阿豆不在镜头内/在相机后方时只**投影隐藏**（逻辑气泡保留、进度保留、不解除自动首显），HUD 仍显示正常提示；离开范围、打开自动售货机/结算、死亡或切场景 → 气泡隐藏并收起（进度保留，回来按 E 重新显示当前句）。**背对阿豆按 E 不跳句**。
- **按 E**：隐藏→显示当前句（不前进）；显示中→下一句；组内末句→第 1 句循环；切组进度归 0；**首次在阿豆旁按 E 置 `guide_met=true`**（自动显示不算）；**D-026：阶段 4 在交付霸主核心并打开过结算之前（`boss_result_shown=false`），E 只显示/轮播最后一句，绝不打开结算；结算打开后（`boss_result_shown=true`）且气泡有效可见时，再按 E 才重新打开通关结算**。
- **首次自动显示**：新进程进关约 **0.75s** 后自动显示组 0 第 1 句；不暂停、可走开；**只发生一次**（R 重开不自动显示）；不置 `guide_met`；headless（`check`/测试）与 `--shot` 默认不自动显示；`--tutorial`/`-Tutorial` 强制（延迟 0）；测试用 `allow_headless_auto_open=true`。**出生默认视角阿豆在画面左侧外**：自动首显照常发生，但投影不可见、HUD 显示正常提示；转向阿豆后气泡立即出现。
- **头顶「!」**：`not guide_met` 或 当前组 > 已显示组 或 `boss_defeated and not boss_result_shown` 时亮；气泡实际显示在屏幕上时隐藏；离开范围/关面板后重新亮，直到首次按 E 或结算打开。**D-026：`boss_defeated and boss_result_shown` 时无条件熄灭（即使未聊过）；交付前 E 读完最后一句后仍因未结算而亮，直到交付打开结算。**
- **4 阶段 5 组**（组名与触发不变；D-031 句数 4/5/3/3/1、共 16 句；当前组 = 最高命中；获得 = 首次入包；卖核心不清解锁、阶段不倒退；卖唯一强化核心不加兜底句）：

| 组 | 组名 | 触发 | 句数 |
|---|---|---|---|
| 0 | 阶段 1「落地」· 初见 | 开局 | 4 |
| 1 | 阶段 1「落地」· 交付蘑菇后 | 首次成功交付 ≥1 朵蘑菇（只卖核心/作物不触发） | 5 |
| 2 | 阶段 2「变异与套种」 | 首次获得基础核心（成功入栏） | 3 |
| 3 | 阶段 3「霸主计划」 | 首次获得强化核心（成功入栏） | 3 |
| 4 | 阶段 4「通关后」 | 击败霸主南瓜（`boss_defeated`） | 1 |

  台词全文以 `Scripts/systems/TutorialDialogue.gd` 的 `GROUP_LINES` 为准；D-031 将组 0 扩为 4 句、组 1 扩为 5 句（5 组 16 句、4/5/3/3/1），D-033 仅把组 1 第 3 句改为 `也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。`；其余新台词见上文「D-031」节；台词不含基础操作键名教学（Q5）；以后用户可只改该文件逐句改字，测试只锁组结构/触发/关键短语（仅少量原有级别整句锁定）。
- **组 0→1 自动显示（D-025 改信号）**：只由 `RunState.mushroom_delivered()` 触发——成功交付蘑菇且此前组 0、当前组 1、无暂停/面板阻挡、玩家在 `bubble_visible_range` 内 → 自动显示组 1 第 1 句；远离/被挡只亮「!」；已在组 1 再卖不重复；其它组切换只亮「!」。
- **自动售货机解锁**：**南瓜种子** ← 首次获得基础核心；**霸主种子** ← 首次获得强化核心；永久（卖核心不重锁；R 重开才重置）；锁定商品灰显/禁用 + 条件提示；`buy_item` 同步拒绝、不扣钱；草叉/喷壶/胡萝卜种子/手枪/步枪/肥料/医疗包始终可买（步枪仍 300 金 + 1 个基础核心，界面展示 `300金且物品栏内至少有一个基础核心`）。
- **通关流程（D-026）**：① 击败霸主南瓜 → 不弹结算、停表（`run_active=false`，评级按击杀时用时）、`boss_defeated=true`、「!」亮，生成恰好 1 个霸主核心掉落（`boss_core`，value=-1/ammo=-1），toast `霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付`；② E 拾取霸主核心（占 1 格；满 5 格失败、实体留地；不自动入包）；③ 交付前在阿豆旁按 E → 只显示/轮播最后一句，提示 `按 E 继续 ▸` / HUD `按 E 继续 · 按 F 交付选中物品`，**不打开结算**；④ 按 F 交付霸主核心 → 移除核心、标组 4 已读、收气泡、立即 `ResultPanel.open()`（`boss_result_shown=true`、暂停、「!」熄灭、不折金币、无金币 toast；不要求先看过最后一句）；⑤ ESC 关闭后，组 4 恢复 `按 E 结算 ▸` / HUD `按 E 结算 · 按 F 交付选中物品`，可 E 重看最后一句、再 E 重开结算；⑥ 死亡仍立即失败面板；`--result` 直开与 `--guide-group=4` 调试路径保留，但 `--guide-group=4` 不生成核心、E 不再足以结算。
- **R 重开**：重置阶段进度/解锁/句子进度/「!」/通关标记/5 格物品栏/金币/HP；**`guide_met` 与 `guide_auto_shown` 不重置**（R 后不自动冒泡、初始「!」不再亮）。

## 操作键位

| 操作 | 按键 | 说明 |
|---|---|---|
| 移动 / 冲刺 / 跳跃 | `WASD` / `Shift` / `Space` | 走速 4.5 m/s；冲刺 ×1.6；跳高 1.2 m（含 coyote / 缓冲） |
| 交互 / 对话 / 拾取 / 收获 | `E` | 与阿豆对话（气泡翻页；阶段 4 交付前只显示/轮播最后一句；只有已交接过霸主核心并打开过结算后，再按 E 才重开结算）、打开自动售货机、E 收获（成熟/预警胡萝卜、成熟南瓜）、E 拾取（蘑菇 / 核心 / 霸主核心 / `ItemPickup`）；**E 不种植/不套种/不投喂/不推进仪式** |
| 使用当前选中物品 | 鼠标左键 | 草叉近战 / 喷壶浇水 / 手枪点按 / 步枪长按 / 胡萝卜种子·南瓜种子种植或套种 / 霸主种子 / 强化核心投喂 / 肥料 / 医疗包；基础核心/作物/蘑菇提示用途；霸主核心提示 `霸主核心：带回阿豆（F）结算`；空槽无动作 |
| 选择物品栏 | `1` `2` `3` `4` `5` | 选第 1–5 格（**空槽也可选**，无提示）；选中槽橙金描边；`hotbar_1..5` |
| 丢弃 | `Q` | 丢弃当前选中物品到面前可达地面（生成 `ItemPickup`，可 E 拾回；丢枪保留当时弹药）；空槽无动作无提示 |
| 交付 | `F` | 与阿豆 ≤2.8m 时：金币可交付物（基础核心/强化核心/蘑菇/胡萝卜/南瓜）直接交付换金币（不暂停/不改鼠标/不开面板）；**选中霸主核心时**走 D-026 通关交付：移除核心、收气泡、立即打开结算（不折金币/无金币 toast）；缺失 ResultPanel 只 toast 且不消耗；不在范围/暂停/面板打开时无动作；空槽/不可交付只 toast |
| 暂停 / 关闭面板 | `ESC` | **D-029**：Level01 内打开 PauseMenu（继续/设置/操作说明/制作名单/返回主菜单/退出），再按 ESC 关闭；子面板打开时先关子面板；自动售货机/通关结算面板打开时由它们自己处理（暂停菜单不叠加）；失败面板不可关闭 |
| 重开整局 | `R` | 死亡 / 通关后重置整局并重载关卡（不自动显示气泡、初始「!」不再亮；阶段/解锁/句子进度重置） |
| 调试信息 | `F3` | 左上用时下方显示/隐藏 FPS 与移动状态（默认隐藏） |
| （无功能） | `Tab` | **D-025 已删除、无任何效果**；无背包、无任何交付面板 |

> `Tab` 已删除、无任何效果（D-025）；旧物品栏/交付面板已删除、无任何交付面板。HUD 布局见上「D-025」段：底部 5 格物品栏 + 左下 `ItemInfo` + 底部操作行；`Prompt` 在物品栏上方；`AmmoInfo`/`GoldLabel` 右下、`CropInfo` 右上、`BossBar` 顶部；HUD 全部不响应鼠标。

## 核心玩法（D-019 数值 + D-025 物品化/交付/5 格/商店 + D-026 霸主核心通关 + D-032 成长硬暂停 + D-033 肥料一次性 +30 与核心死亡位置落点）

- **胡萝卜**：种子 20 金；10 秒成熟（5s 发芽 + 5s 成长）→ 5 秒窗口内按 E 早收 **45 金**（入物品栏，价值 45）→ 否则 5 秒异变预警 → **萝卜怪**（HP 30）；预警期仍可按 E 早收；杀死萝卜怪掉 **基础核心**（基础 100，按品质 108–150），按 E 拾取。**D-032：成长阶段必须水达标且无虫害才推进，否则显示 `缺水暂停` / `虫害暂停` / `缺水+虫害暂停` 并冻结进度；浇水并清完害虫后按剩余 5s 成长继续；发芽 5s 照常；不再有缺水 ×1.5。D-033：每株最多施肥 1 次（不再加 care/品质），已施肥则最终直接收获价 +30（45→75）、变异掉核价值 +30（基础核心 136→166）；核心落在萝卜怪死亡 xz 的地面 +0.35，不再落田地中心。**
- **南瓜**：种子 30 金（**需先获得基础核心解锁**）；15 秒成熟；**永不变异**；成熟后按 E 收获，按品质得到物品价值（基础 60 × 品质倍率：care 40–100 → 65–90 金），可 F 交付阿豆换金币。**D-032：成长阶段同样受水 + 虫门槛约束（标签见上），条件满足后按原 10s 成长继续；成熟后永不异变。D-033：每株最多施肥 1 次，care 仍 80；已施肥时最终收获价 +30（care80 的 82→112）。**
- **套种**：南瓜未成熟（发芽/成长中）时**选中胡萝卜种子 + 左键**套种（成功消耗 1 个胡萝卜种子）→ 混种体沿用南瓜进度与照料、**不可采收**；到 15s 成熟点直接进入 5s 异变预警 → 20s 生成 **强化萝卜怪**（HP 200 / 伤害 20 / 移速 2.6），两株一起消失；击杀掉 **强化核心**（基础 300，按品质 324–450），按 E 拾取。**D-032：混种体共享一份水/虫门槛，暂停期间仍可套种；浇水 + 清完害虫后从冻结进度继续。D-033：混种体允许施肥 1 次（共享，套种不重置），+30 落在强化核心价值上（408→438）；强化核心落在精英怪死亡 xz 的地面 +0.35；二阶段召唤的强化萝卜怪仍无 plot/无掉落。**
- **核心**：基础核心 = 步枪门槛（购买时消耗栏内价值最低的 1 个）/ 可 F 交付阿豆换金币；强化核心 = **霸主南瓜仪式第 3 步投喂**（只消耗选中的那枚）/ 可 F 交付阿豆换金币。基础与强化各自占 1 格、不能互相顶替；可价值物品按实际 value 入账。**D-033：核心（含霸主核心）落点改为对应怪物/Boss 死亡瞬间 xz，向下按物理层 1 地面（忽略 Area，排除玩家/怪物/霸主）取 y=地面+0.35；无地面时保留死亡 xz、y=死亡 y+0.35；霸主核心仍 value=-1/ammo=-1（不 +30），由 Boss._die() 把死亡位置传给 BossPlot.on_boss_defeated()。**
- **武器**：草叉 20 金（10 伤害 / 2.2m / 0.6s）；手枪 150 金（15 伤害 / 6 发 / 只能点按 / 换弹 1.2s）；步枪 300 金 + 1 个基础核心（15 伤害 / 30 发 / 0.2s 可长按 / 换弹 1.6s；D-031 起自动售货机按钮价格展示 `300金且物品栏内至少有一个基础核心`）；弹药存槽位，新购满弹，丢枪/重拾保留当前弹药；`AmmoInfo` 只随选中手枪/步枪显示（`换弹中…` 提示）。
- **肥料 / 医疗包**：**D-033：肥料 10 金 / 每株最多施肥 1 次（混种体 1 次共享）/ 不再增加 care 或品质 / 最终直接收获售价或变异核心价值 +30（加在最终结算值上，不进品质倍率）/ 成功才消耗选中 1 个**；医疗包 30 金 / +50 HP（满血拒绝不消耗，成功消耗）；care = clamp(40 + 水 20 + 无虫 20, 0, 100)（正常成熟 80）；品质倍率统一 `CropGrowth.quality_multiplier()`，品质基础计算保留。
- **自动售货机**：9 项（草叉 20 / 喷壶 20 / 胡萝卜种子 20 / 南瓜种子 30（基础核心解锁）/ 霸主种子 250（强化核心解锁）/ 手枪 150 / 步枪 300 / 肥料 10 / 医疗包 30）；可重复购买；买到的物品入第一个空槽并自动选中；步枪需栏内 1 个基础核心并消耗价值最低者；满格/锁定/金币不足不扣钱。D-031：9 项描述与步枪价格展示文本更新，见「D-031」节；实际数值与规则不变。
- **BOSS（霸主南瓜）**：正名 **霸主南瓜**（Pumpkin.glb，2.6m）；仪式流程：**选中霸主种子按左键** → 选中喷壶按左键浇水 → 选中肥料按左键施肥 → 选中强化核心按左键投喂（只消耗选中那枚）→ 5s 破土 → 两阶段战斗（HP 3000；**D-030：一阶段 冲撞 ↔ 地刺（删除拍地）；二阶段 固定循环 地刺 → 孢子弹幕 → 震地，转阶段 SHIFT 1.0s + 召唤 2 只强化萝卜怪、从地刺起手；地刺 3 点/0.8s/15 伤害，按表面判定、跳跃不免疫、可生成在高台；震地 3.0s 预警，只有站在两座高台顶面安全，否则 50 伤害；破绽期伤害 ×3**）；E 不推进仪式；基础核心不能投喂；**D-026：击败后不直接结算、停表（`run_active=false`）、`boss_defeated=true`，掉 1 个霸主核心 `ItemPickup`；E 拾取后回阿豆旁按 F 交付才直接打开通关结算（不折金币）；不要求先看最后一句；旧“击败后回阿豆 E→再 E 结算”流程作废。D-033：Boss 死亡瞬间位置传入 BossPlot，霸主核心落在死亡 xz 的地面 +0.35（空中被击败也按 xz 落地），不再落旧玩家侧/地块中心；霸主核心仍 value=-1/ammo=-1，不 +30；BossPlot 仪式成功文案 `仪式 1/3 完成：已浇水` / `仪式 2/3 完成：已施肥` 不变**。
- **经济闭环**：采蘑菇（E 拾取）→ F 交付阿豆卖钱 → 买草叉/喷壶/种子 → 选种左键种植/套种 → 喷壶/肥料左键照料 → E 收获作物入栏 → F 交付作物 → 杀怪 E 拾取核心 → 买手枪 → 解锁南瓜种子 → 套种得强化核心 → 解锁霸主种子 → 买步枪（消耗基础核心）→ 霸主仪式 → 击败霸主南瓜 → **E 拾取霸主核心** → 回阿豆 **F 交付** → 立即通关结算回家。

## 快速开始

要求 Windows 10/11 64 位；引擎为工程内固定便携版 `tools/engine/godot.exe`（Godot 4.8.stable，不入 git）。
全部操作走 CLI，不打开 GUI 编辑器。

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                  # 自检：导入 + 主场景 60 帧 + 日志
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 开窗口试玩：主菜单 → 开始游戏；Level01 中 ESC 打开暂停菜单/设置/操作说明/制作名单
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name overview    # 截图到 Tests/_tmp/shots/（默认不自动显示气泡）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name bubble_g0 -Tutorial -Yaw 58  # 强制首显 + 面向阿豆，拍组 0 气泡
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name result -Result -Yaw 58  # 调试直开结算（正常流程见下方 D-026 boss_settle）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_hud_items -Resolution "1920x1080" -GrantItems "pitchfork,rifle,carrot_seed,pumpkin_seed,boss_seed" -SelectSlot 1 -ShotFrames 90  # D-025：5 格 + 3 种子角标
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_shop -Resolution "1920x1080" -PlayerPos "-5.269635,1.05,8.0" -Yaw 180 -Interact -ShotFrames 80  # 自动售货机 9 项（D-028 当前位置）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_deliver -Resolution "1920x1080" -GrantItems "mushroom" -DeliverItem -Yaw 58 -ShotFrames 80  # D-025：F 交付蘑菇 + 组 1 气泡
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d025_drop -Resolution "1920x1080" -GrantItems "pistol,medkit,carrot_seed,pumpkin_seed" -SelectSlot 1 -DropItem -Pitch -55 -ShotFrames 80  # D-025：Q 丢手枪
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d026_boss_final_line -Resolution "1920x1080" -GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -Interact -Yaw 58 -ShotFrames 90  # D-026：组 4 交付前最后一句 + 按 E 继续
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d026_boss_settle -Resolution "1920x1080" -GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -DeliverItem -Yaw 58 -ShotFrames 90  # D-026：F 交付霸主核心 → 直接结算
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d026_hold_medkit -Resolution "1920x1080" -GrantItems "medkit,fertilizer,base_core,elite_core,boss_core" -SelectSlot 1 -PlayerPos "0,1.05,8" -ShotFrames 90  # D-026：第一人称医疗包
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d026_hold_fertilizer -Resolution "1280x720" -GrantItems "medkit,fertilizer,base_core,elite_core,boss_core" -SelectSlot 2 -PlayerPos "0,1.05,8" -ShotFrames 90  # D-026：第一人称肥料
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_spawn_view -Resolution "1920x1080" -PlayerPos "0,1.05,14.5" -Yaw 55 -Pitch -8 -ShotFrames 90  # D-028：出生点附近第一人称（阿豆/飞船/售货机）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_shop_front -Resolution "1920x1080" -PlayerPos "-5.27,1.05,7.2" -Yaw 180 -Pitch -8 -ShotFrames 90  # D-028：售货机正面朝 -Z、背后是飞船
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_boss_arena -Resolution "1920x1080" -PlayerPos "4.81,1.05,4.5" -Yaw 0 -Pitch -15 -ShotFrames 90  # D-028：新 BossPlot 位置
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d028_overview_probe.tscn -Name m4_d028_layout_overview -Resolution "1920x1080" -ShotFrames 40  # D-028：隐藏 HUD 的 OverviewCamera 总览
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_main_menu -Resolution "1920x1080" -KeepMenu -ShotFrames 60  # D-029：真实主菜单（-KeepMenu 保留主菜单）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_pause_menu -Resolution "1920x1080" -OpenMenu pause -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_settings -Resolution "1920x1080" -OpenMenu settings -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_controls -Resolution "1920x1080" -OpenMenu controls -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_credits -Resolution "1920x1080" -OpenMenu credits -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_spikes_antlers.tscn -Name m5_d030_spikes_antlers -Resolution "1920x1080" -ShotFrames 90  # D-030：地刺 ACTIVE 3 个 Antler 冒出
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_spikes_platform.tscn -Name m5_d030_spikes_platform -Resolution "1920x1080" -ShotFrames 90  # D-030：PlatformA 顶面 3 个地刺红圈
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_quake_warning.tscn -Name m5_d030_quake_warning -Resolution "1920x1080" -ShotFrames 90  # D-030：震地红区 + 两座高台安全 + HUD 字幕
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_phase2_elites_spores.tscn -Name m5_d030_phase2_elites_spores -Resolution "1920x1080" -ShotFrames 90  # D-030：二阶段 2 只强化萝卜怪 + 孢子扇形前摇
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_quake_warning_1280.tscn -Name m5_d030_quake_warning_1280 -Resolution "1280x720" -ShotFrames 90  # D-030：1280×720 字幕不截断
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_shop_texts -Resolution "1920x1080" -PlayerPos "-5.269635,1.05,8.0" -Yaw 180 -Interact -ShotFrames 90  # D-031：自动售货机 9 项新描述 + 步枪价格展示文本
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_shop_texts_1280 -Resolution "1280x720" -PlayerPos "-5.269635,1.05,8.0" -Yaw 180 -Interact -ShotFrames 90  # D-031：1280×720 同内容不截断
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g0 -Resolution "1920x1080" -Tutorial -InteractCount 3 -Yaw 58 -ShotFrames 90  # D-031：组 0 第 4 句（草叉）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g1_water -Resolution "1920x1080" -GuideGroup 1 -InteractCount 2 -Yaw 58 -ShotFrames 90  # D-031：组 1 第 2 句（喷壶/停止生长）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g1_pests -Resolution "1920x1080" -GuideGroup 1 -InteractCount 4 -Yaw 58 -ShotFrames 90  # D-031：组 1 第 4 句（害虫）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g2 -Resolution "1920x1080" -GuideGroup 2 -InteractCount 1 -Yaw 58 -ShotFrames 90  # D-031：组 2 第 1 句（基础核心能源）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g3 -Resolution "1920x1080" -GuideGroup 3 -InteractCount 2 -Yaw 58 -ShotFrames 90  # D-031：组 3 第 2 句（霸主种子危险）
$env:APPDATA = (Join-Path (Get-Location) '.engine_data'); tools\engine\godot.exe --path . --windowed --resolution 1920x1080 res://Tests/_tmp/d032_growth_probe.tscn --log-file logs\qa_d032_growth_probe_1920.log -- --shot=res://Tests/_tmp/qa_d032_ignore.png --shot-frames=999999  # D-032 真实窗口探针（1920；生成 water_paused / pest_paused / resumed_mature / credits_ladybug）
$env:APPDATA = (Join-Path (Get-Location) '.engine_data'); tools\engine\godot.exe --path . --windowed --resolution 1280x720 res://Tests/_tmp/d032_growth_probe.tscn --log-file logs\qa_d032_growth_probe_1280.log -- --shot=res://Tests/_tmp/qa_d032_ignore.png --shot-frames=999999  # D-032 真实窗口探针（1280；生成 both_paused_1280）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_hud_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_inventory_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_tutorial_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1                  # 导出 + 冒烟 + 打 zip（M6 实测）
```

失败先看 `logs/` 下的 `*.log` 与 `*.stdout.txt`；完整测试矩阵、D-032 截图清单与 DevTools 参数见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md) §8/§10（D-031/D-030/D-029/D-028 截图见同节历史标注）。
截图提示：正常 `--shot` 默认自动旁路 MainMenu 直接进 Level01（旧 D-026/D-028 命令继续可用）；要拍真实主菜单用 `-KeepMenu`；要拍暂停菜单/子面板用 `-OpenMenu pause|settings|controls|credits`。拍阿豆气泡需让阿豆入镜（出生默认视角在画面左侧外，加 `-Yaw 58` 面向阿豆）；`-Tutorial` 只保证逻辑自动首显，不面向阿豆时截图仍看不到气泡；`-GuideGroup` 只在截图流程（带 `-shot`）应用；D-026 起组 4 交付前 E 只轮播最后一句，`-InteractCount` 不再能结算；拍通关结算用 `-GrantItems "boss_core" -GuideGroup 4 -DeliverItem`（真流程可参考 `Tests/_tmp/d029_menu_probe` / `Tests/_tmp/d028_layout_probe`）。D-031 组 0 共 4 句、组 1 共 5 句：`-Tutorial -InteractCount 3` 拍组 0 第 4 句，`-GuideGroup 1 -InteractCount 2/4` 拍组 1 第 2/4 句。D-028 总览截图使用临时探针 `Tests/_tmp/d028_overview_probe`（隐藏 HUD/SpeechBubble 并使用 Level01 内置 OverviewCamera；不入 git）；其余临时探针/位姿见 TECH_SPEC §10。**D-032 的 5 张截图由真实窗口探针 `Tests/_tmp/d032_growth_probe` 拍摄（命令见 TECH_SPEC §10；`--grow-plots` 现在只推进时间，不会自动浇水/清虫，未浇水作物会停在 GROWING）**。
15 个测试：`m1_movement` / `m2_growth` / `m2_plot` / `m3_combat` / `m3_economy` / `m3_coplant` / `m3_loop` / `m4_ritual` / `m4_boss` / `m4_result` / `m5_run_flow` / `m5_tutorial` / `m5_inventory` / `m5_hud` / `arch_layers`（D-035 适配，文件数不变；D-035 只改提示断言）。

## 技术亮点

- **成长硬暂停与 Ladybug 害虫视觉（D-032）**：`CropGrowth.tick()` 的 GROWING 分支只在「水达标且无虫」时推进 `growth_elapsed`，否则冻结并返回；`get_state_label()` 四态（`缺水暂停`/`虫害暂停`/`缺水+虫害暂停`/`成长中`），`is_growth_paused()` 同判定；发芽/成熟窗口/预警/怪物/Boss 时间线、care/价格/生长/水冷/虫率全部不变；旧 `water_penalty_applied` 与 ×1.5 兜底删除。`PestVisual.gd`（纯视觉、无碰撞）在 `Visual` 下安全加载 `Ladybug.glb`（CC-BY 3.0），合并可见 MeshInstance3D AABB 最长边归一到 0.30m、三轴居中，旧红球 `Visual/Body` 仅作 fallback；`Pest.gd` 逻辑/HP/碰撞/绕圈/受击回调不变；Credits 20 条（第 20 Ladybug）。
- **游戏外壳与音频总线（D-029）**：`MainMenu` 为项目主场景（layer 40、`main_menu` 组，开始游戏→Level01）；`PauseMenu`（layer 40、`pause_menu` 组、`PROCESS_MODE_ALWAYS`）以 `Level01/PauseMenu` 实例存在；共享 `SettingsPanel`/`ControlsPanel`/`CreditsPanel` 默认隐藏、暂停中继承 ALWAYS 可交互；`GameSettings` 自动加载（`user://settings.cfg`，三路音量 + 全屏，headless 安全）与 Master/Music/SFX 总线；`Sfx` 播放器全部走 SFX；PlayerController 的临时 ESC 鼠标切换分支删除；DevTools 增加 `--keep-menu`/`--open-menu` 与主菜单等待（不计数、不覆盖、不报错；Level01 ready 后才应用覆盖），旧 `--shot` 帧语义保持。制作名单在 D-029 显示 18 条；D-030 起 19 条（新增 Antler）；**D-032 起显示 CREDITS.md 全部 20 条必须展示署名（新增 Ladybug）**。
- **5 格实体物品栏 + 霸主核心（D-025/D-026）**：`RunState` 统一物品模型（15 个 item_id、槽位字典、`inventory_changed` / `mushroom_delivered` 信号、自动选槽、满格/步枪核心/可重复购买规则）；HUD 5 格 + 左下 `ItemInfo` + 新操作行由 `inventory_changed` 信号驱动，暂停中购买也即时刷新；全部 HUD 控件 `mouse_filter=IGNORE`。D-026 新增 `boss_core`（第 15 项，通关任务物品；击败掉落→E 拾取→F 交付→直接结算；不折金币、不进商店）。
- **3D 微缩图标（D-024/D-025/D-026）**：`Scripts/ui/ItemIcon3D.gd` 用透明 SubViewport + 正交 Camera3D + 灯光渲染 15 个 item_id 的静态缩略图（全部为模型路径；四个新模型 Mushrooms/Gem/GemGreen/Jewel；fallback 符号 菇/核/强/霸核 仅模型缺失时显示），`UPDATE_ONCE` 只渲染一次；空槽释放、同槽换物复用、每槽最多 1 个、全 HUD 最多 5 个 SubViewport；模型缺失安全回退；新素材按 AABB 自动归一。
- **地面掉落物 `ItemPickup` 与全物品手持（D-025/D-026）**：Q 丢弃生成完整数据（value/ammo）的 3D 掉落物，E 拾取保留数据；15 种 3D 视觉全部来自 GLB（蘑菇/基础核心/强化核心/霸主核心用四件新素材），模型缺失/未知安全回退；不吸附/不消失/不阻挡；核心/蘑菇 E 拾取并满格保留。`ViewModel` 将 15 个 item_id 全部映射到第一人称模型（11 个非工具物品动态 AABB 归一，空槽/未知/缺失隐藏，纯视觉只读 `RunState`）。
- **D-029 真实窗口探针**：`Tests/_tmp/d029_menu_probe`（不入 git，持久根驱动 + 真实鼠标/键盘）在 1280×720 / 1920×1080 各验证 **89 checks / 0 failed**：MainMenu 标题/按钮/真实点击开始→Level01 可移动、ESC 开/关暂停与继续按钮、三路音量真实滑条/AudioServer 一致性、全屏开/关、恢复默认、操作说明 12 行、制作名单 18 条必须展示署名（D-029 当时；D-030 起 19 条）、子面板 ESC 优先级、ShopPanel/失败面板 ESC 优先级、R 重开、暂停→返回主菜单、5 图标/5 SubViewport `UPDATE_ONCE`、FPS/draw calls/primitives/粒子预算；perf 1280×720 avg_fps 322.6 / Engine fps 107 / draw_calls 130 / primitives 23506；1920×1080 avg_fps 326.1 / Engine fps 115 / draw_calls 130 / primitives 24082；活动粒子 0；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **D-032 真实窗口探针**：`Tests/_tmp/d032_growth_probe`（不入 git；真实窗口 + 真实 Level01/HUD/Plot01–04/Pest/PauseMenu/CreditsPanel；真实按键选种子/喷壶/肥料、真实左键种植/浇水/套种/施肥、真实 E；真实 ESC 与鼠标点制作名单）在 1280×720 / 1920×1080 各 **118 checks / 0 failed**：缺水/虫害/双条件三种暂停标签与冻结（≥2s）、发芽照常、浇水后 5.0s 成熟、清完害虫从冻结进度成熟、真实 E 不收获/不消耗、暂停中套种/施肥正常、浇水冷却照常走、HUD Prompt 与 CropInfo 同步显示（混种最长文案 1280×720 不截断/不溢出/不重叠）、Ladybug 模型/缺失回退/重建、Credits 20 条滚动到第 20 条；perf 1280×720 avg_fps 298.9 / Engine fps 116 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 300.2 / Engine fps 102 / draw_calls 115 / primitives 6250；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **D-028 真实窗口探针（历史标注；D-029 后总断言 8993）**：`Tests/_tmp/d028_layout_probe`（不入 git）在真实 1280×720 / 1920×1080 窗口验证 **各 146 checks / 0 failed**：九处最终坐标/CoverA–F 缺失/CoverG/BossPlot plot_id 源断言、开局蘑菇 3 朵不卡障碍、ShopTerminal 新位置模型/实际 180°/AABB/碰撞、新位置真实 E 打开 9 项面板/ESC、阿豆组 0 气泡、Boss 全程、旧功能回归、性能/5 图标 5 SubViewport `UPDATE_ONCE`；perf avg_fps 300.0 / Engine fps 102–136 / draw_calls 113–115 / primitives 5034 / 活动粒子 0；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **D-026 / D-027 真实窗口探针（历史标注）**：`Tests/_tmp/d026_window_probe` 各 121 checks / 0 failed；`Tests/_tmp/d027_shop_probe` 各 29 checks / 0 failed（D-027 当时样例；其旧位置/朝向由 D-028 取代）。
- **Headless 测试矩阵**：15 个测试全部 CLI 运行、退出码即 CI 信号；`check` + 全量测试当前 **15/15 PASS、断言 10011、0 FAIL**（分项见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md) §8；m2_growth 198、m2_plot 309、m3_combat 148、m3_coplant 510、m3_loop 226、m4_boss 324、m5_run_flow 223、m5_tutorial 1859、m5_inventory 1962、m5_hud 2521、arch_layers 993）；4.8 环境噪声白名单化，其余任何 ERROR 一律 FAIL；`m5_tutorial_test` 逐行扫描 9 份现行文档与生产脚本，旧称只允许出现在带 `D-025`/`D-026`/`D-027`/`D-028`/`D-029`/`D-030`/`D-031`/`D-032`/`D-033`/`D-034`/`D-035`/`历史标注` 的行。
- **三层拆分（D-008）**：逻辑根 / Visual 子场景（无碰撞）/ 碰撞与锚点；逻辑只发信号，`VisualController` 驱动视觉音频；`arch_layers_test` 守卫结构、朝向、GuideNPC/BossPlot/CorePickup/ItemPickup/Mushroom/ShopTerminal 新契约、ViewModel 15 配置实切、HUD/ItemIcon3D 15 配置与 `SpeechBubble` 非实体纯展示 UI（当前 930 断言，含 D-029 菜单/设置/音频/启动契约、D-030 Boss 招式/地刺 Antler/HUD BossWarning/许可契约与 D-032 成长硬暂停/PestVisual Ladybug/fallback/Credits 20 契约）；模型运行时常量 `load` + 存在性检查 + 占位回退（干净 clone 无 Assets 也能启动）。
- **CLI-only 工作流**：不依赖 GUI 编辑器；`--log-file` + `cmd /c` 文件重定向 + `APPDATA` 重定向到 `.engine_data/`；headless 与 `--shot` 默认不自动显示气泡，`--tutorial` 强制，`--guide-group=<0..4>` 置阶段/解锁标记供截图；D-025 新增 `--grant-items`/`--select-slot`/`--drop-item`/`--deliver-item`（均仅带 `--shot` 生效）；D-026 起 `--grant-items` 支持 15 个 item_id（含 `boss_core`）；**D-029：`--shot` 默认自动从 MainMenu 旁路到 Level01，`--keep-menu` 保留主菜单，`--open-menu=pause|settings|controls|credits` 第 8 帧打开 PauseMenu/子面板**；**D-030：`--boss-telegraph` 仅支持 `charge|spikes|spores|quake`（slam 删除），`--boss-phase2` 走新转阶段（SHIFT/强化萝卜怪/新 toast）**；D-026 `--guide-group=4` 只置标记、不生成核心、不自动结算，`--deliver-item` 选中 `boss_core` 时走新 F 交付结算，`--result` 仍可调试直开。**D-032：`--grow-plots` 只推进时间，不自动浇水/清虫；未浇水作物会停在 GROWING（需真实照料或测试显式布置）**。
- **可追溯的素材与许可**：二进制素材**不进 git**（D-003），仓库只含代码 / 场景 / 数据 / 文档；第三方素材逐文件登记于 [CREDITS.md](Assets/Licenses/CREDITS.md)（只收 CC0 / 明确 CC-BY；D-025 新增医疗包/肥料两件 CC0，D-026 新增蘑菇/基础核心/强化核心/霸主核心四件，其中三件 CC-BY 必须署名、Gem Green CC0 礼节署名，D-027 接入 Vending Machine（J-Toastie，CC-BY 3.0）并登记必须署名；**D-029 起游戏内制作名单页面显示 CREDITS.md 全部必须展示署名；D-030 接入 Antler（Poly by Google，CC-BY 3.0，仅地刺视觉）使署名增至 19 条；D-032 接入 Ladybug（Poly by Google，CC-BY 3.0，仅害虫世界视觉；D-028 新美术永久取消的单项例外）使当前制作名单 20 条；旧 18/19 条计数仅历史**）。

## 历史决策沿革（D-015~D-028；被 D-026/D-027/D-028/D-029/D-030 或更早决策取代的部分仅作历史）

- 【历史标注｜D-025 已取代】D-022（2026-12-14）：曾在 Tab 打开只读物品栏（查看金币/种子/肥料/核心/蘑菇/装备）并在阿豆旁按 F 打开交付面板逐条勾选基础核心/强化核心/蘑菇、确认交付；旧 InventoryPanel 与旧交付入口已被 D-025 整体删除，改为 5 格实体物品栏 + F 直接交付；其最低价值消耗规则保留并并入步枪购买（消耗栏内价值最低基础核心）。
- 【历史标注｜D-025 已取代】D-024（2026-12-14）：曾把 HUD 改为底部 4 格工具快捷栏 + 右侧单槽种子栏 + 旧操作行（含 `Tab 物品栏`、`Q 切换种子`、`F 施肥/交付` 等），并新增 `ItemIcon3D` 与 6 视口上限；旧 HUD 节点/旧只读 API/旧操作行/旧截图已被 D-025 的 5 格 `ItemBar` + 左下 `ItemInfo` + 新操作行取代，`ItemIcon3D` 保留并扩为 14 配置（D-026 再扩为 15 配置）、5 视口上限，`BOTTOM_RESERVED=184` 保留；旧截图 6 张 `m3_d024_*` 保留为历史、不重拍。
- 【历史标注｜D-025 已取代】D-023 的旧交付入口与旧提示：曾由阿豆旁 F 打开交付面板（唯一交付入口）、HUD 提示含 `按 F 交付核心/蘑菇`；D-025 起改为 F 直接交付当前选中物品、提示统一为 `按 E 与阿豆对话 · 按 F 交付选中物品`（继续/结算同理），组 0→1 自动显示改由 `mushroom_delivered` 信号触发；气泡/自动首显/解锁继续有效；D-023/D-025 的“击败后回阿豆 E 最后一句→再按 E 结算”旧流程被 D-026 取代。
- 【历史标注｜D-026 已取代】D-025 的 14 个 item_id、mushroom/base_core/elite_core 空路径 2D Fallback、ItemPickup 蘑菇/核心内置造型、ViewModel 仅 4 工具且非工具隐藏、旧击败 toast 与“交付前 E 结算”组 4 提示均已由 D-026 更新（现行为 15 个 item_id、四个新模型 3D 图标、ItemPickup 15 项全部 GLB、ViewModel 全 15 项手持、新击败 toast 与“继续/结算”闸门）。
- 【历史标注｜D-027 已取代】D-025 Q13 与 D-026 的“Vending Machine 不接入、不写 CREDITS、原包留 `_inbox`”仅代表当时状态；D-027 已把 VendingMachine.glb 接入 `ShopTerminal` 并登记 CREDITS/署名（自动售货机 9 项/价格/解锁/碰撞/布局不变）。
- 【历史标注｜D-028 已取代】D-027 的 Level01 位置 `(2,0,12)`、`MODEL_YAW_DEGREES=-63.4`（朝出生点）及两张 `m3_d027_*` 截图所依据位置，均由 D-028 最终布局取代（ShopTerminal `(-5.269635,0,10.200746)`、`MODEL_YAW_DEGREES=180`、背靠飞船正面 -Z）；D-025/D-026/D-027 时代锁定的旧坐标断言由 D-028 基线取代；环境套件/HDRI 与新美术导入计划永久取消（D-028）。
- 【历史标注｜D-029 已取代/更新】此前现行文档中的 
- 【历史标注｜D-025 已取代】D-024 的 6 张验收截图（`m3_d024_hud_initial.png`、`m3_d024_hud_tools.png`、`m3_d024_hud_seeds.png`、`m3_d024_hud_seed_carrot.png`、`m3_d024_hud_1280.png`、`m3_d024_hud_bossbar.png`）与 D-023 的 9 张截图（`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`、`m3_d023_result.png`、`m3_d023_shop_locked.png`、`m3_d023_shop_pumpkin_unlocked.png`、`m3_d023_shop_boss_unlocked.png`）、D-021/D-022 截图保留在 `docs/images/` 作为历史；D-025 的 9 张 `m3_d025_*`、D-026 的 7 张 `m3_d026_*`、D-027 的 2 张 `m3_d027_*`、D-028 的 4 张 `m4_d028_*` 也保留为历史；**历史验收截图：D-032 的 5 张 `m5_d032_*`**（`m5_d032_water_paused.png`、`m5_d032_pest_paused.png`、`m5_d032_both_paused_1280.png`、`m5_d032_resumed_mature.png`、`m5_d032_credits_ladybug.png`）；**D-031 的 7 张 `m5_d031_*`**（`m5_d031_shop_texts.png`、`m5_d031_shop_texts_1280.png`、`m5_d031_dialogue_g0.png`、`m5_d031_dialogue_g1_water.png`、`m5_d031_dialogue_g1_pests.png`、`m5_d031_dialogue_g2.png`、`m5_d031_dialogue_g3.png`）、D-030 的 5 张 `m5_d030_*`、D-029 的 5 张 `m5_d029_*` 及更早截图保留为历史。
- D-015（武器链 草叉→手枪→步枪，删霰弹枪/肉瓜/瓜怪，蘑菇经济）、D-017（武器数值）、D-018（蘑菇刷新避障 + E 交互）、D-019（胡萝卜/南瓜/套种/强化萝卜怪/强化核心/品质公式；数值不变）、D-020（模型朝向）、D-021（阿豆/坠毁飞船/接管交付）与 D-023（气泡/解锁/延后结算）的其余规则仍有效，详见 [docs/DECISIONS.md](docs/DECISIONS.md) 与 [docs/HANDOFF.md](docs/HANDOFF.md)。

## 文档与目录

| 路径 | 内容 |
|---|---|
| `docs/VS_PLAN.md` | 定位与红线、里程碑验收、M1 移植映射表、D-025~D-036 验收摘要、M6 发布与风险对策 |
| `docs/TECH_SPEC.md` | 引擎 / 目录 / 编码 / CLI 契约 / 测试矩阵 / 白名单 / DevTools 参数 / 截图清单 / 构建与 M6 发布包 / D-035 源码许可与提示价修复 / D-036 v1.0.1-demo 发布 |
| `docs/DECISIONS.md` | 关键决策 D-001 ~ D-036（D-019 植物/数值；D-025 物品栏与交互；D-026 霸主核心；D-027 自动售货机；D-028 最终布局/环境套件与 HDRI 永久取消；D-029 游戏外壳/音频总线；D-030 Boss 招式重做/Antler；D-031 商店文本与阿豆台词；D-032 成长硬暂停/Ladybug/Credits 20；D-033 肥料与商店/核心落点；D-034 M5 缩减范围收口 + M6 作品集打包/发布；**D-035 源码许可 All rights reserved + 已施肥胡萝卜提示价修复**；**D-036 v1.0.1-demo 发布**） |
| `docs/ASSET_LIST.md` | 素材到货状态 / 来源 / 许可 / 下载清单（D-026 新增蘑菇/Gem/GemGreen/Jewel；D-027 接入 Vending Machine；D-028 环境套件/HDRI 永久取消；D-030 接入 Antler；D-032 接入 Ladybug 并登记 Credits 第 20 条；D-034 无新素材；**D-035 源码许可 All rights reserved**；**D-036 v1.0.1-demo 无新素材**；占位音频为最终版本，Music 留空） |
| `docs/HANDOFF.md` | 现状快照（2026-12-16，D-036 后；给下一位执行 AI 的交接） |
| `docs/NEXT_SESSION_PROMPT.md` | 可直接粘贴给新会话的完整启动上下文（D-036 后） |
| `docs/ARCH_LAYERS.md` | 三层拆分架构契约（逻辑 / Visual / 碰撞，D-008）与迁移状态、UI 说明（D-029：MainMenu/PauseMenu/共享面板、layer/process_mode/组、GameSettings、Master/Music/SFX 总线；D-028：ShopTerminal 位置/朝向 180°；D-030：Boss 招式/视觉新信号、BossVisual Antler/红圈/震地红区、HUD BossWarning；D-031：`ShopPanel` 价格展示字段、`TutorialDialogue` 5 组 16 句数据说明；**D-032：PestVisual（Ladybug 加载/AABB 0.30m 三轴居中/旧红球 fallback）、Pest 逻辑/碰撞不变、Credits 20**） |
| `docs/ART_BIBLE.md` / `docs/ART_PIPELINE.md` | 已冻结风格（路线 B）与资产管线 / 实测数据 |
| `docs/ENVIRONMENT_SLOTS.md` | 历史环境美术插槽说明（**D-028 永久取消环境套件/HDRI**；`LevelArtRoot.tscn` 保留但未使用/未实例化） |
| `docs/audits/` | 独立验证报告（历史）：`M0_AUDIT.md` · `M1_AUDIT.md` |
| [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md) | 第三方素材许可清单（逐文件 + 必须展示的署名；D-027 新增 Vending Machine（CC-BY 3.0）并更新“必须展示的署名”；含 D-026 的 Mushrooms/Gem/GemGreen/Jewel 与 Astronaut/Spaceship/两条 Pumpkin）；**D-029 游戏内制作名单显示必须展示署名；D-030 登记 Antler（Poly by Google，CC-BY 3.0，必须署名）增至 19 条；D-032 登记 Ladybug（Poly by Google，CC-BY 3.0，必须署名）增至 20 条，当前制作名单 20 条** |
| `Scripts/autoload/RunState.gd` | 单局状态（D-026：5 格物品栏 / 15 个 item_id / 9 项商品 / `inventory_changed` / `mushroom_delivered` / `deliver_selected_item()` / `buy_item` 等；boss_core 为通关任务物品；**D-031：9 项 `desc` 更新，仅 `rifle` 增加可选 `price_text`**） |
| `Scripts/autoload/GameSettings.gd` · `default_bus_layout.tres` | **D-029** 玩家配置（`user://settings.cfg`：三路音量 + 全屏；headless 安全；非存档）+ Master/Music/SFX 三条音频总线（无效果器）；Sfx 走 SFX，Music 留空 |
| `Scenes/UI/MainMenu.tscn` · `PauseMenu.tscn` · `Scripts/ui/MainMenu.gd` · `PauseMenu.gd` | **D-029** 主菜单（主场景、layer 40、`main_menu`、开始游戏→Level01；`--shot` 旁路与 `--keep-menu`）与暂停菜单（Layer 40、ALWAYS、ESC 优先级、继续/返回主菜单/退出）；`Level01/PauseMenu` 实例 |
| `Scenes/UI/{SettingsPanel,ControlsPanel,CreditsPanel}.tscn` · 对应脚本 | **D-029** 共享设置/操作说明/制作名单面板（默认隐藏、mouse_filter STOP、暂停中可交互、不自行暂停/改鼠标；ESC 由父菜单处理）；制作名单含 CREDITS.md **20 条**（D-032 起，第 19 Antler、第 20 Ladybug；D-030 时为 19 条；D-029 时为 18 条） |
| `Scripts/systems/CropGrowth.gd` | 纯逻辑作物状态机（D-019；**D-032：GROWING 仅在水达标且无虫时推进；`is_growth_paused()`；标签 缺水暂停/虫害暂停/缺水+虫害暂停/成长中；删除 `water_penalty_applied` 与 ×1.5 兜底；care 公式与全部数值不变**） |
| `Scripts/view/PestVisual.gd` · `Scenes/Props/Pest.tscn` · `Scripts/world/Pest.gd` | **D-032** 害虫视觉层（纯视觉、无碰撞）：`Visual` 挂 `PestVisual.gd` 安全加载 Ladybug.glb，合并可见 AABB 最长边归一 0.30m、三轴居中；正常模式 `Visual/Model`、隐藏 `Visual/Body`；缺失回退旧红球并可重建；`Pest.gd` 逻辑/HP 5/绕圈/瞄准/碰撞（Area3D layer 2，SphereShape3D 0.18）不变 |
| `Scripts/systems/TutorialDialogue.gd` | 阿豆 5 组气泡台词数据（D-023；**D-031：5 组 16 句、4/5/3/3/1；组 0 4 句、组 1 5 句**；`GROUP_NAMES` / `GROUP_LINES`；测试锁组结构/触发/关键短语） |
| `Scripts/ui/SpeechBubble.gd` · `Scenes/UI/SpeechBubble.tscn` | 阿豆 2D 头顶气泡（纯展示 UI；D-023；`BOTTOM_RESERVED=184`） |
| `Scripts/ui/HUD.gd` · `Scenes/UI/HUD.tscn` | HUD（D-025：5 格 `ItemBar/ItemSlot1..5` + `Number`/`SeedBadge`/`Icon`、左下 `ItemInfo`、操作行 `Controls`；HP 左上、Debug F3；核心/蘑菇/肥料等不再有独立栏位）；**D-030 新增 `Root/BossWarning` 屏幕中间字幕（`show_boss_warning`/`clear_boss_warning`、delta 计时、默认隐藏、mouse_filter=IGNORE、逻辑矩形 96..1056 × 224..278）** |
| `Scripts/ui/ItemIcon3D.gd` | 3D 微缩图标控件（D-024；D-026 15 配置全部模型路径，纯代码单文件无独立 `.tscn`；透明 SubViewport 单次渲染 + 懒加载 + `Fallback` 占位） |
| `Scripts/ui/ShopPanel.gd` · `Scenes/UI/ShopPanel.tscn` | 自动售货机面板（D-025：9 项动态构建；锁定灰显 + 解锁提示；`open()` 仅 visible/paused 拒绝；无旧物品栏互斥；9 项无滚动；**D-031：`_item_text` 优先使用可选 `price_text` 展示价格，否则 `N 金`；步枪逐字 `步枪    300金且物品栏内至少有一个基础核心    —  我建议最终boss前带上这个`**） |
| `Scripts/world/GuideNPC.gd` · `Scenes/Props/GuideNPC.tscn` | NPC 阿豆（E 气泡翻页 / F 金币交付 / D-026 F 交付霸主核心立即结算 / 头顶「!」/ 首次自动显示 / `BubbleAnchor`；D-023/D-025/D-026） |
| `Scripts/world/ItemPickup.gd` · `Scenes/Props/ItemPickup.tscn` | 地面掉落物实体（D-026；Q 丢弃、E 拾回、保留 value/ammo、15 种 GLB 3D 视觉；无碰撞） |
| `Scripts/world/ShopTerminal.gd` · `Scenes/Props/ShopTerminal.tscn` | 自动售货机终端（D-027 接入 VendingMachine.glb → `Visual/Model`，高度归一 2.0m、底部贴地；**D-028：位置 `(-5.269635,0,10.200746)`，`MODEL_YAW_DEGREES=180`，背靠飞船、正面朝 -Z**；模型缺失回退旧黄盒；`Body/Shape` 碰撞与 E 打开面板不变） |
| `Scenes/Props/CrashedShip.tscn` · `Scenes/Props/Visual/GuideNPCVisual.tscn` | 坠毁飞船「瓜豆号」/ 阿豆视觉（运行时加载模型 + 占位回退） |
| `Scenes/` `Scripts/` `Resources/` | 场景、GDScript、作物数据 `.tres`（`carrot.tres` / `pumpkin.tres`） |
| `Assets/` | 美术 / 音频 / 许可；二进制仅本地保留（D-003），`_inbox/` 为原始素材包；D-026 新增 `Assets/Models/Items/{Mushroom/Mushrooms.glb,BaseCore/Gem.glb,EliteCore/GemGreen.glb,BossCore/Jewel.glb}`；**D-027 新增 `Assets/Models/Props/VendingMachine/VendingMachine.glb`**；**D-030 新增 `Assets/Models/Props/Antler/Antler.glb`（本地，不入 git；原包 `_inbox/Antler by Poly by Google - bZJwq9J1glX.glb`）**；**D-032 新增 `Assets/Models/Props/Pest/Ladybug.glb`（本地，不入 git；原包 `_inbox/Ladybug by Poly by Google - 0k_YwE0g_C9.glb`）** |
| `Tests/` | 15 个 headless 测试（D-035 修复断言，D-036 仅新增历史标记；`m5_hud`/`m5_inventory`/`m5_tutorial`/`arch_layers` 等；m2_growth 198、m2_plot 309、m3_combat 148、m3_coplant 510、m4_boss 324、m5_run_flow 223、m5_tutorial 1859、m5_inventory 1962、m5_hud 2521、arch_layers 993 断言；总 10011）；`Tests/_tmp/` 为临时输出（gitignore） |
| [LICENSE](LICENSE) | 项目原创源码/场景/脚本/工具/文档的源码许可：**All rights reserved**（© 2026 Lemon-507，非开源）；第三方素材与 Godot 引擎许可不在本文件授权范围内 |
| `tools/` | `dev.ps1`（D-029：`-KeepMenu`/`-OpenMenu`）/ `build_exe.ps1` / 固定引擎 / 图标与探针脚本 |
| `docs/images/` | 验收截图与展示素材：**M6 `m6_gameplay.gif`**（960×540、约 34 秒、真实游戏录制）、**D-033 的 5 张 `m5_d033_*`**（当前玩法截图）、D-032 的 5 张 `m5_d032_*`、D-031 的 7 张 `m5_d031_*`、D-030 的 5 张 `m5_d030_*`、D-029 的 5 张 `m5_d029_*`、D-028 及更早截图保留为历史 |

## 许可与致谢

- **第三方素材**（详见 [CREDITS.md](Assets/Licenses/CREDITS.md)）：
  - CC-BY 3.0（必须署名）：Carrot（Poly by Google）、Assault Rifle（Zsky）、Pitchfork（Poly by Google）、Water Can（Zoe XR）、**Gem（Poly by Google，基础核心）**、**Jewel（Zsky，霸主核心）**、**Mushrooms（Danni Bittman，蘑菇）**、**Vending Machine（J-Toastie，自动售货机）**、**Antler（Poly by Google，地刺）**、**Ladybug（Poly by Google，害虫）**；
  - Public domain / CC0（礼节性署名）：Pistol（Quaternius）、Carrot Character（Polygonal Mind）、Pumpkin（CreativeTrio，霸主南瓜）、Pumpkin（Quaternius，普通南瓜）、Astronaut（Quaternius，阿豆）、Spaceship（Quaternius，瓜豆号）、**Gem Green（Quaternius，强化核心）**、**First Aid Kit（Quaternius，医疗包）**、**Bag Open（Quaternius，肥料）**；Kenney Particle Pack / Voiceover Pack: Fighter（CC0）。
  - 礼节性署名：`First Aid Kit by Quaternius via Poly Pizza — https://poly.pizza/m/wP00rePSRD`；`Bag Open by Quaternius via Poly Pizza — https://poly.pizza/m/rJuZexcuhU`（Public domain / CC0）。
  - D-026 必须展示的署名（原样）：
    > Gem by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/09p9-Mnp4Sc)
    >
    > Jewel by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/KfOELiDp7l)
    >
    > Mushrooms by Danni Bittman [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/f35tumnmt3N)
    >
    > Gem Green by Quaternius (https://poly.pizza/m/kbgiCMzdxg)（Public domain / CC0；强化核心）
  - D-027 必须展示的署名（原样）：
    > Vending Machine by J-Toastie [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/ZhziWexNWk)
  - D-030 必须展示的署名（原样；CC-BY 3.0，必须署名）：
    > Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/bZJwq9J1glX)
  - D-032 必须展示的署名（原样；CC-BY 3.0，必须署名；SOURCE.txt 第 12 行 CC-BY 段）：
    > Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)
  - **D-029（历史标注）**：游戏内「制作名单」页面接入 [CREDITS.md](Assets/Licenses/CREDITS.md) 必须展示署名，D-029 当时为 18 条且无新素材登记；**D-030 起增至 19 条**（新增 Antler：Poly by Google，CC-BY 3.0；`Assets/Models/Props/Antler/Antler.glb`，仅地刺视觉，本地不入 git，原包留 `_inbox`）；**D-032 起增至 20 条**（新增 Ladybug：Poly by Google，CC-BY 3.0；`Assets/Models/Props/Pest/Ladybug.glb`，害虫世界视觉，本地不入 git，原包留 `_inbox`；D-028 新美术永久取消的单项例外），当前 `CREDITS_HEADER` = `素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）`；D-034 定稿：4 个占位 SFX 为最终音频，Music 留空。
  - `Vending Machine by J-Toastie`（CC-BY 3.0）已于 D-027 接入 `ShopTerminal` 并登记 CREDITS；`_inbox` 当前无已下载未使用候选（详见 [docs/ASSET_LIST.md](docs/ASSET_LIST.md) §0/§3）。
- **源码许可**：**All rights reserved**（非开源许可；Copyright © 2026 Lemon-507；见 [LICENSE](LICENSE)）。仓库公开仅用于作品集展示；第三方素材仍按 [CREDITS.md](Assets/Licenses/CREDITS.md) 各自许可，Godot 引擎按 `GODOT_LICENSE.txt` 的 MIT 许可。
- **引擎**：Godot Engine 4.8（MIT）；完整引擎许可随发布包提供（`GODOT_LICENSE.txt`），引擎本体与导出模板不随仓库分发。
