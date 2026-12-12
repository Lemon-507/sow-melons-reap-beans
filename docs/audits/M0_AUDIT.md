# M0 基建提交 — 静态审计（独立验证）

- **审计对象**：`D:\GameDev\sow-melons-reap-beans`，commit `ba2b198b35ea74553c117c7e7bcabe755ce6221b`
  （`chore(m0): 新工程基建 — 固定 Godot 4.8 引擎 + 4.8 白名单 dev.ps1/build_exe.ps1`，2026-12-12 23:48:13 +0800）
- **审计人**：verifier（独立 QA，非 M0 实现者）
- **审计时间**：2026-12-12 23:49–23:58 +0800
- **审计方式**：**纯静态**。按本轮约束未运行 Godot 工程、未跑 `dev.ps1`；唯一一次引擎执行是
  `tools/engine/godot.exe --headless --version` 单次版本查询（任务明确允许）。动态 `check` 与 10 测试见 `M1_AUDIT.md`。
- **重要并发说明**：审计期间 Lead 并行完成了 M1 移植并提交 `4790c96`（23:52:48）。本报告所有判定一律以
  `ba2b198` 的 **git blob** 内容为准（`git cat-file blob`，不看工作区漂移），与当前工作区状态无关。
- **判定基线**：`旧仓 D:\GameDev\sow-melons\docs\VSLICE_BOOTSTRAP.md` §1/§2/§6、`docs/REBUILD_PLAN.md` §3/§4/§7。

## 结论：**PASS-with-issues**

M0 提交在 8 项静态清单上全部满足要求，**无 Blocker、无 Major**；发现 4 条 Minor 与 4 条 Info（均为
可跟踪的配置/文档一致性问题，不阻塞 M1）。唯一需要 Lead 知悉的历史问题是 **LFS 方案在 M0 提交后按决策
D-003 被放弃**——M0 提交本身按清单判定通过，且已由 M1 commit `4790c96` 用“二进制资产不进 git”方案替代。

> 注：本轮任务的审计清单第 4 条写“白名单含 5 项”。实测 `dev.ps1` 为 **4 条正则**、`build_exe.ps1` 为
> **6 条正则**；4 条正则恰好覆盖 5 种已知噪声文本（`editor_settings-4.8.tres` 的 “Cannot save file” 与
> “Error saving editor settings” 两种文本由同一条正则覆盖）。见问题 M0-01。

---

## 逐项检查表

| # | 检查项 | 结果 | 关键证据 |
|---|---|---|---|
| 1 | git 状态 / main / M0 提交 / 30 文件 / 禁跟踪路径 | **PASS** | 审计开始时 `## main` + `nothing to commit, working tree clean`；`rev-parse HEAD` = `ba2b198…`；`git show --stat ba2b198` 结尾 `30 files changed, 1167 insertions(+)`；8 类禁跟踪路径在提交树中命中数均为 0 |
| 2 | 编码：.ps1 带 BOM；.tscn/.tres/.gd/.md/.cfg/.godot/.gitignore/.gitattributes 无 BOM | **PASS** | 30 个 blob 逐字节：2/2 个 `.ps1` 首 3 字节 `EF BB BF`；13 个非空文本文件首字节均非 BOM；0 个 CR；UTF-8 全部合法；`icon.ico` 为二进制不适用 |
| 3 | 引擎固定 4.8.stable / 导出模板 / 不进 git | **PASS** | `--version` exit=0 输出 `4.8.stable.steam.6b1d9928d`；exe SHA256 与 Steam 源**完全相同**；模板 `windows_release_x86_64.exe` + `version.txt` 存在且 SHA256 与 Steam 源相同；`version.txt` 内容 `4.8.stable\n`；`tools/engine/` 不在 `git ls-files`，被 `.gitignore:9` 排除 |
| 4 | dev.ps1 / build_exe.ps1 适配 4.8 | **PASS**（附注 M0-01/M0-02） | 候选顺序均含 `tools/engine/godot.exe`；`4.8.*` 版本校验 dev 版 FAIL/exit 1、build 版 throw；白名单 4/6 条正则且**无任何 4.7 残留**；日志扫描规则仍为 `^(SCRIPT ERROR\|Parse Error\|USER ERROR\|ERROR):` 非白名单即失败；两脚本 PS 5.1 Parser **0 错误**、UTF-8 BOM 存在 |
| 5 | project.godot 配置与输入映射 | **PASS** | `config/features` = `("4.8","Forward Plus")`；`run/main_scene` 指向提交内存在的 `Scenes/World/Level01.tscn`；输入映射 11 个基础动作 + `hotbar_1..4` = 15 个 action，键码与旧仓 **15/15 完全一致**；`Jolt Physics`；`d3d12`；M0 无 `[autoload]`，符合预期（M1 加） |
| 6 | .gitignore / .gitattributes / LFS / hooks | **PASS**（附注 M0-03） | 必需 8 类路径全部覆盖且 `git check-ignore` 实测命中；`* text=auto eol=lf`；LFS 规则覆盖 `*.glb/*.gltf/*.png/*.wav/*.ogg/*.blend` 等 15 条；`binary` 标记 5 条；git-lfs 3.7.1 已装、`filter.lfs.*` 在 **global** 配置中；本仓 hooks 仅 14 个 `.sample`、0 个启用钩子（沙箱已知情况，记录）；M0 后决策 D-003 已改为二进制不入 git |
| 7 | 旧仓未被动过 | **PASS** | 旧仓 HEAD 仍 `f3ac1f8…`；tag `v0.5.0` 存在；`status --short` 仅 `?? docs/VSLICE_BOOTSTRAP.md`；`log -3` 与 `reflog -3` 顶部均 `f3ac1f8`，无新 commit |
| 8 | 红线合规抽查 | **PASS**（附注 M0-02） | 提交内无任何网络下载调用（`Invoke-WebRequest/curl/wget/DownloadFile/Start-BitsTransfer` 命中 0；唯一 `http` 是 `icon.svg` 的 SVG 命名空间）；无 GUI 编辑器痕迹证据；`Assets/_inbox/` 为空且未跟踪；提交内 `D:\GameDev`、`sow-melons`、`reap-beans` 命中 **0**（旧仓绝对路径零硬编码） |
| 9 | 文档一致性（可选） | **PASS**（附注 M0-05） | `docs/TECH_SPEC.md` 此时已出现（untracked，审计读取时 146 行）：§1 引擎事实、§7 白名单与本审计一致；§4 D-003 与 M1 commit 内容一致。审计早期版本 §4 末尾曾有一句“待 Lead 统一提交”的过期表述，该文档 23:54 回填修订后已改为“已随 M1 commit `4790c96` 提交”（已闭合，见 M0-05） |

---

## 1. git 状态（PASS）

审计开始（23:49:09）的第一条快照即为干净状态，满足 BOOTSTRAP §6 M0 “`git status` 干净”：

```
$ git -C D:\GameDev\sow-melons-reap-beans status --short --branch
## main
$ git log --oneline -10
ba2b198 chore(m0): 新工程基建 — 固定 Godot 4.8 引擎 + 4.8 白名单 dev.ps1/build_exe.ps1
$ git rev-list --count HEAD
1
$ git show --stat ba2b198 | tail -2
 tools/make_ico.py                  |  39 +++
 30 files changed, 1167 insertions(+)
```

- 分支 `main`；`ba2b198` 是仓库唯一提交（root commit），即 M0 提交；提交含 **30 个文件**（`git ls-tree -r` 亦 30）。
- 禁跟踪路径逐条扫描 M0 提交树，命中数全部为 0（命令见附录）：

| 禁止路径 | 提交树命中 |
|---|---|
| `.godot/` | 0 |
| `.engine_data/` | 0 |
| `logs/` | 0 |
| `Tests/_tmp/` | 0 |
| `build/` | 0 |
| `dist/` | 0 |
| `Assets/_inbox/` | 0 |
| `tools/engine/` | 0 |

- 工作区中这些目录/文件均存在（引擎缓存、日志、固定引擎），但被 `.gitignore` 正确排除：
  `git check-ignore -v` 分别报 `.gitignore:2` `.godot/`、`:6` `.engine_data/`、`:12` `logs/`、`:13` `Tests/_tmp/`、
  `:9` `tools/engine/`、`:18` `Assets/_inbox/`；`git check-ignore build/x.exe dist/x.zip` → `:14` `build/`、`:15` `dist/`。
- **untracked 说明**：审计开始时无 untracked；审计中/结束时出现的 `README.md`、`docs/DECISIONS.md`、
  `docs/TECH_SPEC.md`、`docs/VS_PLAN.md`、`Assets/Licenses/CREDITS.md` 是另一 teammate 按 Lead 指令回填的文档，
  **不属于 M0 失败**（且审计期间 Lead 已提交 M1 `4790c96`，M0 文件被 M1 正常演进：`.gitignore`、`.gitattributes`、
  `project.godot`、`Scenes/World/Level01.tscn` 有修改——见附录时间线）。

## 2. 编码（PASS）

对 **M0 提交内** 的 30 个 blob 用 `git cat-file blob > file` 落盘后逐字节判断（不依赖工作区）：

| 文件 | 字节数 | 前 3 字节 | BOM | 期望 | 判定 |
|---|---|---|---|---|---|
| `tools/dev.ps1` | 22135 | `EF BB BF` | 有 | .ps1 必需 BOM | ✅ |
| `tools/build_exe.ps1` | 15080 | `EF BB BF` | 有 | .ps1 必需 BOM | ✅ |
| `.editorconfig` | 33 | `72 6F 6F` (`roo`) | 无 | 文本无 BOM | ✅ |
| `.gitattributes` | 957 | `23 20 E6` (`# `+UTF-8) | 无 | 无 BOM | ✅ |
| `.gitignore` | 469 | `23 20 47` | 无 | 无 BOM | ✅ |
| `Scenes/World/Level01.tscn` | 919 | `5B 67 64` (`[gd`) | 无 | 无 BOM | ✅ |
| `export_presets.cfg` | 1136 | `5B 70 72` | 无 | 无 BOM | ✅ |
| `project.godot` | 5856 | `3B 20 45` | 无 | 无 BOM | ✅ |
| `icon.svg` | 995 | `3C 73 76` | 无 | 无 BOM | ✅ |
| `icon.svg.import` | 1117 | `5B 72 65` | 无 | 无 BOM | ✅ |
| `tools/gen_app_icon.gd` | 1223 | `65 78 74` (`ext`) | 无 | 无 BOM | ✅ |
| `tools/gen_app_icon.gd.uid` | 20 | `75 69 64` | 无 | 无 BOM | ✅ |
| `tools/make_ico.py` | 1216 | `23 21 2F` (`#!/`) | 无 | 无 BOM | ✅ |
| `icon.ico` | 361102 | `00 00 01` | — | 二进制（ICO 头） | N/A |
| 16 个 `.gitkeep` | 0 | — | — | 0 字节占位 | N/A |

- 13 个非空文本文件 **全部无 BOM**、全部通过严格 UTF-8 解码、`CR` 计数全部为 0（LF 统一）。
- 分类覆盖：`.ps1` 2/2 带 BOM；`.tscn` 1/1、`.gd` 1/1、`.cfg` 1/1、`.godot` 1/1、`.gitignore`、`.gitattributes`
  均无 BOM；`.tres`、`.md` 在 M0 提交中**没有文件**（N/A，M1 才加入）。
- 附加：`icon.ico` 头 `00 00 01 00`、条目数 7（16/24/32/48/64/128/256），与 `tools/make_ico.py` 声明一致。

## 3. 固定引擎（PASS）

| 检查点 | 结果 | 证据 |
|---|---|---|
| `tools/engine/godot.exe` 存在 | ✅ | 159,713,096 bytes，mtime 2026-12-12 10:30 |
| `--headless --version` | ✅ | `cmd /c "...\godot.exe" --headless --version` → exit=0，输出 `4.8.stable.steam.6b1d9928d`（以 `4.8.stable` 开头，满足任务要求） |
| 与 Steam 源一致 | ✅ | 工程内 exe SHA256 = `D21451C39A8D2163C4556F276E1B1A5E6C43A53B34D423BB878A8DFD037810DC`，与 `D:\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe` **完全相同** |
| 导出模板 | ✅ | `tools/engine/editor_data/export_templates/4.8.stable/windows_release_x86_64.exe`（104,544,768 B，SHA256 与 Steam 源相同）+ `version.txt`（11 B：`34 2E 38 2E 73 74 61 62 6C 65 0A` = `4.8.stable\n`，Trim 后 = `4.8.stable`）；另有 `windows_release_x86_64_console.exe`（同样与 Steam 源一致） |
| 便携/自包含模式 | ✅ | 引擎目录含 0 字节 `._sc_` 标记文件（Godot self-contained 模式标记），`editor_data/` 与 exe 同级，导出模板按版本目录可被发现 |
| 引擎目录不入 git | ✅ | 不在 `git ls-files`；`git check-ignore -v tools/engine/godot.exe` → `.gitignore:9:tools/engine/`；`git status --ignored` 显示 `!! tools/engine/` |
| 引擎目录内容 | 记录 | `editor_data/` 内有 `editor_settings-4.8.tres`、`cache/editor_doc_cache-4.8.res` 等缓存（均被 ignore）；与白名单提到的 4.8 文件同名，说明白名单文本真实存在；不深究 |

> 注：任务要求“输出以 4.8.stable 开头”。实际输出 `4.8.stable.steam.6b1d9928d` 前缀满足。

## 4. dev.ps1 / build_exe.ps1 适配（PASS，附注 M0-01 / M0-02）

### 4.1 `tools/dev.ps1`（M0 blob，22,135 B，509 行，UTF-8 BOM，Parser 0 错误）

| 检查点 | 结论 | 证据 |
|---|---|---|
| 引擎候选顺序含 `tools/engine/godot.exe` | ✅ | L126–L139 `Resolve-GodotPath`：`-Godot` → `$env:GODOT_EXE` → `Join-Path $PSScriptRoot 'engine\godot.exe'`（= `tools/engine/godot.exe`，L131）→ Steam 默认路径（L132） |
| 版本校验 4.8.* 才继续，否则 FAIL | ✅ | L150–L174：`ExpectedVersionPrefix='4.8.'`（L152）；`Get-EngineVersion` 执行 `--headless --version` 写 `logs/godot_version.txt`（L155–L164）；不匹配时打印“引擎版本不匹配…”、`RESULT: FAIL (engine version mismatch)` 并 `exit 1`（L167–L174） |
| 白名单 4.8（无 4.7 残留） | ✅ | L176–L186，共 **4 条正则**：`Failed to read the root certificate store`、`editor_settings-4\.8\.tres`、`editor_doc_cache-4\.8\.res`、`Condition "p_image\.is_null\(\)"`；全脚本 `4.7` / `editor_settings-4.7` / `editor_doc_cache-4.7` 命中 **0** |
| 日志扫描规则 | ✅ | L274：`$trimmed -match '^(SCRIPT ERROR\|Parse Error\|USER ERROR\|ERROR):'`；命中后逐条比对白名单，未命中 → `Errors` → `Write-IssueReport` 置 `$script:Failed`（L348–L354）→ `RESULT: FAIL`；WARNING 仅展示不判失败（L290–L296）；崩溃关键词单独判失败（L298–L303） |
| `--log-file` 在 `--` 之前 | ✅ | `Invoke-Godot` L206–L222：先拆引擎参数/用户参数，`--log-file` 插入引擎参数区，用户参数放 `--` 之后；输出用 `cmd.exe /c ... > file 2>&1`（L224–L231），符合沙箱 GUI 子进程限制 |
| APPDATA 重定向 | ✅ | L123、L144：`$env:APPDATA = <Root>\.engine_data`；日志写 `logs/` |
| 参数契约（REBUILD_PLAN §4.2） | ✅ | `Frames/Scene/Name/Camera/PlayerPos/Interact/GrowPlots/Pitch/Yaw/Seed/Tool/UseTool/Fertilize/Harvest/Cores/BossSeed/Ritual/BossTelegraph/BossPhase2/Result/Failure/ShotFrames/Godot/NoImport/SmokeTest/Full` 全部存在；命令集 `check/run/shot/import/clean` 全部存在 |
| BOM / Parser | ✅ | 首 3 字节 `EF BB BF`；PowerShell 5.1 `Parser::ParseFile` → **ParseErrors=0** |

### 4.2 `tools/build_exe.ps1`（M0 blob，15,080 B，303 行，UTF-8 BOM，Parser 0 错误）

| 检查点 | 结论 | 证据 |
|---|---|---|
| 引擎候选顺序 | ✅ | L55–L66 与 dev.ps1 同序（`tools/engine/godot.exe` 在 L60，Steam 回退 L61） |
| 版本校验 | ✅ | L70–L80：同样 `--headless --version`；非 `4.8.` 前缀 → `throw`（不静默继续） |
| 白名单 | ✅ | L129–L136 共 **6 条**：4 条 4.8 噪声 + 旧仓遗留的 `Cannot save file .*editor_data`、`Unable to read the root certificate`；`4.7` 命中 **0** |
| 日志扫描规则 | ✅ | L146–L165 `Get-ProjectErrors` 使用同一 `^(SCRIPT ERROR\|Parse Error\|USER ERROR\|ERROR):`；L167–L176 `Assert-Clean-Logs` 发现非白名单项即 `throw` |
| 版本默认 `1.0.0-demo` | ✅ | L34 `[string]$Version = '1.0.0-demo'` |
| 导出链路 | ✅ | `--headless --import` → `--headless --export-release <Preset> <ExePath>`；`export_presets.cfg` 为 Windows Desktop/x86_64/`embed_pck=true`/`res://icon.ico`；冒烟测试走导出 exe + DevTools 截图 |
| BOM / Parser | ✅ | 首 3 字节 `EF BB BF`；Parser **0 错误** |

### 4.3 白名单行为验证（静态单元测试，不运行 dev.ps1）

我把两份脚本中的正则规则原样抽出，对 5 种已知噪声 + 4 种真实错误做匹配仿真：

| 输入行 | dev.ps1 | build_exe.ps1 |
|---|---|---|
| `ERROR: Failed to read the root certificate store.` | 白名单 | 白名单 |
| `ERROR: Cannot save file '…/editor_settings-4.8.tres'.` | 白名单 | 白名单 |
| `ERROR: Error saving editor settings to '…/editor_settings-4.8.tres'.` | 白名单（同一正则覆盖） | 白名单 |
| `ERROR: Error saving editor doc cache to '…/editor_doc_cache-4.8.res'.` | 白名单 | 白名单 |
| `ERROR: Condition "p_image.is_null()" is true.` | 白名单 | 白名单 |
| `ERROR: Cannot open file 'res://…'` | **FAIL** | **FAIL** |
| `SCRIPT ERROR: …` / `Parse Error: …` / `USER ERROR: …` | **FAIL** | **FAIL** |
| `WARNING: …` | 非失败 | 非失败 |

结论：日志扫描语义正确——白名单只放行 4.8 环境噪声，任何真实工程错误仍判 FAIL。

## 5. project.godot（PASS）

M0 blob：`project.godot` 5,856 B / 107 行，UTF-8 无 BOM，无 `[autoload]`（M0 预期为空）。

| 检查点 | 结果 | 证据 |
|---|---|---|
| `config/features` | ✅ | L15 `config/features=PackedStringArray("4.8", "Forward Plus")` |
| 主场景 | ✅ | L14 `run/main_scene="res://Scenes/World/Level01.tscn"`；`git cat-file -e ba2b198:Scenes/World/Level01.tscn` → 存在（919 B / 26 行占位场景：WorldEnvironment + DirectionalLight + Ground + Camera3D） |
| `physics/3d/physics_engine` | ✅ | L103 `3d/physics_engine="Jolt Physics"` |
| `rendering_device/driver.windows` | ✅ | L107 `rendering_device/driver.windows="d3d12"` |
| display stretch | ✅ | L20–L21 `canvas_items` / `expand`（REBUILD_PLAN §3.1） |
| 输入映射 | ✅ | 15 个 action = 11 个基础 + `hotbar_1..4`，与旧仓 `project.godot` **名称与键码 15/15 完全一致**（见下表） |
| autoload 为空 | ✅（预期） | M0 无 `[autoload]` 段；BOOTSTRAP 说明 M1 才加，M1 commit `4790c96` 已加 `DevTools/RunState/Sfx` |

输入映射实测（`physical_keycode`，`tool_use` 为 `InputEventMouseButton.button_index=1`）：

| action | 新工程 | 旧仓 | 一致 |
|---|---|---|---|
| move_forward / backward / left / right | 87 / 83 / 65 / 68 | 87 / 83 / 65 / 68 | ✅ |
| sprint | 4194325 | 4194325 | ✅ |
| jump | 32 | 32 | ✅ |
| interact | 69 | 69 | ✅ |
| tool_use | button_index=1 | button_index=1 | ✅ |
| seed_cycle | 81 | 81 | ✅ |
| fertilize | 70 | 70 | ✅ |
| restart | 82 | 82 | ✅ |
| hotbar_1..4 | 49/50/51/52 | 49/50/51/52 | ✅ |

（任务说法“输入映射 11 个”应理解为 11 个基础动作；`hotbar_1..4` 另计，共 15 个，与旧仓一致。）

## 6. .gitignore / .gitattributes / LFS / hooks（PASS，附注 M0-03）

### 6.1 `.gitignore`（M0 blob，23 行）

| 必需项 | 规则行 |
|---|---|
| `.godot/` | L2 |
| `.engine_data/` | L6 |
| `logs/` | L12 |
| `Tests/_tmp/` | L13 |
| `build/` | L14 |
| `dist/` | L15 |
| `Assets/_inbox/` | L18 |
| `tools/engine/` | L9 |

额外：`.android/`、`*.tmp`、`Thumbs.db`、`desktop.ini`。`git check-ignore` 对嵌套路径（`build/x.exe`、`dist/x.zip`、
`logs/x.log`、`Tests/_tmp/x.png`、`Assets/_inbox/pack/a.glb`、`.godot/editor/x`）实测全部命中。

### 6.2 `.gitattributes`（M0 blob，26 行）

- L2 `* text=auto eol=lf` ✅
- LFS 规则 15 条：`*.glb *.gltf *.bin *.blend *.png *.jpg *.jpeg *.exr *.hdr *.tga *.psd *.wav *.ogg *.mp3 *.flac`
  → `filter=lfs diff=lfs merge=lfs -text` ✅（覆盖任务要求的 glb/gltf/png/wav/ogg/blend）
- 二进制标记 5 条：`*.exe *.dll *.pck *.zip *.ico binary` ✅
- `git check-attr` 实测：`bean.glb`/`shot.wav` → `filter: lfs`；`icon.ico` → `binary`；`project.godot` → `text: auto`、`eol: lf` ✅

### 6.3 运行时 LFS 配置与 hooks（记录）

- `git lfs version` → `git-lfs/3.7.1 (GitHub; windows amd64; go 1.25.1)`
- `git config --local --list`：**没有** `filter.lfs.*`，只有 `lfs.repositoryformatversion=0`；
- `git config --global --list`：有 `filter.lfs.clean/smudge/process/required` 四条（LFS 过滤器由全局配置提供）；
- `.git/hooks`：**0 个启用钩子**，仅 14 个 `*.sample`（沙箱/未执行 `git lfs install` 的已知情况，按任务要求记录即可）。
- **M0 提交后演进（Lead 通知 + 实测）**：TECH_SPEC §4 决策 D-003 记录“本机沙箱禁止 git-lfs filter 子进程
  （`sh.exe: couldn't create signal pipe, Win32 error 5`），LFS 不可用”，改为**二进制资产不进 git**；
  M1 commit `4790c96` 已把 `.gitattributes` 的 `filter=lfs` 规则全部替换为 `binary` 标记，把 `.gitignore` 改为
  `Assets/**` 整体排除（放行 `Assets/Licenses/**` 与 `.gitkeep`）。因此 **M0 的 LFS 条款在提交时按清单判定通过，
  现已被 M1 决策替代，无需修复**。

## 7. 旧仓未被修改（PASS）

```
$ git -C D:\GameDev\sow-melons status --short
?? docs/VSLICE_BOOTSTRAP.md
$ git -C D:\GameDev\sow-melons log --oneline -3
f3ac1f8 feat(export): 一键导出 Windows 免安装可玩版（单文件 exe + zip）
3230be6 docs(rebuild): 新增从零重建项目计划书 + 旧文档历史标注
2d1e936 feat(m5): boss 血量 3000 + 死亡失败结算/R 重开整局 + HUD/headless 收尾
$ git -C D:\GameDev\sow-melons tag
v0.5.0
$ git -C D:\GameDev\sow-melons rev-parse HEAD
f3ac1f80c8f5ea96bd967fe6d504febd0dcd70f6
```

- HEAD 仍 `f3ac1f8`；tag `v0.5.0` 存在；工作区只有未跟踪的 `docs/VSLICE_BOOTSTRAP.md`（本轮依据文档本身，符合预期）；
- `reflog -3` 顶部仍 `f3ac1f8` → **没有新增 commit**。

## 8. 红线合规抽查（PASS，附注 M0-02）

| 红线项 | 结果 | 证据 |
|---|---|---|
| 不联网下载 | ✅ | M0 提交内 `https?://` 唯一命中是 `icon.svg` 的 `xmlns="http://www.w3.org/2000/svg"`（XML 命名空间，非网络请求）；`Invoke-WebRequest` / `Invoke-RestMethod` / `DownloadFile` / `Start-BitsTransfer` / `curl` / `wget` 命中 **0**。`make_ico.py` 仅用本地 Pillow；`gen_app_icon.gd` 仅本地 SVG→PNG |
| 不打开 GUI 编辑器 | ✅（无痕迹） | `logs/` 存在但内容均为 dev.ps1 生成或引擎 `--log-file` CLI 日志；`.godot/editor/` 内是 `filesystem_cache`、`project_metadata.cfg`、资源 folding 缓存，均为 headless `--import` 正常产物；未发现 GUI 编辑器运行痕迹（无法绝对证明“没开过”，但无正面证据，且 M0 的 dev.ps1 仅 headless/窗口运行） |
| `Assets/_inbox/` 为空/未跟踪 | ✅ | `Assets/_inbox/` 仅一个 0 字节 `.gitkeep`，整目录被 M0 `.gitignore:18`（`Assets/_inbox/`）排除（HEAD 中该规则位于 `:26`），未出现在 M0 提交 |
| 无旧仓绝对路径硬编码 | ✅ | 对 M0 全部 blob 搜 `D:\GameDev`、`sow-melons`、`reap-beans` → **0 命中**（连注释里也没有）。补充记录：`dev.ps1:132`、`build_exe.ps1:61` 各有一处 `D:\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe` 环境回退路径（**不是**旧仓路径，见 M0-02） |
| 无旧仓代码依赖 | ✅ | 新仓独立 git 仓库（`git remote -v` 为空、无 submodule、仅 1 个 root commit），不存在对旧仓路径/文件的运行期依赖 |

## 9. 文档一致性（可选，PASS 附注）

审计时 `docs/TECH_SPEC.md` 已由另一 teammate 写出（untracked；审计读取时 9,972 B / 146 行，23:54 回填后为 10,304 B / 147 行）。抽查结果：

| TECH_SPEC 内容 | 与本审计一致性 |
|---|---|
| §1 引擎：4.8.stable、`tools/engine/` + `._sc_` + 4.8.stable 模板、解析顺序、版本前缀 `4.8.`、dev FAIL/build throw | ✅ 全部一致 |
| §2 `project.godot`：features/main_scene/physics/d3d12/输入映射 | ✅ 与 M0 提交一致；其中列出的 autoload 三条属于 M1 状态（HEAD 已有），M0 提交无 autoload 属预期 |
| §7 白名单“以下 4 条” | ✅ 与 `dev.ps1` 的 4 条正则一致；与任务“5 项”表述差异见 M0-01 |
| §4 D-003：二进制不进 git、`.gitattributes` 仅 binary 标记、`Assets/**` 排除 | ✅ 与 M1 commit `4790c96` 的实际内容一致（M0 提交尚无此修订，属后续决策，合理） |
| §4 末尾“上述 .gitignore / .gitattributes 修订…待 Lead 统一提交”（审计早期读取的版本） | ✅ 已闭合：该文档 23:54 回填修订后改为“已随 M1 commit `4790c96` 提交”，与仓库一致（见 M0-05） |

- M0 提交本身不含 `docs/` 与 `README.md`（BOOTSTRAP §2 列出了最终目录结构，但 §6 的 M0 验收未要求文档），故 **N/A**；
  相关文档在 M0 后由 teammate 回填。

---

## 问题清单（按严重度排序）

### Blocker（0）

无。

### Major（0）

无。

### Minor（4）

| ID | 问题 | 证据/位置 | 影响 | 建议 |
|---|---|---|---|---|
| **M0-01** | 白名单项数在“任务期望 5 项 / dev.ps1 4 条 / build_exe.ps1 6 条 / TECH_SPEC §7 4 条”之间表述不一致 | `dev.ps1` L177–L186（4 条）；`build_exe.ps1` L129–L136（6 条） | 功能上无错误（4 条正则覆盖 5 种噪声文本，单元测试已证）；但跨脚本集合不一致，未来某条噪声可能在 build_exe 放行而在 dev.ps1 判 FAIL | 统一两份脚本的白名单集合；文档写明“4 类正则 = 5 种噪声文本”；把 `Cannot save file .*editor_data`、`Unable to read the root certificate` 加进 dev.ps1 或从 build_exe 移除 |
| **M0-02** | 引擎回退到开发机绝对路径 Steam 安装 | `dev.ps1:132`、`build_exe.ps1:61` | `tools/engine/godot.exe` 缺失时**静默**用 Steam 引擎（虽会被 `4.8.*` 版本校验兜底，但削弱“固定版本/自包含”意图，且依赖本机路径） | 回退到 Steam 时打印醒目 WARN；或要求必须 `-Godot/$env:GODOT_EXE` 显式指定，不再默认回退；Steam 路径仅保留为文档说明 |
| **M0-03** | LFS 规则“声明存在但运行环境不可用/配置不完整” | M0 `.gitattributes` L5–L19；本仓无 `filter.lfs.*` 本地配置；hooks 仅 0 启用 + 14 sample | M0 提交虽按清单通过，但首次提交 `.wav/.png` 等 LFS 资产时会失败（TECH_SPEC §4 已实测 `sh.exe signal pipe` 错误） | **已由决策 D-003 + M1 commit `4790c96` 修复**（二进制资产不进 git）。仅需保持文档一致；若未来恢复 LFS，先 `git lfs install` 并验证 filter 可用 |
| **M0-04** | M0 的 `check PASS` 动态证据未留档 | 提交信息声明“验收：…RESULT: PASS (0 project errors)”；但 `logs/`（gitignore）已被 M1 运行覆盖，审计时 `logs/check.log` 是 M1 的 `m5_run_flow_test` 输出 | 静态审计无法独立复核 M0 动态验收（本轮任务亦禁止跑引擎，符合预期） | M1 起把关键验收日志摘要/截图归档到 `docs/`（见 M1_AUDIT 项 1/2 的实际执行） |

### Info（4）

| ID | 观察 | 说明 |
|---|---|---|
| M0-05 | 文档同步提示（审计期间已闭合）：`.gitignore:8` 与 `.gitattributes:4` 注释引用 `docs/TECH_SPEC.md`（M0 提交时该文档不存在，现已在工作区补齐）；TECH_SPEC §4 的过期句已在 23:54 回填修订中修正；00:01 文档已随 docs commit `38cf127` 提交 | 非 M0 提交缺陷；无功能影响。已被后续 docs 提交闭合 |
| M0-06 | M0 提交不含 `README.md` / `docs/` 骨架 / `Scripts/autoload` 等最终结构目录 | BOOTSTRAP §2 是最终目录结构；§6 M0 验收只要求骨架 + 固定引擎 + dev/build + project.godot + check，故不算失败；M1 commit 已补齐大部分（README 由 teammate 回填中） |
| M0-07 | `Assets/_inbox/.gitkeep` 存在于工作区但整目录被 ignore、未提交 | 干净 clone 不会有 `Assets/_inbox/`；M2 用户按 BOOTSTRAP 放入素材时需自建目录（或由后续脚本创建）。符合“inbox 不入 git”的设计 |
| M0-08 | 工具行为细节：`dev.ps1` 对 `clean` 也会先做引擎版本探针（引擎缺失则 clean 也失败）；`build_exe.ps1` 的导入步骤只校验退出码、不扫描 import 日志 | 均非 M0 失败项；后续如需可让 clean 跳过版本探针、build 导入日志也做扫描（与 dev.ps1 check 对齐） |

## 建议修复（按优先级）

1. （M1 收尾顺带）统一 `dev.ps1` / `build_exe.ps1` 白名单集合并更新 TECH_SPEC 表述（M0-01）。
2. 引擎回退策略改为“缺失即失败/显式警告”（M0-02）。
3. M1/M2 验收时把 `RESULT: PASS` 摘要与截图归档到 `docs/`，保证动态证据可追溯（M0-04）。
4. 文档归档提交时确保 `.gitignore/.gitattributes` 注释引用的 `docs/TECH_SPEC.md` 一并入库（M0-05，已基本闭合；TECH_SPEC 过期句已于 23:54 修正）。
5. LFS 事项无需修复（已由 D-003/M1 解决），仅在文档中保留决策记录（M0-03）。

---

## 附录 A：审计期间 git 时间线（并发说明）

| 时间 (+0800) | 事件 | 证据 |
|---|---|---|
| 23:48:13 | M0 提交 `ba2b198` | `git show -s --format=%ci` |
| 23:49:09 | 本审计首次快照：`## main` / `nothing to commit, working tree clean` | `git status` |
| 23:49:47 起 | Lead 并行写入 M1 文件（`.uid` 等开始出现） | 文件 mtime / `git status` 变化 |
| 23:52:48 | M1 提交 `4790c96`（95 files changed） | `git log` |
| 23:53:56 | 本审计末次二进制/引擎快照 | 命令输出 |
| 23:56+ | M1 动态验证开始（见 `M1_AUDIT.md`） | — |
| 00:01（12-13） | 另一 teammate 提交 docs commit `38cf127`（README+docs 四件套+CREDITS，5 文件 433 行；M0/M1 提交未变） | `git log` / `git show --stat 38cf127` |

M0 验收要求的“`git status` 干净”在 23:49:09 成立；之后工作区被 M1 工作占用属正常里程碑推进，**不是 M0 失败**。

## 附录 B：关键证据命令

```powershell
# git 基线
git -C D:\GameDev\sow-melons-reap-beans status --short --branch
git -C D:\GameDev\sow-melons-reap-beans log --oneline -5
git -C D:\GameDev\sow-melons-reap-beans show --stat ba2b198
git -C D:\GameDev\sow-melons-reap-beans ls-tree -r --name-only ba2b198
git -C D:\GameDev\sow-melons-reap-beans cat-file -s ba2b198:project.godot

# 编码（对提交内 blob，不读工作区）
git -C ... cat-file blob ba2b198:<path> > %TEMP%\blob.bin
# 然后 PowerShell: [IO.File]::ReadAllBytes(...) 判 EF BB BF / UTF-8 严格解码 / CR 计数

# 引擎（唯一一次引擎执行，允许的版本查询）
cmd /c "D:\GameDev\sow-melons-reap-beans\tools\engine\godot.exe --headless --version"

# 固定引擎来源核对
Get-FileHash -Algorithm SHA256 <工程内 godot.exe>; Get-FileHash -Algorithm SHA256 <Steam godot.exe>

# PS 5.1 语法解析（目标解释器）
[System.Management.Automation.Language.Parser]::ParseFile(<ps1>, [ref]$tokens, [ref]$errors)

# 忽略规则实测
git -C ... check-ignore -v .godot .engine_data logs Tests/_tmp build/x.exe dist/x.zip Assets/_inbox/x tools/engine/godot.exe
git -C ... check-attr -a -- Assets/Models/Crops/bean.glb Assets/Audio/SFX/shot.wav icon.ico project.godot tools/dev.ps1

# 旧仓只读核验
git -C D:\GameDev\sow-melons status --short; git -C D:\GameDev\sow-melons log --oneline -3; git -C D:\GameDev\sow-melons tag
```
