# HANDOFF — 现状快照（2026-12-17，D-037 后）

> 给下一位执行 AI：先读本文件，再读 `docs/NEXT_SESSION_PROMPT.md`（可直接粘贴给新会话的完整启动上下文）。
> 项目：Sow Melons, Reap Beans! — 作品集/求职展示用垂直切片（Godot 4.8，单关）。
> 工作区（唯一根目录）：`D:\GameDev\sow-melons-reap-beans`；旧仓只读：`D:\GameDev\sow-melons`（tag v0.5.0，HEAD f3ac1f8）。
> 更新：2026-12-17（D-037 后）。**D-033 = 商店草叉/手枪描述修正（`可以用来对付害虫，也可以用来对付作物` / `七步之内，枪又准又快`）+ 普通地块水/肥成功文本（`浇水成功！` / `施肥成功！`；BossPlot 仪式文案不变）+ 肥料一次性 +30（每株 1 次，care 仍 80，不再加品质；直接收获 45/75、82/112；变异掉核 136/166、408/438；混种 +30 到强化核心；霸主核心 -1 不 +30；阿豆组 1 第 3 句与肥料提示更新）+ 核心改为死亡位置 xz 地面 +0.35 落点（Boss 传入死亡位置；旧田地中心/玩家侧落点删除；二阶段召唤精英仍无掉落）**；D-032 = 作物成长硬暂停（缺水 / 害虫未清除 → GROWING 冻结；发芽照常；删除 D-019 的 ×1.5 与 `water_penalty_applied`；标签 缺水暂停/虫害暂停/缺水+虫害暂停/成长中；从冻结进度恢复）+ 害虫 Ladybug 视觉（`PestVisual.gd` 运行时加载 `Ladybug.glb`，AABB 0.30m 三轴居中，旧红球 `Visual/Body` fallback；Pest 逻辑/HP 5/碰撞/绕圈/受击回调不变）+ Credits 19→20（第 20 条 Ladybug；D-028 新美术永久取消的单项例外）**；D-031 = 自动售货机 9 项描述改版（S01–S06、S08、S09 只改描述；S07 步枪新增价格展示 `300金且物品栏内至少有一个基础核心` 并改描述；名称/实际价格/解锁提示/顺序/购买规则不变）+ 阿豆 `GROUP_LINES` 5 组 16 句（4/5/3/3/1；组 0 扩为 4 句、组 1 扩为 5 句；组名/触发/API/气泡与阶段逻辑不变；不改玩法/机制/数值/素材/许可）；D-030 = Boss 招式中度重做（一阶段 冲撞↔地刺（删除拍地）、二阶段 固定循环 地刺→孢子弹幕→震地 + 转阶段 SHIFT 1.0s/强化萝卜怪 ×2、震地 3.0s 仅两座高台安全 + HUD 屏幕中间字幕、地刺按表面判定/跳跃不免疫/可上高台 + Antler 地刺美术（CC-BY 3.0）、孢子弹幕 7.5 m/s + 0.8s 扇形前摇、HUD `Root/BossWarning`、Monster 近战垂直容差、Credits 19 条；D-032 起回归探针 240×2、D-033 后 242×2）；D-029 = M5 游戏外壳（MainMenu 主场景、ESC PauseMenu、设置/操作说明/制作名单、Master/Music/SFX 音频总线与 GameSettings）+ M4 缩减关闭（光照/雾/后处理跳过）；D-028 = 用户亲手定稿 Level01 最终布局（删 CoverA–F、只留 CoverG、BossPlot/ShopTerminal 移位、补 plot_id、售货机朝向 180°）+ 永久取消环境套件/HDRI/新美术素材导入（D-032 Ladybug 为单项例外）；D-027 = 自动售货机 `ShopTerminal` 接入 Vending Machine 美术资源（J-Toastie，CC-BY 3.0，现已提交 `e00f16e`/`b34868e`/`7bd12f8`；D-027 的 `(2,0,12)` / `-63.4°` / 2 张 `m3_d027_*` 仅历史）；当前权威口径以本文件 + `DECISIONS.md` D-037 + `README.md` 为准。D-025~D-035 的历史提交已随 D-034/D-036 推送；D-036 已完成 main、标签与 Release 发布。
> **D-035（2026-12-16，已随 `v1.0.1-demo` 发布）**：用户选择源码许可 **All rights reserved**（非开源，新增根 `LICENSE`，Copyright © 2026 Lemon-507）；修复已施肥胡萝卜 MATURE/MUTATING 提示仍显示基础价 45 的问题，现与 E 收获结算一致显示 75（未施肥仍 45）。`m2_plot_test` 303→309（新增 6 断言），全量 15/15 PASS、10011 断言；D-035 由 D-036 随 `v1.0.1-demo` 正式发布，`v1.0.0-demo` 发布包仍保留当时的旧源码许可说明与旧提示。
> **D-036（2026-12-16，当前发布）**：用户授权推送并发布 `v1.0.1-demo`；补丁只包含 D-035 的源码许可与提示价修复，不改玩法/数值/关卡/HUD/素材/Credits。zip 含 `LICENSE`，exe 版本信息 1.0.1.0；`check` PASS、15/15 测试 PASS、10011 断言；构建、隔离启动与 SHA256 见下文 D-036 记录。`v1.0.0-demo` 标签/Release 资产保持不动。
> **D-037（2026-12-17，当前 main，未发布）**：ViewModel 四件物品一次性使用动画——草叉正前方 0.4s 前刺（yaw=180°/pitch=0°，位移 0.34m）、喷壶/肥料袋前倾、医疗包向后；仅改 ViewModel/PlayerTool/测试与文档，不改玩法/数值/关卡/HUD/素材/许可；`arch_layers_test` 993→997，全量 15/15 PASS、10015 断言。未 push、未发布新 Release。
> **D-034（2026-12-16，历史发布记录）**：M5 按缩减范围收口 + M6 作品集打包/发布。4 个占位 SFX（无音乐）定稿、不补喷壶购买提示、跳过 NPC 动画；版本/标签 `v1.0.0-demo`；发布包 `dist/SowMelons-win64-v1.0.0-demo.zip` 含 exe、PLAY.txt、README、Release Notes、CREDITS 与 GODOT_LICENSE；README 顶部加入 GIF 与 6 张展示截图；导出预设排除开发目录；`main`、标签与 GitHub Release 已由用户授权推送/创建。源码许可仍待定。D-034 取代本文件中“未推送/推送待用户处理/M6 未开始”等旧状态；历史条目原文不改。

## 里程碑状态

| 里程碑 | 状态 |
|---|---|
| M0 基建 | ✅ 固定 Godot 4.8.stable 便携引擎 + dev.ps1/build_exe.ps1 4.8 白名单 + git 基线 |
| M1 移植 | ✅ 旧仓 v0.5.0 逻辑/场景/资源/10 测试移植（后扩为 15 测试体系，check PASS） |
| M2 美术管线 Spike | ✅ 四件套（枪/作物 4 阶段/萝卜怪/VFX+音效）+ 三层拆分（D-008）+ 试玩修复 + 风格冻结（路线 B，ART_BIBLE） |
| M3 资产量产 | ✅ 已收口（D-034）：武器链/BOSS/普通南瓜/宇航员/飞船/医疗包/肥料/D-026 四件新素材/自动售货机 Vending Machine 已接入；D-015/017/018/019/020/021/023/024/025 均已完成；**D-026 四件新素材替换 + 全物品第一人称手持 + 霸主核心通关；D-027 自动售货机外观接入 ✅；D-028 最终布局与售货机朝向 180° + 环境套件/HDRI 永久取消 ✅** |
| M4 Art Pass | ✅ **按缩减范围关闭（D-029）**：D-028 布局定稿保留（删 CoverA–F、只留 CoverG、BossPlot/ShopTerminal 移位、补 plot_id、售货机背靠飞船正面 -Z）；**光照/雾/后处理跳过（不做）**；**环境套件/HDRI 永久取消、不导入新美术素材**；只保留现有灰盒物块与已接入 Prop |
| M5 体验打磨 | ✅ 按 D-034 缩减范围完成：4 个占位 SFX（无音乐）定稿、不补喷壶购买提示、跳过 NPC 动画 |
| M6 作品集包装 | ✅ v1.0.0-demo（D-034）与 v1.0.1-demo（D-036）：本机打包（zip）、README/GIF/展示截图、GitHub Release |

## D-037 ViewModel 物品使用动画（2026-12-17，当前本地，未发布）

- **D-037 范围**：用户请求四类动画并随后复核草叉：指向玩家正前方、改为前刺、幅度更大、时长 0.4s；喷壶/肥料袋前倾、医疗包向后保持；只改 ViewModel/PlayerTool/测试与文档，不改玩法数值/判定/冷却/命中时机/HUD/关卡/素材/许可，不增删测试文件，未 push、未发布。
- **D-037 实现**：`ViewModel.USE_ANIMATIONS` 四配置；草叉为 0.4s 无旋转前刺（位移 0.34m，`TOOL_MODELS.pitchfork` yaw=180°/pitch=0°）；其余三件为 `sin(πt)` 一次性 Mount 动画（绕物品中心旋转/小位移）；根节点 bob/后坐力不变；动画期间延迟模型切换，消耗类物品仍能完成原物品动画；新增只读查询 `is_use_animation_active()` / `get_use_animation_config()`。
- **D-037 触发**：`PlayerTool.tool_used` 在草叉每次有效近战出手（未命中也有、冷却中无）、`water_crop()=="浇水成功！"`、`fertilize_crop()=="施肥成功！"`、医疗包成功使用后 emit；失败/无目标/满血无动画。
- **D-037 验证**：`arch_layers_test` 993→997（+4），全量 **15/15 PASS、10015 断言、0 FAIL**（2026-12-17）；草叉修订后已重跑 `arch_layers_test` 并重新查看临时真实窗口探针 rest/peak 截图（不入 git）；`check` PASS。
- **D-037 后续**：最新 Release 仍为 `v1.0.1-demo`；本轮未 push、未发布；下一步编号 D-038。

## D-036 v1.0.1-demo 发布记录（2026-12-16）

- **D-036 授权与范围**：用户明确指示“推送并发布 v1.0.1-demo”；只发布 D-035 的源码许可与提示价修复，不改玩法/数值/关卡/UI/素材/Credits；`v1.0.0-demo` 的标签/Release/资产不动。
- **D-036 版本与打包**：版本/标签/Release `v1.0.1-demo`；zip `dist/SowMelons-win64-v1.0.1-demo.zip`；`build_exe.ps1` 默认版本 `1.0.1-demo` 且 zip 加入根 `LICENSE`；zip 恰 7 项（exe / PLAY.txt / README.md / RELEASE_NOTES_v1.0.1-demo.md / LICENSE / GODOT_LICENSE.txt / Assets/Licenses/CREDITS.md）；新增 `docs/RELEASE_NOTES_v1.0.1-demo.md`；`export_presets.cfg` 文件/产品版本 `1.0.1.0`。
- **D-036 验证**：`check` PASS；15/15 测试 PASS、10011 断言；`build_exe.ps1`（`logs/m6_d036_build3.txt`，gitignored）导入/导出/冒烟/zip 全通过，exe 108,625,400 bytes、版本 1.0.1.0；zip 40,347,744 bytes，SHA256 `FFFA38D111A9CB0F592085538C9960CBD3320076FA71F4FB79A47ED226672751`；隔离解压 + 独立 APPDATA 的 1280×720 主菜单与 1280×720/1920×1080 Level01 均 exit=0，日志仅 6 次证书噪声、0 SCRIPT ERROR。
- **D-036 Git/Release**：提交 `f5affe7`（打包/README/Release Notes/测试标记）+ 本条所在 docs 收尾提交；推送 `main` 与 `v1.0.1-demo`，标签指向 docs 收尾提交；GitHub Release `v1.0.1-demo` 上传同一 zip；`v1.0.0-demo` 保持 D-034 状态（标签解引用 `34e8ff5`、zip SHA256 `05D5E811...`）。
- **D-036 后续**：D-037 待用户任务；后续任何 push/Release 仍需用户明确授权。

## D-034 发布记录（2026-12-16）

- **D-034 授权与范围**：用户明确授权助手直接完成 M5 收口、M6 打包、本地提交、推送 GitHub 与创建 GitHub Release；不补喷壶购买提示、不补 NPC 动画、不补正式音乐/音效；源码许可保持待定，不擅自添加项目源码许可。
- **D-034 版本与发布**：版本/标签 `v1.0.0-demo`；zip `dist/SowMelons-win64-v1.0.0-demo.zip`；GitHub Release `v1.0.0-demo`（发布附件为同一 zip；只做 GitHub Release，不做 itch.io）。
- **D-034 发布包**：`build_exe.ps1` 生成 exe + `PLAY.txt` + `README.md` + `RELEASE_NOTES_v1.0.0-demo.md` + `Assets/Licenses/CREDITS.md` + `GODOT_LICENSE.txt`（Godot Engine 4.8 MIT 引擎许可，不是项目源码许可）；`PLAY.txt` 已改成当前 12 项操作。
- **D-034 打包修正**：`export_presets.cfg` 的 exclude_filter 排除 `build/*,dist/*,logs/*,tools/*,Tests/*,docs/*,_inbox/*`，防止引擎缓存/工具/开发文件进入 PCK；该修正只影响打包，不改游戏内容。
- **D-034 展示素材**：`docs/images/m6_gameplay.gif`（960×540、约 34 秒、循环；由不入 git 的 `Tests/_tmp/m6_demo` 临时探针驱动真实 MainMenu/Level01 录制，部分过渡使用调试快进与直接状态设置）；README 使用该 GIF 与 6 张展示截图。
- **D-034 验证**：`check` PASS；15/15 测试 PASS、10005 断言；`build_exe.ps1` 完整导出/冒烟/zip；exe 108,625,400 bytes；zip 40,344,997 bytes（38.48 MB），SHA256 `05D5E811D3CACD08590622DE265FFF62CE08EFE6E2EED19F67212FF8723CC6D2`；隔离解压 + 独立 APPDATA：1280×720 主菜单、1280×720/1920×1080 Level01 均启动正常，日志 0 条非白名单错误；详见 DECISIONS D-034。
- **D-034 后续**：D-035 待用户给任务；当前源码许可待定；未来任何 push/Release 仍需用户明确指示；不要因 M6 发布而重开 D-028 的素材导入限制或改动既有玩法/数值。
- **D-034 未改已知问题（D-035 已修复）**：已施肥胡萝卜的成熟提示仍显示基础价 45 金，实际 E 收获为 75 金（提示取基础价字段，肥料结算本身正确）；D-034 维持冻结范围未改，记录见 D-034 决策与 NEXT_SESSION_PROMPT。

## D-035 变更（2026-12-16，已随 v1.0.1-demo 发布）

- **D-035 用户决定**：在 D-034 发布后，用户选择项目源码许可为 **All rights reserved**，并要求修复“已施肥胡萝卜成熟提示仍显示 45 金”的 bug。D-035 不改玩法数值、关卡、HUD 布局、美术、Credits；保留 D-034 发布版本 `v1.0.0-demo` 与标签不动。
- **D-035 源码许可**：新增根目录 `LICENSE`（Copyright © 2026 Lemon-507；覆盖原创源码/场景/脚本/工具/文档；不允许未经书面许可复制、修改、发布、再分发、再许可或商用；第三方素材仍按 CREDITS.md，Godot 仍按 GODOT_LICENSE.txt）。D-034/`v1.0.0-demo` 的历史“待定”记录不改写。
- **D-035 bug 修复**：`Plot._carrot_prompt()` 的 MATURE/MUTATING 分支改用 `_crop.get_harvest_price()`；已施肥提示为 `按 E 收获（价值 75 金）`，未施肥仍 `45`。不改变收获/核心结算与其它提示。
- **D-035 测试**：`m2_plot_test` 303→309（新增 6 条：2 条布置 + 成熟/异变各 2 条；原已施肥成熟提示断言由 45 改为 75）；`m5_tutorial_test` 仅增加 D-035 文档扫描历史标记；15 个测试文件不增删。全量 15/15 PASS、10011 断言、0 FAIL；`check` PASS。
- **D-035 发布状态（D-036 更新）**：D-035 的本地提交已由 D-036 推送并随 `v1.0.1-demo` 发布；`v1.0.0-demo` 标签/资产未移动或覆盖。发布包、SHA256 与验证记录见上文 D-036。

## 当前玩法规则（D-037 现状；D-019 数值基础保留）

- **设定（D-023；D-031 台词更新）**：货船「瓜豆号」坠毁 → 重新搜集足够多的能源才能启动飞船 → 这个星球具有特殊环境，部分作物种下后不及时收割会变异，可从变异作物收集能源 → 基础核心 / 南瓜 / 套种 / 强化核心 → 霸主种子可能极度危险，但事到如今只能种下 → 击败霸主南瓜 → 取得霸主核心交给阿豆 → 能源够了回家。保留船名「瓜豆号」、说话人标题「阿豆 · 货船「瓜豆号」」（`TutorialDialogue.SHIP_NAME` / `get_speaker_title()`；气泡名字标只显示“阿豆”）。D-031 仅改台词文本，不改机制。
- **命名 / 术语**：作物 = **胡萝卜** / **南瓜**；怪物 = **萝卜怪** / **强化萝卜怪**；核心 = **基础核心** / **强化核心** / **霸主核心**；自动售货机（可简称售货机）；工具 = **喷壶**；BOSS 正名 **霸主南瓜**；NPC = **阿豆**（`GUIDE_NAME`）；库存 = **物品栏**（5 格，无背包）。内部标识符 / 文件名 / 节点名 / 组名不改；旧称只留在 DECISIONS 旧条目与带 `D-025`/`D-026`/`历史标注` 的取代关系段。
- **开局（D-025）**：0 金、HP 100、**5 格全空、selected=0、无草叉/喷壶/任何武器/种子**；初始不自带工具；草叉/喷壶在自动售货机各 20 金出售。标题 **"Sow Melons, Reap Beans!" 保留**；project/export/exe/目录名不改。
- **键位（D-026）**：

| 操作 | 按键 | 说明 |
|---|---|---|
| 移动 / 冲刺 / 跳跃 | `WASD` / `Shift` / `Space` | 走速 4.5 m/s；冲刺 ×1.6；跳高 1.2 m（含 coyote / 缓冲）；数值不变 |
| 交互 / 拾取 | `E` | 阿豆对话（气泡翻页；**D-026：交付前只显示/轮播组 4 最后一句，绝不结算；结算打开过之后才可 E 重开**）、自动售货机、成熟收获（E 只收获）、地面拾取（蘑菇/核心/**霸主核心**/`ItemPickup`）；**E 不种植/不套种/不投喂/不推进仪式** |
| 使用物品 | 鼠标左键 | 草叉近战 / 喷壶浇水 / 手枪点按 / 步枪长按 / 种子种植或套种 / 霸主种子 / 强化核心投喂 / 肥料 / 医疗包；基础核心/作物/蘑菇提示用途；**霸主核心只提示 `霸主核心：带回阿豆（F）结算`**；空槽无动作 |
| 选格 | `1` `2` `3` `4` `5` | 选第 1–5 格（空槽也可选，无提示）；选中槽橙金描边；`hotbar_1..5` |
| 丢弃 | `Q` | 丢弃当前选中物品到面前可达地面（生成 `ItemPickup`，保留 value/ammo）；空槽无动作无提示；`drop_item`；15 类物品均可丢 |
| 交付 | `F` | 与阿豆距离 ≤2.8m 时：金币可交付物（基础/强化核心、蘑菇、胡萝卜、南瓜）直接交付换金币（不暂停/不改鼠标/不开面板）；**选中 `boss_core` 时：先确认 ResultPanel 存在（缺失只 toast `结算面板未加载（场景缺少 ResultPanel）`、不消耗），移除核心、标组 4 已读、收气泡、立即 `ResultPanel.open()` 直接通关；不折金币、不加金币、无金币 toast、不触发 `mushroom_delivered`**；不在范围/暂停/面板打开无动作；`deliver` |
| 关闭 / 取消面板 | `ESC` | 关闭自动售货机 / 通关结算（失败面板不可关闭）；D-026 通关结算 ESC 关闭后保留 E 重看/重开 |
| 重开整局 | `R` | 死亡 / 通关后重置整局并重载关卡（不自动显示阿豆气泡、初始「!」不再亮；阶段/解锁/句子进度/boss_core/boss_result_shown 重置） |
| 调试信息 | `F3` | 左上用时下方显示/隐藏 FPS 与移动状态（默认隐藏） |
| （无功能） | `Tab` | **D-025 已删除、无任何效果**；无背包、无任何交付面板 |

- **15 个 item_id（D-026 新增 boss_core）**：

| item_id | 名称 | 获取/用途 | 槽位额外字段 |
|---|---|---|---|
| `pitchfork` | 草叉 | 自动售货机 20 金；左键近战 10 伤害 / 2.2m / 0.6s | value/ammo=-1 |
| `watering_can` | 喷壶 | 自动售货机 20 金；左键给 2.0m 内最近作物浇水（不消耗） | -1 |
| `pistol` | 手枪 | 自动售货机 150 金；左键点按 15 伤害 / 6 发 / 换弹 1.2s | ammo=当前弹药（新购 6） |
| `rifle` | 步枪 | 自动售货机 300 金 + 栏内 1 个基础核心（购买消耗最低价值者）；左键长按 15 伤害 / 30 发 / 0.2s / 换弹 1.6s | ammo=当前弹药（新购 30） |
| `carrot_seed` | 胡萝卜种子 | 自动售货机 20 金；左键 2.5m 内最近普通地块种植/套种（成功消耗） | -1 |
| `pumpkin_seed` | 南瓜种子 | 自动售货机 30 金（基础核心解锁）；左键种植（成功消耗） | -1 |
| `boss_seed` | 霸主种子 | 自动售货机 250 金（强化核心解锁）；左键 2.5m 内最近霸主地 `plant_boss_seed()` | -1 |
| `carrot` | 胡萝卜 | E 收获入栏，value=45（D-033 已施肥 +30→75）；F 可交付阿豆换金币 | value=实际（未施肥 45） |
| `pumpkin` | 南瓜 | E 收获入栏，value=60×品质倍率（care80→82；D-033 已施肥 +30→112）；F 可交付 | value=实际 |
| `mushroom` | 蘑菇 | E 拾取入栏，value=20；F 交付（唯一触发组 0→1 的交付物） | value=20 |
| `base_core` | 基础核心 | E 拾取入栏，value=实际（100 基价；D-032 水+无虫 care80→136，D-033 已施肥 +30→166）；买步枪消耗 / F 可交付 | value=实际 |
| `elite_core` | 强化核心 | E 拾取入栏，value=实际（300 基价；care80→408，D-033 已施肥 +30→438）；霸主仪式投喂 / F 可交付 | value=实际 |
| `fertilizer` | 肥料 | 自动售货机 10 金；**D-033：左键 2.0m 内最近作物施肥（每株最多 1 次、不再加 care/品质、最终收获售价或变异核心价值 +30；成功消耗选中 1 个；第 2 次失败不消耗，上限 `施肥已达上限（1/1）`）** | -1 |
| `medkit` | 医疗包 | 自动售货机 30 金；左键 +50 HP（满血拒绝不消耗，成功消耗） | -1 |
| `boss_core` | 霸主核心 | **D-026**：击败霸主南瓜后掉落 1 个，E 拾取（满 5 格失败留地、不自动拾取）；带回阿豆旁按 F 交付直接通关；**不折金币、不进自动售货机、无价值、不在金币可交付集/价值物品表**；左键只提示；丢弃/拾取保留 -1/-1；**D-033：掉落位置 = Boss 死亡 xz 的地面 +0.35（不 +30，value=-1 不变）** | value=-1 / ammo=-1 |

- **自动售货机 9 项（顺序固定；可重复购买、不检查已拥有；不出售 boss_core）**：① 草叉 20 / ② 喷壶 20 / ③ 胡萝卜种子 20 / ④ 南瓜种子 30（基础核心解锁）/ ⑤ 霸主种子 250（强化核心解锁）/ ⑥ 手枪 150 / ⑦ 步枪 300 / ⑧ 肥料 10 / ⑨ 医疗包 30。`buy_item` 校验顺序：未知→锁定→步枪核心→金币→非步枪满格；步枪需 5 格内 1 个 `base_core` 并消耗价值最低者（同值任取；原 5 格全满也可买，消耗腾位放步枪）；非步枪满 5 格拒绝且不扣钱；成功扣钱 + 放第一个空槽 + 自动选中新槽 + emit `inventory_changed` 一次；错误原文：`未知商品`、lock_hint 原文、`需要 1 个基础核心（放在物品栏内）才能购买步枪`、`金币不足（需要 %d 金）`、`物品栏已满（5/5），无法购买（先丢弃或交付一件物品）`；成功提示 `已购买：%s`。解锁：南瓜种子←首次获得基础核心；霸主种子←首次获得强化核心；永久（卖核心不重锁；reset 重锁）。**D-031：9 项描述与步枪价格展示文本（`price_text`）更新；上述名称/价格/校验/核心消耗/错误与成功文案/规则均不变。D-033：仅草叉/手枪描述改为 `可以用来对付害虫，也可以用来对付作物` / `七步之内，枪又准又快`，其余 7 项描述/名称/价格/解锁/顺序/购买/步枪价格展示不变。**
- **左键（选中物品；`PlayerTool.debug_use_tool()` 共用入口）**：见上表；距离：喷壶/肥料 2.0m；种子/霸主种子/强化核心 2.5m；空槽/暂停 → false 无动作无提示。强化核心只消耗选中的那一枚（`BossPlot.feed_elite_core()` 校验当前选中物）；基础核心不能投喂；霸主种子只认最近 `boss_plots`；普通种子遇霸主地由 PlayerTool 拒绝；普通种子 2.5m 内无地块 `靠近地块 2.5m 内才能种植`；霸主种子无地 `靠近霸主南瓜地 2.5m 内才能使用霸主种子`；强化核心无地 `靠近霸主南瓜地 2.5m 内才能投喂强化核心`；浇水/施肥无地块 `靠近地块 2m 内才能浇水` / `靠近作物 2m 内才能施肥`；医疗包满血 `生命值已满，不需要使用医疗包`（不消耗）；**boss_core 左键 toast `霸主核心：带回阿豆（F）结算`（不消耗）**。**D-033：普通地块浇水成功返回 `浇水成功！`（第 2 次 `水量已够（1/1）`）；施肥成功返回 `施肥成功！`（第 2 次 `施肥已达上限（1/1）`）；BossPlot 仪式成功文案仍 `仪式 1/3 完成：已浇水` / `仪式 2/3 完成：已施肥`；肥料物品提示 `左键：对作物施肥（每株最多 1 次，收获售价 +30）`。**
- **E（`InteractionComponent` 最近 Interactable）**：阿豆对话、自动售货机、成熟收获、地面拾取（蘑菇/核心/霸主核心/`ItemPickup`）。普通地块 E 只在 `_crop.can_harvest()` 时收获（成熟/预警胡萝卜、成熟南瓜），其余只 toast 提示、不改状态、不消耗；**霸主地 E 永远只提示、不推进/不消耗**；E 不再种植/套种/投喂。`GuideNPC` 的 E 规则：D-026 交付前只显示/轮播组 4 最后一句、不打开结算；仅当 `boss_result_shown=true` 且气泡有效可见时才 E 重开结算。
- **作物物品化（D-025）**：E 收获成功 → 胡萝卜 45 / 南瓜 60×品质倍率（care 80→82、40→65；D-033 施肥后胡萝卜 75 / 南瓜 care80 112）入第一个空槽、不自动选中、不加金币；满 5 格拒绝（`物品栏已满（5/5），无法收获（先丢弃或交付一件物品）`）且作物保持原状态；混种不可收获；成功 toast `提前收割 胡萝卜：价值 45 金（已放入物品栏）`（施肥 75）/ `收获 南瓜：价值 %d 金 · 品质 %d（已放入物品栏）`（care80 82，施肥 112、品质仍 80）；`harvested` 信号值/品质语义不变；`get_crop_status_text()` 成熟南瓜追加 ` · 可收获（品质 %d，价值 %d 金）`。
- **Q 丢弃（D-026：15 类均可丢）**：`RunState.remove_item_at(selected)` + 自动选槽；在玩家前方约 0.9–1.2m 可达地面生成 `ItemPickup`（保存 value/ammo；boss_core 保存 -1/-1）；toast `丢弃 %s`；空槽无动作无提示；丢枪终止该枪换弹并保留当时弹药、重拾保留；掉落物不自动吸附/不消失/可 E 拾回；满格拾取失败并保留实体。
- **F 金币交付（D-025 现状 + D-026 扩展）**：`PlayerTool` 只按与 `guide_npc` 组距离 ≤ `interaction_range`（2.8m）判定最近阿豆 → `GuideNPC.secondary_interact(player)`；不要求阿豆是最近可交互对象、不经过 `InteractionComponent`。**D-026：选中 `boss_core` 时先走专用结算分支**（见按键表）；其余可交付物仍调 `RunState.deliver_selected_item()`（仅 `base_core`/`elite_core`/`mushroom`/`carrot`/`pumpkin`）：成功按 value 加金 + 自动选槽 + toast `交付 %s：+%d 金（当前金币 %d）` + `Sfx.play_recycle()`；空槽 toast `请先选中要交付的物品（1-5 选择物品栏）`；不可交付 toast `%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）`；不在范围无动作/无提示；F 不暂停/不改鼠标/不开面板；旧 `GuideNPC.deliver()` 兼容入口已删除（D-025）；`_blocking_panel_open()` 只查 `shop_panel`/`result_panel`。
- **组 0→1 自动显示（D-025 信号）**：`RunState.mushroom_delivered()` 在成功交付蘑菇时 emit；`GuideNPC` 监听（防重复连接）：此前组 0 且当前组 1、非暂停/无面板阻挡、玩家在 `bubble_visible_range`（3.6m）内 → 组 1 第 1 句自动显示；远离/被挡只亮「!」；已在组 1 再次卖蘑菇不重复；只卖核心/作物不触发（不 emit）；`guide_met` 保持 false（自动组 1 不置 `guide_met`）；`guide_auto_shown` 不变。
- **阿豆气泡（D-023 主体 + D-026 闸门）**：`SpeechBubble`（CanvasLayer layer 9 < HUD 10，组 `speech_bubble`，纯展示 3 Label、`mouse_filter=IGNORE`、不暂停不改鼠标；宽 600、正文 19px、深色面板+橙金描边、`BOTTOM_RESERVED=184`）；`bubble_visible_range=3.6`、`auto_open_delay=0.75`、`interaction_range=2.8`；E 规则（隐藏→显示当前句 / 显示→下一句 / 末句循环 / **D-026：组 4 交付前只轮播最后一句，绝不打开结算；组 4 且 `boss_result_shown=true` 才 E 重开结算**）；首次自动显示（新进程约 0.75s、不置 `guide_met`、`guide_auto_shown=true`、只一次；headless 与 `--shot` 跳过、`--tutorial` 强制、测试 `allow_headless_auto_open=true`）；镜头遮挡只投影隐藏（进度保留、背对 E 不跳句）；提示常量：`按 E 与%s对话 · 按 F 交付选中物品` / `按 E 继续 · 按 F 交付选中物品` / `按 E 结算 · 按 F 交付选中物品`；组 4 未结算气泡提示 `按 E 继续 ▸`、已结算（boss_result_shown=true）才 `按 E 结算 ▸`；头顶「!」= `has_unread_guide_content()` 且气泡未在屏幕上显示；**D-026：`boss_defeated and boss_result_shown` 时无条件返回 false（即使未聊过），交付结算后「!」必熄灭**。
- **阶段 4 / 通关（D-026，取代 D-023 Q11 / D-025 阶段 4）**：① 击败霸主南瓜 → 不弹结算、`boss_defeated=true`、`run_active=false`（停表，评级按击杀时用时）、boss_core 掉落 + 新 toast、`guide_group` 进 4、「!」亮；② E 拾取霸主核心（满 5 格失败、实体留地；不自动入包）；③ 交付前在阿豆旁按 E → 只显示/轮播最后一句（`按 E 继续 ▸` / HUD `按 E 继续 · 按 F 交付选中物品`），绝不打开 ResultPanel；④ 在阿豆旁（≤2.8m）按 F → 确认 ResultPanel 存在 → 移除霸主核心（不折金币/不加金币/不发金币 toast/不触发 `mushroom_delivered`；自动选下一非空槽）→ 标组 4 已读 → 收气泡 → 立即 `ResultPanel.open()`（暂停、鼠标可见、`boss_result_shown=true`、「!」熄灭）；**不需要再按 E；未看最后一句也照样结算**；⑤ ESC 关闭后，E 可重看最后一句（`按 E 结算 ▸`）→ 再 E 重开结算；⑥ 死亡仍即时失败面板（失败面板不可 ESC 关闭）；`--result` 仍可调试直开。`--guide-group=4` 只置标记、不生成核心、E 不再足以结算；`--deliver-item` 选中 boss_core 时走新 F 流程。
- **霸主仪式（D-025 选中物品 + 左键；D-026 击败回调）**：选霸主种子左键 `plant_boss_seed()`（消耗选中那枚，`种下霸主种子（仪式 1/3：浇水）`）→ 选喷壶左键 `water_crop()`（不消耗，`仪式 1/3 完成：已浇水`）→ 选肥料左键 `fertilize_crop()`（成功消耗，`仪式 2/3 完成：已施肥`）→ 选强化核心左键 `feed_elite_core()`（只消耗选中的那枚）→ 5s 破土 → 两阶段 Boss（HP 3000，D-030：一阶段 冲撞↔地刺；二阶段 固定循环 地刺→孢子弹幕→震地 + 转阶段 SHIFT 1.0s/强化萝卜怪 ×2；破绽期伤害 ×3）→ 击败后 `BossPlot.on_boss_defeated()` 清空地块、`_boss_core_spawned` 幂等守卫、生成 1 个 `boss_core` ItemPickup + 新 toast、不打开结算。基础核心不能投喂；E 只提示不推进；`boss_plots` 组由 BossPlot `_ready` 加入。**D-033：`Boss._die()` 传 `global_position` 给 `BossPlot.on_boss_defeated(death_position := Vector3.INF)`，霸主核心落在死亡 xz 的地面 +0.35（空中死亡也按 xz 落地；未传时退回有效 `_boss.global_position` 或 BossPlot 自身），旧 `_find_boss_core_drop_position()`/`_ground_position_at()` 玩家侧路径已删除；boss_core 仍 value/ammo=-1，不 +30；二阶段召唤精英仍无 plot/无掉落。**
- **D-030 Boss 招式（用户拍板）**：`Boss.gd` 常量 `ATTACKS_P1 = ["charge", "spikes"]`、`ATTACKS_P2 = ["spikes", "spores", "quake"]`、`TELEGRAPH_TIME = {charge 1.0, spikes 0.8, spores 0.8, quake 3.0}`、`ACTIVE_TIME = {charge 0.7, 其余 0.1}`、`PHASE_SHIFT_TIME = 1.0`、`QUAKE_JUMP_HEIGHT = 4.0`、`QUAKE_DAMAGE = 50`、`QUAKE_WARNING_TEXT`（逐字）、`QUAKE_SAFE_HEIGHT = 1.45`、`SPIKE_OFFSETS = [(0,0,0),(1.3,0,0.6),(-0.9,0,1.2)]`、`SPIKE_HIT_RADIUS = 1.2`、`SPIKE_DAMAGE = 15`、`SPIKE_SURFACE_TOLERANCE = 0.25`、`PHASE_TWO_TOAST`（逐字）、`PHASE_TWO_MONSTER_KIND = "carrot_monster_elite"`、`PHASE_TWO_MONSTER_HP = 200`。状态增加 `SHIFT`（`get_state_name()` 含 `SHIFT`）；新信号 `spikes_telegraph(points)` / `spikes_emerged(points)`（VisualController.EVENT_SIGNALS 已订阅 → BossVisual `on_spikes_telegraph/on_spikes_emerged`）。地刺 `_compute_spike_points` 用 `_floor_height_at(x,z)`（y=20→-5 射线 mask 1、不撞 Area、排除 Boss/玩家/`monsters` 组、无命中回退 0.0）解析各点表面；`_spike_damage` 发 `spikes_emerged` 后按「水平 ≤1.2 且 `absf(player_floor - spike.y) <= 0.25`」结算一次 15（玩家表面为玩家 xz 处射线高度，腾空不影响 → 跳跃不免疫）。震地：`_update_state` 在 TELEGRAPH 把根节点 y 按 0→1.0s 升 4.0m、1.0→2.5s 滞空、2.5→3.0s 回落到 `_quake_ground_y`，`_physics_process` 跳跃期间跳过重力/`move_and_slide`；`_quake_damage` 仅玩家：`is_on_floor()` 且脚下表面 ≥1.45 安全，否则 `take_damage(50, Vector3.ZERO)`（不绕过 0.35s 无敌帧），不伤害强化萝卜怪。`take_damage` 先 `hp<=0 → _die()` 再判 50% 转阶段；`_enter_phase_two` 中断/清空/`exposed_changed(false)`/SHIFT/重置序列/召唤 2 只强化萝卜怪（仅一次；挂 Boss 父节点、无 plot、位置 Boss+(±3,1,0)）/新 toast 逐字；`_die` 发 `telegraph_cleared`、清 HUD 警告。每次 `_begin_telegraph` 先清旧 HUD 警告：quake 显示 `QUAKE_WARNING_TEXT` 3.0s、spikes 显示 `SPIKE_WARNING_TEXT`（`地刺来袭 —— 离开红圈，跳跃无效！`，执行会话补充文案）0.8s；`debug_show_telegraph(kind)` 支持 charge/spikes/spores/quake（不移动 Boss/不造成伤害；`debug_trigger_active()` 供探针触发 ACTIVE）。`BossVisual`：删除 slam 与旧 spikes y=0 圈；`spikes_telegraph` 画 3 个 1.3m 表面红圈；`spikes_emerged` 隐藏红圈并每点生成 1 个 Antler（`ANTLER_PATH`、`ANTLER_TARGET_HEIGHT = 1.2`、AABB 归一、底对齐、冒出 0.12s/停留 0.35s/缩回 0.18s、0.65s <1s、Tween 后 queue_free、缺失路径安全不生成、holder meta `antler_spike`）；spores 前摇 5 条贴地扇形红条（长 10m/宽 0.4m、散布 0.09）；quake `QuakeGroundWarning`（枚举物理层 1 StaticBody3D+BoxShape3D：最大 XZ 为地面铺红、高差 ≤1.0m 的 StepA/B/CoverG 顶面铺红、高 1.45~1.6m 的 PlatformA/B 顶面不红 + 绿色安全标记、>1.6m 高障碍顶面不铺红）。`SporeProjectile.SPEED = 7.5`（5 发 × 10 伤害、3.5s、0.7、`(index-2)*0.09` 不变）；`Monster.MELEE_VERTICAL_TOLERANCE = 1.0`（近战前 `absf(player.y - monster.y) <= 1.0`，高台/跳跃不被啃、仍追击）。HUD：`Root/BossWarning` Label（96..1056 × 224..278、26px、outline 6、默认隐藏、mouse_filter=IGNORE、居中）；`show_boss_warning(text, duration=3.0)`（delta 计时显示满 duration 秒）、`clear_boss_warning()`；`show_toast` 不覆盖；不暂停/不改鼠标/不拦截输入；HUD layer 10 与原节点/布局/操作行不变。DevTools：`BOSS_TELEGRAPH_VALUES = ["charge","spikes","spores","quake"]`（slam 删除；未知值 WARNING）、`--boss-phase2` 走 `debug_enter_phase_two()`；第 16 帧触发不变。素材：`Assets/Models/Props/Antler/Antler.glb`（CC-BY 3.0，必须署名，probe 424 tris/1 材质 lambert2SG/0 贴图/0 动画，原始 AABB 22.29×40.71×21.08m）；CreditsPanel 19 条（Antler 署名原文见 CREDITS.md）。未改 `Level01/Boss/BossPlot/SporeProjectile/Monster` 场景；未改 D-019/D-025/D-026/D-027/D-028/D-029 其它规则。
- **胡萝卜**：种子 20 金；10s 成熟（5s 发芽 + 5s 成长）→ 5s 窗口可按 E 早收 45 → 5s 预警（仍可 E 早收 45）→ 20s 萝卜怪（HP30 / 伤害8 / 移速3.5 / 距离1.5 / 冷却1.0）；杀怪掉基础核心（基础 100）。**D-032：成长阶段只要水未达标或有虫害就停止推进（标签 缺水暂停/虫害暂停/缺水+虫害暂停，进度冻结），浇水并清完害虫后从冻结进度继续；发芽 5s 照常；旧缺水 ×1.5 / 12.5s 成熟规则已删除。D-033：每株最多施肥 1 次（不再加 care/品质），已施肥时直接收获 75、变异掉核 166（未施肥 45 / 136）；核心落在死亡 xz 的地面 +0.35。**
- **南瓜**：种子 30 金（需先获得基础核心解锁）；15s 成熟（5+10）；**永不变异**；成熟后按 E 收获按品质结算（基础 60 × 品质倍率：care 40–100 → 65–90）；成熟后不能套种。**D-032：成长阶段同样受水+虫门槛约束，满足后按剩余 10s 成长继续。D-033：每株最多施肥 1 次、care 仍 80，已施肥时最终收获 112（未施肥 care80 为 82）。**
- **套种**：仅南瓜未成熟（发芽/成长中）且当前选中胡萝卜种子 + 左键可套种（成功消耗 1 个胡萝卜种子）；混种体沿用南瓜进度与照料、不可采收；15s 到成熟点跳过 MATURE 直接 5s 异变预警（不可 E 收获）→ 20s 强化萝卜怪（HP200 / 伤害20 / 移速2.6 / 距离1.5 / 冷却1.0）；两株一起消失；击杀掉强化核心（基础 300）并清空地块；套种时机（0s/8s）不影响 15s/20s 时间点。**D-032：混种体共享一份水/虫门槛，暂停期间仍可套种；浇水并清完害虫后从冻结进度继续。D-033：混种体允许施肥 1 次（共享、套种不重置），+30 加在强化核心上（未施肥 408、施肥 438）；核心落在精英死亡 xz 地面 +0.35；二阶段召唤精英仍无 plot/无掉落。**
- **核心与霸主核心（D-026）**：基础核心 = 步枪门槛（购买消耗栏内价值最低者 1 个；原 5 格满也可买）/ 可交付阿豆换金币；强化核心 = 霸主仪式第 3 步投喂（只消耗选中的那枚；基础核心不能顶替）/ 可交付阿豆换金币；**霸主核心 = 通关任务物品（只可 F 交付给阿豆直接结算；不折金币、不在商店）**。普通核心拾取：E（`CorePickup`，D-026 起基础=Gem.glb、强化=GemGreen.glb，旧青/橙金球仅回退；无自动吸附/自动入包；满格保留；成功入栏并置 guide 标记）。**D-033：普通/强化核心无任何掉落类型/数量/概率改动；落点改为怪物死亡 xz 地面 +0.35（无地面回退死亡 y+0.35），旧田地中心落点删除；`RunState.core_value()` 公式不变（care80：基础 136、强化 408），已施肥在最终值上 +30（166/438），霸主核心 value=-1 不 +30。** `get_slot` 返回副本；`add_item` 不自动选中；`reset_run` 清 5 格/selected/金币/阶段/解锁/通关/boss_core/`boss_result_shown`、保留 `guide_met`/`guide_auto_shown`。
- **武器**：草叉 10 伤害/2.2m/0.6s；手枪 150 金（15 伤害/6 发/只能点按/换弹 1.2s）；步枪 300 金 + 1 个基础核心（15 伤害/30 发/0.2s 可长按/换弹 1.6s；强化核心不能买步枪）；弹药存槽位 `item.ammo`（`RunState.set_slot_ammo` 静默改，不 emit）；`AmmoInfo` 只在选中手枪/步枪时显示（`%s %d/%d` / `换弹中…`），其余 13 类与空槽隐藏。
- **肥料 / 医疗包**：**D-033：肥料 10 金 / 每株最多 1 次（混种体共享、套种不重置）/ 不再增加 care 或品质 / 最终直接收获售价或变异核心价值 +30（加在最终值上，不进品质倍率）/ 成功才消耗选中 1 个，第 2 次失败不消耗（`施肥已达上限（1/1）`）**；医疗包 30 金 / +50 HP（满血拒绝不消耗；上限 100；成功消耗选中 1 个）；care = clamp(40 + 水 20 + 无虫 20, 0, 100)（正常成熟 80；旧肥料项已删除）；品质倍率统一 `CropGrowth.quality_multiplier()`；`FERTILIZE_VALUE_BONUS := 30`。
- **经济闭环（D-026 新流程）**：采蘑菇（E 拾取）→ F 交付阿豆卖钱（20/朵）→ 买草叉/喷壶/种子 → 选种左键种植/套种 → 喷壶左键浇水 / 肥料左键施肥 → 击杀萝卜怪/强化萝卜怪 → 核心 E 拾取 → 买手枪 → 解锁南瓜种子 → 套种得强化核心 → 解锁霸主种子 → 买步枪（消耗基础核心）→ 选物品左键完成霸主仪式 → 击败霸主南瓜 → **E 拾取霸主核心** → 回阿豆 **F 交付** → 直接结算回家。收割的胡萝卜/南瓜是物品，可 F 交付换金币。

## D-031 自动售货机文本改版与阿豆台词更新（用户拍板，2026-12-15）

- **范围/未变**：只改自动售货机 9 项商品描述、步枪价格展示文本与阿豆 `GROUP_LINES`；名称、实际价格、解锁提示、顺序、`buy_item`、核心消耗、错误/成功文案全部不变；不改 Boss/D-030/D-029、关卡/玩法数值/机制、HUD/ItemInfo/物品使用提示/操作行/菜单/设置/音频、`ShopPanel` 布局/按钮/关闭/暂停逻辑、`ShopPanel.tscn`、`GuideNPC.gd`、`SpeechBubble`、`RunState` 阶段逻辑、素材/许可；测试仍 15 个、不增不删。
- **自动售货机 9 项新描述（逐字）**：S01 `pitchfork` 草叉 20 `反正是用来对付作物的`（价格展示不变 `20 金`）；S02 `watering_can` 喷壶 20 `给作物浇水，快快长高`（`20 金`）；S03 `carrot_seed` 胡萝卜种子 20 `在这个星球上，胡萝卜似乎产生了意想不到的变化……`（`20 金`）；S04 `pumpkin_seed` 南瓜种子 30 `南瓜一般不会变异，但万一跟胡萝卜种在一起……？`（`30 金`；lock_hint 不变）；S05 `boss_seed` 霸主种子 250 `好吧，这是不一般的南瓜`（`250 金`；lock_hint 不变）；S06 `pistol` 手枪 150 `七步之内，枪有准又快`（`150 金`）；S07 `rifle` 步枪 300（实际不变）`我建议最终boss前带上这个`（新增 `300金且物品栏内至少有一个基础核心`）；S08 `fertilizer` 肥料 10 `作物施点肥能卖更贵一些`（`10 金`）；S09 `medkit` 医疗包 30 `紧急状态下使用`（`30 金`）。
- **价格展示**：`RunState.SHOP_ITEMS` 仅 `rifle` 增加可选 `"price_text"`；`ShopPanel._item_text` 非空 `price_text` 优先，否则 `"%d 金" % price`；格式 `"%s    %s    —  %s"`，锁定时追加 `"    · %s" % lock_hint`。步枪按钮逐字 `步枪    300金且物品栏内至少有一个基础核心    —  我建议最终boss前带上这个`；草叉 `草叉    20 金    —  反正是用来对付作物的`。步枪仍 300 金，购买仍需物品栏内至少 1 个基础核心并消耗价值最低者 1 个。
- **阿豆台词**：组名、触发、最高组、`GUIDE_NAME`/`SHIP_NAME`/只读 API、气泡提示（`按 E 继续 ▸` 等）、交付 toast 不变；句数 **4/5/3/3/1**（组 0 4 句、组 1 5 句、组 2/3 各 3 句、组 4 1 句，共 16 句；原 3/3/3/3/1 共 13 句）。逐字：
  - 组 0：① `咳……船员！我是阿豆。我们的飞船不小心坠毁了，我们必须重新搜集足够多的能源才能启动飞船！` ② `这个星球具有特殊的环境，部分作物如果种下之后不及时收割，会发生变异！我们或许可以从这些变异的作物里收集能源……` ③ `先去采点蘑菇给我，我给你钱之后，可以去自动售货机换种子种地。` ④ `最好再买一些防身的东西，比如草叉。`
  - 组 1：① `好了，现在赶紧去自动售货机买点胡萝卜种子吧！` ② `种下胡萝卜种子后，需要用喷壶给它浇水。如果不这么做，它会停止生长。` ③ `也可以给它施肥，提高它的品质，这样能卖更多钱。` ④ `植物周围偶尔会出现害虫，用任意一种武器杀死它！不然植物也会停止生长。` ⑤ `胡萝卜成熟后可以直接收获，不过我不建议你那么做。或许你可以等它变异后击败它，看看会发生什么！`
  - 组 2：① `是的是的，就是这个！基础核心里面蕴含着宝贵的能源，但还不够……` ② `自动售货机现在已经解锁了南瓜种子，你赶紧去种一下。它不会变异，但如果在同一块地上先种南瓜再种胡萝卜，或许会发生什么意想不到的事情……` ③ `也可以顺带用这些核心升级一下你的武器哦！`
  - 组 3：① `这个核心蕴藏着远超基础核心的能量，但怎么还是不够，难道……` ② `霸主种子解锁了，但种下它可能发生一些极度危险的事……` ③ `可事到如今也只能这样了，种下霸主种子，浇水，施肥，然后用强化核心激活它吧！`
  - 组 4：① `干得漂亮，船员！能源够了，我们可以回家了！`
- **文案注记（不改文案、不改机制）**：用户已明确“不浇水/不杀害虫会停止生长”的设定下一次再改；本轮只改文本，不改机制，也不改这两句的措辞、不补写新句；新流程仍未明确提示购买喷壶（组 0 第 4 句只提到草叉），按用户文本保留；后续设定调整另行决策。
- **测试/验收（D-031）**：15/15 PASS、断言总数 **9537**、0 FAIL（m3_combat 147→148、m3_coplant 464→465、m5_inventory 1927→1936、m5_tutorial 1829→1856，m3_economy 仍 539，其余不变）；`check` PASS（0 project errors、1 条证书噪声）；真实窗口 `Tests/_tmp/d031_text_probe`（不入 git）两分辨率各 **134 checks / 0 failed**；D-030 回归探针 `d030_boss_probe` 两分辨率各 **239 checks / 0 failed**（Boss + D-029 PauseMenu/Settings/Credits 19 条/MainMenu/音频总线冒烟）；日志仅证书噪声、0 SCRIPT ERROR；截图 7 张 `m5_d031_*`（2 张自动售货机 1920/1280 + 5 张阿豆：组 0 第 4 句、组 1 第 2/4 句、组 2 第 1 句、组 3 第 2 句）。
- **提交（本地，默认不推送）**：`02ff737`（feat(m5)：RunState.gd / ShopPanel.gd / TutorialDialogue.gd）· `376bf10`（test(m5)：Tests/*.gd）· docs 收尾（本文件所在提交，含 7 张 `m5_d031_*` 截图）。下一步编号 D-032。

## D-032 作物成长硬暂停 + 害虫 Ladybug 视觉（用户拍板，两项合并，2026-12-15）

- **用户拍板**：A. 不浇水 / 害虫未清除时作物停止生长（让 D-031 组 1 第 2/4 句成为真实机制；D-031 台词与商店文本不改）；B. 用户新下载的害虫美术 Ladybug 加载到 Pest 视觉（纯视觉，旧红球保留为 fallback）。测试文件仍 15 个、不增删；D-032 是 D-028「新美术素材导入/下载永久取消」的**单项例外**，环境套件/HDRI/其它新美术导入仍永久取消。
- **成长硬暂停（`Scripts/systems/CropGrowth.gd`）**：
  - 仅在 GROWING 受约束；GERMINATING 仍 5s 照常推进；MATURE / MUTATING / MONSTER 时间线不变；BossPlot 不走 CropGrowth，霸主仪式/BOSS/D-030 全部不变。
  - GROWING 门槛：`water_units >= data.water_required` 且 `pest_count == 0`；任一不满足则 `growth_elapsed` 不增加、状态保持 GROWING、progress 冻结（`get_progress` 自然停止）；`is_growth_paused()` 为同判定只读查询；`watered_ok` 保留（到达成熟点置 true）。
  - **D-032**：删除 D-019「成熟时缺水 → 成长耗时 ×1.5（只罚一次）」与 `water_penalty_applied` 字段及 plant()/tick()/_reset()/compute_care_score() 的全部引用，不留兜底；浇水并清完害虫后从冻结进度继续，不重算、不额外加时；不浇水/有虫者不会因等待而成熟，`growth_total` 不被修改。`state_time += delta`、浇水冷却倒计时、water()/fertilize()/co_plant()、try_spawn_pests()/add_pests()/remove_pest()、can_harvest() 行为保持；暂停期间仍可浇水/施肥/套种，不冻结冷却。
  - 标签四态：GROWING 且暂停 → 只缺水 `缺水暂停` / 只有害虫 `虫害暂停` / 两者都有 `缺水+虫害暂停`；条件都满足 → `成长中`。Plot.get_prompt()/get_crop_status_text() 自动读取该标签（现有 HUD 交互提示 + 顶部 CropInfo 链路），未新增 HUD 节点/信号/toast，HUD 布局/字体/autowrap 不变。
  - 品质与数值：care 仍为 40 基础 + 水 20 + 肥料每次 15（最多 30）+ 无虫 20（上限 100），只删除对已废除惩罚字段的判断；胡萝卜 45 / 南瓜 82·90、生长 10/15s、发芽 5s、窗口 5s、预警 5s、浇水冷却 5s、水需求 1、肥料 2 次/价格、虫率/数量全部不变。
  - DevTools：`--grow-plots` 仍只调用 `debug_advance` 推进时间，**不会自动浇水/清虫**；未浇水/有虫作物会停在 GROWING，调试/截图需真实照料或测试显式布置。
- **害虫 Ladybug 视觉（`Scripts/view/PestVisual.gd` + `Scenes/Props/Pest.tscn`）**：
  - 素材：`Ladybug by Poly by Google - 0k_YwE0g_C9.glb` 从 `Assets/_inbox/` 复制到 `Assets/Models/Props/Pest/Ladybug.glb`（原包保留、不入 git）；**Poly by Google，CC-BY 3.0（必须署名）**，`SOURCE.txt` 第 12 行 CC-BY 段；署名原文 `Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)`；未修改模型/贴图/材质。
  - 引擎 probe 实测：1 个 glTF 节点/场景、1 网格节点、2 surfaces、**760 tris**、2 材质（lambert2SG/lambert3SG）、1 张内嵌 PNG 贴图（ladyBugTxt）、0 动画、0 骨骼；原始世界 AABB pos=(-0.699212,-0.074549,-0.585715) size=(1.398424,0.519094,1.25082)（约 1.398×0.519×1.251m）；初查 691 顶点。
  - `Pest.tscn`：保留根 Area3D、唯一 CollisionShape3D（SphereShape3D 0.18、layer 2、mask 0、monitoring false、monitorable true）与 `Visual`；`Visual` 挂 `PestVisual.gd`；旧红球 `Visual/Body` 保留为 fallback。`PestVisual`（Node3D、纯视觉、无碰撞）在 `_ready()` 调用 `_build_visual(MODEL_PATH)`，先清理旧 `Model` 并恢复 Body，再 `ResourceLoader.exists` + `load` + `as PackedScene` + `instantiate()` 安全加载；正常在 `Visual/Model` 下实例化并隐藏 Body；合并可见 MeshInstance3D AABB，将最长边归一到 `TARGET_SIZE=0.30`、三轴居中到 Visual 原点（不贴地）；缺失/失败只显示旧红球（无残留 Model、0 SCRIPT ERROR）；`_build_visual(missing)` 可验证回退、`_build_visual()` 重建恢复；只读 `get_visual_mode()`/`get_model_path()`/`is_visual_fallback()`。不改模型朝向/不加 yaw；不加动画/粒子/受击闪色/碰撞。
  - `Pest.gd` 逻辑/HP 5/`_radius=0.55`/`_height=0.35`/`_speed=0.8`/Area3D layer 2/`pests` 组/`take_damage`→`on_pest_killed`/`get_aim_plot` 全部不变，仅更新过时顶部注释；`Plot._spawn_pests`/`_clear_pests`/`on_pest_killed`/虫率/数量/瞄准不改。
- **Credits / 许可**：`Assets/Licenses/CREDITS.md` 登记 Ladybug 行 + 必须展示署名第 20 条 + 完整性说明（D-032、单项例外、当前完整署名数 20）；`Scripts/ui/CreditsPanel.gd` 的 `CREDITS_HEADER` = `素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）`，`CREDITS_ENTRIES` 19 → 20（末尾 Ladybug 原文，不重排；第 19 条仍 Antler）；README 同步 Ladybug 清单/署名原文/当前制作名单 20 条；`docs/ASSET_LIST.md` P1 害虫模型行改为 D-032 已接入（保留 D-028 历史与其它素材永久取消）。**不修改 `_inbox/SOURCE.txt`/原包/其它许可条目。**
- **测试/验收**：`check` PASS（0 project errors、1 条证书噪声）；**15/15 PASS、断言总数 9881、0 FAIL**（m2_growth 94→185、m2_plot 177→272、m3_coplant 465→507、m5_run_flow 220→223、m5_inventory 1936→1964、arch_layers 845→930；其余 9 项不变；D-031 的 9537、D-030 的 9499 等仅历史）；真实窗口探针 `Tests/_tmp/d032_growth_probe` 两分辨率各 **118 checks / 0 failed**；perf：1280×720 avg_fps 298.9 / Engine fps 116 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 300.2 / Engine fps 102 / draw_calls 115 / primitives 6250；日志仅证书白名单噪声、0 SCRIPT ERROR；D-030 回归探针（Credits 断言改 20 + Ladybug 检查）两分辨率各 **240 checks / 0 failed**；D-031 文本探针两分辨率各 **134 checks / 0 failed**；5 张 `m5_d032_*` 截图已落盘（见下）。
- **提交（本地，默认不推送）**：D-032 feat/test/docs 提交见文末「最近提交」；不提交 `_inbox/`、`Ladybug.glb`、`.import`、临时探针/日志、任何二进制。

## D-033 商店文本修正 + 水肥成功文本 + 肥料一次性 +30 + 核心死亡位置（用户拍板，2026-12-16；下一编号 D-034）

- **用户确认与范围**：用户已确认 D-032 试玩手感通过；本轮只做 4 组修正（两项商店描述、普通地块水肥成功文本、肥料一次性 +30 与连带台词/提示、核心死亡位置落点）；不改 M6 打包/PLAY.txt/正式音频/NPC 动画/菜单/设置/音频/Boss 招式/关卡/HUD 布局/Credits/许可/素材；测试仍 15 个文件。
- **自动售货机描述（逐字）**：S01 `pitchfork` 草叉（20 金）`可以用来对付害虫，也可以用来对付作物`；S06 `pistol` 手枪（150 金）`七步之内，枪又准又快`；其余 7 项描述、名称/实际价格/顺序/解锁/购买规则、步枪 `price_text` `300金且物品栏内至少有一个基础核心`、`ShopPanel` 逻辑/布局不变。
- **成功文本**：普通地块 `浇水成功！` / `施肥成功！`；失败/冷却/已够水/空地不变（第 2 次施肥 `施肥已达上限（1/1）`、已够水 `水量已够（1/1）`）；BossPlot 仪式成功 `仪式 1/3 完成：已浇水` / `仪式 2/3 完成：已施肥` 不变。浇水/施肥成功提示不新增 HUD 节点/不改布局（HUD 根仍 15 节点）。
- **肥料一次性 +30**：`Resources/Crops/carrot.tres`/`pumpkin.tres` 与 `CropData.gd` 默认 `fertilize_max` 2→1；每株（含混种体，1 次共享、套种不重置）只能施肥 1 次，第 2 次失败且不消耗。删除 `FERTILIZE_BONUS`/`FERTILIZE_BONUS_CAP`；`compute_care_score()` 只保留 40 + 水 20 + 无虫 20（正常成熟 care 80，不再 95/100）；`quality_multiplier()` 与南瓜基础品质价 60×倍率等品质基础计算保留。新增 `CropGrowth.FERTILIZE_VALUE_BONUS := 30`：`get_harvest_price()`/`harvest_early()` 在基础/品质价后 +30（不进品质倍率）；`Plot.on_monster_killed()` 在 `RunState.core_value(base_price, care)` 后 +30（基础/强化都适用，不改公式）。未施肥/施肥：收获 45/75、82/112；掉核 136/166、408/438；霸主核心 value=-1 不 +30，BossPlot 不接入肥料规则。`RunState.get_item_use_hint("fertilizer")` = `左键：对作物施肥（每株最多 1 次，收获售价 +30）`；阿豆组 1 第 3 句 = `也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。`（组名/句数 4/5/3/3/1、16 句、触发/API/其它 15 句不变）。
- **核心死亡位置落点**：`Plot.on_monster_killed()` 在重置前记录 `monster.global_position`（异常时最后已知位置，不退回田地中心）；`CorePickup` xz = 死亡 xz，从死亡位置朝下对物理层 1 body 求地面（忽略 Area、排除玩家/怪物/霸主），命中 `y=地面+0.35`，无地面/无命中（测试）`y=死亡 y+0.35`；删除旧田地中心落点。`Boss._die()` 调 `plot.on_boss_defeated(global_position)`；`BossPlot.on_boss_defeated(death_position := Vector3.INF)` 用传入位置，未传用有效 `_boss.global_position`，否则 BossPlot 自身；`BossCorePickup` 用死亡 xz + 地面 +0.35（Boss 空中死亡也落地）；彻底删除 `_find_boss_core_drop_position()` 与 `_ground_position_at()` 旧玩家侧代码。掉落类型/数量/概率、二阶段召唤精英无 plot/无掉落、E 拾取方式/回调时序不变。
- **测试/验收**：`check` PASS（0 project errors、1 条证书噪声）；**15/15 PASS、断言总数 10005、0 FAIL**（m1=16、m2_growth=198、m2_plot=303、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=993；D-032 的 9881 仅历史）。真实窗口探针 `Tests/_tmp/d033_probe` 两分辨率各 **156 checks / 0 failed**；回归探针（更新后重跑）D-031 文本 134×2、D-032 成长 118×2、D-030 Boss 242×2；日志仅证书白名单噪声、0 SCRIPT ERROR；5 张 `m5_d033_*` 截图已落盘（1920×1080）；旧 D-032 截图未重拍/已恢复为历史原图。
- **提交（本地，默认不推送，D-033）**：`c8887aa`（feat(m5)：商店文本/水肥成功提示/肥料一次性 +30/核心死亡位置落点）· `ed4652a`（test(m5)：文本/肥料/掉落位置断言适配并重算全量断言）· docs 交接收尾（本文件所在提交，含 5 张 `m5_d033_*` 截图）；未提交临时探针/日志/二进制；未 push/force。下一步编号 **D-034**。

## D-028 最终 Level01 布局与环境套件永久取消（用户亲手设计，2026-12-15）

- **最终布局**：删除 `Geometry/CoverA`–`CoverF`，只保留 `CoverG (-3,0.3,11)`；`BossPlot (4.8138185,0,0)`；`ShopTerminal (-5.269635,0,10.200746)`。最终基线：`Player (0,1.05,13)`（初始 yaw 0，朝 -Z）、`Plot01 (-10,0,-3)`、`Plot02 (-6,0,-3)`、`Plot03 (-10,0,1)`、`Plot04 (-6,0,1)`、`BossPlot (4.8138185,0,0)`、`CrashedShip (-5.8,0,13)`、`GuideNPC (-1.8,0,11.9)`；四墙、`PlatformA/B`、`StepA/B` 不变。其余节点未动。
- **售货机朝向**：`ShopTerminal.gd` 的 `MODEL_YAW_DEGREES := 180.0`；模型背靠飞船「瓜豆号」，正面朝世界 **-Z**（与玩家初始朝向一致），不自动面向玩家/出生点；D-027 的 `-63.4°` 与旧位置 `(2,0,12)` 仅历史。`TARGET_HEIGHT=2.0`、AABB 归一/贴地/居中、回退黄盒、`Body/Shape`、E 提示与 9 项面板逻辑不变。
- **plot_id**：`Level01/Props/BossPlot` 场景补回 `plot_id = "boss"`；`BossPlot.gd` 未导出该属性（未改脚本），`m5_tutorial_test`/`d028_layout_probe` 按 Level01.tscn 节点块源断言；`BossPlot` 仍 `extends Interactable`。
- **环境套件永久取消**：D-028 用户拍板以后都不加环境套件，同时取消 HDRI、不导入新美术素材（永久，不是暂缓）；只用现有灰盒物块和已接入 Prop；`Scenes/World/LevelArtRoot.tscn` 保留为未使用历史文件、不实例化；`ASSET_LIST`/`ENVIRONMENT_SLOTS`/`VS_PLAN` 的环境套件 P0 与 HDRI 计划作废；CREDITS 不变（D-027 后无新素材）。
- **提交/工作区**：`project.godot` 的 InputEventKey 编辑器格式重排已还原、不提交；`Level01.tscn` 保留编辑器写入的 `uid`/每节点 `unique_id`；D-027 已独立提交（`e00f16e`/`b34868e`/`7bd12f8`）；D-028 提交见文末。

## D-029 游戏外壳与音频总线（用户拍板，2026-12-15）

- **用户拍板/范围**：M4 按缩减范围关闭（D-028 布局定稿；**光照/雾/后处理跳过，不做**；环境套件/HDRI 永久取消、以后也不加）；M5 第一个任务 = 游戏外壳；MainMenu 为项目主场景；保留 `--shot`/开发直进 Level01 旁路；本轮只搭音频总线/设置系统，不下载/接入正式音效或音乐；设置只做三路音量 + 全屏 + 操作说明；制作名单显示 CREDITS.md 全部 18 条必须展示署名（D-029 当时；D-030 起 19 条含 Antler）；不改玩法/数值/15 item_id/自动售货机 9 项/霸主核心流程/HUD 布局与操作行/键位（ESC 语义除外）/Level01 布局；测试文件仍 15 个。
- **启动/主场景**：`project.godot` `run/main_scene`=`res://Scenes/UI/MainMenu.tscn`；autoload 追加 `GameSettings`；MainMenu（CanvasLayer layer 40、`main_menu` 组）鼠标可见；开始游戏→`RunState.reset_run()`→`paused=false`→`change_scene_to_file("res://Scenes/World/Level01.tscn")`（Player 捕获鼠标）。`PauseMenu` 为 Level01 根下实例（layer 40、`pause_menu` 组、PROCESS_MODE_ALWAYS、初始隐藏）；`Level01.tscn` 只追加此根实例，D-028 坐标/几何未动。D-029 未改 `project.godot` 的 InputEvent 序列化。
- **新文件**：`Scenes/UI/{MainMenu,PauseMenu,SettingsPanel,ControlsPanel,CreditsPanel}.tscn` 与 `Scripts/ui/` 对应脚本、`Scripts/autoload/GameSettings.gd`、工程根 `default_bus_layout.tres`；新增脚本 `.gd.uid` 入库；无新素材/字体/二进制。共享 Settings/Controls/Credits 面板由 MainMenu/PauseMenu 实例复用，默认隐藏、`mouse_filter=STOP`、不自行暂停/改鼠标；菜单打开子面板时隐藏菜单标题/按钮，子面板用 BackButton 或父菜单 ESC 关闭。
- **ESC 优先级**：PauseMenu 可见→有子面板则关子面板，否则 `close()`，均标记 handled；PauseMenu 不可见→树已暂停直接 return（ShopPanel/ResultPanel/失败面板自行处理）→有可见 `shop_panel`/`result_panel` 直接 return→否则 `open()` 并标记。`PlayerController` 临时 ESC 鼠标切换分支已删除；失败面板仍不可 ESC，通关/自动售货机面板 ESC 不变；子面板在暂停树中仍可交互。
- **设置/音频**：GameSettings 默认 Master/Music/SFX=1.0、fullscreen=false；`user://settings.cfg`（`audio/{master,music,sfx}`、`display/fullscreen`；是配置不是存档）；API `get_volume_linear`/`set_volume_linear`/`get_fullscreen`/`set_fullscreen`/`reset_to_defaults`/`load_settings`/`save_settings`；缺失/非法值回默认并 clamp 0..1；音量立即写 AudioServer（0 用 0.0001 下限）；headless 全屏只记录偏好。`default_bus_layout.tres` = Master(0)/Music(1)/SFX(2)，Music/SFX send 到 Master，无效果器；Sfx 6 个池播放器全部 `bus="SFX"`，4 个占位音效/音量/池不变；Music 留空，不新增音频文件/正式素材/音乐播放器。
- **设置/说明/名单内容**：SettingsPanel 滑条 0..100 step 1、标签 `主音量：%d%%`/`音乐音量：%d%%`/`音效音量：%d%%`、`全屏`/`恢复默认`/`返回`；ControlsPanel 12 行（移动/视角/冲刺/跳跃/E/左键/1-5/Q/F ESC/R/F3）；CreditsPanel 显示 CREDITS.md 18 条必须展示署名（D-029 当时；D-030 起 19 条含 Antler；可滚动、不打开浏览器）；HUD 底部操作行保持 D-025 逐字不变。
- **DevTools/dev.ps1**：只读 `is_shot_mode()`/`should_skip_menu()`；`--keep-menu`（-KeepMenu）保留主菜单且不应用开发覆盖，帧计数/截图照常；`--open-menu=<pause|settings|controls|credits>`（-OpenMenu）在 Level01 第 8 帧打开 PauseMenu + 子面板（无 pause_menu/未知值 WARNING 跳过）；未知值在 --shot 下 WARNING；均仅 --shot 生效。`--shot` 正常启动等待 MainMenu 旁路到 Level01：等待期间 DevTools 不计数、不应用覆盖、不打印覆盖 ERROR，Level01 ready 后才应用并开始计数；MainMenu 换场景延迟到场景树安全时机（避免 remove_child busy）；`-Scene` 探针行为不变；`_apply_dev_overrides()` 仍可直接调用。dev.ps1 保持 UTF-8 BOM。
- **验收（D-029 当时；历史标注）**：15/15 PASS、断言 8993、0 FAIL（m5_run_flow 220、m5_tutorial 1802、m5_hud 2478、arch_layers 675，其余不变；D-028 8699 为历史；D-030 后为 9499、m4_boss 315、m5_tutorial 1829、m5_hud 2521、arch_layers 845）；真实窗口探针 `Tests/_tmp/d029_menu_probe` 1280×720 / 1920×1080 各 89 checks/0 failed（MainMenu 点击开始/真实 W 移动/ESC 暂停/设置滑条与 AudioServer 一致性/全屏开关/恢复默认/操作说明/18 条名单（D-029 当时；D-030 起 19 条）/ShopPanel 与失败面板 ESC 优先级/R 重开/返回主菜单/5 图标 UPDATE_ONCE；日志仅证书噪声、0 SCRIPT ERROR；perf avg_fps 322.6@1280、326.1@1920，活动粒子 0）；5 张 `m5_d029_*` 截图已落盘；旧 D-028 探针/截图保留历史。
- **提交**：D-029 feat `27ca304`、test `ede2930`、docs 交接收尾（本文件所在提交）；D-027 `e00f16e`/`b34868e`/`7bd12f8`；D-028 `7025af0`/`bec0ca4`/`f6cee95`。未推送、未 force push。

## 自动售货机外观（D-027；D-028 已更新位置/朝向）

- **请求（D-027 历史）**：2026-12-15 用户要求把已下载的 Vending Machine 美术资源加载到自动售货机；只做世界外观，不改自动售货机面板 9 项/价格/解锁/金币规则、提示、交互距离、`Body/Shape` 碰撞与 Level01 布局。
- **素材**：`Assets/Models/Props/VendingMachine/VendingMachine.glb`（源 `_inbox/Vending Machine by J-Toastie - ZhziWexNWk.glb`）；J-Toastie，**CC-BY 3.0（必须署名）**，来源 `https://poly.pizza/m/ZhziWexNWk`；已登记 CREDITS/README/ASSET_LIST 并加入署名原文。`_inbox` 当前无未登记候选。
- **探针**：2 个网格节点、5 surfaces、2383 tris、4 材质（VendingMachine_Albedo / Metal / Numbers / Black）、1 贴图、0 动画；原始 GLB 世界 AABB 约 2.17×3.21×1.09m。
- **场景**：根 `Node3D` + `Visual`（空容器）+ `Body`（StaticBody3D）+ `Shape`（BoxShape3D 0.8×2.0×0.4，y=1）；旧黄色 `Mesh`/`BoxMesh` 已移除；碰撞层/位置/尺寸与交互距离 2.5m 不变。
- **运行时（D-027 基础；D-028 朝向更新）**：`_ready()` 保留提示 `自动售货机：按 E 打开（购买种子/武器/补给）` 后加载模型；`_try_load_model`（exists + load + instantiate + 类型检查）→ `_collect_mesh_aabb`（含节点变换）→ `Visual/Model` 枢轴；高度归一到 **2.0m**、底部 y=0、水平居中原点；模型正面局部 +Z 绕 Y 旋转 **180.0°**（D-028），背靠飞船、正面朝世界 -Z；D-028 实测 AABB 1.353×0.677m（未旋转 footprint，高度 2.0m）。模型缺失/失败构建 `FallbackBox`（旧黄盒尺寸/位置、无碰撞、不报错），重建后恢复模型；只读接口 `get_visual_mode()` / `get_model_path()` / `is_visual_fallback()` / `get_visual_node()`。`interact()` 逻辑未变。
- **验收（D-033 当前）**：`arch_layers_test` 993 断言（含 D-027/D-028 ShopTerminal 契约、D-029 外壳契约、D-030 Boss/Antler/HUD BossWarning/许可契约、D-032 成长硬暂停/PestVisual Ladybug/fallback/Credits 20 契约与 D-033 商店文本/肥料/核心落点契约）；全量 15/15 PASS、**10005** 断言；D-033 探针各 156 checks / 0 failed；D-032 回归各 118 checks / 0 failed；D-031 回归各 134 checks / 0 failed；D-030 回归各 242 checks / 0 failed；D-029 探针各 89 checks / 0 failed（历史标注）；布局基线 D-028 探针各 146 checks / 0 failed、D-027 当时 29 checks 仅历史；当前截图 5 张 `m5_d033_*`（旧 `m5_d032_*`、`m5_d031_*`、`m5_d030_*`、`m5_d029_*`、`m4_d028_*`、`m3_d027_*` 历史）。

## HUD（D-025/D-026/D-030；`Scenes/UI/HUD.tscn` + `Scripts/ui/HUD.gd`；逻辑画布 1152×648，1280×720/1920×1080 等比缩放）

- **层级/保留**：HUD layer 10、`SpeechBubble` layer 9；保留 `HPBar`+`HPText`（16..248 × 12..42）、`TimerLabel`（y=48）、`Debug`（y=78，F3 默认隐藏）、`Prompt`（476..506）、`AmmoInfo`（892..1136 × 508..538）、`GoldLabel`（892..1136 × 544..574）、`BossBar`（256..896 × 10..34）、`CropInfo`（592..1136 × 12..40）、`Crosshair`、`Toast`（256..896 × 372..408）、`HitFlash` 原位/原样；**D-030 新增 `Root/BossWarning`（96..1056 × 224..278、26px、outline 6、默认隐藏、mouse_filter=IGNORE、屏幕中间偏上，不遮 Crosshair/Toast/Prompt/ItemBar；`show_boss_warning(text, duration=3.0)` 以 delta 计时显示满 duration 秒、`clear_boss_warning()` 立即隐藏；`show_toast` 不覆盖；不暂停/不改鼠标/不拦截输入；HUD layer 仍 10）**；所有 HUD `Control` `mouse_filter=IGNORE`；不做拖拽/点击。D-026 新击败 toast 在 20px 下实测宽高落入 Toast 标签、无 autowrap（`m5_hud_test` 锁定）。
- **5 格物品栏**：`Root/ItemBar`（HBoxContainer，底部居中：x=326..826、y=520..612；5 个 `ItemSlot1..5`，各 92×92、间隔 10、底 -36）。每槽：`Number`（槽内 8,4 / 24×22，1–5 常驻）、`SeedBadge`（槽内 58,4 / 28×22，文本 `种`，仅三种子且槽非空时可见）、`Icon`（`ItemIcon3D`，非空槽懒创建 1 个、空槽释放，子序 `Icon(0) < Number(1) < SeedBadge(2)`）。样式：选中（含空槽）= 橙金 `Color(1, 0.88, 0.4)` 边框 2 + 略亮底；非选中非空 normal；非选中空槽 empty；数字常驻；初始 5 空、第 1 格 selected。空槽释放 Icon/视口；同槽非空换物复用同一 Icon 再 `setup(new_id)`；5 槽最多 5 组件/5 SubViewport；**D-026：5 格全是物品时 5 个 3D 图标、5 个 SubViewport**。
- **左下 `Root/ItemInfo`**：16..316 × 510..604（300×94、14px、autowrap、outline 3）：空槽 `当前物品：空`；非空 `当前物品：<名>` + 换行 + `RunState.get_item_use_hint(item_id, value)`；D-026 boss_core 两行为 `当前物品：霸主核心` / `带回阿豆（F）结算`。
- **底部操作行 `Root/Controls`**：16..1136 × 618..640（13px、单行居中不换行、实测文本宽 576<1120 不截断）：逐字 `WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付`（D-026 未改）。
- **刷新与接口**：HUD 只订阅 `RunState.inventory_changed`（同步 5 格/高亮/图标/角标/ItemInfo/金币；暂停中购买也立即刷新）与 `health_changed`；金币另有 `_process` 兜底；`AmmoInfo` 由 PlayerTool 更新并订阅 `inventory_changed`。只读测试接口：`get_item_slot_state(slot)`（1..5；13 键；越界 `{}`）、`get_item_info_text()`、`get_controls_text()`；D-030 另有 `get_boss_warning_text()`、`is_boss_warning_visible()`。
- **`ItemIcon3D`（D-026：15 配置、全部模型路径）**：透明 SubViewport 256×256 + 正交 3/4 相机（yaw 32°/仰角 22°）+ 灯光；`UPDATE_ONCE` 一次性渲染（非 `UPDATE_ALWAYS`）；`ResourceLoader.exists` + 失败安全回退 `Fallback`；4 武器与 carrot/pumpkin 原配置不变；`carrot_seed`/`pumpkin_seed`/`boss_seed`/`fertilizer`/`medkit` 原配置保留；**新增** `mushroom`→`Items/Mushroom/Mushrooms.glb`（yaw 18、fill 0.88、exp 1.0、symbol 菇）、`base_core`→`Items/BaseCore/Gem.glb`（fill 0.84、symbol 核）、`elite_core`→`Items/EliteCore/GemGreen.glb`（fill 0.86、symbol 强）、`boss_core`→`Items/BossCore/Jewel.glb`（fill 0.86、symbol 霸核）；15 个非空路径存在；未知 item 仍 `?`；四个新项 fallback 符号保留给模型缺失/缺失 override；种子 fill 明显小于收获物 0.88。
- **自动售货机面板（`ShopPanel`）**：9 项动态构建（顺序同 `SHOP_ITEMS`）；锁定商品灰显/禁用 + 条件提示原文；`open()` 仅 visible 或 `get_tree().paused` 时拒绝；购买成功立即 `refresh()`；9 项在逻辑 1152×648 实测面板 1040×541、全部单行可点、不遮挡 Message/CloseButton；未加 ScrollContainer；只读 API 保留。

## 素材与许可（D-026/D-027/D-030/D-032）

- **D-026 新增四件**（均未修改模型，仅缩放/朝向；AABB 归一；许可见 `Assets/Licenses/CREDITS.md`）：
  - `Assets/Models/Items/Mushroom/Mushrooms.glb`（源 `_inbox/Mushrooms by Danni Bittman - f35tumnmt3N.glb`）：Danni Bittman / **CC-BY 3.0（必须署名）**；世界蘑菇（替代旧 Stem/Cap 占位）、掉落物、HUD 图标、第一人称手持；probe 1200 tris / 3 材质 / 0 贴图 / 0 动画 / 原始 AABB≈0.64m；世界 AABB 归一到约 0.42m。
  - `Assets/Models/Items/BaseCore/Gem.glb`（源 `_inbox/Gem by Poly by Google - 09p9-Mnp4Sc.glb`）：Poly by Google / **CC-BY 3.0（必须署名）**；基础核心 CorePickup（替代旧青球）、掉落物、HUD 图标、手持；probe 1126 tris / 1 材质 / 0 贴图 / 0 动画 / 原始 AABB 约 221493 单位；CorePickup 目标 0.32m。
  - `Assets/Models/Items/EliteCore/GemGreen.glb`（源 `_inbox/Gem Green by Quaternius - kbgiCMzdxg.glb`）：Quaternius / **Public domain / CC0（SOURCE 无 [CC-BY] 标记；保留礼节署名）**；强化核心（替代旧橙金球，视觉约 1.3×）、掉落物、HUD 图标、手持；probe 62 tris / 1 材质 Atlas / 1 贴图 / 0 动画 / 原始 AABB≈0.0056m；CorePickup 目标 0.416m（ELITE_SCALE=1.3）。
  - `Assets/Models/Items/BossCore/Jewel.glb`（源 `_inbox/Jewel by Zsky - KfOELiDp7l.glb`）：Zsky / **CC-BY 3.0（必须署名）**；霸主核心（第 15 个物品）Boss 掉落/ItemPickup/HUD 图标/手持；probe 92 tris / 1 材质 Red_Jewel02 / 0 贴图 / 0 动画 / 原始 AABB≈5.75m；ItemPickup size 0.38m。
- **D-025 素材保留**：`Assets/Models/Items/Medkit/FirstAidKit.glb`（Quaternius，CC0）与 `Assets/Models/Items/Fertilizer/FertilizerBag.glb`（Quaternius，CC0）；其余武器/作物/怪物/BOSS/宇航员/飞船/Kenney VFX+音效沿用。
- **安全回退**：Mushroom 旧的程序化 Stem/Cap 仅模型缺失时在运行时构建，正常只显示新模型；CorePickup 旧青/橙金发光球仅模型缺失时构建；ItemPickup 15 项全部 GLB，模型缺失/未知回退彩色符号球；ViewModel 资源缺失/空槽/未知隐藏（不报错）；干净 clone 无 `Assets` 时游戏与测试仍能启动。
- **D-027 接入**：`Vending Machine by J-Toastie`（CC-BY 3.0）已接入 `ShopTerminal` 并登记 CREDITS + 必须展示署名；原包留 `_inbox`；未修改模型，仅运行时缩放/朝向。
- **D-030 Antler**：`Assets/Models/Props/Antler/Antler.glb`（源 `_inbox/Antler by Poly by Google - bZJwq9J1glX.glb`）：Poly by Google / **CC-BY 3.0（必须署名）**；仅 Boss 地刺视觉（BossVisual 运行时加载，AABB 高度归一到 1.2m；缺失/失败不生成 Antler、红圈照常、0 SCRIPT ERROR）；probe 424 tris / 1 网格节点 / 1 surface / 1 材质 lambert2SG / 0 贴图 / 0 动画 / 原始 AABB 22.29×40.71×21.08m；已登记 CREDITS 登记表 + 必须展示署名 + README + ASSET_LIST；游戏内 CreditsPanel 由 18 → 19 条；SOURCE.txt 第 11 行 CC-BY 段（后面的 Public domain 段不适用）。
- **D-032 Ladybug**：`Assets/Models/Props/Pest/Ladybug.glb`（源 `_inbox/Ladybug by Poly by Google - 0k_YwE0g_C9.glb`）：Poly by Google / **CC-BY 3.0（必须署名；SOURCE.txt 第 12 行 CC-BY 段）**；仅害虫 Pest 世界视觉（`PestVisual.gd` 运行时加载；合并可见 AABB 最长边归一到 0.30m、三轴居中；旧红球 `Visual/Body` fallback；缺失/失败只显示旧红球、0 SCRIPT ERROR；重建恢复）；probe：1 个 glTF 节点/场景、1 网格节点、2 surfaces、760 tris、2 材质 lambert2SG/lambert3SG、1 张内嵌 PNG 贴图 ladyBugTxt、0 动画、0 骨骼、原始 AABB pos=(-0.699212,-0.074549,-0.585715) size=(1.398424,0.519094,1.25082)（初查 691 顶点）；已登记 CREDITS 登记表 + 必须展示署名（第 20 条）+ README + ASSET_LIST + 游戏内 CreditsPanel（19 → 20 条；第 19 条仍 Antler；header `全部 20 条必须展示署名`）；**D-028 新美术永久取消对其它素材仍有效，Ladybug 为单项例外**；未修改模型，仅运行时缩放/居中。
- 原始包留 `Assets/_inbox/`（含 `.gdignore`）；D-026 四件、D-027 Vending Machine、D-030 Antler 与 D-032 Ladybug 许可登记于 `Assets/Licenses/CREDITS.md`（含“必须展示的署名”，当前 20 条）与 README 许可段；`SOURCE.txt` 对应条目原文留存；`_inbox` 当前无未登记候选。

## 第一人称 ViewModel（D-026）

- `Scripts/player/ViewModel.gd` 沿用 `TOOL_MODELS` 常量并扩到 15 个 item_id；4 工具/武器配置不变（手枪 yaw=+90 的 D-020 守卫保留）；其余 11 项全部有配置：`carrot_seed`→Carrot.glb、`pumpkin_seed`→Pumpkin.glb、`boss_seed`→Boss/Pumpkin/Pumpkin.glb、`carrot`→Carrot.glb、`pumpkin`→Pumpkin.glb、`mushroom`→Mushrooms.glb、`base_core`→Gem.glb、`elite_core`→GemGreen.glb、`boss_core`→Jewel.glb、`fertilizer`→FertilizerBag.glb、`medkit`→FirstAidKit.glb。
- 非工具项使用 `normalize` 目标 AABB 最长边（0.10 / 0.10 / 0.12 / 0.19 / 0.16 / 0.15 / 0.11 / 0.143 / 0.16 / 0.15 / 0.13）、yaw/pitch/roll、`center=true` + `target_center=(0.22,-0.06,-0.30)`（carrot 为 (0.23,-0.07,-0.32)）、`recoil=false`；boss_core 朝 yaw 50°/pitch -15°/roll 15°。纯视觉、只读 `RunState`；D-037 起草叉/喷壶/肥料袋/医疗包有一次性使用动画（Mount 局部旋转/位移），仍不做手臂/骨骼动画；选中即切换，空槽/未知/资源缺失隐藏；同一时间 Mount 下只保留 1 个模型；`tool_used` 后坐力只作用于工具/武器。
- 真实窗口/测试已验证 11 个非工具物品实际切换（医疗包、肥料、三种种子、两种作物、蘑菇、基础/强化/霸主核心）与空槽隐藏。

## DevTools / dev.ps1（D-025/D-026；D-029 新增 --keep-menu/--open-menu；D-030 --boss-telegraph 新 kind / --boss-phase2 新转阶段）

- 新参数（D-025）：`--grant-items=<item_id[=value],...>`（`-GrantItems`）、`--select-slot=<1..5>`（`-SelectSlot`）、`--drop-item`（`-DropItem`）、`--deliver-item`（`-DeliverItem`）；旧 `--fertilize`/`-Fertilize` 删除。**D-026**：`--grant-items` 支持全部 15 个 item_id（含 `boss_core`；value 省略时 boss_core 无默认、保存 -1/-1）；`--guide-group=4` 只置 `boss_defeated`/`run_active=false` 等标记，不生成核心、不自动结算、不置 `boss_result_shown`；`--deliver-item` 在阿豆旁且选中 `boss_core` 时走新的 F 交付结算；`--result` 仍可调试直开。无 `--shot` 零副作用。
- 其他适配：`--grant-tools` 逐件加 4 工具/武器（不 dedup）并自动选中最后加入项；`--give-seeds`/`--grant-seeds` 映射为种子物品并自动选中最后加入项；`--seed`/`--tool` 选中第一个对应槽；`--cores`/`--elite-cores`/`--boss-seed` 入栏并自动选中；`--use-tool` 第 14 帧 = 使用当前选中物品；`--ritual` 第 12 帧走选物品左键流程并快进破土；帧触发：`--interact` 10、`--grow-plots`/`--ritual` 12、`--use-tool` 14、`--boss-telegraph`/`--boss-phase2`/`--deliver-item` 16、`--harvest`/`--result`/`--failure` 18、`--drop-item` 20。`--guide-group` 与授权类执行顺序：授权按 CLI 顺序 → `--seed` → `--tool` → `--select-slot`（最后）→ `--guide-group`。
- 守卫：`--interact-count` 遇暂停停止；组 4 交付前 E 只轮播最后一句（`-InteractCount 2` 不再结算）；`--tutorial` 强制气泡自动首显、`--shot` 默认抑制；`DevTools` 为 `PROCESS_MODE_ALWAYS`，暂停时仍可截图/退出；暂停时 `PlayerTool.debug_use_tool()/debug_drop_item()/debug_deliver()` 返回 false；`dev.ps1` 必须 UTF-8 with BOM；`-SelectSlot` 传 0 表示未指定。
- **D-029 菜单参数**：`--keep-menu`（`-KeepMenu`）保留 MainMenu、不应用开发覆盖，帧计数/截图照常；`--open-menu=<pause|settings|controls|credits>`（`-OpenMenu`）在 Level01 第 8 帧打开 PauseMenu（若未打开）及对应子面板；无 pause_menu/未知值 WARNING 跳过；未知值在 `--shot` 下 WARNING。默认 `--shot`（不带 `-Scene`/`-KeepMenu`）会由真实主场景 MainMenu 旁路到 Level01；等待期间不计数、不应用覆盖、不打印覆盖 ERROR，Level01 ready 后才应用并开始计数；`-Scene` 探针行为保持；MainMenu 换场景用延后调用避免 `_ready` 中 remove_child busy。`dev.ps1` 新增 `-KeepMenu`/`-OpenMenu`，保持 UTF-8 BOM。
- **D-030 Boss 参数**：`--boss-telegraph=<charge|spikes|spores|quake>`（`-BossTelegraph`，第 16 帧；slam 删除、未知值 WARNING 跳过；spikes=表面红圈+地刺 HUD 字幕、quake=全地面红区+高台安全标记+震地 HUD 字幕、spores=5 条扇形前摇、charge=红线）；`--boss-phase2`（`-BossPhase2`）调 `debug_enter_phase_two()` 走 D-030 转阶段（SHIFT/召唤/重置/新 toast）；`DevTools.BOSS_TELEGRAPH_VALUES`。

## 验收基线（2026-12-17，D-037 后）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check                          # 期望 RESULT: PASS (0 project errors)
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check -Scene res://Tests/<name>.tscn -Frames 900 -NoImport
```

D-037 后当前：`check` PASS（0 project errors、1 条证书噪声）；**15/15 测试 PASS、断言总数 10015 / 0 FAIL**（分项：m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=997；以上为 2026-12-17 全量复跑结果）。测试文件仍 15 个、不增删；D-037 新增 4 条 ViewModel 使用动画契约断言（arch_layers 993→997，总 10011→10015）；D-032 的 9881、D-031 的 9537、D-030 的 9499、D-029 的 8993、D-028 的 8699、D-027 的 8692、D-026 的 8654、D-025 的 7991 断言仅历史。
测试名（15）：m1_movement / m2_growth / m2_plot / m3_combat / m3_economy / m3_coplant / m3_loop / m4_ritual / m4_boss / m4_result / m5_run_flow / m5_tutorial / m5_inventory / m5_hud / arch_layers。
- **D-033 真实窗口验收**：探针 `Tests/_tmp/d033_probe`（不入 git；真实窗口加载真实 Level01/HUD/Plot01–04/BossPlot/ShopPanel/GuideNPC/SpeechBubble/CreditsPanel；真实按键选种子/喷壶/肥料、真实左键种植/浇水/施肥、真实 E/F、真实鼠标点 ShopPanel 购买/关闭）：**1280×720：156 checks / 0 failed；1920×1080：156 checks / 0 failed**；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖 S01/S06 新描述与 9 项布局/购买/锁定/步枪规则、普通地块 `浇水成功！`/`水量已够（1/1）`、`施肥成功！`/`肥 1/1`/`施肥已达上限（1/1）` 不消耗、南瓜 `品质 80，价值 112 金`、直接收获 45/75/82/112、普通怪死亡位置核心 166、混种核心 438、Boss 仪式文案不变、霸主核心死亡位置（空中 4.6m 死亡落地、value/ammo=-1、旧玩家侧落点不再使用）、二阶段精英无掉落、真实 E 拾取、阿豆新句、HUD 肥料提示、Credits 20 条、HUD 布局/节点数不变；5 张 `m5_d033_*` 截图见下。
- **D-032 真实窗口验收（历史标注；D-033 后回归）**：探针 `Tests/_tmp/d032_growth_probe`（不入 git；真实窗口 + 真实 Level01/HUD/Plot01–04/Pest/PauseMenu/CreditsPanel；真实按键选种子/喷壶/肥料、真实左键种植/浇水/套种/施肥、真实 E；真实 ESC 与鼠标点制作名单；在 Plot 成长入口强制生成真实 Pest 节点，不改正式概率/生产代码）：**1280×720：118 checks / 0 failed；1920×1080：118 checks / 0 failed**（D-033 后回归；探针已更新成功文本/肥 1/1）；日志仅证书白名单噪声、0 SCRIPT ERROR。perf：1280×720 avg_fps 301.8 / Engine fps 105 / draw_calls 115 / primitives 6250；1920×1080 avg_fps 302.9 / Engine fps 138 / draw_calls 115 / primitives 6250。5 张 `m5_d032_*` 截图见下（历史）。
- **D-031 真实窗口验收（回归；D-033 后更新并复跑）**：探针 `Tests/_tmp/d031_text_probe`（不入 git）：**1280×720：134 checks / 0 failed；1920×1080：134 checks / 0 failed**；日志仅证书噪声、0 SCRIPT ERROR；探针已更新草叉/手枪新描述、草叉按钮逐字与组 1 第 3 句。
- **D-030 回归探针（历史/回归；D-033 后复跑）**：`Tests/_tmp/d030_boss_probe` 两分辨率各 **242 checks / 0 failed**（D-030 Boss 全量 + D-029/D-032 PauseMenu/Settings/Credits 20 条含 Ladybug/header 20/MainMenu/音频总线冒烟；D-032 时 240、D-030/D-031 时 239；D-033 新增霸主核心死亡位置断言；日志仅证书噪声、0 SCRIPT ERROR）。
- **D-030 真实窗口验收（历史/回归；D-033 后复跑 242/0）**：探针 `Tests/_tmp/d030_boss_probe`（不入 git；真实窗口加载真实 Level01/Player/BossPlot/GuideNPC/PauseMenu；真实 E/F/ESC 键事件）：覆盖 一阶段 charge→spikes、地刺/Antler、二阶段 SHIFT/2 只强化萝卜怪/新 toast/固定循环/1.8s 破绽、震地 3.0s 红区/字幕/跳起 4m/各场景伤害、孢子 5 发 7.5 m/s、强化萝卜怪近战垂直容差、击败→掉核（D-033 死亡位置）→E→交付前 E 不结算→F 结算→ESC 后 E 重看/重开、D-029/D-032 冒烟；perf 历史值：1280×720 three_antlers avg_fps 312.5 / draw_calls 118 / primitives 10508、quake_warning_overlay avg_fps 309.3 / draw_calls 125 / primitives 9752；1920×1080 three_antlers avg_fps 315.8 / draw_calls 111 / primitives 4582、quake avg_fps 309.3 / draw_calls 118 / primitives 3826；活动粒子 0；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **D-029 真实窗口验收（历史标注；D-030 后制作名单 19 条）**：探针 `Tests/_tmp/d029_menu_probe`（不入 git，持久根驱动 + 真实鼠标/键盘）：**1280×720：89 checks / 0 failed；1920×1080：89 checks / 0 failed**；覆盖 MainMenu 标题/按钮/真实点击开始→Level01 可移动、真实 ESC 暂停/继续、三路音量真实滑条/AudioServer dB/GameSettings 一致、全屏开/关恢复、恢复默认、操作说明 12 行、制作名单 18 条（D-029 当时；D-030 起 19 条）、子面板/ShopPanel/失败面板 ESC 优先级、R 重开、暂停→返回主菜单、5 图标/5 SubViewport `UPDATE_ONCE`；perf：1280 avg_fps 322.6 / Engine fps 107 / draw_calls 130 / primitives 23506；1920 avg_fps 326.1 / Engine fps 115 / draw_calls 130 / primitives 24082；活动粒子 0；日志仅证书白名单噪声、0 SCRIPT ERROR。
- **D-028 真实窗口验收（历史标注）**：探针 `Tests/_tmp/d028_layout_probe`（不入 git）：**1280×720：146 checks / 0 failed；1920×1080：146 checks / 0 failed**；真实窗口/真实键鼠验证最终布局/Cover 缺失/售货机 180° 朝向与 AABB/碰撞/新位置 E 开 9 项面板/ESC、开局蘑菇 3 朵不卡障碍、阿豆组 0、新 BossPlot 位置与霸主核心全流程、旧功能回归；perf avg_fps 300.0 / Engine fps 102–136 / draw calls 113–115 / primitives 5034 / 活动粒子 0；5 图标 5 SubViewport 全 `UPDATE_ONCE`；日志仅证书白名单噪声、0 SCRIPT ERROR；D-029 后其计数为历史基线。
- **D-027 真实窗口验收（历史标注）**：探针 `Tests/_tmp/d027_shop_probe`（不入 git）：**1280×720：29 checks / 0 failed；1920×1080：29 checks / 0 failed**；D-027 当时验证 ShopTerminal 旧位置模型/碰撞/提示/E 面板/ESC/回退；旧位置/朝向由 D-028 取代。
- **D-026 真实窗口验收（历史标注）**：探针 `Tests/_tmp/d026_window_probe`（不入 git）：**1280×720：121 checks / 0 failed；1920×1080：121 checks / 0 failed**；perf：探针 avg_fps 300.0、Engine fps 95–139、draw calls 121–123、primitives 5130、活动粒子 0；5 个新模型图标时 5 个 SubViewport 全部 `UPDATE_ONCE`、无 `UPDATE_ALWAYS`；日志仅证书白名单噪声、0 SCRIPT ERROR。覆盖：真实键鼠下 1-5 选格、Tab 无效、阿豆组 0 E 气泡；世界蘑菇/CorePickup 新模型；HUD 5 个 3D 图标（四新模型+医疗包）；ViewModel 实际切换全部 11 个非工具物品 + 空槽隐藏；真实商店点击购买/ESC、真实左键种植/浇水/施肥/医疗包、真实 E 收获、Q 丢枪→E 拾回、F 交付蘑菇组 0→1；真实左键霸主仪式四步→击败掉核→新 toast→无结算→满格 E 失败→E 拾取→交付前 E 不结算→F 交付立即结算→`!` 熄灭→ESC 后 E 重看/重开；`--guide-group=4` 只置标记且 E 不再结算。
- **历史标注**：D-026 当时 8654 断言、D-027 当时 8692 断言（D-028 后 8699）、D-028 当时 146 checks / 146 checks（D-029 后 8993、89 checks ×2；D-030 后 9499、239 checks ×2；D-031 后 9537、134 checks ×2）；D-025 当时 15/15 PASS、7991 断言、真实窗口 114 checks / 0 failed、截图 9 张；D-024 3448 断言、D-023 2637 断言 —— 均仅历史；D-033 后当前为 10005 断言、D-033 探针 156 checks ×2、5 张 `m5_d033_*` 截图（D-032 的 9881/118×2/5 张 `m5_d032_*` 自 D-033 起历史）。

## D-033 截图（5 张；当前；1920×1080；已落盘 `docs/images/`；旧截图不重拍）

```powershell
# 真实窗口探针（两分辨率各 156 checks / 0 failed；由探针自行保存截图）
$env:APPDATA = (Join-Path (Get-Location) '.engine_data'); tools\engine\godot.exe --path . --windowed --resolution 1920x1080 res://Tests/_tmp/d033_probe.tscn --log-file logs\qa_d033_probe_1920.log -- --shot=res://Tests/_tmp/qa_d033_ignore.png --shot-frames=999999
$env:APPDATA = (Join-Path (Get-Location) '.engine_data'); tools\engine\godot.exe --path . --windowed --resolution 1280x720 res://Tests/_tmp/d033_probe.tscn --log-file logs\qa_d033_probe_1280.log -- --shot=res://Tests/_tmp/qa_d033_ignore.png --shot-frames=999999
```

1920 运行写 `docs/images/m5_d033_shop_texts.png`、`m5_d033_water_success.png`、`m5_d033_fertilize_pumpkin_112.png`、`m5_d033_core_death_drop.png`、`m5_d033_boss_core_death.png`；1280 运行写 `Tests/_tmp/d033_shots/`。图意：自动售货机草叉/手枪新描述；普通地块 `浇水成功！`；施肥成功 `施肥成功！` + `肥 1/1` + 成熟南瓜 `品质 80，价值 112 金`；普通怪死亡位置基础核心 166（不在田地中心）；Boss 空中死亡后霸主核心位于死亡 xz 地面 +0.35（非旧玩家侧/BossPlot 落点）。探针与临时文件不入 git。

## D-032 截图（5 张；历史标注；D-033 起保留为历史；已落盘 `docs/images/`；旧截图不重拍）

```powershell
# 真实窗口探针（两分辨率各 118 checks / 0 failed；由探针自行保存截图）
$env:APPDATA = (Join-Path (Get-Location) '.engine_data'); tools\engine\godot.exe --path . --windowed --resolution 1920x1080 res://Tests/_tmp/d032_growth_probe.tscn --log-file logs\qa_d032_growth_probe_1920.log -- --shot=res://Tests/_tmp/qa_d032_ignore.png --shot-frames=999999
$env:APPDATA = (Join-Path (Get-Location) '.engine_data'); tools\engine\godot.exe --path . --windowed --resolution 1280x720 res://Tests/_tmp/d032_growth_probe.tscn --log-file logs\qa_d032_growth_probe_1280.log -- --shot=res://Tests/_tmp/qa_d032_ignore.png --shot-frames=999999
```

1920 运行生成 `m5_d032_water_paused.png`、`m5_d032_pest_paused.png`、`m5_d032_resumed_mature.png`、`m5_d032_credits_ladybug.png`；1280 运行生成 `m5_d032_both_paused_1280.png`；其它分辨率组合图存 `Tests/_tmp/d032_shots/`。图意：未浇水胡萝卜 缺水暂停（水 0/1）；已浇水胡萝卜 + Ladybug 害虫 虫害暂停（水 1/1、虫 1）；混种双条件 缺水+虫害暂停 最长文案（1280×720）；浇水清虫后恢复成熟；CreditsPanel 滚动到第 20 条 Ladybug。探针与临时文件不入 git。

## D-031 截图（7 张；历史标注；D-032 起保留为历史；已落盘 `docs/images/`；旧截图不重拍）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_shop_texts -Resolution "1920x1080" -PlayerPos "-5.269635,1.05,8.0" -Yaw 180 -Interact -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_shop_texts_1280 -Resolution "1280x720" -PlayerPos "-5.269635,1.05,8.0" -Yaw 180 -Interact -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g0 -Resolution "1920x1080" -Tutorial -InteractCount 3 -Yaw 58 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g1_water -Resolution "1920x1080" -GuideGroup 1 -InteractCount 2 -Yaw 58 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g1_pests -Resolution "1920x1080" -GuideGroup 1 -InteractCount 4 -Yaw 58 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g2 -Resolution "1920x1080" -GuideGroup 2 -InteractCount 1 -Yaw 58 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d031_dialogue_g3 -Resolution "1920x1080" -GuideGroup 3 -InteractCount 2 -Yaw 58 -ShotFrames 90
```

`m5_d031_shop_texts.png`（1920×1080：自动售货机全 9 项新描述 + 步枪价格展示文本）、`m5_d031_shop_texts_1280.png`（1280×720 同内容，验证不截断/不溢出）、`m5_d031_dialogue_g0.png`（组 0 第 4 句“最好再买一些防身的东西，比如草叉。”）、`m5_d031_dialogue_g1_water.png`（组 1 第 2 句 喷壶/停止生长）、`m5_d031_dialogue_g1_pests.png`（组 1 第 4 句 害虫）、`m5_d031_dialogue_g2.png`（组 2 第 1 句 基础核心能源）、`m5_d031_dialogue_g3.png`（组 3 第 2 句 霸主种子危险）。真实窗口探针命令（直接调引擎，`--shot-frames=999999` 关闭 DevTools 自动截图、探针自行退出）：`tools/engine/godot.exe --path . --windowed --resolution 1280x720 res://Tests/_tmp/d031_text_probe.tscn --log-file logs/qa_d031_text_probe_1280.log -- --shot=res://Tests/_tmp/qa_d031_text_probe_ignore.png --shot-frames=999999`（1920×1080 同理；两分辨率各 134 checks / 0 failed）。探针 `Tests/_tmp/d031_text_probe` 与临时文件均不入 git；对话截图使用既有 DevTools `-InteractCount`/`-GuideGroup`/`-Tutorial`/`-Yaw` 参数，未修改对话系统。

## D-030 截图（5 张；历史标注；D-031 后保留为历史；已落盘 `docs/images/`；旧截图不重拍）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_spikes_antlers.tscn -Name m5_d030_spikes_antlers -Resolution "1920x1080" -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_spikes_platform.tscn -Name m5_d030_spikes_platform -Resolution "1920x1080" -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_quake_warning.tscn -Name m5_d030_quake_warning -Resolution "1920x1080" -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_quake_warning_1280.tscn -Name m5_d030_quake_warning_1280 -Resolution "1280x720" -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d030_shot_phase2_elites_spores.tscn -Name m5_d030_phase2_elites_spores -Resolution "1920x1080" -ShotFrames 90
```

`m5_d030_spikes_antlers.png`（地刺 ACTIVE：3 个 Antler 从地面冒出；真实 BossPlot 仪式召唤 Boss、`debug_show_telegraph("spikes")`+`debug_trigger_active()` 后在冒出/停留窗口暂停场景树）；`m5_d030_spikes_platform.png`（真实玩家站 PlatformA 顶面中心 + 3 个表面红圈在 PlatformA 顶面 + HUD 地刺字幕；自由相机侧上方）；`m5_d030_quake_warning.png`（玩家站 PlatformB 顶面 + 全地面红区 + PlatformA/B 绿色安全标记 + 震地 HUD 字幕逐字）；`m5_d030_quake_warning_1280.png`（1280×720 字幕不截断）；`m5_d030_phase2_elites_spores.png`（2 只强化萝卜怪 + 5 条孢子扇形前摇 + 新 toast）。真实窗口探针命令（直接调引擎，`--shot-frames=999999` 关闭 DevTools 自动截图、探针自行退出）：`tools/engine/godot.exe --path . --windowed --resolution 1280x720 res://Tests/_tmp/d030_boss_probe.tscn --log-file logs/qa_d030_probe_1280.log -- --shot=res://Tests/_tmp/qa_d030_probe_ignore.png --shot-frames=999999`（1920×1080 同理）。截图探针 `d030_shot_*.tscn`/`d030_shot_probe.gd` 与 `d030_boss_probe` 均不入 git。

## D-029 截图（5 张；历史标注；已落盘 `docs/images/`；旧截图不重拍）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_main_menu -Resolution "1920x1080" -KeepMenu -ShotFrames 60
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_pause_menu -Resolution "1920x1080" -OpenMenu pause -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_settings -Resolution "1920x1080" -OpenMenu settings -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_controls -Resolution "1920x1080" -OpenMenu controls -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m5_d029_credits -Resolution "1920x1080" -OpenMenu credits -ShotFrames 90
```

`m5_d029_main_menu.png`（真实主菜单，`-KeepMenu`）；`m5_d029_pause_menu.png`（Level01 内 ESC 暂停）；`m5_d029_settings.png`（三路音量 + 全屏 + 恢复默认/返回）；`m5_d029_controls.png`（12 行操作说明）；`m5_d029_credits.png`（顶部署名列表；D-029 当时全文 18 条、D-030 起 19 条，由测试/探针校验）。探针命令：`shot -Scene res://Tests/_tmp/d029_menu_probe.tscn -Name qa_d029_menu_1280 -Resolution "1280x720" -KeepMenu -ShotFrames 590`（同样跑 `-Resolution "1920x1080"`；两分辨率各 89 checks/0 failed）。临时探针与临时截图不入 git、不列交付截图；旧 `m4_d028_*`、`m3_d027_*` 等保留历史。

## D-028 截图（4 张；历史标注；已落盘 `docs/images/`；旧截图不重拍）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d028_overview_probe.tscn -Name m4_d028_layout_overview -Resolution "1920x1080" -ShotFrames 40
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_spawn_view -Resolution "1920x1080" -PlayerPos "0,1.05,14.5" -Yaw 55 -Pitch -8 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_shop_front -Resolution "1920x1080" -PlayerPos "-5.27,1.05,7.2" -Yaw 180 -Pitch -8 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m4_d028_boss_arena -Resolution "1920x1080" -PlayerPos "4.81,1.05,4.5" -Yaw 0 -Pitch -15 -ShotFrames 90
```

`m4_d028_layout_overview.png`（内置 OverviewCamera 俯视总览；临时探针隐藏 HUD/SpeechBubble、停用 spawner；四田、BossPlot、CoverG、飞船旁售货机）、`m4_d028_spawn_view.png`（出生点后约 1.5m 第一人称，阿豆/飞船/售货机/田）、`m4_d028_shop_front.png`（售货机正面 -Z、背后是飞船）、`m4_d028_boss_arena.png`（新 BossPlot 位置）。真实窗口探针 `Tests/_tmp/d028_layout_probe` 与临时截图不入 git、不列交付截图。

## D-027 截图（2 张，历史标注；D-028 已取代其位置/朝向；已落盘 `docs/images/`；旧截图不重拍）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d027_shop_terminal -Resolution "1920x1080" -PlayerPos "0.6,1.05,13.7" -Yaw "-39.4" -Pitch -19 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d027_shop_terminal_1280 -Resolution "1280x720" -PlayerPos "0.6,1.05,13.7" -Yaw "-39.4" -Pitch -19 -ShotFrames 90
```

`m3_d027_shop_terminal.png`（D-027 当时 1920×1080；自动售货机正面 VendingMachine.glb + `自动售货机：按 E 打开（购买种子/武器/补给）`）；`m3_d027_shop_terminal_1280.png`（D-027 当时 1280×720 缩放验证）。临时探针 `Tests/_tmp/d027_shop_probe` 与 `qa_d027_*.png` 不入 git、不列交付截图。

## D-026 截图（7 张，历史标注；已落盘 `docs/images/`；旧截图不重拍）

```powershell
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d026_mushroom_probe.tscn -Name m3_d026_mushrooms -Resolution "1920x1080" -ShotFrames 60
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d026_core_probe.tscn -Name m3_d026_cores -Resolution "1920x1080" -ShotFrames 70
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d026_hold_medkit -Resolution "1920x1080" -GrantItems "medkit,fertilizer,base_core,elite_core,boss_core" -SelectSlot 1 -PlayerPos "0,1.05,8" -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d026_hold_fertilizer -Resolution "1280x720" -GrantItems "medkit,fertilizer,base_core,elite_core,boss_core" -SelectSlot 2 -PlayerPos "0,1.05,8" -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Scene res://Tests/_tmp/d026_boss_drop_probe.tscn -Name m3_d026_boss_core_drop -Resolution "1920x1080" -ShotFrames 72
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d026_boss_final_line -Resolution "1920x1080" -GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -Interact -Yaw 58 -ShotFrames 90
powershell -ExecutionPolicy Bypass -File tools/dev.ps1 shot -Name m3_d026_boss_settle -Resolution "1920x1080" -GrantItems "boss_core" -SelectSlot 1 -GuideGroup 4 -DeliverItem -Yaw 58 -ShotFrames 90
```

对应文件与内容：`m3_d026_mushrooms.png`（1920×1080；三簇 Mushrooms.glb 世界模型 + E 拾取提示 + HUD 蘑菇 3D 图标；无旧占位）、`m3_d026_cores.png`（1920×1080；Gem/GemGreen 核心拾取物 + HUD 5 个 3D 图标 + 手持 Gem + ItemInfo 基础核心 135 金）、`m3_d026_hold_medkit.png`（1920×1080；第一人称医疗包 + HUD/ItemInfo）、`m3_d026_hold_fertilizer.png`（1280×720；第一人称肥料 + HUD/ItemInfo）、`m3_d026_boss_core_drop.png`（1920×1080；击败后 Jewel 掉落 + 新 toast + E 提示 + ResultPanel 未打开）、`m3_d026_boss_final_line.png`（1920×1080；组 4 最后一句 + `按 E 继续 ▸` + 选中霸主核心 + 手持 Jewel）、`m3_d026_boss_settle.png`（1920×1080；F 交付后直接 ResultPanel，`!` 隐藏）。
历史截图（不重拍）：D-028 当前 `m4_d028_*`（4 张）见上；`m3_d027_*`（2 张）、`m3_d026_*`（7 张）、`m3_d025_*`（9 张）、`m3_d024_*`、`m3_d023_*`、`m3_d022_*`、`m3_d021_*`、`m3_d019_*`、`m1_*` 等保留于 `docs/images/`，仅作历史。临时探针/截图（`Tests/_tmp/d026_*`、`qa_d026_*.png`、`Tests/_tmp/d027_*`、`Tests/_tmp/d028_*` 等）不入 git、不列交付截图。截图命令/探针细节见 TECH_SPEC §10。

## 已知坑 / 实现注意

- **D-026 阶段 4 闸门**：`GuideNPC.interact` 仅在 `_group==4 and boss_defeated and boss_result_shown and 气泡有效可见` 时打开结算；交付前 E 只轮播最后一句。`_current_hint`/`get_prompt` 的组 4 “结算”分支以 `RunState.boss_result_shown` 为闸门；`has_unread_guide_content()` 在 `boss_defeated and boss_result_shown` 时无条件 false（即使 `guide_met=false`），否则直接 F 结算后「!」会残留。
- **F 霸主核心分支顺序**：必须先查 `result_panel` 存在（缺失 toast `结算面板未加载（场景缺少 ResultPanel）`、返回 true、不消耗），再 `remove_item_at(selected)`，再 `mark_guide_group_seen(4)`、`_sync_group()`、`_set_bubble_active(false)`、`result_panel.call("open")`、`_refresh_marker()`；不能走 `RunState.deliver_selected_item()`。金币可交付物仍走原逻辑。
- **掉核幂等与落点（D-033 更新）**：`BossPlot._boss_core_spawned` 防重复；**D-033 起落点 = Boss 死亡瞬间 xz 的地面 +0.35（`Boss._die()` 把 `global_position` 传给 `on_boss_defeated(death_position := Vector3.INF)`；未传用有效 `_boss.global_position`，否则 BossPlot 自身）；旧玩家侧 1.6–2.4m 候选与旧 `_ground_position_at()` 已删除，无地面/无命中保留死亡 xz、y=死亡 y+0.35；普通/强化核心同理用怪物死亡 xz + 地面 +0.35，旧田地中心落点删除**；`ItemPickup` 挂在该地块父节点下，R 重开/场景重载随场景清空；二阶段召唤的强化萝卜怪无 plot/无掉落。
- **模型运行时加载**：Mushroom/CorePickup/ItemPickup/ViewModel/ItemIcon3D 全部 `ResourceLoader.exists` + `load`/`instantiate` 失败安全回退；Mushroom 场景不再有旧 Stem/Cap 节点，只有模型缺失时才在运行时 `_build_fallback_visual`；CorePickup 场景移除旧 `Mesh`，Visual 运行时生成 Model 或旧发光球；ItemPickup 15 项全 GLB，模型缺失/未知回退彩色符号球；ViewModel 空槽/未知/缺失隐藏且同一时间 Mount 只保留 1 个模型。`ViewModel._model_aabb` 先旋转/缩放再算归一，尺寸差异大也按 AABB 最长边归一，不直接用原始单位。
- **测试锁定的视觉参数**：ItemIcon3D 新四项 fill（0.88/0.84/0.86/0.86）、ViewModel 模型路径与 `normalize` 配置、ItemPickup 路径/尺寸比、Mushroom/CorePickup 路径与 ELITE_SCALE=1.3 被 `m5_hud_test`/`arch_layers_test` 等断言；若调观感先同步测试/文档。`ViewModel` 非工具 `target_center` 可微调，但不要遮准星/HUD；手持模型与工具一样绘制在 3D 层、HUD 在其上。
- **D-027/D-028 自动售货机模型**：`ShopTerminal.tscn` 不再有旧 `Mesh`/`BoxMesh`，正常视觉由 `_build_visual()` 运行时加载；旧黄盒只在模型缺失时作为 `Visual/FallbackBox` 出现。`TARGET_HEIGHT=2.0` 与 `MODEL_YAW_DEGREES=180.0` 被 `arch_layers_test` 常量断言锁定，改朝向/尺寸需同步测试；模型正面为局部 +Z，D-028 旋转 180° → 背靠飞船、正面朝世界 -Z（玩家初始朝向）；`Body/Shape` 碰撞（0.8×2.0×0.4、y=1、交互距离 2.5m）与位置 `(-5.269635,0,10.200746)` 不变，不要用视觉包围盒替换碰撞。`get_visual_mode()` 正常为 `model`，注入缺失路径可为 `fallback`；`_build_visual(path_override)` 仅供测试/调试。
- **D-028 最终布局 / plot_id / 环境套件永久取消**：Level01 最终布局由用户亲手定稿（删 CoverA–F、只留 CoverG、BossPlot/ShopTerminal 移位；Player/四田/飞船/阿豆坐标见 D-028 与测试断言）。`BossPlot.gd` 未导出 `plot_id`，`Level01.tscn` 仅保留场景覆盖 `plot_id = "boss"`，测试按场景源断言；不改脚本。环境套件/HDRI 与新美术素材导入永久取消（不是暂缓）；只用现有灰盒物块与已接入 Prop；`LevelArtRoot.tscn` 保留未使用/不实例化；不再处理 `_inbox` 环境素材。**D-032 仅为用户新下载并明确要求的 Ladybug（害虫世界视觉）开单项例外；其它新美术导入仍永久取消。** `project.godot` 的编辑器格式重排已还原、不提交。
- **D-029 菜单/ESC 契约**：`PauseMenu.open()` 在已可见/树已暂停/有可见 `shop_panel` 或 `result_panel` 时拒绝；成功后暂停+鼠标可见；`close()` 关闭子面板/隐藏/取消暂停/捕获鼠标；`return_to_main_menu()` 重置单局并切回 MainMenu（不暂停、鼠标可见）。ESC：本菜单可见先关子面板再关菜单；不可见且树已暂停或可见 `shop_panel`/`result_panel` 时直接 return（让它们自己处理）；否则打开并标记 handled。`PlayerController` 已无临时 ESC 鼠标切换分支；失败面板 ESC 不可关。共享面板不自行暂停/改鼠标/处理 ESC；父菜单用 opened/closed 信号隐藏/恢复标题与按钮。
- **D-029 GameSettings / 音频总线**：`GameSettings`（autoload）默认三路 1.0、全屏 false；`user://settings.cfg` 只存配置（`audio/{master,music,sfx}`、`display/fullscreen`），不是存档；缺失/非法值回默认并 clamp；0 音量写入 dB 时 clamp 到 0.0001（-80dB，避免 -inf/NaN）；headless 只记录全屏偏好。`default_bus_layout.tres` 为 Master/Music/SFX（无效果器）；`Sfx` 6 个池全部 `bus="SFX"`，4 个占位音效/池不动；Music 留空、不新增音频文件/正式素材。测试/探针结束应恢复默认并删除测试 `settings.cfg`（`GameSettings.reset_to_defaults()` 会保存，需再删文件）。
- **D-029 DevTools/probe 注意**：默认 `--shot`（无 `-Scene`）会等待 MainMenu 旁路到 Level01；等待期间不计数、不覆盖、不报覆盖 ERROR；MainMenu 的自动换场景用 call_deferred，直接 change_scene 会触发 `_ready` 中 remove_child busy。`--keep-menu` 保留菜单且不应用覆盖；`--open-menu` 第 8 帧；MainMenu 截图子面板时父菜单标题/按钮应隐藏。`dev.ps1` 固定附加 `--quit-after 600`，真实窗口探针 `-ShotFrames` 用 **590**，不要用 600+；探针截图/临时文件不入 git。`-Scene` 测试/探针行为保持。
- **D-029 Credits 单一源**：`CreditsPanel.CREDITS_ENTRIES` 当前 20 条（D-032 起：第 19 条 Antler、第 20 条 Ladybug；D-030 时为 19 条，D-029 时为 18 条）必须与 CREDITS.md「必须展示的署名」逐字一致；`arch_layers_test`/`d030_boss_probe`（及历史 `d029_menu_probe`）逐条对照 CREDITS.md；改许可文本时同步该常量与测试，不要改写 URL。
- **D-030 Boss 逻辑/视觉注意**：Boss 物理关闭后可用 `debug_step(delta)` 同步推进状态机（计时确定；charge 位移/震地升降都由 debug_step 处理）；震地跳跃期间 `_physics_process` 跳过重力/`move_and_slide`，落地在 `_begin_active` 精确恢复 `_quake_ground_y`；`_floor_height_at` 在无物理地板/测试场景回退 0.0，排除 Boss/玩家/`monsters` 组；地刺/震地伤害都走 `player.take_damage(...)`（0.35s 无敌帧生效，不绕过；探针/测试若要连续验证伤害需等 26 个物理帧≈0.43s）；`_debug_telegraph` 只用于截图钩子（`debug_show_telegraph` 后不推进计时、不移动 Boss；`debug_trigger_active()` 才会进入 ACTIVE 发 spikes_emerged 并结算）。`BossVisual` 红区按 `get_tree().current_scene` 下物理层 1 的 StaticBody3D+BoxShape3D 分类（Level01 里地面+StepA/B+CoverG 红、PlatformA/B 绿；探针场景若把 Level01 挂为子节点仍可枚举到）；Antler 为纯视觉 `top_level` 节点，holder 带 meta `antler_spike`，模型缺失/失败不生成（`debug_set_antler_path` 可测回退），默认 yaw `[25,105,-65]`、高 1.2m、冒出/停留/缩回 0.12/0.35/0.18s；地刺预警 HUD 文案 `地刺来袭 —— 离开红圈，跳跃无效！` 为执行会话补充（用户只逐字规定震地字幕），可改 `Boss.SPIKE_WARNING_TEXT` 并同步测试。
- **D-030 探针注意**：D-030 真实窗口探针（约 30–60s 实际耗时）不能走 `dev.ps1 shot`（固定 `--quit-after 600`），直接调 `tools/engine/godot.exe --path . --windowed --resolution <WxH> res://Tests/_tmp/d030_boss_probe.tscn --log-file logs/qa_d030_probe_<size>.log -- --shot=res://Tests/_tmp/qa_d030_probe_ignore.png --shot-frames=999999`；探针内 Boss 物理关闭、由 debug_step 推进，玩家/孢子/强化萝卜怪物理真实，等待无敌帧用 26 个物理帧，起跳用 `velocity.y = 7.2` + 5 个物理帧（PlayerController 重力 2.2×/下落 1.15×）。截图探针 `d030_shot_*.tscn` 架真实 Level01 为子节点、摆好瞬间后 `get_tree().paused = true` 冻结 Tween/HUD 计时再等 DevTools 截图。
- **D-025 旧 API/旧 HUD/旧输入仍保持删除**：旧 RunState 字段/API、旧 HUD 节点（`ToolBar`/`SeedBar` 等）、旧输入动作 `seed_cycle`/`fertilize`/`inventory`、`InventoryPanel`、`GuideNPC.deliver()`、`try_secondary_interact` 均已删除；`Tab` 无任何效果；勿再引用。
- **满格保留**：E 拾取（蘑菇/核心/霸主核心/`ItemPickup`）、E 收获、非步枪购买在满 5 格时拒绝且不扣钱/不消耗/实体或作物保持；步枪购买是特例（消耗栏内最低价值基础核心腾位，原 5 格全满也可买）；`物品栏已满（5/5），无法拾取` / `…无法收获（先丢弃或交付一件物品）` / `…无法购买（先丢弃或交付一件物品）`。满格拾取霸主核心同样失败、实体留地。
- **自动选槽**：当前选中槽被使用/丢弃/交付/消耗变空 → 从该槽起按 +1 循环找最近非空槽；全空停留原槽；移除未选中槽不跳转；买步枪/自动售货机购买成功后自动选中；`add_item` 不自动选中；拾取/收获不改变当前选中槽（除非当前选中的就是被填入的空槽）；boss_core 被 F 移除后按此规则选中下一非空槽。
- **`seed_badge_text` 约定**：恒为「种」；可见性看 `seed_badge_visible`；空槽无图标、无角标。空槽立即 `remove_child` + `queue_free` 图标；同槽非空换物复用同一 Icon 实例并 `setup(new_id)`；最多 5 组件/5 SubViewport；`reset_run` 后 0/0。
- **新素材原始 AABB**：Gem≈22 万单位、Jewel≈5.75m、Mushrooms≈0.64m、GemGreen≈0.0056m、FirstAidKit≈0.008m、FertilizerBag≈0.002m、Boss/Pumpkin≈0.003m；不要用原始单位判断尺寸。
- **`--shot` 抑制自动气泡**：headless（`check`/测试）与 `--shot` 默认跳过自动冒泡；`--tutorial`/`-Tutorial` 强制；拍气泡需阿豆入镜（`-Yaw 58`）；`--guide-group` 只置标记不自动冒泡；组 4 交付前 E 只轮播，`-InteractCount 2` 不再结算；`--interact-count` 遇暂停停止；`--guide-group=4` 不生成核心、不自动结算；`--result` 调试直开。
- **`ResultPanel`**：`open()` 置 `boss_result_shown=true`、暂停、鼠标可见、`run_active=false`；ESC 关闭后保留可重复打开；失败面板不可 ESC；R 重开接线先 `set_input_as_handled()` 再 `_restart_run()`（避免重载后旧节点 `get_viewport()` null 的 SCRIPT ERROR）；`HUD.gd` 调试行仅在 `_debug.visible` 时读 `is_sprinting`（假玩家桩不报错）；headless 下 `Input.mouse_mode` 不可观测（真实窗口探针验证）。
- **真实窗口探针经验**：`--shot` 帧触发与真实 200–300 FPS 下 toast 计时使用 delta，探针用 `DevTools` 帧号触发击败以保留新 toast；截图前确保玩家/镜头朝向、Toast 与掉落物不重叠（`d026_boss_drop_probe` 用 pitch -42 把 Jewel 移到 toast 上方）；普通截图 `--shot` 默认 600 帧兜底，探针完成应早于该帧。
- **测试仍 15 个文件**：断言总数 10015 / 分项见 TECH_SPEC §8（m1=16、m2_growth=198、m2_plot=309、m3_combat=148、m3_economy=541、m3_coplant=510、m3_loop=226、m4_ritual=113、m4_boss=324、m4_result=68、m5_run_flow=223、m5_tutorial=1859、m5_inventory=1962、m5_hud=2521、arch_layers=997）；D-032 的 9881、D-031 的 9537、D-030 的 9499、D-029 的 8993、D-028 的 8699、D-027 的 8692、D-026 的 8654、D-025 的 7991、旧 3448/2637 仅历史；D-035 新增 6 条提示价断言，m2_plot 303→309、总分 10005→10011；D-037 新增 4 条 ViewModel 动画契约断言，总分 10011→10015。D-033 改动后必须重新统计各测试 OK 数与总数，不得沿用旧数或保留旧行为断言。
- **D-031 文本/价格展示注意**：`SHOP_ITEMS` 仅 `rifle` 有 `price_text`；`ShopPanel._item_text` 只把它当价格展示，实际扣费/核心校验仍走 `RunState.buy_item`（`price` 仍 300；需栏内 1 个基础核心并消耗价值最低者）。阿豆台词 4/5/3/3/1，组 0 为 4 句、组 1 为 5 句；测试锁定关键短语与仅少量原有级别整句（`D031_G0_LINE3`/`D031_G1_LINE2`/组 4 结尾），不要新增对全部 16 句的逐字锁定。`HISTORY_MARKERS` 已含 `D-031`（D-033 起加 `D-033`）；**D-032 未改 D-031 台词/商店文案/价格/解锁/购买/核心消耗，也未补喷壶购买提示；D-033 只更新草叉/手枪描述、组 1 第 3 句与肥料提示，其余 D-031 文本/结构保持**。
- **D-032 成长暂停/恢复注意**：`CropGrowth.tick()` 的 GROWING 分支在水未达标或有虫时直接 `return`（`state_time`/浇水冷却已先推进）；不要在别处再补 ×1.5 或按时间跳过门槛。`get_progress()` 因 `growth_elapsed` 冻结而自然停住；HUD Prompt/CropInfo 都读 `get_state_label()`，无需另写暂停文案；暂停中仍可 `water()/fertilize()/co_plant()`；`watered_ok` 在到达成熟点置 true。测试里 `debug_advance` 只推进时间；凡期望成熟/预警的旧用例必须先浇水，并在进入成长时清掉随机虫害（helper 仅模拟正常玩家，不能绕过缺水/虫害暂停），否则会停住。
- **D-032 PestVisual 注意**：`Pest.tscn` 根 Area3D/唯一 SphereShape3D 0.18/layer 2/`pests` 组/HP 5/绕圈 0.55/0.35/0.8/受击回调全部未变；视觉只由 `Visual/PestVisual.gd` 负责（无碰撞），`Visual/Model` 是枢轴，旧红球 `Visual/Body` 仅在缺失/失败时可见；`_build_visual(path)` 先清理 Model 并恢复 Body，失败返回 fallback 无残留；`get_model_path()` fallback 时为空。D-032 未加模型 yaw、动画、音效、粒子。Ladybug AABB 合并最长边 0.30m、三轴居中，不得改为贴地（旧红球/碰撞球心在根节点中心）。`--grow-plots` 不会自动浇水/清虫。
- **D-032 Credits/许可注意**：`CREDITS_HEADER` 必须是 `素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）`；`CREDITS_ENTRIES` 20 条、第 19 条 Antler、第 20 条 Ladybug 原文逐字；`SOURCE.txt`（第 12 行 Ladybug CC-BY）、`_inbox` 原始包不提交；`ASSET_LIST` 的 P1 害虫模型行已是 D-032 已接入，不再写“永久取消/灰盒红球”；D-028 的永久取消对其它新素材仍有效，不要借 D-032 重开其它新美术导入。
- **D-033 肥料/落点注意**：肥料只准 1 次（`fertilize_max=1`、套种共享不重置）；`compute_care_score()` 只保留 40+水20+无虫20（正常成熟 80），不要恢复 `FERTILIZE_BONUS`/`FERTILIZE_BONUS_CAP` 或把 +30 放进 `quality_multiplier()`；+30 只在 `get_harvest_price()`/`harvest_early()` 与 `Plot.on_monster_killed()` 最终值上加一次；`RunState.core_value()` 公式不变；霸主核心 value=-1 不 +30。核心落点用死亡瞬间 xz：`Plot`/`BossPlot` 均向下射线层 1（忽略 Area、排除玩家/怪物/霸主），命中 y=地面+0.35，无地面回退 y=死亡 y+0.35；不要退回田地中心/旧玩家侧；`Boss._die()` 必须传 `global_position`；二阶段召唤精英保持无 plot/无掉落。测试 helper 中 `harvest_early()` 会 `_reset()`（清 fertilized_count），所以先取 `get_harvest_price()` 再收获；`m5_tutorial_test` 的 `HISTORY_MARKERS`/`HISTORY_MARKER_DOC` 已含 D-033，生产脚本/场景扫描含 D-033 旧文案/旧肥料/旧落点项。

## 下一步（建议顺序）

1. **用户试玩 D-033 + 回归**（无参数 `dev.ps1 run`）：自动售货机确认 S01 草叉 `可以用来对付害虫，也可以用来对付作物` 与 S06 手枪 `七步之内，枪又准又快`；普通地块浇水/施肥确认 `浇水成功！` / `施肥成功！`，第 2 次施肥显示 `施肥已达上限（1/1）` 且不消耗、HUD `肥 1/1`；成熟南瓜施肥后显示 `品质 80，价值 112 金`，胡萝卜 45/75、南瓜 82/112；普通怪/强化怪掉核 136/166 与 408/438，核心落在死亡位置而非田地中心；Boss 死亡后霸主核心落在 Boss 死亡 xz（空中死亡也落地），value=-1 不 +30，二阶段召唤精英无掉落；阿豆组 1 第 3 句与肥料物品提示新文本；D-032 成长硬暂停/Ladybug、D-031 其余文案、D-030 Boss、D-029 外壳/设置、D-028 布局、D-026/D-025/D-023/D-019 其余玩法未被改动。是否补喷壶购买提示仍待用户决定。
2. **用户处理 GitHub 推送**：D-025（`d31f442`/`8ba7c35`/`26d9f89`）、D-026（`3c81cf4`/`292b094`/`8be218e`）、D-027（`e00f16e`/`b34868e`/`7bd12f8`）、D-028（`7025af0`/`bec0ca4`/`f6cee95`）、D-029（`27ca304`/`ede2930`/`fcd4539`）、D-030（`2ba2d40`/`4b42750`/docs）、D-031（`02ff737`/`376bf10`/docs）、D-032（`4a0d633`/`79d7af5`/docs）与 D-033（`c8887aa`/`ed4652a`/docs）均未从本环境推送；用户处理认证后自行 `git push origin main`（不得 force push、不改写历史）。
3. **正式音乐 / 音效素材（M5 后续）**：当前 Music 总线留空、4 个占位 SFX 继续用；用户提供正式素材到 `Assets/_inbox` + `SOURCE.txt` 后，按许可（CC0/明确 CC-BY）、CREDITS、Music 播放器与测试/探针另行接入；本轮未下载/未接入正式音频。
4. **遗留微调（可选）**：图标观感参数（四个新模型的 yaw/fill/exposure、ViewModel 非工具 target_center/normalize、boss_core 手持朝向）与自动售货机 `TARGET_HEIGHT`/`MODEL_YAW_DEGREES` 按实拍微调，只改对应常量并同步被测试锁定字段/区间；`ShopPanel` 无滚动（如未来加商品再评估）；菜单字体大小/间距若需微调改对应 `.tscn`，保持节点名与测试契约。
5. **以后再加（D-022 Q6）**：自动保留按钮；买回/容量/拖拽不做（使用/丢弃已由 D-025 提供）。
6. **阿豆台词（用户可改）**：只改 `Scripts/systems/TutorialDialogue.gd`（`GROUP_NAMES`/`GROUP_LINES`/`GUIDE_NAME`/`SHIP_NAME`）；当前 5 组 16 句（4/5/3/3/1；D-033 组 1 第 3 句 `也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。`）；测试只锁组结构/触发/关键短语与少量原有级别整句（`D031_G0_LINE3`/`D031_G1_LINE2`/`D033_G1_LINE3`/组 4 结尾），改到关键短语/句数/组名/触发时才需同步 `m5_tutorial_test`；check + 全量 15 测试 → commit。
7. **可选 NPC 动画**：待定；默认静态 Idle；Idle 循环/靠近 Wave 由逻辑信号 + VisualController 驱动（D-008）。
8. **M4 已关闭（缩减范围，D-029）**：D-028 布局不可重摆；光照/雾/后处理跳过、不做；环境套件/HDRI/新美术素材导入永久取消（D-028），不再列出待下载；`LevelArtRoot.tscn` 保留为未使用历史文件、不实例化。
9. **D-036 已完成（已发布）**：源码许可 All rights reserved（`LICENSE`）与已施肥胡萝卜提示价修复（75）已随 `v1.0.1-demo` 发布；zip 含 `LICENSE`，exe 版本信息 `1.0.1.0`；`v1.0.0-demo` 标签/Release 资产保持不动。下一步编号 **D-038**；后续任何 push/Release 仍需用户明确授权，不要擅自重开 D-028 的素材导入限制或改玩法/数值。
10. **D-037 已完成（本轮，本地/未发布）**：ViewModel 四件物品使用动画（草叉正前方 0.4s 前刺、喷壶/肥料袋前倾、医疗包向后）；`arch_layers_test` 993→997，全量 15/15 PASS、10015 断言，`check` PASS。未 push、未发布；最新 Release 仍 `v1.0.1-demo`；D-038 待用户任务。

## 红线

旧仓只读；不开 GUI 编辑器；不联网下载素材；只收 CC0/明确 CC-BY；`.ps1` UTF-8 BOM、其余 UTF-8 无 BOM；每节点 check PASS → 中文 commit → 中文四问汇报（做了什么/现在能玩/下一步/需要用户做什么）；不擅自扩范围/改数值；标题与工程/exe/目录名不改；历史审计与 DECISIONS 旧条目原文不改；二进制资产不进 git；旧物品栏/旧交付面板/旧对话面板/旧 `deliver()` 入口均已删除（D-025），勿再引用；`Tab` 已删除、无任何效果（D-025）；无背包、无任何交付面板；`boss_core` 只作通关任务物品、不折金币、不进自动售货机；**D-028 最终 Level01 布局不可重摆（用户亲手定稿）；环境套件/HDRI/新美术素材导入永久取消，只用现有灰盒物块与已接入 Prop，不再处理 `_inbox` 环境素材（D-032 仅 Ladybug 为单项例外）；不改 `ShopTerminal` 的 Body/Shape/位置/180° 朝向（D-027 接入，D-028 定稿）；BossPlot plot_id 场景覆盖保留**；**D-029 菜单外壳/音频总线契约：MainMenu 主场景、PauseMenu + ESC 优先级、三共享面板、`--keep-menu`/`--open-menu`、Master/Music/SFX 总线、GameSettings 配置（非存档）、HUD 操作行不变；不新增正式音频/音乐素材（Music 留空）；Credits 必须保持 CREDITS.md 20 条逐字（D-032 起；第 19 Antler、第 20 Ladybug）**；**D-030 Boss 契约：一阶段 ATTACKS_P1=[charge,spikes]、二阶段 ATTACKS_P2=[spikes,spores,quake]、SHIFT 1.0s、震地 3.0s/50/仅两座高台安全/字幕逐字、地刺表面判定/跳跃不免疫、Antler 仅地刺视觉（CC-BY 3.0，必须署名）、Credits 20 条（D-032 起）；不新增/删除测试文件（15 个）；不再下载新素材（Antler/Ladybug 均为用户已提供资产，Ladybug 为 D-028 单项例外）**；不新增关卡/存档/联机/新武器/新作物/新数值；所有 HUD 控件 `mouse_filter=IGNORE`、layer 10/9 不变；三层架构/纯视觉 D-008 不变；`project.godot` 编辑器格式重排不得提交。

**D-031 红线**：只改 9 项商品描述/步枪 `price_text` 与 `GROUP_LINES` 文本；不改商品名称/实际价格/顺序/解锁/购买/核心消耗/错误与成功文案；不改 HUD/ItemInfo/物品使用提示/Boss/关卡/玩法数值/机制/美术/许可；不改 D-029/D-030 代码；不新增/删除测试文件（15 个）；不改历史 DECISIONS 旧条目/旧审计/旧截图；二进制资产不入 git；`.ps1` UTF-8 BOM；执行会话不开 GUI 编辑器；不 push/force；本轮未改“不浇水/不杀害虫停止生长”机制、未补喷壶购买提示。

**D-032 红线**：不改 D-031 台词/商店文案/价格/解锁/购买/核心消耗/错误与成功文案；不改 HUD 布局/场景布局/坐标/字体/autowrap；不改 Boss/D-030/D-029、关卡、怪物、武器、音频、菜单、设置（CreditsPanel 内容/计数除外）；不新增/修改成长时间、发芽/窗口/预警、水需求/冷却、虫害概率/数量、肥料、价格、品质加成、核心回收等数值，不改 `.tres`；不改 Pest 逻辑/碰撞/HP/绕圈参数/瞄准；不改害虫生成概率；不新增动画/音效/特效；不改模型文件/材质/贴图；不新增状态枚举/数据字段/测试文件（15 个固定）/新素材；不补喷壶购买提示；不重开其它新美术导入（D-028 的永久取消仍有效，Ladybug 为单项例外）；不保留 ×1.5 兜底；不删 D-031/D-030/D-028 既有正确行为；历史记录不改；不提交 `_inbox/`、`Ladybug.glb`、`.import`、临时探针/日志/任何二进制；不 push/force/改写历史。
**D-033 红线**：不改其它商店描述/名称/实际价格/顺序/解锁/购买/核心消耗/步枪 `price_text`；不改菜单/设置/音频、Boss 招式/HP/阶段、关卡布局、HUD 布局、D-032 成长规则、D-030/D-031 其它文案、Credits/许可/素材；不删除/改写品质/care 基础公式与 `quality_multiplier()`（只移除肥料贡献）；不把 +30 放进品质倍率、不加到未施肥作物或霸主核心；不改掉落类型/数量/概率、不给二阶段召唤精英增加掉落、不改 Boss 核心 -1；不新增关卡/存档/联机/武器/作物/素材/测试文件（15 个固定）；不处理 M6 打包（`build_exe.ps1`/PLAY.txt/音频/GIF）；`.ps1` UTF-8 BOM、其它 UTF-8 无 BOM；不联网/不开 GUI 编辑器/不 push/force；D-001~D-032 历史条目/旧审计/旧截图不改。

## 文档索引

`docs/VS_PLAN.md`（里程碑/范围/D-029~D-037 验收摘要）· `docs/TECH_SPEC.md`（工程约定/命令/测试矩阵/DevTools 参数/D-033/D-032/D-031/D-030 探针与截图）· `docs/DECISIONS.md`（D-001~D-037；D-025 = 5 格实体物品栏重构；D-026 = 新素材/全物品手持/霸主核心通关；D-027 = 自动售货机 Vending Machine 外观；D-028 = Level01 最终布局/售货机 180°/永久取消环境套件；D-029 = 游戏外壳/音频总线/M4 缩减关闭；D-030 = Boss 招式中度重做/震地/Antler/HUD BossWarning/Credits 19 条；D-031 = 自动售货机 9 项新描述/步枪价格展示文本 + 阿豆 5 组 16 句；D-032 = 成长硬暂停（缺水/害虫未清 → GROWING 冻结；删除 ×1.5）+ 害虫 Ladybug 视觉（PestVisual/AABB 0.30m/旧红球 fallback）+ Credits 20（第 20 Ladybug；D-028 单项例外）；**D-033 = 商店草叉/手枪描述 + 普通地块水肥成功文本 + 肥料一次性 +30（care 仍 80）+ 核心死亡位置落点**）· `docs/ARCH_LAYERS.md`（三层拆分/迁移状态/UI 元素说明；D-029 MainMenu/PauseMenu/面板/GameSettings/总线；D-030 Boss/BossVisual/新信号/BossWarning；D-031 ShopPanel 价格展示与 TutorialDialogue 数据；D-032 PestVisual/Pest 契约/Credits 20；D-033 Plot/BossPlot 核心落点与 CropGrowth 肥料契约）· `docs/ART_BIBLE.md`（已冻结风格 B；D-028 HDRI 计划取消）· `docs/ART_PIPELINE.md`（资产管线）· `docs/ASSET_LIST.md`（到货/来源/许可；D-027 Vending Machine；D-028 环境套件/HDRI 取消；D-029 无新素材；D-030 Antler 地刺视觉；D-032 Ladybug 害虫视觉/Credits 第 20 条/D-028 单项例外）· `docs/ENVIRONMENT_SLOTS.md`（历史插槽说明；D-028 永久取消）· `docs/images/`（验收截图；D-034 新增 `m6_gameplay.gif` 与 6 张展示截图，D-033 的 `m5_d033_*` 5 张仍为当前玩法截图，D-032 的 `m5_d032_*` 5 张、D-031 的 `m5_d031_*` 7 张、D-030 的 `m5_d030_*` 5 张、D-029 的 `m5_d029_*`、D-028 及更早为历史）。

## 最近提交

D-037（本轮，本地/未推送）：`10ffa47`（feat(m5)：D-037 ViewModel 物品使用动画——草叉挥舞、喷壶/肥料袋前倾、医疗包向后）· `47cfca5`（fix(m5)：D-037 草叉朝向正前方并改为 0.4s 前刺）· docs 收尾（本文件所在提交，含 D-037 决策/交接/文档与测试计数同步）。
D-036（已发布）：`f5affe7`（feat(m6)：D-036 v1.0.1-demo 补丁发布——LICENSE 入包、版本信息 1.0.1.0 与发布说明）· docs 收尾（本文件所在提交，含 D-036 决策/交接/文档同步与 `v1.0.1-demo` 发布记录）· tag `v1.0.1-demo`；`v1.0.0-demo` 标签与 Release 不动。
D-035（D-036 前本地，已随 v1.0.1-demo 发布）：`95c0eb7`（fix(m5)：D-035 源码许可 All rights reserved 与已施肥胡萝卜提示价修复）· docs 收尾（`5f92fce`；含 README/交接/决策/测试计数与 D-035 块）；`v1.0.0-demo` 标签与 Release 不动。
D-034（本轮，已发布）：`2f9272a`（feat(m6)：D-034 打包与发布——发布包/许可/GIF/README/导出过滤/测试标记）· docs 收尾（本文件所在提交，含 D-034 决策/交接/最终验证与发布记录）· tag `v1.0.0-demo`。

D-033（本地，默认不推送）：`c8887aa`（feat(m5): D-033 商店文本/水肥成功提示/肥料一次性 +30/核心死亡位置落点）· `ed4652a`（test(m5): D-033 文本/肥料/掉落位置断言适配并重算全量断言）· docs 交接收尾（本文件所在提交，含 docs/README 与 5 张 `m5_d033_*` 截图）。
D-032（本地，默认不推送）：`4a0d633`（feat(m5): D-032 缺水/害虫未清除时暂停作物生长 + 害虫 Ladybug 视觉 + Credits 20）· `79d7af5`（test(m5): D-032 成长暂停/Ladybug/许可断言、旧快进与 Credits 19 适配并重算全量断言）· docs 交接收尾（本文件所在提交，含 docs/README/CREDITS 与 5 张 `m5_d032_*` 截图）。
D-031（本地，默认不推送）：`02ff737`（feat(m5): D-031 商店商品描述与步枪价格展示文本调整、阿豆台词更新）· `376bf10`（test(m5): D-031 适配商店/阿豆文案断言并重算全量断言）· docs 交接收尾（本文件所在提交，含 7 张 `m5_d031_*` 截图）。
D-030（本地，默认不推送）：`2ba2d40`（feat(m5): D-030 Boss 招式中度重做（一阶段拍地→地刺、二阶段固定循环与震地、强化萝卜怪×2、孢子弹幕提速、Antler 地刺美术、HUD 震地字幕））· `4b42750`（test(m5): D-030 适配 Boss 招式/地刺表面/震地/强化萝卜怪/子弹幕/HUD 字幕/Antler 契约测试并重算全量断言）· docs 交接收尾（本文件所在提交）。
D-029（本地，默认不推送）：`27ca304`（feat(m5): D-029 游戏外壳 MainMenu/PauseMenu/设置/操作说明/制作名单 + 音频总线/GameSettings）· `ede2930`（test(m5): D-029 菜单/设置/音频/启动流程测试并重算全量断言）· docs 交接收尾（本文件所在提交）。
D-028（本地，默认不推送）：`7025af0`（feat(m4): D-028 用户重排 Level01 并调整售货机朝向 180°）· `bec0ca4`（test(m4): D-028 更新基线/朝向断言并重算全量断言）· docs 交接收尾（f6cee95）。
D-027：`e00f16e`（feat(m3): D-027 接入自动售货机 Vending Machine 外观）· `b34868e`（test(m3): D-027 增加 ShopTerminal 模型/回退契约测试）· `7bd12f8`（docs(m3): D-027 决策/交接/文档同步与验收截图）。
D-026：`3c81cf4`（feat(m3): D-026 新素材替换（蘑菇/Gem/GemGreen/Jewel）、全物品手持模型与霸主核心通关流程）· `292b094`（test(m3): D-026 适配物品/HUD/ViewModel/Boss 流程测试并重算全量断言）· `8be218e`（docs(m3): D-026 决策/交接/文档同步与验收截图）。
D-025：`d31f442`（feat(m3): D-025 五格实体物品栏与统一拾取/丢弃/使用/交付；含医疗包/肥料素材接入与 CREDITS/ASSET_LIST）· `8ba7c35`（test(m3): D-025 重写物品栏与 HUD 测试并适配全量 15 测试）· `26d9f89`（docs(m3): D-025 决策/交接/文档同步与验收截图）；基线尚未推送 GitHub（认证失败，用户稍后处理）。
历史：D-024 `f5c5351` · `adf7b05` · D-023 `d69523f` · `49707bf` · D-022 `df17b20` · `587ba74` · D-021 `a71593b`/`2b052a6`/`34ea0e4` · D-019 `501e58b`/`7da16af`/`451ee6e` · D-018 `da7a05b` · D-020 `602c2f8` · D-017 `7c1b12f` · D-015 `14cf5c9`。
