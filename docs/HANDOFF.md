# HANDOFF — 现状快照（2026-12-14，D-019 后）

> 给下一位执行 AI：先读本文件，再读 `docs/NEXT_SESSION_PROMPT.md`（可直接粘贴给新会话的完整启动上下文）。
> 项目：Sow Melons, Reap Beans! — 作品集/求职展示用垂直切片（Godot 4.8，单关）。
> 工作区（唯一根目录）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。

## 里程碑状态

| 里程碑 | 状态 |
|---|---|
| M0 基建 | ✅ 固定 Godot 4.8.stable 便携引擎 + dev.ps1/build_exe.ps1 4.8 白名单 + git 基线 |
| M1 移植 | ✅ 旧仓 v0.5.0 逻辑/场景/资源/10 测试移植（12 测试体系建立，check PASS） |
| M2 美术管线 Spike | ✅ 四件套（枪/作物 4 阶段/萝卜怪/VFX+音效）+ 三层拆分（D-008）+ 试玩修复 + **风格冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 🚧 进行中：武器链/BOSS/普通南瓜资产 ✅；D-015 玩法改版 ✅；D-017 武器调参 ✅；D-018 蘑菇避障+E 键采集 ✅；**D-019 南瓜/套种/强化萝卜怪/强化核心 ✅**；D-020 模型朝向修正 ✅；环境套件暂缓 |
| M4 Art Pass | ⏸ 未开始（**主场景布局由用户亲手设计**，D-009；AI 只做资产接线/回归/截图） |
| M5 打磨 / M6 包装 | ⏸ 未开始（新手教程用户另做） |

## 当前玩法规则（D-015 + D-017 + D-018 + D-019；D-020 仅视觉）

- **命名**：作物 = **胡萝卜**（carrot.tres）/ **南瓜**（pumpkin.tres）；怪物 = **萝卜怪**（carrot_monster）/ **强化萝卜怪**（carrot_monster_elite）；核心 = **普通核心** / **强化核心**；BOSS 正名 **霸主南瓜**（内部 boss/Boss.tscn 不变）。标题 **"Sow Melons, Reap Beans!" 保留**；project/export/exe/目录名不改。
- **开局**：0 金；初始草叉+喷壶；快捷栏 1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪；地上随机刷蘑菇（8s/次、上限 6、开局 3 朵；避障 + 间距 2.0m/玩家 2.5m），靠近后按 E 采集（交互 2.0m），回收站 20 金/朵。
- **胡萝卜**：种子 20 金；10s 成熟（5+5）→ 5s 窗口可按 E 早收 45 → 5s 预警（仍可早收 45）→ 20s 萝卜怪（HP30 / 伤害8 / 移速3.5 / 距离1.5 / 冷却1.0）；缺水成长 ×1.5 → 12.5s 成熟；杀怪掉普通核心（基础 100）。
- **南瓜**：种子 30 金；15s 成熟（5+10）；**永不变异**；成熟后按 E 收获按品质结算（基础 60 × 品质倍率：care 80→82、100→90、40→65）；成熟后不能套种。
- **套种**：仅南瓜未成熟（发芽/成长中）且选中胡萝卜可 E 套种（消耗 1 胡萝卜种子）；混种体沿用南瓜进度与照料、等效一株（单进度/单份水肥虫/品质），不可采收；15s 到成熟点跳过 MATURE 直接 5s 异变预警（不可 E 收获）→ 20s 强化萝卜怪（HP200 / 伤害20 / 移速2.6 / 距离1.5 / 冷却1.0）；两株一起消失；击杀掉**强化核心**（基础 300）并清空地块。套种时机（0s/8s）不影响 15s/20s 时间点。
- **核心**：普通核心 = 步枪门槛（购买消耗 1 个）/ 回收站；强化核心 = **霸主南瓜仪式第 3 步投喂**（消耗 1 个，普通核心不能顶替）/ 回收站。HUD 同时显示两类数量；拾取物青=普通、橙金=强化（更大）。
- **武器**：草叉 10 伤害/2.2m/0.6s；手枪 150 金（15 伤害/6 发/只能点按/换弹 1.2s）；步枪 300 金 + 1 个普通核心（15 伤害/30 发/0.2s 可长按/换弹 1.6s；强化核心不能买步枪）。
- **肥料**：10 金 / 每次 **+15 品质**（每株最多 2 次）；care = clamp(40 + 水 20 + min(肥次数×15,30) + 无虫 20, 0, 100)；品质倍率统一 `CropGrowth.quality_multiplier()`。
- **商店**：胡萝卜种子 20 / 南瓜种子 30 / 霸主种子 250（仪式还需 1 强化核心）/ 手枪 150 / 步枪 300（+普通核心）/ 肥料 10 / 医疗包 30；Q 在胡萝卜↔南瓜循环（boss 种子不参与）。
- **霸主南瓜仪式**：E 种霸主种子 → 喷壶浇水 → F 施肥 → E 投喂 1 个强化核心（缺时提示「需要 1 个强化核心（套种南瓜+胡萝卜，击败强化萝卜怪掉落）」）→ 5s 破土 → 两阶段战斗（HP 3000，二阶段召唤萝卜怪）。
- **经济闭环**：采蘑菇卖钱 → 买种 → 种植/套种 → 击杀萝卜怪/强化萝卜怪 → 核心 → 买手枪 → 普通核心门槛买步枪 → 强化核心 → 霸主种子 → 霸主南瓜 → 评级。

## 验收基线

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                          # 期望 RESULT: PASS (0 project errors)
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
```
当前：`check` PASS；**12/12 测试 PASS，671 断言 / 0 FAIL**。
测试名：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / **m3_coplant（D-019 新增）** / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / arch_layers。
分项断言（D-019 后）：m1=4、m2_growth=94、m2_plot=18、m3_combat=25、m3_economy=139、m3_coplant=219、m3_loop=27、m4_ritual=29、m4_boss=10、m4_result=12、m5_run_flow=23、arch_layers=71。

## 资产状态（本地 Assets/**，按 D-003 不入 git）

已接入：Pistol（手枪）、Assault_Rifle（步枪）、Pitchfork（草叉）、WateringCan（喷壶）、Carrot（胡萝卜 4 阶段）、CarrotCharacter（萝卜怪/强化萝卜怪）、Pumpkin（CreativeTrio，**霸主南瓜** BOSS）、**Pumpkin（Quaternius，普通南瓜作物，D-019 到货，644 tris/2 材质/无贴图；成熟高归一到 0.9m）**、Kenney spark_04（击杀 VFX）、Kenney kill_it.ogg（击杀音效）。
原始包留 `Assets/_inbox/`（含 `.gdignore`）；许可全部登记 `Assets/Licenses/CREDITS.md`（含两条 Pumpkin 署名）。
待用户：环境套件（暂缓，M4 布局前下载）；可选害虫低模（当前 Pest 为灰盒红球）。

## 文档索引

`docs/VS_PLAN.md`（里程碑/范围）· `docs/TECH_SPEC.md`（工程约定/命令/测试矩阵）· `docs/DECISIONS.md`（D-001~D-020；D-019 玩法、D-020 朝向）·
`docs/ARCH_LAYERS.md`（三层拆分/迁移状态）· `docs/ART_BIBLE.md`（已冻结风格 B）· `docs/ART_PIPELINE.md`（资产管线）·
`docs/ASSET_LIST.md`（到货/来源/许可）· `docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）· `docs/images/`（验收截图）。

## 下一步（建议顺序）

1. 等用户对 D-015/D-017/D-018/D-019/D-020 的试玩反馈（肥料 10 金/+15 为待调参项；南瓜收获价/套种节奏/强化怪难度/采集距离/朝向等）。调数值只改对应数据/常量并同步测试回归。
2. 用户若换更合适的普通南瓜模型 → 替换 `Assets/Models/Crops/Pumpkin/` + CREDITS/SOURCE 登记 + 截图复验（`PlotVisual` 运行时加载，无需改场景）。
3. 用户下载环境套件 → 探针验收 → CREDITS → 接入 `Scenes/World/LevelArtRoot.tscn` 插槽（碰撞留在 Level01）。
4. M4：用户亲手设计主场景布局（AI 不开 GUI 编辑器）；AI 跑 check + 12 测试 + 截图 + 性能预算后 commit。
5. M5 打磨（动画/VFX/音频总线/UI/**新手教程用户另做**）→ M6（`build_exe.ps1` 实测、README/录屏/GIF、Release、许可清单定稿）。

## 红线

旧仓只读；不开 GUI 编辑器；不联网下载素材；只收 CC0/明确 CC-BY；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM；
每节点 check PASS → 中文 commit → 中文四问汇报（做了什么/现在能否玩/下一步/需要用户做什么）；不擅自扩范围/改数值；
标题与工程/exe/目录名不改；历史审计与 DECISIONS 旧条目原文不改；二进制资产不进 git。

## 最近提交

`451ee6e` D-019 南瓜/套种/强化萝卜怪/强化核心（逻辑+视觉+测试+改名） · `7da16af` D-019 文档同步 · `da7a05b` D-018 蘑菇避障+E 键采集 · `602c2f8` D-020 模型朝向修正（原记 D-019） · `7c1b12f` D-017 武器调参 · `14cf5c9` D-015 玩法改版 · `726837e` BOSS 霸主植物+喷壶 · `0c4e97d` M3 脚手架 · `1890848` 风格冻结/M2 收口。
