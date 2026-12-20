# Sow Melons, Reap Beans! — v1.1.1-demo

> 2026-12-20 · Windows x86_64 · Godot 4.8.stable  
> 小版本修复：采收后作物模型立即消失。玩法、数值与素材相对 `v1.1.0-demo` 不变。

## 下载与运行

- 解压 `SowMelons-win64-v1.1.1-demo.zip`，双击 `SowMelons.exe` 即可游玩。
- 需要 Windows 10/11 64 位，以及支持 Direct3D 12 的显卡驱动（Forward+ 渲染器）。
- 首次启动如遇 SmartScreen 提示，可选择“更多信息 → 仍要运行”。
- 随包提供 `PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.1.1-demo.md`、`LICENSE`、`GODOT_LICENSE.txt` 与 `Assets/Licenses/CREDITS.md`。

## 本版修复

- **采收后模型残留**：胡萝卜或南瓜按 `E` 采收后，作物模型现在会立即从地块上移除，不再等到下一株作物种下时才消失。
- **读档清理**：读取一个空地地块的存档时，也会清掉该地块上残留的旧作物模型。
- **价格提示复核**：施肥后的胡萝卜在成熟与异变预警提示、采收提示以及放入物品栏后的价值均为 **75 金**；核对后未发现需要修改的价格文案，已补充自动测试锁定这些文本。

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

## 范围说明

- 单关垂直切片，无音乐、无联机。
- 仓库不保存模型、音频、引擎和完整发布包，分发包以 GitHub Release 的 zip 为准。
- 项目原创源码、场景、脚本、工具与文档为 **All rights reserved**，Copyright © 2026 Lemon-507；详见随包 `LICENSE`。
- 第三方素材许可与 22 条署名见随包 `Assets/Licenses/CREDITS.md` 和游戏内「制作名单」；Godot Engine 为 MIT 许可。

## 验证记录

- `tools/dev.ps1 check`：通过，0 个工程错误。
- `tools/test_all.ps1`：6/6 测试通过；`test_farming` 新增采收清模型、读档清模型与施肥胡萝卜提示断言。
- `tools/build_exe.ps1`：headless 导入、Windows 导出、窗口冒烟测试与 zip 打包通过。
- `v1.1.0-demo` 及其更早版本的标签与 Release 保持不变。
