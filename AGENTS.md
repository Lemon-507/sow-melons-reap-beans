# AGENTS.md

本目录是《Sow Melons, Reap Beans!》的**紧凑复刻工程**（Godot 4.8 / GDScript / Windows x64 / 第一人称 3D 单关垂直切片），当前需求 = **完整复刻 D-037 + 新增存档系统 + Kenney Nature Kit 环境套件（不再白模）**。权威规格是 `SPEC.md`、`PRESENTATION.md`、`TEXTS.md`，验收标准是 `ACCEPTANCE.md`。

## 开始读什么

- 完整重建：读 `AGENTS.md` + `SPEC.md` + `PRESENTATION.md` + `TEXTS.md` + `ACCEPTANCE.md`。
- 修改已有功能：只读 `AGENTS.md` 和与任务相关的规格章节，再读对应脚本/场景；不要一次读完整个 `Assets`、`Tests`、`logs` 或 `tools/engine`。
- **禁止默认读取旧仓库** `D:\GameDev\sow-melons-reap-beans` 的 `docs/`、`logs/`、`Tests/`；旧仓库只读封存，除非用户明确要求对照。旧项目的 HANDOFF、DECISIONS、审计记录和 16 个巨型测试不应复制进本工程。
- 规格有歧义或需要改动玩法/数值/范围时，先问用户，不要自行猜测或顺手改设计。

## 不可改动 / 固定项

- 旧工程提供的 `Assets/**`（19 个玩法 GLB、8 张 PNG、4 个音频、CREDITS、.import、_inbox）不得替换、重命名、删除或改写模型/音频/贴图。**新增素材只允许来自已就位的 Nature Kit**（`Assets/Models/Environment/NatureKit/` 的 329 个 GLB，原样复制自 `_inbox/kenney_nature-kit`），不得改写其文件；需要视觉变化时只做运行时缩放、旋转、材质染色或程序化回退。原 `_inbox` 保持原样。
- `Assets/Licenses/CREDITS.md` 是许可依据；游戏内「制作名单」必须显示其全部 **21 条**署名原文（原 20 条 + `Nature Kit by Kenney (www.kenney.nl) — CC0 1.0 — https://kenney.nl/assets/nature-kit（环境套件）`）。源码许可为 **All rights reserved**（见根 `LICENSE`）。
- 引擎/导出：Godot `4.8.*`，Forward Plus，Windows x64，主场景 `res://Scenes/UI/MainMenu.tscn`；`project.godot` 已配置输入映射、autoload 顺序、D3D12 与 Jolt 物理。不要升级引擎或更换框架。
- 五个 autoload：`DevTools`、`RunState`、`Sfx`、`GameSettings`、`SaveManager`。`Scripts/autoload/DevTools.gd` 是复用的 QA 工具，不应删改；至少保留基础 `--shot` 截图与教学钩子所需接口；其余历史截图参数按 DevTools 现有接口尽力兼容，不作为游戏验收阻塞（`SPEC.md` §1）。`SaveManager.gd` 需按 `SPEC.md` §10 实现。
- `.ps1` 文件 UTF-8 **with BOM**；`.gd` / `.tscn` / `.tres` / `.md` / `.cfg` 为 UTF-8 **无 BOM**。文本换行 LF。
- 不要复制旧仓库的文档、日志、截图、旧测试或构建产物。构建/导入/测试产物（`build/`、`dist/`、`logs/`、`Tests/_tmp/`、`.engine_data/`、`.godot/`）不入库。

## 常用命令

```powershell
# 导入 + 主场景 headless 自检（退出码 0/1）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check

# 打开窗口实际试玩
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run

# 只跑某个 headless 测试场景
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/test_farming.tscn -Frames 600 -NoImport

# 全部验收测试（脚本已提供；需先按 ACCEPTANCE.md 建好 6 个测试场景）
powershell -ExecutionPolicy Bypass -File tools/test_all.ps1

# 基础截图（DevTools 已提供 --shot；需要窗口渲染）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name smoke -KeepMenu

# 导出（版本/发布说明缺省值见脚本；未获用户明确授权不要 push 或新建 Release）
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1
```

日志通常写到 `logs/`，不要整份贴进对话；只读失败摘要/关键错误行。临时探针放 `Tests/_tmp/`（已 gitignore）。

## 测试与验收

- 规格要求 **6 个**聚焦的 headless 测试场景（见 `ACCEPTANCE.md`）：`test_farming`、`test_economy_shop`、`test_inventory_delivery`、`test_combat_boss`、`test_ui_tutorial`、`test_saves`。每个测试打印 `[test_xxx] OK/FAIL ...` 和 `[test_xxx] RESULT: PASS|FAIL`，失败退出码 1，成功退出码 0。
- 每个测试脚本 ≤ 500 行，测试总计 ≤ 3000 行；不要写 10,000 条断言或复制旧测试。测试要覆盖关键数值、错误文案、边界行为，而不是逐像素复刻旧断言。
- `tools/test_all.ps1` 已提供：先 import，再逐个 `check -Scene ... -NoImport` 运行 6 个测试，任一缺失或失败退出非零，并给出 PASS/FAIL 汇总；不要绕过它自称验收通过。
- 完成任务前至少运行 `tools/test_all.ps1` 和 `tools/dev.ps1 check`，确认 0 FAIL、0 个 Script/Parse/Project Error（允许 dev.ps1 的已知环境噪声白名单）。
- UI/旧版玩法可对照本工程 `docs/reference/` 的旧截图（仅 UI/布局参考）；环境风格对照 `docs/reference/kenney_nature_kit_sample.png` / `kenney_nature_kit_preview.png`。旧仓库只在明确目的下只读、按需对照。

## 省 token 的工程纪律

- 文件很多时先 `grep`/列目录再读；读大文件用行范围。不要用整份日志、整份引擎目录或整个旧仓库做上下文。
- 把规则写在 `SPEC.md`/`ACCEPTANCE.md` 里，用 `git log` 记录历史；**不要新建 HANDOFF、DECISIONS、审计/交接文档**，不要每次改动重写整套测试。
- 每次只做用户要求的一件事；改动遵循“逻辑 / 视觉 / 碰撞”分层（见 `SPEC.md` §1），不要为了小改动重构全盘。
- GDScript 和文档以中文注释/中文文案为主；所有玩家可见文案按 `TEXTS.md` 精确使用。
- 完成后汇报：改了什么、怎么验证、还剩什么差异。未经用户明确授权不要 push、打 tag 或发布 Release。

## 边界与交付

- 游戏只依赖本工程内的 `Assets`、`Scenes`、`Scripts`、`Resources`；运行时模型缺失应有安全回退（`Carrot.glb` 与 `CarrotCharacter.glb` 两个视觉场景例外，但素材已就位）。
- 存档系统（`SPEC.md` §10）的要求：所有可持久化实体/状态必须有保存与恢复路径（包括 Boss 战中途、孢子、害虫、地块计时与品质）；恢复过程禁止触发自动存档；存档写入 `user://saves/`，不得写入 `settings.cfg`；测试必须用隔离的 user 目录/清理存档。
- 环境套件的硬约束（`SPEC.md` §1、`PRESENTATION.md` §2.1）：只换视觉，不改碰撞/坐标/顶面高度/交互与生成逻辑；Kit 装饰不得加碰撞；不要用 Kit 模型替换玩法视觉（作物/敌人/核心/武器/NPC/飞船）；不要用 Kit 蘑菇装饰污染可拾取蘑菇区域。
- 不加入未登记素材、音乐、字体、新关卡或其它新玩法；存档系统与环境套件已列入当前需求，不得当成“未来功能”删掉。
- 不移动或覆盖任何旧的 `v1.0.0-demo` / `v1.0.1-demo` Release、标签和旧仓库；本工程是新起点。
