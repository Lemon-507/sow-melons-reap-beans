# Sow Melons, Reap Beans!

> 第一人称 3D「种瓜得豆」单关垂直切片：飞船坠毁在陌生星球，和 NPC 阿豆一起种地、打怪、收集能源，最后带着能源回家。  
> Godot 4.8 · GDScript · Windows x64 · 单机单关 · 无存档/无音乐

本目录是**紧凑复刻工程**（与旧仓库 `D:\GameDev\sow-melons-reap-beans` 分离，旧仓库只读封存）。设计规格被压缩成少量可执行文档，复用旧工程本地的全部 `Assets`，不复制旧文档、旧测试和日志。

## 从这里开始

- **一键生成游戏的提示词**：[PROMPT.md](PROMPT.md)
- **玩法规则与数值**：[SPEC.md](SPEC.md)
- **界面/关卡/视觉/素材映射**：[PRESENTATION.md](PRESENTATION.md)
- **逐字文案**：[TEXTS.md](TEXTS.md)
- **验收清单与测试要求**：[ACCEPTANCE.md](ACCEPTANCE.md)
- **给 AI 协作者/后续会话的规则**：[AGENTS.md](AGENTS.md)
- **当前版本参考画面**：`docs/reference/*.png`

## 玩法闭环

采蘑菇 → 在阿豆旁按 F 出售换金 → 到自动售货机买草叉、喷壶、种子、武器 → 种植/浇水/施肥/套种 → 打变异怪拿核心 → 基础核心解锁南瓜种子、强化核心解锁霸主种子 → 完成霸主南瓜养育仪式 → 击败两阶段霸主南瓜 → 拾取霸主核心并交回阿豆通关。失败或通关后按 R 重开整局。

- **5 格物品栏**：没有背包，每格 1 件，不堆叠；`E` 交互/拾取/收获，鼠标左键使用选中物品，`Q` 丢弃，`F` 在阿豆旁交付。
- **种植**：胡萝卜成熟后不收割会异变；南瓜未成熟时可套种胡萝卜，长出强化萝卜怪；缺水或有虫害时成长暂停；每株作物只能施肥 1 次，最终售价或核心价值 +30。
- **战斗**：草叉近战、手枪点射、步枪连发；对手包括害虫、萝卜怪、强化萝卜怪和两阶段霸主南瓜。
- **自动售货机**：9 件商品，可重复购买；核心解锁南瓜/霸主种子，步枪消耗 1 个基础核心。
- **游戏外壳**：主菜单、暂停、三档音量与全屏设置、操作说明、制作名单。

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
powershell -ExecutionPolicy Bypass -File tools/test_all.ps1     # 5 个验收测试
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1    # 导出 Windows zip 到 dist/
```

- 需要 Godot **4.8**；本机引擎位于 `tools/engine/godot.exe`（与旧工程相同，gitignore）。
- **文档极简规则**：规格改 `SPEC.md` / `TEXTS.md` / `ACCEPTANCE.md`；历史交给 `git log`；不要新增 HANDOFF / DECISIONS / 审计或日志入库。详见 [AGENTS.md](AGENTS.md)。

## 素材、许可与致谢

- **项目源码**：Copyright © 2026 Lemon-507，**All rights reserved**（非开源，作品集展示用；详见 [LICENSE](LICENSE)）。
- **第三方素材**：CC0 / CC-BY 3.0。逐文件来源与许可见 [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md)；游戏内「制作名单」必须展示全部 20 条署名。CC-BY 必须署名素材：Carrot、Pitchfork、Gem、Antler、Ladybug（Poly by Google）；Water Can（Zoe XR）；Assault Rifle、Jewel（Zsky）；Mushrooms（Danni Bittman）；Vending Machine（J-Toastie）。
- **Godot Engine**：MIT，见 [GODOT_LICENSE.txt](GODOT_LICENSE.txt)。
- 与旧工程一致，`Assets` 二进制、引擎和构建产物不入 git（只保留本地文件与 CREDITS）；`tools/gen_placeholder_audio.py` 可重建 3 个自有占位音效。
