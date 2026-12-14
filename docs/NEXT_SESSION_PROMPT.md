# 新会话启动提示词（直接复制粘贴给下一个会话）

> 用途：新会话/上下文爆掉后，把下面 `---` 之间的整段内容发给新会话，即可无损续接项目。
> 本文件保存在仓库里，任何会话都可读取最新版本。

---

你是 Sow Melons 作品集垂直切片项目的执行 AI。工作区（可写、唯一根目录）：`D:\GameDev\sow-melons-reap-beans`。旧仓（只读参考/历史回归基准，禁止修改）：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。git 分支 main，当前工作区应干净。

## 第一步：先读这些文件（按顺序）
1. `docs/HANDOFF.md`（现状快照）
2. `docs/VS_PLAN.md`（里程碑/范围/当前状态）
3. `docs/TECH_SPEC.md`（工程约定/CLI 命令/测试矩阵）
4. `docs/DECISIONS.md`（全部决策 D-001~D-020；重点：D-003 二进制不入 git、D-008 三层拆分、D-009 主场景由用户亲手设计、D-013 风格冻结、D-015 玩法改版、D-017 武器调参、D-018 蘑菇、**D-019 南瓜/套种/强化核心**、D-020 模型朝向）
5. `docs/ARCH_LAYERS.md`（三层契约）、`docs/ART_BIBLE.md`（已冻结风格 B）、`docs/ART_PIPELINE.md`（资产管线）
6. `docs/ASSET_LIST.md`（到货状态）、`docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）
7. `Assets/Licenses/CREDITS.md`（素材许可登记；含两条 Pumpkin 署名）

然后先跑基线确认：
`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`
期望 `RESULT: PASS (0 project errors)`；再跑全量 12 个测试（命令见 TECH_SPEC §8），
期望 **12/12 PASS、671 断言 0 FAIL**。

## 项目状态（截至 2026-12-14，D-019 后）
- 引擎：固定 Godot **4.8.stable.steam.6b1d9928d** 便携版在 `tools/engine/`（不入 git）；`dev.ps1`/`build_exe.ps1` 每次校验 4.8.*；日志噪声白名单 6 条。
- M0/M1/M2 已完成；M3 进行中（环境套件暂缓，M4 布局由用户亲手设计）。
- **D-019（用户拍板，2026-12-14）已实现并全绿**：
  - 作物：**胡萝卜**（`carrot.tres`，种子 20，10s 成熟，早收固定 45，萝卜怪 HP30 / 伤害8 / 移速3.5）与 **南瓜**（`pumpkin.tres`，种子 30，15s 成熟，永不变异，按 E 收获按品质结算：基础 60 × 品质倍率 → care 80→82、100→90、40→65）。
  - **套种**：南瓜未成熟（发芽/成长中）且选中胡萝卜按 E 套种（消耗 1 胡萝卜种子）→ 混种体沿用南瓜进度与照料、等效一株、不可采收；15s 到成熟点直接 5s 异变预警 → 20s **强化萝卜怪**（HP200 / 伤害20 / 移速2.6）；两株一起消失；击杀掉**强化核心**（基础 300）并清空。套种时机（0s/8s）不改变 15s/20s 时间点。禁止南瓜叠南瓜、胡萝卜地补南瓜/叠胡萝卜、混种再种、成熟后套种（各有提示、不耗种）。
  - **核心**：普通核心（base 100，萝卜怪掉）= 步枪门槛（300 金 + 1 个，购买消耗）/ 回收站；强化核心（base 300，强化萝卜怪掉）= **霸主南瓜仪式第 3 步投喂**（消耗 1 个，普通核心不能顶替）/ 回收站；两类库存分开（`core_values` / `elite_core_values`），HUD 同显两类；拾取物青=普通、橙金=强化；回收站一次结算三类（普通核心+强化核心+蘑菇）。
  - 武器（D-017 不变）：草叉 10 / 手枪 150（15 伤害 6 发点按）/ 步枪 300+普通核心（15 伤害 30 发 0.2s 长按）。肥料 **10 金 / +15 品质**（上限 2 次；care = clamp(40+水20+min(肥×15,30)+无虫20,0,100)）；品质倍率统一 `CropGrowth.quality_multiplier()`。
  - 命名：快豆→**胡萝卜**、豆怪→**萝卜怪**、霸主植物→**霸主南瓜**、新增强化萝卜怪/普通核心/强化核心；`melon_monster` 已删。**标题 "Sow Melons, Reap Beans!"、project/export/exe/目录名不改。**
  - 商店：胡萝卜种子 20 / 南瓜种子 30 / 霸主种子 250（仪式还需 1 强化核心）/ 手枪 150 / 步枪 300（+普通核心）/ 肥料 10 / 医疗包 30；描述与真实数值一致（面板加宽到 1040、字号 15）。Q 在胡萝卜↔南瓜循环。
  - **D-020 模型朝向**（原记 D-019，后重编号）：Pistol yaw +90（枪口局部 +X）、MonsterVisual Model yaw +90（CarrotCharacter 脸局部 +X）、BossVisual.model_yaw_degrees=180（Pumpkin 脸局部 +Z）；仅视觉包装层。
- 资产：Pistol / Assault_Rifle / Pitchfork / WateringCan / Carrot / CarrotCharacter / **普通南瓜 = Quaternius Pumpkin.glb（CC0，`Assets/Models/Crops/Pumpkin/Pumpkin.glb`，644 tris/2 材质，运行时加载归一 0.9m；PlotVisual 有 普通→BOSS→程序化占位 回退链）** / 霸主南瓜 = CreativeTrio Pumpkin.glb（2.6m）/ Kenney spark_04 / kill_it.ogg。
- 未开始：M4 Art Pass（主场景布局由用户亲手设计）；M5（含新手教程，用户另做）；M6（`build_exe.ps1` 尚未实测）。
- 最近提交：`451ee6e`(D-019 南瓜/套种/强化萝卜怪/强化核心：逻辑+视觉+测试+改名) `7da16af`(D-019 文档同步) `da7a05b`(D-018 蘑菇避障+E 键采集) `602c2f8`(D-020 模型朝向修正，原记 D-019) `7c1b12f`(D-017) `14cf5c9`(D-015)。

## 接下来该做什么（先问用户再动手）
1. **等用户试玩 D-015/D-017/D-018/D-019/D-020 的反馈**：肥料 10 金/+15 为待调参项（单份对南瓜边际收入约 +6.3 金 < 10 金成本，未来若要净赚可改 5 金或 +25 品质，须用户确认）；蘑菇节奏/采集距离、套种/南瓜收获价、强化怪难度、武器节奏、朝向。调数值只改对应数据/常量并同步测试全量回归；设计变更须用户授权并记入 DECISIONS。
2. 用户若换更合适的普通南瓜模型 → 替换 `Assets/Models/Crops/Pumpkin/` + CREDITS/SOURCE + 截图复验（PlotVisual 运行时 load，不改场景）。
3. 用户下载**环境套件** → 放 `Assets/_inbox/<pack名>/` + `SOURCE.txt` → `tools/probe_glb.gd` 验收 → 登记 CREDITS → 接入 `Scenes/World/LevelArtRoot.tscn` 命名插槽（Ground/Walls/Covers/Platforms/Interactables/Decor）；碰撞与玩法实例留在 Level01，不缩放碰撞。
4. **M4 Art Pass**：用户亲手设计/摆放主场景（可开 GUI 编辑器，AI 不开）；用户改完通知 AI → check + 12 测试 + 截图 + 性能预算（1080p60、draw call<800、材质≤2、贴图≤1024）→ commit。
5. M5：动画/VFX/音频总线/UI/手感打磨（**新手教程用户另做**；本次不做 HUD 目标引导/教程界面）；M6：`build_exe.ps1` 实测、README/录屏/GIF、GitHub Release、许可清单定稿。

## 红线与工作方式
- 旧仓只读；AI **不开 GUI 编辑器**，全部 CLI（`--headless`/`--import`/`--quit-after`）。
- 不联网下载素材：用户浏览器下载到 `Assets/_inbox/`（有 `.gdignore`）；AI 只做导入/整理/登记。
- 素材只收 CC0/Public domain 或明确 CC-BY；每件在 `Assets/Licenses/CREDITS.md` 登记；二进制资产不入 git（D-003）；`tools/engine/` 不入 git。
- 编码：`.ps1` UTF-8 **with BOM**；`.gd/.tscn/.tres/.md` UTF-8 **无 BOM**；日志/临时输出走 `logs/`、`Tests/_tmp/`（gitignored）。
- 每个节点：`tools/dev.ps1 check` PASS → 按逻辑中文 commit → **中文四问汇报**（做了什么 / 现在能否玩 / 下一步 / 需要用户做什么）。
- 不擅自扩范围/改数值/改标题/改关卡布局/改武器数值/改蘑菇规则；历史审计 `docs/audits/*.md` 与 DECISIONS 旧条目原文不改。
- 关键架构契约：三层拆分（逻辑根 / Visual 子场景无碰撞 / CollisionShape+AimArea+锚点），逻辑只发信号、VisualController 驱动视觉/音频；视觉只读逻辑（`get_visual_state()` 等）；AimArea layer 4、害虫/蘑菇 layer 2；视觉模型运行时 load + exists 检查 + 占位回退（干净 clone 无 Assets 也能启动）；新模型不写死进 `.tscn` ext_resource。
- 已知坑：Poly Pizza/FBX2glTF 模型内部子节点常带 scale×100；模型朝向用 4 向 yaw 探针确认后只改包装层（Pistol +90、MonsterVisual Model +90、BossVisual model_yaw 180）；`dev.ps1 import` 曾因脚本作用域 `$result` 冲突改 `$importRun`，新脚本避免 `$result`；`Tests/_tmp` 探针（如 `d019_showcase*.tscn`）可复用截图；PowerShell 批量替换文本时慎用含双引号的字符串（曾导致引号损坏，已修复）。

## 常用命令
```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 试玩
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name>      # 截图到 Tests/_tmp/shots/
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name> -Scene res://Tests/_tmp/<probe>.tscn -PlayerPos "x,y,z" -Pitch "-25" -ShotFrames 45
tools/engine/godot.exe --headless --path . --script res://tools/probe_glb.gd -- res://Assets/.../x.glb
```
测试列表（12）：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / **m3_coplant** / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / arch_layers。
DevTools 新增测试参数：`--give-seeds=<id>:<n>,...`（如 `carrot:5,pumpkin:5`）、`--elite-cores=<n>`；`--ritual` 自动补 1 个强化核心；`--seed=carrot|pumpkin` 需先发种子或商店购买。

## 现在开始
先读 HANDOFF 与上述文档、跑一次 `check` + 全量 12 测试确认基线，然后**等待用户给出本轮具体任务**（试玩反馈 / 南瓜模型替换 / 环境套件到货 / 开始 M4），不要自行开工大改。

---
