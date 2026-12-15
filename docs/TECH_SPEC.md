# 技术规格（TECH_SPEC）

> 项目：Sow Melons, Reap Beans! — 作品集垂直切片（Godot 4.8）
> 更新：2026-12-15（D-025 后） · 状态：M0（`ba2b198`）、M1（`4790c96`）、M2（四件套 + 风格冻结）已完成 · `check` PASS（0 project errors、1 条证书噪声）、**15/15 测试 PASS（断言总数 7991、0 FAIL；D-025 后；分项见 §8）**
> 相关：[VS_PLAN.md](VS_PLAN.md)（里程碑 / 映射）· [DECISIONS.md](DECISIONS.md)（决策来源）

## 1. 引擎与固定版本（D-002）

| 项 | 规格 |
|---|---|
| 引擎 | Godot **4.8.stable**，GDScript；Forward+ / D3D12；Jolt Physics |
| 便携版位置 | `tools/engine/`：`godot.exe` + `._sc_` + `editor_data/export_templates/4.8.stable/windows_release_x86_64.exe` |
| git | `tools/engine/` 不入 git（`.gitignore`），本机从 Steam 自包含版复制 |
| 解析顺序 | `-Godot` > `$env:GODOT_EXE` > `tools/engine/godot.exe` > Steam 默认路径 |
| 版本校验 | 每次运行先执行 `godot --headless --version`，前缀必须为 `4.8.`；不匹配时 `dev.ps1` 打印 `RESULT: FAIL (engine version mismatch)` 并 exit 1，`build_exe.ps1` 直接 throw；已实测启动打印 `Engine version: 4.8.stable.steam.6b1d9928d` 并通过校验 |
| 原因 | 2026-12-12 Steam 自动把 4.7.2 升到 4.8，旧仓自检白名单失效；固定版本避免再次被打断 |

## 2. 工程配置（`project.godot`）

- `config/features=PackedStringArray("4.8", "Forward Plus")`；`run/main_scene="res://Scenes/World/Level01.tscn"`；
  `[autoload]`：`DevTools`、`RunState`、`Sfx`（主场景之前加载）；
- `physics/3d/physics_engine="Jolt Physics"`；`rendering_device/driver.windows="d3d12"`；
  `display/window/stretch/{mode="canvas_items", aspect="expand"}`；渲染目标 1080p 60 FPS。
- **输入映射（D-025 现状，`physical_keycode`）**：`move_forward/backward/left/right`=W/S/A/D（87/83/65/68）、`sprint`=Shift（4194325）、`jump`=Space（32）、`interact`=E（69）、`tool_use`=鼠标左键（button 1）、`restart`=R（82）、`hotbar_1`…`hotbar_5`=1…5（49–53）、`deliver`=F（70）、`drop_item`=Q（81）；面板/取消用内置 `ui_cancel`=ESC。
  - **D-025 删除动作**：旧 `seed_cycle`（原 Q）、旧 `fertilize`（原 F）、旧 `inventory`（原 Tab）均已从 `project.godot` 移除；`Tab` 不再绑定任何动作、无任何效果；`inventory` 不再是输入动作。
  - **消费方**：移动/跳跃/冲刺由 `PlayerController`；`interact`（E）由 `InteractionComponent`（只找最近 `Interactable`，旧次级交互入口已删）；`tool_use`（左键）、`hotbar_1..5`（1–5 选格，空槽也可选）、`drop_item`（Q）、`deliver`（F）由 `PlayerTool`；ESC 由各暂停面板；R 由 `ResultPanel`/流程；F3 由 HUD 切换调试行。
  - 键位语义见 §10 与 README「操作键位」；D-025 起 `Tab` 已删除、无任何效果。

## 3. 目录结构（BOOTSTRAP §2，assets 子目录已建好）

```text
project.godot  README.md
docs/            VS_PLAN.md  TECH_SPEC.md  DECISIONS.md  ASSET_LIST.md（M2 起：ART_BIBLE.md 等）
tools/           dev.ps1  build_exe.ps1  gen_app_icon.gd  gen_placeholder_audio.py  make_ico.py  probe_glb.gd
                 engine/（固定引擎，不入 git）
Scripts/autoload/  RunState.gd（D-025：5 格物品栏 / 14 item_id / 9 项 SHOP_ITEMS / inventory_changed / mushroom_delivered）
                   Sfx.gd  DevTools.gd（D-025 新参数）
Scripts/systems/   CropData.gd  CropGrowth.gd（纯逻辑）  MushroomSpawner.gd（蘑菇刷新服务，不改）  TutorialDialogue.gd（D-023 阿豆气泡对话数据：4 阶段 5 组；D-025 更新 2 句）
Scripts/player/    PlayerController.gd  InteractionComponent.gd（D-025 仅 E）  PlayerTool.gd（D-025 选中物品左键 / Q 丢弃 / F 交付）  ViewModel.gd（按选中 item_id 切换）
Scripts/world/     Interactable.gd Plot.gd（D-025 E 只收获 / 左键 use_seed） BossPlot.gd（D-025 选中物品 + 左键仪式） Monster.gd Boss.gd Pest.gd Mushroom.gd（D-025 E 拾取）
                   SporeProjectile.gd CorePickup.gd（D-025 Interactable + E 拾取） ShopTerminal.gd GuideNPC.gd（D-021 接管交付；D-023 2D 气泡；D-025 F 直接交付）
                   ItemPickup.gd（D-025 新增：Q 丢弃的地面物品；item_pickups 组）
Scripts/view/      VisualController.gd  PlotVisual.gd  MonsterVisual.gd  BossVisual.gd  OneShotVFX.gd
                   GuideNPCVisual.gd（D-021 阿豆）  CrashedShipVisual.gd（D-021 飞船）（三层拆分：逻辑信号 → 视觉/音频/粒子桥）
Scripts/ui/        HUD.gd（D-025：5 格物品栏 / 左下 ItemInfo / 操作行 / ItemIcon3D 接线）  ItemIcon3D.gd（D-024；D-025 14 配置 3D 微缩图标控件，无独立 .tscn）
                   ShopPanel.gd（D-025 9 项；无旧物品栏互斥）  ResultPanel.gd  SpeechBubble.gd（D-023 阿豆 2D 头顶气泡；D-024 底部预留 184）
                   （D-025 已删除旧 InventoryPanel.gd；MainMenu / PauseMenu 待 M5）
Scenes/World/Level01.tscn   Scenes/World/LevelArtRoot.tscn（环境美术插槽）   Scenes/Player/Player.tscn   Scenes/Player/ViewModel.tscn   Scenes/VFX/KillBurst.tscn
Scenes/Props/      Plot BossPlot Monster Boss SporeProjectile CorePickup ShopTerminal Pest Mushroom CrashedShip（纯视觉+碰撞） GuideNPC（D-021；D-023 含 BubbleAnchor）
                   ItemPickup（D-025 新增；仅 Node3D 根 + 脚本）
Scenes/Props/Visual/  PlotVisual.tscn（CarrotRoot + PumpkinRoot 双作物视觉）  MonsterVisual.tscn  BossVisual.tscn  GuideNPCVisual.tscn（实体 Visual 子场景；无碰撞，只读逻辑状态）
Scenes/UI/         HUD（D-025：ItemBar 5 格 + ItemInfo + Controls + 保留节点） ShopPanel ResultPanel SpeechBubble（D-023；MainMenu / PauseMenu 待 M5）
                   （D-025 已删除旧 InventoryPanel.tscn）
Assets/_inbox/     用户下载的原始素材包（不入 git，导入后归档）
Assets/Models/{Characters,Weapons,Crops,Monsters,Boss,Items,Environment,Props}/  Textures/ Materials/ VFX/ Fonts/
Assets/Models/Items/Medkit/FirstAidKit.glb  Assets/Models/Items/Fertilizer/FertilizerBag.glb（D-025 新素材）
Assets/Audio/{Music,SFX,UI}/   Assets/Licenses/CREDITS.md
Resources/Crops/   carrot.tres  pumpkin.tres
Tests/             15 个测试（10 个移植测试 + arch_layers_test + m3_coplant_test + m5_tutorial_test + m5_inventory_test + m5_hud_test；D-025 全部重写/适配、文件数不变） + boss_test_player.gd（Tests/_tmp/ 临时输出，gitignore）
```

## 4. Git 与二进制资产策略（D-003）

二进制资产**不进 git**（BOOTSTRAP §2 第二选项）：`Assets/**` 下 `*.glb *.gltf *.png *.jpg *.wav *.ogg *.blend`
等美术 / 音频文件仅保留本地工作区 / 网盘，由 `.gitignore` 排除；git 只提交代码、场景、`.tres` 资源数据、
文档、工具；`Assets/Licenses/CREDITS.md` 与各目录 `.gitkeep` 仍进 git。原因：本机沙箱禁止 git-lfs 的
clean / smudge filter 子进程（`sh.exe: couldn't create signal pipe, Win32 error 5`，2026-12-12 实测），LFS 不可用；
"许可清单 + 下载来源"足以复现素材。`.gitattributes` 只保留 `* text=auto eol=lf` 与二进制标记（`*.glb` `*.png`
`*.wav` 等 `binary`），不写 `filter=lfs`；`.gitignore` 以 `Assets/**` 整体排除，仅放行 `Assets/Licenses/**` 与
`.gitkeep` 占位，并排除 `.godot/` `.engine_data/` `tools/engine/` `logs/` `Tests/_tmp/` `build/` `dist/`。
上述 `.gitignore` / `.gitattributes` 修订已随 M1 commit `4790c96` 提交。旧仓 `D:\GameDev\sow-melons` 只读。

## 5. 编码硬性规则（D-006）

| 文件类型 | 编码 | 说明 |
|---|---|---|
| `.ps1` | **UTF-8 with BOM** | Windows PowerShell 5.1 必需；否则中文注释 / 字符串按 ANSI 解析报错 |
| `.gd` `.tscn` `.tres` `.md` `.cfg` | **UTF-8 无 BOM** | Godot 场景 / 资源遇 BOM 报 `Parse Error: Expected '['` |

写文件用 `[IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding($false)))`；
不要用 PS5.1 的 `Set-Content -Encoding UTF8`（会加 BOM）；写完做字节级校验。`.editorconfig`：`charset = utf-8`、LF。
工具输出 / 日志统一走 `logs/` 与 `Tests/_tmp/`（均 gitignore）。

## 6. 开发 CLI：`tools/dev.ps1`

| 命令 | 行为 |
|---|---|
| `check` | headless `--import` → headless 跑主场景 N 帧（默认 60）→ 扫日志 → 退出码（PASS=0 / FAIL=1） |
| `run` | 开窗口试玩，关闭窗口后返回并扫日志 |
| `shot` | 开窗口截图到 `Tests/_tmp/shots/<name>.png`（DevTools 协议，默认 1280×720，可用 `-Resolution` 指定如 `1920x1080`；600 帧兜底） |
| `import` / `clean` | 仅导入 / 清 `logs/`、`Tests/_tmp/`（`-Full` 连 `.engine_data/`） |

常用参数：`-Scene` `-Frames` `-NoImport` `-Name` `-ShotFrames` `-Camera` `-PlayerPos` `-Pitch` `-Yaw`
`-GrowPlots` `-Interact` `-InteractCount`（`--interact-count=<n>`，隐含 `-Interact`，第 10 帧连续触发 N 次 E，N 限 1..10）
`-UseTool`（D-025：第 14 帧使用当前选中物品，语义随物品而变）`-Harvest` `-DropItem`（D-025 新增：第 20 帧 `PlayerTool.debug_drop_item()` → 生成 `ItemPickup`）
`-DeliverItem`（D-025 新增：第 16 帧 `PlayerTool.debug_deliver()` → 在阿豆旁直接交付选中物品）`-Seed` `-Tool` `-Cores` `-BossSeed` `-Ritual`
`-BossTelegraph` `-BossPhase2` `-Result` `-Failure` `-Tutorial`（D-023：强制首次自动显示阿豆气泡，延迟归 0；拍组 0 气泡）
`-GuideGroup`（D-023：`0..4`，置累积阶段/解锁标记；不自动冒泡，配合 `-Interact`/`-InteractCount` 拍组 1–4 气泡 / 自动售货机锁定与解锁）
`-GrantTools`（D-025：`--grant-tools=<id,id>`，逐件加入工具/武器、不 dedup、自动选中最后加入项，可被 `-Tool`/`-SelectSlot` 覆盖；接受 `pitchfork/watering_can/pistol/rifle`）
`-GrantSeeds`（D-024 引入；D-025 映射为种子物品：`--grant-seeds=<id>:<n>,...`，如 `carrot:2,pumpkin:1,boss:1` → 逐件加入 `carrot_seed`/`pumpkin_seed`/`boss_seed` 并自动选中最后加入项；`--give-seeds` 共用同一逻辑）
`-GrantItems`（D-025 新增：`--grant-items=<item_id[=value],...>`，支持全部 14 个 item_id；value 省略用 `RunState` 调试默认值 mushroom 20 / carrot 45 / pumpkin 82 / base_core 150 / elite_core 450；如 `-GrantItems "pitchfork,rifle,carrot_seed,pumpkin_seed,boss_seed"` 或 `base_core=135,elite_core=360`；超出 5 格/未知项忽略并打印 WARNING、不 `push_error`）
`-SelectSlot`（D-025 新增：`--select-slot=<1..5>`，空槽也可选；在全部授权与 `--seed`/`--tool` 之后最后覆盖；`0` 表示未指定、不传参）
`-Resolution`（D-024：`shot` 窗口分辨率 `<WxH>`，默认 `1280x720`，如 `1920x1080`；非法格式 FAIL）
`-Godot` `-SmokeTest` `-Full`。
- **D-025 删除**：`-Fertilize`（旧 `--fertilize` 参数与帮助已移除；施肥改为「选中肥料 + 左键」）。
- D-025 的 `--grant-items` / `--select-slot` / `--drop-item` / `--deliver-item` 与 `--grant-tools` / `--give-seeds` / `--grant-seeds` / `--seed` / `--tool` / `--cores` / `--elite-cores` / `--boss-seed` / `--ritual` 均为仅调试/截图参数：**仅带 `--shot` 时生效**，无 `--shot` 零副作用（`set_process(false)`）；`-DropItem`/`-DeliverItem` 需配合 `-ShotFrames` 等待到对应帧。
行为要点：`$env:APPDATA` 重定向到工程内 `.engine_data/`（`user://` 落工程内）；日志 `--log-file logs/<name>.log` +
stdout 用 `cmd /c ... > file 2>&1`（GUI 子系统 exe 在沙箱内不能走管道），`--log-file` 必须插在 `--` 之前；
每次运行先校验引擎版本 `4.8.*`；`tools/dev.ps1` 必须保持 **UTF-8 with BOM**（PS 5.1 解析中文必需）。

## 7. 4.8 环境噪声白名单

以下 **6 条正则**允许出现（覆盖 7 种环境噪声文本：4.8 编辑器缓存 / 证书 / 帮助面板 + 旧版遗留的
`editor_data` 保存失败与证书读取变体），单独统计、不计工程错误。`dev.ps1` 与 `build_exe.ps1` 使用
**同一白名单集合**（2026-12-12 独立审计 M0-01 后统一）：

1. `Failed to read the root certificate store` — 沙箱禁读系统证书库；
2. `editor_settings-4.8.tres` 保存失败 — 自包含版编辑器缓存目录只读，仅 `--import` 退出时；
3. `editor_doc_cache-4.8.res` 读写失败 — 4.8 编辑器文档缓存连带报错；
4. `Condition "p_image.is_null()"` — 4.8 编辑器帮助面板在只读安装目录下的连带报错；
5. `Cannot save file .*editor_data` — 自包含版编辑器缓存不可写时的保存失败（与 build 脚本对齐）；
6. `Unable to read the root certificate` — 证书库读取失败的变体文本。

**除上述 6 条外，任何 `ERROR:` / `SCRIPT ERROR:` / `Parse Error:` / `USER ERROR:` 或崩溃关键词均判 FAIL。**

## 8. 测试矩阵

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                                        # 主场景 60 帧
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
```

| # | 测试场景 | 断言要点（D-025 现状） |
|---|---|---|
| 1 | `m1_movement_test` | 跳高≈1.2m、滞空≈0.64s、走速 4.5、冲刺 7.2；**D-025：Level01 不再实例化旧物品栏（节点/组/文件均不存在）、Tab 无效果、旧交付面板不存在**，其余世界布局/移动手感不变；headless 默认不自动冒泡/不置 `guide_met` 保持 |
| 2 | `m2_growth_test` | 纯逻辑：胡萝卜时间线（发芽5 / 成长5 / 成熟窗口5 / 预警5 / 20s 怪物）、缺水×1.5、施肥每次 +15（上限 +30）、虫害概率、品质公式、早收 45；南瓜 15s 成熟永不变异、品质收获 82/90；co_planted 跳过成熟 → 强化怪（200 HP / 基础 300）；D-025 未改数值 |
| 3 | `m2_plot_test` | **D-025**：种植/套种 = 选中种子 + 左键（`PlayerTool` 或直接 `Plot.use_seed`）；E 只收获（成熟/预警胡萝卜、成熟南瓜），其余只提示、不消耗；浇水直接 `water_crop` 不消耗喷壶；施肥前须选中肥料、成功才消耗选中 1 个（失败不消耗）；收获入 5 格物品栏（胡萝卜 45 / 南瓜品质价）不直接加金币、F 交付才加金币；满 5 格 E 拒绝且作物保持；混种不可收获；套种全流程 → 强化怪 → 强化核心 E 拾取 450；提示文案按 D-025 |
| 4 | `m3_combat_test` | **D-025**：初始 5 格空、无武器；武器经 `add_item`/`select_slot` 或商店购买（新购满弹）；开火扣弹/打空自动换弹/换弹时长；手枪 15/6 发点按/1.2s、步枪 15/30 发/0.2s 长按/1.6s、草叉 10/2.2m/0.6s 数值不变；弹药存槽位 `item.ammo`（`RunState.set_slot_ammo`）；非选中枪不能开火、空槽无动作；核心不再自动入包（等待后仍在原地，需 E 拾取）；HP/怪物/地块怪物/击杀/瞄准解析安全保留 |
| 5 | `m3_economy_test` | **D-025**：初始 0 金/5 空/无草叉喷壶；商店 9 项顺序与价格（草叉 20、喷壶 20、胡萝卜种子 20、南瓜种子 30、霸主种子 250、手枪 150、步枪 300、肥料 10、医疗包 30）、购买入第一个空槽并自动选中、可重复、非步枪满格拒绝、步枪需栏内 1 个基础核心并消耗价值最低者（原 5 格满也可买）、锁定拒绝返回 lock_hint 原文；`deliver_selected_item()` 只处理选中槽、按 value 加金、自动选槽、仅交付蘑菇置 `guide_mushroom_delivered` 并 emit `mushroom_delivered()`；蘑菇/核心 E 拾取（无自动吸附、满格保留、统一提示/toast、核心置 guide 标记）；核心价值公式（基础 100 / 强化 300）、蘑菇 20 金、`MushroomSpawner` 避障保留；旧库存/旧交付 API 断言删除 |
| 6 | `m3_coplant_test` | **D-025**：种植/套种改「选中种子 + 左键」；E 只收获；作物收获物品化（胡萝卜 45；南瓜 82/90）入栏、金币经 F 交付才增加、只卖作物不置蘑菇标记/不触组 1；套种数值全保留（混种不可收获、15s 预警、20s 强化萝卜怪 HP200/伤20/速2.6/距1.5/冷却1.0/击退0、掉强化核心 300 基价 care100→450、普通怪掉基础核心 100 基价 care80→136）；核心 E 拾取；步枪购买消耗最低价值基础核心、霸主仪式只认强化核心（选中后左键投喂）、基础核心不能顶替、E 绝不推进、阶段/未选中不消耗；提示/自动售货机/阿豆/HUD 关键词适配 D-025 |
| 7 | `m3_loop_test` | **D-025 端到端新流程**：初始 0 金/5 空/无工具 → 采 3 朵蘑菇（真实 `Mushroom` + E）→ F 在阿豆旁逐朵交付卖 60 金 → 买草叉 20 / 喷壶 20 / 胡萝卜种子 20 → 选中种子左键种植 → 喷壶左键浇水 → 成熟 E 收获 → 胡萝卜入栏（45，不直接加金币）→ F 交付 → 杀萝卜怪掉基础核心（E 拾取；care 80 → 136）→ 解锁南瓜种子 → 3 轮南瓜（买种/种/浇水/E 收获 82 金/F 交付）→ 再养怪拿基础核心留买步枪 → 采 1 朵蘑菇补金币 → 步枪 300 金 + 消耗基础核心 → 剩余 17 金；霸主种子仍锁；真实节点 + `RunState`/`PlayerTool` 混合，不依赖旧库存 API |
| 8 | `m4_ritual_test` | **D-025**：仪式四步全部走 `PlayerTool` 左键入口（选中霸主种子 → 喷壶 → 肥料 → 强化核心，只消耗选中的那一枚）；喷壶/草叉不消耗；基础核心不能投喂（左键只提示、直接调 BossPlot 也拒绝）；E 绝不推进/不消耗（空地、已种下、待投喂三种阶段）；顺序/阶段文案；5s 破土（4.9s 不出、再 0.2s 破土）；BOSS HP 3000；D-023 保留：击败后不打开 `ResultPanel`、`boss_defeated=true`、`run_active=false`（停表）、`boss_result_shown` 仍 false、阶段 4「!」亮、toast 回阿豆；第二次 E 开结算留给 `m5_tutorial_test` |
| 9 | `m4_boss_test` | 一阶段命中、暴露伤害×3、二阶段 + 召唤 2 只萝卜怪、暴露窗口 1.8s、击败释放；无 BossPlot 时安全（不抛错、不停表/不弹结算）；由 BossPlot 拥有时 `boss_defeated=true`、`run_active=false`、`boss_result_shown` 仍 false、不打开 `ResultPanel`、toast；**D-025**：武器来自物品栏选中物品（本测试只驱动状态机）；初始 5 空/无武器；击败不清空物品栏 |
| 10 | `m4_result_test` | 评级阈值（S/A/B/C）、面板开关/暂停/文案；`open()` 置 `boss_result_shown=true`、`open_failure()` 不置且不可 ESC 关闭、ESC 关闭后可重复 `open()`、`reset_run()` 清 `boss_*` 并保留 `guide_met`/`guide_auto_shown`；`--result` 直开路径保留；**D-025**：`reset_run` 还清空 5 格物品栏/选中槽/金币/HP/计时并恢复 `run_active`；面板打开/关闭不改物品栏 |
| 11 | `m5_run_flow_test` | **D-025**：初始 0 金、HP 100、5 格空、selected=0、无草叉/喷壶/武器/种子；`reset_run()` 清空 5 格、selected=0、gold=0、hp=MAX_HP、run_time=0、run_active=true，重置 `guide_group_seen`/`guide_mushroom_delivered`/`guide_base_core_obtained`/`guide_elite_core_obtained`/`boss_defeated`/`boss_result_shown`，保留 `guide_met`/`guide_auto_shown`，emit `health_changed` + `inventory_changed` 各一次；旧物品栏字段/API 已删除；解锁随阶段重置重锁、买种入栏；R 重开接线；失败结算/玩家死亡接线不变 |
| 12 | `m5_tutorial_test`（D-025 重写） | 5 组数据（组数/组名/句数 3/3/3/3/1、新两句、无占位符/无旧术语/无基础操作键教学）；触发与 reset（交付蘑菇 → 组 1 + `mushroom_delivered`、核心成功入栏 → 组 2/3、Boss → 组 4、最高组优先、只卖核心/作物不触组 1、卖核心不清解锁、满格失败不置标记、`guide_met`/`guide_auto_shown` 不重置）；气泡交互与自动首显（E 规则/离开范围/暂停面板/不暂停不改鼠标/「!」/`--tutorial`/`allow_headless_auto_open`）；**组 0→1 自动显示改由 F 直接交付成功 emit 的 `mushroom_delivered` 驱动**（范围内显示组 1 第 1 句；远离/被挡只亮「!」；已在组 1 再卖不重复；`guide_met`/`guide_auto_shown` 不变）；**F 新规则**（真实 Player + PlayerTool + GuideNPC：≤2.8m 直接交付、不暂停/不改鼠标/不开面板、空槽/不可交付 toast 原文、不在范围无动作/无提示、地块旁不施肥、附近有掉落物仍按与阿豆距离交付、`secondary_interact` 直接交付、旧 `deliver()` 不存在）；阶段 4 全流程；自动售货机解锁（含草叉/喷壶 20 金始终可买）；DevTools 新参数守卫（`--grant-items`/`--select-slot`/`--drop-item`/`--deliver-item` 存在可用；旧 `--fertilize` 删除；无 `--shot` 不生效）；术语与清理（生产脚本/场景/9 份现行文档逐行扫描：旧称只允许出现在含 `D-025`/`历史标注`/`历史说明`/`旧称对照` 的行；旧面板/Tab/旧交付/旧库存断言全部删除） |
| 13 | `m5_inventory_test`（D-025 重写） | 5 格模型/初始/空槽可选/1–5 选格/自动选槽（右侧循环、全空停留）/不堆叠/信号/核心 guide 标记/默认值/复制语义；商店 `SHOP_ITEMS` 9 项逐字与全部购买规则（基础购买/可重复/满格/锁定/金币不足/步枪最低价值核心/原满格可买/校验顺序/不检查已拥有/重置重锁/HUD 暂停中购买即时刷新）；蘑菇 / `CorePickup` / `ItemPickup` 的 E 拾取、无自动吸附、满格保留、价值/弹药保留、提示/toast 逐字、`MushroomSpawner` 避障；收获物品化（胡萝卜 45、南瓜 82/90、不立即加金币、满格拒绝且作物保持、混种不可收获、E 不只种植、`harvested` 信号值语义）；左键使用全部分支（种子种植/套种全分支、成功才消耗 + 自动选槽、喷壶/肥料/医疗包/强化核心选中那枚/基础核心不消耗/蘑菇与作物提示/空槽无动作/Boss 仪式与 E 不推进/范围 2.0/2.5m 与最近地块）；Q 丢弃（3D `ItemPickup`、数据保留、可拾回、空槽无动作、14 类物品全可丢、满格保留、丢枪取消换弹并保留弹药）；F 交付（只交付选中可交付物、按价值入账、逐字消息、空槽/不可交付、距离 2.8m、不暂停不改鼠标不开面板、附近有别的交互物也可交付、附近地块 F 不施肥、卖蘑菇置标记 + 信号、只卖核心/作物不触发组 1、组 0→1 自动显示与 GuideNPC/SpeechBubble 联动、Tab 无效果、旧物品栏不存在）；InputMap 新动作/旧动作删除、RunState 旧字段/方法/常量/信号清理（运行时 + 生产代码静态扫描）、PlayerController 不消费 Q、InteractionComponent 无次级交互、GuideNPC 无旧 `deliver()`、HUD 旧节点/API 清理 |
| 14 | `arch_layers_test`（D-025 适配） | 实体三层结构契约：逻辑根 Node3D / Visual 无碰撞 / VFX+Audio 锚点 / AimArea layer 4 / 事件信号齐全；覆盖 Plot/Monster/Boss/Pest/Mushroom/GuideNPC/CorePickup/ItemPickup；**D-025**：GuideNPC 提示为 `按 E 与%s对话 · 按 F 交付选中物品`、`secondary_interact` 直接交付、旧 `deliver()` 已删、有 Marker（!）与 `BubbleAnchor`、监听 `RunState.mushroom_delivered`；`ItemPickup` 根 Node3D、Interactable、`item_pickups`/`interactables` 组、无物理阻挡、`interaction_range=2.0`、提示含 `按 E 拾取`、有 3D 视觉/回退；`CorePickup` 改 Interactable、`cores`/`interactables` 组、layer 2、E 拾取、无自动吸附/自动入包常量与物理；`Mushroom` 继承 Interactable、提示 `按 E 拾取`；`SpeechBubble` 非实体 UI 守卫（CanvasLayer、纯 Label/无按钮、`mouse_filter=IGNORE`、不属实体表）；`Level01.tscn` 无旧物品栏；旧面板场景/脚本不存在；D-020 朝向守卫（手枪 yaw=+90、萝卜怪 Model yaw=+90、霸主南瓜 model_yaw=180）；D-019 PlotVisual/PumpkinRoot/Monster STATS 守卫；术语清理；断言数 202 |
| 15 | `m5_hud_test`（D-025 重写） | **结构/布局**：逻辑画布 1152×648（窗口 1280×720）；HUD layer 10 / SpeechBubble layer 9；`Root/ItemBar` 5 槽 `ItemSlot1..5` 各 92×92、间隔 10、底 -36、居中（x 326..826、y 520..612）；`Number` 1..5 常驻（槽内 8,4 / 24×22）、`SeedBadge`「种」右上（槽内 58,4 / 28×22）；`Root/ItemInfo` 左下 16..316 × 510..604、autowrap、14px、outline 3；`Root/Controls` 逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`、13px、单行不换行不截断、y 618..640；保留节点（HPBar/HPText/TimerLabel/Debug/Prompt/AmmoInfo/GoldLabel/BossBar/CropInfo/Crosshair/Toast/HitFlash）原位；旧 HUD 节点与旧只读 API 全部删除；新旧元素互不重叠；HUD 全部 Control `mouse_filter=IGNORE`、无按钮。**槽位状态/API**：初始 5 空第 1 格 selected；空槽可选且用 selected 样式；selected/normal/empty 三态色值（选中 `Color(1,0.88,0.4)` 边框 2）；数字常驻；`get_item_slot_state(slot)` 13 键与越界 `{}`；`seed_badge_text` 恒「种」、`seed_badge_visible` 仅 3 种子非空槽；`get_item_info_text()` 空=`当前物品：空`、14 类物品两行逐字（价值随槽位 value）；`get_controls_text()` 逐字。**图标**：初始 0 Icon/0 SubViewport；有物品懒创建 1 个 `Icon`（在 Number/SeedBadge 之下）；同槽换物复用同一 Icon 实例；空槽释放 Icon/视口；5 槽最多 5 组件/5 视口、非 `UPDATE_ALWAYS`、一次性 `UPDATE_ONCE`；`reset_run` 清空释放。**ItemIcon3D**：14 配置；4 武器与 carrot/pumpkin 原配置不变；3 种子复用路径且 fill 0.64–0.72 小于收获物；肥料/医疗包新路径；mushroom/base_core/elite_core 空路径 Fallback 符号 菇/核/强；11 个非空模型路径存在；未知 item「?」；缺失 override 安全回退并可在同一实例恢复；幂等/切换清理。**暂停中购买联调**：HUD + ShopPanel + Player/PlayerTool；草叉/喷壶/种子/肥料/步枪/手枪/医疗包；不 await 立即检查槽位/图标/选中/ItemInfo/金币；买种自动选中；满格失败不改；基础核心被步枪消耗腾位；AmmoInfo 暂停中随 `inventory_changed` 即时刷新；手工 emit 也刷新；HUD 订阅正确。**AmmoInfo**：仅选中手枪/步枪显示（其余 12 类/空槽隐藏）；手枪 6/6、步枪 30/30；换弹中文案与完成。**清理/InputMap**：HUD/ItemIcon3D/ShopPanel 脚本与 HUD 场景无旧标识符/旧文案；旧物品栏面板文件不存在；新动作键位（`drop_item`=Q/81、`deliver`=F/70、`hotbar_5`=5/53）；旧种子循环/旧施肥/旧物品栏动作已删除；`project.godot` 无旧动作与旧绑定 |

测试脚本自行 `get_tree().quit(0/1)`，用 `[xxx_test] OK/FAIL ...` 打印断言；**10/10 PASS、178 条断言是 M1 历史**；
**历史标注（D-025 已取代）**：D-023 为 14/14 PASS、2637 断言；D-024 为 15/15 PASS、3448 断言（分项：m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1060、m5_inventory=493、arch_layers=129、m5_hud_test=811）——D-025 全部重写/适配后旧数字不再适用。
**D-025 后当前：15/15 PASS、断言总数 7991、0 FAIL**（分项：m1=16、m2_growth=94、m2_plot=177、m3_combat=147、m3_economy=539、m3_coplant=464、m3_loop=226、m4_ritual=102、m4_boss=41、m4_result=66、m5_run_flow=121、m5_tutorial=1633、m5_inventory=1837、m5_hud=2326、arch_layers=202；以上为 2026-12-15 全量复跑结果）。测试文件仍 15 个、不增删；D-025 全部重写/适配为 5 格物品栏新规则（不再为旧断言保留旧行为/旧 API）。
**D-025 真实窗口验收**：探针 `Tests/_tmp/d025_window_probe`（不入 git）：**114 checks / 0 failed**（1280×720 两次 + 1920×1080 一次均 PASS）；perf：FPS ~200+（探针所在窗口）、draw calls 114–117、primitives 4430；5 个模型图标时 5 个 SubViewport 全部 `UPDATE_ONCE`、无 `UPDATE_ALWAYS`；真实按键/鼠标覆盖：1-5 含空槽、Tab 无效、F 交付蘑菇 + 组 1 气泡、商店真实点击（满格拒绝/步枪扣最低价值核心/原满格可买/重复买步枪/暂停即时刷新/5 模型图标/AmmoInfo）、F 远处无动作、F 地块旁不施肥、Q 丢枪→ItemPickup→E 拾回保留弹药、真实 E 拾取核心 135/蘑菇 20、满格 E 拒绝保留实体、左键种子/浇水/施肥/医疗包、真实 E 收获胡萝卜入栏、左键霸主仪式四步 + E 不推进 + 基础核心拒绝 + 选中强化核心投喂 + 破土 3000HP；日志仅证书白名单噪声、0 SCRIPT ERROR；用户实机试玩待办。
**历史标注（D-024 已取代）**：D-024 真实窗口验收为 75 checks / 0 failed（1280×720；旧 HUD 布局/旧参数口径）；icon-dev 组件探针 headless 275 / 真实窗口 394 checks 全过；BossBar 实拍探针 `overlap=false`；旧截图不重拍。
**历史标注（D-023 已取代）**：D-023 真实窗口验收为 visual-qa 自动窗口探针 166 checks / 0 failed（真实 InputEventKey E/F/Tab/Enter/ESC/R + 真实鼠标点击自动售货机购买）；旧交付面板/旧 Tab 口径已由 D-025 删除。
D-022 的真实窗口输入探针（`Tests/_tmp/d022_input_probe.gd`，不入 git）保留为历史（D-025 已取代旧物品栏输入口径）；D-023 的截图/验收探针放 `Tests/_tmp/d023_*`、D-024 的 HUD 截图/验收探针放 `Tests/_tmp/d024_*`、D-025 的探针放 `Tests/_tmp/d025_*`（均不入 git）。

## 9. 构建与导出：`tools/build_exe.ps1`

参数：`-Preset`（`Windows Desktop`）、`-ExeName`（`SowMelons`）、`-Version`（`1.0.0-demo`）、`-Godot`、
`-OutDir`（`build`）、`-DistDir`（`dist`）、`-RebuildIcon`、`-NoImport`、`-NoSmokeTest`、`-NoZip`。
流程（5 步）：图标（缺失 / 过期时渲染 `icon.svg` → ICO，需 Python + Pillow）→ headless 导入 → headless 导出
release（`embed_pck=true` 单文件 exe）→ 窗口冒烟测试（实拍一张截图 + 扫日志）→ 打包
`dist/SowMelons-win64-v<Version>.zip`（exe + `PLAY.txt`）；同样先校验引擎 `4.8.*`。
`export_presets.cfg`：Windows Desktop / x86_64 / `embed_pck` / D3D12；`application/icon="res://icon.ico"`。

占位音效可重新生成：`python tools/gen_placeholder_audio.py` → `Assets/Audio/SFX/{shot,hurt,recycle}.wav`
（22.05kHz/16bit/单声道；D-003 下 wav 不入 git，该脚本保证干净 clone 可复现）。

## 10. 性能与视觉验收预算

1080p 60 FPS；单场景 draw call < 800；每模型材质 ≤ 2；纹理 ≤ 1024（UI 除外）；同时粒子 < 300；不透明优先。
视觉验收：`dev.ps1 shot -Name <name>` → `read_image` 自查 + 用户试玩；留证截图复制到 `docs/images/`。
`DevTools` 截图协议参数（`--` 之后）：`--shot`、`--shot-frames`、`--shot-camera`、`--player-pos`、
`--pitch` / `--yaw`、`--grow-plots`、`--interact` / `--use-tool` / `--harvest`、
`--seed` / `--tool` / `--cores` / `--elite-cores` / `--boss-seed` / `--ritual` / `--boss-telegraph` / `--boss-phase2` /
`--result` / `--failure` / `--tutorial` / `--guide-group` / `--interact-count`；**D-025 新增/调整**：
- `--grant-items=<item_id[=value],...>`（dev.ps1 `-GrantItems`）：授予任意 14 种 item_id（value 省略用 `RunState` 调试默认值：mushroom 20 / carrot 45 / pumpkin 82 / base_core 150 / elite_core 450；支持 `=` 指定值）；超出 5 格/未知项忽略并打印 WARNING（不 `push_error`）、不中断；每成功入栏自动选中该槽。
- `--select-slot=<1..5>`（dev.ps1 `-SelectSlot`）：选中任意槽（含空槽）；在全部授权与 `--seed`/`--tool` 之后**最后**应用。
- `--drop-item`（dev.ps1 `-DropItem`）：约第 **20** 帧调用 `PlayerTool.debug_drop_item()`（Q 丢弃当前选中 → 生成 `ItemPickup`）。
- `--deliver-item`（dev.ps1 `-DeliverItem`）：约第 **16** 帧调用 `PlayerTool.debug_deliver()`（F 直接交付选中物品；需在阿豆 ≤2.8m 内，否则无动作）。
- `--grant-tools=<id,id>`（dev.ps1 `-GrantTools`）：按输入逐件加入工具/武器（`pitchfork/watering_can/pistol/rifle`，不 dedup），每成功 add 后自动选中，最终选中最后加入项；可被 `--tool`/`--select-slot` 覆盖。
- `--give-seeds=<id>:<n>,...` / `--grant-seeds=<id>:<n>,...`（dev.ps1 `-GrantSeeds`；两者等价）：`carrot:2,pumpkin:1,boss:1` → 逐件加入 `carrot_seed`/`pumpkin_seed`/`boss_seed` 物品，自动选中最后加入项。
- `--seed=<carrot|pumpkin|boss|完整 item_id>`：选中第一个对应种子槽；`--tool=<id>`：选中第一个对应工具/武器槽；二者在全部授权后、`--select-slot` 之前应用。
- `--cores=<n>`：加 n 个 `base_core`（value 150）；`--elite-cores=<n>`：加 n 个 `elite_core`（value 450）；均入栏并自动选中；`--boss-seed`：加 `boss_seed` 并置 `guide_elite_core_obtained=true`（解锁霸主种子），自动选中。
- `--ritual`（第 12 帧）：不再走旧 E/F 流程；必要时补霸主种子/喷壶/肥料/强化核心到空槽，按 BossPlot 阶段逐一选中物品调用 `plant_boss_seed()` → `water_crop()`（选中喷壶，不消耗）→ `fertilize_crop()`（选中肥料，成功消耗）→ `feed_elite_core()`（选中强化核心，只消耗选中的那枚）→ `debug_advance_ritual(5.1)`；满格/缺方法时 WARNING 并跳过。
- **D-025 删除**：`--fertilize`（旧参数）及 `dev.ps1 -Fertilize`。
- **帧触发顺序**：`--interact` 第 **10** 帧（E 一次）；`--grow-plots`、`--ritual` 第 **12** 帧；`--use-tool` 第 **14** 帧（使用当前选中物品）；`--boss-telegraph`/`--boss-phase2` 与 `--deliver-item` 第 **16** 帧；`--harvest`（E 交互）与 `--result`/`--failure` 第 **18** 帧；`--drop-item` 第 **20** 帧。全部仅带 `--shot` 生效；无 `--shot` 零副作用、`set_process(false)`。
- **执行顺序**：全部授权类参数按 CLI 出现顺序逐件入栏（每成功 add 后自动选中该槽）→ `--seed` → `--tool` → `--select-slot`（最后覆盖）→ `--guide-group`（阶段/解锁标记）。
- `--tutorial` 语义 = 强制阿豆气泡自动首显（不暂停）；headless（`check`/测试）与 `--shot` 默认跳过自动冒泡；`--guide-group=<0..4>` 只置阶段/解锁标记、不自动冒泡；`--boss-seed` 顺带置强化核心已获得；`--interact-count=<n>`（`-InteractCount`，1..10，隐含 `--interact`，第 10 帧连续触发 N 次 E、遇暂停停止）——组 4 两次 E 真流程（`-GuideGroup 4 -InteractCount 2`）、组 2 第 2 句长文案（`-GuideGroup 2 -InteractCount 2`）。`DevTools.is_tutorial_suppressed()` / `is_tutorial_forced()` 名称保留（语义：气泡自动显示的抑制/强制）。
自动售货机/结算面板打开时树暂停，但 DevTools 为 `PROCESS_MODE_ALWAYS` 仍可截图与退出；暂停时 `PlayerTool.debug_use_tool()/debug_drop_item()/debug_deliver()` 均返回 false 不生效。
**HUD 画布逻辑尺寸 1152×648**（`canvas_items` 拉伸，1280×720 与 1920×1080 等比缩放）。**D-025 HUD 关键逻辑坐标（1152×648，实测）**：`HPBar` 16..248 × 12..42；`TimerLabel` y=48；`Debug` y=78；`ItemBar` 326..826 × 520..612（5 槽：326..418 / 428..520 / 530..622 / 632..724 / 734..826，各 92×92、间隔 10）；每槽 `Number` 槽内 (8,4) 24×22、`SeedBadge` 槽内 (58,4) 28×22、`Icon` 槽内 (4,4) 84×84；`ItemInfo` 16..316 × 510..604（300×94）；`Controls` 16..1136 × 618..640（13px，实测文本宽 576）；`Prompt` 176..976 × 476..506（顶 -172 / 底 -142）；`AmmoInfo` 892..1136 × 508..538；`GoldLabel` 892..1136 × 544..574；`BossBar` 256..896 × 10..34；`CropInfo` 592..1136 × 12..40；`Toast` 256..896 × 372..408；`BOTTOM_RESERVED=184`。`ShopPanel` 9 项在 1152×648 实测面板 1040×541（y=53..594）、无 ScrollContainer。
真实窗口下气泡“投影可见”才显示：出生默认视角阿豆在画面左侧外时自动首显仍发生（逻辑打开）但投影不可见、HUD 为正常提示「按 E 与阿豆对话 · 按 F 交付选中物品」，转向阿豆即可看到；**拍气泡截图统一加 `-Yaw 58` 面向阿豆**；组 0 用 `-Tutorial -Yaw 58`，组 1–4 用 `-GuideGroup N -Interact -Yaw 58`，组 4 结算真流程用 `-GuideGroup 4 -InteractCount 2 -Yaw 58`（或 `-Result` 直开 02:03）；自动售货机用 `-PlayerPos "2,1.05,14" -Interact`（解锁加 `-GuideGroup 2`/`-GuideGroup 3`）。headless 视为在镜头内，测试不受影响。
`Tests/_tmp/d019_showcase_*.tscn`、`d021_showcase_*`、`d022_showcase_*` 为历史验收截图探针（不入 git，可复用）；D-022 的 `d022_input_probe.gd` 保留为真实输入探针；D-023 新增 `Tests/_tmp/d023_*` 探针；D-024 的 HUD 探针放 `Tests/_tmp/d024_*`；**D-025 的探针放 `Tests/_tmp/d025_*`**（`d025_window_probe`、`d025_new_assets_probe`、`d025_harvest_probe` 等，均不入 git）。
**D-025 截图（9 张，已落盘 `docs/images/`；旧截图 D-021/D-022/D-023/D-024 不重拍、保留为历史）**：
- `m3_d025_hud_initial.png`：`shot -Name m3_d025_hud_initial -Resolution "1920x1080" -ShotFrames 70`（初始：HP/用时/5 格空槽+序号/ItemInfo 当前物品：空/操作行/金币）
- `m3_d025_hud_items.png`：`shot -Name m3_d025_hud_items -Resolution "1920x1080" -GrantItems "pitchfork,rifle,carrot_seed,pumpkin_seed,boss_seed" -SelectSlot 1 -ShotFrames 90`（5 格：草叉/步枪/3 种子带「种」角标，选中草叉）
- `m3_d025_hud_values.png`：`shot -Name m3_d025_hud_values -Resolution "1920x1080" -GrantItems "base_core=135,elite_core=360,carrot=45,pumpkin=82,mushroom=20" -SelectSlot 1 -ShotFrames 90`（基础核心+强化核心+胡萝卜+南瓜+蘑菇；选中基础核心；ItemInfo 价值 135；核心/蘑菇 2D 符号 核/强/菇）
- `m3_d025_hud_1280.png`：`shot -Name m3_d025_hud_1280 -Resolution "1280x720" -GrantItems "pistol,rifle,carrot_seed,pumpkin_seed,base_core=120" -SelectSlot 2 -ShotFrames 90`（密排：5 格+ItemInfo+Prompt+Controls+Ammo 步枪 30/30+Gold）
- `m3_d025_new_assets.png`：`shot -Scene res://Tests/_tmp/d025_new_assets_probe.tscn -Name m3_d025_new_assets -Resolution "1920x1080" -ShotFrames 70`（临时探针：槽位医疗包/肥料图标 + 地面 3D 医疗包/肥料 ItemPickup）
- `m3_d025_shop.png`：`shot -Name m3_d025_shop -Resolution "1920x1080" -PlayerPos "2,1.05,14" -Interact -ShotFrames 80`（9 项、草叉/喷壶 20 金在顶、锁定灰显+解锁提示；Panel 1040×541、无溢出；无 ScrollContainer）
- `m3_d025_drop.png`：`shot -Name m3_d025_drop -Resolution "1920x1080" -GrantItems "pistol,medkit,carrot_seed,pumpkin_seed" -SelectSlot 1 -DropItem -Pitch -55 -ShotFrames 80`（Q 丢手枪→地面 3D 手枪 + `按 E 拾取 手枪` + `丢弃 手枪` + 自动选医疗包）
- `m3_d025_deliver.png`：`shot -Name m3_d025_deliver -Resolution "1920x1080" -GrantItems "mushroom" -DeliverItem -Yaw 58 -ShotFrames 80`（F 交付蘑菇：`交付 蘑菇：+20 金（当前金币 20）` + 组 1 第 1 句气泡自动显示 + `按 E 继续 · 按 F 交付选中物品`；无面板/未暂停）
- `m3_d025_harvest.png`：`shot -Scene res://Tests/_tmp/d025_harvest_probe.tscn -Name m3_d025_harvest -Resolution "1920x1080" -Interact -ShotFrames 70`（临时探针：E 收获成熟胡萝卜→入栏+toast+ItemInfo 胡萝卜 45 金）
相关临时截图/探针（`qa_d025_*.png`、`Tests/_tmp/d025_*`）只作证据，不入 git、不列交付截图。
**历史标注（D-025 已取代）**：D-024 截图 6 张（`m3_d024_hud_initial.png`、`m3_d024_hud_tools.png`、`m3_d024_hud_seeds.png`、`m3_d024_hud_seed_carrot.png`、`m3_d024_hud_1280.png`、`m3_d024_hud_bossbar.png`）、D-024 旧 HUD 坐标与旧 `--grant-tools`/`--grant-seeds` 口径；D-023 截图 9 张（`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`、`m3_d023_result.png`、`m3_d023_shop_locked.png`、`m3_d023_shop_pumpkin_unlocked.png`、`m3_d023_shop_boss_unlocked.png`）；D-021/D-022 旧截图 `m3_d021_*` / `m3_d022_*` 保留为历史。

## 11. 已知限制与待验证项

| 项 | 状态 | 责任 |
|---|---|---|
| M1 10 个测试全绿 | 历史：10/10 PASS（178 断言，0 FAIL，commit `4790c96`） | — |
| 用户实机手感试玩 | 待用户执行 `dev.ps1 run` 确认（D-025：5 格物品栏 1–5 选格/左键使用/Q 丢弃/F 交付、自动售货机 9 项与草叉/喷壶 20 金、E 拾取/收获物品化、HUD 5 格 + 左下 ItemInfo + 新操作行 + `ItemIcon3D`、新素材医疗包/肥料；连同 D-023 气泡/解锁/通关流程、D-019 南瓜/套种/强化核心与 D-018 蘑菇确认） | 用户 |
| 蘑菇刷入障碍 / 采集方式 | 已修复（D-018）：生成点物理避障 + 间距约束；靠近按 E 拾取（不再自动拾取）；D-025 起成功才入 5 格物品栏、满格保留实体、提示/toast 用 `format_pickup_*`；`m3_economy_test` / `m5_inventory_test` 覆盖 | — |
| 模型朝向（手枪/萝卜怪/霸主南瓜） | 已修复（D-020，原记 D-019）：视觉包装层 yaw 修正（手枪 +90、MonsterVisual Model +90、BossVisual model_yaw 180）；`arch_layers_test` 3 条朝向守卫 | — |
| D-019 南瓜 / 套种 / 强化萝卜怪 / 强化核心 | 已完成并回归：D-025 后 15/15 PASS、断言 7991（分项见 §8）；数值与规则未变（仅种子/收获物品化、F 交付加金、术语/测试适配）；普通南瓜模型（Quaternius，CC0）已到货接入并复用于 `pumpkin_seed` 图标 | — |
| 肥料数值（10 金 / +15 品质） | 待试玩调参项：单份对南瓜边际收入约 +6.3 金 < 10 金成本；若要净赚需用户确认改 5 金或 +25 品质 | 用户 |
| D-021 阿豆（坠毁飞船 + NPC）与接管交付 | 已完成并回归：RecycleStation 场景/脚本/Level01 实例已删除；Astronaut/Spaceship 资产与默认摆位有效；D-023 起 E 改为 2D 气泡翻页；**D-025 起 F 为直接交付选中物品**（旧 `deliver()` 入口已删，无面板、不暂停、不改鼠标；空槽/不可交付只 toast）；`_blocking_panel_open` 只查 `shop_panel`/`result_panel` | — |
| D-022 物品栏与选择性交付 | **历史标注（D-025 已取代）**：D-022 的旧“Tab 查看 + F 打开旧交付面板逐条勾选”口径已被 D-025 的 5 格实体物品栏与 F 直接交付取代；旧 InventoryPanel 已删除、无背包、Tab 无功能；旧最低价值消耗规则保留并并入 D-025 的步枪购买（消耗栏内价值最低基础核心）；旧交付 API 已删除（仅 `deliver_selected_item()` 现行） | — |
| D-023 阿豆 2D 气泡阶段对话（4 阶段 5 组）/ 自动售货机种子解锁 / 通关延后结算 | 已完成并回归（D-023 主体保留）：`SpeechBubble`、`GuideNPC` 气泡交互与自动首显（镜头遮挡仅投影隐藏）、`TutorialDialogue` 5 组数据、`RunState` 阶段/解锁/boss 标记、`BossPlot` 击败不弹结算、`ResultPanel.open` 置 `boss_result_shown`、`DevTools --guide-group/--interact-count`、`dev.ps1 -GuideGroup/-InteractCount`、旧对话面板删除、`ShopPanel` 锁定灰显/禁用与提示；**D-025 更新**：组 0→1 自动显示改由 `RunState.mushroom_delivered()` 触发、F 直接交付、组 0 第 3 句/组 1 第 2 句台词更新、`ShopPanel` 9 项且无旧物品栏互斥；`m5_tutorial_test` D-025 重写；用户实机试玩待办 | — |
| D-024 HUD 界面优化（旧工具快捷栏 / 旧单槽种子栏 / 旧操作行 / `ItemIcon3D` 6 视口） | **历史标注（D-025 已取代）**：旧 HUD 旧布局与旧只读 API 已由 D-025 的 5 格 `ItemBar` + 左下 `ItemInfo` + 新操作行取代；`ItemIcon3D` 组件保留并扩展为 14 配置、最多 5 个 SubViewport（每槽 1 个），`BOTTOM_RESERVED=184` 保留；`m5_hud_test` D-025 重写 | — |
| D-025 5 格实体物品栏重构 | 已完成并回归（D-025）：无背包、14 个 item_id、商店 9 项、选中物品左键使用、E 拾取/收获物品化、Q 丢弃 + `ItemPickup`、F 直接交付、组 0→1 信号触发、HUD 5 格 + `ItemInfo` + 新操作行 + `ItemIcon3D` 14 配置、`ItemPickup`/`CorePickup`/`Mushroom` 拾取改造、医疗包/肥料新素材、DevTools 新参数；`check` PASS、15/15 测试（断言 7991）、真实窗口探针 114 checks / 0 failed（1280×720 ×2 + 1920×1080 ×1）、perf FPS ~200+ / draw calls 114–117 / primitives 4430；截图 9 张 `m3_d025_*`（已落盘 `docs/images/`）；用户实机试玩待办；提交 `d31f442`（feat：5 格物品栏与统一拾取/丢弃/使用/交付，含医疗包/肥料素材与 CREDITS/ASSET_LIST）、`8ba7c35`（test：重写物品栏与 HUD 测试并适配全量 15 测试）、docs 交接收尾（本文件所在提交） | — |
| D-025 图标视觉参数（首版） | `boss_seed` 的 yaw/pitch、`medkit`/`fertilizer` 的 yaw、种子 fill（0.68/0.68/0.70）为首版合理值，未逐像素验收；若实机观感需调只改 `ItemIcon3D.ITEM_CONFIGS`（不影响逻辑/测试口径） | 用户 + 执行 AI |
| 真实窗口验收修复（D-023） | `ResultPanel._unhandled_input` 的 R 分支先 `get_viewport().set_input_as_handled()` 再 `_restart_run()`：原顺序在 `reload_current_scene()` 后旧节点离树、`get_viewport()` 为 null，真实按 R 报 `SCRIPT ERROR: Cannot call method 'set_input_as_handled' on a null value`；仅调用顺序，不改 R 流程/重置语义/UI（`ResultPanel` 仍按 Q11 由阿豆第二次 E 调 `open()`）；非玩法改动，测试数不变 | — |
| 自动保留按钮 / 买回 / 容量 / 拖拽 | 按用户 Q6 本次不做（自动保留以后再加）；**D-025 已提供使用（左键）与丢弃（Q）**；无背包、无拖拽、无容量升级 | 用户（以后） |
| HUD 鼠标交互 / 拖拽 / 图标动画（D-024/D-025） | 本次不做：HUD 全部 `mouse_filter=IGNORE`（5 格物品栏/ItemInfo/操作行不响应鼠标）；`ItemIcon3D` 静态姿势、不播动画；HUD 目标线/任务系统仍不做 | 用户 |
| 商店面板滚动（D-025） | 9 项在 1280×720 / 1920×1080（逻辑 1152×648）下实测面板 1040×541、全部单行可点、不遮挡 Message/CloseButton，**未加 ScrollContainer**；若未来商品增多再评估滚动或间距 | 执行 AI |
| 阿豆台词（D-023 4 阶段 5 组；D-025 更新 2 句） | 已按用户口径定稿并集中在 `Scripts/systems/TutorialDialogue.gd`（`GROUP_NAMES` / `GROUP_LINES`）；D-025 只改组 0 第 3 句（含 自动售货机/草叉/喷壶/种子）与组 1 第 2 句（含 胡萝卜种子/喷壶/浇水/施肥），其余 11 句不变；后续用户可逐句改字，以该文件为准；测试只锁组结构/触发/关键短语（改到关键短语/组名/触发时才需同步 `m5_tutorial_test`）；台词不含基础操作教学（Q5） | 用户 |
| 基础操作展示（Q5） | 已完成（D-024）：HUD 底部基础操作行；**D-025 更新为 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`**（13px、单行、y=618..640、实测宽 576<1120 不截断）；阿豆台词仍不含 WASD/E/Tab 等操作说明；`Tab` 已删除且无效果 | — |
| NPC 动画（Idle 循环 / 靠近 Wave） | 待定：当前默认静态 Idle（seek+pause）；如需启用由逻辑发信号 + VisualController 驱动（D-008），待用户决定 | 用户 |
| D-021 默认摆位（阿豆/飞船） | 默认 GuideNPC (-1.8,0,11.9)、CrashedShip (-5.8,0,13)；M4 由用户重摆（只改 Level01 `Props` 下 transform；NPC 自动面向出生点，可改 `face_target`） | 用户 |
| HUD 目标线 / 任务系统 / MainMenu / PauseMenu | 用户明确不做/未列入本次；HUD 目标线与 MainMenu/PauseMenu 仍待后续里程碑 | 用户 |
| 环境套件 | 用户暂缓（M4 布局前下载）；`LevelArtRoot` 插槽待接线 | 用户 + 执行 AI |
| 普通南瓜模型替换 / 新素材替换 | 当前普通南瓜为 Quaternius Pumpkin.glb（运行时加载、归一到 0.9m、复用于 `pumpkin_seed` 图标）；医疗包/肥料为 FirstAidKit/FertilizerBag（Quaternius，CC0）；如需换模型只替换 `Assets/Models/...` + CREDITS 行 | 用户 |
| 候选素材 `Vending Machine` | 已下载未使用、未接入、未登记 CREDITS，留 `Assets/_inbox/` 待 M4 评估；当前 `ShopTerminal` 外观不改 | 用户 + 执行 AI |
| 源码许可（README） | 待定 | 用户 |
| 正式音乐 / 音效与 AudioBus | 推迟到音频正式接入里程碑；M1 保持旧 `Sfx` 实现（D-007） | 执行 AI |
| 占位 wav 复现 | 已提供 `tools/gen_placeholder_audio.py`（输出 `Assets/Audio/SFX/`）；干净 clone 无 wav 时 Sfx 静音但安全 | 执行 AI |
| `docs/images/*.png` 导入 | 由 `docs/images/.gdignore` 让引擎跳过导入（文档截图不参与构建、不生成 `.import`） | 执行 AI |
