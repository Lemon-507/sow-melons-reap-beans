# Sow Melons, Reap Beans!

> 第一人称 3D「种瓜得豆」单关垂直切片：飞船坠毁在陌生星球，你和 NPC 阿豆一起种地、打怪、收集能源，最后带着能源回家。  
> Godot 4.8 · GDScript · Windows x64 · 单机单关 · 有存档（3 个手动档 + 1 个自动档）

[**下载 v1.1.1-demo（Windows x64）**](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.1.1-demo)

## 怎么玩

采蘑菇 → 在阿豆旁按 `F` 卖掉换金币 → 到自动售货机买工具、种子与武器 → 在田里种植、浇水、施肥、套种 → 处理害虫，等作物变异后击败怪物拿核心 → 用核心解锁新种子 → 在霸主南瓜地种下霸主种子，再按顺序浇水、施肥、投喂强化核心 → 击败两阶段的霸主南瓜 → 把霸主核心带回阿豆通关。

一局包含完整的成长闭环，失败或通关后按 `R` 重开整局。

## 玩法特色

### 五格物品栏

没有背包，只有屏幕下方的 5 个实体物品格，每格 1 件、不叠加。拾取、购买、收获、种植、使用和丢弃都要在这 5 格之间做取舍；种子用完后格位才会空出来。

### 种植与变异

- 胡萝卜 10 秒成熟；成熟后不收，会进入异变预警，最终变成**萝卜怪**。成熟/预警期间可以提前按 `E` 收割换钱，也可以赌一把击杀怪物拿核心。
- 南瓜本身不会变异；在南瓜未成熟时，可以把胡萝卜种子套种到同一块地里，最终长出更危险的**强化萝卜怪**。
- 作物成长需要浇水（缺水会暂停）、不能有害虫（有害虫也会暂停）；每株作物最多施肥 1 次，最终收获价或掉落核心价值 `+30`。
- 普通地块的怪物被击败后会掉落核心；核心要自己按 `E` 拾取，不会自动入包。

### 战斗

- **草叉**：近战，距离短但不需要弹药。
- **手枪**：单发点射，每次 1 颗子弹。
- **步枪**：按住左键连发；在自动售货机购买时需要消耗 1 个基础核心。 
- 对手包括害虫、萝卜怪、强化萝卜怪和霸主南瓜。霸主南瓜有两个阶段：一阶段会冲撞和放地刺，二阶段会召唤强化萝卜怪、喷孢子弹幕，还会高高跃起砸地——震地时只有站上高台才安全。

### 自动售货机与成长

自动售货机共有 9 件商品，可重复购买：

- 草叉、喷壶、肥料：20 / 20 / 10 金，开局就能买。
- 胡萝卜种子 20 金；南瓜种子 30 金，拿到过基础核心后解锁。
- 手枪 150 金；步枪 300 金，购买时额外消耗 1 个基础核心。
- 医疗包 30 金，回复 50 点生命。
- 霸主种子 250 金，拿到过强化核心后解锁。

金币只来自把作物、蘑菇和核心交给阿豆；卖出核心不会撤销已经解锁的种子。草叉、喷壶、枪械、种子与肥料都是占用物品栏格子的独立物品。

### 阿豆与引导

阿豆会随着你的进度分阶段给出提示：落地求生、变异与套种、霸主计划、通关后。按 `E` 对话翻页，头顶的 `!` 会提示还有新内容；靠近后按 `F` 把选中的物品交给阿豆换金币。

### 存档

暂停菜单可以直接保存当前进度：

- **3 个手动存档槽 + 1 个自动存档槽**；手动槽可保存、读取或覆盖。
- 每次成功种植（含套种、种下霸主种子）和霸主南瓜真正出现时，自动槽会自动更新。
- 主菜单可以读取存档；死亡后可以选择“重新开始”或“从存档开始”。
- 存档包含完整单局状态：物品栏、作物与生长进度、怪物、掉落物、Boss 战状态等，读档后继续当前进度。

### 画面与声音

- 关卡使用 Kenney Nature Kit 的低模草地、树林、岩石、岩壁、路径与营地布置，不再是白盒场景。
- 有脚步、种植、草叉、浇水/施肥、阿豆对话、售货机以及 Boss 出现、冲撞、地刺、孢子、震地等音效；无音乐。

## 操作

| 按键 | 动作 |
| --- | --- |
| `W` `A` `S` `D` | 移动 |
| 鼠标 | 视角 |
| `Shift` | 冲刺 |
| `Space` | 跳跃 |
| `E` | 交互、对话、拾取、收获 |
| 鼠标左键 | 使用当前选中的物品 |
| `1`–`5` | 选择物品栏槽位 |
| `Q` | 丢弃选中物品 |
| `F` | 在阿豆身旁交付选中物品 |
| `ESC` | 暂停 / 关闭面板 |
| `R` | 失败或通关后重开整局 |
| `F3` | 显示调试信息 |

## 下载与运行

- [v1.1.1-demo Release](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.1.1-demo)
- [直接下载 `SowMelons-win64-v1.1.1-demo.zip`](https://github.com/Lemon-507/sow-melons-reap-beans/releases/download/v1.1.1-demo/SowMelons-win64-v1.1.1-demo.zip)

解压后双击 `SowMelons.exe` 即可游玩。需要 Windows 10/11 64 位，以及支持 Direct3D 12 的显卡驱动。首次启动如遇到 SmartScreen 提示，可选择“更多信息 → 仍要运行”。

仓库只保存代码、文档与许可文件；模型、音频、引擎与完整发布包不放进 Git，请直接使用上面的 Release。

## 开发

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check    # headless 导入 + 主场景自检
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run      # 打开游戏窗口试玩
powershell -ExecutionPolicy Bypass -File tools/test_all.ps1     # 6 个验收测试
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1 -Version 1.1.1-demo
```

详细规则见 [SPEC.md](SPEC.md)、[PRESENTATION.md](PRESENTATION.md)、[TEXTS.md](TEXTS.md)，测试验收见 [ACCEPTANCE.md](ACCEPTANCE.md)。需要 Godot 4.8。

## 许可与致谢

- **项目源码**：Copyright © 2026 Lemon-507，**All rights reserved**。仓库公开仅用于作品集展示，未经授权不得复制、修改或再分发；详见 [LICENSE](LICENSE)。
- **第三方素材**：完整来源、逐项许可与 22 条素材署名见 [Assets/Licenses/CREDITS.md](Assets/Licenses/CREDITS.md) 以及游戏内「制作名单」。CC-BY 3.0 署名：Carrot、Pitchfork、Gem、Antler、Ladybug（Poly by Google）；Water Can（Zoe XR）；Assault Rifle、Jewel（Zsky）；Mushrooms（Danni Bittman）；Vending Machine（J-Toastie）。环境与音效：Nature Kit、Impact Sounds、Sci-Fi Sounds by Kenney（CC0 1.0）。
- **Godot Engine**：MIT，见 [GODOT_LICENSE.txt](GODOT_LICENSE.txt)。

## 版本历史

- **v1.1.1-demo**（当前）：修复采收后作物模型残留；补充施肥胡萝卜 75 金价格提示测试。
- [**v1.1.0-demo**](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.1.0-demo)：完整复刻并加入存档、Nature Kit 场景与交互音效，修复模型朝向、受击反馈和霸主核心落地。
- [**v1.0.1-demo**](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.1-demo)：提示价与源码许可修复。
- [**v1.0.0-demo**](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.0-demo)：首个公开演示版。
