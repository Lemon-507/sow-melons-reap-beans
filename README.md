# Sow Melons, Reap Beans! — 垂直切片

> **作品集 / 求职展示用**的 1 关核心循环垂直切片：买种 → 种植照料 → 打虫 / 等变异 → 击杀回收 → 商店升级 → 霸主南瓜 → 结算。
> **不是完整游戏**：只有 1 关、1 套美术、简单 UI 与音效；目标是展示完整可玩闭环与工程 / 美术管线能力。
> 标题保留 "Sow Melons, Reap Beans!"（“种瓜得豆”的荒诞感）；内部玩法已按 D-019 改为「胡萝卜 / 南瓜 / 套种」。

## 当前状态

| 里程碑 | 内容 | 状态 |
|---|---|---|
| M0 基建 | 固定 Godot 4.8 引擎、`dev.ps1` / `build_exe.ps1`、git 基线 | ✅ 完成（commit `ba2b198`，`check` PASS，0 project errors） |
| M1 玩法移植 | 旧仓 v0.5.0 逻辑 / 灰盒几何 / 资源 / 10 个测试移植 | ✅ 完成（commit `4790c96`：10/10 测试 PASS / 178 断言 / 0 FAIL，`check` PASS） |
| M2 美术管线 Spike | 四件套资产管线 + 逻辑/视觉/碰撞三层拆分（D-008） | ✅ 完成（四件套 4/4 + 音效接入；风格已冻结路线 B；试玩修复） |
| M3 资产量产 | 武器 / 作物 / 怪物 / BOSS / 环境 / UI 成套资产 + 玩法改版 | 🚧 进行中：武器链（草叉→手枪→步枪）与 BOSS 已接入；D-015 改版、D-017 武器调参、D-018 蘑菇、**D-019 南瓜/套种/强化萝卜怪/强化核心**已完成；环境套件暂缓 |
| M4 Art Pass | 主场景布局（用户亲手设计，D-009）、光照 / 雾 / 后处理 | ⏳ 未开始 |
| M5 打磨 / M6 包装 | 动画 / VFX / 音效 / UI；构建 zip / README / 录屏 / Release | ⏳ 未开始 |

**当前验收基线**：`check` PASS（0 project errors）；**12/12 测试 PASS、671 断言、0 FAIL**（`Tests/` 含新增 `m3_coplant_test`）。

## D-019 玩法摘要（2026-12-14，用户拍板）

- **胡萝卜**：种子 20 金；10 秒成熟（5s 发芽 + 5s 成长）→ 5 秒窗口内按 E 早收 **45 金** → 否则 5 秒异变预警 → **萝卜怪**（HP 30）；预警期仍可早收 45。
- **南瓜**：种子 30 金；15 秒成熟；**永不变异**；成熟后按 E 收获，按品质结算（基础 60 金 × 品质倍率：care 40–100 → 65–90 金）。
- **套种**：南瓜未成熟（发芽 / 成长中）时选中胡萝卜按 E 套种（消耗 1 个胡萝卜种子）→ 混种体沿用南瓜进度与照料，**不可采收**；到 15s 成熟点直接进入 5s 异变预警 → 20s 生成 **强化萝卜怪**（HP 200 / 伤害 20 / 移速 2.6），两株一起消失。
- **核心**：萝卜怪掉 **普通核心**（基础 100；步枪门槛消耗 1 个 / 回收站出售）；强化萝卜怪掉 **强化核心**（基础 300；**霸主南瓜破土仪式第 3 步投喂**消耗 1 个 / 回收站出售）。普通与强化库存分开，不能互相顶替。
- **武器/商店**：草叉 10 伤害 / 手枪 150 金（15 伤害 / 6 发 / 只能点按）/ 步枪 300 金 + 1 个普通核心（15 伤害 / 30 发 / 可长按连发）；肥料 **10 金 / +15 品质**（每株最多 2 次）；医疗包 30 金；霸主种子 250 金（仪式还需 1 个强化核心）；蘑菇 20 金/朵。
- **BOSS**：正名 **霸主南瓜**（现有 Pumpkin.glb，2.6m）；仪式流程不变：E 种霸主种子 → 喷壶浇水 → F 施肥 → E 投喂 1 个强化核心 → 5s 破土 → 两阶段战斗。
- **命名**：快豆 → **胡萝卜**；豆怪 → **萝卜怪**；霸主植物 → **霸主南瓜**；新增强化萝卜怪 / 普通核心 / 强化核心。
- **标题 / 工程名不变**：`Sow Melons, Reap Beans!`、`project.godot`、`export_presets.cfg`、构建 exe 名 `SowMelons`、仓库目录名一律不改。
- 详见 [docs/DECISIONS.md](docs/DECISIONS.md) **D-019**（取代 D-015 的命名/作物/肥料/商店/核心条目；D-017 武器数值与 D-018 蘑菇规则不变）。

## 快速开始

要求 Windows 10/11 64 位；引擎为工程内固定便携版 `tools/engine/godot.exe`（Godot 4.8.stable，不入 git）。
全部操作走 CLI，不打开 GUI 编辑器。

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                  # 自检：导入 + 主场景 60 帧 + 日志
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 开窗口试玩
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name overview    # 截图到 Tests/_tmp/shots/
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m3_coplant_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1                  # 导出 + 冒烟 + 打 zip（M6 实测）
```

失败先看 `logs/` 下的 `*.log` 与 `*.stdout.txt`；测试矩阵与 4.8 白名单见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md)。
12 个测试：`m1_movement` / `m2_growth` / `m2_plot` / `m3_combat` / `m3_economy` / `m3_coplant` / `m3_loop` / `m4_ritual` / `m4_boss` / `m4_result` / `m5_run_flow` / `arch_layers`。

## 操作键位

| 操作 | 按键 | 说明 |
|---|---|---|
| 移动 / 冲刺 / 跳跃 | `WASD` / `Shift` / `Space` | 走速 4.5 m/s；冲刺 ×1.6；跳高 1.2 m（含 coyote / 缓冲） |
| 交互 / 拾取 | `E` | 种植、套种、南瓜收获、胡萝卜早收、采集蘑菇、回收站（卖核心/蘑菇）、商店、霸主南瓜仪式 |
| 使用工具 | 鼠标左键 | 草叉近战 / 手枪 / 步枪 / 喷壶浇水 |
| 切换种子 / 施肥 | `Q` / `F` | `Q` 在胡萝卜 / 南瓜种子间循环；`F` 消耗肥料 +15 品质（每株最多 2 次） |
| 快捷栏 | `1` `2` `3` `4` | 草叉 / 喷壶 / 手枪 / 步枪（手枪需购买；步枪需 300 金 + 1 个普通核心） |
| 重开整局 | `R` | 死亡 / 通关后重置整局 |
| 关闭面板 | `ESC` | 关闭商店 / 通关结算（失败面板不可关闭） |

## 技术亮点

- **固定引擎版本**：`dev.ps1` / `build_exe.ps1` 每次运行先校验版本前缀 `4.8.*`，不匹配直接 FAIL/throw，避免 Steam 自动升级打断工程。
- **Headless 测试矩阵**：12 个测试全部 CLI 运行、退出码即 CI 信号；`check` + 全量测试当前 **12/12 PASS、671 断言、0 FAIL**；4.8 环境噪声白名单化，其余任何 ERROR 一律 FAIL。
- **三层拆分（D-008）**：逻辑根 / Visual 子场景（无碰撞）/ 碰撞与锚点；逻辑只发信号，`VisualController` 驱动视觉音频；`arch_layers_test` 守卫结构、朝向与蘑菇交互契约。D-019 的普通南瓜模型用运行时 `load` + 存在性检查 + 占位回退（干净 clone 无 Assets 也能启动）。
- **CLI-only 工作流**：不依赖 GUI 编辑器；`--log-file` + `cmd /c` 文件重定向 + `APPDATA` 重定向到 `.engine_data/`。
- **可追溯的素材与许可**：二进制素材**不进 git**（D-003），仓库只含代码 / 场景 / 数据 / 文档；第三方素材逐文件登记于 [CREDITS.md](Assets/Licenses/CREDITS.md)（只收 CC0 / 明确 CC-BY）。

## 文档与目录

| 路径 | 内容 |
|---|---|
| `docs/VS_PLAN.md` | 定位与红线、里程碑验收、M1 移植映射表、风险对策 |
| `docs/TECH_SPEC.md` | 引擎 / 目录 / 编码 / CLI 契约 / 测试矩阵 / 白名单 / 构建 |
| `docs/DECISIONS.md` | 关键决策 D-001 ~ D-020（D-019 南瓜/套种/核心；D-020 模型朝向） |
| `docs/ASSET_LIST.md` | 素材到货状态 / 来源 / 许可 / 下载清单 |
| `docs/HANDOFF.md` | 现状快照（给下一位执行 AI 的交接） |
| `docs/NEXT_SESSION_PROMPT.md` | 可直接粘贴给新会话的完整启动上下文 |
| `docs/ARCH_LAYERS.md` | 三层拆分架构契约（逻辑 / Visual / 碰撞，D-008）与迁移状态 |
| `docs/ART_BIBLE.md` / `docs/ART_PIPELINE.md` | 已冻结风格（路线 B）与资产管线 / 实测数据 |
| `docs/ENVIRONMENT_SLOTS.md` | M4 环境美术插槽（用户布局用） |
| `docs/audits/` | 独立验证报告（历史）：`M0_AUDIT.md` · `M1_AUDIT.md` |
| [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md) | 第三方素材许可清单（逐文件 + 必须展示的署名） |
| `Scenes/` `Scripts/` `Resources/` | 场景、GDScript、作物数据 `.tres`（`carrot.tres` / `pumpkin.tres`） |
| `Assets/` | 美术 / 音频 / 许可；二进制仅本地保留（D-003），`_inbox/` 为原始素材包 |
| `Tests/` | 12 个 headless 测试；`Tests/_tmp/` 为临时输出（gitignore） |
| `tools/` | `dev.ps1` / `build_exe.ps1` / 固定引擎 / 图标与探针脚本 |
| `docs/images/` | 验收截图（`m3_d019_*.png` 为 D-019 证据） |

## 许可与致谢

- **第三方素材**（详见 [CREDITS.md](Assets/Licenses/CREDITS.md)）：
  - CC-BY 3.0（必须署名）：Carrot（Poly by Google）、Assault Rifle（Zsky）、Pitchfork（Poly by Google）、Water Can（Zoe XR）；
  - Public domain / CC0（礼节性署名）：Pistol（Quaternius）、Carrot Character（Polygonal Mind）、Pumpkin（CreativeTrio，霸主南瓜）、**Pumpkin（Quaternius，普通南瓜）**；Kenney Particle Pack / Voiceover Pack: Fighter（CC0）。
- **源码许可**：待定（作品集展示用途，确定后补充）。
- **引擎**：Godot Engine 4.8（MIT）；引擎本体与导出模板不随仓库分发。
