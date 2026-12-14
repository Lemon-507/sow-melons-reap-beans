# HANDOFF — 现状快照（2026-12-14，D-021 后）

> 给下一位执行 AI：先读本文件，再读 `docs/NEXT_SESSION_PROMPT.md`（可直接粘贴给新会话的完整启动上下文）。
> 项目：Sow Melons, Reap Beans! — 作品集/求职展示用垂直切片（Godot 4.8，单关）。
> 工作区（唯一根目录）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。

## 里程碑状态

| 里程碑 | 状态 |
|---|---|
| M0 基建 | ✅ 固定 Godot 4.8.stable 便携引擎 + dev.ps1/build_exe.ps1 4.8 白名单 + git 基线 |
| M1 移植 | ✅ 旧仓 v0.5.0 逻辑/场景/资源/10 测试移植（后扩为 13 测试体系，check PASS） |
| M2 美术管线 Spike | ✅ 四件套（枪/作物 4 阶段/萝卜怪/VFX+音效）+ 三层拆分（D-008）+ 试玩修复 + **风格冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 🚧 进行中：武器链/BOSS/普通南瓜/宇航员/飞船资产 ✅；D-015 玩法改版 ✅；D-017 武器调参 ✅；D-018 蘑菇避障+E 键采集 ✅；D-019 南瓜/套种/强化萝卜怪/强化核心 ✅；D-020 模型朝向修正 ✅；**D-021 新手教程（坠毁飞船+阿豆）+ 阿豆接管回收站 ✅**；环境套件暂缓 |
| M4 Art Pass | ⏸ 未开始（**主场景布局由用户亲手设计**，D-009；AI 只做资产接线/回归/截图；D-021 的 NPC/飞船默认摆位待用户重摆） |
| M5 打磨 / M6 包装 | 🚧 渐进中：D-021 新手教程已落地；NPC 动画（Idle 循环/Wave）仅预留；其余打磨、MainMenu/PauseMenu、M6 包装未开始 |

## 当前玩法规则（D-015 + D-017 + D-018 + D-019；D-020 仅视觉；D-021 教程/NPC）

- **命名**：作物 = **胡萝卜**（carrot.tres）/ **南瓜**（pumpkin.tres）；怪物 = **萝卜怪**（carrot_monster）/ **强化萝卜怪**（carrot_monster_elite）；核心 = **普通核心** / **强化核心**；BOSS 正名 **霸主南瓜**；NPC = **阿豆**（`TutorialDialogue.GUIDE_NAME`）、货船 = **瓜豆号**（`SHIP_NAME`）。标题 **"Sow Melons, Reap Beans!" 保留**；project/export/exe/目录名不改。
- **开局**：0 金；初始草叉+喷壶；快捷栏 1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪；地上随机刷蘑菇（8s/次、上限 6、开局 3 朵；避障 + 间距 2.0m/玩家 2.5m），靠近后按 E 采集（交互 2.0m），**交给阿豆**（F）每朵 20 金。
- **教程（D-021）**：首次进 Level01 约 0.75s 后自动弹开场（3 页 → 菜单；ESC 可立即跳过）；`RunState.guide_met` 标记已见过（**`reset_run()` 不重置**，R 重开不再自动弹；新启动才弹）；之后靠近阿豆按 E 打开主题菜单重读（① 操作 ② 种地 ③ 套种 ④ 核心/钱/武器 ⑤ 霸主南瓜 ⑥ 现在该做什么（动态） ⑦ 再见）。数字键 1–7 / 鼠标选；E/空格/回车/左键继续；Backspace 回菜单；ESC 关闭。打开期间暂停、鼠标可见；关闭恢复并捕获鼠标；与商店/结算互斥。头顶「!」在 `guide_met=false` 时显示、首次打开即隐藏。文案为**草案**，全在 `Scripts/systems/TutorialDialogue.gd`；价格/时间/数值动态读取；菜单与第 ⑥ 项显示 `next_step_text()`。
- **阿豆 = 回收站（D-021）**：E = 对话；**F = 交付**（一次卖光普通核心 + 强化核心 + 蘑菇；沿用旧回收站结算/toast；无货只提示）。站在阿豆旁按 F 只交付；站在地块旁按 F 仍施肥（`InteractionComponent.try_secondary_interact()` 先于 `_fertilize()`；E/F 用同一个“最近可交互对象”）。原 `RecycleStation` 场景/脚本/Level01 实例已删除；`RunState.recycle_cores` / `recycle_elite_cores` / `sell_mushrooms` / `deliver_cores_and_mushrooms` 保留。
- **胡萝卜**：种子 20 金；10s 成熟（5+5）→ 5s 窗口可按 E 早收 45 → 5s 预警（仍可早收 45）→ 20s 萝卜怪（HP30 / 伤害8 / 移速3.5 / 距离1.5 / 冷却1.0）；缺水成长 ×1.5 → 12.5s 成熟；杀怪掉普通核心（基础 100）。
- **南瓜**：种子 30 金；15s 成熟（5+10）；**永不变异**；成熟后按 E 收获按品质结算（基础 60 × 品质倍率：care 80→82、100→90、40→65）；成熟后不能套种。
- **套种**：仅南瓜未成熟（发芽/成长中）且选中胡萝卜可 E 套种（消耗 1 胡萝卜种子）；混种体沿用南瓜进度与照料、等效一株（单进度/单份水肥虫/品质），不可采收；15s 到成熟点跳过 MATURE 直接 5s 异变预警（不可 E 收获）→ 20s 强化萝卜怪（HP200 / 伤害20 / 移速2.6 / 距离1.5 / 冷却1.0）；两株一起消失；击杀掉**强化核心**（基础 300）并清空地块。套种时机（0s/8s）不影响 15s/20s 时间点。
- **核心**：普通核心 = 步枪门槛（购买消耗 1 个）/ 交给阿豆换钱；强化核心 = **霸主南瓜仪式第 3 步投喂**（消耗 1 个，普通核心不能顶替）/ 交给阿豆换钱。HUD 同时显示两类数量；拾取物青=普通、橙金=强化（更大）。
- **武器**：草叉 10 伤害/2.2m/0.6s；手枪 150 金（15 伤害/6 发/只能点按/换弹 1.2s）；步枪 300 金 + 1 个普通核心（15 伤害/30 发/0.2s 可长按/换弹 1.6s；强化核心不能买步枪）。
- **肥料**：10 金 / 每次 **+15 品质**（每株最多 2 次）；care = clamp(40 + 水 20 + min(肥次数×15,30) + 无虫 20, 0, 100)；品质倍率统一 `CropGrowth.quality_multiplier()`。
- **商店**：胡萝卜种子 20 / 南瓜种子 30 / 霸主种子 250（仪式还需 1 强化核心）/ 手枪 150 / 步枪 300（+普通核心）/ 肥料 10 / 医疗包 30（`RunState.MEDKIT_HEAL=50`）；Q 在胡萝卜↔南瓜循环（boss 种子不参与）。
- **霸主南瓜仪式**：E 种霸主种子 → 喷壶浇水 → F 施肥 → E 投喂 1 个强化核心 → 5s 破土 → 两阶段战斗（HP 3000，二阶段召唤萝卜怪；破绽期伤害 ×3）。
- **经济闭环**：采蘑菇 → F 交阿豆 → 买种 → 种植/套种 → 击杀萝卜怪/强化萝卜怪 → 核心 → 买手枪 → 普通核心门槛买步枪 → 强化核心 → 霸主种子 → 霸主南瓜 → 评级。

## 验收基线

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                          # 期望 RESULT: PASS (0 project errors)
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
```
当前：`check` PASS；**13/13 测试 PASS，1110 断言 / 0 FAIL**。
测试名：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / **m5_tutorial（D-021 新增）** / arch_layers。
分项断言（D-021 后）：m1=4、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=139、m3_coplant=220、m3_loop=27、m4_ritual=29、m4_boss=10、m4_result=12、m5_run_flow=23、m5_tutorial=420、arch_layers=89。

## 资产状态（本地 Assets/**，按 D-003 不入 git）

已接入：Pistol、Assault_Rifle、Pitchfork、WateringCan、Carrot、CarrotCharacter（萝卜怪/强化萝卜怪）、Pumpkin（CreativeTrio，霸主南瓜）、Pumpkin（Quaternius，普通南瓜）、**Astronaut（Quaternius，NPC 阿豆；7938 tris、18 动画，默认 Idle 站姿、1.85m、隐藏随包 Pistol）**、**Spaceship（Quaternius，坠毁飞船；2814 tris、0 动画、4.6m、半埋倾斜）**、Kenney spark_04、Kenney kill_it.ogg。
原始包留 `Assets/_inbox/`（含 `.gdignore`）；许可全部登记 `Assets/Licenses/CREDITS.md`（含 Astronaut/Spaceship 与两条 Pumpkin 署名）。
待用户：环境套件（暂缓，M4 布局前下载）；可选害虫低模（当前 Pest 为灰盒红球）；可选普通南瓜替换。

## 文档索引

`docs/VS_PLAN.md`（里程碑/范围）· `docs/TECH_SPEC.md`（工程约定/命令/测试矩阵/DevTools `--tutorial`）· `docs/DECISIONS.md`（D-001~D-021；D-019 植物、D-020 朝向、**D-021 教程/NPC**）·
`docs/ARCH_LAYERS.md`（三层拆分/迁移状态/GuideNPC、CrashedShip）· `docs/ART_BIBLE.md`（已冻结风格 B）· `docs/ART_PIPELINE.md`（资产管线）·
`docs/ASSET_LIST.md`（到货/来源/许可）· `docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）· `docs/images/`（验收截图；D-021 为 `m3_d021_*.png`）。

## 下一步（建议顺序）

1. **用户改教程文案**：只改 `Scripts/systems/TutorialDialogue.gd`（const 文案/`GUIDE_NAME`/`SHIP_NAME`）；改后跑 `m5_tutorial_test`（关键词/动态值断言可能需要同步改关键词）→ check + 全量 13 测试 → commit。不要把大段文案硬编码进测试。
2. **用户试玩 D-021**：自动开场/ESC 跳过/E 重读/数字键与鼠标/Backspace/翻页/F 交付/F 施肥/暂停计时/鼠标恢复/R 重开不再弹。发现交互/文案问题按 D-021 反馈；不要擅自改 D-019 数值。
3. **NPC 动画（可选）**：当前默认静态 Idle（seek+pause，保留 AnimationPlayer）；如要做 Idle 循环或靠近 Wave，按 D-008 由逻辑发信号 + VisualController 分发，锚点/Visual 已就位。
4. **M4**：用户亲手设计/重摆（含 GuideNPC/CrashedShip 默认位、环境套件）；AI 跑 check + 13 测试 + 截图 + 性能预算后 commit。
5. **环境套件**：用户下载 → 探针验收 → CREDITS → 接入 `Scenes/World/LevelArtRoot.tscn` 插槽（碰撞留在 Level01）。
6. **M5/M6**：动画/VFX/音频总线/UI（MainMenu/PauseMenu 待做；HUD 目标线不做）→ `build_exe.ps1` 实测、README/录屏/GIF、Release、许可清单定稿。

## 已知坑 / 实现注意

- **编号现状**：D-019 = 植物改版，D-020 = 模型朝向（原记 D-019，历史提交 `602c2f8`/`b8783ac` 信息仍写 D-019），D-021 = 教程/NPC；任务提示词若按“D-019 朝向 / D-020 植物”预期，以仓库 DECISIONS 为准。
- **自动开场**：headless（`dev.ps1 check`/测试）默认跳过（否则暂停会干扰既有测试/检查）；`--shot` 默认跳过（旧截图流程不被挡）；`--tutorial` / dev.ps1 `-Tutorial` 强制并令延迟归 0；测试显式设 `allow_headless_auto_open=true`。GuideNPC 在 `_ready` 里拿不到后加入的 DialoguePanel，用 `_connect_panel_signals.call_deferred()` 连接 `opened` 信号隐藏「!」；`open()` 在暂停前会关闭商店。
- **mouse_mode**：headless 下 `Input.mouse_mode` 赋值不可观测；DialoguePanel 记录 `last_mouse_mode` 供测试断言（正常游玩同步设置 Input.mouse_mode）。非 headless 测试同时断言实际值。
- **F 优先级**：`PlayerTool._handle_fertilize_key()` → `InteractionComponent.try_secondary_interact()`（刷新最新目标、被暂停时 false）→ 否则 `_fertilize()`；`try_interact()` 在暂停时也屏蔽；对话中 E 不生效由暂停 + 该屏蔽共同保证。
- **NPC 朝向**：Astronaut 模型正面 = 局部 +Z（4 向 yaw 探针）；`GuideNPCVisual` 用 `MODEL_YAW_DEGREES=180` 转到 Visual 的 -Z，再按 `face_target=(0,0,13)` 旋转；隐藏随包 `Pistol`；默认 Idle 用 `CharacterArmature|Idle`（按后缀找）。
- **飞船**：模型正面（机头）= 局部 +X；`CrashedShipVisual` 内做 yaw 160°/半埋/倾斜；碰撞在根下 `Collision`（StaticBody3D box），不在 Visual；不使用模型动画（探测为 0）。
- 旧坑仍有效：模型运行时 `load` + exists + 占位回退；PowerShell 批量替换慎用含引号文本；`dev.ps1` 为 UTF-8 BOM，其余无 BOM；`Tests/_tmp/` 探针不入 git。

## 红线

旧仓只读；不开 GUI 编辑器；不联网下载素材；只收 CC0/明确 CC-BY；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM；
每节点 check PASS → 中文 commit → 中文四问汇报（做了什么/现在能否玩/下一步/需要用户做什么）；不擅自扩范围/改数值；
标题与工程/exe/目录名不改；历史审计与 DECISIONS 旧条目原文不改；二进制资产不进 git；RecycleStation 已删，勿再引用。

## 最近提交

`34ea0e4` D-021 教程/阿豆/回收站替换（逻辑+视觉+测试+CREDITS+截图） · `2b052a6` D-021 文档同步 · `501e58b` D-019 提交哈希记录 · `7da16af` D-019 文档同步 · `451ee6e` D-019 植物改版 · `da7a05b` D-018 蘑菇 · `602c2f8` D-020 朝向（原记 D-019） · `7c1b12f` D-017 武器调参 · `14cf5c9` D-015 玩法改版。
