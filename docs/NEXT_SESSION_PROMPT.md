# 新会话启动提示词（直接复制粘贴给下一个会话）

> 项目：**Sow Melons, Reap Beans!** — 作品集/求职展示用 1 关垂直切片（Godot 4.8，Windows，单关）。
> 工作区（唯一可写根）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`。
> 更新：2026-12-17（D-037 后）。**最新公开 Release 仍为 `v1.0.1-demo`（D-036）**；当前 `main` 已包含 D-037（ViewModel 草叉正前方 0.4s 前刺 / 喷壶与肥料袋前倾 / 医疗包向后），本地提交 `10ffa47`、`47cfca5`，尚未 push、尚未发布。下一条决策编号是 **D-038**；后续新的 push/发布仍需用户明确授权。
> 工作方式：全部走 CLI，**不打开 GUI 编辑器**；`docs/audits/*` 与 `docs/DECISIONS.md` 旧条目原文不改；历史截图不重拍。

## 当前结论（先读）

- **D-037（当前 main，未发布）**：ViewModel 四件物品一次性使用动画（草叉正前方 0.4s 前刺、喷壶/肥料袋前倾、医疗包向后）；`sin(πt)` Mount 动画（草叉为 0.4s 无旋转前刺 0.34m、yaw=180°/pitch=0°；其余绕物品中心旋转），动画期间延迟模型切换；触发来自 `PlayerTool.tool_used`（草叉每次有效近战出手，浇水/施肥成功，医疗包成功使用）。只改视觉与测试；`arch_layers_test` 993→997，全量 15/15 PASS、**10015** 断言；最新 Release 仍 `v1.0.1-demo`，未 push、未发布。
- **D-036（最近发布，已发布）**：用户授权后推送并发布 `v1.0.1-demo`；补丁只包含 D-035 的源码许可与提示价修复，不改玩法/数值/关卡/UI/素材/Credits。`build_exe.ps1` 默认版本改为 `1.0.1-demo` 并把根 `LICENSE` 纳入 zip；exe 文件/产品版本 `1.0.1.0`；新增 `docs/RELEASE_NOTES_v1.0.1-demo.md`。发布 URL：[v1.0.1-demo](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.1-demo)；zip `SowMelons-win64-v1.0.1-demo.zip`，SHA256 `FFFA38D111A9CB0F592085538C9960CBD3320076FA71F4FB79A47ED226672751`。
- **D-035（随 D-036 发布）**：用户选择源码许可 **All rights reserved**（根 `LICENSE`，非开源）；修复 `Plot._carrot_prompt()` 的 MATURE/MUTATING 提示显示基础价 45 的 bug——已施肥显示最终收获价 75（未施肥仍 45）。不改玩法/数值/结算/关卡/HUD 布局/美术/Credits；该修复已包含在 `v1.0.1-demo`。
- **D-034（已发布，历史版本）**：M5 缩减范围收口与 M6 打包/发布；发布 URL：[v1.0.0-demo](https://github.com/Lemon-507/sow-melons-reap-beans/releases/tag/v1.0.0-demo)；zip `SowMelons-win64-v1.0.0-demo.zip`。该发布包内仍是当时的旧源码许可说明与旧提示，保留不动。
- **用户硬约束**：D-001~D-037 的历史决策/旧审计/旧截图不改写；不重开 D-028 的素材导入限制（D-030 Antler、D-032 Ladybug 是已批准的单项例外）；测试文件仍为 15 个，不增删文件；不擅自改玩法/数值/内容/关卡布局/HUD 布局；源码许可不许擅自更换；任何新 push、改标签、重做/新建 Release 都需要用户明确授权；不得移动或覆盖 `v1.0.0-demo` 与 `v1.0.1-demo` 的标签/Release 资产。
- **未决事项（需用户决定）**：D-037 是否需要推送/发布新版本（当前仅本地、未授权）；后续是否补正式音频、NPC 动画、自动保留按钮等（当前均不纳入本版）。

## 当前基线

- `powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`：**PASS（0 project errors，1 条证书白名单噪声）**。
- 全量 15 测试：**15/15 PASS、断言 10015、0 FAIL**（D-037 后）：m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=997。
- **D-033 真实窗口探针**（不入 git）`Tests/_tmp/d033_probe`：1280×720 与 1920×1080 各 **156 checks / 0 failed**；D-032 回归 118×2、D-031 回归 134×2、D-030 回归 242×2。D-035/D-036 未新写/重跑这些探针；D-037 用临时真实窗口探针 `Tests/_tmp/d037_vm_probe`（1280×720，rest/peak 截图人工查看，不入 git）验证四件物品动画；D-036 发布前已做隔离 APPDATA 的 1280×720/1920×1080 启动验证。
- **D-034 M6 素材**：`docs/images/m6_gameplay.gif`（960×540、33.9 秒、循环；真实 MainMenu/Level01 画面，临时探针录制），README 顶部另有 6 张展示截图。
- **D-036 打包（已发布）**：`export_presets.cfg` 排除 `build/*,dist/*,logs/*,tools/*,Tests/*,docs/*,_inbox/*`；`tools/build_exe.ps1` 默认版本 `1.0.1-demo`，zip 现包含 exe + `PLAY.txt` + README + Release Notes + 根 `LICENSE` + `GODOT_LICENSE.txt` + `Assets/Licenses/CREDITS.md`（7 项）；`v1.0.1-demo` 已完成完整构建、隔离启动与发布。任何改动打包脚本后都要重新跑完整构建并检查 zip 清单。
- 常用命令：
  - 检查：`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check`。
  - 单个测试：`powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport`。
  - 完整构建：`powershell -ExecutionPolicy Bypass -File tools/build_exe.ps1`（导出 + 冒烟 + zip）。
  - 工程细节、DevTools 参数、历史探针命令与构建白名单见 `docs/TECH_SPEC.md` §8–§10；全部证据与现状见 `docs/HANDOFF.md`。

## 当前游戏现状（不要凭记忆改）

- 单关闭环：蘑菇采集 → F 交付换金币 → 自动售货机 9 项 → 5 格物品栏 → 胡萝卜 / 南瓜 / 套种 → 浇水/肥料/害虫 → 基础/强化核心 → 霸主南瓜（两阶段）→ 霸主核心 → 回阿豆 F 交付直接通关结算。
- 当前键位：WASD 移动、鼠标视角、Shift 冲刺、Space 跳跃、E 交互/拾取/收获、鼠标左键使用选中物品、1–5 选择物品栏、Q 丢弃、F 在阿豆旁交付、ESC 暂停/关闭面板、R 重开整局（失败/通关后）、F3 调试信息。
- 15 个 item_id、9 项自动售货机商品、阿豆 5 组 16 句（句数 4/5/3/3/1）、3 条音频总线（Music 留空）、20 条必须展示的第三方素材署名（游戏内制作名单可见）。
- 最后玩法内容变更是 D-033（肥料一次性 +30 与核心落点等）；D-034 打包/发布；D-035 修提示显示与源码许可；D-036 发布 D-035；D-037 新增四件物品使用动画（纯视觉，未发布）。核心禁区与完整数值见 `docs/HANDOFF.md` 与 `docs/DECISIONS.md` D-033/D-035/D-036/D-037。
- 源码许可：**All rights reserved**（Copyright © 2026 Lemon-507；`LICENSE`），第三方素材仍按 `Assets/Licenses/CREDITS.md`，Godot 引擎仍按 `GODOT_LICENSE.txt`（MIT）。**公开可见不等于获准复用。**

## 下一步怎么工作

1. 先读 `docs/HANDOFF.md`、`docs/DECISIONS.md` D-037/D-036/D-035/D-034/D-033、[README.md](../README.md)、`docs/TECH_SPEC.md` §8–§10、`docs/VS_PLAN.md`，再读本页。
2. 跑一次 `check` + 全量 15 测试确认基线；需要真实窗口时用现有探针或按 TECH_SPEC 新写临时探针（放 `Tests/_tmp/`，不入 git）。
3. **等待用户给出 D-038 的具体任务**，不要自行开工大改。D-036 的发布已完成；D-037 只在本地，若要 push/发布需用户明确授权；其它可能方向：正式音频/NPC 动画（如用户提供素材与许可）、后续展示优化。
4. 任何改动都同步测试、文档和相关截图；`.ps1` 保留 UTF-8 BOM、其它文本 UTF-8 无 BOM；不要提交 `build/`、`dist/`、`logs/`、`Tests/_tmp/`、`_inbox/`、临时探针/日志/二进制。
5. 完成一轮后按项目约定汇报：做了什么 / 现在能玩什么 / 下一步 / 需要用户做什么。

**禁止**：force push、改写历史、改历史 DECISIONS/审计/旧截图；未经用户授权改玩法/数值/范围/源码许可；默认自行推送或发布；移动/覆盖既有 `v1.0.0-demo`、`v1.0.1-demo` 标签或 Release 资产。
