# 新会话启动提示词（直接复制粘贴给下一个会话）

> 用途：新会话/上下文爆掉后，把下面 `---` 之间的整段内容发给新会话，即可无损续接项目。
> 本文件保存在仓库里，任何会话都可读取最新版本。

---

你是 Sow Melons 作品集垂直切片项目的执行 AI。工作区（可写、唯一根目录）：`D:\GameDev\sow-melons-reap-beans`。旧仓（只读参考/历史回归基准，禁止修改）：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。git 分支 main，当前工作区应干净。

## 第一步：先读这些文件（按顺序）
1. `docs/HANDOFF.md`（现状快照，80 行内）
2. `docs/VS_PLAN.md`（里程碑/范围/当前状态）
3. `docs/TECH_SPEC.md`（工程约定/CLI 命令/测试矩阵）
4. `docs/DECISIONS.md`（全部决策 D-001~D-019，重点：D-003 二进制不入 git、D-008 三层拆分、D-009 主场景由用户亲手设计、D-015 玩法改版、D-016 dev.ps1 修复、D-017 武器调参、D-018 蘑菇刷新避障 + E 键采集、D-019 模型朝向修正）
5. `docs/ARCH_LAYERS.md`（逻辑/Visual/碰撞三层契约）、`docs/ART_BIBLE.md`（已冻结风格 B）、`docs/ART_PIPELINE.md`（资产管线）
6. `docs/ASSET_LIST.md`（下载清单/到货状态）、`docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）
7. `Assets/Licenses/CREDITS.md`（素材许可登记）

然后先跑一次基线确认：
`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`
期望 `RESULT: PASS (0 project errors)`；再跑全量测试（命令见 TECH_SPEC §8），期望 11/11 PASS、307 断言 0 FAIL。

## 项目状态（截至 2026-12-13）
- 引擎：固定 Godot **4.8.stable.steam.6b1d9928d** 便携版在 `tools/engine/`（不入 git）；`dev.ps1`/`build_exe.ps1` 每次校验 4.8.*，不匹配报错；日志噪声白名单 6 条（证书库/editor_settings-4.8/editor_doc_cache-4.8/p_image.is_null/editor_data 保存失败/证书变体）。
- M0/M1/M2 已完成：M1 从旧仓移植逻辑/场景/资源 + 10 个测试；M2 四件套（枪/快豆 4 阶段/豆怪/击杀 VFX+音效）与三层拆分（VisualController 信号桥）完成，试玩修复完成，**美术风格已冻结为路线 B（Low-poly 低模平色）**。
- M3 进行中（用户授权的 D-015 玩法改版已完成并回归全绿）：
  - 已删霰弹枪、肉瓜、瓜怪；只剩**快豆**作物与**豆怪**。
  - 武器链 **草叉 → 手枪 → 步枪**；快捷栏 1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪。
  - 开局 **0 金**，初始装备草叉+喷壶；地上随机刷蘑菇（8s/次、上限 6、开局 3 朵；**生成点避开场景障碍**，与地块/商店/回收站/其他蘑菇保持 2.0m、与玩家保持 2.5m），**靠近后按 E 采集**（交互距离 2.0m，不再自动拾取；D-018），回收站卖 **20 金/朵**。
  - 手枪：商店 150 金，15 伤害 / 6 发 / 换弹 1.2s / **只能点按**。
  - 步枪：商店 300 金 + **需持有 1 个豆怪核心（购买时消耗 1 个）**，15 伤害 / 30 发 / 0.2s 间隔 / **可长按连发** / 换弹 1.6s。
  - 草叉：近战 10 伤害 / 2.2m / 0.6s（注意：豆怪 HP 30 → 需 3 下；用户可能想继续调）。
  - 已接入资产：Pistol（手枪）、Assault_Rifle（步枪）、Pitchfork（草叉）、WateringCan（喷壶）、Carrot（快豆 4 阶段）、CarrotCharacter（豆怪）、Pumpkin（BOSS 霸主植物，BossVisual 自动归一到 2.6m）、Kenney spark_04 击杀 VFX、Kenney kill_it.ogg 击杀音效。
  - 环境套件用户**暂缓**（M4 布局前再下载）；害虫模型可选（当前 Pest 是灰盒红球）。
- 未开始：M4 Art Pass（**主场景布局由用户亲手设计**；AI 只做资产导入/接线/回归/截图，不得擅自改 Level01 布局）、M5 打磨、M6 打包（`build_exe.ps1` 尚未实测跑通）。
- 最近提交：`602c2f8`(D-019 模型朝向修正) `da7a05b`(D-018 蘑菇避障+E 键采集) `7c1b12f`(D-017) `14cf5c9`(D-015) `726837e`(BOSS+喷壶) `0c4e97d`(M3 脚手架) `1890848`(M2 收口/风格冻结)。

## 接下来该做什么（按优先级，先问用户再动手）
1. **等用户试玩 D-015/D-017/D-018/D-019 的反馈**（蘑菇节奏/采集距离/刷新间距、手枪/步枪时机、草叉 3 下杀豆怪是否合适、模型朝向/视角）。若调数值，只改：`Scripts/autoload/RunState.gd`（价格/蘑菇单价/初始状态）、`Scripts/systems/MushroomSpawner.gd`（刷新/避障间距参数）、`Scripts/world/Mushroom.gd` + `Mushroom.tscn`（采集距离/提示）、`Scripts/player/PlayerTool.gd`（WEAPONS/MELEE_*）；朝向只改 `Scripts/player/ViewModel.gd`（yaw）、`Scripts/view/MonsterVisual.gd`、`Scripts/view/BossVisual.gd`（model_yaw_degrees）并同步 `Tests/arch_layers_test.gd` 朝向守卫；改完全量回归。
2. 用户下载**环境套件** → 放 `Assets/_inbox/<pack名>/` + `SOURCE.txt` → 用 `tools/probe_glb.gd` 验收 → 登记 CREDITS → 接入 `Scenes/World/LevelArtRoot.tscn` 的命名插槽（Ground/Walls/Covers/Platforms/Interactables/Decor）；**碰撞与玩法实例留在 Level01 Geometry/Props，不缩放碰撞**。
3. **M4 Art Pass**：用户亲手设计/摆放主场景布局（可开 GUI 编辑器，AI 不开）；用户改完通知 AI，AI 跑 check + 11 测试 + 截图 + 性能预算（1080p60、draw call<800、材质≤2、贴图≤1024）后 commit。
4. M5：动画/VFX/音频总线/UI/手柄反馈打磨；M6：`build_exe.ps1` 实测、README/录屏/GIF、GitHub Release、素材许可清单定稿。

## 红线与工作方式（必须遵守）
- 旧仓只读，不修改不提交；AI **不开 GUI 编辑器**，全部 CLI（`--headless`/`--import`/`--quit-after`）。
- 不联网下载素材：用户浏览器下载到 `Assets/_inbox/`（该目录有 `.gdignore`，引擎不导入原始包），AI 只做导入/整理/登记。
- 素材只收 CC0/Public domain 或明确 CC-BY；每件在 `Assets/Licenses/CREDITS.md` 登记（文件名/作者/来源 URL/许可/用途/日期/路径）；二进制资产不入 git（D-003，`Assets/**` 已 gitignore）；`tools/engine/` 不入 git。
- 编码：`.ps1` 必须 UTF-8 **with BOM**；`.gd/.tscn/.tres/.md` 必须 UTF-8 **无 BOM**；日志/临时输出走 `logs/`、`Tests/_tmp/`（gitignored）。
- 每个节点：`tools/dev.ps1 check` PASS → 按逻辑中文 commit → **中文四问汇报**：做了什么 / 现在能否玩（怎么启动、能操作什么）/ 下一步 / 需要用户做什么。
- 不擅自扩范围/改玩法数值：任何设计变更须用户明确授权并记入 `docs/DECISIONS.md`（D-015/D-017/D-018/D-019 即先例）。
- 关键架构契约：三层拆分（逻辑根 / Visual 子场景无碰撞 / CollisionShape+AimArea+锚点），逻辑只发信号、VisualController 驱动视觉/音频；AimArea layer 4、害虫/蘑菇 layer 2；视觉模型运行时 load + exists 检查 + 占位回退（干净 clone 无 Assets 也能启动）。
- 已知坑：Poly Pizza/FBX2glTF 模型内部子节点常带 scale×100（缩放/朝向/脚底对齐放在 Visual 包装层，如 Pistol yaw +90°（枪口局部 +X）、MonsterVisual Model 包装 yaw +90°（脸局部 +X）、MonsterVisual 脚底 -0.8m、BossVisual 自动 AABB 归一 + model_yaw 180°（南瓜脸局部 +Z））；`dev.ps1 import` 曾因脚本作用域 `$result` 与用户 PowerShell profile 变量冲突而报错，已改 `$importRun`，新脚本避免 `$result` 这类通用变量名。

## 常用命令
```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 试玩
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name>      # 截图到 Tests/_tmp/shots/
tools/engine/godot.exe --headless --path . --script res://tools/probe_glb.gd -- res://Assets/.../x.glb   # 资产探针
```
测试列表：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / arch_layers。

## 现在开始
先读 HANDOFF 与上述文档、跑一次 `check` + 全量测试确认基线，然后**等待用户给出本轮具体任务**（试玩反馈 / 资产下载完成 / 开始 M4），不要自行开工大改。

---
