# 新会话启动提示词（直接复制粘贴给下一个会话）

> 用途：新会话/上下文爆掉后，把下面 `---` 之间的整段内容发给新会话，即可无损续接项目。
> 本文件保存在仓库里，任何会话都可读取最新版本。

---

你是 Sow Melons 作品集垂直切片项目的执行 AI。工作区（可写、唯一根目录）：`D:\GameDev\sow-melons-reap-beans`。旧仓（只读参考/历史回归基准，禁止修改）：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。git 分支 main，当前工作区应干净。

## 第一步：先读这些文件（按顺序）
1. `docs/HANDOFF.md`（现状快照）
2. `docs/VS_PLAN.md`（里程碑/范围/当前状态）
3. `docs/TECH_SPEC.md`（工程约定/CLI 命令/测试矩阵/DevTools `--tutorial`）
4. `docs/DECISIONS.md`（D-001~D-021；重点：D-003 二进制不入 git、D-008 三层拆分、D-009 主场景由用户亲手设计、D-013 风格冻结、D-015 玩法改版、D-017 武器调参、D-018 蘑菇、D-019 植物改版、D-020 模型朝向、**D-021 新手教程/NPC 阿豆/阿豆接管回收站**）
5. `docs/ARCH_LAYERS.md`（三层契约；GuideNPC/CrashedShip）、`docs/ART_BIBLE.md`（已冻结风格 B）、`docs/ART_PIPELINE.md`（资产管线）
6. `docs/ASSET_LIST.md`（到货状态）、`docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）
7. `Assets/Licenses/CREDITS.md`（素材许可登记；含两条 Pumpkin + Astronaut/Spaceship 署名）

然后先跑基线确认：
`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`
期望 `RESULT: PASS (0 project errors)`；再跑全量 13 个测试（命令见 TECH_SPEC §8），
期望 **13/13 PASS、1110 断言 0 FAIL**。

## 项目状态（截至 2026-12-14，D-021 后）
- 引擎：固定 Godot **4.8.stable.steam.6b1d9928d** 便携版在 `tools/engine/`（不入 git）；`dev.ps1`/`build_exe.ps1` 每次校验 4.8.*；日志噪声白名单 6 条。
- 编号现状：**D-019 = 植物改版、D-020 = 模型朝向（原记 D-019）、D-021 = 新手教程/NPC**；旧条目原文不改。
- M0/M1/M2 已完成；M3 进行中（环境套件暂缓；M4 布局由用户亲手设计）；M5 渐进中（D-021 教程已落地；MainMenu/PauseMenu 等未做）。
- **D-019（植物，已完成）**：胡萝卜（种子 20 / 10s / 早收 45 / 萝卜怪 HP30）与南瓜（种子 30 / 15s / 永不变异 / 品质收获 65–90）；套种（南瓜未成熟+选中胡萝卜 E；15s 直接 5s 预警；20s 强化萝卜怪 HP200 / 伤害20 / 移速2.6；掉强化核心 300 基价；两株一起消失）；普通核心 = 步枪门槛（300+1 消耗）/ 强化核心 = 霸主仪式投喂；肥料 10 金/+15 品质（上限 2）；品质倍率统一 `CropGrowth.quality_multiplier()`；Q 切胡萝卜↔南瓜；D-017 武器数值（草叉 10 / 手枪 150 15 伤害 6 发点按 / 步枪 300+普通核心 30 发 0.2s 长按）不变。
- **D-020 模型朝向**：Pistol yaw +90、MonsterVisual Model yaw +90、BossVisual.model_yaw_degrees=180（仅视觉包装层）。
- **D-021（教程/NPC，已完成）**：
  - 故事：玩家与阿豆是货船「瓜豆号」船员；霸主南瓜拽下船并吞了跃迁核心；目标 = 种地打怪攒装备 → 引出并击败霸主南瓜 → 取回跃迁核心回家。`TutorialDialogue.GUIDE_NAME="阿豆"`、`SHIP_NAME="瓜豆号"`。
  - 教程数据：`Scripts/systems/TutorialDialogue.gd`（const 文案 + 纯函数；文案为**草案**，用户之后逐句改；价格/时间/数值从 `RunState.SHOP_ITEMS`/`CropData`/`CropGrowth`/`PlayerTool.WEAPONS`/`Monster.STATS`/`Boss` 常量动态读取；`get_vars()` 取占位符值；`next_step_text()` 按 RunState 给下一步建议，覆盖无种子/未买手枪/无普通核心/有普通核心/无强化核心/有强化核心/有霸主种子/全齐及组合边界）。主题 7 个：① 怎么操作 ② 怎么种地 ③ 套种 ④ 核心、钱和武器 ⑤ 霸主南瓜 ⑥ 现在该做什么（动态） ⑦ 再见；开场 3 页 → 菜单；每主题 1–3 页。
  - 教程面板：`Scripts/ui/DialoguePanel.gd` + `Scenes/UI/DialoguePanel.tscn`（CanvasLayer layer 25，group "dialogue_panel"，PROCESS_MODE_ALWAYS）；open → 显示+暂停+鼠标可见；close → 恢复+捕获+隐藏；首帧输入保护（开对话的 E 不翻页）；ESC 关闭 set_input_as_handled；与商店互斥（先关商店）、结算/失败面板打开时拒绝；数字键 1–7/鼠标选题、E/空格/回车/左键继续、Backspace 回菜单；对话期间计时/怪物停止。`last_mouse_mode` 供 headless 测试。
  - 自动开场：`RunState.guide_met`（**reset_run() 不重置**；新启动才 false；R 重开不再弹）；GuideNPC `_ready` 后 0.75s 若 not met 且存在 DialoguePanel → `open(true)` 并置 met；ESC 跳过也算已看过；已 met/结算面板打开/暂停中不抢焦点。头顶「!」= GuideNPC 的 Label3D `Marker`，`guide_met=false` 显示，首次打开（`opened` 信号 / interact 返回后立即刷新）隐藏。
  - NPC 阿豆：`Scripts/world/GuideNPC.gd` + `Scenes/Props/GuideNPC.tscn`（extends Interactable，interactables/guide_npc 组，interaction_range 2.8；提示「按 E 与阿豆对话 · 按 F 交付核心/蘑菇」；E=对话（首次开场/之后菜单）；F=`secondary_interact()`→`deliver()` 一次卖光普通核心+强化核心+蘑菇；成功 toast 同旧回收站；无货「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」；成功 Sfx.play_recycle）。**回收站（RecycleStation 场景/脚本/Level01 实例）已删除**；`RunState.recycle_cores/recycle_elite_cores/sell_mushrooms` 保留，新增 `deliver_cores_and_mushrooms()` 与 `MEDKIT_HEAL=50`。
  - F 管线：`InteractionComponent.try_secondary_interact()`（刷新最新目标；对象有 `secondary_interact` 就调用并返回其 bool，否则 false；暂停时 false）→ `PlayerTool._handle_fertilize_key()` 先试它，未处理才 `_fertilize()`；`try_interact()` 暂停时屏蔽；对话中 E 不生效。站阿豆旁 F 只交付不施肥；地块旁 F 照常施肥。
  - 素材：`Assets/Models/Characters/Astronaut/Astronaut.glb`（Quaternius，CC0，7938 tris、18 动画 `CharacterArmature|...`）、`Assets/Models/Props/Spaceship/Spaceship.glb`（Quaternius，CC0，2814 tris、0 动画）；运行时 load + 占位回退。`GuideNPCVisual`（`Scenes/Props/Visual/GuideNPCVisual.tscn` + `Scripts/view/GuideNPCVisual.gd`）：1.85m、脚底贴地、Idle 静态站姿（播 Idle→seek 0.1→pause）、模型正面 +Z→yaw 180、面向出生点 `face_target=(0,0,13)`、隐藏随包 Pistol。`CrashedShip`（`Scenes/Props/CrashedShip.tscn` + `Scripts/view/CrashedShipVisual.gd`）：无逻辑脚本；4.6m、半埋/倾斜 160°，碰撞 StaticBody3D box 在根下；Visual 无碰撞。
  - 默认摆位：GuideNPC (-1.8, 0, 11.9)、CrashedShip (-5.8, 0, 13)（出生点 (0,13) 旁、原回收站一带；不挡路；与商店 (2,12) 约 3.8m；M4 用户重摆）；Level01 仅做“删回收站 + 加 CrashedShip/GuideNPC/DialoguePanel”增删，其余对象/坐标/碰撞/地块未动。
  - 自动化保护：headless（check/测试）默认跳过自动开场；`--shot` 默认跳过；`--tutorial`（dev.ps1 `-Tutorial`）强制并延迟归 0；测试可设 `allow_headless_auto_open=true`；DevTools 始终 PROCESS_MODE_ALWAYS。
- 测试：**13 个**（新增 `m5_tutorial_test` 420 断言）；分项：m1=4、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=139、m3_coplant=220、m3_loop=27、m4_ritual=29、m4_boss=10、m4_result=12、m5_run_flow=23、m5_tutorial=420、arch_layers=89；合计 **1110 断言**。`m3_coplant_test` 的回收站块改为 GuideNPC.secondary_interact；arch_layers 加 GuideNPC 契约。
- 资产：Pistol / Assault_Rifle / Pitchfork / WateringCan / Carrot / CarrotCharacter / Pumpkin（CreativeTrio 霸主南瓜）/ Pumpkin（Quaternius 普通南瓜，D-019）/ **Astronaut + Spaceship（Quaternius，D-021）** / Kenney spark_04 / kill_it.ogg。
- 未开始：M4 Art Pass（用户亲手布局/重摆）；M5 其余打磨（动画、音频总线、MainMenu/PauseMenu 等）；M6（`build_exe.ps1` 尚未实测）。
- 最近提交：`34ea0e4`(D-021 教程/NPC/回收站替换：逻辑+视觉+测试+CREDITS+截图) `2b052a6`(D-021 文档同步) `501e58b`(D-019 提交哈希记录) `451ee6e`(D-019 植物改版) `da7a05b`(D-018 蘑菇) `602c2f8`(D-020 朝向，原记 D-019) `7c1b12f`(D-017) `14cf5c9`(D-015)。

## 接下来该做什么（先问用户再动手）
1. **等用户对 D-021 的反馈/改文案**：文案全在 `Scripts/systems/TutorialDialogue.gd`（名称改 `GUIDE_NAME`/`SHIP_NAME`）；改后跑 `m5_tutorial_test`（关键词/动态值断言可能需同步）、check + 13 测试。不要硬编码整段文案进测试。
2. **用户试玩 D-021**：自动开场/ESC 跳过/E 重读/数字键/鼠标/Backspace/翻页/F 交付/F 施肥/暂停计时/鼠标恢复/R 重开不再弹；收集交互/文案问题。不要擅自改 D-019 数值/商店/武器/D-018 蘑菇避障逻辑。
3. **可选 NPC 动画**：默认静态 Idle（保留 AnimationPlayer）；若做 Idle 循环/靠近 Wave，按 D-008 逻辑发信号 + VisualController 分发（当前无信号，可加）。
4. **用户下载环境套件** → 探针 → CREDITS → 接 `Scenes/World/LevelArtRoot.tscn`（碰撞留 Level01）。
5. **M4**：用户亲手设计/重摆（含 GuideNPC/CrashedShip 位置）→ AI check + 13 测试 + 截图 + 性能预算（1080p60、draw call<800、材质≤2、贴图≤1024）→ commit。
6. **M5/M6**：其余打磨（MainMenu/PauseMenu 未做；HUD 目标线不做）→ `build_exe.ps1` 实测、README/录屏/GIF、Release、许可定稿。D-019 肥料（10 金/+15）仍是待调参项。

## 红线与工作方式
- 旧仓只读；AI **不开 GUI 编辑器**，全部 CLI（`--headless`/`--import`/`--quit-after`）。
- 不联网下载素材：用户浏览器下载到 `Assets/_inbox/`（有 `.gdignore`）；AI 只做导入/整理/登记。
- 素材只收 CC0/Public domain 或明确 CC-BY；每件在 `Assets/Licenses/CREDITS.md` 登记；二进制资产不入 git（D-003）；`tools/engine/` 不入 git。
- 编码：`.ps1` UTF-8 **with BOM**；`.gd/.tscn/.tres/.md` UTF-8 **无 BOM**；日志/临时输出走 `logs/`、`Tests/_tmp/`（gitignored）。
- 每个节点：`tools/dev.ps1 check` PASS → 按逻辑中文 commit → **中文四问汇报**（做了什么 / 现在能否玩 / 下一步 / 需要用户做什么）。
- 不擅自扩范围/改数值/改标题/改关卡布局/改武器数值/改蘑菇规则；历史审计 `docs/audits/*.md` 与 DECISIONS 旧条目原文不改。
- 关键架构契约：三层拆分（逻辑根 / Visual 子场景无碰撞 / Collision+AimArea+锚点），逻辑只发信号、VisualController 驱动视觉/音频；视觉只读逻辑；模型运行时 load + exists + 占位回退；新模型不写死进 `.tscn` ext_resource。GuideNPC 的「!」用 `opened` 信号隐藏（暂停时 NPC `_process` 停止，不能只靠轮询）；对话/商店暂停时 DevTools 仍 ALWAYS 运行。
- 已知坑：headless 下 `Input.mouse_mode` 赋值不可观测（测试用 `DialoguePanel.last_mouse_mode` + 非 headless 校验实际值）；PowerShell 批量替换含引号文本慎用；`dev.ps1` 的 `-Tutorial` 才传 `--tutorial`；`--shot` 模式默认抑制自动开场；`GuideNPC` 的 auto-open 协程遇到暂停会等待重试，避免抢商店焦点。
- 测试：`m5_tutorial_test` 用关键词/动态数值断言（不锁整段文案）；headless 自动开场测试显式 `allow_headless_auto_open=true`；`m1_movement`/`m3_economy` 会实例化 Level01，依赖 headless 默认不弹教程。

## 常用命令
```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 试玩（会自动弹开场）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name>      # 截图（默认不弹教程）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name> -Tutorial  # 强制自动开场（教程截图）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name <name> -Scene res://Tests/_tmp/<probe>.tscn -ShotFrames 40
tools/engine/godot.exe --headless --path . --script res://tools/probe_glb.gd -- res://Assets/.../x.glb
```
测试列表（13）：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / m5_tutorial / arch_layers。
DevTools 仅测试/截图参数：`--give-seeds=<id>:<n>,...`、`--elite-cores=<n>`、`--tutorial`（`--ritual` 自动补 1 个强化核心；`--seed=carrot|pumpkin` 需先有种子）。

## 现在开始
先读 HANDOFF 与上述文档、跑一次 `check` + 全量 13 测试确认基线，然后**等待用户给出本轮具体任务**（D-021 试玩反馈 / 改文案 / 环境套件到货 / 开始 M4），不要自行开工大改。

---
