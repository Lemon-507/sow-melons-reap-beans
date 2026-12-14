# 技术规格（TECH_SPEC）

> 项目：Sow Melons, Reap Beans! — 作品集垂直切片（Godot 4.8）
> 更新：2026-12-14 · 状态：M0（`ba2b198`）、M1（`4790c96`）、M2（四件套 + 风格冻结）已完成 · `check` PASS（0 project errors、1 条证书噪声）、**15/15 测试 PASS（3448 断言、0 FAIL；D-024 后）**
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
  `display/window/stretch/{mode="canvas_items", aspect="expand"}`；
- 输入映射沿用旧仓（`physical_keycode`）：`move_*`=WASD、`sprint`=Shift、`jump`=Space、`interact`=E、
  `seed_cycle`=Q、`fertilize`=F、`restart`=R、`hotbar_1..4`=1..4、`tool_use`=鼠标左键；**D-022 新增 `inventory`=Tab（physical_keycode 4194306）**；渲染目标 1080p 60 FPS。

## 3. 目录结构（BOOTSTRAP §2，assets 子目录已建好）

```text
project.godot  README.md
docs/            VS_PLAN.md  TECH_SPEC.md  DECISIONS.md  ASSET_LIST.md（M2 起：ART_BIBLE.md 等）
tools/           dev.ps1  build_exe.ps1  gen_app_icon.gd  gen_placeholder_audio.py  make_ico.py  probe_glb.gd
                 engine/（固定引擎，不入 git）
Scripts/autoload/  RunState.gd  Sfx.gd  DevTools.gd
Scripts/systems/   CropData.gd  CropGrowth.gd（纯逻辑）  MushroomSpawner.gd（蘑菇刷新服务）  TutorialDialogue.gd（D-023 阿豆气泡对话数据：4 阶段 5 组）
Scripts/player/    PlayerController.gd  InteractionComponent.gd  PlayerTool.gd  ViewModel.gd（第一人称枪视觉）
Scripts/world/     Interactable.gd Plot.gd BossPlot.gd Monster.gd Boss.gd Pest.gd Mushroom.gd
                   SporeProjectile.gd CorePickup.gd ShopTerminal.gd GuideNPC.gd（D-021 接管交付；D-023 2D 气泡交互；RecycleStation 已移除）
Scripts/view/      VisualController.gd  PlotVisual.gd  MonsterVisual.gd  BossVisual.gd  OneShotVFX.gd
                   GuideNPCVisual.gd（D-021 阿豆）  CrashedShipVisual.gd（D-021 飞船）（三层拆分：逻辑信号 → 视觉/音频/粒子桥）
Scripts/ui/        HUD.gd（D-024 工具快捷栏 / 单槽种子栏 / 基础操作行 / 3D 微缩图标接线）  ItemIcon3D.gd（D-024 3D 微缩图标控件，无独立 .tscn）
                   ShopPanel.gd  ResultPanel.gd  InventoryPanel.gd（D-022 物品栏 Tab 查看 / 交付模式）
                   SpeechBubble.gd（D-023 阿豆 2D 头顶气泡；D-024 底部预留 184；旧对话面板已删除；MainMenu / PauseMenu 待 M5）
Scenes/World/Level01.tscn   Scenes/World/LevelArtRoot.tscn（环境美术插槽）   Scenes/Player/Player.tscn   Scenes/Player/ViewModel.tscn   Scenes/VFX/KillBurst.tscn
Scenes/Props/      Plot BossPlot Monster Boss SporeProjectile CorePickup ShopTerminal Pest Mushroom CrashedShip（纯视觉+碰撞） GuideNPC（D-021；D-023 含 BubbleAnchor）
Scenes/Props/Visual/  PlotVisual.tscn（CarrotRoot + PumpkinRoot 双作物视觉）  MonsterVisual.tscn  BossVisual.tscn  GuideNPCVisual.tscn（实体 Visual 子场景；无碰撞，只读逻辑状态）
Scenes/UI/         HUD（D-024 改版：HP/Timer/Debug 左上、ToolBar、Controls、SeedBar、Prompt 等） ShopPanel ResultPanel InventoryPanel SpeechBubble（D-023；MainMenu / PauseMenu 待 M5）
Assets/_inbox/     用户下载的原始素材包（不入 git，导入后归档）
Assets/Models/{Characters,Weapons,Crops,Monsters,Boss,Environment,Props}/  Textures/ Materials/ VFX/ Fonts/
Assets/Audio/{Music,SFX,UI}/   Assets/Licenses/CREDITS.md
Resources/Crops/   carrot.tres  pumpkin.tres
Tests/             15 个测试（10 个移植测试 + arch_layers_test + m3_coplant_test + m5_tutorial_test + m5_inventory_test + m5_hud_test） + boss_test_player.gd（Tests/_tmp/ 临时输出，gitignore）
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
`-GrowPlots` `-Interact` `-InteractCount`（D-023：`--interact-count=<n>`，隐含 `-Interact`，第 10 帧连续触发 N 次 E，N 限 1..10；组 4 两次 E 真流程、组 2 第 2 句长文案截图）`-UseTool` `-Fertilize` `-Harvest` `-Seed` `-Tool` `-Cores` `-BossSeed` `-Ritual`
`-BossTelegraph` `-BossPhase2` `-Result` `-Failure` `-Tutorial`（D-023：强制首次自动显示阿豆气泡，延迟归 0；拍组 0 气泡）
`-GuideGroup`（D-023：`0..4`，置累积阶段/解锁标记；不自动冒泡，配合 `-Interact`/`-InteractCount` 拍组 1–4 气泡 / 自动售货机锁定与解锁）
`-GrantTools`（D-024：`--grant-tools=<id,id>`，仅 shot，授予工具并自动选中最后一把新工具，可被 `-Tool` 覆盖）`-GrantSeeds`（D-024：`--grant-seeds=<id>:<n>,...`，既有 `--give-seeds` 的别名，仅 shot；授予后若当前选中种子无库存则自动选中 Q 循环内第一种有库存的种子；`--give-seeds` 共用该逻辑）`-Resolution`（D-024：`shot` 窗口分辨率 `<WxH>`，默认 `1280x720`，如 `1920x1080`；非法格式 FAIL）
`-Godot` `-SmokeTest` `-Full`。
行为要点：`$env:APPDATA` 重定向到工程内 `.engine_data/`（`user://` 落工程内）；日志 `--log-file logs/<name>.log` +
stdout 用 `cmd /c ... > file 2>&1`（GUI 子系统 exe 在沙箱内不能走管道），`--log-file` 必须插在 `--` 之前；
每次运行先校验引擎版本 `4.8.*`。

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
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 600 -NoImport
```

| # | 测试场景 | 断言要点 |
|---|---|---|
| 1 | `m1_movement_test` | 跳高≈1.2m、滞空≈0.64s、走速 4.5、冲刺 7.2；D-023 仅术语/注释清理，逻辑断言不变 |
| 2 | `m2_growth_test` | D-019：胡萝卜时间线（发芽5 / 成长5 / 成熟窗口5 / 预警5 / 20s 怪物）、缺水×1.5、施肥每次 +15（上限 +30）、虫害概率、品质公式、早收 45；南瓜 15s 成熟永不变异、品质收获 82/90；co_planted 跳过成熟 → 强化怪（200 HP / 基础 300）；D-023 未改逻辑 |
| 3 | `m2_plot_test` | 种子消耗、浇水 / 施肥（+15）上限、交互提示（`get_prompt`）、胡萝卜早收 45、20s 萝卜怪提示、瞄准解析；D-023 术语/注释清理（基础核心/自动售货机），逻辑断言不变；D-024 未改 |
| 4 | `m3_combat_test` | HP 扣血 / 钳制、萝卜怪 HP30 与死亡、地块变异生成萝卜怪、击杀清空 + 掉基础核心、瞄准解析安全；D-017 武器参数锁定（草叉 10 / 手枪 15+6 发点按 / 步枪 15+30 发 0.2s 长按）；D-023 术语清理 |
| 5 | `m3_economy_test`（D-023/D-024 适配） | 品质倍率统一（基础 100 / 强化 300）、蘑菇出售（20/朵）、交付/回收结算（基础/强化核心分开；RunState API 保留，D-021 起由阿豆调用）、**自动售货机（D-023：南瓜种子需先获得基础核心、霸主种子需先获得强化核心；锁定 `buy_item` 返回条件提示且不扣钱；解锁后可买；卖核心不重锁；reset 重锁；步枪 300 金 + 1 基础核心；强化核心不能买步枪；胡萝卜种子/手枪/肥料/医疗包始终可买；价格与描述一致；初始 0 金/草叉+喷壶）**；**D-018**：E 键采集、刷新避障（15 个障碍点必拒/批量生成逐朵校验）；**D-024：删除旧种子信息文本/旧 HUD 断言；新增旧 API 已移除 + `seed_changed`/`tools_changed` 信号存在守卫**（自动选中/emit 细节由 `m5_hud_test` 覆盖） |
| 6 | `m3_coplant_test`（D-019 新增；D-023/D-024 适配） | 胡萝卜/南瓜时间线；南瓜品质收获（82/90）；种植/套种拒绝（不耗种）；套种全流程（消耗胡萝卜种子、进度保留、15s 直接预警、预警不可采收、20s 强化萝卜怪 HP200、两株一起消失、击杀掉强化核心 450@care100 并清空）；强化怪数值（伤害20/移速2.6/距离1.5/冷却1.0/击退0）；普通怪掉基础核心 136@care80；核心库存/步枪只认基础核心/仪式只认强化核心；共享水肥虫品质；套种时机不改变时长；提示/自动售货机/阿豆交付/HUD 关键词（D-023 术语与解锁适配；阿豆交付走 GuideNPC.secondary_interact → InventoryPanel）；**D-024：HUD 断言改在 `Root/Controls`（含 `Tab 物品栏`、无旧占位文案、无旧术语）；旧种子信息文本/旧 HUD 节点断言删除**；重置 |
| 7 | `m3_loop_test` | 端到端经济闭环（D-019/D-023：0 金→采蘑菇卖钱→买胡萝卜种子→种植 20s 萝卜怪→基础核心→买手枪→解锁南瓜种子/霸主种子→步枪消耗基础核心→卖剩余核心），断言用实际核心价值；D-023 加解锁前置与术语 |
| 8 | `m4_ritual_test` | 仪式顺序 / 强化核心投喂（基础核心不能顶替，错误提示含“强化核心”）/ 5s 破土 / HP3000；**D-023：击败霸主南瓜后不直接打开结算，置 `boss_defeated`、`run_active=false`（停表）、toast 引导回阿豆、「!」条件为未读；结算改由阿豆阶段 4 的第二次 E 打开（`m5_tutorial_test` 覆盖）** |
| 9 | `m4_boss_test` | 一阶段命中、暴露伤害×3、二阶段 + 召唤 2 只萝卜怪（kind=carrot_monster）、暴露窗口 1.8s、击败释放；D-023 击败后不弹面板 / 停表标记；数值断言不变 |
| 10 | `m4_result_test` | 评级阈值（S/A/B/C）、面板开关 / 暂停 / 文案；**D-023：`open()` 置 `boss_result_shown=true`、`open_failure()` 不置、ESC 关闭后可重复 `open()`、`reset_run()` 清零；`--result` 直开路径保留** |
| 11 | `m5_run_flow_test` | `reset_run` 全字段（三类种子/两类核心/默认 carrot/装备等；**D-023：`guide_group_seen`/`guide_mushroom_delivered`/`guide_base_core_obtained`/`guide_elite_core_obtained`/`boss_defeated`/`boss_result_shown` 重置；`guide_met`/`guide_auto_shown` 不重置**）、解锁重锁、失败面板、玩家死亡接线 |
| 12 | `m5_tutorial_test`（D-021 新增；**D-023 重写**） | 5 组结构/句数 3/3/3/3/1/组名/关键短语/无占位符/无操作教学（**不写死整句**；交付时 13 句逐字一致性由 Lead 用一次性校验核对，含标点）；组选择与 reset 语义（首次卖蘑菇/获得基础核心/获得强化核心/击败霸主南瓜；最高组优先；`guide_met` 首次 E 置位、`guide_auto_shown` 不重置）；气泡交互（E 隐藏→显示当前 / 显示→下一句 / 组内循环 / 切组归 0 / 离开范围或暂停面板隐藏且进度保留 / 不暂停不改鼠标）；自动首显（headless 默认跳过、`allow_headless_auto_open=true`、`--tutorial` 强制、只发生一次、不置 `guide_met`）与「!」条件/气泡互斥；组 0→1 交付面板关闭自动显示 vs 不在范围只亮「!」；阶段 4 全流程（击败不弹结算/停表/回阿豆 E 最后一句/再 E 开结算/`boss_result_shown`/ESC 后可重复/死亡仍即时失败/`--result` 保留）；自动售货机解锁（锁定拒绝且不扣钱/UI 禁用与提示/解锁后购买/卖核心仍解锁/reset 重锁/`--boss-seed` 顺带解锁）；术语（基础核心/自动售货机/喷壶；现行代码与文档无旧称）；清理（旧对话面板文件不存在/Level01 无引用/无旧对话组/无旧菜单交付入口）；D-018 蘑菇提示/旧结算 API/F 打开交付面板与 F 优先级/旧 `deliver()` 兼容回归；**D-024：HUD 断言改在 `Root/Controls`（含 `Tab 物品栏`、无旧占位文案、无旧术语）；旧种子信息文本 API/旧 HUD 节点断言删除（不保留旧节点）** |
| 13 | `m5_inventory_test`（D-022 新增；D-023 适配） | `deliver_selected`（部分核心/原索引映射/越界重复非数字索引/空选择/蘑菇整组卖或不卖/返回明细/旧 API 兼容）；最低价值消耗（consume_core/consume_elite_core、买步枪保留高值核心、仪式保留高值强化核心）；InventoryPanel 查看模式（只读内容/空状态/无出售使用丢弃按钮/暂停计时/真实 Tab 键/ESC/关闭按钮/首帧保护）；交付模式（逐条核心+价值、蘑菇整组一行、默认全不勾、行顺序与原索引映射、鼠标 CheckBox、合计实时、全选/清空、部分确认 toast、空确认、取消/ESC/Tab 不改数据、Enter 确认、无货不打开、多行滚动）；**D-023：删除旧菜单交付动作与旧对话互斥块；互斥为自动售货机/结算/物品栏；术语“基础核心”；交付模式标题「交付给阿豆」（旧「交付物品（阿豆）」清理）；首次交付蘑菇后关闭面板自动显示组 1 第 1 句、只卖核心不推进；F 为唯一交付入口；无货 toast 不变**；阿豆 F / Interaction / F 优先级（F 打开面板不直接卖、不施肥；地块 F 仍施肥）；**D-024：HUD 操作行含 `Tab 物品栏`、无旧术语（旧 HUD 提示位置/旧种子信息文本断言删除）**；InputMap `inventory`=Tab（1–4 等不变） |
| 14 | `arch_layers_test`（M2 新增；D-023 适配） | 实体三层结构契约：逻辑根 Node3D / Visual 无碰撞 / VFX+Audio 锚点 / AimArea layer 4 / 事件信号齐全；覆盖 Plot/Monster/Boss/Pest/Mushroom/**GuideNPC（D-021/D-023：Interactable、interactables 组、按 E/按 F 提示、secondary_interact/deliver、Marker、「!」、`BubbleAnchor`、碰撞 layer 1、Visual 含模型、无碰撞）**；**D-023：`SpeechBubble` 非实体 UI 守卫（CanvasLayer、纯 Label / 无按钮、`mouse_filter=IGNORE`、不属实体表、无旧对话组）**；Mushroom 逻辑根 Area3D 且继承 Interactable；**D-019**：PlotVisual 有 CarrotRoot/PumpkinRoot、PumpkinRoot 已加载/回退模型、get_visual_state 含 crop_id/mixed、Monster 默认 kind=carrot_monster 且 STATS 含普通/强化萝卜怪无瓜怪；**D-020 朝向守卫**：手枪 yaw=+90、萝卜怪 Model yaw=+90、霸主南瓜 model_yaw=180，见 [ARCH_LAYERS.md](ARCH_LAYERS.md)；术语清理（基础核心）；InventoryPanel 属 UI，不入实体表；**D-024：未改实体契约与断言数（`SpeechBubble` 非实体守卫继续通过）** |
| 15 | `m5_hud_test`（D-024 新增） | **HUD 结构/布局**：按实际视口尺寸动态校验（不写死 1280×720）、新旧元素两两不重叠、HP–BossBar 8px 间隙、Prompt 与 `AmmoInfo`/`GoldLabel` 不相交；HP 左上且在用时正上方（232×30，x=16..248、y=12..42；与 `BossBar` 留 8px 间隙）、`TimerLabel` 在 HP 下方（y=48）、`Debug`（F3/默认隐藏，y=78）在用时下方、画布 1152×648 逻辑像素、`ToolBar/ToolSlot1..4`（92×92、间隔 10、底 -36）、`Controls`（逐字文案、13px、单行居中、底 -8）、`Prompt` 在工具栏上方（顶 -172/底 -142；不遮 `AmmoInfo`/工具栏）、`SeedBar/SeedSlot`（84×84、贴右 16、垂直略偏上）+ `SeedBar/SeedHint`（`按Q切换种子`；宽 108 居中；仅两种种子都有库存时显示）、`AmmoInfo`/`GoldLabel`/`BossBar`/`CropInfo`/`Crosshair`/`Toast`/`HitFlash` 保留、旧种子信息节点已删除、HUD layer 10 / SpeechBubble layer 9、所有 HUD `Control` `mouse_filter=IGNORE`、`get_tool_slot_state(slot)`/`get_seed_slot_state()`/`get_controls_text()` 只读接口；**工具栏**：固定顺序草叉/喷壶/手枪/步枪、数字常驻、1/2 初始有图标、3/4 空槽仅数字、已拥有未选中 normal、选中橙金 `Color(1,0.88,0.4)` 描边 + 略亮底、空槽 dark 且永不选中、未拥有按 1–4 仍 toast「未拥有该装备（自动售货机购买）」且 HUD 不高亮；**种子栏**：当前选中种子模型 + `×N`（`×1` 显示）、两种库存都有 → 当前选中种 + 数量 + `按Q切换种子`、只有一种 → 该种（当前选中已空时兜底唯一有库存的种）+ 数量并隐藏提示、两种都 0 → 空槽（`Count` 隐藏且文本为空、`SeedHint` 隐藏、无霸主种子；空槽 dark / 非空 normal；图标缓存不影响空槽可见性）、Q 切换模型/数量同步、霸主种子不显示、`consume_seed` 自动切换、遮挡检查；**操作行/清理**：逐字文案、字号、旧占位文案/旧术语/旧节点/旧 API 清理（静态扫描）；**`ItemIcon3D`**：6 个映射（Pitchfork/WaterCan/Pistol/Assault_Rifle/Carrot/Pumpkin）、透明 SubViewport（256×256、独立世界）+ 正交 3/4 相机（yaw 32°/仰角 22°）+ 灯光、同 item 幂等、静态姿势、一次性渲染（`UPDATE_ONCE`，非 `UPDATE_ALWAYS`，不每帧重渲；4.8 属性保持 1）、懒加载、6 SubViewport 上限（4 工具 + 2 种子缓存；`reset_run` 后工具图标移除、种子图标缓存隐藏）、AABB（投影包围）归一 + 统一 3/4 视角、各物品 fill 0.86–0.90、缺失回退 `Fallback` 2D 占位、公共 API（`setup`/`has_model`/`is_fallback`/`get_item_id`/`get_model_path`/`get_model`/`get_subviewport`）、headless 无错误；**`RunState`**：`tools_changed()` 在买手枪/步枪、`select_tool`/`select_tool_by_id` 实际改变 current、`reset_run` 时 emit；`seed_changed` 在买任意种子时 emit；未改变 current 不重复 emit；暂停面板（自动售货机）购买后 HUD 立即刷新（不靠 `_process`）；买胡萝卜/南瓜种子且当前选中无库存时自动选中、买霸主种子不自动选中、`consume_seed` 自动切换；**`SpeechBubble`**：仍为 CanvasLayer layer 9 < HUD 10（`m5_hud_test` 实例化核对；`BOTTOM_RESERVED` 150→184 为代码/文档约定，无单独测试断言） |

测试脚本自行 `get_tree().quit(0/1)`，用 `[xxx_test] OK/FAIL ...` 打印断言；**10/10 PASS 是 M1 硬门槛**
（已完成：10/10 PASS、178 条断言 OK、0 FAIL，commit `4790c96`；分项断言数见 [VS_PLAN.md](VS_PLAN.md) §4，属 M1 历史）。
M2 起同一入口跑 `arch_layers_test`；**D-024 后当前 15/15 PASS、3448 条断言、0 FAIL**（分项：m1=12、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=264、m3_coplant=283、m3_loop=74、m4_ritual=46、m4_boss=29、m4_result=50、m5_run_flow=60、m5_tutorial=1060、m5_inventory=493、arch_layers=129、m5_hud_test=811；其中 `m5_hud_test` = 811、`m5_tutorial_test` = 1060、`m5_inventory_test` = 493、`arch_layers_test` = 129）。D-024 新增 `Tests/m5_hud_test.gd/.tscn`（第 15 个测试；`Tests/m5_hud_test.gd.uid` 随 import 生成并提交）；`m3_coplant_test`（283，不变）/ `m3_economy_test`（264，不变）/ `m5_inventory_test`（495→493，−2）/ `m5_tutorial_test`（1058→1060，+2）适配旧 HUD 断言（旧种子信息文本/旧节点不保留），4 个旧测试内部替换净 0；`arch_layers_test` 未改实体契约；总 2637→3448（+811）；以上为 Lead 最终全量结果（`check` PASS、0 errors、1 条证书噪声）。
D-024 真实窗口验收：D-024 临时探针 `Tests/_tmp/d024_window_probe`（不入 git）+ 真实窗口 1280×720：**75 checks / 0 failed**（真实按键 2/3 未拥有 toast 不切 / 1、真实 E 打开自动售货机、真实鼠标点击购买手枪/步枪/胡萝卜×2/南瓜、暂停期间 HUD 图标/高亮/种子栏/×N/Q 提示/金币立即刷新、真实 ESC 关闭、真实 Q 三次切换（南瓜×1↔胡萝卜×2）、真实 1–4 切换与 AmmoInfo（手枪 6/6、步枪 30/30）、布局与新旧元素不重叠、6 个图标视口且非 `UPDATE_ALWAYS`；日志仅证书噪声、0 SCRIPT ERROR）；icon-dev 组件探针 headless 275 checks / 真实窗口 394 checks 全过（临时探针，不入 git）；BossBar 实拍探针 `overlap=false`；截图/探针见 §10 与 `docs/images/m3_d024_*`；1920×1080 与 1280×720 实拍自查；旧截图不重拍；用户实机试玩待办。
D-023 真实窗口验收（历史；visual-qa 自动窗口探针：真实 InputEventKey E/F/Tab/Enter/ESC/R + 真实鼠标点击自动售货机购买；**166 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR；用户实机试玩待确认；截图见 §10 与 `docs/images/m3_d023_*`）：无参数启动约 0.75s 自动显示组 0 第 1 句（逻辑气泡打开；出生默认视角阿豆在画面左侧外时投影不可见、HUD 显示正常提示「按 E 与阿豆对话」，转向阿豆后气泡立即出现、提示变「按 E 继续」）；背对按 E 不跳过当前句；首次按 E 后「!」熄灭；交付蘑菇后组 1 自动显示；击败霸主南瓜后停表、回阿豆两次 E 打开结算、ESC 后可重复；R 重开不自动显示；`-Tutorial` / `-GuideGroup` / `-InteractCount` 截图。
D-022 的真实窗口输入探针（`Tests/_tmp/d022_input_probe.gd`，不入 git）保留为历史：真实 InputEventKey 验证 Tab/F/Enter/ESC 与 mouse_mode 0→2；D-023 的截图/验收探针放 `Tests/_tmp/d023_*`、D-024 的 HUD 截图/验收探针放 `Tests/_tmp/d024_*`（均不入 git）。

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
`--pitch` / `--yaw`、`--grow-plots`、`--interact` / `--use-tool` / `--fertilize` / `--harvest`、
`--seed` / `--tool` / `--cores` / `--boss-seed` / `--ritual` / `--boss-telegraph` / `--boss-phase2` /
`--result` / `--failure`；D-019 新增仅测试/截图用参数：`--give-seeds=<id>:<n>,...`（如 `carrot:5,pumpkin:5`；D-024 起授予后若当前选中种子无库存会自动选中 Q 循环内第一种有库存的种子，`--seed` 仍可显式选中）、`--elite-cores=<n>`（发 n 个强化核心，每个价值 450）；`--ritual` 自动补 1 个强化核心以保证截图可用。
D-023 气泡自动化与截图：**headless（`check`/测试）默认跳过自动显示**；`--shot` 截图默认跳过（避免挡住旧截图）；
`--tutorial`（dev.ps1 `-Tutorial`）强制首次自动显示并令延迟归 0；`--guide-group=<0..4>`（dev.ps1 `-GuideGroup`）置累积阶段/解锁标记
（1 卖过蘑菇 / 2 基础核心 / 3 强化核心 / 4 击败霸主南瓜；不自动冒泡；仅在带 `--shot` 的截图流程应用）；`--boss-seed` 顺带置强化核心已获得（解锁霸主种子）；
`--interact` 仍触发最近对象 E（第 10 帧触发一次；配合 `--guide-group N` 拍组 1–4 气泡）；`--interact-count=<n>`（dev.ps1 `-InteractCount`，隐含 `--interact`，第 10 帧连续触发 N 次 E，1..10；暂停后停止后续触发）——组 4 两次 E 真流程（`-GuideGroup 4 -InteractCount 2`：最后一句 → 再 E 打开通关结算）、组 2 第 2 句长文案（`-GuideGroup 2 -InteractCount 2`）。`DevTools.is_tutorial_suppressed()` / `is_tutorial_forced()` 名称保留（语义：气泡自动显示的抑制/强制）。
自动售货机/物品栏/结算面板打开时树暂停，但 DevTools 为 `PROCESS_MODE_ALWAYS` 仍可截图与退出。
D-024 HUD 截图与调试参数（仅调试/截图，带 `--shot` 时生效；不改玩法与数值）：`--grant-tools=<id,id>`（dev.ps1 `-GrantTools`；授予工具并自动选中最后一把新工具，可被 `--tool` 覆盖，如 `-GrantTools pistol,rifle` 拍工具栏已拥有/选中/空槽三态；只接受 `RunState.TOOL_SLOTS` 内 id）；`--grant-seeds=<id>:<n>,...`（dev.ps1 `-GrantSeeds`；既有 `--give-seeds` 的别名；授予后若当前选中种子无库存则自动选中 Q 循环内第一种有库存的种子（carrot 优先；`--give-seeds` 共用同一逻辑），用于拍单槽种子栏）；dev.ps1 `shot -Resolution <WxH>`（默认 `1280x720`，如 `-Resolution 1920x1080` 拍 1080p 验证；非法格式 FAIL）；`--shot`/`--tutorial`/check 与旧截图参数不变；`--boss-seed` 也会 emit `seed_changed`（霸主种子不显示在种子栏）。HUD 画布逻辑尺寸 1152×648（`canvas_items` 拉伸，1280×720 与 1920×1080 等比缩放）。HUD 关键逻辑坐标（1152×648）：`HPBar` 16..248 × 12..42；`TimerLabel` y=48、`Debug` y=78；`ToolBar` 375..777 × 520..612；`Controls` 16..1136 × 618..640；`Prompt` 顶 -172 / 底 -142（476..506）；`SeedSlot` (1052,252)-(1136,336)；`SeedHint` (1040,340)-(1148,362)；`AmmoInfo` (892,508)-(1136,538)；`GoldLabel` (892,544)-(1136,574)；`BossBar` (256,10)-(896,34)；`CropInfo` (592,12)-(1136,40)。
真实窗口下气泡“投影可见”才显示：出生默认视角阿豆在画面左侧外时自动首显仍发生（逻辑打开）但投影不可见、HUD 为正常提示「按 E 与阿豆对话」，转向阿豆即可看到；**拍气泡截图统一加 `-Yaw 58` 面向阿豆**（`-Tutorial` 只保证逻辑自动首显，不面向阿豆时截图仍看不到气泡）；组 0 用 `-Tutorial -Yaw 58`，组 1–4 用 `-GuideGroup N -Interact -Yaw 58`，组 4 结算真流程用 `-GuideGroup 4 -InteractCount 2 -Yaw 58`（或 `-Result` 直开 02:03）；自动售货机用 `-PlayerPos "2,1.05,14" -Interact`（锁定；解锁加 `-GuideGroup 2` 或 `-GuideGroup 3`）。headless 视为在镜头内，测试不受影响。
`Tests/_tmp/d019_showcase_*.tscn`、`d021_showcase_*`、`d022_showcase_*` 为历史验收截图探针（不入 git，可复用）；D-022 的 `d022_input_probe.gd` 保留为真实输入探针；
D-023 新增 `Tests/_tmp/d023_*` 探针（组 0–4 气泡、通关结算、自动售货机锁定/解锁；visual-qa 工作区，不入 git）；D-024 的 HUD 截图/验收探针放 `Tests/_tmp/d024_*`（不入 git）。
D-023 截图（9 张，已落盘 `docs/images/`）：`m3_d023_bubble_g0.png`、`m3_d023_bubble_g1.png`、
`m3_d023_bubble_g2.png`、`m3_d023_bubble_g3.png`、`m3_d023_bubble_g4_settle.png`（阶段 4 最后一句「按 E 结算 ▸」）、
`m3_d023_result.png`（通关结算）、`m3_d023_shop_locked.png`（自动售货机锁定）、`m3_d023_shop_pumpkin_unlocked.png`（南瓜种子解锁）、
`m3_d023_shop_boss_unlocked.png`（霸主种子解锁）；旧 D-021/D-022 截图 `m3_d021_*` / `m3_d022_*` 保留为历史。
D-024 截图（6 张，已落盘 `docs/images/`；1920×1080 与 1280×720 实拍自查；旧 D-021/D-022/D-023 截图不重拍）：`m3_d024_hud_initial.png`（1920×1080 初始：HP/用时/工具栏 1·2 图标 + 3·4 空槽/种子空槽/Prompt/操作行/金币）、`m3_d024_hud_tools.png`（1920×1080 四工具图标，槽 4 步枪橙金选中；`-GrantTools "pistol,rifle"`）、`m3_d024_hud_seeds.png`（1920×1080 两种种子库存，选中南瓜 ×1 + Q 提示；`-GrantSeeds "carrot:2,pumpkin:1" -Seed pumpkin`）、`m3_d024_hud_seed_carrot.png`（1280×720 仅胡萝卜 ×2，无 Q 提示；`-GrantSeeds "carrot:2"`）、`m3_d024_hud_1280.png`（1280×720 密排：四工具 + 步枪选中 + 两种种子 + 南瓜选中 + Q 提示 + Prompt + Ammo/Gold，验证不溢出/不重叠）、`m3_d024_hud_bossbar.png`（1920×1080 BossBar 实拍：HP 条右缘 248 逻辑 / BossBar 左缘 256 逻辑，8px 间隙、不重叠；临时探针 `Tests/_tmp/d024_boss_hud_probe`，不入 git）。
拍摄命令（前 5 张）：`shot -Name <name> -Resolution "1920x1080"|"1280x720" [-GrantTools "pistol,rifle"] [-GrantSeeds "carrot:2,pumpkin:1"] [-Seed pumpkin] -ShotFrames 70`；BossBar：`shot -Scene res://Tests/_tmp/d024_boss_hud_probe.tscn -Name m3_d024_hud_bossbar -Resolution "1920x1080" -ShotFrames 120`。D-024 真实窗口探针 `Tests/_tmp/d024_window_probe` 75 checks / 0 failed；icon-dev 组件探针 headless 275 checks / 真实窗口 394 checks 全过（临时探针，不入 git）。

## 11. 已知限制与待验证项

| 项 | 状态 | 责任 |
|---|---|---|
| M1 10 个测试全绿 | 已完成：10/10 PASS（178 断言，0 FAIL，commit `4790c96`） | — |
| 用户实机手感试玩 | 待用户执行 `dev.ps1 run` 确认（含 D-018 蘑菇、D-019 南瓜/套种/强化核心、D-020 朝向、D-021 阿豆、D-022 Tab 物品栏 + F 打开交付面板 + 勾选确认、D-023 2D 气泡 4 阶段 5 组 / 自动售货机种子解锁 / 击败霸主后回阿豆结算、**D-024 HUD 布局 / 工具栏 / 单槽种子栏 / 基础操作行 / 3D 微缩图标**） | 用户 |
| 蘑菇刷入障碍 / 采集方式 | 已修复（D-018）：生成点物理避障 + 间距约束；靠近按 E 采集（不再自动拾取）；`m3_economy_test` 新增 27 条断言 | — |
| 模型朝向（手枪/萝卜怪/霸主南瓜） | 已修复（D-020，原记 D-019）：视觉包装层 yaw 修正（手枪 +90、MonsterVisual Model +90、BossVisual model_yaw 180）；`arch_layers_test` 3 条朝向守卫 | — |
| D-019 南瓜 / 套种 / 强化萝卜怪 / 强化核心 | 已完成并回归：D-024 后 15/15 PASS、3448 断言（分项见 §8）；数值与规则未变（仅术语/解锁前置/测试适配）；普通南瓜模型（Quaternius，CC0）已到货接入 | — |
| 肥料数值（10 金 / +15 品质） | 待试玩调参项：单份对南瓜边际收入约 +6.3 金 < 10 金成本；若要净赚需用户确认改 5 金或 +25 品质 | 用户 |
| D-021 阿豆（坠毁飞船 + NPC）与接管交付 | 已完成并回归：RecycleStation 场景/脚本/Level01 实例已删除；Astronaut/Spaceship 资产与默认摆位有效；D-023 起 E 改为 2D 气泡翻页（原对话面板已删除），F 仍打开交付面板 | — |
| D-022 物品栏与选择性交付 | 已完成并回归：`deliver_selected` / 最低价值消耗 / InventoryPanel（查看 Tab + F 交付）/ InputMap `inventory`=Tab；D-023 删除菜单交付入口（F 为唯一交付入口，交付模式标题改「交付给阿豆」）并适配术语/新解锁/Q7；**D-024：HUD 提示改由底部基础操作行承载；`m5_inventory_test` 适配旧 HUD 断言**（495→493 断言）；真实窗口输入探针（Tab/F/Enter/ESC 与 mouse_mode）保留为历史 | — |
| D-023 阿豆 2D 气泡阶段对话（4 阶段 5 组）/ 自动售货机种子解锁 / 通关延后结算 | 已完成并回归（D-023）：`SpeechBubble`、`GuideNPC` 气泡交互与自动首显（镜头遮挡仅投影隐藏）、`TutorialDialogue` 5 组数据、`RunState` 阶段/解锁/boss 标记、`BossPlot` 击败不弹结算、`ResultPanel.open` 置 `boss_result_shown`、`DevTools --guide-group/--interact-count`、`dev.ps1 -GuideGroup/-InteractCount`、旧对话面板删除、`ShopPanel` 锁定灰显/禁用与提示、`InventoryPanel` 交付模式标题「交付给阿豆」；`HUD.gd` 调试行仅在 `_debug.visible` 时读取 `is_sprinting`（假玩家桩不报 SCRIPT ERROR；非玩法改动）；**D-024：`SpeechBubble.BOTTOM_RESERVED` 150→184、`m5_tutorial_test` 适配 HUD 断言**；D-024 后 15/15 PASS、3448 断言；`m5_tutorial_test` = 1060（1058→1060，+2）；截图见 §10（`docs/images/m3_d023_*` 保留）；用户实机试玩待办 | — |
| D-024 HUD 界面优化（工具快捷栏 / 单槽种子栏 / 基础操作行 / `ItemIcon3D` / 信号） | 已完成并回归（D-024）：`Scenes/UI/HUD.tscn` + `Scripts/ui/HUD.gd` 改版（HP 左上 232×30、x=16..248、y=12..42 在用时正上方，与 640 宽居中 `BossBar`（x=256 起）留 8px 间隙；Timer y=48、Debug y=78 默认隐藏；底部 `ToolBar/ToolSlot1..4` 92×92 间隔 10 底 -36、`Controls` 底 -8 13px 逐字操作行、`Prompt` 顶 -172/底 -142（避开 `AmmoInfo`）；`SeedBar/SeedSlot` 84×84 贴右 16（@1152 x=1052..1136）+ `SeedHint` 宽 108 居中；空槽 `Count` 隐藏且文本空、`SeedHint` 隐藏、无霸主种子；旧底部种子信息行删除；`AmmoInfo`/`GoldLabel`/`BossBar`/`CropInfo`/`Crosshair`/`Toast`/`HitFlash` 原位（既有 `BossBar` 与 `CropInfo` 同显重叠属 D-023 既有布局、保持原位不改）；HP 文本/样式/高度/受击红闪逻辑不变；所有 HUD `Control` `mouse_filter=IGNORE`）；`Scripts/ui/ItemIcon3D.gd`（无独立 `.tscn`；透明 SubViewport 256×256、独立世界、正交 3/4 相机 yaw 32°/仰角 22° + 灯光、同 item 幂等、静态姿势、一次性渲染 `UPDATE_ONCE`（非 `UPDATE_ALWAYS`，4.8 属性保持 1）、懒加载、6 SubViewport 上限（`reset_run` 后工具图标移除、种子图标缓存隐藏）、AABB（投影包围）归一 + 3/4 视角、fill 0.86–0.90、`symbol`（叉/壶/枪/步/萝/瓜）、`exposure`（1.05/1.00/1.38/1.45/1.00/0.86）、步枪 yaw -75°/pitch +14°、`Fallback` 回退、6 个既有 GLB 映射；6 个 GLB 无 AnimationPlayer）；HUD 只读测试接口 `get_tool_slot_state(slot)` / `get_seed_slot_state()` / `get_controls_text()`；`RunState` 新增 `tools_changed()`、买种 emit `seed_changed`、买胡萝卜/南瓜种子自动选中（当前选中无库存时；霸主种子不参与）、HUD 订阅后暂停面板购买即时刷新；`SpeechBubble.BOTTOM_RESERVED` 150→184（Prompt 顶边距底 172）；`DevTools --grant-tools/--grant-seeds`（`--grant-seeds=<id>:<n>,...`，仅 `--shot`）、`dev.ps1 -GrantTools/-GrantSeeds`、`shot -Resolution`；`m5_hud_test` = 811 断言；15/15 PASS、3448 断言；真实窗口探针 75 checks / 0 failed（BossBar 实拍探针 `overlap=false`；icon 组件探针 headless 275 / 真实窗口 394 checks 全过）；截图见 §10（`docs/images/m3_d024_*` 6 张）；用户实机试玩待办 | — |
| 真实窗口验收修复（D-023） | `ResultPanel._unhandled_input` 的 R 分支先 `get_viewport().set_input_as_handled()` 再 `_restart_run()`：原顺序在 `reload_current_scene()` 后旧节点离树、`get_viewport()` 为 null，真实按 R 报 `SCRIPT ERROR: Cannot call method 'set_input_as_handled' on a null value`；仅调用顺序，不改 R 流程/重置语义/UI（`ResultPanel` 仍只按 Q11 由阿豆第二次 E 调 `open()`）；非玩法改动，测试数不变、无需改断言 | — |
| 自动保留按钮 / 买回 / 容量 / 拖拽 / 使用丢弃 | 按用户 Q6 本次不做（自动保留以后再加）；交付面板默认全不勾选，全卖 = 全选 → 确认 | 用户（以后） |
| HUD 鼠标交互 / 拖拽 / 图标动画（D-024） | 本次不做：HUD 全部 `mouse_filter=IGNORE`（工具栏/种子栏不响应鼠标）；`ItemIcon3D` 静态姿势、不播动画；HUD 目标线/任务系统仍不做 | 用户 |
| 阿豆台词（D-023 4 阶段 5 组） | 已按用户口径定稿并集中在 `Scripts/systems/TutorialDialogue.gd`（`GROUP_NAMES` / `GROUP_LINES`）；后续用户可逐句改字，以该文件为准；测试只锁组结构/触发/关键短语（改到关键短语/组名/触发时才需同步 `m5_tutorial_test`）；台词不含基础操作教学（Q5） | 用户 |
| 基础操作展示（Q5） | 已完成（D-024）：HUD 底部基础操作行（逐字文案见 §10 / DECISIONS D-024）与工具栏/种子栏；阿豆台词仍不含 WASD/E/Tab 等操作说明（“不由阿豆教”口径不变）；D-023 §13 预留的基础操作展示已由 D-024 关闭 | — |
| NPC 动画（Idle 循环 / 靠近 Wave） | 待定：当前默认静态 Idle（seek+pause）；如需启用由逻辑发信号 + VisualController 驱动（D-008），待用户决定 | 用户 |
| D-021 默认摆位（阿豆/飞船） | 默认 GuideNPC (-1.8,0,11.9)、CrashedShip (-5.8,0,13)；M4 由用户重摆（只改 Level01 `Props` 下 transform；NPC 自动面向出生点，可改 `face_target`） | 用户 |
| HUD 目标线 / 任务系统 / MainMenu / PauseMenu | 用户明确不做/未列入本次；HUD 目标线与 MainMenu/PauseMenu 仍待后续里程碑 | 用户 |
| 环境套件 | 用户暂缓（M4 布局前下载）；`LevelArtRoot` 插槽待接线 | 用户 + 执行 AI |
| 普通南瓜模型替换 | 当前为 Quaternius Pumpkin.glb（运行时加载、归一到 0.9m）；如需换模型只替换 `Assets/Models/Crops/Pumpkin/` + CREDITS 行 | 用户 |
| 源码许可（README） | 待定 | 用户 |
| 正式音乐 / 音效与 AudioBus | 推迟到音频正式接入里程碑；M1 保持旧 `Sfx` 实现（D-007） | 执行 AI |
| 占位 wav 复现 | 已提供 `tools/gen_placeholder_audio.py`（输出 `Assets/Audio/SFX/`）；干净 clone 无 wav 时 Sfx 静音但安全 | 执行 AI |
| `docs/images/*.png` 导入 | 由 `docs/images/.gdignore` 让引擎跳过导入（文档截图不参与构建、不生成 `.import`） | 执行 AI |
