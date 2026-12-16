# Sow Melons, Reap Beans! — v1.0.1-demo

> 2026-12-16 · Windows x86_64 · Godot 4.8.stable
>
> 补丁更新：源码许可定为 **All rights reserved**，并修复已施肥胡萝卜的成熟 / 异变预警提示价。玩法、数值、关卡、UI、素材与 Credits 相对 `v1.0.0-demo` 不变。

## 下载与运行

- 解压 `SowMelons-win64-v1.0.1-demo.zip`，双击 `SowMelons.exe` 即可游玩。
- 需要 Windows 10/11 64 位，以及支持 Direct3D 12 的显卡驱动（Forward+ 渲染器）。
- 随包提供 `PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.0.1-demo.md`、`LICENSE`、`GODOT_LICENSE.txt` 与 `Assets/Licenses/CREDITS.md`。完整图文说明和开发记录见 GitHub 仓库。

## 本版变更（相对 v1.0.0-demo）

- **源码许可**：项目原创源码、场景、脚本、工具与文档采用 **All rights reserved**（非开源许可，Copyright © 2026 Lemon-507）；根目录新增 `LICENSE` 并随包提供。第三方素材仍按 `Assets/Licenses/CREDITS.md` 各自许可，Godot 引擎仍按 `GODOT_LICENSE.txt` 的 MIT 许可。
- **提示价修复**：已施肥胡萝卜在成熟与异变预警时的提示现显示最终收获价 **75 金**，与 E 收获实际结算一致；未施肥胡萝卜仍显示 **45 金**。只修复提示显示，收获与核心结算规则不变。
- **未改项**：玩法、数值、关卡布局、HUD 布局、商店文本、阿豆台词、素材、Credits、音频与测试文件数量均不变。

## 这是什么

一关制的作品集 / 求职展示用垂直切片：与坠毁飞船旁的 NPC「阿豆」对话，采集蘑菇换金币，在自动售货机购买工具、种子与武器，种植胡萝卜和南瓜、浇水施肥、对抗害虫与变异萝卜怪，最终养育并击败霸主南瓜、交付霸主核心通关。

## 主要内容

- 1 关完整核心循环：蘑菇采集 → 交付 → 自动售货机 9 项商品 → 5 格物品栏 → 胡萝卜 / 南瓜 / 套种 → 害虫与核心 → 霸主南瓜 → 通关结算。
- 5 组 16 句阿豆阶段对话（4/5/3/3/1），带自动触发、气泡翻页与任务引导。
- 2 种变异萝卜怪、2 阶段霸主南瓜 Boss 战，以及闪避震地 / 地刺 / 孢子弹幕等招式。
- 15 个可持有 item_id、3 个种子、9 项商品、20 条必须展示的第三方素材署名（游戏内可直接查看制作名单）。
- 游戏外壳：主菜单、暂停菜单、音量 / 全屏设置、操作说明、制作名单。

## 操作

| 操作 | 按键 |
|---|---|
| 移动 | W / A / S / D |
| 视角 | 鼠标 |
| 冲刺 | Shift |
| 跳跃 | Space |
| 交互 / 拾取 / 收获 | E |
| 使用选中物品 | 鼠标左键 |
| 选择物品栏 | 1–5 |
| 丢弃选中物品 | Q |
| 交付选中物品 | F（靠近阿豆） |
| 暂停 / 关闭面板 | ESC |
| 重开整局（失败 / 通关后） | R |
| 调试信息 | F3 |

## 当前版本的范围说明

- 单关垂直切片，不含其它关卡、存档 / 自动保留或联机。
- 音频使用 4 个占位 SFX 作为最终版本，不含音乐（Music 总线留空）。
- NPC 使用静态站姿，不含 NPC 动画；新手流程不主动提示购买喷壶。
- 环境套件、HDRI 等新美术素材按 D-028 永久取消；D-030 Antler 与 D-032 Ladybug 是用户提供并明确授权的例外。
- 源码许可为 All rights reserved；仓库公开仅用于作品集展示，公开可见不等于获准复制、修改、分发或商用。

## 许可与致谢

- 项目原创源码、场景、脚本、工具与文档：**All rights reserved**，Copyright © 2026 Lemon-507；完整条款见随包 `LICENSE`。
- 第三方素材许可与逐件来源见随包 `Assets/Licenses/CREDITS.md`；游戏内「制作名单」显示全部 20 条必须展示署名。
- 游戏引擎：Godot Engine 4.8（MIT）；见随包 `GODOT_LICENSE.txt`。
- 完整说明见随包 `README.md` 与 GitHub 仓库。

## 验证记录

- `tools/dev.ps1 check`：PASS（0 project errors）。
- 15/15 headless 测试通过、10011 断言 / 0 FAIL。
- `tools/build_exe.ps1`：headless 导入 / 导出、窗口冒烟实拍与 zip 打包通过（日志仅证书白名单噪声，0 工程错误）。
- 发布 zip 含 7 个条目：`SowMelons.exe`、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.0.1-demo.md`、`LICENSE`、`GODOT_LICENSE.txt`、`Assets/Licenses/CREDITS.md`。
- 独立目录解压后使用独立 APPDATA 启动：1280×720 与 1920×1080 均进入主菜单 / Level01，资源加载正常；日志 0 条非白名单错误。
- 既有 `v1.0.0-demo` 的标签与 Release 资产保持原样。
