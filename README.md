# Sow Melons, Reap Beans!

> 第一人称 3D「种瓜得豆」垂直切片：飞船坠毁在陌生星球，和 NPC 阿豆一起种地、打怪、收集能源，最后带着能源回家。
>
> **Godot 4.8 · GDScript · Windows x64**

[**下载 v1.0.1-demo**](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.1-demo) · [查看详细设计文档](docs/)

![玩法演示](docs/images/m6_gameplay.gif)

## 试玩

1. 在 [v1.0.1-demo Release](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.1-demo) 下载 `SowMelons-win64-v1.0.1-demo.zip`。
2. 解压后双击 `SowMelons.exe`。
3. 环境：Windows 10/11 64 位，支持 Direct3D 12 的显卡驱动。

- 这是作品集用**单关垂直切片**：拥有完整的一局玩法闭环，但规模只有 1 张地图、1 套美术、4 个占位音效（无音乐）、无局内存档。
- 更新内容见 [v1.0.1-demo 发布说明](docs/RELEASE_NOTES_v1.0.1-demo.md)；旧版 [v1.0.0-demo](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.0-demo) 保留。

## 怎么玩

**采蘑菇 → 卖给阿豆 → 自动售货机买草叉、喷壶、种子、武器 → 种植 / 浇水 / 施肥 / 套种 → 收获、打变异怪拿核心 → 解锁南瓜与霸主种子 → 激活并击败霸主南瓜 → 把霸主核心交给阿豆通关。**

- **5 格物品栏**：没有背包，每格 1 件，最多带 5 样东西；`E` 拾取/收获，鼠标左键使用，`Q` 丢弃，`F` 在阿豆旁交付。
- **种植**：胡萝卜成熟后不收割会异变；南瓜未成熟时可以套种胡萝卜，长出强化萝卜怪；成长阶段缺水或有虫害会暂停；每株作物只能施肥 1 次，最终售价或核心价值 +30。
- **战斗**：草叉近战、手枪点射、步枪连发；对手包括害虫、萝卜怪、强化萝卜怪和两阶段霸主南瓜。
- **自动售货机**：9 件商品；基础核心解锁南瓜种子，强化核心解锁霸主种子；步枪需要消耗 1 个基础核心。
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

## 画面

| | |
| --- | --- |
| ![主菜单](docs/images/m5_d029_main_menu.png) | ![阿豆对话](docs/images/m5_d031_dialogue_g0.png) |
| ![自动售货机](docs/images/m5_d033_shop_texts.png) | ![霸主南瓜震地预警](docs/images/m5_d030_quake_warning.png) |

## 开发

需要 **Godot 4.8**。仓库不分发引擎二进制与美术/音频素材，模型缺失时游戏会自动回退占位；直接试玩请使用 Release 包。

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check    # headless 自检
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 run      # 打开主菜单试玩
powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1    # 导出 Windows zip 到 dist/
```

- **架构**：逻辑 / 视觉 / 碰撞三层拆分；GLB 模型运行时加载，缺失时自动回退占位。
- **测试**：v1.0.1-demo 基线为 15 个 headless 测试、10,011 条断言、0 FAIL。
- **工作流**：全 CLI 驱动（`check` / `run` / `shot`），不依赖打开编辑器；`--shot` 用于截图验证。

## 文档

- [设计决策与完整开发历史](docs/DECISIONS.md)
- [技术规格与测试矩阵](docs/TECH_SPEC.md)
- [三层架构约定](docs/ARCH_LAYERS.md)
- [素材来源与许可清单](Assets/Licenses/CREDITS.md)

## 许可与致谢

- **项目源码**：Copyright © 2026 Lemon-507，**All rights reserved**（非开源）。仓库公开仅用于作品集展示，不授权复制、修改、发布、再分发、再许可或商用；详见 [LICENSE](LICENSE)。
- **第三方素材**：CC0 / CC-BY 3.0。逐文件来源与许可见 [CREDITS.md](Assets/Licenses/CREDITS.md)；游戏内「制作名单」完整展示**当前制作名单 20 条**，即该文件的**全部 20 条必须展示署名**。
- **Godot Engine**：MIT，见 [GODOT_LICENSE.txt](GODOT_LICENSE.txt)。

CC-BY 3.0 素材（必须署名）：Carrot、Pitchfork、Gem、Antler（Poly by Google，地刺）；Water Can（Zoe XR）；Assault Rifle、Jewel（Zsky）；Mushrooms（Danni Bittman）；Vending Machine（J-Toastie）；Ladybug（Poly by Google，害虫）。

<details>
<summary>展开全部 20 条必须展示的署名</summary>

> First Aid Kit by Quaternius via Poly Pizza — https://poly.pizza/m/wP00rePSRD（Public domain / CC0；医疗包）
>
> Bag Open by Quaternius via Poly Pizza — https://poly.pizza/m/rJuZexcuhU（Public domain / CC0；肥料）
>
> Pistol by Quaternius via Poly Pizza — https://poly.pizza/m/J3i9KDQ3kt（Public domain / CC0）
>
> Carrot by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/3oFkNid6ofx
>
> Carrot Character by Polygonal Mind via Poly Pizza — https://poly.pizza/m/iLXK3xuc0y（Public domain / CC0）
>
> Pumpkin by CreativeTrio via Poly Pizza — https://poly.pizza/m/XYPzyxSw3c（Public domain / CC0；霸主南瓜）
>
> Pumpkin by Quaternius via Poly Pizza — https://poly.pizza/m/bvLvqnU1jX（Public domain / CC0；普通南瓜）
>
> Astronaut by Quaternius via Poly Pizza — https://poly.pizza/m/zbtPq4dOJL（Public domain / CC0；NPC「阿豆」）
>
> Spaceship by Quaternius via Poly Pizza — https://poly.pizza/m/Jqfed124pQ（Public domain / CC0；坠毁货船「瓜豆号」）
>
> Water Can by Zoe XR [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/7EfDXOcziyF
>
> Assault Rifle by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/XGeBGFQxYg
>
> Pitchfork by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/edEe1ygZiHf
>
> Particle Pack (1.1) & Voiceover Pack: Fighter by Kenney Vleugels (Kenney.nl) — CC0 1.0 —
> https://kenney.nl/assets/particle-pack · https://kenney.nl/assets/voiceover-pack-fighter
>
> Gem by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/09p9-Mnp4Sc)
>
> Jewel by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/KfOELiDp7l)
>
> Mushrooms by Danni Bittman [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/f35tumnmt3N)
>
> Gem Green by Quaternius (https://poly.pizza/m/kbgiCMzdxg)（Public domain / CC0；强化核心）
>
> Vending Machine by J-Toastie [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/ZhziWexNWk)
>
> Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/bZJwq9J1glX)
>
> Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)

</details>
