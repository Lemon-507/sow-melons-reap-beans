# 技术规格（TECH_SPEC）

> 项目：Sow Melons, Reap Beans! — 作品集垂直切片（Godot 4.8）
> 更新：2026-12-14 · 状态：M0（`ba2b198`）、M1（`4790c96`）、M2（四件套 + 风格冻结）已完成 · `check` PASS（0 project errors）、**14/14 测试 PASS（1589 断言、0 FAIL；D-022 后）**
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
Scripts/systems/   CropData.gd  CropGrowth.gd（纯逻辑）  MushroomSpawner.gd（蘑菇刷新服务）  TutorialDialogue.gd（D-021 教程文案+动态建议）
Scripts/player/    PlayerController.gd  InteractionComponent.gd  PlayerTool.gd  ViewModel.gd（第一人称枪视觉）
Scripts/world/     Interactable.gd Plot.gd BossPlot.gd Monster.gd Boss.gd Pest.gd Mushroom.gd
                   SporeProjectile.gd CorePickup.gd ShopTerminal.gd GuideNPC.gd（D-021；RecycleStation 已移除）
Scripts/view/      VisualController.gd  PlotVisual.gd  MonsterVisual.gd  BossVisual.gd  OneShotVFX.gd
                   GuideNPCVisual.gd（D-021 阿豆）  CrashedShipVisual.gd（D-021 飞船）（三层拆分：逻辑信号 → 视觉/音频/粒子桥）
Scripts/ui/        HUD.gd  ShopPanel.gd  ResultPanel.gd  DialoguePanel.gd（D-021 教程对话）
                   InventoryPanel.gd（D-022 物品栏 Tab 查看 / 交付模式；MainMenu / PauseMenu 待 M5）
Scenes/World/Level01.tscn   Scenes/World/LevelArtRoot.tscn（环境美术插槽）   Scenes/Player/Player.tscn   Scenes/Player/ViewModel.tscn   Scenes/VFX/KillBurst.tscn
Scenes/Props/      Plot BossPlot Monster Boss SporeProjectile CorePickup ShopTerminal Pest Mushroom CrashedShip（纯视觉+碰撞） GuideNPC（D-021）
Scenes/Props/Visual/  PlotVisual.tscn（CarrotRoot + PumpkinRoot 双作物视觉）  MonsterVisual.tscn  BossVisual.tscn  GuideNPCVisual.tscn（实体 Visual 子场景；无碰撞，只读逻辑状态）
Scenes/UI/         HUD ShopPanel ResultPanel DialoguePanel InventoryPanel（D-022；MainMenu / PauseMenu 待 M5）
Assets/_inbox/     用户下载的原始素材包（不入 git，导入后归档）
Assets/Models/{Characters,Weapons,Crops,Monsters,Boss,Environment,Props}/  Textures/ Materials/ VFX/ Fonts/
Assets/Audio/{Music,SFX,UI}/   Assets/Licenses/CREDITS.md
Resources/Crops/   carrot.tres  pumpkin.tres
Tests/             14 个测试（10 个移植测试 + arch_layers_test + m3_coplant_test + m5_tutorial_test + m5_inventory_test） + boss_test_player.gd（Tests/_tmp/ 临时输出，gitignore）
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
| `shot` | 开窗口截图到 `Tests/_tmp/shots/<name>.png`（DevTools 协议，1280×720，600 帧兜底） |
| `import` / `clean` | 仅导入 / 清 `logs/`、`Tests/_tmp/`（`-Full` 连 `.engine_data/`） |

常用参数：`-Scene` `-Frames` `-NoImport` `-Name` `-ShotFrames` `-Camera` `-PlayerPos` `-Pitch` `-Yaw`
`-GrowPlots` `-Interact` `-UseTool` `-Fertilize` `-Harvest` `-Seed` `-Tool` `-Cores` `-BossSeed` `-Ritual`
`-BossTelegraph` `-BossPhase2` `-Result` `-Failure` `-Tutorial`（D-021 强制自动开场拍教程截图）`-Godot` `-SmokeTest` `-Full`。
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
| 1 | `m1_movement_test` | 跳高≈1.2m、滞空≈0.64s、走速 4.5、冲刺 7.2 |
| 2 | `m2_growth_test` | D-019：胡萝卜时间线（发芽5 / 成长5 / 成熟窗口5 / 预警5 / 20s 怪物）、缺水×1.5、施肥每次 +15（上限 +30）、虫害概率、品质公式、早收 45；南瓜 15s 成熟永不变异、品质收获 82/90；co_planted 跳过成熟 → 强化怪（200 HP / 基础 300） |
| 3 | `m2_plot_test` | 种子消耗、浇水 / 施肥（+15）上限、HUD 文本、胡萝卜早收 45、20s 萝卜怪提示、瞄准解析 |
| 4 | `m3_combat_test` | HP 扣血 / 钳制、萝卜怪 HP30 与死亡、地块变异生成萝卜怪、击杀清空 + 掉普通核心、瞄准解析安全；D-017 武器参数锁定（草叉 10 / 手枪 15+6 发点按 / 步枪 15+30 发 0.2s 长按） |
| 5 | `m3_economy_test` | 品质倍率统一（普通 100 / 强化 300）、蘑菇出售（20/朵）、交付/回收结算（普通/强化核心分开；RunState API 保留，D-021 起由阿豆调用）、商店（胡萝卜 20 / 南瓜 30 / 肥料 10 / 手枪 150 / 步枪 300+普通核心 / 霸主种子 250 / 医疗包 30；描述与数值一致；强化核心不能买步枪；初始 0 金/草叉+喷壶）；**D-018**：E 键采集、刷新避障（15 个障碍点必拒/批量生成逐朵校验） |
| 6 | `m3_coplant_test`（D-019 新增） | 胡萝卜/南瓜时间线；南瓜品质收获（82/90）；种植/套种拒绝（不耗种）；套种全流程（消耗胡萝卜种子、进度保留、15s 直接预警、预警不可采收、20s 强化萝卜怪 HP200、两株一起消失、击杀掉强化核心 450@care100 并清空）；强化怪数值（伤害20/移速2.6/距离1.5/冷却1.0/击退0）；普通怪掉普通核心 136@care80；核心库存/步枪只认普通核心/仪式只认强化核心；共享水肥虫品质；套种时机不改变时长；提示/商店/阿豆交付/HUD 关键词（D-021 起回收站块改为 GuideNPC.secondary_interact）；重置 |
| 7 | `m3_loop_test` | 端到端经济闭环（D-019：0 金→采蘑菇卖钱→买胡萝卜种子→种植 20s 萝卜怪→普通核心→买手枪→步枪消耗普通核心→卖剩余核心），断言用实际核心价值 |
| 8 | `m4_ritual_test` | 仪式顺序 / 强化核心投喂（普通核心不能顶替，错误提示含“强化核心”）/ 5s 破土 / HP3000 / 击败复位 / 结算面板打开 |
| 9 | `m4_boss_test` | 一阶段命中、暴露伤害×3、二阶段 + 召唤 2 只萝卜怪（kind=carrot_monster）、暴露窗口 1.8s、击败释放 |
| 10 | `m4_result_test` | 评级阈值（S/A/B/C）、面板开关 / 暂停 / 文案 |
| 11 | `m5_run_flow_test` | `reset_run` 全字段（三类种子/两类核心/默认 carrot，**guide_met 不重置**）、失败面板、玩家死亡接线 |
| 12 | `m5_tutorial_test`（D-021 新增；D-022 适配） | 教程数据/关键词/动态数值（与当前数据一致；D-022：8 主题含动作项「交付物品」、Tab/物品栏/交付面板/勾选/默认都不勾、不再有一键全卖文案）；`next_step_text` 全部分支与边界（D-022 表述）；DevTools 抑制/强制逻辑；回收站移除与 Level01 仅允许的增删（玩家/商店/地块坐标不变；D-022 含 InventoryPanel）；D-018 蘑菇提示“交给阿豆”；旧结算 API；DialoguePanel open/close/暂停/鼠标/guide_met、ESC、翻页、数字键/按钮选题、首帧输入保护、Backspace、商店/结算/物品栏互斥、暂停计时；GuideNPC（组/提示/交互、F 打开交付面板、无货 toast、确认后金币/toast、旧 deliver 兼容、头顶「!」）；自动开场（headless 默认跳过、not met 自动开、met 不弹、结算面板阻止）；次级交互目标判断；F 优先级（阿豆旁打开面板不施肥、无货 toast、地块旁正常施肥、不双触发）；对话中 E 被屏蔽 |
| 13 | `m5_inventory_test`（D-022 新增） | `deliver_selected`（部分核心/原索引映射/越界重复非数字索引/空选择/蘑菇整组卖或不卖/返回明细/旧 API 兼容）；最低价值消耗（consume_core/consume_elite_core、买步枪保留高值核心、仪式保留高值强化核心）；InventoryPanel 查看模式（只读内容/空状态/无出售使用丢弃按钮/暂停计时/真实 Tab 键/ESC/关闭按钮/首帧保护）；交付模式（逐条核心+价值、蘑菇整组一行、默认全不勾、行顺序与原索引映射、鼠标 CheckBox、合计实时、全选/清空、部分确认 toast、空确认、取消/ESC/Tab 不改数据、Enter 确认、无货不打开、多行滚动）；对话/商店/结算/物品栏互斥；对话「交付物品」动作（关闭对话→交付面板→不自动回对话；无可卖物留在菜单 toast；数字键 7）；阿豆 F / Interaction / F 优先级（F 打开面板不直接卖、不施肥；无货 toast；地块 F 仍施肥）；HUD `[Tab] 物品栏` 与 InputMap `inventory`=Tab（1–4 等不变） |
| 14 | `arch_layers_test`（M2 新增） | 实体三层结构契约：逻辑根 Node3D / Visual 无碰撞 / VFX+Audio 锚点 / AimArea layer 4 / 事件信号齐全；覆盖 Plot/Monster/Boss/Pest/Mushroom/**GuideNPC（D-021：Interactable、interactables 组、按 E/按 F 提示、secondary_interact/deliver、Marker、「!」、碰撞 layer 1、Visual 含模型、无碰撞）**；Mushroom 逻辑根 Area3D 且继承 Interactable；**D-019**：PlotVisual 有 CarrotRoot/PumpkinRoot、PumpkinRoot 已加载/回退模型、get_visual_state 含 crop_id/mixed、Monster 默认 kind=carrot_monster 且 STATS 含普通/强化萝卜怪无瓜怪；**D-020 朝向守卫**：手枪 yaw=+90、萝卜怪 Model yaw=+90、霸主南瓜 model_yaw=180，见 [ARCH_LAYERS.md](ARCH_LAYERS.md)。InventoryPanel 属 UI，不入实体表 |

测试脚本自行 `get_tree().quit(0/1)`，用 `[xxx_test] OK/FAIL ...` 打印断言；**10/10 PASS 是 M1 硬门槛**
（已完成：10/10 PASS、178 条断言 OK、0 FAIL，commit `4790c96`；分项断言数见 [VS_PLAN.md](VS_PLAN.md) §4）。
M2 起同一入口跑 `arch_layers_test`；D-022 后当前 **14/14 PASS、1589 条断言、0 FAIL**（分项：m1=4、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=139、m3_coplant=224、m3_loop=27、m4_ritual=29、m4_boss=10、m4_result=12、m5_run_flow=23、m5_tutorial=518、m5_inventory=377、arch_layers=89）。
D-022 另有真实窗口输入探针（`Tests/_tmp/d022_input_probe.gd`，不入 git）：真实 InputEventKey 验证 Tab/F/Enter/ESC 与 mouse_mode 0→2。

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
`--result` / `--failure`；D-019 新增仅测试/截图用参数：`--give-seeds=<id>:<n>,...`（如 `carrot:5,pumpkin:5`，先发种子再用
`--seed` 选中）、`--elite-cores=<n>`（发 n 个强化核心，每个价值 450）；`--ritual` 自动补 1 个强化核心以保证截图可用。
D-021 教程自动化：**headless（`check`/测试）默认跳过自动开场**；`--shot` 截图默认跳过（避免挡住旧截图）；
`--tutorial`（dev.ps1 `-Tutorial`）强制自动开场并令延迟归 0（用于拍教程截图）；`DevTools.is_tutorial_suppressed()` / `is_tutorial_forced()`；
对话/商店/结算面板打开时树暂停，但 DevTools 为 `PROCESS_MODE_ALWAYS` 仍可截图与退出。
`Tests/_tmp/d019_showcase_*.tscn`、`Tests/_tmp/d021_showcase_*.tscn`（教程/NPC/飞船）为验收截图探针（不入 git，可复用）；
D-022 新增 `Tests/_tmp/d022_showcase_*.tscn`（物品栏/交付/保留核心/菜单/教程）与 `Tests/_tmp/d022_input_probe.gd`（真实 InputEventKey 输入探针，验证 Tab/F/Enter/ESC 与 mouse_mode）。

## 11. 已知限制与待验证项

| 项 | 状态 | 责任 |
|---|---|---|
| M1 10 个测试全绿 | 已完成：10/10 PASS（178 断言，0 FAIL，commit `4790c96`） | — |
| 用户实机手感试玩 | 待用户执行 `dev.ps1 run` 确认（含 D-018 蘑菇、D-019 南瓜/套种/强化核心、D-020 朝向、D-021 教程/阿豆 E 对话、D-022 Tab 物品栏 + F 打开交付面板 + 勾选确认） | 用户 |
| 蘑菇刷入障碍 / 采集方式 | 已修复（D-018）：生成点物理避障 + 间距约束；靠近按 E 采集（不再自动拾取）；`m3_economy_test` 新增 27 条断言 | — |
| 模型朝向（手枪/萝卜怪/霸主南瓜） | 已修复（D-020，原记 D-019）：视觉包装层 yaw 修正（手枪 +90、MonsterVisual Model +90、BossVisual model_yaw 180）；`arch_layers_test` 3 条朝向守卫 | — |
| D-019 南瓜 / 套种 / 强化萝卜怪 / 强化核心 | 已完成并回归：14/14 PASS、1589 断言；`m3_coplant_test` 224 断言；普通南瓜模型（Quaternius，CC0）已到货接入 | — |
| 肥料数值（10 金 / +15 品质） | 待试玩调参项：单份对南瓜边际收入约 +6.3 金 < 10 金成本；若要净赚需用户确认改 5 金或 +25 品质 | 用户 |
| D-021 新手教程（坠毁飞船 + 阿豆）与阿豆接管回收站 | 已完成并回归：真实窗口运行验证首次自动开场；`-Tutorial` 自动开场截图验证；RecycleStation 场景/脚本/Level01 实例已删除；D-022 起 F 改为打开交付面板（`m5_tutorial_test` 已适配） | — |
| D-022 物品栏与选择性交付 | 已完成并回归：`deliver_selected` / 最低价值消耗 / InventoryPanel（查看 Tab + 交付）/ GuideNPC F 与对话「交付物品」/ HUD 提示 / InputMap `inventory`=Tab；新增 `m5_inventory_test`（377 断言）；`m5_tutorial_test`（518）、`m3_coplant_test`（224）适配；14/14 PASS、1589 断言；真实窗口输入探针验证 Tab/F/Enter/ESC 与 mouse_mode | — |
| 自动保留按钮 / 买回 / 容量 / 拖拽 / 使用丢弃 | 按用户 Q6 本次不做（自动保留以后再加）；交付面板默认全不勾选，全卖 = 全选 → 确认 | 用户（以后） |
| 对话文案（草案） | 待用户逐句修改：只改 `Scripts/systems/TutorialDialogue.gd`（名称改 `GUIDE_NAME`/`SHIP_NAME`）；D-022 已更新 Tab/F/交付文案；测试只用关键词/动态数值断言 | 用户 |
| NPC 动画（Idle 循环 / 靠近 Wave） | 仅预留：当前默认静态 Idle（seek+pause）；如需启用由逻辑发信号 + VisualController 驱动（D-008），待用户决定 | 用户 |
| D-021 默认摆位（阿豆/飞船） | 默认 GuideNPC (-1.8,0,11.9)、CrashedShip (-5.8,0,13)；M4 由用户重摆（只改 Level01 `Props` 下 transform；NPC 自动面向出生点，可改 `face_target`） | 用户 |
| HUD 目标线 / 教程任务系统 / MainMenu / PauseMenu | 用户明确不做/未列入本次；HUD 目标线与 MainMenu/PauseMenu 仍待后续里程碑 | 用户 |
| 环境套件 | 用户暂缓（M4 布局前下载）；`LevelArtRoot` 插槽待接线 | 用户 + 执行 AI |
| 普通南瓜模型替换 | 当前为 Quaternius Pumpkin.glb（运行时加载、归一到 0.9m）；如需换模型只替换 `Assets/Models/Crops/Pumpkin/` + CREDITS 行 | 用户 |
| 源码许可（README） | 待定 | 用户 |
| 正式音乐 / 音效与 AudioBus | 推迟到音频正式接入里程碑；M1 保持旧 `Sfx` 实现（D-007） | 执行 AI |
| 占位 wav 复现 | 已提供 `tools/gen_placeholder_audio.py`（输出 `Assets/Audio/SFX/`）；干净 clone 无 wav 时 Sfx 静音但安全 | 执行 AI |
| `docs/images/*.png` 导入 | 由 `docs/images/.gdignore` 让引擎跳过导入（文档截图不参与构建、不生成 `.import`） | 执行 AI |
