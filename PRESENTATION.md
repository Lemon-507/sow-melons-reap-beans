# PRESENTATION — 界面、关卡、视觉与素材映射

> 玩法规则见 `SPEC.md`，逐字文案见 `TEXTS.md`。本文件描述“长什么样、放在哪、素材怎么用”。基准逻辑画布 **1152×648**；`canvas_items + expand` 下 1280×720 与 1920×1080 必须完整、不重叠。`docs/reference/` 中的 7 张旧版本真机截图只用于对照菜单/HUD/玩法布局与观感（其环境仍是旧白模）；环境风格参考新增的 `kenney_nature_kit_sample.png` 与 `kenney_nature_kit_preview.png`。

## 1. 全局界面约定

- CanvasLayer 从低到高：SpeechBubble **9** < HUD **10** < ShopPanel **20** < ResultPanel **30** < MainMenu / PauseMenu **40** < SavePanel **50**。设置/操作/制作名单是主菜单/暂停菜单 `Root` 下的 Control 子节点，随父菜单层；SavePanel 为独立的 CanvasLayer（见 §5.6）。
- 所有界面瞬时显隐，无 Tween、无转场、无加载画面、无打字机；没有默认焦点设置（不 `grab_focus`）。除商店按钮 `focus_mode=NONE` 外，按钮/滑条沿用 Godot 默认键盘可聚焦行为，Tab 可遍历。
- 鼠标规则：主菜单/Pause/Shop/Result 打开时 `MOUSE_MODE_VISIBLE`；Pause/Shop/Result 关闭后 `CAPTURED`；回主菜单保持 VISIBLE；SavePanel 用于保存/读取期间保持 VISIBLE（读取成功后由加载流程置 CAPTURED）；HUD、SpeechBubble 永不改鼠标，且所有 HUD/SpeechBubble Control `mouse_filter=IGNORE`。
- 暂停：PauseMenu、ShopPanel、ResultPanel 打开时 `get_tree().paused=true`；三者、SavePanel 与 SpeechBubble 的 process_mode 为 `ALWAYS`；HUD 默认（暂停冻结，计时停止）。设置/操作/制作名单/存档面板不自行暂停，随父菜单状态。
- 唯一使用引擎默认字体（`Assets/Fonts` 为空）；图标使用根 `icon.svg`。

## 2. 关卡（`res://Scenes/World/Level01.tscn`）

根 `Level01` 为 Node3D，无根脚本。节点与坐标：

| 节点 | 位置 / 尺寸 / 配置 |
|---|---|
| `WorldEnvironment` | 程序化天空 `ProceduralSkyMaterial`（horizon/ground horizon 约 `(0.66224,0.67174,0.68674)`，可按 Nature Kit 微调）；`background_mode=2`；`glow_enabled=true`；无雾/SSAO/SSR/HDRI/新后处理套件 |
| `Sun` | 唯一 DirectionalLight3D，约旋转 `(-60°,150°,0°)`，开阴影；可为 Kit 观感微调色温/亮度，无补光 |
| `Geometry/Ground` | StaticBody3D + Box 30×0.5×30，中心 `(0,-0.25,0)`，顶面 y=0；**碰撞保持**；可见面改用 Nature Kit 草地/路径/地面装饰，不再显示灰盒 |
| `Geometry/WallNorth/South` | Box 30.6×1.5×0.3，中心 `(0,0.75,±15.15)`；顶面 y=1.5；碰撞保持；可见视觉改为悬崖/岩石/树木/栅栏组合（视觉不加碰撞） |
| `Geometry/WallEast/West` | Box 0.3×1.5×30.6，中心 `(±15.15,0.75,0)`；同上 |
| `Geometry/CoverG` | Box 1×0.6×1，中心 `(-3,0.3,11)`；**唯一掩体**（不存在 CoverA–F）；碰撞保持；可见视觉改为岩石/木桩/原木等 Kit 道具 |
| `Geometry/PlatformA/B` | Box 3×1.5×3，中心 `(5,0.75,-8)` 与 `(5,0.75,8)`；顶面必须保持 y=1.5；可见视觉改为 Kit 岩石/草皮平台，顶面保持干净以便震地红/绿标记 |
| `Geometry/StepA/B` | Box 1.5×0.5×1.5，中心 `(5,0.25,-10.25)` / `(5,0.25,10.25)`；碰撞保持；可见视觉改为 Kit 石台/台阶 |
| `MushroomSpawner` | 根下 Node3D + 刷新脚本（参数见 SPEC §5） |
| `Props/Plot01..04` | 普通地块（根 Node3D + 逻辑脚本；运行时建 AimArea layer 4）；逻辑位置 `(-10,0,-3)`、`(-6,0,-3)`、`(-10,0,1)`、`(-6,0,1)`；可见底图改为 Kit 土壤/草地拼块（保持可种植顶面与交互清晰），视觉不替换作物/怪物模型 |
| `Props/BossPlot` | 逻辑位置 `(4.8138185,0,0)`，`plot_id="boss"`；运行时建 AimArea 与仪式种子球（r=0.25，阶段变色/放大 0.8→1.1→1.4，等待脉动）；底图改为 Kit 深色土壤/石环，保持仪式种子球与预警可见 |
| `Props/CrashedShip` | 位置 `(-5.8,0,13)`；碰撞 4.4×1.35×2.9、中心 y=0.6；视觉飞船，半埋倾斜，见 §5 模型 |
| `Props/GuideNPC` | 位置 `(-1.8,0,11.9)`；头顶 `!` Label3D（y=2.3）、`BubbleAnchor` y=2.3；碰撞胶囊 r=0.38、高 1.9；面朝玩家出生方向；交互提示常量见 TEXTS |
| `Props/ShopTerminal` | 位置 `(-5.269635,0,10.200746)`，视觉 yaw 180°（正面朝世界 -Z、背靠飞船）；碰撞 0.8×2×0.4、中心 y=1；模型高 2.0 |
| `HUD`、`ShopPanel`、`ResultPanel`、`SpeechBubble`、`PauseMenu` | 根下实例，layer 10/20/30/9/40 |
| `Player` | 出生 `(0,1.05,13)`，yaw 0（朝 -Z）；结构见 SPEC §1 |
| `OverviewCamera` | `(0,24,0)`，俯视（约 rotation.x=-90°），fov 70；仅供总览/探针 |
| `LevelArtRoot` | 不使用、不实例化（旧历史文件） |

- **场景内没有固定敌人/怪物/Boss 节点**。蘑菇、害虫、萝卜怪、强化萝卜怪、Boss、二阶段精英、核心与掉落物全部运行时生成（位置规则见 SPEC）。不要额外加刷怪点或敌人。
- 场景唯一高台是 PlatformA/B（3×3，y=1.5），通过 StepA/B（0.5）可达；Boss 震地安全区依赖这个几何（任何着地且脚下 ≥1.45m 的表面都安全）。不要改布局尺寸。
- **不再白模（新增需求）**：所有以上列出的灰盒/色块可见面都必须用 Nature Kit 模型或同风格材质呈现；碰撞盒、坐标、平台高度、交互范围、AI 与生成逻辑保持不变。装饰物不加碰撞层。

### 2.1 环境套件（Kenney Nature Kit 2.1）

- **来源**：`Assets/_inbox/kenney_nature-kit/` 原始包；已将 329 个 GLB 从 `Models/GLTF format/` 原样复制到 `Assets/Models/Environment/NatureKit/`（可导入）；许可文本在 `Assets/Licenses/KenneyNatureKit-License.txt`（CC0 1.0，礼节署名）。全部 329 个无需都用，按下述用途挑选。
- **推荐用途**：
  - 地面/路径：`ground_grass`、`platform_grass`、`ground_path*`、`path_stone*`、`crops_dirtSingle`、`crops_dirtRow`；以 30×30 可玩地面为基准铺草地/路径，保留 y=0 顶面与碰撞。
  - 边界：`cliff_*`、`rock_large*`、`rock_tall*`、`stone_*`、`tree_*`、`fence_*`；沿 ±15 的场地边缘摆放，隐藏/替换旧灰墙外观，旧墙碰撞可保留为不可见。高树/悬崖放到边界外或墙后形成包围感，不挡玩家出生（0,1.05,13，朝 -Z）的视野，不遮挡 NPC/售货机/地块。
  - 装饰：`grass*`、`flower_*`、`plant_bush*`、`log*`、`stump_*`、`campfire_*`、`tent_*`、`pot_*`、`sign` 等；集中在飞船/NPC/售货机周边与场地边缘；可营造营地，但不要挡路、不要挡住交互提示。
  - 平台/掩体：`rock_*`、`cliff_block*`、`platform_stone`、`log_large`；顶面与已给碰撞高度一致（PlatformA/B 顶面 y=1.5，StepA/B 0.5，CoverG 0.6），平台顶面不要放高装饰。
- **禁止与注意**：
  - Kit 装饰必须是纯视觉（无 `StaticBody3D`/`CollisionShape3D`/`Area3D`）；不要复制带碰撞的模型，也不要给它们新物理层。不得改变蘑菇刷新避障、瞄准/武器射线（mask 6 / 全开）、Boss 震地红绿标记、交互距离和路径。
  - 不要用 Kit 的 `mushroom_*` 装饰放在可玩区域内（易与可拾取蘑菇混淆）；不要用 Kit 模型替换胡萝卜/南瓜/核心/武器/NPC/飞船/敌人等现有玩法视觉。
  - 不要遮挡 Boss 震地的红/绿地面标记、Boss HUD 字幕、HUD 槽位或对话气泡；Boss 竞技场中心保持空旷。
  - 模型可运行时缩放/旋转/复制，但不得改写 GLB 文件或贴图；如需比上述建议更多模型，只从已复制的 NatureKit 内选择。
- 允许微调 `WorldEnvironment`/`Sun` 让它更贴近 Kit 的自然配色；不加入 HDRI、雾、新后处理或其它新素材。性能目标仍为 1080p 60FPS、draw calls <800、每模型材质 ≤2、纹理 ≤1024、粒子 <300；静态装饰节点建议保持克制（≤250 个 MeshInstance3D），优先共享资源。
- `docs/reference/kenney_nature_kit_sample.png` 与 `kenney_nature_kit_preview.png` 可作 Kit 风格参考（非运行时素材）。

## 3. 3D 模型、归一与回退

路径均在 `res://Assets/Models/` 下；只做运行时缩放/旋转/材质染色，不改文件。**模型缺失时**：ViewModel 隐藏、ItemPickup 回退彩色符号球、ItemIcon 回退 2D 符号块、Boss 回退红胶囊、NPC 灰胶囊、飞船粉紫盒、售货机黄盒、害虫红球、蘑菇程序化蘑菇、核心发光球；`Carrot.glb`（PlotVisual）和 `CarrotCharacter.glb`（MonsterVisual）可静态引用（素材已在）；`spark_04.png` 用于 KillBurst。

| 对象 | 模型 / 归一与朝向 / 回退 |
|---|---|
| 胡萝卜 | `Crops/Carrot/Carrot.glb`；PlotVisual 归一成熟高 0.85m，阶段因子 0.30 / (0.40→1.0) / 1.0 / 1.0±0.06，混种偏移 `(-0.36,0,0.18)`；MUTATING 时脉动并向红 `(1,0.2,0.15)` 混 0.55 |
| 南瓜 | `Crops/Pumpkin/Pumpkin.glb`；归一 0.9m，阶段同胡萝卜，混种偏移 `(0.38,0,-0.10)`；缺失回退 Boss 南瓜 → 程序化橙色扁球+绿梗 |
| 霸主南瓜 | `Boss/Pumpkin/Pumpkin.glb`；高度归一 2.6m、yaw 180°、底对齐 -1.6m；缺失回退红胶囊 r=1.2 高 3.2；受击闪红 0.1s，阶段色常量存在（暗红/粉红/暴露金） |
| 萝卜怪 / 强化 | `Monsters/CarrotCharacter/CarrotCharacter.glb`；子节点 scale 0.24、包装层 yaw 90°、模型脚底 -0.8m；精英 ×1.25、向橙红 `(1,0.28,0.10)` 混 50%；无骨骼动画，程序化浮动/受击闪红（0.12/0.18s）；死亡隐藏模型 + KillBurst + `kill_it` |
| 阿豆 | `Characters/Astronaut/Astronaut.glb`；高归一 1.85m、yaw 180°、整体面朝 `face_target`；播放名称含 Idle 动画后 seek 0.1s 暂停；隐藏 `Pistol` 网格；缺失回退灰胶囊 0.32×1.7 |
| 瓜豆号 | `Props/Spaceship/Spaceship.glb`；最长边 4.6m、yaw 160°、tilt `(-6,0,9)` 再下沉 0.22m；冻结动画；缺失回退粉紫盒（船体 4.2×0.8×1.8 + 尾翼 0.8×0.8×1.8） |
| 自动售货机 | `Props/VendingMachine/VendingMachine.glb`；高度归一 2.0m、底 y=0；模型局部 yaw 180°；缺失回退黄盒 0.8×2×0.4 |
| 害虫 | `Props/Pest/Ladybug.glb`；合并 AABB 最长边归一 0.30m、**三轴居中**；缺失回退 `Visual/Body` 红球（半径 0.1、高 0.2） |
| 地刺 | `Props/Antler/Antler.glb`；高度归一 1.2m、底贴表面、水平居中；yaw 轮换 `[25,105,-65]°`；冒出 0.12s / 停留 0.35s / 缩回 0.18s；仅视觉无碰撞 |
| 蘑菇 | `Items/Mushroom/Mushrooms.glb`；世界最长边 0.42m、底贴地；视觉自转 1.5 rad/s；缺失程序化白柄红伞 |
| 基础核心 | `Items/BaseCore/Gem.glb`；最长边 0.32m、居中悬浮、自转 2.0 rad/s；缺失青色发光球 r=0.16 |
| 强化核心 | `Items/EliteCore/GemGreen.glb`；最长边 0.416m（0.32×1.3）、自转 2.0；缺失橙金发光球 r=0.16×1.3 |
| 霸主核心 | `Items/BossCore/Jewel.glb`；作为 ItemPickup 最长边 0.38m，缺失符号球 |
| 肥料 / 医疗包 | `Items/Fertilizer/FertilizerBag.glb`、`Items/Medkit/FirstAidKit.glb`；地面掉落物目标 0.30m，缺失符号球 |
| 武器 | `Weapons/Pitchfork/Pitchfork.glb`（掉落 .85）、`Weapons/Pistol/Pistol.glb`（.42）、`Weapons/AssaultRifle/Assault_Rifle.glb`（.85）、`Weapons/WateringCan/WaterCan.glb`（.45） |
| VFX | `Textures/VFX/spark_04.png`（512×512）用于 KillBurst（GPUParticles3D：28 粒、寿命 0.45s、one_shot、初速 2.5–6、颜色 `(1,0.72,0.25)`、1.2s 后释放）；Boss 死亡生成 2 个 KillBurst |

PlotVisual 每帧只读逻辑状态，不写逻辑；EMPTY/MONSTER 隐藏，GERMINATING 0.30，GROWING 线性到 1.0，MATURE 1.0，MUTATING 1.0+0.06·sin。混种同时显示双株。所有 Visual 子树无碰撞。

## 4. ViewModel 与手持表现

- ViewModel 挂在 `Player/Head/Camera3D/ViewModel`，根局部位置 `(0.17,-0.14,-0.31)`；无手部骨骼。切槽每帧读取选中物品，使用动画期间延迟切换；同时 Mount 下最多 1 个模型；未知/空槽隐藏。
- **Bob**：速度 >0.2 时 `phase += delta*7.0*clamp(speed/7.2,0.6,1.25)`，位移 `(sin(phase)*0.008*0.4, -abs(sin(phase*2))*0.008, 0)`。
- **后坐力**（仅手枪/步枪）：`acc=-250*offset-22*velocity`；每帧先速度后 offset，offset 钳 0..0.05；每次开火 `velocity += 1.0`（上限 3.0）；根位置 = base+bob+`(0,0.15*offset,offset)`，rotation.x=0.9*offset；切枪归零。
- **使用动画**（Mount 局部变换，以物品 AABB 中心为枢轴，`pose=sin(t*PI)`，结束后回 Identity）：草叉 0.40s 无旋转位移 `(0,0,-0.34)`（前刺）；喷壶 0.28s pitch -30° 位移 `(0,-0.015,-0.01)`；肥料袋同上；医疗包 0.26s pitch +28° 位移 `(0,0,0.04)`。仅由 `tool_used` 触发（草叉有效挥击/空挥、普通浇水成功、普通施肥成功、医疗包成功）；失败、换弹、种子/核心、霸主仪式水肥不触发。动画结束前延迟切换选中模型。
- 15 项模型与归一（`scale` 为固定倍率，`norm` 为按 AABB 最长边归一到该米数）：

| item_id | 模型（相对 Assets/Models） | ViewModel 尺寸/朝向 | 掉落物最长边 | Icon 符号/fill |
|---|---|---|---|---:|
| pitchfork | `Weapons/Pitchfork/Pitchfork.glb` | scale 0.18；yaw 180°；center 目标 `(0.28,-0.30,-0.45)` | 0.85 | 叉 / 0.90 |
| watering_can | `Weapons/WateringCan/WaterCan.glb` | scale 0.05；yaw -90°、pitch -12°；center `(0.15,-0.06,-0.30)` | 0.45 | 壶 / 0.86 |
| pistol | `Weapons/Pistol/Pistol.glb` | scale 0.121；yaw 90° | 0.42 | 枪 / 0.88 |
| rifle | `Weapons/AssaultRifle/Assault_Rifle.glb` | scale 0.1945 | 0.85 | 步 / 0.88 |
| carrot_seed | `Crops/Carrot/Carrot.glb` | norm 0.10；yaw 35°、roll 35° | 0.28 | 萝种 / 0.68 |
| pumpkin_seed | `Crops/Pumpkin/Pumpkin.glb` | norm 0.10；yaw 20° | 0.28 | 瓜种 / 0.68 |
| boss_seed | `Boss/Pumpkin/Pumpkin.glb` | norm 0.12；yaw 20° | 0.30 | 霸种 / 0.70 |
| carrot | `Crops/Carrot/Carrot.glb` | norm 0.19；yaw 30°、roll 28°；center `(0.23,-0.07,-0.32)` | 0.42 | 萝 / 0.88 |
| pumpkin | `Crops/Pumpkin/Pumpkin.glb` | norm 0.16；yaw 20° | 0.45 | 瓜 / 0.88 |
| mushroom | `Items/Mushroom/Mushrooms.glb` | norm 0.15；yaw 20° | 0.40 | 菇 / 0.88 |
| base_core | `Items/BaseCore/Gem.glb` | norm 0.11 | 0.32 | 核 / 0.84 |
| elite_core | `Items/EliteCore/GemGreen.glb` | norm 0.143 | 0.42 | 强 / 0.86 |
| boss_core | `Items/BossCore/Jewel.glb` | norm 0.16；yaw 50°、pitch -15°、roll 15° | 0.38 | 霸核 / 0.86 |
| fertilizer | `Items/Fertilizer/FertilizerBag.glb` | norm 0.15；yaw 20° | 0.30 | 肥 / 0.80 |
| medkit | `Items/Medkit/FirstAidKit.glb` | norm 0.13；yaw 20° | 0.30 | 医 / 0.80 |

- 除 pistol/rifle 外所有 ViewModel 物品 `center=true`、默认目标中心 `(0.22,-0.06,-0.30)`；手枪/步枪 offset 0。固定 scale 与 norm 同时存在时按旧规则：`最终 scale = base_scale × normalize / AABB 最长边`。
- 掉落物/拾取视觉 `ItemPickup`：无碰撞 Node3D，按表归一最长边，底贴地、水平居中、冻结动画、绕 Y 自转 1.2 rad/s；缺失时用半径 0.13 的彩色球 + Label3D 符号（`叉/壶/枪/步/萝/瓜/霸/萝/瓜/菇/核/强/霸核/肥/医`，未知 `?`）。所有 15 类都可被 Q 丢弃并再次拾取。

## 5. UI 画面

### 5.1 主菜单与暂停菜单

- **MainMenu**（CanvasLayer 40，组 `main_menu`）：全屏 `Dim` 色 `(0.015,0.025,0.04,0.84)`；居中金色标题 “Sow Melons, Reap Beans!”（62px，`(1,0.9,0.4)`）；中心 VBox **6 个按钮**（最小高 56、字号 24、字色 `(0.97,0.95,0.88)`，间隔 14，必要时略缩间距/高度确保 648 逻辑高度内不溢出）：开始游戏/读取存档/设置/操作说明/制作名单/退出游戏；`Root` 下挂三个隐藏 Control 面板 SettingsPanel/ControlsPanel/CreditsPanel，另有 SavePanel（CanvasLayer 50，读取模式，见 §5.6）。打开任一子面板时隐藏标题与按钮，关闭全部后恢复；`Start` 走 `reset_run`+切 Level01，`读取存档` 打开 SavePanel，`Quit` 退出；根菜单 Esc 有子面板时先关子面板（SavePanel 优先），否则无动作。DevTools 截图模式见 SPEC §1。
- **PauseMenu**（CanvasLayer 40，组 `pause_menu`，ALWAYS，Level01 根下）：全屏 Dim `(0.01,0.02,0.035,0.76)`；标题 “已暂停”（56px 金），下方 “按 ESC 继续”（18px）；VBox **7 个按钮**（最小高 52、字号 22、间隔 12，必要时略缩间距确保 648 内不溢出）：继续游戏/存档/设置/操作说明/制作名单/返回主菜单/退出游戏；三个共享 Control 子面板（Settings/Controls/Credits）+ SavePanel（存档/读取模式，层 50）。`open()` 若已可见、树已暂停或存在可见 shop/result 则拒绝；打开即暂停+鼠标可见；关闭恢复捕获/继续。Esc 优先级：SavePanel 可见→先关它；否则本菜单可见→有子面板先关子面板，否则 close；否则若树暂停或有 shop/result 可见→不管；否则 open。返回主菜单时 reset_run 并切回主菜单。Settings/Controls/Credits 不会自动改鼠标/暂停。
- **SettingsPanel**（全屏 Control，隐藏）：Dim α0.72；卡片最小宽 760、内边距 32/28；标题“设置”；三行 HSlider（0..100，step 1，默认 100）与右对齐 Label（最小宽 170、字号 18）：“主音量：%d%%”“音乐音量：%d%%”“音效音量：%d%%”；全屏 CheckButton（画面 Text 全屏）；按钮“恢复默认”“返回”。滑块即时写 `GameSettings` 并刷新标签；恢复默认后 refresh；Back 关闭并 emit closed。头注释/标题字号 36 金色。
- **ControlsPanel**：卡片最小宽 700；标题“操作说明”（36px 金）；正文 12 行（18px、行距 6，逐字见 TEXTS）；按钮“返回”；可滚动?（不需要，能完整显示）；Back=close。
- **CreditsPanel**：卡片最小宽 1000；标题“制作名单”；ScrollContainer 最小高 420，自动换行 14px 文本框，生成文本 = 头部 `素材与致谢（Assets/Licenses/CREDITS.md · 全部 22 条必须展示署名）` + 空行 + 22 条（每条之间空行，逐条见 TEXTS）；按钮“返回”。只读滚动，不创建超链接。
- 以上子面板统一 `open()/close()/is_open()`，已可见时不重复 emit opened；Back=close；不处理 Esc（由父菜单处理）、不暂停、不改鼠标。

### 5.2 商店 ShopPanel

CanvasLayer 20，组 `shop_panel`，ALWAYS：全屏 Dim α0.55；居中 Panel 最小宽 1040、内边距 24/20；VBox 间隔 10：标题“自动售货机”（26px）、居中金币标签“金币：%d”（18px 金色）、9 个动态 Button（默认高度、字号 15、自动换行、不可聚焦；动态读取顺序并按 `%s    %s    —  %s` 拼文本，锁定追加 `    · <锁提示>`）、Message（15px 黄）、Hint“暂停中 · 点击购买 · 灰显商品需先解锁 · ESC 关闭”（13px 灰）、CloseButton“关闭（ESC）”。无 ScrollContainer，面板实测高度约 541（逻辑 648 放得下）。
- 锁定按钮 disabled、modulate `(0.62,0.64,0.70)`、禁用字体色 `(0.64,0.66,0.70,0.95)`、tooltip=锁提示；解锁恢复。购买成功 Message=`已购买：<名>` + recycle 音；失败显示错误原文；购买后不关闭面板，金币/状态未变则按钮不变。打开清空 Message，每次购买 refresh；Esc 仅可见时关闭。可重复购买，无已售/拥有状态。金币显示初值不重要，打开/refresh 必覆盖。

### 5.3 结算 ResultPanel

CanvasLayer 30，组 `result_panel`，ALWAYS。全屏 IGNORE，Dim α0.6，居中 Panel 最小宽 560，内边距 32/28，VBox：Title 42px / TimeLabel 22px / RatingLabel 22px / Hint 14px。`open()` 通关：标题“通关！”金色 `(1,0.9,0.4)`，TimeLabel“用时：mm:ss”，RatingLabel“评级：X”，Hint“按 R 重开整局 · ESC 暂时关闭”，可 Esc 关闭、可重复打开；`open_failure()`：标题“失败”红 `(1,0.35,0.35)`，TimeLabel“用时：mm:ss”，RatingLabel“本局结束”，Hint“按 R 重开整局”，Esc 无效。两者打开即暂停/鼠标可见/run_active=false；R 可见时重开。成功面板没有按钮；**失败面板新增两个按钮** `重新开始`、`从存档开始`（展开时在 Hint 下方一行）：`重新开始` 走原 R 重开路径，`从存档开始` 打开 SavePanel 读取模式（无存档时面板显示 `暂无存档`）；失败面板 ESC 仍无效。存档面板在 ResultPanel 之上层 50。

### 5.4 HUD（CanvasLayer 10，组 `hud`，所有 Control IGNORE）

基准 1152×648，按锚点贴边；关键矩形（像素）：

| 元素 | 位置与样式 |
|---|---|
| HPBar / HPText | 左上 x16..248，y12..42；HPText 14px；文字 `HP %d/%d`；受击红闪全屏 0.25s（α 峰值 0.35） |
| TimerLabel | x16..320，y48..72；16px；`用时 mm:ss` |
| DebugLabel | x16..500，y78..102；14px；默认隐藏；F3 切换；`FPS %d | 冲刺/行走 | %.1f m/s` |
| BossBar/BossText | 顶部居中宽 640，y10..34，隐藏直到存在 `boss` 组；14px；`霸主南瓜 %d/%d`；实际 max 取 Boss 3000 |
| Crosshair | 屏幕正中 20×32；22px α0.85；`+` |
| AmmoInfo | 右下 x=right-260..right-16，y=bottom-140..-110；15px 右对齐；选中枪显示 `手枪 6/6` / `步枪 30/30` / `手枪 换弹中…`；否则隐藏 |
| GoldLabel | 右下同宽，y=bottom-104..-74；17px 金色；`金币 %d`（无冒号） |
| Prompt | 底部居中 800×30，y476..506（648 画布）；20px 金黄；默认隐藏，由交互组件每物理帧写 |
| Toast | 居中 640×36，y372..408；20px 橙黄；1.5s，最后 0.4s 线性淡出；不换行 |
| BossWarning | 居中 960×54，y224..278；26px 橙金、6px 深色描边；超时直接隐藏；清空时清文本 |
| CropInfo | 右上 x=right-560..right-16，y12..40；15px 右对齐；由瞄准射线写 |
| ItemBar | 底部居中 500×92，x326..826，y520..612；HBox 5×92×92，间隔 10 |
| ItemSlot | 圆角 10、边框 4 边；选中：底 `(0.17,0.15,0.10,0.96)`、边 `(1,0.88,0.4)` 宽 2；非空未选：底 `(0.055,0.068,0.092,0.9)`、边 `(0.78,0.84,0.94,0.55)` 宽1；空未选：底 `(0.04,0.048,0.064,0.78)`、边 `(0.72,0.78,0.88,0.34)`；空槽被选也显示选中样式 |
| 槽内 | 左上是 `1..5`（14px 描边 4，常显）；右上是“种”（13px 橙黄，仅三种种子且非空显示）；中间 `ItemIcon3D` 铺满内缩 4px，空槽移除释放，同槽同物复用 |
| ItemInfo | 左下 x16..316，y=bottom-138..-44；14px 顶对齐自动换行；空 `当前物品：空`，非空 `当前物品：<名>\n<用途提示>` |
| Controls | 底部居中 1120×22，y=bottom-30..-8；13px 居中；单行操作提示（TEXTS） |

- 物品栏不显示数量/堆叠；金币单独显示；选中空槽也显示高亮。所有 HUD 子 Control 的 mouse_filter=IGNORE；HUD 无输入（除 F3）。Toast 与 BossWarning 互相独立；BossWarning 计时冻结于暂停。数值/文案见 TEXTS。
- **ItemIcon3D**：`Control` 子类，懒创建 SubViewport 256×256（transparent_bg、own_world_3d、MSAA 4x、UPDATE_ONCE 仅渲染一次）；正交相机从 +Z 方向绕 Y 偏 32°、抬高 22°、距离 6、near .1、far 40；自动用可见网格 AABB（按变换投影）把最大投影边拟合为 2.0，fill 按物品配置 clamp(0.5..0.97)，相机 size=2/fill；环境 BG_CLEAR、环境光 `(0.80,0.85,0.96)` 0.5×exposure、无反射、线性色调映射；三盏无阴影方向光（Key 1.0×exp 方向 (-0.45,-0.80,-0.55)、Fill 0.5×exp、Rim 0.5×exp，颜色/方向见旧配置），冻结模型动画。任一失败/未知回退 2D 面板（底 `(0.135,0.15,0.185)`、边 `(0.36,0.40,0.46)`、圆角/字号按控件大小，显示符号）。15 项路径与 fill 见 §4 表；具体 yaw/pitch/roll 偏好可按截图微调（步枪 icon yaw -75°/pitch 14°，各物品通常 0–24°）。不每帧渲染；图标不影响玩法。

### 5.5 对话气泡 SpeechBubble

CanvasLayer 9，组 `speech_bubble`，ALWAYS，初始隐藏，纯展示（无按钮、所有 Control IGNORE）。Root 全屏；Bubble PanelContainer 固定宽 600、内边距 22/14/22/12、深蓝底 `(0.055,0.063,0.086,0.95)`、2px 金边、圆角 14、阴影；内 VBox：Speaker 15px 橙、Body 19px 白（最小宽 556、自动换行）、Hint 14px 橙右对齐。文本/显示规则见 SPEC §8，文本见 TEXTS。屏幕定位：取 target 的 `BubbleAnchor` 世界坐标投影，`x=anchor.x-300`，`y=anchor.y-16-bubble_h`；x 夹 `14..viewport_w-600-14`，y 夹 `24..viewport_h-184-bubble_h`；不在镜头内/背对/场景暂停/headless 时安全隐藏内层，但逻辑状态可保留。逻辑显示（`visible`）由 GuideNPC 控制，无时长。`!` Label3D 的条件见 SPEC。

### 5.6 存档面板 SavePanel（新增）

- 独立 CanvasLayer **50**，组 `save_panel`，`PROCESS_MODE_ALWAYS`，初始隐藏；卡片风格与 Settings/CreditsPanel 一致（Dim、居中卡片，最小宽约 900，内边距约 28）。标题 `存档`（36px 金）；四行槽位，每行依次为槽名（`自动存档` / `手动存档 1` / `手动存档 2` / `手动存档 3`）、状态/摘要（空 `空`；非空 `用时 %s · 金币 %d`）、`读取` 按钮；手动槽额外有 `保存`（空槽）或 `覆盖`（有存档）按钮；自动槽无保存/覆盖按钮。底部 Message（15px）、提示 `自动存档由种植或召唤霸主触发 · 手动存档最多 3 个`（13px 灰）、`返回` 按钮。
- 模式：从暂停菜单打开 `存档` 可保存/读取；从主菜单 `读取存档` 或失败面板 `从存档开始` 只读取（不显示手动保存按钮）。空槽不提供可用的读取操作（禁用或点击提示 `这个存档是空的`）；如果没有自动/手动存档，打开后 Message 显示 `暂无存档`。`返回`/ESC 关闭面板回到来源菜单（ESC 由 SavePanel 先消费，底层菜单保持原状态）；从暂停菜单打开时游戏保持暂停，底层 `PauseMenu` 仍在下层。
- 保存成功 Message=`已保存到 %s`（槽名）；保存失败=`保存失败：无法写入存档`；读取失败=`读取失败：存档损坏或版本不兼容`；读取空槽=`这个存档是空的`；读取成功关闭面板并按 SPEC §10 恢复后进入游戏（取消暂停、鼠标 CAPTURED）。读档/保存的具体规则见 SPEC §10。
- 存档面板由 MainMenu、PauseMenu、ResultPanel 按需实例化/调用；不要修改原有的设置/操作/制作名单面板行为。面板所有按钮可鼠标点击；保持无默认焦点的风格即可。

## 6. 音频与性能

- 音频文件与音量/总线/触发规则见 `SPEC.md` §9。无音乐文件、无字体文件；`Music` 总线留空。原有 19 GLB + 8 PNG + 4 音频，新增 11 个 OGG 音效（共 15 个音频）与 329 个 Nature Kit GLB，另有 CREDITS；新音效原样复制自 Kenney Impact Sounds / Sci-Fi Sounds。
- 目标：1080p 60 FPS；draw calls <800；每模型材质 ≤2；纹理 ≤1024；同时粒子 <300。不要通过删视觉/改逻辑来“优化”掉已有表现。
- 新素材边界：只允许使用原有玩法素材、已就位的 Kenney Nature Kit 与 `Assets/Audio/SFX/` 中已登记的 11 个 Kenney 音效；不引入其它环境套件/HDRI/新后处理/新模型。`LevelArtRoot.tscn` 历史文件不接入（新工程若生成，也可省略）。原 31 个玩法素材不得替换，11 个新音效不得改写。
- 参考截图说明：`main_menu.png`、`hud.png`、`farming.png`、`dialogue.png`、`shop.png`、`boss_quake_warning.png`、`result.png` 是旧版本的真实画面，只用于还原 UI/玩法布局与旧观感（环境为新 Kit 重做，不再照搬白模）；`kenney_nature_kit_sample.png`、`kenney_nature_kit_preview.png` 是环境风格参考。它们都不参与游戏资源导入（目录含 `.gdignore`）。
