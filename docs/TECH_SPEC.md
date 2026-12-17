# 技术规格（TECH_SPEC）

> 项目：Sow Melons, Reap Beans! — 作品集垂直切片（Godot 4.8）
> 更新：2026-12-17（D-037 后） · 状态：M0（`ba2b198`）、M1（`4790c96`）、M2（四件套 + 风格冻结）已完成；**M4 关闭（缩减范围，D-029：布局 D-028 定稿；光照/雾/后处理跳过；环境套件/HDRI 永久取消；D-032 Ladybug 为单项例外）**；M3/M5 按 D-034 收口，M6 打包/发布完成（`v1.0.0-demo` D-034、`v1.0.1-demo` D-036）；D-037 ViewModel 四件物品使用动画（本地、未发布） · `check` PASS（0 project errors、1 条证书噪声）、**15/15 测试 PASS（断言总数 10015、0 FAIL；D-037 后；分项见 §8）**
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

- `config/features=PackedStringArray("4.8", "Forward Plus")`；**D-029：`run/main_scene="res://Scenes/UI/MainMenu.tscn"`**；
  `[autoload]`：`DevTools`、`RunState`、`Sfx`、**`GameSettings`（D-029）**（主场景之前加载）；
- **`default_bus_layout.tres`（D-029）**：Master(0) → Music(1) / SFX(2)；Music/SFX 发送到 Master，无效果器；`Sfx.gd` 的全部 AudioStreamPlayer `bus="SFX"`；Music 总线留空（不新增音乐素材/播放器/正式音效）。
- `physics/3d/physics_engine="Jolt Physics"`；`rendering_device/driver.windows="d3d12"`；
  `display/window/stretch/{mode="canvas_items", aspect="expand"}`；渲染目标 1080p 60 FPS。
- **输入映射（D-025 现状，`physical_keycode`）**：`move_forward/backward/left/right`=W/S/A/D（87/83/65/68）、`sprint`=Shift（4194325）、`jump`=Space（32）、`interact`=E（69）、`tool_use`=鼠标左键（button 1）、`restart`=R（82）、`hotbar_1`…`hotbar_5`=1…5（49–53）、`deliver`=F（70）、`drop_item`=Q（81）；面板/取消用内置 `ui_cancel`=ESC。
  - **D-025 删除动作**：旧 `seed_cycle`（原 Q）、旧 `fertilize`（原 F）、旧 `inventory`（原 Tab）均已从 `project.godot` 移除；`Tab` 不再绑定任何动作、无任何效果；`inventory` 不再是输入动作。
  - **消费方**：移动/跳跃/冲刺由 `PlayerController`；`interact`（E）由 `InteractionComponent`（只找最近 `Interactable`，旧次级交互入口已删）；`tool_use`（左键）、`hotbar_1..5`（1–5 选格，空槽也可选）、`drop_item`（Q）、`deliver`（F）由 `PlayerTool`；**ESC 由 PauseMenu（D-029）/ShopPanel/ResultPanel 处理（PlayerController 的临时 ESC 鼠标切换分支已删除）**；R 由 `ResultPanel`/流程；F3 由 HUD 切换调试行。
  - 键位语义见 §10 与 README「操作键位」；D-025 起 `Tab` 已删除、无任何效果。

## 3. 目录结构（BOOTSTRAP §2，assets 子目录已建好）

```text
project.godot  README.md  default_bus_layout.tres（D-029：Master/Music/SFX）
docs/            VS_PLAN.md  TECH_SPEC.md  DECISIONS.md  ASSET_LIST.md（M2 起：ART_BIBLE.md 等）
tools/           dev.ps1  build_exe.ps1  gen_app_icon.gd  gen_placeholder_audio.py  make_ico.py  probe_glb.gd
                 engine/（固定引擎，不入 git）
Scripts/autoload/  RunState.gd（D-026：5 格物品栏 / 15 item_id / 9 项 SHOP_ITEMS / inventory_changed / mushroom_delivered；boss_core 通关物品）
                   Sfx.gd（D-029：全部播放器走 SFX 总线）  GameSettings.gd（D-029：音量/全屏设置，user://settings.cfg）
                   DevTools.gd（D-025 新参数；D-026 起 --grant-items 支持 15 项、--guide-group=4 不生成核心/不自动结算；D-029 --keep-menu/--open-menu + MainMenu 等待；D-030 --boss-telegraph 仅 charge|spikes|spores|quake（slam 删除）+ --boss-phase2 新转阶段）
Scripts/systems/   CropData.gd  CropGrowth.gd（纯逻辑；D-032 成长硬暂停：GROWING 需水达标且无虫，标签四态 + is_growth_paused，删除 water_penalty_applied/×1.5）  MushroomSpawner.gd（蘑菇刷新服务，不改）  TutorialDialogue.gd（D-023 阿豆气泡对话数据：4 阶段 5 组；D-031 更新为 16 句）
Scripts/player/    PlayerController.gd  InteractionComponent.gd（D-025 仅 E）  PlayerTool.gd（D-025 选中物品左键 / Q 丢弃 / F 交付；D-026 boss_core 左键提示）  ViewModel.gd（D-026 15 个 item_id 第一人称配置 + 动态 AABB 归一，空槽/未知/缺失隐藏；D-037 四件物品使用动画）
Scripts/world/     Interactable.gd Plot.gd（D-025 E 只收获 / 左键 use_seed；D-032 提示/顶部信息自动读取 get_state_label） BossPlot.gd（D-025 选中物品 + 左键仪式；D-026 击败掉 1 个霸主核心、新 toast、不弹结算） Monster.gd（D-030 近战垂直容差 1.0m） Boss.gd（D-030 招式表/SHIFT/地刺表面射线/震地/强化萝卜怪 ×2/新信号 spikes_telegraph & spikes_emerged） Pest.gd（D-032 逻辑/HP 5/碰撞/绕圈/受击回调不变，仅更新顶部注释；视觉由 PestVisual 加载 Ladybug.glb） Mushroom.gd（D-026 Mushrooms.glb 新模型 + 程序化回退） ShopTerminal.gd（D-027 VendingMachine.glb + 回退）
                   SporeProjectile.gd（D-030 SPEED 7.5） CorePickup.gd（D-026 Gem/GemGreen 新模型 + 旧球回退） ShopTerminal.gd GuideNPC.gd（D-021 接管交付；D-023 2D 气泡；D-025 F 金币交付；D-026 F 交付霸主核心立即结算）
                   ItemPickup.gd（D-025 新增：Q 丢弃的地面物品；D-026 15 项全部 GLB 视觉 + 安全回退；item_pickups 组）
Scripts/view/      VisualController.gd（D-030 EVENT_SIGNALS += spikes_telegraph/spikes_emerged）  PlotVisual.gd  MonsterVisual.gd  BossVisual.gd（D-030 地刺红圈/Antler/孢子扇形/震地全地面红区+高台安全标记；无 slam 分支）  OneShotVFX.gd  PestVisual.gd（D-032：纯视觉无碰撞；加载 Ladybug.glb，AABB 最长边 0.30m、三轴居中；旧红球 fallback；get_visual_mode/get_model_path/is_visual_fallback）
                   GuideNPCVisual.gd（D-021 阿豆）  CrashedShipVisual.gd（D-021 飞船）（三层拆分：逻辑信号 → 视觉/音频/粒子桥）
Scripts/ui/        HUD.gd（D-025：5 格物品栏 / 左下 ItemInfo / 操作行 / ItemIcon3D 接线；D-030 BossWarning 屏幕中间字幕 show_boss_warning/clear_boss_warning）  ItemIcon3D.gd（D-026 15 配置、全部模型路径；3D 微缩图标控件，无独立 .tscn）
                   ShopPanel.gd（D-025 9 项；无旧物品栏互斥）  ResultPanel.gd（D-026 由 F 交付霸主核心直接 open）  SpeechBubble.gd（D-023 阿豆 2D 头顶气泡；D-024 底部预留 184）
                   MainMenu.gd PauseMenu.gd（D-029） SettingsPanel.gd ControlsPanel.gd CreditsPanel.gd（D-029 共享面板；D-030 19 条含 Antler；D-032 20 条：第 19 Antler、第 20 Ladybug，header 全部 20 条必须展示署名）
                   （D-025 已删除旧 InventoryPanel.gd）
Scenes/World/Level01.tscn（D-029 根下含 PauseMenu 实例）   Scenes/World/LevelArtRoot.tscn（D-028 永久取消：未使用历史文件）   Scenes/Player/Player.tscn   Scenes/Player/ViewModel.tscn   Scenes/VFX/KillBurst.tscn
Scenes/Props/      Plot BossPlot Monster Boss SporeProjectile CorePickup ShopTerminal（D-027 含 Visual 容器；D-028 位置 (-5.269635,0,10.200746)/正面朝 -Z） Pest（D-032：根 Area3D + 唯一 SphereShape3D 0.18 + Visual 挂 PestVisual.gd；旧 Visual/Body 红球保留为 fallback） Mushroom CrashedShip（纯视觉+碰撞） GuideNPC（D-021；D-023 含 BubbleAnchor）
                   ItemPickup（D-025 新增；仅 Node3D 根 + 脚本；D-026 15 项 GLB 视觉）
Scenes/Props/Visual/  PlotVisual.tscn（CarrotRoot + PumpkinRoot 双作物视觉）  MonsterVisual.tscn  BossVisual.tscn  GuideNPCVisual.tscn（实体 Visual 子场景；无碰撞，只读逻辑状态）
Scenes/UI/         HUD（D-025：ItemBar 5 格 + ItemInfo + Controls + 保留节点；D-030 Root/BossWarning 字幕） ShopPanel ResultPanel SpeechBubble（D-023）
                   MainMenu PauseMenu（D-029；layer 40；PauseMenu ALWAYS） SettingsPanel ControlsPanel CreditsPanel（D-029 共享面板）
                   （D-025 已删除旧 InventoryPanel.tscn）
Assets/_inbox/     用户下载的原始素材包（不入 git，导入后归档）
Assets/Models/{Characters,Weapons,Crops,Monsters,Boss,Items,Environment,Props}/  Textures/ Materials/ VFX/ Fonts/
Assets/Models/Items/{Medkit/FirstAidKit.glb,Fertilizer/FertilizerBag.glb}（D-025 新素材）
Assets/Models/Items/{Mushroom/Mushrooms.glb,BaseCore/Gem.glb,EliteCore/GemGreen.glb,BossCore/Jewel.glb}（D-026 新素材）
Assets/Models/Props/VendingMachine/VendingMachine.glb（D-027 自动售货机外观；本地，不入 git）
Assets/Models/Props/Antler/Antler.glb（D-030 地刺视觉，CC-BY 3.0，AABB 高度归一到 1.2m；本地，不入 git；原包 `_inbox/Antler by Poly by Google - bZJwq9J1glX.glb`）
Assets/Models/Props/Pest/Ladybug.glb（D-032 害虫世界视觉，CC-BY 3.0，Poly by Google，运行时按 AABB 归一 0.30m/三轴居中；本地，不入 git；原包 `_inbox/Ladybug by Poly by Google - 0k_YwE0g_C9.glb`）
Assets/Audio/{Music,SFX,UI}/   Assets/Licenses/CREDITS.md
Resources/Crops/   carrot.tres  pumpkin.tres
Tests/             15 个测试（10 个移植测试 + arch_layers_test + m3_coplant_test + m5_tutorial_test + m5_inventory_test + m5_hud_test；D-032 适配、文件数不变） + Tests/_tmp/ 临时输出（gitignore）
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
`-DeliverItem`（D-025 新增：第 16 帧 `PlayerTool.debug_deliver()` → 在阿豆旁直接交付选中物品；D-026：选中 `boss_core` 时走新的 F 交付结算）`-Seed` `-Tool` `-Cores` `-BossSeed` `-Ritual`
`-BossTelegraph` `-BossPhase2` `-Result` `-Failure` `-Tutorial`（D-023：强制首次自动显示阿豆气泡，延迟归 0；拍组 0 气泡）
`-GuideGroup`（D-023：`0..4`，置累积阶段/解锁标记；不自动冒泡，配合 `-Interact`/`-InteractCount` 拍组 1–4 气泡 / 自动售货机锁定与解锁；**D-026：`4` 只置 `boss_defeated`/`run_active=false` 等标记，不生成霸主核心、不自动结算、不置 `boss_result_shown`，不再足以用 E 结算**）
`-GrantTools`（D-025：`--grant-tools=<id,id>`，逐件加入工具/武器、不 dedup、自动选中最后加入项，可被 `-Tool`/`-SelectSlot` 覆盖；接受 `pitchfork/watering_can/pistol/rifle`）
`-GrantSeeds`（D-024 引入；D-025 映射为种子物品：`--grant-seeds=<id>:<n>,...`，如 `carrot:2,pumpkin:1,boss:1` → 逐件加入 `carrot_seed`/`pumpkin_seed`/`boss_seed` 并自动选中最后加入项；`--give-seeds` 共用同一逻辑）
`-GrantItems`（D-025 新增：`--grant-items=<item_id[=value],...>`；**D-026 支持全部 15 个 item_id（含 boss_core）**；value 省略用 `RunState` 调试默认值 mushroom 20 / carrot 45 / pumpkin 82 / base_core 150 / elite_core 450，boss_core 无 value 默认、保存 value=-1/ammo=-1；如 `-GrantItems "pitchfork,rifle,carrot_seed,pumpkin_seed,boss_seed"` 或 `base_core=135,elite_core=360`；超出 5 格/未知项忽略并打印 WARNING、不 `push_error`）
`-SelectSlot`（D-025 新增：`--select-slot=<1..5>`，空槽也可选；在全部授权与 `--seed`/`--tool` 之后最后覆盖；`0` 表示未指定、不传参）
`-Resolution`（D-024：`shot` 窗口分辨率 `<WxH>`，默认 `1280x720`，如 `1920x1080`；非法格式 FAIL）
`-KeepMenu`（D-029：保持 MainMenu、不调用开发覆盖，帧计数/截图照常；不传时默认 `--shot` 自动旁路 MainMenu 到 Level01）`-OpenMenu`（D-029：`pause|settings|controls|credits`；Level01 第 8 帧打开 PauseMenu 与子面板；无 pause_menu/未知值 WARNING 跳过）
`-Godot` `-SmokeTest` `-Full`。
- **D-025 删除**：`-Fertilize`（旧 `--fertilize` 参数与帮助已移除；施肥改为「选中肥料 + 左键」）。
- D-025/D-026 的 `--grant-items` / `--select-slot` / `--drop-item` / `--deliver-item` 与 `--grant-tools` / `--give-seeds` / `--grant-seeds` / `--seed` / `--tool` / `--cores` / `--elite-cores` / `--boss-seed` / `--ritual` 均为仅调试/截图参数：**仅带 `--shot` 时生效**，无 `--shot` 零副作用（`set_process(false)`）；`-DropItem`/`-DeliverItem` 需配合 `-ShotFrames` 等待到对应帧。`--deliver-item` 在阿豆旁且选中 `boss_core` 时使用 D-026 F 交付结算流程；不在阿豆旁仍无动作。
- D-029 的 `--keep-menu` / `--open-menu` 也仅在 `--shot` 下生效；`--shot` 正常启动时会等待 MainMenu 自动旁路到 Level01（等待期间不计数/不覆盖/不打印覆盖 ERROR），Level01 ready 后才应用覆盖与开始帧计数；`-Scene` 探针不受影响；既有帧触发（10/12/14/16/18/20）与 `--shot-frames` 语义保持。`-KeepMenu` 保留真实主菜单且不应用开发覆盖；`-OpenMenu` 的未知值在 `--shot` 下 WARNING，没有 pause_menu 时也 WARNING 跳过。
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

| # | 测试场景 | 断言要点（D-037 现状） |
|---|---|---|
| 1 | `m1_movement_test` | 跳高≈1.2m、滞空≈0.64s、走速 4.5、冲刺 7.2；**D-025：Level01 不再实例化旧物品栏（节点/组/文件均不存在）、Tab 无效果、旧交付面板不存在**，其余世界布局/移动手感不变；headless 默认不自动冒泡/不置 `guide_met` 保持 |
| 2 | `m2_growth_test` | 纯逻辑：胡萝卜时间线（发芽5 / 成长5 / 成熟窗口5 / 预警5 / 20s 怪物；D-032 后保持）；**D-032 成长硬暂停**：只缺水/只有害虫/双条件 → 状态仍 GROWING、growth_elapsed/progress 冻结（≥100s）、growth_total 不变、标签四态（缺水暂停/虫害暂停/缺水+虫害暂停/成长中）与 is_growth_paused 一致、发芽 5s 照常、浇水/清完害虫后按剩余 5.0s 继续且不重置、无 ×1.5 兜底；**D-033 肥料**：每株 1 次（第 2 次失败）、删除旧 FERTILIZE_BONUS/CAP、care 仅水+无虫=80（不再 95/100）、品质倍率公式不变、`FERTILIZE_VALUE_BONUS=30`、直接收获 45/75 与 82/112（care 仍 80）；虫害概率；南瓜 15s 成熟永不变异、成长门槛、品质收获 82/112；混种共享一份水/虫门槛、co_planted 跳过成熟 → 强化怪（200 HP / 基础 300）；当前 **198** 断言 |
| 3 | `m2_plot_test` | **D-025**：种植/套种 = 选中种子 + 左键（`PlayerTool` 或直接 `Plot.use_seed`）；E 只收获；浇水 `water_crop` 不消耗喷壶；施肥选中并成功才消耗；收获入 5 格物品栏、F 交付才加金币；满 5 格 E 拒绝且作物保持；混种不可收获；套种全流程 → 强化怪 → 强化核心 E 拾取（D-033 施肥后 438；未施肥 408，旧 care100/450 仅历史）；**D-032 真实 Plot 集成**：缺水土径（Prompt/CropInfo 缺水暂停、水 0/1、虫 0；真实 E 不收获/不改状态或库存；浇水后 成长中、按剩余 5.0s 成熟）；真实 Pest 节点路径（成长入口布置 2 只真实 Pest；4 伤害存活仍暂停、第 5 伤害经 on_pest_killed 击杀；清一只仍暂停、清完从冻结进度恢复成熟；节点 HP 5/layer 2/model 视觉）；混种双条件（缺水+虫害暂停；暂停中仍可套种/施肥、等待不消耗物品/不加冷却；只浇水仍 虫害暂停；真实清虫后 10s 进入异变预警）；既有快进 helper 改为进入成长时清虫再推进；**D-033**：普通地块水/肥成功文本、第 2 次失败不消耗、`肥 1/1`、南瓜 112、直接收获 45/75/82/112；无地面普通怪死亡位置核心 166（xz=死亡 xz、非田地中心、y=死亡 y+0.35）；有地面（测试 StaticBody）混种空中死亡核心 438（y=地面+0.35）；未施肥 408、混种第 2 次施肥失败；**D-035**：已施肥胡萝卜 MATURE/MUTATING 提示改用最终收获价 75（未施肥仍 45）；新增 6 条断言（含 2 条布置）；当前 **309** 断言 |
| 4 | `m3_combat_test` | **D-025**：初始 5 格空、无武器；武器经 `add_item`/`select_slot` 或商店购买（新购满弹）；开火扣弹/打空自动换弹/换弹时长；手枪 15/6 发点按/1.2s、步枪 15/30 发/0.2s 长按/1.6s、草叉 10/2.2m/0.6s 数值不变；弹药存槽位 `item.ammo`（`RunState.set_slot_ammo`）；非选中枪不能开火、空槽无动作；核心不再自动入包（等待后仍在原地，需 E 拾取）；HP/怪物/地块怪物/击杀/瞄准解析安全保留；**D-031：步枪基础核心条件改由 `price_text` 含“基础核心”断言，新 `desc` 不含“基础核心”**；当前 148 断言 |
| 5 | `m3_economy_test` | **D-025**：初始 0 金/5 空/无草叉喷壶；商店 9 项顺序与价格（草叉 20、喷壶 20、胡萝卜种子 20、南瓜种子 30、霸主种子 250、手枪 150、步枪 300、肥料 10、医疗包 30）、购买入第一个空槽并自动选中、可重复、非步枪满格拒绝、步枪需栏内 1 个基础核心并消耗价值最低者（原 5 格满也可买）、锁定拒绝返回 lock_hint 原文；`deliver_selected_item()` 只处理选中槽、按 value 加金、自动选槽、仅交付蘑菇置 `guide_mushroom_delivered` 并 emit `mushroom_delivered()`；蘑菇/核心 E 拾取（无自动吸附、满格保留、统一提示/toast、核心置 guide 标记）；核心价值公式（基础 100 / 强化 300）、蘑菇 20 金、`MushroomSpawner` 避障保留；**D-031：9 项 `desc` 逐字更新（新文案）、仅步枪有 `price_text` 且逐字 `300金且物品栏内至少有一个基础核心`、旧 desc 内容包含断言删除、旧术语扫描纳入 `price_text`**；旧库存/旧交付 API 断言删除；**D-033：草叉/手枪描述逐字更新、旧描述不再出现、肥料物品提示逐字**；当前 **541** 断言 |
| 6 | `m3_coplant_test` | **D-025**：种植/套种改「选中种子 + 左键」；E 只收获；作物收获物品化（胡萝卜 45；南瓜 82/90；D-033 施肥后 75/112）入栏、金币经 F 交付才增加、只卖作物不置蘑菇标记/不触组 1；套种数值全保留（混种不可收获、15s 预警、20s 强化萝卜怪 HP200/伤20/速2.6/距1.5/冷却1.0/击退0、掉强化核心 300 基价 care80→408（D-033 施肥 +30→438）、普通怪掉基础核心 100 基价 care80→136（D-033 施肥 +30→166））；核心 E 拾取；步枪购买消耗最低价值基础核心、霸主仪式只认强化核心（选中后左键投喂）、基础核心不能顶替、E 绝不推进、阶段/未选中不消耗；提示/自动售货机/阿豆/HUD 关键词适配 D-025；**D-031 文本断言保留**；**D-032：删除 dry carrot ×1.5 旧段，改为缺水暂停/浇水后剩余 5.0s 成熟；新增南瓜/混种共享水+虫门槛纯逻辑（含混种冻结标签与恢复）；既有场景快进改为进入成长清虫**；**D-033：施肥流程改为 1 次成功 + 第 2 次失败不消耗（仍留 1 个肥料）、混种 care 80、强化核心 438、pistol 新描述逐字**；当前 **510** 断言 |
| 7 | `m3_loop_test` | **D-025 端到端新流程**：初始 0 金/5 空/无工具 → 采 3 朵蘑菇（真实 `Mushroom` + E）→ F 在阿豆旁逐朵交付卖 60 金 → 买草叉 20 / 喷壶 20 / 胡萝卜种子 20 → 选中种子左键种植 → 喷壶左键浇水 → 成熟 E 收获 → 胡萝卜入栏（45，不直接加金币）→ F 交付 → 杀萝卜怪掉基础核心（E 拾取；care 80 → 136）→ 解锁南瓜种子 → 3 轮南瓜（买种/种/浇水/E 收获 82 金/F 交付）→ 再养怪拿基础核心留买步枪 → 采 1 朵蘑菇补金币 → 步枪 300 金 + 消耗基础核心 → 剩余 17 金；霸主种子仍锁；**D-033：普通地块浇水成功 toast 断言改为 `浇水成功！`**；真实节点 + `RunState`/`PlayerTool` 混合，不依赖旧库存 API；当前 226 断言 |
| 8 | `m4_ritual_test` | **D-026**：仪式四步全部走 `PlayerTool` 左键入口（选中霸主种子 → 喷壶 → 肥料 → 强化核心，只消耗选中的那一枚）；喷壶/草叉不消耗；基础核心不能投喂（左键只提示、直接调 BossPlot 也拒绝）；E 绝不推进/不消耗；顺序/阶段文案；5s 破土；BOSS HP 3000；击败后不打开 `ResultPanel`、`boss_defeated=true`、`run_active=false`（停表）、`boss_result_shown` 仍 false、阶段 4「!」亮、新 toast 逐字、恰好 1 个 `boss_core` ItemPickup（value=-1/ammo=-1、Jewel 模型、不自动拾取）；旧 E 结算 toast 不再出现；**D-033：BossPlot 击败核心 xz=Boss 死亡 xz；无地面（测试无地板）时 y=死亡 y+0.35**；当前 **113** 断言 |
| 9 | `m4_boss_test`（D-030 重写为异步 + 物理竞技场） | D-030：常量/招式表（无 slam）；一阶段 charge→spikes 顺序/冲撞 1.0s/0.7s/20 伤害/破绽 3.0s ×3；地刺 0.8s/0.1s/3 表面点/15 伤害/跳跃不免疫/走出红圈安全/另一层安全/高台生成高台刺命中/无地板回退 0.0/`spikes_telegraph`/`spikes_emerged`；二阶段转阶段（中断 TELEGRAPH、SHIFT 1.0s、新 toast 逐字、恰好 2 只 `carrot_monster_elite` HP 200/位置/父节点/无 plot、仅一次、debug_enter_phase_two 幂等、破绽中中断 `exposed_changed(false)`、致命伤害不转阶段不召唤）；SHIFT 内 ×1、CHASE 1.2s→spikes 起手、循环 spikes→spores→quake→spikes、各 1.8s 破绽；震地 3.0s/4.0m 跳跃/滞空/落地 y 精确恢复/跳起可伤害 ×1/地面 50/高台安全/台阶/掩体/跳起 50/HUD 字幕逐字与清理/不伤强化萝卜怪；真实 `Player.tscn` 验证 0.35s 无敌帧不被绕过；强化萝卜怪近战地面 20 vs 高台玩家 0；D-023/D-026 击败与 BossPlot 流程（无 plot 安全、停表、不弹结算、1 个霸主核心、Jewel、toast、物品栏保持）；**D-033：Boss 核心 xz=Boss 死亡 xz 地面+0.35、非旧玩家侧/地块中心；Boss 空中 4.6m 死亡也落到死亡 xz 对应地面；二阶段召唤精英击杀无核心/无掉落**；当前 **324** 断言 |
| 10 | `m4_result_test` | 评级阈值（S/A/B/C）、面板开关/暂停/文案；`open()` 置 `boss_result_shown=true`、`open_failure()` 不置且不可 ESC 关闭、ESC 关闭后可重复 `open()`、`reset_run()` 清 `boss_*`/boss_core 并保留 `guide_met`/`guide_auto_shown`；`--result` 直开路径保留；D-025：`reset_run` 还清空 5 格物品栏/选中槽/金币/HP/计时并恢复 `run_active`；面板打开/关闭不改物品栏；当前 68 断言 |
| 11 | `m5_run_flow_test` | 初始 0 金、HP 100、5 格空、selected=0、无草叉/喷壶/武器/种子/boss_core；`reset_run()` 清空 5 格、selected=0、gold=0、hp=MAX_HP、run_time=0、run_active=true，重置 `guide_group_seen`/`guide_mushroom_delivered`/`guide_base_core_obtained`/`guide_elite_core_obtained`/`boss_defeated`/`boss_result_shown`/boss_core 槽位，保留 `guide_met`/`guide_auto_shown`，emit `health_changed` + `inventory_changed` 各一次；解锁随阶段重置重锁、买种入栏；R 重开接线；失败结算/玩家死亡接线不变；**D-029：PauseMenu open/close/ESC 优先级、MainMenu 开始/返回/子面板、SettingsPanel 滑条/全屏/恢复默认、Controls/Credits 打开与内容、测试清理（15 文件）**；**D-032：CreditsPanel header 为 `全部 20 条必须展示署名`，第 19 条 Antler、第 20 条 Ladybug 原文与 Vending Machine 等旧条目同在**；当前 223 断言 |
| 12 | `m5_tutorial_test`（D-026 大改；D-028 布局适配；D-030 文档扫描/DevTools 适配；D-031 商店/台词文案适配；D-032 文档扫描/成熟前置适配；D-033 文本/肥料扫描适配） | 5 组数据/触发/reset；气泡交互与自动首显；组 0→1 自动显示（F 交付蘑菇触发 `mushroom_delivered`）；F 金币交付；**D-026 阶段 4 全流程**：击败后掉恰好 1 个 `boss_core`、无 ResultPanel、新 toast、`guide_group=4`、「!」存在；满 5 格 E 失败留地；E 拾取；交付前 E 只轮播最后一句、`按 E 继续 ▸` 与 `按 E 继续 · 按 F 交付选中物品`、E 绝不结算；ResultPanel 缺失只 toast 不消耗；F 交付（≤2.8m/暂停/面板保护）立即打开结算、`boss_result_shown=true`、组 4 已读、「!」熄灭、不折金币、不触发 `mushroom_delivered`/金币 toast、自动选槽；未看最后一句可直接 F 交付（DevTools `--deliver-item` 帧路径）；ESC 后 `按 E 结算 ▸`、E 重看最后一句、再 E 重开；`--guide-group=4` 不生成核心且 E 不再能结算；`has_unread_guide_content()` 在结算打开后即使未聊过也熄灭；自动售货机解锁、DevTools 参数守卫、术语/清理静态扫描（旧称允许行标记含 D-025/D-026/D-027/D-028/D-029/D-030/D-031/D-032/D-033/历史标注）；**D-028 最终基线：Player/ShopTerminal/Plot01–04/BossPlot/CrashedShip/GuideNPC 坐标、BossPlot plot_id="boss"（Level01.tscn 源断言）、CoverG 存在、CoverA–F 不存在**；**D-029：DevTools --keep-menu/--open-menu 方法与默认/源码守卫、Level01 PauseMenu（隐藏/layer 40/ALWAYS/共享面板）**；**D-030：HISTORY_MARKERS 加 D-030；`--boss-telegraph` 新 kind 白名单/无 slam/源码守卫 + 第 16 帧行为；现行 9 份文档旧称扫描通过**；**D-031：5 组 16 句（4/5/3/3/1）、`KEY_PHRASES` 16 句、`D031_G0_LINE3`/`D031_G1_LINE2` 逐字与组 0/1 翻页循环、组名/触发/最高组不变；`price_text` 断言、`get_item_text("rifle")` 逐字、实际价格 300/需并消耗 1 个基础核心/金币不足 `金币不足（需要 300 金）`；`HISTORY_MARKERS` 加 D-031、现行 9 份文档扫描通过**；**D-032：`HISTORY_MARKERS`/`HISTORY_MARKER_DOC` 加 D-032；F3 成熟前置改为先浇水→推进 5.1s→清虫→推进 5.1s；现行 9 份文档（含 D-032 新增内容）旧称扫描通过**；**D-033：组 1 第 3 句逐字与 KEY_PHRASES 更新、`HISTORY_MARKERS`/`HISTORY_MARKER_DOC` 加 D-033、生产脚本/场景 D-033 旧文本扫描项、F2 肥料状态 0/1→1/1 与 `施肥成功！`、现行 9 份文档旧称扫描通过**；当前 **1859** 断言 |
| 13 | `m5_inventory_test`（D-026 适配） | 5 格模型/初始/空槽可选/1–5 选格/自动选槽/不堆叠/信号/核心 guide 标记/默认值/复制语义；**15 个 item_id**；boss_core 槽位 value/ammo=-1、不置 guide 标记、不在金币可交付集/价值表/商店；商店 9 项全部购买规则；蘑菇/CorePickup/ItemPickup 新模型模式与旧回退；收获物品化；左键使用全分支；Q 丢弃全部 15 类可丢；F 金币交付与组 0→1；InputMap/旧 API/旧面板清理；**D-031 文本断言保留**；**D-032：`_advance_clean` 改为先推进到成长、清掉随机虫害、再推进剩余时间（不自动浇水/不绕过暂停）；新增真实 Plot 缺水暂停/真实 E 不收获不改库存/等待不消耗/浇水恢复 5.0s 成熟/E 收获 45 用例**；**D-033：商店新描述、肥料提示、南瓜 112/care80、第 2 次施肥失败不消耗与 `肥 1/1`、浇水成功文本、旧 care100/90 断言删除**；当前 **1962** 断言 |
| 14 | `arch_layers_test`（D-026/D-027/D-028/D-029/D-030 扩展；D-032 新契约；D-033 新契约；D-037 使用动画契约） | 实体三层结构契约（Plot/Monster/Boss/BossPlot/Pest/Mushroom/GuideNPC/CorePickup/ItemPickup）；D-020 朝向守卫；D-026 新模型/ViewModel 15/HUD 15/GuideNPC；D-027 ShopTerminal 模型/回退；D-028 售货机 180°/AABB；D-029 菜单/共享面板/GameSettings/音频/DevTools；D-030 Boss 招式/Antler/HUD BossWarning/许可；**D-032**：CropGrowth 静态守卫（删除旧 water_penalty 字段与 ×1.5、GROWING 先判水/虫再 growth_elapsed += delta、care 公式去掉旧判断）+ 标签四态/is_growth_paused 行为；Pest 契约（Area3D、唯一 CollisionShape3D SphereShape3D 0.18、layer 2/mask 0/monitoring false/monitorable true、hp 5、_radius 0.55/_height 0.35/_speed 0.8、setup 入 pests 组/get_aim_plot、4+1 伤害经 on_pest_killed）；PestVisual（Visual 脚本=PestVisual.gd、MODEL_PATH/TARGET_SIZE 0.30、ResourceLoader.exists+load+as PackedScene+instantiate、正常模式 model/Visual/Model 有 mesh/旧 Body 隐藏/无碰撞/AABB 0.30m 三轴居中、缺失路径→fallback 旧红球可见无 Model→重建恢复、get_model_path、无动画/粒子/碰撞）；Pest.gd 逻辑函数无模型/碰撞改动；**Credits 19→20（第 19 Antler、第 20 Ladybug、header/source/注释 20、旧 19/18 头删除）、CREDITS 登记/probe/SOURCE 第 12 行、README/ASSET_LIST/ARCH_LAYERS 登记、D-028 单项例外**；**D-033**：RunState 描述/提示、阿豆逐字、fertilize_max=1、旧肥料常量删除、care 仅水+无虫、get_harvest_price/harvest_early 加算顺序、Plot 成功文本/死亡位置落点/射线层与排除、Boss 传参、BossPlot 死亡位置解析/旧方法删除/boss_core -1、行为值 45/75、82/112、136/408、166/438；**D-037**：USE_ANIMATIONS 四配置/方向/时长（草叉 yaw=180°/pitch=0°、0.4s 前刺 0.34m）、PlayerTool emit、四件实际播放并归零、消耗后延迟切换；当前 **997** 断言 |
| 15 | `m5_hud_test`（D-026 大改；D-030 BossWarning） | 结构/布局：1152×648 逻辑画布；ItemBar 5 槽/Number/SeedBadge/ItemInfo/Controls/保留节点原位；HUD layer 10、SpeechBubble layer 9；全部 Control mouse_filter IGNORE；新击败 toast 单行宽高实测落入 Toast 标签、无 autowrap；槽位/API 13 键；**15 类物品逐一** ItemInfo 两行逐字（含 boss_core `带回阿豆（F）结算`）与价值；图标懒创建/复用/释放/上限；初始 0 图标 0 视口；5 个全物品槽 → 5 个 `ItemIcon3D` / 5 个 SubViewport，全部 `UPDATE_ONCE`、无 `UPDATE_ALWAYS`；`ITEM_CONFIGS` 15 项全部非空路径、4 个新模型路径/符号/配置；`mushroom/base_core/elite_core/boss_core` 不再空路径 Fallback，缺失 override 时仍回退并显示 菇/核/强/霸核；未知 item 仍 `?`；暂停中商店购买联调；AmmoInfo 仅手枪/步枪显示（其余 13 类/空槽隐藏）；清理/InputMap；**D-029：project.godot 主场景 MainMenu + GameSettings autoload（HUD Controls 逐字回归仍通过）**；**D-030：`Root/BossWarning` Label/默认隐藏/IGNORE/逻辑矩形 96..1056 × 224..278/不遮 Crosshair/Toast/Prompt/ItemBar/26px+描边/居中/show_boss_warning 显示满 3.0s（1.5s、2.9s 仍显示，3.1s 隐藏）/show_toast 不覆盖/默认 3.0s/clear_boss_warning 立即隐藏并清文本/不暂停不改鼠标/全部 Control mouse_filter IGNORE/无按钮/操作行逐字**；**D-033：肥料 ItemInfo 提示 `左键：对作物施肥（每株最多 1 次，收获售价 +30）`（300×94 自动换行 3 行不截断）**；当前 2521 断言 |

测试脚本自行 `get_tree().quit(0/1)`，用 `[xxx_test] OK/FAIL ...` 打印断言；**10/10 PASS、178 条断言是 M1 历史**；
**历史断言/探针（历史标注）**：D-023 为 14/14 PASS、2637 断言；D-024 为 15/15 PASS、3448 断言；D-025 当时为 15/15 PASS、7991 断言；D-026 当时为 15/15 PASS、8654 断言（arch_layers=458）；D-027 当时为 15/15 PASS、8692 断言（arch_layers=496）；D-028 当时为 15/15 PASS、8699 断言（arch_layers=497）；这些旧数与旧截图仅历史。D-025 真实窗口验收 114 checks / 0 failed（1280×720 ×2 + 1920×1080 ×1；FPS ~200+、draw calls 114–117、primitives 4430）；D-024 为 75 checks、D-023 为 166 checks。
**D-034/v1.0.0-demo 发布时（历史）：15/15 PASS、断言总数 10005、0 FAIL**（分项：m1=16、m2_growth=198、m2_plot=303、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993；以上为 2026-12-16 全量复跑结果）。测试文件仍 15 个、不增删；D-033 增量：m2_growth +13、m2_plot +31、m3_economy +2、m3_coplant +3、m4_ritual +2、m4_boss +9、m5_tutorial +3、m5_inventory −2、arch_layers +63（合计 +124）；D-032 的 9881、D-031 的 9537、D-030 的 9499、D-029 的 8993、D-028 的 8699 等仅历史；未沿用旧数、未为凑数保留旧行为断言（原肥料 +15/品质 95/100、旧水肥成功文本、旧核心落点等旧断言全部替换）。
**D-037 后当前：15/15 PASS、断言总数 10015、0 FAIL**（m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=997；D-035 提示价与源码许可；D-036 发布；D-037 ViewModel 使用动画新增 4 条断言，arch_layers 993→997、总 10011→10015）。源码许可见根目录 `LICENSE`：**All rights reserved**（D-035，用户决定）；`GODOT_LICENSE.txt` 仅为 Godot 引擎许可。
**D-032 真实窗口验收**：探针 `Tests/_tmp/d032_growth_probe`（不入 git；真实窗口加载真实 Level01/HUD/Plot01–04/Pest/PauseMenu/CreditsPanel；真实按键选中种子/喷壶/肥料、真实左键种植/浇水/套种/施肥、真实 E；真实 ESC 与真实鼠标点制作名单；Pest 在 Plot 成长入口强制生成真实 Pest 场景节点，不改正式概率/生产代码）在 1280×720 与 1920×1080：**均 118 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖：缺水暂停（发芽 5s 照常、真实左键种植、成长显示 缺水暂停 + 水 0/1、≥2s 冻结、真实 E 只提示不收获/不改库存/金币/状态、真实喷壶左键浇水后 成长中、按剩余 5.0s 成熟（4.6–5.8s 实测，非 7.5s）、真实 E 收获入栏 45）；虫害暂停（真实浇水的胡萝卜、真实 Pest 节点 + Ladybug 模型、HUD Prompt/CropInfo 显示 虫害暂停 + 水 1/1 + 虫 1、≥2s 冻结、真实 E 不收获、真实 Pest 受击 4 伤害存活/第 5 伤害经 on_pest_killed 击杀、清完后从冻结进度按剩余时间成熟；绕圈半径 0.55/高度 0.35 实测；Ladybug AABB 0.30m 三轴居中、缺失路径回退旧红球、重建恢复、Visual 无碰撞）；混种双条件（真实左键种南瓜 + 暂停中真实左键套种/施肥、缺水+虫害暂停最长文案、Prompt 宽 739 逻辑像素 < 800 且 CropInfo 自适应扩至 702 逻辑像素、均在 1152×648 视口内且不与 HPBar/Timer/ItemBar 重叠、1280×720 实拍不截断、≥2s 冻结、真实 E 不收获、只浇水后仍 虫害暂停 且浇水冷却 2.1s 内从 5.0 降到约 2.8（冷却照常走）、清完最后一只才 成长中、从冻结进度按剩余约 10s 进入异变预警；Plot04 反向顺序只清虫仍 缺水暂停→浇水恢复）；Credits（真实 ESC 开 PauseMenu、真实鼠标点制作名单；20 条、header `全部 20 条必须展示署名`、第 19 Antler、第 20 Ladybug、全部 20 条仍在 label、可滚动并滚动到底部；两分辨率：1280×720 逻辑画布下卡片 1000×586 内、BackButton 在视口内；真实 ESC 先关子面板再关 PauseMenu）；性能：1280×720 avg_fps 298.9 / Engine fps 116 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 300.2 / Engine fps 102 / draw_calls 115 / primitives 6250（均在预算内，0 新粒子/音效）。另记录：最长混种 CropInfo 文本 702px，超出 Label 初始 544px 但由 Godot Label 最小尺寸自动向左扩展至 702px（x=434..1136，位于 1152 逻辑画布内），不截断、不溢出屏幕、不重叠其它 HUD；未改 HUD 布局/字体/autowrap/节点。
**D-033 真实窗口验收**：探针 `Tests/_tmp/d033_probe`（不入 git；真实窗口加载真实 Level01/HUD/Plot01–04/BossPlot/ShopPanel/GuideNPC/SpeechBubble/CreditsPanel；真实按键选种子/喷壶/肥料、真实左键种植/浇水/施肥、真实 E/F、真实鼠标点 ShopPanel 购买/关闭）在 1280×720 与 1920×1080：**均 156 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖：ShopPanel 9 项（S01/S06 新描述逐字可见、布局不截断、锁定/购买/步枪核心规则/关闭按钮）；普通地块 `浇水成功！` 与第 2 次 `水量已够（1/1）`；南瓜成熟后真实施肥成功、HUD `肥 1/1` / `品质 80，价值 112 金`、第 2 次 `施肥已达上限（1/1）` 不消耗、真实 E 收获 112；直接收获 45/82/75/112；普通怪死亡位置基础核心 166（不落田地中心、y=地面 0+0.35、真实 E 拾取）；混种体强化核心 438（死亡 xz）；BossPlot 仪式文案不变；二阶段召唤精英击杀无掉落；Boss 空中 4.6m 死亡 → `BossCorePickup` 在死亡 xz 地面 0.35、value/ammo=-1、真实 E 拾取、旧玩家侧/地块中心落点不再使用；阿豆组 1 第 3 句新文本（真实 F 触发组 1 + 真实 E 翻页）；HUD 肥料提示逐字且 300×94 自动换行 3 行（multiline 宽 285/高 60）不截断；Credits 仍 20 条；HUD 根 15 节点/操作行/布局不变。另：两分辨率探针均保存 5 张对应截图（1920 运行写 `docs/images/m5_d033_*`，1280 运行写 `Tests/_tmp/d033_shots/`）。
**D-031 真实窗口验收（回归；D-033 后已更新并复跑）**：探针 `Tests/_tmp/d031_text_probe`（不入 git；真实窗口加载真实 Level01/HUD/ShopPanel/GuideNPC/SpeechBubble；真实 E/F 与真实鼠标点击）在 1280×720 与 1920×1080：**均 134 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖：数据（5 组组名、4/5/3/3/1、16 句逐字、无旧术语、API 越界/副本）；ShopPanel（真实 E 打开、9 项新描述与步枪 `price_text` 逐字、布局不截断、锁定/购买/关闭与步枪核心规则）；阿豆气泡（真实 E/F 翻页与触发、组名/提示）；D-031 文本探针在本轮未改任何 D-031 文案/商店文本，两分辨率复跑通过。
**D-029 真实窗口验收（历史标注；D-030 后制作名单 19 条）**：探针 `Tests/_tmp/d029_menu_probe`（不入 git，持久根 + 驱动）在 1280×720 与 1920×1080 真实窗口/真实键鼠：**均 89 checks / 0 failed**。覆盖 MainMenu 标题/5 按钮 → 真实点击开始 → Level01 未暂停/鼠标捕获/真实 W 可移动；真实 ESC 开/关暂停、继续按钮；设置三路真实滑条与 AudioServer dB/GameSettings 一致、全屏开/关恢复、恢复默认、操作说明 12 行、制作名单 18 条必须展示署名（D-029 当时；D-030 起 19 条）；PauseMenu 子面板 ESC 优先级、ShopPanel/失败面板 ESC 优先级、失败面板 ESC 不可关、真实 R 重开、暂停→返回主菜单；5 HUD 图标/5 SubViewport 全 `UPDATE_ONCE`；perf：1280×720 avg_fps 322.6 / Engine fps 107 / draw_calls 130 / primitives 23506；1920×1080 avg_fps 326.1 / Engine fps 115 / draw_calls 130 / primitives 24082；活动粒子 0；日志仅证书白名单噪声、0 SCRIPT ERROR。旧 D-028 探针 146 checks 作为布局基线保留。
**D-030 真实窗口验收（历史/回归；D-033 后复跑）**：探针 `Tests/_tmp/d030_boss_probe`（不入 git；真实窗口加载真实 Level01/Player/BossPlot/GuideNPC/PauseMenu；E/F/ESC 为真实键事件；D-032 起 Credits 断言 19 → 20 并新增 Ladybug 检查；D-033 更新霸主核心死亡位置预期）在 1280×720 与 1920×1080：**均 242 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。D-031 后 239/0、D-032 后 240/0、D-033 后 242/0（两分辨率）。覆盖：一阶段 charge→spikes 顺序/伤害/破绽 ×3、地刺 0.8s/3 点/15 伤害/表面红圈 1.3m（表面 +0.03）/Antler 3 个（表面锚定、AABB 1.2m、0.22s 内冒出并底对齐、1.1s 内释放）/地刺 HUD 字幕/跳跃不免疫/走出红圈安全/PlatformA 顶面生成地刺并命中；二阶段转阶段（中断、SHIFT 1.0s、2 只强化萝卜怪 kind/HP/父节点/无 plot/±(3,1,0)/一次、旧红圈清除、新 toast 逐字）、循环 spikes→spores→quake→spikes 与 1.8s 破绽；孢子 5 发/7.5 m/s（0.25s 位移 ≈1.875m）/5 条扇形前摇；震地 3.0s 红区（`QuakeGroundWarning`：红 4 片 = 地面 30×30 y=0.03 + StepA/B + CoverG；绿 2 片 = PlatformA/B 顶面 y=1.53 3×3）、HUD 字幕逐字且真实时间约 2.6s 仍显示、Boss 1.0s 升 4.0m/2.5s/3.0s 落地 y 精确恢复/xz 不变、跳起期间 `take_damage` 有效 ×1、落地后红区与字幕清理、精英 HP 400 不变；震地各场景 地面 50 / PlatformA 0 / PlatformB 0 / StepA 50 / CoverG 50 / 地面跳起 50 / 高台跳起 50；强化萝卜怪近战 地面 20、高台（水平 0.7m ≤1.5、垂直 1.6m >1.0）0；击败→1 个霸主核心→真实 E 拾取→交付前 E 不结算（重复 2 次）→真实 F 立即结算→ESC→E 重看最后一句→E 重开→ESC；D-029/D-032 冒烟（3 条音频总线、PauseMenu 打开/关闭、SettingsPanel、CreditsPanel 20 条且第 19 条 Antler / 第 20 条 Ladybug、header `全部 20 条必须展示署名`、MainMenu 标题/5 按钮/Credits 20 条）。perf：D-030 当时 1280×720 three_antlers avg_fps 312.5 / Engine fps 108 / draw_calls 118 / primitives 10508；quake_warning_overlay avg_fps 309.3 / fps 278 / draw_calls 125 / primitives 9752；1920×1080 three_antlers avg_fps 315.8 / fps 92 / draw_calls 111 / primitives 4582；quake_warning_overlay avg_fps 309.3 / fps 278 / draw_calls 118 / primitives 3826；活动粒子 0（均在预算内）。
**历史探针（历史标注）**：D-028 `Tests/_tmp/d028_layout_probe` 1280×720 / 1920×1080 各 146 checks / 0 failed（D-028 最终布局证据，D-029 后计数为其历史基线）；D-027 `Tests/_tmp/d027_shop_probe` 各 29 checks / 0 failed（其旧位置/朝向由 D-028 取代）；D-026 `Tests/_tmp/d026_window_probe` 各 121 checks / 0 failed（perf：avg_fps 300.0、Engine fps 95–139、draw calls 121–123、primitives 5130、活动粒子 0；5 图标 5 SubViewport 全 `UPDATE_ONCE`）；均为历史，不再作为当前整体验收基线。
D-022 的真实窗口输入探针（`Tests/_tmp/d022_input_probe.gd`，不入 git）保留为历史（D-025 已取代旧物品栏输入口径）；D-023 的截图/验收探针放 `Tests/_tmp/d023_*`、D-024 的 HUD 截图/验收探针放 `Tests/_tmp/d024_*`、D-025 的探针放 `Tests/_tmp/d025_*`、D-026 的探针放 `Tests/_tmp/d026_*`、D-027 的探针放 `Tests/_tmp/d027_*`、D-028 的探针放 `Tests/_tmp/d028_*`、**D-029 的探针放 `Tests/_tmp/d029_*`**（`d029_menu_probe`：持久根驱动 + 真实键鼠；运行需 `-KeepMenu`，用 `-ShotFrames 590`；均不入 git）、**D-030 的探针放 `Tests/_tmp/d030_*`**（截图探针 `d030_shot_*.tscn` + 真实窗口探针 `d030_boss_probe`；均不入 git）、**D-031 的探针放 `Tests/_tmp/d031_*`**（`d031_text_probe`：真实窗口文本/布局/购买/对话验收；截图用既有 DevTools `-InteractCount`/`-GuideGroup`/`-Tutorial`/`-Yaw` 参数；均不入 git）、**D-032 的探针放 `Tests/_tmp/d032_*`**（`d032_growth_probe.tscn/.gd`：真实窗口真实键鼠成长暂停/恢复/Ladybug/Credits 验收与 5 张 `m5_d032_*` 截图；均不入 git）、**D-033 的探针放 `Tests/_tmp/d033_*`**（`d033_probe.tscn/.gd`：真实窗口文本/水肥/收获/核心落点/Boss 核心/阿豆台词/Credits 验收与 5 张 `m5_d033_*` 截图；均不入 git）。

## 9. 构建与导出：`tools/build_exe.ps1`

参数：`-Preset`（`Windows Desktop`）、`-ExeName`（`SowMelons`）、`-Version`（`1.0.1-demo`）、`-Godot`、
`-OutDir`（`build`）、`-DistDir`（`dist`）、`-RebuildIcon`、`-NoImport`、`-NoSmokeTest`、`-NoZip`。
流程（5 步）：图标（缺失 / 过期时渲染 `icon.svg` → ICO，需 Python + Pillow）→ headless 导入 → headless 导出
release（`embed_pck=true` 单文件 exe）→ 窗口冒烟测试（实拍一张截图 + 扫日志）→ 打包
`dist/SowMelons-win64-v<Version>.zip`；**D-034 起**先 staging 到 `build/package`，包含 `SowMelons.exe`、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v<Version>.md`、`Assets/Licenses/CREDITS.md` 与 `GODOT_LICENSE.txt`；**D-036 起**加入根 `LICENSE`（发布包共 7 项）；任一必需文件缺失即构建失败。同样先校验引擎 `4.8.*`。
`export_presets.cfg`：Windows Desktop / x86_64 / `embed_pck` / D3D12；`application/icon="res://icon.ico"`；**D-034 起 exclude_filter=`build/*,dist/*,logs/*,tools/*,Tests/*,docs/*,_inbox/*`**，防止编辑器缓存与开发文件进入 PCK。

**D-034 发布构建**：`tools/build_exe.ps1` 默认 `-Version 1.0.0-demo`；执行完整导入、导出、窗口冒烟实拍与 zip 打包，zip 解压后独立目录 + 独立 APPDATA 试跑；隔离验证记录与 SHA256 见 HANDOFF/DECISIONS D-034。`GODOT_LICENSE.txt` 为 Godot Engine 许可，不代表项目源码许可。

**D-036 发布构建（v1.0.1-demo）**：默认 `-Version 1.0.1-demo`；zip 含 exe、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.0.1-demo.md`、`LICENSE`、`GODOT_LICENSE.txt`、`Assets/Licenses/CREDITS.md`；`export_presets.cfg` 文件/产品版本 `1.0.1.0`。构建产物 exe 108,625,400 bytes、zip 40,347,744 bytes、SHA256 `FFFA38D111A9CB0F592085538C9960CBD3320076FA71F4FB79A47ED226672751`；`check` 与 15/15 测试（10011 断言）通过；隔离解压 + 独立 APPDATA 启动主菜单 1280×720、Level01 1280×720/1920×1080 均通过，日志仅证书白名单噪声。`GODOT_LICENSE.txt` 仍仅代表 Godot Engine 的 MIT 许可；项目源码许可见根 `LICENSE`（D-035/D-036）。

**D-034 定稿**：4 个占位 SFX 为最终音频，Music 留空；占位音效可重新生成：`python tools/gen_placeholder_audio.py` → `Assets/Audio/SFX/{shot,hurt,recycle}.wav`
（22.05kHz/16bit/单声道；D-003 下 wav 不入 git，该脚本保证干净 clone 可复现）。

## 10. 性能与视觉验收预算

1080p 60 FPS；单场景 draw call < 800；每模型材质 ≤ 2；纹理 ≤ 1024（UI 除外）；同时粒子 < 300；不透明优先。
视觉验收：`dev.ps1 shot -Name <name>` → `read_image` 自查 + 用户试玩；留证截图复制到 `docs/images/`。
`DevTools` 截图协议参数（`--` 之后）：`--shot`、`--shot-frames`、`--shot-camera`、`--player-pos`、
`--pitch` / `--yaw`、`--grow-plots`、`--interact` / `--use-tool` / `--harvest`、
`--seed` / `--tool` / `--cores` / `--elite-cores` / `--boss-seed` / `--ritual` / `--boss-telegraph` / `--boss-phase2` /
`--result` / `--failure` / `--tutorial` / `--guide-group` / `--interact-count`；**D-025 新增/调整**：
- `--grant-items=<item_id[=value],...>`（dev.ps1 `-GrantItems`）：授予任意 15 种 item_id（含 `boss_core`；value 省略用 `RunState` 调试默认值：mushroom 20 / carrot 45 / pumpkin 82 / base_core 150 / elite_core 450，boss_core 无 value 默认、保存 value=-1/ammo=-1；支持 `=` 指定值）；超出 5 格/未知项忽略并打印 WARNING（不 `push_error`）、不中断；每成功入栏自动选中该槽。
- `--select-slot=<1..5>`（dev.ps1 `-SelectSlot`）：选中任意槽（含空槽）；在全部授权与 `--seed`/`--tool` 之后**最后**应用。
- `--drop-item`（dev.ps1 `-DropItem`）：约第 **20** 帧调用 `PlayerTool.debug_drop_item()`（Q 丢弃当前选中 → 生成 `ItemPickup`）。
- `--deliver-item`（dev.ps1 `-DeliverItem`）：约第 **16** 帧调用 `PlayerTool.debug_deliver()`（F 直接交付选中物品；需在阿豆 ≤2.8m 内，否则无动作）；**D-026：选中 `boss_core` 时走 GuideNPC 新 F 交付结算流程（先确认 ResultPanel 存在、移除核心、标组 4 已读、收气泡、立即 `open()`；不折金币）**。
- `--grant-tools=<id,id>`（dev.ps1 `-GrantTools`）：按输入逐件加入工具/武器（`pitchfork/watering_can/pistol/rifle`，不 dedup），每成功 add 后自动选中，最终选中最后加入项；可被 `--tool`/`--select-slot` 覆盖。
- `--give-seeds=<id>:<n>,...` / `--grant-seeds=<id>:<n>,...`（dev.ps1 `-GrantSeeds`；两者等价）：`carrot:2,pumpkin:1,boss:1` → 逐件加入 `carrot_seed`/`pumpkin_seed`/`boss_seed` 物品，自动选中最后加入项。
- `--seed=<carrot|pumpkin|boss|完整 item_id>`：选中第一个对应种子槽；`--tool=<id>`：选中第一个对应工具/武器槽；二者在全部授权后、`--select-slot` 之前应用。
- `--cores=<n>`：加 n 个 `base_core`（value 150）；`--elite-cores=<n>`：加 n 个 `elite_core`（value 450）；均入栏并自动选中；`--boss-seed`：加 `boss_seed` 并置 `guide_elite_core_obtained=true`（解锁霸主种子），自动选中。
- `--ritual`（第 12 帧）：不再走旧 E/F 流程；必要时补霸主种子/喷壶/肥料/强化核心到空槽，按 BossPlot 阶段逐一选中物品调用 `plant_boss_seed()` → `water_crop()`（选中喷壶，不消耗）→ `fertilize_crop()`（选中肥料，成功消耗）→ `feed_elite_core()`（选中强化核心，只消耗选中的那枚）→ `debug_advance_ritual(5.1)`；满格/缺方法时 WARNING 并跳过。
- **D-025 删除**：`--fertilize`（旧参数）及 `dev.ps1 -Fertilize`。
- **帧触发顺序**：`--interact` 第 **10** 帧（E 一次）；`--grow-plots`、`--ritual` 第 **12** 帧；`--use-tool` 第 **14** 帧（使用当前选中物品）；`--boss-telegraph`/`--boss-phase2` 与 `--deliver-item` 第 **16** 帧；`--harvest`（E 交互）与 `--result`/`--failure` 第 **18** 帧；`--drop-item` 第 **20** 帧。全部仅带 `--shot` 生效；无 `--shot` 零副作用、`set_process(false)`。
- **执行顺序**：全部授权类参数按 CLI 出现顺序逐件入栏（每成功 add 后自动选中该槽）→ `--seed` → `--tool` → `--select-slot`（最后覆盖）→ `--guide-group`（阶段/解锁标记）。
- `--tutorial` 语义 = 强制阿豆气泡自动首显（不暂停）；headless（`check`/测试）与 `--shot` 默认跳过自动冒泡；`--guide-group=<0..4>` 只置阶段/解锁标记、不自动冒泡（D-026：`4` 不生成霸主核心、不自动结算）；`--boss-seed` 顺带置强化核心已获得；`--interact-count=<n>`（`-InteractCount`，1..10，隐含 `--interact`，第 10 帧连续触发 N 次 E、遇暂停停止）——D-026 起组 4 交付前 E 只轮播最后一句、不打开结算（`-GuideGroup 4 -InteractCount 2` 不再能结算）；组 2 第 2 句长文案（`-GuideGroup 2 -InteractCount 2`）仍可用。`DevTools.is_tutorial_suppressed()` / `is_tutorial_forced()` 名称保留（语义：气泡自动显示的抑制/强制）。
- **D-030 Boss 调试参数（仅 `--shot` 生效，第 16 帧）**：`--boss-telegraph=<charge|spikes|spores|quake>`（dev.ps1 `-BossTelegraph`；slam 已删除，未知值只 WARNING 跳过；spikes=3 个表面红圈 + 地刺 HUD 字幕、quake=全地面红区 + 高台安全标记 + 震地 HUD 字幕保持、spores=5 条扇形前摇、charge=红线；`debug_show_telegraph` 不移动 Boss/不造成伤害）；`--boss-phase2`（`-BossPhase2`）调 `Boss.debug_enter_phase_two()` 走 D-030 转阶段（SHIFT 1.0s/召唤 2 只强化萝卜怪/重置招式表/新 toast）；`DevTools.BOSS_TELEGRAPH_VALUES = ["charge", "spikes", "spores", "quake"]`。
- **D-029 菜单参数（仅 `--shot` 生效）**：`--keep-menu`（dev.ps1 `-KeepMenu`）：保持 MainMenu 为当前场景、不自动旁路、不应用开发覆盖；帧计数/截图照常。`--open-menu=<pause|settings|controls|credits>`（dev.ps1 `-OpenMenu`）：Level01 帧计数第 8 帧打开 PauseMenu（若未打开）并打开对应子面板；无 pause_menu 时 WARNING 跳过；未知值在 `--shot` 下 WARNING。`DevTools.is_shot_mode()` / `should_skip_menu()` 为只读方法。默认 `--shot`（无 `-Scene`、无 `-KeepMenu`）会在真实主场景 MainMenu 的 `_ready` 中自动旁路到 Level01；主菜单等待期间 DevTools 不累加 `_frame_count`、不应用覆盖、不打印覆盖相关 ERROR，Level01 成为当前场景并 ready 后才应用覆盖并开始计数；旧 D-026/D-028 不带 `-Scene` 的截图命令仍按帧工作；`-Scene` 探针场景行为不变，`_apply_dev_overrides()` 仍可直接调用。
- **D-032 `--grow-plots` 语义**：`--grow-plots=<seconds>`（dev.ps1 `-GrowPlots`）仍只对每个 Plot 调用 `debug_advance(seconds)` 推进时间，**不会自动浇水或清虫**；未浇水/有虫的作物会停在 GROWING、进度冻结（不再有 ×1.5 兜底）。因此调试/截图必须经过真实照料，或在测试中显式布置水/虫状态；`Plot.debug_advance` 本身语义不变（仍只是 `_crop.tick` 推进，不修改水/虫/成长门槛）。
自动售货机/结算面板打开时树暂停，但 DevTools 为 `PROCESS_MODE_ALWAYS` 仍可截图与退出；暂停时 `PlayerTool.debug_use_tool()/debug_drop_item()/debug_deliver()` 均返回 false 不生效。
**HUD 画布逻辑尺寸 1152×648**（`canvas_items` 拉伸，1280×720 与 1920×1080 等比缩放）。**D-025 HUD 关键逻辑坐标（1152×648，实测）**：`HPBar` 16..248 × 12..42；`TimerLabel` y=48；`Debug` y=78；`ItemBar` 326..826 × 520..612（5 槽：326..418 / 428..520 / 530..622 / 632..724 / 734..826，各 92×92、间隔 10）；每槽 `Number` 槽内 (8,4) 24×22、`SeedBadge` 槽内 (58,4) 28×22、`Icon` 槽内 (4,4) 84×84；`ItemInfo` 16..316 × 510..604（300×94）；`Controls` 16..1136 × 618..640（13px，实测文本宽 576）；`Prompt` 176..976 × 476..506（顶 -172 / 底 -142）；`AmmoInfo` 892..1136 × 508..538；`GoldLabel` 892..1136 × 544..574；`BossBar` 256..896 × 10..34；`CropInfo` 592..1136 × 12..40；`Toast` 256..896 × 372..408；**D-030 `BossWarning` 96..1056 × 224..278（Label、26px、outline 6、默认隐藏、mouse_filter=IGNORE、屏幕中间偏上，不遮 Crosshair 566..586×308..340 / Toast / Prompt / ItemBar；`show_boss_warning(text, duration=3.0)` 以 delta 计时显示满 duration 秒、`clear_boss_warning()` 立即隐藏；`show_toast` 不覆盖）**；`BOTTOM_RESERVED=184`。`ShopPanel` 9 项（D-025 起 1040×541、无 ScrollContainer；`ShopPanel.tscn` 未改）；**D-031：真实窗口 probe 实测 9 项按钮/新描述文字均在面板/视口内、不截断/不溢出（锁定与全解锁两态、autowrap WORD_SMART）、步枪价格展示文本逐字完整**；**D-032：最长混种 CropInfo 文本宽 702 逻辑像素，Label 因最小尺寸自适应向左扩至 x=434..1136（x 起点由 592→434，右缘不变，仍在 1152 视口内），不截断、不与 HPBar/TimerLabel/ItemBar 重叠；Prompt 最长混种双条件文本宽 739px < 固定宽 800；未改 HUD 布局、字体、autowrap 或节点**；**D-033：真实窗口探针两分辨率复核 ShopPanel 9 项（含 S01/S06 新描述）布局不截断；普通地块水/肥成功 toast 不改 HUD 布局/节点（HUD 根仍 15 节点）；ItemInfo 肥料新提示 300×94 自动换行 3 行（multiline 宽 285/高 60）不截断、不与 HPBar/Timer/ItemBar 重叠**。
真实窗口下气泡“投影可见”才显示：出生默认视角阿豆在画面左侧外时自动首显仍发生（逻辑打开）但投影不可见、HUD 为正常提示「按 E 与阿豆对话 · 按 F 交付选中物品」，转向阿豆即可看到；**拍气泡截图统一加 `-Yaw 58` 面向阿豆**；组 0 用 `-Tutorial -Yaw 58`（D-031 共 4 句：`-Tutorial -InteractCount 3` 拍第 4 句），组 1–4 用 `-GuideGroup N -Interact -Yaw 58`（D-031 组 1 共 5 句：`-GuideGroup 1 -InteractCount 2/4` 拍第 2/4 句）；**D-026 组 4 交付前最后一句**用 `-GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -Interact -Yaw 58`（气泡提示 `按 E 继续 ▸`）；**交付结算**用 `-GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -DeliverItem -Yaw 58`（F 交付后直接 ResultPanel；`-Result` 仍可调试直开）；自动售货机用 `-PlayerPos "-5.269635,1.05,8.0" -Yaw 180 -Interact`（解锁加 `-GuideGroup 2`/`-GuideGroup 3`）。headless 视为在镜头内，测试不受影响。
`Tests/_tmp/d019_showcase_*.tscn`、`d021_showcase_*`、`d022_showcase_*` 为历史验收截图探针（不入 git，可复用）；D-022 的 `d022_input_probe.gd` 保留为真实输入探针；D-023 新增 `Tests/_tmp/d023_*` 探针；D-024 的 HUD 探针放 `Tests/_tmp/d024_*`；D-025 的探针放 `Tests/_tmp/d025_*`；**D-026 的探针放 `Tests/_tmp/d026_*`**（`d026_window_probe` 真实窗口 1280×720 / 1920×1080 各 121 checks / 0 failed；`d026_visual_probes.gd` 与 `d026_mushroom_probe.tscn`/`d026_core_probe.tscn`/`d026_boss_drop_probe.tscn` 世界素材截图探针；**D-028 的探针放 `Tests/_tmp/d028_*`**（`d028_layout_probe` 真实窗口 1280×720 / 1920×1080 各 146 checks / 0 failed；`d028_overview_probe` 用于隐藏 HUD 的 OverviewCamera 总览截图；均不入 git）。
**D-033 截图（5 张，当前；已落盘 `docs/images/`；旧截图不重拍、保留为历史）**：探针 `Tests/_tmp/d033_probe`（不入 git）真实窗口验收 1280×720 / 1920×1080 各 **156 checks / 0 failed**（日志仅证书噪声、0 SCRIPT ERROR）。命令：
`$env:APPDATA = (Join-Path (Get-Location) '.engine_data'); tools\engine\godot.exe --path . --windowed --resolution 1920x1080 res://Tests/_tmp/d033_probe.tscn --log-file logs\qa_d033_probe_1920.log -- --shot=res://Tests/_tmp/qa_d033_ignore.png --shot-frames=999999`（1280×720 同理；1920 运行写 `docs/images/m5_d033_*`，1280 运行写 `Tests/_tmp/d033_shots/`）。
- `m5_d033_shop_texts.png`（1920×1080；自动售货机 9 项：S01 草叉 `可以用来对付害虫，也可以用来对付作物`、S06 手枪 `七步之内，枪又准又快` 逐字可见、不截断）
- `m5_d033_water_success.png`（1920×1080；普通地块浇水成功 toast `浇水成功！` + CropInfo 水 1/1、肥 0/1）
- `m5_d033_fertilize_pumpkin_112.png`（1920×1080；成熟南瓜真实施肥成功 `施肥成功！`、`肥 1/1`、Prompt/CropInfo `品质 80，价值 112 金`、ItemInfo 肥料新提示）
- `m5_d033_core_death_drop.png`（1920×1080；施肥普通怪死亡位置基础核心 166，HUD `按 E 拾取 基础核心（价值 166 金）`，不落田地中心）
- `m5_d033_boss_core_death.png`（1920×1080；Boss 空中死亡后霸主核心位于 Boss 死亡 xz 的地面 +0.35，HUD `按 E 拾取 霸主核心`，非旧玩家侧/BossPlot 落点）
**D-032 截图（5 张，历史标注；D-033 起保留为历史；已落盘 `docs/images/`；旧截图不重拍、保留为历史）**：探针 `Tests/_tmp/d032_growth_probe`（不入 git）真实窗口验收 1280×720 / 1920×1080 各 **118 checks / 0 failed**（日志仅证书噪声、0 SCRIPT ERROR；perf：1280 avg_fps 298.9 / Engine fps 116 / draw_calls 115 / primitives 6250；1920 avg_fps 300.2 / Engine fps 102 / draw_calls 115 / primitives 6250）。命令：
`$env:APPDATA = (Join-Path (Get-Location) '.engine_data'); tools\engine\godot.exe --path . --windowed --resolution 1920x1080 res://Tests/_tmp/d032_growth_probe.tscn --log-file logs\qa_d032_growth_probe_1920.log -- --shot=res://Tests/_tmp/qa_d032_ignore.png --shot-frames=999999`（1280×720 同理）。探针自行保存：1920×1080 运行写 water_paused / pest_paused / resumed_mature / credits_ladybug；1280×720 运行写 both_paused_1280；其它组合写 `Tests/_tmp/d032_shots/`。
- `m5_d032_water_paused.png`（1920×1080；未浇水胡萝卜：HUD Prompt 与顶部 CropInfo 均显示 `缺水暂停`，水 0/1、虫 0，进度冻结 10%）
- `m5_d032_pest_paused.png`（1920×1080；已浇水胡萝卜 + 真实 Pest 的新 Ladybug 视觉：显示 `虫害暂停`，水 1/1、虫 1）
- `m5_d032_both_paused_1280.png`（1280×720；混种双条件 `缺水+虫害暂停` 最长 Prompt/CropInfo，验证 1280 不截断/不溢出/不重叠）
- `m5_d032_resumed_mature.png`（1920×1080；浇水并清完害虫后恢复成长、按原时间成熟可收割，水 1/1、虫 0）
- `m5_d032_credits_ladybug.png`（1920×1080；游戏内 CreditsPanel 滚动到底部，第 20 条 Ladybug 原文可见、上方仍有 Antler 第 19 条）

**D-031 截图（7 张，历史标注；D-032 起保留为历史；已落盘 `docs/images/`；旧截图不重拍）**：
- `m5_d031_shop_texts.png`：`shot -Name m5_d031_shop_texts -Resolution "1920x1080" -PlayerPos "-5.269635,1.05,8.0" -Yaw 180 -Interact -ShotFrames 90`（1920×1080；自动售货机全 9 项新描述 + 步枪价格展示文本 `300金且物品栏内至少有一个基础核心`）
- `m5_d031_shop_texts_1280.png`：同命令 `-Name m5_d031_shop_texts_1280 -Resolution "1280x720"`（1280×720；同内容，验证不溢出/不截断）
- `m5_d031_dialogue_g0.png`：`shot -Name m5_d031_dialogue_g0 -Resolution "1920x1080" -Tutorial -InteractCount 3 -Yaw 58 -ShotFrames 90`（1920×1080；组 0 第 4 句 `最好再买一些防身的东西，比如草叉。` + 提示 `按 E 继续 ▸`）
- `m5_d031_dialogue_g1_water.png`：`shot -Name m5_d031_dialogue_g1_water -Resolution "1920x1080" -GuideGroup 1 -InteractCount 2 -Yaw 58 -ShotFrames 90`（1920×1080；组 1 第 2 句 喷壶/停止生长）
- `m5_d031_dialogue_g1_pests.png`：`shot -Name m5_d031_dialogue_g1_pests -Resolution "1920x1080" -GuideGroup 1 -InteractCount 4 -Yaw 58 -ShotFrames 90`（1920×1080；组 1 第 4 句 害虫）
- `m5_d031_dialogue_g2.png`：`shot -Name m5_d031_dialogue_g2 -Resolution "1920x1080" -GuideGroup 2 -InteractCount 1 -Yaw 58 -ShotFrames 90`（1920×1080；组 2 第 1 句 基础核心能源）
- `m5_d031_dialogue_g3.png`：`shot -Name m5_d031_dialogue_g3 -Resolution "1920x1080" -GuideGroup 3 -InteractCount 2 -Yaw 58 -ShotFrames 90`（1920×1080；组 3 第 2 句 霸主种子危险）

真实窗口验收探针 `Tests/_tmp/d031_text_probe`（D-031 当时两分辨率各 134 checks / 0 failed；D-032 后回归复跑仍各 **134 checks / 0 failed**，日志仅证书白名单噪声、0 SCRIPT ERROR）；命令：`tools\engine\godot.exe --path . --windowed --resolution 1280x720 res://Tests/_tmp/d031_text_probe.tscn --log-file logs\qa_d031_text_probe_1280.log -- --shot=res://Tests/_tmp/qa_d031_text_probe_ignore.png --shot-frames=999999`（1920×1080 同理；DevTools 自动截图被 `--shot-frames=999999` 关闭，探针自行退出）。

**D-029 截图（5 张，历史标注；D-030 起制作名单 19 条；已落盘 `docs/images/`；旧截图不重拍、保留为历史）**：
- `m5_d029_main_menu.png`：`shot -Name m5_d029_main_menu -Resolution "1920x1080" -KeepMenu -ShotFrames 60`（真实主菜单：标题 + 5 按钮）
- `m5_d029_pause_menu.png`：`shot -Name m5_d029_pause_menu -Resolution "1920x1080" -OpenMenu pause -ShotFrames 90`（Level01 内 ESC 暂停的 PauseMenu）
- `m5_d029_settings.png`：`shot -Name m5_d029_settings -Resolution "1920x1080" -OpenMenu settings -ShotFrames 90`（三路音量 + 全屏 + 恢复默认/返回）
- `m5_d029_controls.png`：`shot -Name m5_d029_controls -Resolution "1920x1080" -OpenMenu controls -ShotFrames 90`（操作说明 12 行）
- `m5_d029_credits.png`：`shot -Name m5_d029_credits -Resolution "1920x1080" -OpenMenu credits -ShotFrames 90`（制作名单顶部署名列表；D-029 当时全文 18 条，D-030 起 19 条由测试/探针校验；旧图不重拍）
真实窗口探针命令（两分辨率各 **89 checks / 0 failed**；`dev.ps1` 固定 `--quit-after 600`，探针用 `-ShotFrames 590`，不要用 600+）：
`shot -Scene res://Tests/_tmp/d029_menu_probe.tscn -Name qa_d029_menu_1280 -Resolution "1280x720" -KeepMenu -ShotFrames 590`；
同命令 `-Name qa_d029_menu_1920 -Resolution "1920x1080"`。探针通过持久根驱动保留真实 MainMenu/Level01 流程，覆盖真实鼠标键盘的开始游戏、暂停、设置、操作说明、制作名单、ESC 优先级、R 重开、返回主菜单、性能与 5 图标 `UPDATE_ONCE`；日志仅证书噪声、0 SCRIPT ERROR。perf：1280 avg_fps 322.6 / Engine fps 107 / draw_calls 130 / primitives 23506；1920 avg_fps 326.1 / Engine fps 115 / draw_calls 130 / primitives 24082；活动粒子 0。
**D-030 截图（5 张，历史标注；D-031 后保留为历史；已落盘 `docs/images/`；旧截图不重拍）**：
- `m5_d030_spikes_antlers.png`：`shot -Scene res://Tests/_tmp/d030_shot_spikes_antlers.tscn -Name m5_d030_spikes_antlers -Resolution "1920x1080" -ShotFrames 90`（1920×1080；地刺 ACTIVE：3 个 Antler 从地面冒出；探针用真实 BossPlot 仪式召唤 Boss、`debug_show_telegraph("spikes")` + `debug_trigger_active()` 后在 0.12s 冒出/0.35s 停留窗口内暂停场景树等截图）
- `m5_d030_spikes_platform.png`：`shot -Scene res://Tests/_tmp/d030_shot_spikes_platform.tscn -Name m5_d030_spikes_platform -Resolution "1920x1080" -ShotFrames 90`（1920×1080；真实玩家站 PlatformA 顶面中心 + `debug_show_telegraph("spikes")` 的 3 个表面红圈落在 PlatformA 顶面 + HUD 地刺字幕；探针自由相机侧上方拍摄）
- `m5_d030_quake_warning.png`：`shot -Scene res://Tests/_tmp/d030_shot_quake_warning.tscn -Name m5_d030_quake_warning -Resolution "1920x1080" -ShotFrames 90`（1920×1080；玩家站 PlatformB 顶面 + `debug_show_telegraph("quake")`：地面/StepA/StepB/CoverG 红、PlatformA/B 绿色安全标记 + HUD 字幕 `霸主南瓜高高跃起 —— 登上高台躲避震地！`）
- `m5_d030_quake_warning_1280.png`：同命令 `-Name m5_d030_quake_warning_1280 -Resolution "1280x720"`（1280×720 字幕不截断）
- `m5_d030_phase2_elites_spores.png`：`shot -Scene res://Tests/_tmp/d030_shot_phase2_elites_spores.tscn -Name m5_d030_phase2_elites_spores -Resolution "1920x1080" -ShotFrames 90`（1920×1080；`debug_enter_phase_two` 后 2 只强化萝卜怪站位于 Boss 两侧 + `debug_show_telegraph("spores")` 5 条扇形前摇 + 新 toast）
截图探针 `Tests/_tmp/d030_shot_probe.gd` + `d030_shot_*.tscn`（不入 git）；真实窗口验收探针 `Tests/_tmp/d030_boss_probe`（不入 git）两分辨率各 **239 checks / 0 failed**（见 §8 的 D-030 真实窗口验收；命令：`tools/engine/godot.exe --path . --windowed --resolution 1280x720 res://Tests/_tmp/d030_boss_probe.tscn --log-file logs/qa_d030_probe_1280.log -- --shot=res://Tests/_tmp/qa_d030_probe_ignore.png --shot-frames=999999`；1920×1080 同理；DevTools 自动截图被 `--shot-frames=999999` 关闭，探针自行退出）。
**D-028 截图（4 张，历史标注；已落盘 `docs/images/`；旧截图不重拍、保留为历史）**：
- `m4_d028_layout_overview.png`：`shot -Scene res://Tests/_tmp/d028_overview_probe.tscn -Name m4_d028_layout_overview -Resolution "1920x1080" -ShotFrames 40`（1920×1080；临时探针加载 Level01，使用内置 `OverviewCamera`，隐藏 HUD/SpeechBubble 并停用 spawner 以清除遮挡；四块田、BossPlot、CoverG、飞船旁售货机）。
- `m4_d028_spawn_view.png`：`shot -Name m4_d028_spawn_view -Resolution "1920x1080" -PlayerPos "0,1.05,14.5" -Yaw 55 -Pitch -8 -ShotFrames 90`（1920×1080；站在出生点后约 1.5m，阿豆/飞船/自动售货机/田可见；避免阿豆完全遮挡售货机）。
- `m4_d028_shop_front.png`：`shot -Name m4_d028_shop_front -Resolution "1920x1080" -PlayerPos "-5.27,1.05,7.2" -Yaw 180 -Pitch -8 -ShotFrames 90`（1920×1080；售货机正面朝 -Z、背后是飞船/尾翼；D-028 朝向证据）。
- `m4_d028_boss_arena.png`：`shot -Name m4_d028_boss_arena -Resolution "1920x1080" -PlayerPos "4.81,1.05,4.5" -Yaw 0 -Pitch -15 -ShotFrames 90`（1920×1080；朝新 BossPlot 位置，展示开阔 Boss 场）。
相关真实窗口探针 `Tests/_tmp/d028_layout_probe`（不入 git；1280×720 / 1920×1080 各 146 checks / 0 failed）与临时截图只作证据，不列交付截图；其中 `d028_overview_probe` 只用于隐藏 HUD 的总览截图。
**D-027 截图（2 张，历史标注；D-028 已取代其位置/朝向；已落盘 `docs/images/`；旧截图不重拍、保留为历史）**：
- `m3_d027_shop_terminal.png`：`shot -Name m3_d027_shop_terminal -Resolution "1920x1080" -PlayerPos "0.6,1.05,13.7" -Yaw "-39.4" -Pitch -19 -ShotFrames 90`（1920×1080；D-027 当时自动售货机正面 VendingMachine.glb + HUD 提示；玩家在旧位置约 2.2m，仍处于 2.5m 交互距离内）
- `m3_d027_shop_terminal_1280.png`：同命令 `-Resolution "1280x720" -Name m3_d027_shop_terminal_1280`（1280×720 缩放验证）
相关真实窗口探针 `Tests/_tmp/d027_shop_probe`（不入 git；1280×720 / 1920×1080 各 29 checks / 0 failed）与临时截图只作 D-027 历史证据，不列交付截图。
**D-026 截图（7 张，历史标注；已落盘 `docs/images/`；旧截图不重拍、保留为历史）**：
- `m3_d026_mushrooms.png`：`shot -Scene res://Tests/_tmp/d026_mushroom_probe.tscn -Name m3_d026_mushrooms -Resolution "1920x1080" -ShotFrames 60`（1920×1080；三簇 Mushrooms.glb 世界模型 + E `按 E 拾取 蘑菇（价值 20 金）` + HUD 蘑菇 3D 图标；旧 Stem/Cap 占位不出现）
- `m3_d026_cores.png`：`shot -Scene res://Tests/_tmp/d026_core_probe.tscn -Name m3_d026_cores -Resolution "1920x1080" -ShotFrames 70`（1920×1080；Gem/GemGreen 核心拾取物 + HUD 5 个 3D 图标 + 手持 Gem + ItemInfo 基础核心 135 金）
- `m3_d026_hold_medkit.png`：`shot -Name m3_d026_hold_medkit -Resolution "1920x1080" -GrantItems "medkit,fertilizer,base_core,elite_core,boss_core" -SelectSlot 1 -PlayerPos "0,1.05,8" -ShotFrames 90`（1920×1080；第一人称医疗包 + HUD/ItemInfo）
- `m3_d026_hold_fertilizer.png`：`shot -Name m3_d026_hold_fertilizer -Resolution "1280x720" -GrantItems "medkit,fertilizer,base_core,elite_core,boss_core" -SelectSlot 2 -PlayerPos "0,1.05,8" -ShotFrames 90`（1280×720；第一人称肥料 + HUD/ItemInfo）
- `m3_d026_boss_core_drop.png`：`shot -Scene res://Tests/_tmp/d026_boss_drop_probe.tscn -Name m3_d026_boss_core_drop -Resolution "1920x1080" -ShotFrames 72`（1920×1080；临时探针在 DevTools 帧 52 调 `BossPlot.on_boss_defeated()`；Jewel 霸主核心掉落 + 新击败 toast + `按 E 拾取 霸主核心` + ResultPanel 未打开）
- `m3_d026_boss_final_line.png`：`shot -Name m3_d026_boss_final_line -Resolution "1920x1080" -GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -Interact -Yaw 58 -ShotFrames 90`（1920×1080；组 4 最后一句 + 气泡提示 `按 E 继续 ▸` + HUD `按 E 继续 · 按 F 交付选中物品` + 选中霸主核心 ItemInfo/手持 Jewel）
- `m3_d026_boss_settle.png`：`shot -Name m3_d026_boss_settle -Resolution "1920x1080" -GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -DeliverItem -Yaw 58 -ShotFrames 90`（1920×1080；F 交付霸主核心后直接 ResultPanel，`!` 不显示）
相关临时截图/探针（`qa_d026_*.png`、`Tests/_tmp/d026_*`）只作证据，不入 git、不列交付截图。
**D-025 截图（9 张，历史；已落盘 `docs/images/`；旧截图 D-021/D-022/D-023/D-024 不重拍、保留为历史）**：
- `m3_d025_hud_initial.png`：`shot -Name m3_d025_hud_initial -Resolution "1920x1080" -ShotFrames 70`（初始：HP/用时/5 格空槽+序号/ItemInfo 当前物品：空/操作行/金币）
- `m3_d025_hud_items.png`：`shot -Name m3_d025_hud_items -Resolution "1920x1080" -GrantItems "pitchfork,rifle,carrot_seed,pumpkin_seed,boss_seed" -SelectSlot 1 -ShotFrames 90`（5 格：草叉/步枪/3 种子带「种」角标，选中草叉）
- `m3_d025_hud_values.png`：`shot -Name m3_d025_hud_values -Resolution "1920x1080" -GrantItems "base_core=135,elite_core=360,carrot=45,pumpkin=82,mushroom=20" -SelectSlot 1 -ShotFrames 90`（基础核心+强化核心+胡萝卜+南瓜+蘑菇；选中基础核心；ItemInfo 价值 135；核心/蘑菇 2D 符号 核/强/菇）
- `m3_d025_hud_1280.png`：`shot -Name m3_d025_hud_1280 -Resolution "1280x720" -GrantItems "pistol,rifle,carrot_seed,pumpkin_seed,base_core=120" -SelectSlot 2 -ShotFrames 90`（密排：5 格+ItemInfo+Prompt+Controls+Ammo 步枪 30/30+Gold）
- `m3_d025_new_assets.png`：`shot -Scene res://Tests/_tmp/d025_new_assets_probe.tscn -Name m3_d025_new_assets -Resolution "1920x1080" -ShotFrames 70`（临时探针：槽位医疗包/肥料图标 + 地面 3D 医疗包/肥料 ItemPickup）
- `m3_d025_shop.png`：`shot -Name m3_d025_shop -Resolution "1920x1080" -PlayerPos "-5.27,1.05,7.2" -Yaw 180 -Interact -ShotFrames 80`（9 项、草叉/喷壶 20 金在顶、锁定灰显+解锁提示；Panel 1040×541、无溢出；无 ScrollContainer）
- `m3_d025_drop.png`：`shot -Name m3_d025_drop -Resolution "1920x1080" -GrantItems "pistol,medkit,carrot_seed,pumpkin_seed" -SelectSlot 1 -DropItem -Pitch -55 -ShotFrames 80`（Q 丢手枪→地面 3D 手枪 + `按 E 拾取 手枪` + `丢弃 手枪` + 自动选医疗包）
- `m3_d025_deliver.png`：`shot -Name m3_d025_deliver -Resolution "1920x1080" -GrantItems "mushroom" -DeliverItem -Yaw 58 -ShotFrames 80`（F 交付蘑菇：`交付 蘑菇：+20 金（当前金币 20）` + 组 1 第 1 句气泡自动显示 + `按 E 继续 · 按 F 交付选中物品`；无面板/未暂停）
- `m3_d025_harvest.png`：`shot -Scene res://Tests/_tmp/d025_harvest_probe.tscn -Name m3_d025_harvest -Resolution "1920x1080" -Interact -ShotFrames 70`（临时探针：E 收获成熟胡萝卜→入栏+toast+ItemInfo 胡萝卜 45 金）
相关临时截图/探针（`qa_d025_*.png`、`Tests/_tmp/d025_*`）只作证据，不入 git、不列交付截图。
**历史标注（D-025 已取代）**：D-024 截图 6 张（`m3_d024_hud_initial.png`、`m3_d024_hud_tools.png`、`m3_d024_hud_seeds.png`、`m3_d024_hud_seed_carrot.png`、`m3_d024_hud_1280.png`、`m3_d024_hud_bossbar.png`）、D-024 旧 HUD 坐标与旧 `--grant-tools`/`--grant-seeds` 口径；D-023 截图 9 张（`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`、`m3_d023_result.png`、`m3_d023_shop_locked.png`、`m3_d023_shop_pumpkin_unlocked.png`、`m3_d023_shop_boss_unlocked.png`）；D-021/D-022 旧截图 `m3_d021_*` / `m3_d022_*` 保留为历史。

## 11. 已知限制与待验证项

| 项 | 状态 | 责任 |
|---|---|---|
| M1 10 个测试全绿 | 历史：10/10 PASS（178 断言，0 FAIL，commit `4790c96`） | — |
| 用户实机手感试玩 | 待用户执行 `dev.ps1 run` 确认：MainMenu→开始游戏→Level01、ESC 暂停/设置/操作说明/制作名单、三路音量滑条/全屏/恢复默认、返回主菜单与退出；并复核 D-030 Boss 节奏、D-029 外壳/设置、D-028 布局、D-026 霸主核心流程、D-025 5 格物品栏/自动售货机 9 项、D-023 气泡/解锁、D-019 数值；**D-031 文案保持（商店 9 项新描述、步枪价格展示、阿豆 5 组 16 句）**；**D-032 重点：不浇水/有虫时作物停住（缺水暂停/虫害暂停/缺水+虫害暂停），真实选中喷壶浇水与任意武器清虫后从冻结进度继续；Ladybug 害虫视觉的大小/朝向/清晰度；Credits 第 20 条 Ladybug；暂不浇水/有虫的胡萝卜/南瓜与混种停住是否符合预期；喷壶购买提示是否补仍待用户决定**；**D-033 重点：实机确认草叉/手枪新描述与普通地块 `浇水成功！`/`施肥成功！`；每株只能施肥 1 次（第 2 次 `施肥已达上限（1/1）`）；胡萝卜 45/75、南瓜 care80 82/112、普通核心 136/166、混种核心 408/438、霸主核心 -1；萝卜怪/Boss 核心落在死亡位置而不是田地中心/旧玩家侧；二阶段召唤精英无掉落** | 用户 |
| 蘑菇刷入障碍 / 采集方式 | 已修复（D-018）：生成点物理避障 + 间距约束；靠近按 E 拾取（不再自动拾取）；D-025 起成功才入 5 格物品栏、满格保留实体、提示/toast 用 `format_pickup_*`；`m3_economy_test` / `m5_inventory_test` 覆盖 | — |
| 模型朝向（手枪/萝卜怪/霸主南瓜） | 已修复（D-020，原记 D-019）：视觉包装层 yaw 修正（手枪 +90、MonsterVisual Model +90、BossVisual model_yaw 180）；`arch_layers_test` 3 条朝向守卫 | — |
| D-019 南瓜 / 套种 / 强化萝卜怪 / 强化核心 | 已完成并回归：**D-033 后 15/15 PASS、断言 10005**（分项见 §8；D-030 仅改 Boss 二阶段召唤与怪物近战垂直容差，D-031 仅改商品描述/价格展示与阿豆台词，D-032 仅落实成长硬暂停并删除 ×1.5/旧惩罚字段，D-033 改肥料为一次性 +30 与核心死亡位置落点；基础 care/品质公式、南瓜基础价、生长/水冷/虫率/Boss 数值保留）；普通南瓜模型（Quaternius，CC0）已到货接入并复用于 `pumpkin_seed` 图标 | — |
| 肥料（D-033：10 金 / 每株最多 1 次 / 最终收获售价或变异核心价值 +30） | 已按用户 2026-12-16 拍板定稿：不再增加 care/品质，care 仍 80；直接收获南瓜（care80）82→112、胡萝卜 45→75、基础核心 136→166、强化核心 408→438；价格 10 金与次数 1 次本轮按用户口径不改；D-019 的 +15 品质/最多 2 次旧口径仅历史；是否后续调价待用户实机反馈 | 用户（后续调参） |
| D-021 阿豆（坠毁飞船 + NPC）与接管交付 | 已完成并回归：RecycleStation 场景/脚本/Level01 实例已删除；Astronaut/Spaceship 资产与默认摆位有效；D-023 起 E 改为 2D 气泡翻页；D-025 起 F 为直接交付选中物品（旧 `deliver()` 入口已删，无面板、不暂停、不改鼠标；空槽/不可交付只 toast）；**D-026：选中的是霸主核心时 F 先确认 ResultPanel、移除核心、组 4 已读、收气泡并立即 open() 直接结算；缺失面板只 toast 不消耗**；`_blocking_panel_open` 只查 `shop_panel`/`result_panel` | — |
| D-022 物品栏与选择性交付 | **历史标注（D-025 已取代）**：D-022 的旧“Tab 查看 + F 打开旧交付面板逐条勾选”口径已被 D-025 的 5 格实体物品栏与 F 直接交付取代；旧 InventoryPanel 已删除、无背包、Tab 无功能；旧最低价值消耗规则保留并并入 D-025 的步枪购买（消耗栏内价值最低基础核心）；旧交付 API 已删除（仅 `deliver_selected_item()` 现行） | — |
| D-023 阿豆 2D 气泡阶段对话（4 阶段 5 组）/ 自动售货机种子解锁 / 通关延后结算（D-026 更新阶段 4） | 已完成并回归：`SpeechBubble`、`GuideNPC` 气泡交互与自动首显、`TutorialDialogue` 5 组数据、`RunState` 阶段/解锁/boss 标记、`ResultPanel.open` 置 `boss_result_shown`、旧对话面板删除、`ShopPanel` 锁定灰显/禁用与提示；D-025 更新组 0→1 信号触发、F 直接交付与两句台词；**D-031：5 组扩为 16 句（4/5/3/3/1）、组 0 第 4 句与组 1 第 2–4 句更新，组名/触发/API 不变；D-033：组 1 第 3 句改为 `也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。`，句数/组名/触发/API 不变**；**D-026 阶段 4**：击败→掉 1 个霸主核心并停表、不弹结算；交付前 E 只显示/轮播最后一句（继续提示）；F 交付霸主核心立即结算（boss_result_shown、! 熄灭、组 4 已读、不折金币）；ESC 后 E 重看/重开；`--guide-group=4` 不再能结算；`m5_tutorial_test` / `m4_*` 覆盖 | — |
| D-024 HUD 界面优化（旧工具快捷栏 / 旧单槽种子栏 / 旧操作行 / `ItemIcon3D` 6 视口） | **历史标注（D-025 已取代）**：旧 HUD 旧布局与旧只读 API 已由 D-025 的 5 格 `ItemBar` + 左下 `ItemInfo` + 新操作行取代；`ItemIcon3D` 组件保留并扩展为 14 配置、最多 5 个 SubViewport（每槽 1 个），`BOTTOM_RESERVED=184` 保留；`m5_hud_test` D-025 重写 | — |
| D-025 5 格实体物品栏重构（D-026 已更新部分） | 无背包、5 格物品栏、商店 9 项、选中物品左键、E 拾取/收获物品化、Q 丢弃 + `ItemPickup`、F 直接交付、组 0→1 信号、HUD 5 格 + ItemInfo + 操作行、医疗包/肥料素材、DevTools 新参数；**D-026 更新**：14→15 个 item_id（新增 boss_core）、图标/掉落物 2D 回退或内置造型改为新模型、ViewModel 由“仅工具”改为 15 项全手持、阶段 4 改为掉核心→E 拾取→F 交付直接结算；**历史标注**：D-025 当时 15/15 PASS、7991 断言、探针 114 checks、截图 9 张、提交 `d31f442`/`8ba7c35` 仅历史 | — |
| D-026 图标/手持视觉参数 | ItemIcon3D 新四项 `fill`：mushroom 0.88 / base_core 0.84 / elite_core 0.86 / boss_core 0.86（yaw 仅 mushroom 18）；ViewModel 非工具 normalize 0.10–0.19；若实机观感需调只改 `ItemIcon3D.ITEM_CONFIGS` 或 `ViewModel.TOOL_MODELS`（不影响逻辑；若改测试锁定的 fill 区间/路径需同步测试与文档） | 用户 + 执行 AI |
| D-026 新素材与霸主核心通关（历史标注；D-027 已扩测试） | 已完成并回归（D-026）：Mushrooms/Gem/GemGreen/Jewel 四件素材接入世界蘑菇/CorePickup/ItemPickup/HUD 3D 图标/ViewModel；`boss_core` 第 15 个 item_id；击败掉 1 个核心、交付前 E 不结算、F 交付立即通关、不折金币；ViewModel 15 项全手持；当时 `check` PASS、15/15 测试（断言 8654；D-027 后 arch_layers 496、总 8692）、真实窗口探针 121 checks / 0 failed（1280×720 与 1920×1080 各一次）、perf draw calls 121–123 / primitives 5130 / 探针 avg_fps 300.0 / Engine fps 95–139 / 活动粒子 0；截图 7 张 `m3_d026_*`（已落盘 `docs/images/`）；提交见 README/DECISIONS（feat/test/docs） | — |
| 真实窗口验收修复（D-023） | `ResultPanel._unhandled_input` 的 R 分支先 `get_viewport().set_input_as_handled()` 再 `_restart_run()`：原顺序在 `reload_current_scene()` 后旧节点离树、`get_viewport()` 为 null，真实按 R 报 SCRIPT ERROR；仅调用顺序，不改 R 流程/重置语义/UI。历史标注：当时由阿豆处第二次 E 调 `open()`，D-026 改由 F 交付霸主核心触发（E 仅在已结算后重开） | — |
| 自动保留按钮 / 买回 / 容量 / 拖拽 | 按用户 Q6 本次不做（自动保留以后再加）；**D-025 已提供使用（左键）与丢弃（Q）**；无背包、无拖拽、无容量升级 | 用户（以后） |
| HUD 鼠标交互 / 拖拽 / 图标动画（D-024/D-025） | 本次不做：HUD 全部 `mouse_filter=IGNORE`（5 格物品栏/ItemInfo/操作行不响应鼠标）；`ItemIcon3D` 静态姿势、不播动画；HUD 目标线/任务系统仍不做 | 用户 |
| 商店面板滚动（D-025；D-031 复核） | 9 项在 1280×720 / 1920×1080（逻辑 1152×648）下实测面板 1040×541、全部单行可点、不遮挡 Message/CloseButton，**未加 ScrollContainer**；**D-031：`d031_text_probe` 真实窗口两分辨率验证 9 项新描述与步枪价格展示文本均在面板/视口内、不截断/不溢出（锁定与全解锁两态、autowrap）**；若未来商品增多再评估滚动或间距 | 执行 AI |
| 阿豆台词（D-023 4 阶段 5 组；D-031 扩为 5 组 16 句） | 已按用户口径定稿并集中在 `Scripts/systems/TutorialDialogue.gd`（`GROUP_NAMES` / `GROUP_LINES`）；**D-031：句数 4/5/3/3/1（组 0 4 句、组 1 5 句，共 16 句），组名/触发/最高组/API 不变；D-033 仅更新组 1 第 3 句为 `也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。`**；16 句逐字见 D-031/D-033 决策/README；后续用户可逐句改字，以该文件为准；测试只锁组结构/触发/关键短语与少量原有级别整句（`D031_G0_LINE3`/`D031_G1_LINE2`/`D033_G1_LINE3`/组 4 结尾）；台词不含基础操作教学（Q5）；**D-032 已落实“不浇水/不杀害虫停止生长”机制，D-032 未改台词/组名/触发** | 用户 |
| 基础操作展示（Q5） | 已完成（D-024）：HUD 底部基础操作行；**D-025 更新为 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`**（13px、单行、y=618..640、实测宽 576<1120 不截断）；阿豆台词仍不含 WASD/E/Tab 等操作说明；`Tab` 已删除且无效果 | — |
| NPC 动画（Idle 循环 / 靠近 Wave） | 待定：当前默认静态 Idle（seek+pause）；如需启用由逻辑发信号 + VisualController 驱动（D-008），待用户决定 | 用户 |
| D-021 默认摆位（阿豆/飞船；D-028 定稿） | **D-028 最终摆位**：GuideNPC (-1.8,0,11.9)、CrashedShip (-5.8,0,13)；用户已定稿，不再重摆（改动需新决策；NPC 自动面向出生点，可改 `face_target`；飞船碰撞随节点） | 用户 |
| D-028 最终布局与售货机朝向 | 用户亲手定稿 Level01：删 CoverA–F 只留 CoverG (-3,0.3,11)；BossPlot (4.8138185,0,0) 且场景补回 plot_id="boss"（BossPlot.gd 未导出该属性；测试按 Level01.tscn 源）；ShopTerminal (-5.269635,0,10.200746)、`MODEL_YAW_DEGREES=180`（背靠飞船、正面 -Z）；Player/四田/飞船/阿豆坐标见 §8 断言；D-028 后 15 测试 8699（D-029 后 8993、D-030 后 9499、D-031 后 9537、D-032 后 9881、D-033 后 10005）、d028_layout_probe 各 146 checks/0 failed、4 张 `m4_d028_*` 截图均作为布局与验收历史；D-029/D-030/D-031/D-032 未改布局/碰撞/朝向（D-032 仅 Pets 视觉；不新增/移动关卡节点） | 用户 + 执行 AI |
| HUD 目标线 / 任务系统 | 用户明确不做/未列入本次；HUD 目标线/任务系统仍待后续里程碑 | 用户 |
| D-029 游戏外壳与音频总线 | 已完成并回归：MainMenu（主场景、layer 40、main_menu、--shot 旁路/--keep-menu）、PauseMenu（Level01/PauseMenu、layer 40、ALWAYS、ESC 优先级）、共享 Settings/Controls/Credits 面板、制作名单必须展示署名（D-029 当时 18 条；D-030 起 19 条含 Antler；D-032 起 20 条含 Ladybug）、GameSettings + Master/Music/SFX 总线 + Sfx 走 SFX、PlayerController 临时 ESC 分支删除、DevTools/dev.ps1 新参数；D-029 当时 15/15 PASS、8993 断言、探针 1280×720 / 1920×1080 各 89 checks/0 failed、5 张 `m5_d029_*` 截图（历史标注；D-033 后当前为 10005 断言、D-033 探针 156 checks×2、D-032 回归 118×2、D-031 回归 134×2、D-030 回归 242×2、5 张 `m5_d033_*` 当前截图；D-032 5 张截图自 D-033 起历史）；正式音乐/音效、自动保留、NPC 动画仍待后续 | 用户 + 执行 AI |
| M4 光照 / 雾 / 后处理 | 按用户拍板**跳过/不做**（D-029，M4 按缩减范围关闭）；保持现有 WorldEnvironment/Sun/glow；环境套件/HDRI 仍永久取消；状态不是“完成” | 用户 |
| D-030 Boss 招式中度重做 | 已完成并回归：一阶段 冲撞↔地刺（删除拍地）；二阶段 地刺→孢子弹幕→震地 固定循环、转阶段 SHIFT 1.0s + 强化萝卜怪 ×2 + 新 toast、从地刺起手；震地 3.0s/50 伤害/仅两座高台安全/屏幕中间字幕/跳起可伤害/不伤强化萝卜怪；地刺 3 点表面判定/跳跃不免疫/可上高台/Antler 视觉（CC-BY 3.0，仅地刺）；孢子 7.5 m/s + 0.8s 扇形前摇；HUD `Root/BossWarning`；Monster 近战垂直容差 1.0m；DevTools `--boss-telegraph` 新 kind；Credits 19→20（D-032 起第 19 Antler、第 20 Ladybug）；D-030 当时 15/15 PASS、9499 断言（历史；D-033 后 10005）；真实窗口探针 1280×720 / 1920×1080 各 242 checks/0 failed（D-030 当时 239，D-032 后 240，D-033 后 242；perf 在预算内、活动粒子 0）；5 张 `m5_d030_*` 截图（历史）；无新音效/粒子；`Level01/Boss/BossPlot/SporeProjectile/Monster` 场景未改；用户实机试玩与调参反馈待做 | 用户 + 执行 AI |
| 环境套件 / HDRI / 新美术素材 | **永久取消（D-028，不是暂缓）**：以后都不加环境套件、同时取消 HDRI、不导入新美术素材；只用现有灰盒物块与已接入 Prop；`Scenes/World/LevelArtRoot.tscn` 保留为未使用历史文件、不实例化；ASSET_LIST/ENVIRONMENT_SLOTS/VS_PLAN 的环境套件 P0 与 HDRI 计划作废；**D-029 关闭 M4 缩减范围时再次确认光照/雾/后处理跳过，不改变本取消决定**；**D-030 仅接入用户已下载的 Antler（地刺视觉，CC-BY 3.0）；D-032 仅接入用户新下载并明确要求的 Ladybug（害虫世界视觉，CC-BY 3.0）——均为单项例外，不重开其它新美术导入；当前无未登记候选** | 用户 + 执行 AI |
| 南瓜/蘑菇/核心/霸主核心/自动售货机模型替换 | 普通南瓜为 Quaternius Pumpkin.glb（归一到 0.9m、复用于 `pumpkin_seed` 图标）；D-026 蘑菇=Mushrooms.glb、基础核心=Gem.glb、强化核心=GemGreen.glb、霸主核心=Jewel.glb（均按 AABB 归一，未修改模型；旧占位仅回退）；医疗包/肥料为 FirstAidKit/FertilizerBag；**D-030 Antler=`Assets/Models/Props/Antler/Antler.glb`（AABB 高度归一到 1.2m，仅地刺视觉，CC-BY 3.0；缺失时只不生成 Antler、无 SCRIPT ERROR）**；**D-032 Ladybug=`Assets/Models/Props/Pest/Ladybug.glb`（Poly by Google，CC-BY 3.0；PestVisual 运行时加载，合并 AABB 最长边归一 0.30m、三轴居中；旧红球 `Visual/Body` 仅 fallback；Pest 逻辑/碰撞/HP 5/绕圈不变）**；**D-027 自动售货机=`Assets/Models/Props/VendingMachine/VendingMachine.glb`，D-028 位置 `(-5.269635,0,10.200746)`、`MODEL_YAW_DEGREES=180`（背靠飞船、正面 -Z）、缺失回退黄色长方体**；如需换模型只替换 `Assets/Models/...` + CREDITS 行 + 探针记录（新美术导入已被 D-028 永久取消，仅用户另行授权才可，D-032 为用户单项例外） | 用户 |
| 自动售货机外观（D-027 接入；D-028 更新位置/朝向） | `VendingMachine.glb`（J-Toastie，CC-BY 3.0）已接入 `ShopTerminal` 并登记 CREDITS/署名；D-028 位置 `(-5.269635,0,10.200746)`、`MODEL_YAW_DEGREES=180`（背靠飞船、正面 -Z）；`Visual/Model` 高度 2.0m、底部 y=0、水平居中；`Body/Shape` 碰撞不变；缺失回退；自动售货机 9 项/价格/解锁/面板 UI 与交互不变；用户实机试玩确认（如需调只改 `TARGET_HEIGHT`/`MODEL_YAW_DEGREES`，同步 arch_layers_test 与文档） | 用户 + 执行 AI |
| D-031 自动售货机文本与阿豆台词 | 已完成并回归：9 项 `desc` 逐字更新；仅步枪 `price_text`，实际价格 300 与“需物品栏内 1 个基础核心并消耗价值最低者、金币不足 `金币不足（需要 300 金）`”规则不变；阿豆 5 组 16 句（4/5/3/3/1），组名/触发/最高组/API/气泡逻辑不变；D-031 当时 15/15 PASS、9537 断言（历史）；D-033 后 10005 断言；`d031_text_probe` 两分辨率各 **134 checks / 0 failed**（D-033 后已把草叉/手枪描述与组 1 第 3 句更新后回归）；7 张 `m5_d031_*` 截图（D-032 起历史）；D-030 复跑探针各 242 checks / 0 failed（D-033 断言）；**D-033 已更新 D-031 的草叉/手枪描述、组 1 第 3 句与肥料提示，其余 9 项其它描述/步枪价格展示/16 句结构/价格/解锁/购买/核心消耗不变**；是否补喷壶购买提示仍待用户决定 | 用户 + 执行 AI |
| **D-032 成长硬暂停 + 害虫 Ladybug 视觉（2026-12-15，用户拍板，该轮合并两项）** | **已完成并回归**：A. `CropGrowth` GROWING 门槛 = 水达标且无虫；不满足则 `growth_elapsed` 不增、状态 GROWING、进度冻结（≥100s 测试仍如此）；发芽 5s 照常；删除旧 ×1.5 与 `water_penalty_applied`；标签四态与 `is_growth_paused()`；浇水+清虫后从冻结进度原速继续；care/价格/生长/水冷/虫率/肥料/Boss 全部不变；`watered_ok` 保留；B. Ladybug（Poly by Google，CC-BY 3.0，SOURCE 第 12 行）从 `_inbox` 复制到 `Assets/Models/Props/Pest/Ladybug.glb`；`PestVisual.gd` 纯视觉加载（AABB 0.30m 最长边 + 三轴居中；旧红球 `Visual/Body` fallback；缺失/重建安全）；Pest 逻辑/HP5/碰撞 layer 2 + SphereShape3D 0.18/绕圈 0.55/0.35/0.8/受击回调不变；C. Credits 19→20、第 19 Antler、第 20 Ladybug、header `全部 20 条必须展示署名`；D-028 永久取消仍有效、Ladybug 为单项例外；D-031 文案不改；喷壶购买提示仍未补。**D-033 后当前 15/15 PASS、10005 断言**；真实窗口 `d032_growth_probe` 两分辨率各 **118 checks / 0 failed**；perf 1280 avg_fps 298.9 / Engine 116 / draw_calls 115 / primitives 6250；1920 avg_fps 300.2 / Engine 102 / draw_calls 115 / primitives 6250；D-030 探针回归 242×2、D-031 134×2；5 张 `m5_d032_*` 截图已落盘（D-033 起历史）；日志仅证书噪声、0 SCRIPT ERROR；D-033 已改肥料与核心落点（见下 D-033 行），D-032 成长暂停/Ladybug/Credits 20 记录保持；下一步 D-034 | 用户 + 执行 AI |
| **D-033 商店文本修正 + 水肥成功文本 + 肥料一次性 +30 + 核心死亡位置（2026-12-16，用户拍板）** | **已完成并回归**：用户已确认 D-032 试玩手感通过；S01 草叉描述 `可以用来对付害虫，也可以用来对付作物`、S06 手枪 `七步之内，枪又准又快`；普通地块 `浇水成功！`/`施肥成功！`（BossPlot 仪式文案仍 `仪式 1/3 完成：已浇水`/`仪式 2/3 完成：已施肥`）；`fertilize_max=1`、删除 FERTILIZE_BONUS/CAP、care 仅 40+水20+无虫20=80、`FERTILIZE_VALUE_BONUS=30` 只加最终值（直接收获 45/75、82/112；变异掉核 136/166、408/438；混种 1 次共享 +30 到强化核心；霸主核心 -1 不 +30）；肥料提示与阿豆组 1 第 3 句新文本；核心落点=死亡 xz+地面+0.35（无地面回退死亡 xz+y+0.35），Boss 传死亡位置、空中死亡按 xz 落地，删除旧玩家侧/田地中心落点，二阶段召唤精英仍无掉落；品质公式/quality_multiplier/南瓜基础价/掉落类型数量/回调时序不变。**当前 15/15 PASS、10005 断言**；真实窗口 `d033_probe` 两分辨率各 **156 checks / 0 failed**；D-031 回归 134×2、D-032 回归 118×2、D-030 回归 242×2；5 张 `m5_d033_*` 截图已落盘；日志仅证书噪声、0 SCRIPT ERROR；下一步 D-034 | 用户 + 执行 AI |
| 源码许可（README） | ✅ All rights reserved（D-035，用户决定；根目录 `LICENSE`；非开源许可） | 用户 |
| 正式音乐 / 音效与 AudioBus（D-029） | AudioBus 已搭建：Master/Music/SFX；Sfx 6 个占位播放器全部走 SFX；Music 总线留空，不新增音乐播放器/音频文件。**正式音乐/音效素材仍未下载/接入**，后续由用户提供后按 `_inbox` + SOURCE + CREDITS 登记；不阻塞当前 M5 外壳。D-029 无新音频素材 | 用户 + 执行 AI |
| 占位 wav 复现 | 已提供 `tools/gen_placeholder_audio.py`（输出 `Assets/Audio/SFX/`）；干净 clone 无 wav 时 Sfx 静音但安全 | 执行 AI |
| `docs/images/*.png` 导入 | 由 `docs/images/.gdignore` 让引擎跳过导入（文档截图不参与构建、不生成 `.import`） | 执行 AI |
