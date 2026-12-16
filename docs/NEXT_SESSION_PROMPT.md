# 新会话启动提示词（直接复制粘贴给下一个会话）

> 项目：**Sow Melons, Reap Beans!** — 作品集/求职展示用 1 关垂直切片（Godot 4.8，Windows，单关）。
> 工作区（唯一可写根）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`。
> 更新：2026-12-16（D-034 后）。**当前版本 `v1.0.0-demo` 已打包并发布到 GitHub**，M5 按缩减范围收口，M6 完成；下一条决策编号是 **D-035**，等待用户给任务。
> 工作方式：全部走 CLI，**不打开 GUI 编辑器**；`docs/audits/*` 与 `docs/DECISIONS.md` D-001~D-033 旧条目原文不改；历史截图不重拍。

## 当前结论（先读）

- **D-034 已完成**：M5 缩减范围收口（4 个占位 SFX 为最终音频、无音乐；不补喷壶购买提示；跳过 NPC 动画）；M6 打包、GIF/截图、README、本地提交、`main`/标签推送与 GitHub Release 全部完成。
- **发布**：[v1.0.0-demo GitHub Release](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.0-demo)；zip：`dist/SowMelons-win64-v1.0.0-demo.zip`。发布包含 `SowMelons.exe`、`PLAY.txt`、`README.md`、`RELEASE_NOTES_v1.0.0-demo.md`、`Assets/Licenses/CREDITS.md`、`GODOT_LICENSE.txt`；源码许可仍待定，**不要擅自添加项目源码许可**。
- **用户硬约束**：D-001~D-033 的历史决策/旧审计/旧截图不改；不重开 D-028 的素材导入限制（D-030 Antler、D-032 Ladybug 是已批准的单项例外）；测试文件仍为 15 个，不增删文件；不擅自改玩法/数值/内容/关卡布局/HUD 布局/许可；任何新 push、改标签、重做 Release 都需要用户明确授权。
- **未决事项（需用户决定，不要在未授权时自行修）**：源码许可文字；D-033 遗留的已施肥胡萝卜成熟提示仍显示基础价 45 金（实际 E 收获为 75 金）；以后是否补正式音频、NPC 动画、自动保留按钮等（当前均不纳入本版）。

## 当前基线

- `powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`：**PASS（0 project errors，1 条证书白名单噪声）**。
- 全量 15 测试：**15/15 PASS、断言 10005、0 FAIL**（D-033 后基线，D-034 仅更新文档扫描历史标记，断言数不变）：m1=16、m2_growth=198、m2_plot=303、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993。
- **D-033 真实窗口探针**（不入 git）`Tests/_tmp/d033_probe`：1280×720 与 1920×1080 各 **156 checks / 0 failed**；D-032 回归 118×2、D-031 回归 134×2、D-030 回归 242×2。日志仅证书白名单噪声、0 SCRIPT ERROR。
- **D-034 M6 素材**：`docs/images/m6_gameplay.gif`（960×540、33.9 秒、循环；真实 MainMenu/Level01 画面，临时探针录制），README 顶部另有 6 张展示截图（主菜单、阿豆阶段对话、成长水肥/112 金南瓜、自动售货机、霸主南瓜震地、制作名单 20 条）。
- **D-034 打包修正**：`export_presets.cfg` 排除 `build/*,dist/*,logs/*,tools/*,Tests/*,docs/*,_inbox/*`；`tools/build_exe.ps1` 的 zip 包含 exe + `PLAY.txt` + README + Release Notes + `GODOT_LICENSE.txt` + `Assets/Licenses/CREDITS.md`。任何改动打包脚本后都要重新跑完整构建并检查 zip 清单。
- 常用命令：
  - 检查：`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`。
  - 单个测试：`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport`。
  - 完整构建：`powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1`（导出 + 冒烟 + zip）。
  - 工程细节、DevTools 参数、历史探针命令与构建白名单见 `docs/TECH_SPEC.md` §8–§10；全部可运行证据与现状见 `docs/HANDOFF.md`。

## 当前游戏现状（不要凭记忆改）

- 单关闭环：蘑菇采集 → F 交付换金币 → 自动售货机 9 项 → 5 格物品栏 → 胡萝卜 / 南瓜 / 套种 → 浇水/肥料/害虫 → 基础/强化核心 → 霸主南瓜（两阶段）→ 霸主核心 → 回阿豆 F 交付直接通关结算。
- 当前键位：WASD 移动、鼠标视角、Shift 冲刺、Space 跳跃、E 交互/拾取/收获、鼠标左键使用选中物品、1–5 选择物品栏、Q 丢弃、F 在阿豆旁交付、ESC 暂停/关闭面板、R 重开整局（失败/通关后）、F3 调试信息。
- 15 个 item_id、9 项自动售货机商品、阿豆 5 组 16 句（句数 4/5/3/3/1）、3 条音频总线（Music 留空）、20 条必须展示的第三方素材署名（游戏内制作名单可见）。
- 最近玩法规则以 D-033 为最后内容变更；D-034 不改玩法/数值/关卡/美术/许可。核心禁区与完整数值见 `docs/HANDOFF.md` 与 `docs/DECISIONS.md` D-033/D-034。

## 下一步怎么工作

1. 先读 `docs/HANDOFF.md`、`docs/DECISIONS.md` D-034/D-033、`README.md`、`docs/TECH_SPEC.md` §8–§10、`docs/VS_PLAN.md`，再读本页。
2. 跑一次 `check` + 全量 15 测试确认基线；需要真实窗口时用现有探针或按 TECH_SPEC 新写临时探针（放 `Tests/_tmp/`，不入 git）。
3. **等待用户给出 D-035 的具体任务**，不要自行开工大改。可能方向：源码许可选择、D-033 遗留显示问题修复、正式音频/NPC 动画（如用户提供素材与许可）、后续发布或展示优化。
4. 任何改动都同步测试、文档和相关截图；`.ps1` 保留 UTF-8 BOM、其它文本 UTF-8 无 BOM；不要提交 `build/`、`dist/`、`logs/`、`Tests/_tmp/`、`_inbox/`、临时探针/日志/二进制。
5. 完成一轮后按项目约定汇报：做了什么 / 现在能玩什么 / 下一步 / 需要用户做什么。

**禁止**：force push、改写历史、改历史 DECISIONS/审计/旧截图；未经用户授权改玩法/数值/范围/项目源码许可；默认自行推送或发布。
