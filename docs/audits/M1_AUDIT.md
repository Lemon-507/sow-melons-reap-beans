# M1 玩法移植 — 动态独立验证（独立 QA）

- **审计对象**：`D:\GameDev\sow-melons-reap-beans`，commit `4790c96a4ac8bcf668ff7f3c05e9cb42db82b799`
  （`feat(m1): 移植 v0.5.0 玩法逻辑/场景/资源与 10 个测试，重建灰盒 Level01`，2026-12-12 23:52:48 +0800）
- **审计人**：verifier（独立 QA，非 M1 实现者）
- **审计时间**：2026-12-12 23:54–23:59 +0800（Lead 承诺本轮工作区稳定、不并跑引擎/不改源码）
- **环境**：Windows PowerShell **5.1.26100.10248**；`git`；固定引擎 `tools/engine/godot.exe`
  = `4.8.stable.steam.6b1d9928d`（与 Steam 源自包含版 SHA256 相同，见 `M0_AUDIT.md`）
- **方法**：共 **11 次**独立引擎执行（1 次主场景 `check` + 10 次 headless 测试，均经 `tools/dev.ps1` 正式入口）；
  每次运行后把 `logs/check.log`、`logs/check.stdout.txt`、`logs/godot_version.txt` 复制到
  `%TEMP%\m1_audit\` 固化证据（`logs/` 每次会被覆盖）。静态比对一律用
  `git cat-file blob 4790c96:<path>` 取**提交内字节**，旧仓用 `f3ac1f8` 内容。
- **审计隔离**：未修改任何已跟踪文件；仅新建 `docs/audits/M0_AUDIT.md`、`docs/audits/M1_AUDIT.md`；
  引擎写 `logs/`、`.godot/`、`.engine_data/`、`Tests/_tmp/` 属允许范围。审计中导入生成、已清理的 untracked 文件见问题 M1-01。

> ⚠️ 注：本文针对 **M1 移植态（旧 v0.5.0 玩法）** 的历史验证。2026-12-13 用户授权的 D-015 改版
> （删霰弹枪/肉瓜/瓜怪、武器链草叉→手枪→步枪、蘑菇经济、步枪核心门槛）已改变部分数值与商店项，
> 新的回归基线见 `Tests/` 与 `docs/DECISIONS.md` D-015。

## 结论：**PASS-with-issues**

M1 的 9 项验收全部通过：**主场景 check PASS（0 工程错误）**、**10/10 测试 PASS（178 条 OK / 0 FAIL）**、
**57/57 移植文件保真**（含 1 处按 BOOTSTRAP §2 目录结构调整的音频路径迁移）、**数值零漂移**、
**无旧路径残留**、**编码/ git /红线 /截图 /回归全通过**。**无 Blocker、无 Major**；2 条 Minor 均为仓库卫生项
（`docs/images/*.import` 未 ignore、占位 wav 生成脚本未移植）；另有 1 条 TECH_SPEC 过期表述已在审计期间由文档回填修复
（已闭合，见 Info M1-03），均不影响 M1 验收与 M2 开工。

> 与 Lead 自测的对照：Lead 报“178 条 OK”，本审计独立复现 **178 条 OK 行、0 FAIL、10/10 PASS**，完全一致。
> 唯一计数差异来源：`m3_loop` 有 2 条**完全相同的 OK 文本**各出现 2 次（178 行 = 176 条唯一文本），见 Info M1-05。
>
> 并发说明：审计完成（约 00:01）后，另一 teammate 提交 docs commit `38cf127`（`README.md` + `docs/{DECISIONS,TECH_SPEC,VS_PLAN}.md`
> + `Assets/Licenses/CREDITS.md`，5 文件 433 行，**未触碰 M0/M1 源码**）；`ba2b198` 与 `4790c96` 均未变，本报告判定不受影响。
> 复核该提交：4 个 `.md` 均无 BOM / 0 CR；`TECH_SPEC` §4 已是修正后的表述（M1-03 闭合、且文档已入库）；
> `docs/images/*.import` 仍未写入 ignore（M1-01 仍开放）。

---

## 逐项检查表

| # | 检查项 | 结果 | 关键证据 |
|---|---|---|---|
| 1 | 主场景 `dev.ps1 check` | **PASS** | exit=0；导入 exit=0 / 7.56 s，主场景 60 帧 exit=0 / 1.25 s；日志扫描：白名单噪声 **1** 条（仅证书库）、工程错误 **0** 条；`RESULT: PASS (0 project errors)` |
| 2 | 10 个 headless 测试 | **PASS** | 10/10 `[xxx_test] RESULT: PASS`；逐测试 OK 行合计 **178**、FAIL **0**；每项 exit=0（`-Frames 600 -NoImport`） |
| 3 | 移植保真度（57 映射） | **PASS** | 纯文件名反向替换 56/57 逐字节相同；补上 BOOTSTRAP §2 要求的音频目录迁移（`Assets/audio/`→`Assets/Audio/SFX/`，仅 `Sfx.gd` 3 行）后 **57/57 逐字节相同**；`CropGrowth.gd`/`CropData.gd`/`RunState.gd` SHA256 与旧仓**完全相同**（无需替换即可比） |
| 4 | 玩法数值不漂移 | **PASS** | 初始 150 金、快豆 20/30/45/100/HP30、肉瓜 45/30/110/220/HP80、BOSS 3000、评级 360/480/720、商店 250/150/15/30/20/45、浇水冷却 5.0 等全部与旧仓一致（文件级一致 + 逐项抽查） |
| 5 | 引用完整性 | **PASS** | 大小写敏感扫描：源码/场景/资源/测试/工程文件中旧小写路径命中 **0**；`docs/VS_PLAN.md` 4 处命中为“旧→新映射表”文档（合理）；`project.godot` 三条 autoload + main_scene 在 HEAD 与工作区均真实存在 |
| 6 | 编码（M1 提交内字节） | **PASS** | HEAD 121 个跟踪文件：2/2 `.ps1` **有 BOM**；其余 115 个文本文件（含 16 个 0 字节 `.gitkeep`）**无 BOM**；4 个二进制（3 PNG + icon.ico）；CR 计数 0；UTF-8 全部合法；违规 **0** |
| 7 | git / 红线 | **PASS** | `4790c96` 提交恰好 **95 文件**；工作区已跟踪文件 **0 修改**；`Assets/**` 二进制未跟踪（D-003，HEAD 下 Assets 仅 15 个 `.gitkeep`）；HEAD `.gitattributes` 无 `filter=lfs` 残留；旧仓 HEAD 仍 `f3ac1f8`、tag `v0.5.0`、无新 commit |
| 8 | 截图证据 | **PASS** | 3 张 PNG（HEAD blob）：magic `89 50 4E 47 0D 0A 1A 0A`、IHDR 均 **1280×720**、尺寸与提交统计一致；`m1_overview.png` 目视检查为真实 HUD 渲染画面（非空白） |
| 9 | 回归 warning 抽查 | **PASS** | `m1_movement`、`m5_run_flow` 及全部 11 次运行：`WARNING:` 日志行 **0**；仅每次 1 条证书库 ERROR（白名单）；崩溃关键词 **0** |

---

## 1. 主场景 check（PASS）

**命令**（与任务/BOOTSTRAP §6 一致）：

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
```

**实测输出**（exit code = 0）：

```text
Godot: D:\GameDev\sow-melons-reap-beans\tools\engine\godot.exe
Engine version: 4.8.stable.steam.6b1d9928d

== [1] headless 导入资源 ==
   exit=0  7.56s
== [2] headless 运行主场景 60 帧 ==
   exit=0  1.25s
== [3] 扫描日志 ==
-- 日志扫描 --
   环境噪声(白名单): 1 条（不计为工程错误）
     - ERROR: Failed to read the root certificate store.
       原因: 沙箱禁止读取 Windows 系统证书库；引擎启动时探测 TLS 证书导致，非工程错误  [check.log:3]
   工程错误: 0 条

RESULT: PASS (0 project errors)
```

结论：**PASS**——exit=0、`RESULT: PASS (0 project errors)`、白名单噪声恰好 1 条，与期望完全一致。
`logs/check.log`、`logs/check.stdout.txt`、`logs/import.log` 均只有该条证书库噪声，无真实错误。

## 2. 10 个 headless 测试（PASS，178 OK / 0 FAIL）

**命令模板**（逐个执行，共 10 次；每次 exit=0）：

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 600 -NoImport
```

| # | 测试场景 | exit | OK 行 | FAIL 行 | 测试自打印结果 |
|---|---|---|---|---|---|
| 1 | `m1_movement_test` | 0 | 4 | 0 | `[m1_test] RESULT: PASS` |
| 2 | `m2_growth_test` | 0 | 36 | 0 | `[m2_test] RESULT: PASS` |
| 3 | `m2_plot_test` | 0 | 17 | 0 | `[m2_plot_test] RESULT: PASS` |
| 4 | `m3_combat_test` | 0 | 15 | 0 | `[m3_combat_test] RESULT: PASS` |
| 5 | `m3_economy_test` | 0 | 26 | 0 | `[m3_economy_test] RESULT: PASS` |
| 6 | `m3_loop_test` | 0 | 20 | 0 | `[m3_loop_test] RESULT: PASS` |
| 7 | `m4_ritual_test` | 0 | 19 | 0 | `[m4_ritual_test] RESULT: PASS` |
| 8 | `m4_boss_test` | 0 | 9 | 0 | `[m4_boss_test] RESULT: PASS` |
| 9 | `m4_result_test` | 0 | 12 | 0 | `[m4_result_test] RESULT: PASS` |
| 10 | `m5_run_flow_test` | 0 | 20 | 0 | `[m5_run_flow_test] RESULT: PASS` |
| **合计** | **10/10 PASS** | **全部 0** | **178** | **0** | — |

- 每个测试的 `dev.ps1` 最终扫描均为 `RESULT: PASS (0 project errors)`；环境噪声同样只有 1 条证书库 ERROR。
- 测试日志中均出现对应场景的断言行（非主场景），**证明 `-Scene` 参数生效**；每次运行均显示“跳过导入（-NoImport）”“600 帧”。
- 与 Lead 自测“178 条 OK”**完全一致**。
- 备注：`m1_movement` 的断言前缀是 `[m1_test]`（旧仓沿用的固定标签，非 `[m1_movement_test]`），不影响结果（Info M1-04）；
  `m3_loop` 有 2 条完全相同的 OK 文本各出现 2 次（`recycle gold matches cores`、`round income > 0`），
  因此 178 条 OK 行 = 176 条唯一文本（Info M1-05）。
- 证据留存：11 次运行的 `check.log` / `check.stdout.txt` / `godot_version.txt` 副本位于
  `%TEMP%\m1_audit\`（70 个文件，含主场景 check 与 10 个测试；不写入仓库）。

## 3. 移植保真度：57 个映射逐字节比对（PASS）

**方法**：

1. 用 `git cat-file blob 4790c96:<新路径>` 取提交内字节（不看工作区）；
2. 旧仓（`f3ac1f8`，工作区干净）取对应文件字节；
3. 对新文件内容做“新路径 → 旧路径”的**反向替换**（按路径长度降序，57 条映射全覆盖：脚本 21、场景 13、
   `Resources/Crops/*.tres` 2、测试 21，合计 57）；
4. 替换后字节与旧文件逐字节比较（长度 + SHA256 + 逐字节全等）。

**结果**：

| 口径 | 一致数 | 说明 |
|---|---|---|
| 仅按文件名/目录改名映射（BOOTSTRAP §3.1） | **56 / 57** | 唯一差异：`Scripts/autoload/Sfx.gd` |
| 追加 BOOTSTRAP §2 要求的音频目录迁移（`res://Assets/audio/` → `res://Assets/Audio/SFX/`） | **57 / 57** | 该迁移是 M1 明确要做的目录结构变化（D-007），非逻辑改动 |

唯一差异的完整 diff（`Sfx.gd`，3 行，均属预期）：

```text
L8:  NEW: const SHOT_PATH := "res://Assets/Audio/SFX/shot.wav"    OLD: const SHOT_PATH := "res://Assets/audio/shot.wav"
L9:  NEW: const HURT_PATH := "res://Assets/Audio/SFX/hurt.wav"    OLD: const HURT_PATH := "res://Assets/audio/hurt.wav"
L10: NEW: const RECYCLE_PATH := "res://Assets/Audio/SFX/recycle.wav" OLD: const RECYCLE_PATH := "res://Assets/audio/recycle.wav"
```

**核心三文件 SHA256（与旧仓完全相同，无需任何替换）**：

| 文件 | 新（4790c96） | 旧（f3ac1f8） | 相同 |
|---|---|---|---|
| `Scripts/systems/CropGrowth.gd` | `7BC653C7FD442F487E21DD23B59A22DF9AB4EE9A5A2DD242275BBCACE8953E5E` | 同左 | ✅ |
| `Scripts/systems/CropData.gd` | `8DBADED352E589D323671DE9E735FE7BC1AEC2D81AB0BFC25B4908FF2A774DCC` | 同左 | ✅ |
| `Scripts/autoload/RunState.gd` | `E0D8B5875739CBBDBF1FFE6E964EEE5105371505B22AA8E218787BD16F44E8ED` | 同左 | ✅ |

- 57 个映射中 **30 个文件连反向替换都不需要（原始字节即相同）**；其余 27 个仅因 `res://` 路径引用改名而不同，
  替换后逐字节一致。
- 57 个映射的逐项结果已落盘：`%TEMP%\m1_audit\port_compare.csv`、差异明细 `port_compare_diff.txt`。
- 结论：**PASS**——移植保真度符合预期；唯一偏差是规范要求的音频目录迁移，无逻辑/数值/场景结构漂移。

## 4. 玩法数值不漂移（PASS）

抽查新工程实际代码/资源中的关键数值，并逐一与旧仓对应文件核对（旧仓这些文件在新文件中为“原始字节相同”
或“路径映射后逐字节相同”，故数值必然一致；下表同时给出实际取值与位置）：

| 数值 | 实际值 | 位置 | 与旧仓 |
|---|---|---|---|
| 初始金币 | 150 | `Scripts/autoload/RunState.gd:25/105` | ✅（旧 `run_state.gd:25`） |
| 商店：霸主种子/霰弹枪/肥料/医疗包/快豆种/肉瓜种 | 250 / 150 / 15 / 30 / 20 / 45 | `RunState.gd:45–50` | ✅（旧 `run_state.gd:45–50`） |
| 评级阈值 S / A / B | 360 / 480 / 720 秒 | `RunState.gd:169/171/173` | ✅（旧 `run_state.gd:169/171/173`） |
| 快豆：价格/生长/需水/施肥上限/早收/怪HP/回收 | 20 / 30.0 / 1 / 2 / 45 / 30 / 100 | `Resources/Crops/bean.tres` | ✅（旧 `bean.tres` 原始字节相同） |
| 肉瓜：价格/生长/需水/施肥上限/早收/怪HP/回收 | 45 / 30.0 / 2 / 2 / 110 / 80 / 220 | `Resources/Crops/melon.tres` | ✅（旧 `melon.tres` 原始字节相同） |
| 虫害概率/最少/最多（快豆、肉瓜） | 0.4/0/1、1.0/1/2 | 两个 `.tres` | ✅ |
| 浇水冷却 | 5.0 s | `Scripts/systems/CropGrowth.gd:15` | ✅（旧 `crop_growth.gd:15`） |
| BOSS HP / 二阶段阈值 / 暴露窗口 | 3000 / 0.5 / 3.0 s（一阶段）、1.8 s（二阶段） | `Scripts/world/Boss.gd:13/14/18/19` | ✅（旧 `boss.gd:13/14`，路径映射后字节相同） |
| 怪物（豆怪/瓜怪）：伤害/速度/攻击距离/冷却/击退 | 8,3.5,1.5,1.0,0 / 15,2.5,1.5,1.5,6.0 | `Scripts/world/Monster.gd:8–22` | ✅（路径映射后字节相同） |
| 玩家：走速/冲刺倍率/跳高/coyote/缓冲/重力/下落/FOV | 4.5 m/s、×1.6(≈7.2)、1.2 m、0.1 s、0.1 s、2.2、1.15、70(+6) | `Scripts/player/PlayerController.gd:11–39` | ✅（路径映射后字节相同） |
| 鼠标灵敏度 | 0.0025 | `PlayerController.gd:27` | ✅ |

结论：**PASS**——数值基线零漂移。

## 5. 引用完整性（PASS）

大小写敏感扫描全工程（排除 `.git/`、`.godot/`、`logs/`、`Tests/_tmp/`、`build/`、`dist/`、`.engine_data/`、
`tools/engine/`），模式：`level_01.tscn`、`player_fp.tscn`、`Scripts/world/crop_data.gd`、
`Scripts/world/crop_growth.gd`、`Scenes/Props/plot.tscn`、`Scenes/UI/hud.tscn`、`Assets/audio/`。

| 范围 | 命中 | 判定 |
|---|---|---|
| 源码/场景/资源/测试/工程文件（`Scripts/ Scenes/ Resources/ Tests/ project.godot` 等） | **0** | ✅ 无旧小写路径残留 |
| `docs/VS_PLAN.md` | 4（第 93/94/103/104 行） | ✅ 属“旧→新映射表”文档行，非运行引用 |

- `project.godot`（HEAD `4790c96`）：
  `run/main_scene="res://Scenes/World/Level01.tscn"`；autoload `DevTools / RunState / Sfx` 三条指向
  `res://Scripts/autoload/{DevTools,RunState,Sfx}.gd` —— 用 `git cat-file -e HEAD:<path>` 验证 **4/4 真实存在**，
  工作区文件亦均存在。
- 动态侧印证：10 个测试全部成功实例化新路径场景/脚本（若引用错误会在 headless 加载期报 Parse/Load 错误并使
  `dev.ps1 check` FAIL），实际 0 错误。
- 结论：**PASS**。

## 6. 编码（PASS，按 4790c96 提交内字节）

对 **HEAD `4790c96` 全部 121 个跟踪文件**用 `git cat-file blob` 取字节逐项检查（不读工作区）：

| 类别 | 数量 | 结果 |
|---|---|---|
| 跟踪文件总数 | 121 | — |
| 二进制文件 | 4（`docs/images/*.png` ×3 + `icon.ico`） | 跳过编码判定（PNG/ICO 头有效） |
| 文本文件 | 117 | 全部 UTF-8 合法 |
| `.ps1` 且带 UTF-8 BOM | **2 / 2** | `tools/dev.ps1`、`tools/build_exe.ps1` ✅ |
| 其他文本且无 BOM | **115 / 115** | 含 `.gd 33`、`.tscn 23`、`.tres 2`、`.uid 33`、`.gitkeep 16`、`.godot 1`、`.cfg 1`、`.import 1`、`.py 1`、`.svg 1`、`.editorconfig`、`.gitignore`、`.gitattributes` ✅ |
| 含 CR（CRLF）的文本 | **0** | 全部 LF ✅ |
| 编码违规 | **0** | ✅ |

- 任务要求“M1 新增/修改的 tracked 文件无 BOM”成立；`.ps1` 仍是 UTF-8 BOM 未被 M1 破坏。
- 附加检查（不属提交内，但即将提交的文档）：untracked 的 `README.md`、`docs/*.md`、`Assets/Licenses/CREDITS.md`
  以及本审计文件均无 BOM、0 CR，符合编码规范。
- 结论：**PASS**。

## 7. git / 红线（PASS）

| 检查点 | 结果 | 证据 |
|---|---|---|
| M1 提交文件数 | **95** | `git show --stat --oneline HEAD` → `95 files changed, 5023 insertions(+), 34 deletions(-)`；`git show --name-only HEAD` 计数 95 |
| 工作区已跟踪文件无未提交修改 | ✅ | `git status --porcelain` 中无 ` M`/`A`/`D` 项；`git diff --stat`、`git diff --cached --stat` 均空（引擎运行后复核仍为空） |
| untracked 情况 | ✅ 符合说明 | `README.md`、`docs/{DECISIONS,TECH_SPEC,VS_PLAN}.md`、`Assets/Licenses/CREDITS.md`、`docs/audits/`（审计产物）；前 5 项是另一 teammate 回填的 M1 文档，属允许范围。**审计结束后 00:01 该 5 项已作为 docs commit `38cf127` 提交（HEAD 前进，M0/M1 提交未变；docs/audits/ 仍 untracked，由 Lead 决定是否入库）** |
| `Assets/**` 二进制被排除（D-003） | ✅ | `HEAD` 的 `Assets/` 下仅 **15 个 `.gitkeep`**；`git check-ignore -v Assets/Audio/SFX/shot.wav` → `.gitignore:19:Assets/**`；`Assets/Licenses/CREDITS.md` 命中 `:22:!Assets/Licenses/**`（未忽略，待回填） |
| `.gitattributes` 与 D-003 一致 | ✅ | HEAD 版本 **无 `filter=lfs` 残留**（M0 的 LFS 条款已被 M1 替换为 `binary` 标记 + `Assets/**` 忽略）→ M0-03 已修复 |
| 旧仓未被修改 | ✅ | HEAD 仍 `f3ac1f80c8f5ea96bd967fe6d504febd0dcd70f6`；tag `v0.5.0` 存在；`status --short` 仅 `?? docs/VSLICE_BOOTSTRAP.md`；`rev-list --count f3ac1f8..HEAD` = **0**（无新 commit） |
| 仓库独立性 | ✅ | 新仓 `git remote -v` 为空、无 submodule；旧仓绝对路径/网络调用在 M1 源码与 tools 中 `git grep` 命中 **0** |
| M0 提交仍完整 | ✅ | `ba2b198` 仍可解析（未 amend/rebase），审计期间 HEAD 正常前进到 `4790c96` |

## 8. 截图证据（PASS）

对 HEAD `4790c96` 的三个截图 blob 校验（不依赖工作区）：

| 文件 | 字节数 | PNG magic | IHDR | 判定 |
|---|---|---|---|---|
| `docs/images/m1_overview.png` | 153,995 | `89 50 4E 47 0D 0A 1A 0A` | **1280×720** | ✅ |
| `docs/images/m1_spawn_view.png` | 243,851 | 同上 | **1280×720** | ✅ |
| `docs/images/m1_interact_plot.png` | 117,616 | 同上 | **1280×720** | ✅ |

- 目视检查 `m1_overview.png`：真实游戏画面（灰盒场地 + HUD「用时 00:00 / HP 100/100 / 金币 150 /
  回收站: 交付回收核心 / 工具：喷壶 [1-4] 种子：快豆 x0 [Q] 核心 0 肥料 0」+ 交互提示），**非空白、非占位图**。
- 结论：**PASS**。

## 9. 回归 warning 抽查（PASS）

| 运行 | `WARNING:`/`USER WARNING:` 行 | 其他 |
|---|---|---|
| `m1_movement_test` | **0** | 仅 1 条证书库白名单 ERROR；`RESULT: PASS` |
| `m5_run_flow_test` | **0** | 仅 1 条证书库白名单 ERROR；`RESULT: PASS` |
| 全部 11 次运行（22 个 check.log/stdout 文件） | **0**（注：有 4 处 “warning” 只是断言文本 `mutation warning ...`，不是日志 WARNING 行） | 崩溃关键词（crash/fatal/stacktrace/segfault/access violation）**0** |

结论：**PASS**，无 warning 噪声。

---

## 问题清单（按严重度排序）

### Blocker（0）

无。

### Major（0）

无。

### Minor（2）

| ID | 问题 | 证据/位置 | 影响 | 建议修复 |
|---|---|---|---|---|
| **M1-01** | `docs/images/*.png` 被 git 跟踪，但 Godot 会把工程根下所有图片导入，任意一次 `dev.ps1 check/import` 都会生成 3 个 **untracked** 的 `docs/images/*.png.import`；HEAD 的 `.gitignore` 没有 `docs/` 规则 | 实测：主场景 `check` 前 `git status` 无 `.import`；运行后出现 `?? docs/images/m1_{overview,spawn_view,interact_plot}.png.import`（本审计已删除这 3 个自动产物，删除后工作区恢复原状）。HEAD `.gitignore` 全文无 `docs` 规则 | 每次跑 check 后工作区多 3 个未跟踪文件；若误 `git add .` 会把引擎侧车文件提交；若忘记提交则 clone 后行为不一致（仅 docs 层面，不影响构建） | 在 `.gitignore` 加一行 `docs/images/*.import`（推荐，截图只作证据不需引擎导入）；或把 `docs/images/` 移出工程根；或明确提交 `.import` 并加 ignore 例外 |
| **M1-02** | `Scripts/autoload/Sfx.gd` 注释称占位 wav 由 `tools/gen_placeholder_audio.py` 生成，但该脚本**未移植**到新仓；且 3 个 wav 按 D-003 不进 git | 旧仓 `tools/` 有 `gen_placeholder_audio.py`；新仓 HEAD `tools/` 只有 `dev.ps1`、`build_exe.ps1`、`gen_app_icon.gd(+uid)`、`make_ico.py`。当前机器 `Assets/Audio/SFX/*.wav` 存在（shot 4,012 B / hurt 7,982 B / recycle 13,274 B，RIFF 头有效），但干净 clone 不会有 | 干净 clone 中 `Sfx` 的运行时 `load()` 返回 null → `_play()` 有 `stream == null` 保护，**静音且不报错**（安全），但音频不可复现；M6 打包前需确保本机有 wav | 移植 `tools/gen_placeholder_audio.py`（或输出 wav 的说明脚本）并在 TECH_SPEC/README 写清“wav 本地生成、不入 git”；或把 3 个 wav 作为例外提交（与 D-003 决策冲突，需 Lead 定） |

### Info（4）

| ID | 观察 | 说明 |
|---|---|---|
| M1-03（已闭合） | 审计早期（23:52）读取 `docs/TECH_SPEC.md` §4 时末尾有“待 Lead 统一提交”的过期表述；该文档 23:54 被回填修订，改为“已随 M1 commit `4790c96` 提交”，最终版本与仓库事实一致 | 审计期间已修复，无需动作；记录以便追溯 |
| M1-04 | `m1_movement_test` 断言前缀为 `[m1_test]`（旧仓沿用），其余测试为 `[mN_xxx_test]` | 不影响断言/结果；若后续统一日志解析规则可顺手改名 |
| M1-05 | `m3_loop_test` 有 2 条 OK 文本各出现 2 次（`recycle gold matches cores: 244`、`round income > 0: true`） | 178 条 OK 行 = 176 条唯一文本；Lead 的 178 计数正确，本审计已按行计数复现 |
| M1-06 | `dev.ps1` 控制台输出经 `cmd /c > file` 重定向后是 UTF-8 文件；若用 PowerShell 默认码页（中文系统 GBK）读取会看到乱码 | 本审计首次用默认编码读取出现乱码，改用 `-Encoding UTF8` 后正常；`dev.ps1` 内部扫日志本身用 UTF-8，功能无影响 |

---

## 后续建议（M2 前可做）

1. **M1-01**：给 `.gitignore` 加 `docs/images/*.import`，随后再跑一次 `dev.ps1 check` 确认 `git status` 只剩预期 untracked。
2. **M1-02**：决定占位 wav 的可复现方案（移植生成脚本 vs 文档说明 vs 例外提交），并在 README/TECH_SPEC 固化。
3. **文档回填**：teammate 完成 `README.md`/`docs/*.md`/`CREDITS.md` 后统一提交；TECH_SPEC §4 过期句已于 23:54 回填时修正（M1-03 已闭合）；提交前做一次字节编码复查（当前 untracked 文档均无 BOM、0 CR，合格）。
4. 下一轮建议动态补测（本轮清单未要求）：`tools/build_exe.ps1 -NoSmokeTest` 导出 release（验证 4.8.stable 模板 + `._sc_` 自包含目录可用）；
   `build_exe.ps1` 完整冒烟（窗口渲染 + DevTools 截图）；`dev.ps1 run` 人工试玩一局；引擎版本不匹配负向测试（`-Godot` 指向非 4.8 exe 应 FAIL/throw）。
5. 证据留档：本次 11 次运行的关键日志副本在 `%TEMP%\m1_audit\`（70 个文件，会随系统临时目录清理）；
   若需长期留档，建议后续轮次把每次验收的 `RESULT:` 摘要/截图复制到 `docs/`（logs 本身 gitignore）。

---

## 附录 A：本轮执行命令与证据位置

```powershell
# 1) 主场景
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check

# 2) 10 个测试（逐个）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 600 -NoImport
#   name ∈ m1_movement / m2_growth / m2_plot / m3_combat / m3_economy /
#          m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow

# 3) 移植保真：提交内字节 vs 旧仓
git -C D:\GameDev\sow-melons-reap-beans cat-file blob 4790c96:<newPath> > %TEMP%\m1_audit\blob.bin
#   反向替换 newPath -> oldPath 后与 D:\GameDev\sow-melons\<oldPath> 逐字节比较
#   结果：%TEMP%\m1_audit\port_compare.csv / port_compare_diff.txt

# 4) 引用完整性（大小写敏感；排除 .godot/logs/.git/Tests/_tmp/build/dist/.engine_data/tools/engine）
Get-ChildItem -Recurse ... | Select-String -CaseSensitive -Pattern 'level_01\.tscn|player_fp\.tscn|...'

# 5) 编码：HEAD 全部跟踪文件
git -C ... ls-tree -r --name-only 4790c96
git -C ... cat-file blob 4790c96:<path> > blob.bin   # 判 BOM/UTF-8/CR

# 6) git / 旧仓
git -C ... show --stat --oneline HEAD
git -C ... status --porcelain=v1; git -C ... diff --stat; git -C ... diff --cached --stat
git -C D:\GameDev\sow-melons status --short; git -C ... rev-parse HEAD; git -C ... tag

# 7) 截图
git -C ... cat-file blob 4790c96:docs/images/m1_overview.png > shot.png   # 校验 PNG magic + IHDR 1280x720
```

## 附录 B：证据文件（`%TEMP%\m1_audit\`，70 个，非仓库）

- `run_summary.txt`：11 次运行的 exit code 与时间（全部 0；总耗时约 47 s）。
- `<label>_console.txt`：dev.ps1 控制台输出（UTF-8）×11。
- `<label>_check.log` / `<label>_check.stdout.txt` / `<label>_godot_version.txt`：每次运行的引擎日志原件 ×11。
- `port_compare.csv`：57 映射逐文件比对结果；`port_compare_diff.txt`：差异明细（仅 Sfx.gd 3 行）。
- 运行标签：`main_check` + `m1_movement`、`m2_growth`、`m2_plot`、`m3_combat`、`m3_economy`、`m3_loop`、
  `m4_ritual`、`m4_boss`、`m4_result`、`m5_run_flow`。

## 附录 C：M0 静态审计摘要（详见 `docs/audits/M0_AUDIT.md`）

- **M0 结论：PASS-with-issues**（0 Blocker / 0 Major / 4 Minor / 4 Info）。8 项静态清单全部通过：
  git/编码/固定引擎/dev+build 适配/project.godot/.gitignore+.gitattributes/旧仓未动/红线。
- 关键事实：M0 commit `ba2b198` 30 文件；2/2 `.ps1` UTF-8 BOM、文本全无 BOM；`--version` = `4.8.stable.steam.6b1d9928d`
  且 exe/模板 SHA256 与 Steam 源一致；`tools/engine/` 未跟踪；project.godot 输入映射 15/15 与旧仓一致；
  旧仓 HEAD 仍 `f3ac1f8` + tag `v0.5.0`。
- 与 M1 的关系：M0 的 LFS 条款在 M1 commit 中已按 D-003 改为“二进制资产不进 git”（本次复核 HEAD `.gitattributes`
  无 `filter=lfs` 残留、`Assets/**` 已被忽略）→ **M0 唯一涉及运行环境的 LFS 历史问题已在 M1 修复**；
  M0 其余 Minor 为文档/工具策略建议，不阻塞。

## 附录 D：审计结束后复核（docs commit `38cf127`）

审计结论形成后（00:01），另一 teammate 提交 `38cf127 docs(m1): 建立 README + 文档四件套，回填 M0/M1 验收证据`。
独立复核（`git show --stat 38cf127` / `git diff --name-status 4790c96..38cf127`）：

| 复核项 | 结果 |
|---|---|
| 提交范围 | 仅 **5 个新增文档文件**（`README.md`、`docs/{DECISIONS,TECH_SPEC,VS_PLAN}.md`、`Assets/Licenses/CREDITS.md`），**未改任何源码/场景/资源/测试/工具**；M0 `ba2b198`、M1 `4790c96` 均原样存在 |
| 文档编码（按 38cf127 字节） | 4 个 `.md` 全部 UTF-8 **无 BOM**、CR=0 ✅；CREDITS.md 同（正式检查口径下 `.md` 无 BOM 合规） |
| `TECH_SPEC` §4 过期句 | 已改为“上述 `.gitignore` / `.gitattributes` 修订已随 M1 commit `4790c96` 提交” ✅（M1-03 闭合） |
| M1-01（docs/images 侧车文件） | HEAD `.gitignore` 仍无 `docs/` 规则；`docs/images/*.png` 仍被跟踪 → 重新跑 `check/import` 仍会生成 3 个 untracked `.png.import`，**问题仍开放**，建议按 M1-01 修 |
| 审计产物 | `docs/audits/M0_AUDIT.md`、`docs/audits/M1_AUDIT.md` 仍为 untracked（本审计只写这两个文件，不 commit；是否入库由 Lead 决定） |
| 工作区 | 已跟踪文件 0 修改；仅 `?? docs/audits/` |
