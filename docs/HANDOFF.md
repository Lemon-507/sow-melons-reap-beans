# HANDOFF — 现状快照（2026-12-14）

> 给下一位执行 AI：先读本文件，再读 `docs/NEXT_SESSION_PROMPT.md`（可直接粘贴给新会话的完整启动上下文）。
> 项目：Sow Melons, Reap Beans! — 作品集/求职展示用垂直切片（Godot 4.8，单关）。
> 工作区（唯一根目录）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。

## 里程碑状态

| 里程碑 | 状态 |
|---|---|
| M0 基建 | ✅ 固定 Godot 4.8.stable 便携引擎 + dev.ps1/build_exe.ps1 4.8 白名单 + git 基线 |
| M1 移植 | ✅ 旧仓 v0.5.0 逻辑/场景/资源/10 测试移植（11 测试体系建立，check PASS） |
| M2 美术管线 Spike | ✅ 四件套（枪/作物 4 阶段/豆怪/VFX+音效）+ 三层拆分（D-008）+ 试玩修复 + **风格冻结（路线 B，ART_BIBLE）** |
| M3 资产量产 | 🚧 进行中：非资产脚手架 ✅；武器链/BOSS/喷壶资产 ✅；D-015 玩法改版 ✅；D-017 武器调参 ✅；D-018 蘑菇避障+E 键采集 ✅；D-019 模型朝向修正（手枪/豆怪/BOSS）✅；环境套件暂缓 |
| M4 Art Pass | ⏸ 未开始（**主场景布局由用户亲手设计**，D-009；AI 只做资产接线/回归/截图） |
| M5 打磨 / M6 包装 | ⏸ 未开始 |

## 当前玩法规则（D-015 + D-017 + D-018，用户授权改版）

- 开局：**0 金**，初始装备 **草叉 + 喷壶**；地上随机刷小蘑菇（8s/次，上限 6，开局 3 朵；**生成点避开场景障碍**，并与地块/商店/回收站/其他蘑菇/玩家保持间距），**靠近后按 E 采集**（不再自动拾取；交互距离 2.0m），回收站出售 **20 金/朵**。
- 武器链：**草叉 → 手枪 → 步枪**；快捷栏 1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪。
  - 草叉：近战 10 伤害 / 2.2m / 0.6s。
  - 手枪：商店 150 金；15 伤害 / 6 发 / 换弹 1.2s / **只能点按**。
  - 步枪：商店 300 金 + **必须持有 1 个豆怪核心、购买时消耗 1 个**；15 伤害 / 30 发 / 0.2s 间隔 / **可长按连发** / 换弹 1.6s。
- 作物/怪物：只有 **快豆** 与 **豆怪**（霰弹枪/肉瓜/瓜怪已删除）。
- 经济闭环：采蘑菇卖钱 → 买种 → 种植/变异 → 草叉或枪击杀豆怪 → 核心 → 买手枪 → 核心门槛买步枪 → 霸主种子 → BOSS → 评级。

## 验收基线

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                          # PASS (0 project errors)
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
```
当前：11/11 测试 PASS，**307 断言 / 0 FAIL**（10 个玩法测试 + arch_layers_test 64 断言；其中 `m3_economy_test` 83 条含 D-018 蘑菇拾取/避障 27 条，`arch_layers_test` 含 D-019 朝向守卫 3 条）。
测试名：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / arch_layers。

## 资产状态（本地 Assets/**，按 D-003 不入 git）

已接入：Pistol（手枪）、Assault_Rifle（步枪）、Pitchfork（草叉）、WateringCan（喷壶）、Carrot（快豆 4 阶段）、CarrotCharacter（豆怪）、Pumpkin（BOSS 霸主植物）、Kenney spark_04（击杀 VFX）、Kenney kill_it.ogg（击杀音效）。
原始包留 `Assets/_inbox/`（含 `.gdignore`，不入 git）；许可全部登记 `Assets/Licenses/CREDITS.md`。
待用户：环境套件（暂缓，M4 布局前下载）；可选害虫低模（当前 Pest 为灰盒红球）。

## 文档索引

`docs/VS_PLAN.md`（里程碑/范围）· `docs/TECH_SPEC.md`（工程约定/命令/测试矩阵）· `docs/DECISIONS.md`（D-001~D-019）·
`docs/ARCH_LAYERS.md`（三层拆分）· `docs/ART_BIBLE.md`（已冻结风格 B）· `docs/ART_PIPELINE.md`（资产管线）·
`docs/ASSET_LIST.md`（下载清单/到货）· `docs/ENVIRONMENT_SLOTS.md`（M4 布局插槽）· `docs/images/`（验收截图）。

## 下一步（建议顺序）

1. 等用户对 D-015/D-017/D-018/D-019 的试玩反馈（数值/手感：蘑菇采集距离、刷新间距、武器节奏、模型朝向/视角等），只改 RunState/PlayerTool/MushroomSpawner/Mushroom/ViewModel/MonsterVisual/BossVisual 并同步测试。
2. 用户下载环境套件 → AI 验收/CREDITS/接入 `LevelArtRoot` 插槽（碰撞留在 Level01）。
3. M4：用户亲手设计主场景布局；AI 跑 check+全量测试+截图+性能预算后 commit。
4. M5 打磨（动画/VFX/音频/UI）→ M6 打包（build_exe.ps1 尚未验证）、README/录屏/GIF/发布。

## 红线

旧仓只读；不开 GUI 编辑器；不联网下载素材；只收 CC0/明确 CC-BY；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM；
每节点 check PASS → 中文 commit → 中文四问汇报（做了什么/现在能否玩/下一步/需要用户做什么）；不擅自扩范围/改数值。

## 最近提交

`602c2f8` D-019 模型朝向修正 · `da7a05b` D-018 蘑菇避障+E 键采集 · `7c1b12f` D-017 武器调参 · `14cf5c9` D-015 玩法改版 · `726837e` BOSS 霸主植物+喷壶 · `0c4e97d` M3 脚手架 · `1890848` 风格冻结/M2 收口。
