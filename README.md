# Sow Melons, Reap Beans! — 垂直切片

> **作品集 / 求职展示用**的 1 关核心循环垂直切片：坠毁货船「瓜豆号」→ 与 NPC「阿豆」对话 → 买种 → 种植照料 → 打虫 / 等变异 → 击杀回收（交给阿豆）→ 商店升级 → 霸主南瓜 → 取回跃迁核心结算。
> **不是完整游戏**：只有 1 关、1 套美术、简单 UI 与音效；目标是展示完整可玩闭环与工程 / 美术管线能力。
> 标题保留 "Sow Melons, Reap Beans!"（“种瓜得豆”的荒诞感）；内部玩法按 D-019 为「胡萝卜 / 南瓜 / 套种」，D-021 新增新手教程与 NPC 阿豆，D-022 新增物品栏（Tab）与选择性交付（F 打开交付面板，逐条勾选核心/蘑菇）。

## 当前状态

| 里程碑 | 内容 | 状态 |
|---|---|---|
| M0 基建 | 固定 Godot 4.8 引擎、`dev.ps1` / `build_exe.ps1`、git 基线 | ✅ 完成（commit `ba2b198`，`check` PASS，0 project errors） |
| M1 玩法移植 | 旧仓 v0.5.0 逻辑 / 灰盒几何 / 资源 / 10 个测试移植 | ✅ 完成（commit `4790c96`：10/10 测试 PASS / 178 断言 / 0 FAIL，`check` PASS） |
| M2 美术管线 Spike | 四件套资产管线 + 逻辑/视觉/碰撞三层拆分（D-008） | ✅ 完成（四件套 4/4 + 音效接入；风格已冻结路线 B；试玩修复） |
| M3 资产量产 | 武器 / 作物 / 怪物 / BOSS / 环境 / UI 成套资产 + 玩法改版 | 🚧 进行中：武器链（草叉→手枪→步枪）与 BOSS 已接入；D-015 改版、D-017 武器调参、D-018 蘑菇、D-019 南瓜/套种/强化核心、D-020 朝向修正、D-021 新手教程 + 阿豆接管回收站、**D-022 物品栏与选择性交付**已完成；环境套件暂缓 |
| M4 Art Pass | 主场景布局（用户亲手设计，D-009）、光照 / 雾 / 后处理 | ⏳ 未开始 |
| M5 打磨 / M6 包装 | 动画 / VFX / 音效 / UI 打磨；构建 zip / README / 录屏 / Release | ⏳ 渐进中：D-021 教程已落地（**D-021 取代了此前“新手教程用户另做”的占位**）；其余打磨与 M6 未开始 |

**当前验收基线**：`check` PASS（0 project errors）；**14/14 测试 PASS、1589 断言、0 FAIL**（`Tests/` 含 `m5_tutorial_test` 与新增 `m5_inventory_test`）。

## D-021 新手教程与阿豆（2026-12-14，用户拍板；F 交付方式已按 D-022 更新）

- **故事**：玩家与阿豆是货船「瓜豆号」的船员；跃迁时霸主南瓜把船拽下来并吞了跃迁核心；目标 = 种地打怪攒装备 → 引出并击败霸主南瓜 → 取回跃迁核心回家。NPC 名称 `阿豆`、船名 `瓜豆号` 为常量，便于以后改。
- **自动开场**：首次进入 Level01 约 0.75s 后自动弹出开场对话（3 页，可按 ESC 立即跳过）；`RunState.guide_met` 记住已看过——**按 R 重开整局不再自动弹**，只有全新启动才弹；之后靠近按 E 重读（直接进主题菜单）。
- **主题菜单（数字键 1–8 / 鼠标点击）**：① 怎么操作 ② 怎么种地 ③ 套种 ④ 核心、钱和武器 ⑤ 霸主南瓜 ⑥ 现在该做什么（动态） ⑦ 交付物品（动作项：打开交付面板） ⑧ 再见；E / 空格 / 回车 / 左键继续；Backspace 返回菜单；ESC 关闭。开场 3 页读完自动进菜单；文字主题每题 1–3 页。
- **动态建议**：菜单与“现在该做什么”会按当前金币 / 种子 / 工具 / 核心给出下一步（无种子→采蘑菇按 F 交给阿豆→商店买种；有种子→种地浇水攒手枪；有手枪→让胡萝卜变异打萝卜怪拿普通核心；有普通核心→攒 300 买步枪；步枪后→套种拿强化核心；强化核心→攒 250 买霸主种子；有霸主种子→去 Boss 地仪式；全齐→挑战霸主南瓜）。文案全部在 `Scripts/systems/TutorialDialogue.gd`，为**草案**，你可逐句改；价格/时间/数值从当前数据动态读取。
- **阿豆接管回收站**：原 `RecycleStation` 已移除。**E = 对话；F = 打开交付面板**（D-022；勾选想要卖的核心/蘑菇后确认；无货只提示不报错）。站在阿豆旁按 F 只打开交付面板（不施肥）；站在地块旁按 F 仍施肥（F 先作用于当前最近可交互对象）。蘑菇提示/toast 改为“交给阿豆”。
- **资产与默认摆位**：NPC 用 `Astronaut.glb`（Quaternius，CC0；默认 Idle 站姿、1.85m、面向出生点、不拿枪），飞船用 `Spaceship.glb`（Quaternius，CC0；4.6m、半埋倾斜做坠毁感）；默认 GuideNPC (-1.8, 0, 11.9)、CrashedShip (-5.8, 0, 13)（出生点 (0,13) 旁、原回收站一带；M4 可重摆）；碰撞在实体层（layer 1），Visual 无碰撞；资产缺失时回退灰盒占位。
- **输入**：对话打开时游戏暂停（计时/怪物停止）、鼠标可见；关闭后恢复并捕获鼠标；与商店/结算面板互斥；开场/重读都会在 NPC 头顶的「!」消失后进入“已见过”状态。
- 详见 [docs/DECISIONS.md](docs/DECISIONS.md) **D-021**（当前编号：D-019 植物改版、D-020 模型朝向、D-021 教程/NPC、D-022 物品栏/选择性交付；旧条目原文不改）。

## D-022 物品栏与选择性交付（2026-12-14，用户补充拍板）

- **Tab 查看物品栏**：随时按 Tab 打开只读物品栏（暂停 + 鼠标可见；Tab / ESC 关闭）。显示金币、种子（胡萝卜/南瓜/霸主种子）、肥料、**普通核心逐条价值**、**强化核心逐条价值**、蘑菇数量、装备（草叉/喷壶/手枪/步枪：已拥有/当前/未拥有）、核心用途提示（普通核心：步枪门槛 1 个 / 可交给阿豆出售；强化核心：霸主南瓜仪式 1 个 / 可交给阿豆出售）、可卖范围（种子/肥料/霸主种子不回收）。没有出售/使用/丢弃按钮。
- **F 打开交付面板**（阿豆旁）或对话菜单 **⑦ 交付物品**：逐条勾选普通核心/强化核心（每行显示 `价值 X 金`）；蘑菇一整行（`蘑菇 ×N · 每朵 20 金（共 T 金）`，整组全卖/不卖）；**默认全部不勾选**，可 全选 / 清空；实时显示「已选：N 项 · 合计：X 金」；按钮 取消 / 确认交付；Enter 确认、ESC 取消、Tab 关闭；确认后 toast 明细并播放回收音效，取消不改数据。没有单独的一键全卖（全卖 = 全选 → 确认）。
- **可卖范围**：普通核心 + 强化核心 + 蘑菇；种子 / 肥料 / 霸主种子不回收。没有可卖物时 F /「交付物品」不打开面板，toast「背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）」。
- **保留核心**：想留的核心不要勾选即可。**门槛消耗优先最低价值核心**：买步枪（300 金 + 1 普通核心）与霸主南瓜仪式（1 强化核心）会自动消耗你手里**价值最低**的那个（同值任取），请按此规划保留/出售；旧结算 API 仍保留（`deliver_cores_and_mushrooms` 仅测试/兼容用，F 不再调用）。
- **互斥/输入**：对话、商店、结算、物品栏任一暂停面板打开时，Tab/E/F 不会叠开另一个；物品栏关闭后恢复游戏并捕获鼠标；不影响 1–4 等快捷键。InputMap 新增 `inventory` = Tab。
- **HUD**：底部追加 `[Tab] 物品栏` 提示。
- 详见 [docs/DECISIONS.md](docs/DECISIONS.md) **D-022**（修改/取代 D-021 的“F 一键交付”及对应教程文案/测试；D-019/D-020 不变）。

## 快速开始

要求 Windows 10/11 64 位；引擎为工程内固定便携版 `tools/engine/godot.exe`（Godot 4.8.stable，不入 git）。
全部操作走 CLI，不打开 GUI 编辑器。

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                  # 自检：导入 + 主场景 60 帧 + 日志
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run                    # 开窗口试玩（首次进入自动开场）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name overview    # 截图到 Tests/_tmp/shots/（默认不自动弹教程）
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name tutorial -Tutorial  # 强制自动开场拍教程截图
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_tutorial_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/m5_inventory_test.tscn -Frames 900 -NoImport
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1                  # 导出 + 冒烟 + 打 zip（M6 实测）
```

失败先看 `logs/` 下的 `*.log` 与 `*.stdout.txt`；测试矩阵与 4.8 白名单见 [docs/TECH_SPEC.md](docs/TECH_SPEC.md)。
14 个测试：`m1_movement` / `m2_growth` / `m2_plot` / `m3_combat` / `m3_economy` / `m3_coplant` / `m3_loop` / `m4_ritual` / `m4_boss` / `m4_result` / `m5_run_flow` / `m5_tutorial` / **`m5_inventory`** / `arch_layers`。

## 操作键位

| 操作 | 按键 | 说明 |
|---|---|---|
| 移动 / 冲刺 / 跳跃 | `WASD` / `Shift` / `Space` | 走速 4.5 m/s；冲刺 ×1.6；跳高 1.2 m（含 coyote / 缓冲） |
| 交互 / 对话 / 拾取 | `E` | 与阿豆对话、种植、套种、南瓜收获、胡萝卜早收、采集蘑菇、开商店、霸主南瓜仪式 |
| 物品栏 / 交付面板 | `Tab` | 随时只读查看物品栏（Tab / ESC 关闭）；交付模式下 Tab 等同取消；打开时游戏暂停、鼠标可见 |
| 交付 / 施肥 | `F` | 最近可交互对象是阿豆 → 打开交付面板（勾选要卖的核心/蘑菇，确认后结算；无货 toast）；否则靠近作物 2m 内施肥（+15 品质，每株最多 2 次） |
| 使用工具 | 鼠标左键 | 草叉近战 / 手枪 / 步枪 / 喷壶浇水 |
| 切换种子 | `Q` | 在胡萝卜 / 南瓜种子间循环（霸主种子不参与） |
| 快捷栏 | `1` `2` `3` `4` | 草叉 / 喷壶 / 手枪 / 步枪（手枪需购买；步枪需 300 金 + 1 个普通核心） |
| 对话中继续 / 返回 / 关闭 | `E` `空格` `回车` / 左键 / `Backspace` / `ESC` | 继续 / 返回菜单 / 关闭（开场可直接 ESC 跳过）；数字键 1–8 选题或点击菜单项（7 = 交付物品） |
| 重开整局 | `R` | 死亡 / 通关后重置整局并重载关卡（不再自动弹开场对话） |
| 关闭 / 取消面板 | `ESC` | 关闭商店 / 对话 / 物品栏 / 通关结算（交付面板取消不改数据；失败面板不可关闭） |

## 核心玩法（D-019 摘要，保持不变）

- **胡萝卜**：种子 20 金；10 秒成熟（5s 发芽 + 5s 成长）→ 5 秒窗口内按 E 早收 **45 金** → 否则 5 秒异变预警 → **萝卜怪**（HP 30）；预警期仍可早收 45。
- **南瓜**：种子 30 金；15 秒成熟；**永不变异**；成熟后按 E 收获，按品质结算（基础 60 金 × 品质倍率：care 40–100 → 65–90 金）。
- **套种**：南瓜未成熟（发芽 / 成长中）时选中胡萝卜按 E 套种（消耗 1 个胡萝卜种子）→ 混种体沿用南瓜进度与照料，**不可采收**；到 15s 成熟点直接进入 5s 异变预警 → 20s 生成 **强化萝卜怪**（HP 200 / 伤害 20 / 移速 2.6），两株一起消失。
- **核心**：萝卜怪掉 **普通核心**（基础 100；步枪门槛消耗 1 个 / 可在交付面板勾选卖给阿豆）；强化萝卜怪掉 **强化核心**（基础 300；**霸主南瓜破土仪式第 3 步投喂**消耗 1 个 / 可勾选卖给阿豆）。普通与强化库存分开，不能互相顶替；步枪门槛与仪式消耗优先移除**价值最低**的核心（D-022）。
- **武器/商店**：草叉 10 伤害 / 手枪 150 金（15 伤害 / 6 发 / 只能点按）/ 步枪 300 金 + 1 个普通核心（15 伤害 / 30 发 / 可长按连发）；肥料 **10 金 / +15 品质**（每株最多 2 次）；医疗包 30 金；霸主种子 250 金（仪式还需 1 个强化核心）；蘑菇 20 金/朵（按 E 采，按 F 打开交付面板勾选卖出）。
- **BOSS**：正名 **霸主南瓜**（Pumpkin.glb，2.6m）；仪式流程：E 种霸主种子 → 喷壶浇水 → F 施肥 → E 投喂 1 个强化核心 → 5s 破土 → 两阶段战斗。

## 技术亮点

- **固定引擎版本**：`dev.ps1` / `build_exe.ps1` 每次运行先校验版本前缀 `4.8.*`，不匹配直接 FAIL/throw，避免 Steam 自动升级打断工程。
- **Headless 测试矩阵**：14 个测试全部 CLI 运行、退出码即 CI 信号；`check` + 全量测试当前 **14/14 PASS、1589 断言、0 FAIL**；4.8 环境噪声白名单化，其余任何 ERROR 一律 FAIL。
- **三层拆分（D-008）**：逻辑根 / Visual 子场景（无碰撞）/ 碰撞与锚点；逻辑只发信号，`VisualController` 驱动视觉音频；`arch_layers_test` 守卫结构、朝向、GuideNPC 契约与蘑菇交互契约。NPC / 飞船 / 普通南瓜模型均运行时 `load` + 存在性检查 + 占位回退（干净 clone 无 Assets 也能启动）。
- **CLI-only 工作流**：不依赖 GUI 编辑器；`--log-file` + `cmd /c` 文件重定向 + `APPDATA` 重定向到 `.engine_data/`；headless 自动跳过教程开场，`--shot` 默认跳过、`--tutorial` 强制，保证旧截图流程不被打断。
- **可追溯的素材与许可**：二进制素材**不进 git**（D-003），仓库只含代码 / 场景 / 数据 / 文档；第三方素材逐文件登记于 [CREDITS.md](Assets/Licenses/CREDITS.md)（只收 CC0 / 明确 CC-BY）。

## 文档与目录

| 路径 | 内容 |
|---|---|
| `docs/VS_PLAN.md` | 定位与红线、里程碑验收、M1 移植映射表、风险对策 |
| `docs/TECH_SPEC.md` | 引擎 / 目录 / 编码 / CLI 契约 / 测试矩阵 / 白名单 / 构建 |
| `docs/DECISIONS.md` | 关键决策 D-001 ~ D-022（D-019 植物；D-020 朝向；D-021 新手教程/NPC 阿豆；**D-022 物品栏与选择性交付**） |
| `docs/ASSET_LIST.md` | 素材到货状态 / 来源 / 许可 / 下载清单（含 Astronaut / Spaceship / 普通南瓜） |
| `docs/HANDOFF.md` | 现状快照（给下一位执行 AI 的交接） |
| `docs/NEXT_SESSION_PROMPT.md` | 可直接粘贴给新会话的完整启动上下文 |
| `docs/ARCH_LAYERS.md` | 三层拆分架构契约（逻辑 / Visual / 碰撞，D-008）与迁移状态 |
| `docs/ART_BIBLE.md` / `docs/ART_PIPELINE.md` | 已冻结风格（路线 B）与资产管线 / 实测数据 |
| `docs/ENVIRONMENT_SLOTS.md` | M4 环境美术插槽（用户布局用） |
| `docs/audits/` | 独立验证报告（历史）：`M0_AUDIT.md` · `M1_AUDIT.md` |
| [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md) | 第三方素材许可清单（逐文件 + 必须展示的署名，含 Astronaut/Spaceship/两条 Pumpkin） |
| `Scripts/systems/TutorialDialogue.gd` | 教程文案与动态建议（用户改文案只改这里） |
| `Scripts/ui/DialoguePanel.gd` · `Scenes/UI/DialoguePanel.tscn` | 教程对话框（开场/菜单/主题页/暂停/输入；菜单 ⑦交付物品） |
| `Scripts/ui/InventoryPanel.gd` · `Scenes/UI/InventoryPanel.tscn` | 物品栏（Tab 只读查看）与交付模式（逐条勾选核心/蘑菇；D-022） |
| `Scripts/world/GuideNPC.gd` · `Scenes/Props/GuideNPC.tscn` | NPC 阿豆（E 对话 / F 打开交付面板 / 头顶「!」/ 自动开场） |
| `Scenes/Props/CrashedShip.tscn` · `Scenes/Props/Visual/GuideNPCVisual.tscn` | 坠毁飞船 / 阿豆视觉（运行时加载模型 + 占位回退） |
| `Scenes/` `Scripts/` `Resources/` | 场景、GDScript、作物数据 `.tres`（`carrot.tres` / `pumpkin.tres`） |
| `Assets/` | 美术 / 音频 / 许可；二进制仅本地保留（D-003），`_inbox/` 为原始素材包 |
| `Tests/` | 14 个 headless 测试；`Tests/_tmp/` 为临时输出（gitignore） |
| `tools/` | `dev.ps1` / `build_exe.ps1` / 固定引擎 / 图标与探针脚本 |
| `docs/images/` | 验收截图（`m3_d022_*.png` 为 D-022 物品栏/交付证据；`m3_d021_*.png` 为 D-021 教程/NPC 证据；`m3_d019_*.png` 为植物改版证据） |

## 许可与致谢

- **第三方素材**（详见 [CREDITS.md](Assets/Licenses/CREDITS.md)）：
  - CC-BY 3.0（必须署名）：Carrot（Poly by Google）、Assault Rifle（Zsky）、Pitchfork（Poly by Google）、Water Can（Zoe XR）；
  - Public domain / CC0（礼节性署名）：Pistol（Quaternius）、Carrot Character（Polygonal Mind）、Pumpkin（CreativeTrio，霸主南瓜）、Pumpkin（Quaternius，普通南瓜）、**Astronaut（Quaternius，阿豆）**、**Spaceship（Quaternius，瓜豆号）**；Kenney Particle Pack / Voiceover Pack: Fighter（CC0）。
- **源码许可**：待定（作品集展示用途，确定后补充）。
- **引擎**：Godot Engine 4.8（MIT）；引擎本体与导出模板不随仓库分发。
