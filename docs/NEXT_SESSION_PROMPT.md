# 新会话启动提示词（直接复制粘贴给下一个会话）

> 项目：**Sow Melons, Reap Beans!** — 作品集/求职展示用 1 关垂直切片（Godot 4.8，Windows）。
> 工作区（唯一可写根）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`。
> 工作方式：全部走 CLI，**不打开 GUI 编辑器**。历史审计 `docs/audits/*` 与 `docs/DECISIONS.md` 旧条目原文不改。
> 更新：2026-12-15（D-029 后；D-029 = M5 游戏外壳：MainMenu 主场景、ESC PauseMenu、设置/操作说明/制作名单、Master/Music/SFX 音频总线与 GameSettings；M4 按缩减范围关闭，光照/雾/后处理跳过）。旧 D-025 阶段 4“击败后回阿豆 E→再 E 结算”已被 D-026 取代；D-025 Q13/D-026 的“Vending Machine 不接入”已被 D-027 取代；D-027 的旧位置/朝向已由 D-028 取代；旧的“MainMenu/PauseMenu 未做/待 M5”“M4 未开始/光照雾后处理待做”已由 D-029 取代（均历史标注）。D-027 已提交（`e00f16e`/`b34868e`/`7bd12f8`）、D-028 已提交（`7025af0`/`bec0ca4`/`f6cee95`）。

## 第一步：先读这些文件（按顺序）

1. `docs/HANDOFF.md`（现状快照，2026-12-15 D-029 后）
2. `docs/VS_PLAN.md`（里程碑/范围/当前状态/D-029 验收摘要）
3. `README.md`（15 物品、D-026 通关流程、D-027/D-028 自动售货机与最终布局、D-029 游戏外壳/音频/设置、键位、HUD、许可、截图、测试数）
4. `docs/DECISIONS.md`（D-001~D-029；重点：D-003 二进制不入 git、D-008 三层拆分、D-009 主场景由用户亲手设计、D-013 风格冻结、D-015 玩法改版、D-017 武器调参、D-018 蘑菇、D-019 植物改版、D-020 朝向、D-021 阿豆、D-023 气泡/解锁、D-024 HUD、D-025 五格物品栏、D-026 新素材/霸主核心通关、D-027 自动售货机外观、D-028 最终布局/环境套件永久取消、D-029 游戏外壳/音频总线/M4 缩减关闭）
5. `docs/ARCH_LAYERS.md`、`docs/ART_BIBLE.md`、`docs/ART_PIPELINE.md`、`docs/TECH_SPEC.md`
6. `docs/ASSET_LIST.md`（到货状态；D-026 新增 Mushrooms/Gem/GemGreen/Jewel，D-027 接入 Vending Machine，D-028 环境套件/HDRI 永久取消，D-029 无新素材）、`docs/ENVIRONMENT_SLOTS.md`（D-028 历史/永久取消说明）
7. `Assets/Licenses/CREDITS.md`（D-026 四行新素材 + D-027 Vending Machine 登记与必须展示的署名；D-029 起游戏内制作名单展示全部 18 条）
8. `docs/DECISIONS.md` D-029、本页与 README 的 D-029 段为当前权威；D-027/D-028 条目保留其历史原文。

也可以在当前会话里直接向用户询问不确定项，不要凭猜测改规则或登记许可。

## 当前基线（2026-12-15，D-029 后）

- `powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`：**PASS（0 project errors、1 条证书白名单噪声）**（主场景现为 MainMenu，headless 跑 60 帧）。
- 全量 15 测试：**15/15 PASS、断言总数 8993、0 FAIL**。分项：m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=111、m4_boss=49、m4_result=68、m5_run_flow=220、m5_tutorial=1802、m5_inventory=1927、m5_hud=2478、arch_layers=675。
- **D-029 真实窗口探针** `Tests/_tmp/d029_menu_probe`（本地、不入 git，持久根驱动 + 真实鼠标/键盘）：**1280×720 与 1920×1080 各 89 checks / 0 failed**（MainMenu→点击开始→Level01 可移动、ESC 暂停/继续、设置滑条/全屏/恢复默认、操作说明 12 行、制作名单 18 条、子面板/ShopPanel/失败面板 ESC 优先级、R 重开、暂停→返回主菜单、5 图标 `UPDATE_ONCE`、性能）；日志仅证书噪声、0 SCRIPT ERROR。perf：1280 avg_fps 322.6 / Engine fps 107 / draw_calls 130 / primitives 23506；1920 avg_fps 326.1 / Engine fps 115 / draw_calls 130 / primitives 24082；活动粒子 0。
- 布局基线探针：D-028 `Tests/_tmp/d028_layout_probe` 各 146 checks/0 failed（最终坐标/Cover/售货机朝向/开局蘑菇/Boss 全程；仍为布局证据）；历史：D-027 各 29、D-026 各 121。
- 验收截图（当前）：`docs/images/` 的 `m5_d029_main_menu.png`、`m5_d029_pause_menu.png`、`m5_d029_settings.png`、`m5_d029_controls.png`、`m5_d029_credits.png`（5 张，1920×1080）；旧 `m4_d028_*`、`m3_d027_*`、`m3_d026_*`、`m3_d025_*` 等保留历史、不重拍。
- 缓存/临时：`Tests/_tmp/`、`logs/`、`Assets/**`、`tools/engine/`、`.engine_data/` 都 gitignore；`Assets/Licenses/**` 入库。
- GitHub：D-025 基线 `26d9f89`、D-026（`3c81cf4`/`292b094`/`8be218e`）、D-027（`e00f16e`/`b34868e`/`7bd12f8`）、D-028（`7025af0`/`bec0ca4`/`f6cee95`）与 D-029 三个提交均留在本地、未从本环境推送（认证失败，用户稍后自行处理），默认不推送，除非用户明确指示。**禁止 force push / 改写历史。**

## D-028 最终布局与工作区约束

- **最终 Level01 布局（用户亲手设计，D-028）**：删除 `Geometry/CoverA`–`CoverF`，只保留 `CoverG (-3,0.3,11)`；`Player (0,1.05,13)`（初始 yaw 0，朝 -Z）、`Plot01 (-10,0,-3)`、`Plot02 (-6,0,-3)`、`Plot03 (-10,0,1)`、`Plot04 (-6,0,1)`、`BossPlot (4.8138185,0,0)`、`CrashedShip (-5.8,0,13)`、`GuideNPC (-1.8,0,11.9)`、`ShopTerminal (-5.269635,0,10.200746)`；四墙、`PlatformA/B`、`StepA/B` 不变。
- **售货机朝向**：`ShopTerminal.gd` 的 `MODEL_YAW_DEGREES := 180.0`；背靠飞船、正面朝世界 **-Z**（与玩家初始朝向一致），不自动面向玩家/出生点。D-027 的 -63.4° 与旧位置 `(2,0,12)` 仅历史，不要改回。
- **BossPlot plot_id**：`Level01/Props/BossPlot` 场景补回 `plot_id = "boss"`；`BossPlot.gd` 未导出该属性（未改脚本），测试按 Level01.tscn 节点块源断言。不要擅自把它改成脚本属性或改别的节点。
- **环境套件永久取消**：以后都不加环境套件，同时取消 HDRI、不导入新美术素材（永久，不是暂缓）；只用现有灰盒物块和已接入 Prop；`Scenes/World/LevelArtRoot.tscn` 保留为未使用历史文件、不实例化；`_inbox` 不再导入环境/新美术素材。
- **project.godot**：编辑器重排 InputEventKey 仅是格式噪声，已 `git restore`，不得提交；Level01.tscn 保留编辑器写入的 `uid` 与每节点 `unique_id`，不重排整个场景。
- **未变**：D-019/D-025/D-026/D-027 玩法、数值、15 item_id、霸主核心流程、商店 9 项、HUD、碰撞语义、交互距离、键位、提示、素材/许可；测试文件仍 15 个、不增不删。

## D-029 游戏外壳 / 音频总线 / 启动旁路（2026-12-15）

- **M4 已关闭（缩减范围）**：D-028 布局保留；**光照/雾/后处理跳过、不做**；环境套件/HDRI/新美术素材导入仍永久取消（D-028），不要恢复或下载；`LevelArtRoot.tscn` 不实例化。
- **主场景/启动**：`project.godot` `run/main_scene`=`res://Scenes/UI/MainMenu.tscn`；autoload 追加 `GameSettings`；正常启动显示真实 MainMenu（鼠标可见）；开始游戏→`RunState.reset_run()`→`paused=false`→Level01；由 Player 捕获鼠标。`PauseMenu` 作为 `Level01` 根下实例（CanvasLayer layer 40、`pause_menu` 组、ALWAYS、初始隐藏）；`Level01.tscn` 不得再改其它节点/坐标。
- **新文件**：`Scenes/UI/{MainMenu,PauseMenu,SettingsPanel,ControlsPanel,CreditsPanel}.tscn` + `Scripts/ui/` 对应脚本；`Scripts/autoload/GameSettings.gd`；工程根 `default_bus_layout.tres`；新增 `.gd.uid` 入库；无新素材/字体。共享面板默认隐藏、`mouse_filter=STOP`、不暂停/不改鼠标/不处理 ESC；父菜单通过 opened/closed 隐藏/恢复标题与按钮。
- **ESC**：PauseMenu 可见→有子面板先关子面板，否则关菜单，均标记 handled；PauseMenu 不可见→树已暂停或存在可见 `shop_panel`/`result_panel` 时直接 return（它们自行处理），否则打开 PauseMenu 并标记。`PlayerController` 的临时 ESC 鼠标切换分支已删除；失败面板不可 ESC，通关/自动售货机面板 ESC 不变；子面板在暂停树中继承 ALWAYS 仍可交互。PauseMenu 的 `open()` 在已可见/已暂停/有可见自动售货机面板或结算面板时拒绝。
- **GameSettings/音频**：`GameSettings`（autoload）默认三路 1.0、fullscreen=false；`user://settings.cfg`（audio/display）是配置不是存档；API 固定；缺失/非法值回默认并 clamp；0 音量写 dB 用 0.0001 下限；headless 全屏只记录偏好。`default_bus_layout.tres`=Master(0)/Music(1)/SFX(2)，Music/SFX→Master，无效果器；Sfx 6 个池全部 `bus="SFX"`；Music 留空、不新增音频文件/正式素材/音乐播放器。测试/探针结束恢复默认并删除测试 settings.cfg。
- **DevTools/dev.ps1**：`--keep-menu`（-KeepMenu）保留 MainMenu、不应用开发覆盖，帧计数/截图照常；`--open-menu=<pause|settings|controls|credits>`（-OpenMenu）在 Level01 第 8 帧打开 PauseMenu + 子面板；未知值/无 pause_menu 时 WARNING；仅 `--shot` 生效。默认 `--shot`（无 `-Scene`）由真实 MainMenu 自动旁路到 Level01；等待期间不计数、不应用覆盖、不打印覆盖 ERROR，Level01 ready 后才应用并开始计数；MainMenu 自动换场景必须延后调用（直接 change_scene 会 remove_child busy）；`-Scene` 探针行为保持，`_apply_dev_overrides()` 仍可直接调用。`dev.ps1` 保持 UTF-8 BOM。
- **测试/截图**：15 个测试文件不增不删；当前 8993 断言、m5_run_flow 220、m5_tutorial 1802、m5_hud 2478、arch_layers 675；无被取代的旧断言。D-029 截图 5 张 `m5_d029_*` 已落盘；旧 `m4_d028_*` 等不重拍。D-029 探针需 `-KeepMenu` 并用 `-ShotFrames 590`（dev.ps1 固定 `--quit-after 600`）。真实主菜单截图/探针不能用默认 `--shot`（会旁路到 Level01）。

## 当前权威玩法（D-026 主体；D-028/D-029 未改玩法；未变数值沿用 D-019）

- **15 个 item_id**：`pitchfork` 草叉、`watering_can` 喷壶、`pistol` 手枪、`rifle` 步枪、`carrot_seed` 胡萝卜种子、`pumpkin_seed` 南瓜种子、`boss_seed` 霸主种子、`carrot` 胡萝卜、`pumpkin` 南瓜、`mushroom` 蘑菇、`base_core` 基础核心、`elite_core` 强化核心、`fertilizer` 肥料、`medkit` 医疗包、**`boss_core` 霸主核心（第 15 项，通关任务物品）**。
- **开局**：0 金、HP 100、5 格全空、selected=0、无任何工具/种子；自动售货机 9 项（草叉 20 / 喷壶 20 / 胡萝卜种子 20 / 南瓜种子 30（基础核心解锁）/ 霸主种子 250（强化核心解锁）/ 手枪 150 / 步枪 300（+ 消耗栏内 1 个基础核心）/ 肥料 10 / 医疗包 30）；**不出售 boss_core**。
- **键位**：WASD/Shift/Space 移动；E 交互/拾取/收获/阿豆气泡/自动售货机；左键使用选中物品；1–5 选格（空槽可选）；Q 丢弃；F 在阿豆旁交付；**ESC 暂停/关面板（D-029：Level01 内打开 PauseMenu；自动售货机/结算面板打开时由它们自己处理）**；R 重开；F3 调试；**Tab 已删除、无效果（D-025）**；无背包。
- **E**：阿豆气泡翻页（阶段 4 交付前只显示/轮播最后一句、**绝不结算**；结算打开过后才可 E 重开结算）、自动售货机、成熟收获、地面拾取（蘑菇/核心/霸主核心/ItemPickup）；E 不种植/不套种/不投喂/不推进仪式。
- **左键**：使用当前选中物品（草叉/手枪/步枪/喷壶/种子/霸主种子/强化核心/肥料/医疗包）；基础核心/作物/蘑菇提示用途；**霸主核心只 toast `霸主核心：带回阿豆（F）结算`**。
- **Q**：丢弃选中物品到前方可达地面 → `ItemPickup`（保留 value/ammo；15 类均可丢；boss_core 保存 -1/-1）；可 E 拾回；满格失败留地。
- **F**：阿豆 ≤2.8m 时——金币可交付物（基础/强化核心、蘑菇、胡萝卜、南瓜）直接交付换金币（不暂停/不改鼠标/不开面板）；**霸主核心**：先确认 ResultPanel 存在（缺失只 toast `结算面板未加载（场景缺少 ResultPanel）`、不消耗），移除核心（不折金币、不加金币、无金币 toast、不触发 `mushroom_delivered`、自动选下一非空槽）、标组 4 已读、收气泡、立即 `ResultPanel.open()` 直接通关；**不要求先看过最后一句**；不在范围/暂停/面板打开无动作。
- **击杀**：击败霸主南瓜 → `boss_defeated=true`、`run_active=false`、不打开 ResultPanel；生成**恰好 1 个** `boss_core` ItemPickup（value=-1/ammo=-1，靠玩家一侧可达地面）；新 toast 逐字 `霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付`；`guide_group` 进 4、「!」亮；交付前 E 读最后一句（`按 E 继续 ▸` / HUD `按 E 继续 · 按 F 交付选中物品`）；F 交付结算（`boss_result_shown=true`、暂停、鼠标可见、「!」熄灭、`has_unread_guide_content()` 立即 false，即使未聊过）；ESC 后 E 重看最后一句（`按 E 结算 ▸` / HUD `按 E 结算 · 按 F 交付选中物品`）→ 再 E 重开。
- **`!`**：`not guide_met` 或 当前组 > 已显示组 或 `boss_defeated and not boss_result_shown`；`boss_defeated and boss_result_shown` 时无条件熄灭。
- **霸主仪式**：选霸主种子左键 → 选喷壶左键 → 选肥料左键 → 选强化核心左键（只消耗选中那枚）→ 5s 破土 → HP 3000 两阶段 Boss；E 只提示；基础核心不能投喂；击败后走上面流程。
- **自动售货机解锁**：南瓜种子←首次获得基础核心；霸主种子←首次获得强化核心；永久（卖核心不重锁；reset 重锁）；9 项面板无 ScrollContainer。
- **作物/经济数值不变**：胡萝卜 10s 成熟、早收 45、缺肥/虫/品质公式照 D-019；南瓜 15s 成熟永不变异、品质 65–90；套种 20s 强化萝卜怪 HP200 掉强化核心（基础 300）；蘑菇 20 金、刷新 3 朵/8s/上限 6/避障；武器数值/换弹/弹药存槽位不变。

## HUD / 视觉（D-026/D-027/D-028；D-029 不改 HUD/素材，另加菜单外壳见上）

- **HUD**：layer 10；5 格 `ItemBar`（x=326..826、y=520..612）、左下 `ItemInfo`（16..316 × 510..604）、底部 `Controls`（逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`）、保留节点原位；全部 Control `mouse_filter=IGNORE`。`ItemInfo` 对 boss_core 为两行 `当前物品：霸主核心` / `带回阿豆（F）结算`。
- **ItemIcon3D**：15 配置、**全部为模型路径**（五个新模型在下文素材）；4 武器与 carrot/pumpkin 原配置不变；透明 256×256 SubViewport、正交 3/4 相机、`UPDATE_ONCE`、懒加载/空槽释放/同槽复用/最多 5 组件 5 视口；fallback 符号只在模型缺失/缺失 override/未知时出现；未知仍 `?`。
- **ViewModel**：`TOOL_MODELS` 15 个 item_id 全配置（4 工具/武器原配置不变，保留手枪 yaw=+90 守卫）；11 个非工具项动态 AABB `normalize`（0.10–0.19）+ yaw/pitch/roll + `center`/`target_center`、`recoil=false`；选中即切换，空槽/未知/资源缺失隐藏，同时只显示 1 个模型；纯视觉只读 `RunState`，不做手臂/使用动画；`tool_used` 后坐力只作用于手枪/步枪。
- **D-028 Level01 布局**：见上节。场景保留最终 Layout；`BossPlot.tscn`/根脚本未改；仅场景覆盖 `plot_id="boss"`；`LevelArtRoot.tscn` 不实例化。
- **自动售货机外观（D-027 接入；D-028 位置/朝向更新）**：`ShopTerminal.tscn` 移除旧黄色 Mesh/BoxMesh，`ShopTerminal.gd` 运行时加载 `Assets/Models/Props/VendingMachine/VendingMachine.glb`（J-Toastie，CC-BY 3.0）；AABB 高度归一 2.0m、底部 y=0、水平居中；正面局部 +Z 绕 Y **180°**（背靠飞船、正面朝 -Z）；`Body/Shape`（0.8×2.0×0.4、y=1、交互距离 2.5m）不变；模型缺失回退 `Visual/FallbackBox`（无碰撞）；提示 `自动售货机：按 E 打开（购买种子/武器/补给）`，E 仍打开 9 项面板；只读 `get_visual_mode()` / `get_model_path()` / `is_visual_fallback()` / `get_visual_node()`。当前模型常量/朝向由 `arch_layers_test` 锁定（675 断言，含 D-029 菜单/音频/设置契约）。
- **其他世界外观（D-026 回归）**：Mushroom.tscn 移除旧 Stem/Cap，运行时加载 Mushrooms.glb（约 0.42m）；CorePickup 基础=Gem.glb（约 0.32m）、强化=GemGreen.glb（约 0.416m，ELITE_SCALE=1.3）；ItemPickup 15 项全部 GLB；模型缺失安全回退。

## 素材与许可（D-026/D-027；D-028/D-029 无新素材、无新音频）

- `Mushrooms.glb`（Danni Bittman，**CC-BY 3.0**）、`Gem.glb`（Poly by Google，**CC-BY 3.0**）、`GemGreen.glb`（Quaternius，**CC0**，SOURCE 无 [CC-BY] 标记；保留礼节署名）、`Jewel.glb`（Zsky，**CC-BY 3.0**）已登记并接入；`VendingMachine.glb`（J-Toastie，**CC-BY 3.0**）已接入 `ShopTerminal` 并登记必须署名；`_inbox` 当前无未登记候选，原包保留。
- D-025 医疗包/肥料（FirstAidKit/FertilizerBag，CC0）保留；D-028 **不导入任何新美术素材**，不要联网下载、不要动 `_inbox` 未接入文件；若许可异常先报告用户、不要猜。
- 无新音效/粒子素材；拾取/交付沿用 Sfx；**D-029 仅搭建 Master/Music/SFX 总线和设置系统，Music 总线留空，正式音乐/音效素材仍未接入/未下载**（后续用户提供后再按许可/CREDITS 登记）；游戏内制作名单已显示 CREDITS.md 全部 18 条必须展示署名。

## DevTools / 测试 / 截图

- `dev.ps1` 命令：`check` / `run` / `shot` / `import` / `clean`。shot 参数：`-Scene -Frames -NoImport -Name -ShotFrames -Camera -PlayerPos -Pitch -Yaw -GrowPlots -Interact -InteractCount -UseTool -Harvest -DropItem -DeliverItem -Cores -BossSeed -Ritual -BossTelegraph -BossPhase2 -Result -Failure -Tutorial -GuideGroup -GrantTools -GrantSeeds -GrantItems -SelectSlot -KeepMenu -OpenMenu -Resolution`。
- D-026 调试语义：`--grant-items` 支持 15 个 item_id（`boss_core` 无 value 默认、-1/-1）；`--guide-group=4` 只置标记、不生成核心、不自动结算、E 不再能结算；`--deliver-item` 选中 boss_core 且阿豆旁时走 F 交付结算；`--result` 调试直开；全部仅带 `--shot` 生效。
- **D-029 菜单参数**：`--keep-menu`/`-KeepMenu` 保留 MainMenu（不应用开发覆盖，帧计数/截图照常）；`--open-menu=<pause|settings|controls|credits>`/`-OpenMenu` 在 Level01 第 8 帧打开 PauseMenu 与子面板，无 pause_menu/未知值 WARNING；默认 `--shot` 从真实 MainMenu 自动旁路到 Level01（等当前场景 ready 后才应用覆盖/计数，期间不报覆盖 ERROR）；`-Scene` 探针行为保持；`_apply_dev_overrides()` 可直接调用。
- 组 4 截图：交付前最后一句用 `-GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -Interact -Yaw 58`；结算用 `-GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -DeliverItem -Yaw 58`。
- **D-029 截图 5 张已落盘 `docs/images/`**：`m5_d029_main_menu.png`、`m5_d029_pause_menu.png`、`m5_d029_settings.png`、`m5_d029_controls.png`、`m5_d029_credits.png`；主菜单用 `-KeepMenu`，其余用 `-OpenMenu ...`，命令见 TECH_SPEC §10/HANDOFF。旧 `m4_d028_*` 4 张、`m3_d027_*` 等保留历史、不重拍。
- 15 个测试文件不新增/不删除；修改任何行为/测试后必须重算断言分项与总数（当前 **8993**；m5_run_flow 220、m5_tutorial 1802、m5_hud 2478、arch_layers 675），不得沿用旧数或为凑数保留旧断言。真实窗口探针 `Tests/_tmp/d029_menu_probe`（当前，各 89 checks/0 failed，两分辨率）以及布局基线 `d028_layout_probe`（各 146）、历史 `d027_shop_probe`/`d026_window_probe`（均不入 git）。
- 重要：`dev.ps1 shot` 的兜底 `--quit-after 600` 与探针 `-ShotFrames` 冲突；探针运行用 `-ShotFrames 590`，切勿设 600 以上，否则强制退出前不会保存截图（D-028 实测记入 HANDOFF）。

## 接下来该做什么（先问用户再动手）

1. **等待用户试玩 D-029 并反馈**：`dev.ps1 run` 后从 MainMenu 开始游戏、ESC 暂停/继续、设置（三路音量/全屏/恢复默认）、操作说明、制作名单、返回主菜单/退出；同轮复核 D-028 布局与售货机朝向、D-026/D-025/D-023/D-019 玩法与占位 SFX。不要擅自改数值。
2. **用户处理 GitHub 推送**：D-025 基线 `26d9f89`、D-026（`3c81cf4`/`292b094`/`8be218e`）、D-027（`e00f16e`/`b34868e`/`7bd12f8`）、D-028（`7025af0`/`bec0ca4`/`f6cee95`）与 D-029 三个提交均未从本环境推送；提醒用户认证后自行推送，不 force push。
3. **下一步决策编号 D-030**：等用户给出具体任务（试玩反馈修复 / M5 后续 / 推送后续）。D-028 后不要自行重摆 Level01；**M4 已按缩减范围关闭，光照/雾/后处理跳过；环境套件/HDRI/新美术导入永久取消**；正式音乐/音效素材必须等用户提供后再按许可登记/接入，不要自行下载。
4. **常见待办（非本次擅自开工）**：正式音乐/音效素材（Music 总线留空，用户提供后再接）；可选图标/手持/售货机 `TARGET_HEIGHT` 或朝向参数微调（需同步测试/文档，朝向当前锁定 180°，不要回改 -63.4）；阿豆台词用户可逐句改 `TutorialDialogue.gd`（当前 4 阶段 5 组未变）；NPC 动画待定；自动保留按钮以后再加；D-019 肥料（10 金/+15）仍待试玩调参。菜单字体/间距可调但必须保持节点名、18 条 Credits 与测试契约。

## 红线与工作方式

- 标题/project/exe/仓库目录名不变；不新增关卡/存档/联机/新武器/新作物/新数值；`boss_core` 只作通关任务物品（不折金币、不进自动售货机）；**不重摆 D-028 最终 Level01 布局、不改非目标节点/碰撞**；自动售货机已接入（D-027）且 D-028 锁定位置/180° 朝向；**环境套件/HDRI/新美术素材导入永久取消，LevelArtRoot.tscn 不实例化，不导入 `_inbox` 环境资源**；**D-029：MainMenu 为项目主场景、PauseMenu 保持 ESC 优先级与 process_mode ALWAYS、共享面板不自行暂停/改鼠标、HUD 操作行与 5 格布局不变、制作名单必须保持 CREDITS.md 18 条逐字；不新增正式音乐/音效素材（Music 留空），不把 settings.cfg 当存档**；不联网下载素材；`.ps1` UTF-8 with BOM、其它 UTF-8 无 BOM；`Assets/**` 二进制不入 git；三层架构/纯视觉 D-008；HUD layer 10、SpeechBubble layer 9、全部 HUD Control `mouse_filter=IGNORE`、5 格/ItemInfo/操作行位置不变；历史审计与 DECISIONS 旧条目原文不改；旧称只允许出现在旧 DECISIONS/历史标注/旧审计（现行文档被 `m5_tutorial_test` 扫描）；`BossPlot.gd` 不新增 plot_id 属性（场景覆盖值即可）。
- 修改前先读文件；未知/许可/规则异常先报告用户；不 force push、不改写历史；工作区唯一可写根是 `D:\GameDev\sow-melons-reap-beans`。
- 提交/汇报规范：先跑 `check` + 全量 15 测试 + 必要的真实窗口探针/截图；中文 commit；最终中文四问（做了什么/现在能玩/下一步/需要用户做什么），附最新断言分项与总数、探针 checks/failed、截图清单、提交哈希。
- 已知坑：F 距离判定不走 InteractionComponent；E 不推进仪式；满格保留（步枪购买特例）；自动选槽循环；boss_core 的 F 分支先查 ResultPanel 再移除核心；`has_unread_guide_content()` 结算后无条件熄灭；模型需 exists+load+回退；新素材原始 AABB 差异极大；`ShopTerminal` 旧 Mesh 已移除、正常视觉是运行时 `Visual/Model`、旧黄盒只作 fallback、`TARGET_HEIGHT`/`MODEL_YAW_DEGREES=180` 被 arch 测试锁定；`--shot` 抑制自动气泡、组 4 交前 E 只轮播；真实窗口探针注意 FPS 与 toast 计时/触发帧、`--quit-after 600` 与 `-ShotFrames` 冲突；headless 下 mouse_mode 不可靠；**D-029：MainMenu 自动旁路必须在 `_ready` 用延后 change_scene（直接调用可能 remove_child busy）；主菜单/暂停菜单等待时不计数、不覆盖、不报覆盖错误；PauseMenu 已暂停时拒绝 open；ESC 子面板优先并处理输入；三种共享面板打开不改变暂停/鼠标；GameSettings 默认会保存 settings.cfg，测试后恢复并删除；headless 全屏只记录偏好；真实窗口 `-OpenMenu` 需等场景/输入稳定（probe 已加 2 帧）；`ShotFrames=590` 上限；D-028/D-029 探针含临时文件，不入 git**。

## 常用命令

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_main_menu -Resolution "1920x1080" -KeepMenu -ShotFrames 60
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_pause_menu -Resolution "1920x1080" -OpenMenu pause -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_settings -Resolution "1920x1080" -OpenMenu settings -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_controls -Resolution "1920x1080" -OpenMenu controls -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_credits -Resolution "1920x1080" -OpenMenu credits -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_spawn_view -Resolution "1920x1080" -PlayerPos "0,1.05,14.5" -Yaw 55 -Pitch -8 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_shop_front -Resolution "1920x1080" -PlayerPos "-5.27,1.05,7.2" -Yaw 180 -Pitch -8 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_boss_arena -Resolution "1920x1080" -PlayerPos "4.81,1.05,4.5" -Yaw 0 -Pitch -15 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d028_overview_probe.tscn -Name m4_d028_layout_overview -Resolution "1920x1080" -ShotFrames 40
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_tutorial_test.tscn -Frames 1200 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d029_menu_probe.tscn -Name qa_d029_menu_1280 -Resolution "1280x720" -KeepMenu -ShotFrames 590
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d028_layout_probe.tscn -Name qa_d028_layout -Resolution "1280x720" -ShotFrames 590
```

## 现在开始

先读 HANDOFF 与上述文档、跑一次 `check` + 全量 15 测试确认基线，然后**等待用户给出本轮具体任务**（D-029 试玩反馈 / 正式音频素材 / 推送后续 / M5 打磨等），不要自行开工大改。
