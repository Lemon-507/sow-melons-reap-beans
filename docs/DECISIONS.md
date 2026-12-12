# 决策记录（DECISIONS）

> 记录影响工程结构 / 流程的关键决策。编号唯一；新增追加，不改历史条目（变更另立新条目并注明取代关系）。
> 项目：Sow Melons 作品集垂直切片 · 更新：2026-12-12 · 状态值：已采纳 / 待验证 / 已回退
> 关联：[VS_PLAN.md](VS_PLAN.md) · [TECH_SPEC.md](TECH_SPEC.md)

---

## D-001 工作区目录名用 `sow-melons-reap-beans`

**日期** 2026-12-12 ｜ **状态** 已采纳

新工程**唯一工作区根目录**为 `D:\GameDev\sow-melons-reap-beans`（2026-12-12 用户再次确认）：BOOTSTRAP 示例写的是 `sow-melons-vslice`，那只是建议名，一律以当前工作目录为准；**禁止新建/切换到 `sow-melons-vslice` 或其它目录**，后续新会话、脚本与文档不得再按示例路径操作。已核实 `D:\GameDev\sow-melons-vslice` 不存在，本工程 git 仓库根即当前工作区。影响：文档与脚本中的路径示例统一用工程根 / 当前目录表示，避免硬编码错误目录名。

## D-002 引擎固定 Godot 4.8.stable

**日期** 2026-12-12 ｜ **状态** 已采纳

`tools/engine/` 内放便携版 Godot 4.8.stable（`godot.exe` + `._sc_` + `editor_data/export_templates/4.8.stable/windows_release_x86_64.exe`），本身不入 git；`dev.ps1` 与 `build_exe.ps1` 每次运行先校验版本前缀必须为 `4.8.*`，不匹配时 `dev.ps1` 直接打印 `RESULT: FAIL (engine version mismatch)` 并 exit 1、`build_exe.ps1` 直接 throw。原因：2026-12-12 Steam 自动把 4.7.2 升级到 4.8，旧仓白名单全部失效；固定版本避免工程再次被打断。已实测：2026-12-12 `dev.ps1 check` 启动打印 `Engine version: 4.8.stable.steam.6b1d9928d` 并通过 `4.8.*` 前缀校验。

## D-003 二进制资产不进 git（Git LFS 方案放弃）

**日期** 2026-12-12 ｜ **状态** 已采纳（取代原"Git LFS"方案）

原计划按 `.gitattributes` 用 Git LFS 管理美术 / 音频二进制，并在沙箱内 `git lfs uninstall --local` 移除 hooks、保留 filter 配置；但 2026-12-12 实测 `git add` 一个 LFS 跟踪的 `.wav` 时，git-lfs clean filter 需要 shell 子进程通道，被沙箱拒绝（`sh.exe: couldn't create signal pipe, Win32 error 5`），LFS 在本机不可用。最终采用 BOOTSTRAP §2 的**第二选项**：美术 / 音频等二进制资产**不进 git**，仅保留本地工作区 / 网盘；git 只提交代码、场景、`.tres` 资源数据、文档、工具；`Assets/**` 下的 `*.glb *.gltf *.png *.jpg *.wav *.ogg *.blend` 等由 `.gitignore` 排除；`.gitattributes` 只保留 `* text=auto eol=lf` 与二进制标记，不再写 `filter=lfs`。`Assets/Licenses/CREDITS.md` 与各目录占位 `.gitkeep` 仍进 git；`.gitignore` 以 `Assets/**` 整体排除并放行上述两个例外。理由：沙箱禁止 LFS filter 子进程，且"许可清单 + 下载来源"已足以在需要时重新获取素材。上述 `.gitignore` / `.gitattributes` 修订已随 M1 commit `4790c96` 提交。

## D-004 M1 采用忠实移植，不做逻辑 / 视觉解耦

**日期** 2026-12-12 ｜ **状态** 已采纳

M1 策略为**忠实移植**旧仓 v0.5.0 的逻辑与灰盒几何（Plot / Boss 等程序化几何暂留），本阶段不做逻辑 / 视觉解耦，也不引入 `VisualController`；解耦与视觉桥放到 M2 美术管线 Spike 的四件套验证时再做。理由：灰盒阶段删除程序化几何会破坏可玩性与 10 个测试的回归基准；先让"玩法 + 测试"在新工程站住，再替换表现层，风险最低。

## D-005 旧仓只读，测试文件名保持旧小写

**日期** 2026-12-12 ｜ **状态** 已采纳

旧仓 `D:\GameDev\sow-melons` 为只读参考 / 回归基准，禁止修改或提交；新工程建立独立 git 仓库。命名约定：测试文件名保持旧仓小写（`m1_movement_test`、`m2_growth_test`、…、`m5_run_flow_test` 等 10 个），脚本 / 场景文件名按 BOOTSTRAP §2 改为 PascalCase（`Scripts/…/PascalCase.gd`、`Scenes/…/PascalCase.tscn`）。目的：测试文件与旧仓可逐行对照，迁移时只在 preload 路径上做最小差异。M1 验收（2026-12-12）实测 57/57 个移植文件做"反向路径还原"后与旧仓 v0.5.0 对应文件逐字节一致；其中 `CropGrowth.gd` / `CropData.gd` / `RunState.gd` 的 SHA256 与旧仓完全相同，满足"原样 / 一行不改"要求。

## D-006 编码硬性规则

**日期** 2026-12-12 ｜ **状态** 已采纳

`.ps1` 必须为 **UTF-8 with BOM**（Windows PowerShell 5.1 解析中文必需）；`.gd` / `.tscn` / `.tres` / `.md` / `.cfg` 必须为 **UTF-8 无 BOM**（Godot 场景 / 资源遇 BOM 报 `Parse Error: Expected '['`）。写文件统一用 `[IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding($false)))`，禁止用 PS5.1 的 `Set-Content -Encoding UTF8`（会加 BOM）；写完做字节级校验。工具输出 / 日志统一走 `logs/` 与 `Tests/_tmp/`（均 gitignore）。

## D-007 M1 声音保持旧 Sfx 实现

**日期** 2026-12-12 ｜ **状态** 已采纳

M1 阶段 `Sfx` 保持旧实现：wav 从旧仓迁到 `Assets/Audio/SFX/` 并同步修改路径常量，不引入逻辑变更；AudioBus（Master / Music / SFX / UI）与正式音乐 / 音效推迟到音频正式接入里程碑（M2/M3 起）。理由：M1 目标是玩法与测试全绿，音频总线属于表现层改造，提前接入会扩大回归面。占位 wav 的复现工具 `tools/gen_placeholder_audio.py` 已移植（输出到 `Assets/Audio/SFX/`）；按 D-003 wav 不入 git，干净 clone 可用该脚本一键重新生成。
