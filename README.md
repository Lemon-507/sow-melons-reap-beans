# Sow Melons, Reap Beans!

> 第一人称 3D「种瓜得豆」单关垂直切片：飞船坠毁在陌生星球，和 NPC 阿豆一起种地、打怪、收集能源，最后带着能源回家。  
> Godot 4.8 · GDScript · Windows x64 · 单机单关 · 有存档（3 手动 + 1 自动）· 无音乐

本目录是**紧凑复刻工程**（与旧仓库 `D:\GameDev\sow-melons-reap-beans` 分离，旧仓库只读封存）。在完整复刻 D-037 的基础上，加入**存档系统**与 **Kenney Nature Kit 环境套件**（新游戏不再白模）。设计规格被压缩成少量可执行文档，复用旧工程本地的全部 `Assets` 与已就位的 Nature Kit，不复制旧文档、旧测试和日志。

## 从这里开始

- **一键生成游戏的提示词**：[PROMPT.md](PROMPT.md)
- **玩法规则与数值**：[SPEC.md](SPEC.md)
- **界面/关卡/视觉/素材映射**：[PRESENTATION.md](PRESENTATION.md)
- **逐字文案**：[TEXTS.md](TEXTS.md)
- **验收清单与测试要求**：[ACCEPTANCE.md](ACCEPTANCE.md)
- **给 AI 协作者/后续会话的规则**：[AGENTS.md](AGENTS.md)
- **参考画面**：`docs/reference/*.png`（旧版 UI/玩法界面，环境已改为 Nature Kit）与 `docs/reference/kenney_nature_kit_sample.png`、`kenney_nature_kit_preview.png`（环境风格）

## 玩法闭环

采蘑菇 → 在阿豆旁按 F 出售换金 → 到自动售货机买草叉、喷壶、种子、武器 → 种植/浇水/施肥/套种 → 打变异怪拿核心 → 基础核心解锁南瓜种子、强化核心解锁霸主种子 → 完成霸主南瓜养育仪式 → 击败两阶段霸主南瓜 → 拾取霸主核心并交回阿豆通关。失败或通关后按 R 重开整局。

- **5 格物品栏**：没有背包，每格 1 件，不堆叠；`E` 交互/拾取/收获，鼠标左键使用选中物品，`Q` 丢弃，`F` 在阿豆旁交付。
- **种植**：胡萝卜成熟后不收割会异变；南瓜未成熟时可套种胡萝卜，长出强化萝卜怪；缺水或有虫害时成长暂停；每株作物只能施肥 1 次，最终售价或核心价值 +30。
- **战斗**：草叉近战、手枪点射、步枪连发；对手包括害虫、萝卜怪、强化萝卜怪和两阶段霸主南瓜。
- **自动售货机**：9 件商品，可重复购买；核心解锁南瓜/霸主种子，步枪消耗 1 个基础核心。
- **音效（新增）**：脚步声（冲刺时节奏 ×1.25）、种植作物、草叉攻击、浇水/施肥、与阿豆对话、开启自动售货机，以及 Boss 出现/地刺/冲撞/孢子/震地音效；全部走 SFX 总线，受设置里的音效音量控制。
- **存档系统（新增）**：ESC 暂停菜单点“存档”可随时保存完整游玩进度；共 **3 个手动存档槽 + 1 个自动存档槽**。每次成功种植/套种/种下霸主种子、以及霸主被实际召唤时自动覆盖自动槽；主菜单与死亡面板都可读取现有存档；死亡后可选择“重新开始”或“从存档开始”。
- **环境套件（新增）**：Level01 使用 **Kenney Nature Kit 2.1**（CC0，329 个 GLB 已复制到 `Assets/Models/Environment/NatureKit/`）替换白模；保持原碰撞/布局/平台高度/交互与 Boss 震地判定不变，Kit 装饰不加碰撞。
- **游戏外壳**：主菜单（新增“读取存档”）、暂停（新增“存档”）、三档音量与全屏设置、操作说明、制作名单（22 条署名）、失败面板的重新开始/从存档开始。

## 操作

| 按键 | 动作 |
| --- | --- |
| `WASD` / `Shift` / `Space` | 移动 / 冲刺 / 跳跃 |
| 鼠标 | 视角 |
| `E` | 与阿豆对话、打开自动售货机、拾取、收获 |
| 鼠标左键 | 使用当前选中的物品 |
| `1`–`5` / `Q` | 选择物品栏槽位 / 丢弃当前物品 |
| `F` | 在阿豆身旁交付当前物品 |
| `ESC` | 暂停 / 关闭面板 |
| `R` | 失败或通关后重开 |
| `F3` | 显示调试信息 |

## 开发

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check    # headless 导入 + 主场景自检
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run      # 开窗口试玩
powershell -ExecutionPolicy Bypass -File tools/test_all.ps1     # 6 个验收测试
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1    # 导出 Windows zip 到 dist/
```

- 需要 Godot **4.8**；本机引擎位于 `tools/engine/godot.exe`（与旧工程相同，gitignore）。
- **文档极简规则**：规格改 `SPEC.md` / `TEXTS.md` / `ACCEPTANCE.md`；历史交给 `git log`；不要新增 HANDOFF / DECISIONS / 审计或日志入库。详见 [AGENTS.md](AGENTS.md)。

## 素材、许可与致谢

- **项目源码**：Copyright © 2026 Lemon-507，**All rights reserved**（非开源，作品集展示用；详见 [LICENSE](LICENSE)）。
- **第三方素材**：CC0 / CC-BY 3.0。逐文件来源与许可见 [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md)；游戏内「制作名单」必须展示全部 **22 条**署名。CC-BY 必须署名素材：Carrot、Pitchfork、Gem、Antler、Ladybug（Poly by Google）；Water Can（Zoe XR）；Assault Rifle、Jewel（Zsky）；Mushrooms（Danni Bittman）；Vending Machine（J-Toastie）。环境套件：**Nature Kit by Kenney (www.kenney.nl) — CC0 1.0 — https://kenney.nl/assets/nature-kit**；新增音效：**Impact Sounds (1.0) & Sci-Fi Sounds (1.0) by Kenney (www.kenney.nl) — CC0 1.0**（许可文本分别在 `Assets/Licenses/KenneyNatureKit-License.txt`、`KenneyImpactSounds-License.txt`、`KenneySciFiSounds-License.txt`）。
- **Godot Engine**：MIT，见 [GODOT_LICENSE.txt](GODOT_LICENSE.txt)。
- 与旧工程一致，`Assets` 二进制、引擎和构建产物不入 git（只保留本地文件与 CREDITS）；`tools/gen_placeholder_audio.py` 可重建 3 个自有占位音效。
