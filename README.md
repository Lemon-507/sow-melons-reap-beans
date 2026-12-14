# Sow Melons, Reap Beans! — 垂直切片

> **作品集 / 求职展示用**的 1 关核心循环垂直切片：买种 → 种植照料 → 打虫 / 等变异 → 击杀回收 → 商店升级 → BOSS → 结算。
> **不是完整游戏**：只有 1 关、1 套美术、简单 UI 与音效；目标是展示完整可玩闭环与工程 / 美术管线能力。

## 当前状态

| 里程碑 | 内容 | 状态 |
|---|---|---|
| M0 基建 | 固定 Godot 4.8 引擎、`dev.ps1` / `build_exe.ps1`、git 基线 | ✅ 完成（commit `ba2b198`，`check` PASS，0 project errors） |
| M1 玩法移植 | 旧仓 v0.5.0 逻辑 / 灰盒几何 / 资源 / 10 个测试移植 | ✅ 完成（commit `4790c96`：10/10 测试 PASS / 178 断言 / 0 FAIL，`check` PASS） |
| M2 美术管线 Spike | 四件套资产管线 + 逻辑/视觉/碰撞三层拆分（D-008） | ✅ 完成（四件套 4/4 + 音效接入；风格已冻结路线 B；11/11 测试 PASS） |
| M3 资产量产 | 武器/怪物/BOSS/环境/UI 成套资产（美术方向已冻结） | 🚧 进行中：武器链（草叉→手枪→步枪）与 BOSS 霸主植物已接入；环境套件暂缓 |
| M4–M6 | Art Pass → 体验打磨 → 作品集包装 | ⏳ 未开始 |

> **2026-12-13 玩法改版（D-015，用户授权）**：删除霰弹枪/肉瓜/瓜怪；武器链 **草叉 → 手枪 → 步枪**；初始 0 金，地上采蘑菇（每朵回收站卖 20 金）；手枪 150 金，步枪 300 金 + 消耗 1 个豆怪核心。**2026-12-14（D-018）**：蘑菇刷新避开场景障碍，靠近后按 **E** 采集（不再自动拾取）。详见 [docs/DECISIONS.md](docs/DECISIONS.md) D-015 / D-018。
>
> 里程碑与 M1 映射见 [docs/VS_PLAN.md](docs/VS_PLAN.md)，技术规格见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md)；旧仓 `D:\GameDev\sow-melons`（tag `v0.5.0`）只读，仅作移植来源与历史回归基准。
>
> **M1 验收证据（历史，D-015 改版后测试已更新）**：`check` 工程错误 0 条（唯一噪声为白名单内证书库读取）；M1 当时 10/10 headless 测试 PASS（178 断言、0 FAIL）；57/57 移植文件与旧仓 v0.5.0 逐字节一致（`CropGrowth.gd` / `CropData.gd` / `RunState.gd` SHA256 相同）；灰盒截图 `docs/images/m1_{overview,spawn_view,interact_plot}.png`；用户实机手感试玩待执行（`dev.ps1 run`）。

## 快速开始

要求 Windows 10/11 64 位；引擎为工程内固定便携版 `tools/engine/godot.exe`（Godot 4.8.stable，不入 git）。
全部操作走 CLI，不打开 GUI 编辑器。

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                  # 自检：导入 + 主场景 60 帧 + 日志
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 开窗口试玩
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name overview    # 截图到 Tests/_tmp/shots/
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1                  # 导出 + 冒烟 + 打 zip
```

失败先看 `logs/` 下的 `*.log` 与 `*.stdout.txt`；测试矩阵与 4.8 白名单见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md)。

## 操作键位

| 操作 | 按键 | 说明 |
|---|---|---|
| 移动 / 冲刺 / 跳跃 | `WASD` / `Shift` / `Space` | 走速 4.5 m/s；冲刺 ×1.6；跳高 1.2 m（含 coyote / 缓冲） |
| 交互 / 拾取 | `E` | 种植、收割、采集蘑菇（D-018）、回收站（卖核心/蘑菇）、商店、BOSS 仪式 |
| 使用工具 | 鼠标左键 | 草叉近战 / 手枪 / 步枪 / 喷壶浇水 |
| 切换种子 / 施肥 | `Q` / `F` | `Q` 循环种子；`F` 消耗肥料 +10 品质（每株最多 2 次） |
| 快捷栏 | `1` `2` `3` `4` | 草叉 / 喷壶 / 手枪 / 步枪（手枪需购买；步枪需 300 金 + 1 个豆怪核心） |
| 重开整局 | `R` | 死亡 / 通关后重置整局 |
| 关闭面板 | `ESC` | 关闭商店 / 通关结算（失败面板不可关闭） |

## 技术亮点

- **固定引擎版本**：`dev.ps1` / `build_exe.ps1` 每次运行先校验版本前缀 `4.8.*`，不匹配直接 FAIL/throw，
  避免 Steam 自动升级打断工程。
- **Headless 测试矩阵**：1 个主场景自检 + 10 个旧仓移植测试，全部 CLI 运行、退出码即 CI 信号；
  M1 已 10/10 PASS（178 断言、0 FAIL）；4.8 环境噪声白名单化，其余任何 ERROR 一律 FAIL。
- **CLI-only 工作流**：不依赖 GUI 编辑器；`--log-file` + `cmd /c` 文件重定向 + `APPDATA` 重定向到 `.engine_data/`。
- **可追溯的素材与许可**：二进制素材**不进 git**（D-003），仓库只含代码 / 场景 / 数据 / 文档；
  第三方素材逐文件登记于 [CREDITS.md](Assets/Licenses/CREDITS.md)（只收 CC0 / 明确 CC-BY）。

## 文档与目录

| 路径 | 内容 |
|---|---|
| `docs/VS_PLAN.md` | 定位与红线、里程碑验收、M1 移植映射表、风险对策 |
| `docs/TECH_SPEC.md` | 引擎 / 目录 / 编码 / CLI 契约 / 测试矩阵 / 白名单 / 构建 |
| `docs/DECISIONS.md` | 关键决策 D-001 ~ D-007 |
| `docs/ASSET_LIST.md` | M2 四件套素材下载清单（候选来源 / 许可 / 交付规格） |
| `docs/HANDOFF.md` | 现状快照（给下一位执行 AI 的交接） |
| `docs/NEXT_SESSION_PROMPT.md` | 可直接粘贴给新会话的完整启动上下文 |
| `docs/ARCH_LAYERS.md` | 三层拆分架构契约（逻辑 / Visual / 碰撞，D-008）与迁移状态 |
| `docs/ART_BIBLE.md` / `docs/ART_PIPELINE.md` | 风格草案（待冻结）与 M2 资产管线验证结果 |
| `docs/audits/` | 独立验证报告：`M0_AUDIT.md`（静态）· `M1_AUDIT.md`（动态，含 178 断言复核） |
| [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md) | 第三方素材许可清单（逐文件） |
| `Scenes/` `Scripts/` `Resources/` | 场景、GDScript、作物数据 `.tres` |
| `Assets/` | 美术 / 音频 / 字体 / 许可；二进制仅本地保留（D-003），`_inbox/` 为原始素材包 |
| `Tests/` | 10 个 headless 测试；`Tests/_tmp/` 为临时输出（gitignore） |
| `tools/` | `dev.ps1` / `build_exe.ps1` / 固定引擎 / 图标脚本 |

## 许可与致谢

- **第三方素材**：作者、来源 URL、许可与用途见 [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md)
  （当前尚无第三方成品素材入库，M2 起逐项登记）。
- **源码许可**：待定（作品集展示用途，确定后补充）。
- **致谢**：待 M2 / M3 素材入库后补全；引擎为 Godot Engine（MIT）。
