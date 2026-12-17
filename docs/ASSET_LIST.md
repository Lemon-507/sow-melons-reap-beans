# 素材清单与到货状态（ASSET_LIST，D-037 后；D-034 无新素材，4 个占位 SFX 定稿、Music 留空；D-035 源码许可 All rights reserved（根 LICENSE），无新素材；D-036 v1.0.1-demo 发布无新素材；D-037 ViewModel 使用动画无新素材；D-032 接入用户新下载并明确要求的 Ladybug（害虫 Pest 世界视觉，CC-BY 3.0），是 D-028「新美术导入永久取消」的单项例外；D-031 无新素材/许可不变；D-027 接入自动售货机 Vending Machine，D-028 环境套件/HDRI/其它新美术导入永久取消，D-029 无新素材，D-026 新增蘑菇 / 基础核心 / 强化核心 / 霸主核心，D-030 接入用户已下载的 Antler（仅地刺视觉，CC-BY 3.0））

> 用途：记录「用户下载 → `Assets/_inbox/` → 探针验收 → 复制到 `Assets/<类别>/` → CREDITS 登记」的到货状态与后续下载清单。
> 下载方式：你在浏览器下载后，原始包放到 `Assets/_inbox/<pack名>/`（该目录不入 git，含 `.gdignore`），
> 并在 `Assets/_inbox/SOURCE.txt` 写清来源页 URL + 作者 + 许可 + 下载日期。AI 负责导入、整理、登记。
> 许可红线：只收 **CC0 / Public domain** 或**明确允许商用/可署名的 CC-BY**；禁止 NC / ND / 来源不明 / 需注册才能商用的素材。
> 关联：[CREDITS.md](../Assets/Licenses/CREDITS.md)（逐文件登记 + 必须展示的署名）· [ART_PIPELINE.md](ART_PIPELINE.md) · [ART_BIBLE.md](ART_BIBLE.md)。

## 0. 当前到货与接入状态（2026-12-17，D-037 后；Ladybug 已接入，Credits 20 条；D-035/D-036/D-037 无新素材）

| 资产 | 作者 / 许可 | 用途（D-026 现状） | 状态 |
|---|---|---|---|
| `Pistol.glb` | Quaternius / Public domain（CC0） | **手枪** viewmodel（自动售货机 150 金；D-020 yaw +90°；D-025 选中后按左键点按射击） | ✅ 已接入 |
| `Assault_Rifle.glb` | Zsky / CC-BY 3.0 | **步枪** viewmodel（自动售货机 300 金 + 栏内 1 个基础核心；可长按连发；D-025 选中后按左键使用） | ✅ 已接入 |
| `Pitchfork.glb` | Poly by Google / CC-BY 3.0 | **草叉** viewmodel（自动售货机 20 金；10 伤害/2.2m/0.6s；D-025 初始 5 格空、不再自带，选中后按左键近战） | ✅ 已接入 |
| `WaterCan.glb` | Zoe XR / CC-BY 3.0 | **喷壶** viewmodel（自动售货机 20 金；D-025 选中后按左键给 2m 内作物浇水） | ✅ 已接入 |
| `Carrot.glb` | Poly by Google / CC-BY 3.0 | **胡萝卜** 4 阶段（600 tris；10s 成熟、早收 45）；D-025 起收获的胡萝卜作为物品入 5 格物品栏，可交付阿豆换 45 金 | ✅ 已接入（`PlotVisual/CarrotRoot`）；D-025 起 HUD 图标复用为 `carrot_seed` 图标 |
| `Pumpkin.glb`（Quaternius，`bvLvqnU1jX`） | Quaternius / Public domain（CC0） | **普通南瓜** 作物（644 tris、2 材质、无贴图/动画；成熟高归一到 0.9m）；D-025 起 `pumpkin_seed` HUD 图标复用本模型 | ✅ 2026-12-14 到货并接入（`PlotVisual/PumpkinRoot` 运行时加载） |
| `CarrotCharacter.glb` | Polygonal Mind / Public domain（CC0） | **萝卜怪 / 强化萝卜怪**（3272 tris、1 贴图；强化怪放大 1.25× + 橙红染色） | ✅ 已接入 |
| `Pumpkin.glb`（CreativeTrio，`XYPzyxSw3c`） | CreativeTrio / Public domain（CC0） | **霸主南瓜** BOSS（711 tris、1 贴图；自动归一 2.6m）；D-025 起 `boss_seed` HUD 图标复用 Boss/Pumpkin 副本 | ✅ 已接入 |
| `Astronaut.glb`（Quaternius，`zbtPq4dOJL`） | Quaternius / Public domain（CC0） | **NPC「阿豆」** 视觉（D-021；7938 tris、2 网格、18 动画；运行时加载归一 1.85m、默认 Idle 站姿、隐藏随包 Pistol、面向出生点；D-025 起 F 直接交付选中物品） | ✅ 2026-12-14 到货并接入（`GuideNPCVisual`） |
| `Spaceship.glb`（Quaternius，`Jqfed124pQ`） | Quaternius / Public domain（CC0） | **坠毁货船「瓜豆号」** 视觉（D-021；2814 tris、1 网格、0 动画；运行时加载归一 4.6m、半埋/倾斜；碰撞单独在 `CrashedShip/Collision`） | ✅ 2026-12-14 到货并接入（`CrashedShipVisual`） |
| **`FirstAidKit.glb`**（Quaternius，`wP00rePSRD`，D-025 新到货） | **Quaternius / Public domain（CC0）** | **医疗包**（D-025：自动售货机 30 金；HUD 物品栏 3D 图标 + `ItemPickup` 地面 3D 掉落模型；选中后按左键回复 50 HP、满血拒绝不消耗；探针 754 tris、3 材质 Red/Black/White、无贴图/无动画；原始 AABB 最长边约 0.0079m，由 AABB 归一） | ✅ 2026-12-15 到货并接入（`Assets/Models/Items/Medkit/FirstAidKit.glb`） |
| **`FertilizerBag.glb`**（Quaternius，`rJuZexcuhU`，D-025 新到货） | **Quaternius / Public domain（CC0）** | **肥料**（D-025：自动售货机 10 金；HUD 物品栏 3D 图标 + `ItemPickup` 地面 3D 掉落模型；**D-033 用途更新：选中后按左键对 2m 内作物施肥，每株最多 1 次、不再加 care/品质，最终收获售价或变异核心价值 +30，成功才消耗（第 2 次失败不消耗）**；探针 280 tris、2 材质 Bag/Bag_Inside、无贴图/无动画；原始 AABB 最长边约 0.002m，由 AABB 归一） | ✅ 2026-12-15 到货并接入（`Assets/Models/Items/Fertilizer/FertilizerBag.glb`） |
| **`Mushrooms.glb`**（D-026 新到货；源 `Mushrooms by Danni Bittman - f35tumnmt3N.glb`） | **Danni Bittman / CC-BY 3.0** | **蘑菇**：世界刷新（替代旧程序化 Stem/Cap 占位）、掉落物、HUD 图标、第一人称手持；探针 1200 tris、3 材质（mat8/mat21/mat18）、0 贴图/0 动画，原始 AABB≈0.64m（按 AABB 归一到约 0.42m）；未修改模型，仅缩放/朝向；旧占位几何仅保留为模型缺失回退 | ✅ 2026-12-15 到货并接入（`Assets/Models/Items/Mushroom/Mushrooms.glb`；原包留 `_inbox`） |
| **`Gem.glb`**（D-026 新到货；源 `Gem by Poly by Google - 09p9-Mnp4Sc.glb`） | **Poly by Google / CC-BY 3.0** | **基础核心**：CorePickup（替代旧青色发光球）、掉落物、HUD 图标、第一人称手持；探针 1126 tris、1 材质、0 贴图/0 动画，原始 AABB 极大（约 22 万单位，按 AABB 归一约 0.32m）；旧青球仅保留为模型缺失回退 | ✅ 2026-12-15 到货并接入（`Assets/Models/Items/BaseCore/Gem.glb`；原包留 `_inbox`） |
| **`GemGreen.glb`**（D-026 新到货；源 `Gem Green by Quaternius - kbgiCMzdxg.glb`） | **Quaternius / Public domain（CC0）** | **强化核心**：CorePickup（替代旧橙金发光球，视觉约基础核心 1.3×）、掉落物、HUD 图标、第一人称手持；探针 62 tris、1 材质（Atlas，含 1 张贴图）、0 动画，原始 AABB≈0.0056m（按 AABB 归一约 0.416m）；旧橙金球仅保留为模型缺失回退 | ✅ 2026-12-15 到货并接入（`Assets/Models/Items/EliteCore/GemGreen.glb`；原包留 `_inbox`） |
| **`Jewel.glb`**（D-026 新到货；源 `Jewel by Zsky - KfOELiDp7l.glb`） | **Zsky / CC-BY 3.0** | **霸主核心**（第 15 个 item_id `boss_core`）：霸主南瓜击败掉落、ItemPickup、HUD 图标、第一人称手持；探针 92 tris、1 材质（Red_Jewel02）、0 贴图/0 动画，原始 AABB≈5.75m（按 AABB 归一约 0.38m）；未修改模型，仅缩放/朝向 | ✅ 2026-12-15 到货并接入（`Assets/Models/Items/BossCore/Jewel.glb`；原包留 `_inbox`） |
| **`VendingMachine.glb`**（D-027 接入；D-028 位置/朝向更新；源 `Vending Machine by J-Toastie - ZhziWexNWk.glb`） | **J-Toastie / CC-BY 3.0** | **自动售货机**世界外观：`ShopTerminal` 运行时加载 VendingMachine.glb（替代旧黄色长方体）；探针 2383 tris、2 网格、5 surfaces、4 材质、1 贴图、0 动画，原始世界 AABB 约 2.17×3.21×1.09m；按 AABB 高度归一到 2.0m、底部 y=0、水平居中；**D-028 位置 `(-5.269635,0,10.200746)`、`MODEL_YAW_DEGREES=180`（背靠飞船、正面 -Z），AABB 1.353×0.677m**；`Visual` 无碰撞，原 Body/Shape（0.8×2.0×0.4）不变；模型缺失回退旧黄色长方体；未修改模型，仅缩放/朝向 | ✅ 2026-12-15 接入（`Assets/Models/Props/VendingMachine/VendingMachine.glb`；原包留 `_inbox`） |
| **`Antler.glb`**（D-030 接入；用户已下载；源 `Antler by Poly by Google - bZJwq9J1glX.glb`） | **Poly by Google / CC-BY 3.0（必须署名）** | **地刺** 一二阶段世界视觉：`BossVisual` 在 `spikes_emerged(points)` 时于每个地刺点表面生成 1 个 Antler 从地下冒出（纯视觉、无碰撞、不参与判定；D-030 只在 Boss 战使用）；探针：1 网格、1 surface、424 tris、1 材质（lambert2SG）、0 贴图、0 动画，原始 AABB 22.29×40.71×21.08m；按 AABB 高度归一到 **1.2m**、底部对齐地刺点表面、水平居中；模型缺失/加载失败时不生成 Antler（红圈预警照常、0 SCRIPT ERROR、干净 clone 可运行）；未修改模型，仅缩放/朝向 | ✅ 2026-12-15 复制并接入（`Assets/Models/Props/Antler/Antler.glb`，本地不入 git；原包留 `_inbox`） |
| **`Ladybug.glb`**（D-032 接入；用户新下载并明确要求；源 `Ladybug by Poly by Google - 0k_YwE0g_C9.glb`） | **Poly by Google / CC-BY 3.0（必须署名）** | **害虫** Pest 世界视觉：`PestVisual.gd`（D-032 新增）在 `Visual` 下运行时加载 Ladybug.glb，按可见 `MeshInstance3D` 合并 AABB 最长边归一到 **0.30m**、三轴居中到 `Visual` 原点；旧红球 `Visual/Body` 保留为模型缺失回退；不改 Pest 逻辑/碰撞/HP/绕圈/瞄准；探针：1 个 glTF 节点/场景、1 网格节点、1 网格、2 primitives/surfaces、760 tris、691 顶点（初查）、2 材质（lambert2SG、lambert3SG）、1 张内嵌 PNG 贴图（ladyBugTxt）、0 动画、0 骨骼，原始世界 AABB pos=(-0.699212,-0.074549,-0.585715) size=(1.398424,0.519094,1.25082)（约 1.398×0.519×1.251m）；未修改模型/贴图/材质，仅运行时缩放/居中；模型缺失/失败时只显示旧红球 fallback（0 SCRIPT ERROR）；D-028 的永久取消对其它新美术仍有效，本资产是**单项例外** | ✅ 2026-12-15 复制并接入（`Assets/Models/Props/Pest/Ladybug.glb`，本地不入 git；原包留 `_inbox`）；Credits 19 → 20 |
| Kenney Particle Pack 1.1 `spark_04.png` | Kenney / CC0 1.0 | 击杀 VFX（KillBurst） | ✅ 已接入 |
| Kenney Voiceover Pack: Fighter `kill_it.ogg` | Kenney / CC0 1.0 | 击杀确认音占位 | ✅ 已接入（M5 换正式音效） |

> 原始证据：`Assets/_inbox/SOURCE.txt`（2026-12-13 更新 + 2026-12-14 新增 Quaternius Pumpkin / Astronaut / Spaceship + 2026-12-15 新增 First Aid Kit / Bag Open + 2026-12-15 12:53 新增 Mushrooms / Gem / Jewel / Gem Green 四行；`Vending Machine by J-Toastie` 行早期已在 SOURCE 中，D-027 首次接入 + D-030 首接 `Antler by Poly by Google [CC-BY]` 第 11 行 CC-BY 段（同文件后面的 Public domain 段是 Quaternius 等素材的，不适用于 Antler）+ D-032 首接 `Ladybug by Poly by Google [CC-BY]` 第 12 行 CC-BY 段）；`Assets/_inbox/SOURCE.txt` 与 `_inbox` 原始包不提交、不入 git；
> 所有已接入素材逐件登记于 [CREDITS.md](../Assets/Licenses/CREDITS.md)，二进制文件留在本地 `Assets/` / 网盘（D-003 不入 git）。
> D-023 的 2D 阿豆气泡（`SpeechBubble`）为纯 UI，沿用现有深色面板 + 橙金描边与中文字体，无新外部素材；自动售货机面板沿用既有 UI 主题与样式；自动售货机世界外观已于 D-027 接入 VendingMachine.glb。
> D-025 的 `Vending Machine by J-Toastie`（CC-BY 3.0）当时仅下载留档；**D-027 已接入 ShopTerminal 并登记 CREDITS**（见 §0/§3）。
> **D-028：环境套件、HDRI/天空/光照贴图与新美术素材导入永久取消（不是暂缓）**；只用现有灰盒物块和已接入 Prop，`LevelArtRoot.tscn` 保留为未使用历史文件。下方下载/管线章节仅作历史存档。**D-032：用户新下载并明确要求的 Ladybug（害虫世界视觉）是 D-028 的单项例外；环境套件/HDRI/其它新美术导入仍永久取消，不借本轮恢复。**
> **D-029：无新美术/字体/音频素材**；`default_bus_layout.tres` 是音频总线配置（不是素材），Master/Music/SFX 三线已搭好、Music 留空，占位 SFX 继续用；D-034 定稿：4 个占位 SFX 为最终音频，Music 留空；如用户以后另行提供正式素材再按许可登记。D-029 的游戏内制作名单显示 CREDITS.md 全部 18 条，不新增署名。
> **D-030：仅接入用户已下载的 `Antler by Poly by Google - bZJwq9J1glX.glb`**（`Assets/_inbox` → `Assets/Models/Props/Antler/Antler.glb`，本地不入 git；CC-BY 3.0，必须署名；SOURCE.txt 第 11 行 CC-BY 段，后面的 Public domain 段是 Quaternius 等素材的、不适用于 Antler）；仅作 Boss 地刺视觉（Antler 从地面冒出），不新增其它素材/音效/粒子；游戏内制作名单 CREDITS.md「必须展示的署名」由 18 条增至 **19 条**。**D-028 的新美术素材不再下载/导入决定不变**（本次是用户已下载资产的接入，不是新下载）。
> **D-032：接入用户新下载并明确要求的 `Ladybug by Poly by Google - 0k_YwE0g_C9.glb`**（`Assets/_inbox` → `Assets/Models/Props/Pest/Ladybug.glb`，本地不入 git；CC-BY 3.0，必须署名；SOURCE.txt 第 12 行 CC-BY 段）；仅作害虫 Pest 世界视觉（`PestVisual.gd` 运行时加载并归一 0.30m/三轴居中；旧红球 fallback），不改 Pest 逻辑/碰撞/HP/绕圈/瞄准；不新增其它素材/音效/动画/粒子；游戏内制作名单 CREDITS.md「必须展示的署名」由 19 条增至 **20 条**（第 19 条仍 Antler）。**D-028 对其它新美术的永久取消不变；本次是用户新下载并明确要求的单项例外。**
> **D-036：v1.0.1-demo 发布不改素材/许可**；根 `LICENSE`（All rights reserved，D-035）随发布包提供，第三方素材仍按 CREDITS 20 条（第 19 Antler、第 20 Ladybug），Music 留空；无新下载/新素材/署名变化。
> **D-037：ViewModel 使用动画无新素材/许可变化**；仅复用既有四件物品模型（草叉/喷壶/肥料袋/医疗包）做局部变换，不改模型/贴图/材质；Credits 仍 20 条，Music 留空。

## 1. 风格路线（已冻结，D-013）

**路线 B「Low-poly 低模平色」** 为唯一美术方向，色板 / 材质 / 比例见 [ART_BIBLE.md](ART_BIBLE.md)；
M3 起不中途换路线。新素材要求：低多边形 + 扁平色/单贴图、`.glb` 优先、贴图 ≤1024²（硬上限）、每模型材质 ≤2、CC0 或明确 CC-BY。

## 2. 已完成的 M2 四件套（历史）

① 玩家枪 viewmodel（Pistol）② 胡萝卜 4 阶段（Carrot）③ 萝卜怪（CarrotCharacter）④ 击杀 VFX（Kenney spark_04）+ 1 音效（Kenney kill_it.ogg）。
四件套管线验证见 [ART_PIPELINE.md](ART_PIPELINE.md)；D-019 后胡萝卜成为正式作物（10s 成熟 / 早收 45），豆怪正名萝卜怪，新增强化萝卜怪外观（复用 CarrotCharacter）。

## 3. M3 / D-019 / D-025 / D-026 / D-027 / D-028 / D-030 到货结论

- **武器链**：草叉（Pitchfork）→ 手枪（Pistol）→ 步枪（Assault_Rifle）+ 喷壶（WaterCan）已齐；D-025 起草叉/喷壶也由自动售货机各 20 金出售、初始 5 格全空。
- **作物**：胡萝卜（Carrot）+ 普通南瓜（Quaternius Pumpkin）已齐；普通模型与霸主南瓜（CreativeTrio，2.6m）区分明显。
- **怪物**：萝卜怪 / 强化萝卜怪复用 CarrotCharacter；强化怪由视觉层只读 kind 区分（1.25× + 橙红染色）。
- **BOSS**：霸主南瓜（CreativeTrio Pumpkin）。
- **D-021 阿豆/飞船**：Astronaut（阿豆）与 Spaceship（瓜豆号）已到货并接入；交付由阿豆接管。**D-023**：阿豆改 2D 气泡阶段对话（视觉为 UI，无新素材）；自动售货机沿用既有 UI 主题。
- **D-025 新到货**：`FirstAidKit.glb`（医疗包，Quaternius，CC0）与 `FertilizerBag.glb`（肥料，Quaternius，CC0）已到货并接入 HUD 物品栏图标与 `ItemPickup` 地面 3D 模型（`Assets/Models/Items/{Medkit,Fertilizer}/`）。`Vending Machine by J-Toastie`（CC-BY 3.0）当时已下载但未使用；**D-027 已接入并登记**（见下）。
- **D-026 新到货**：`Mushrooms.glb`（蘑菇，Danni Bittman，CC-BY 3.0）、`Gem.glb`（基础核心，Poly by Google，CC-BY 3.0）、`GemGreen.glb`（强化核心，Quaternius，CC0）、`Jewel.glb`（霸主核心，Zsky，CC-BY 3.0）已到货并接入世界刷新 / CorePickup / ItemPickup / HUD 3D 图标 / 第一人称手持；旧蘑菇 Stem/Cap 与核心青/橙金发光球不再作为正常外观，只留作模型缺失回退；四件均未修改模型，仅按 AABB 缩放/朝向。`Vending Machine` 当时未接入；**D-027 已接入并登记**。
- **D-027 自动售货机（历史标注）**：`VendingMachine.glb`（J-Toastie，CC-BY 3.0）已接入 `ShopTerminal` 世界外观；当时按 AABB 高度归一到 2.0m、正面朝玩家出生点；旧黄色长方体仅作模型缺失回退；自动售货机面板/9 项商品/解锁/价格/交互距离/碰撞不变；其旧位置/朝向由 D-028 更新。
- **D-028 最终布局与售货机**：`VendingMachine.glb` 仍在 `ShopTerminal`（位置 `(-5.269635,0,10.200746)`），`MODEL_YAW_DEGREES=180`（背靠飞船、正面 -Z），碰撞与商店逻辑不变；Level01 删除 CoverA–F、只留 CoverG，BossPlot 移到 `(4.8138185,0,0)` 并补回 `plot_id="boss"`；**无新素材**，环境套件/HDRI/新美术导入永久取消。
- **已永久取消（D-028；D-032 单项例外）**：环境套件（P0）、HDRI/天空/光照贴图、UI 套件、普通南瓜替换、NPC/飞船替换等**新美术素材**不再下载/导入（D-028，不是暂缓）；原 P1 害虫模型已由 D-032 按用户新下载的 Ladybug 接入（单项例外），不再属于取消/待办清单。其余仍只用现有灰盒物块与已接入 Prop。正式音效/音乐等非美术项仍可按用户后续任务另行决定。D-028 的历史原文与旧条目不改。
- **D-029 状态**：无新素材到货/登记；游戏外壳（MainMenu/PauseMenu/设置/操作说明/制作名单）只用现有 UI 资源与默认字体；音频只搭总线/设置，正式音效与音乐尚未接入。
- **D-030 接入 Antler（用户已下载，非新下载）**：`Antler by Poly by Google - bZJwq9J1glX.glb` 从 `Assets/_inbox/` 复制到 `Assets/Models/Props/Antler/Antler.glb`（本地，不入 git）；**Poly by Google / CC-BY 3.0（必须署名）**；用途仅 **Boss 地刺视觉**（`BossVisual` 运行时加载；每刺 3 个、AABB 高度归一到 1.2m、底对齐地刺点表面、冒出 0.12s/停留 0.35s/缩回 0.18s、总寿命 0.65s<1s；模型缺失/失败只不生成 Antler、红圈预警照常、0 SCRIPT ERROR；纯视觉无碰撞）；probe：1 网格节点、1 surface、424 tris、1 材质 lambert2SG、0 贴图、0 动画、原始 AABB pos=(-1.61858,-1.356474,-1.965068) size=(22.29147,40.70784,21.08491)；未修改模型，仅缩放/朝向；已登记 CREDITS 登记表 + 必须展示署名 + README + 游戏内 CreditsPanel（18 → 19 条）；**D-028「不再下载/导入新美术素材」不变**（本次是用户已下载资产接入）。
- **D-032 接入 Ladybug（用户新下载并明确要求，D-028 单项例外）**：`Ladybug by Poly by Google - 0k_YwE0g_C9.glb` 从 `Assets/_inbox/` 复制到 `Assets/Models/Props/Pest/Ladybug.glb`（本地，不入 git；原包保留）；**Poly by Google / CC-BY 3.0（必须署名）**；用途仅 **害虫 Pest 世界视觉**（新增 `Scripts/view/PestVisual.gd`：在 `Visual` 下安全加载模型，按可见网格合并 AABB 最长边归一到 0.30m、三轴居中；旧红球 `Visual/Body` 仅作缺失回退；`Pest.gd` 逻辑/HP 5/绕圈/瞄准/碰撞全部不变；不新增动画/音效/粒子/碰撞）；probe：1 个 glTF 节点/场景、1 网格节点、2 primitives/surfaces、760 tris、691 顶点（初查）、2 材质 lambert2SG/lambert3SG、1 张内嵌 PNG 贴图 ladyBugTxt、0 动画、0 骨骼；原始世界 AABB pos=(-0.699212,-0.074549,-0.585715) size=(1.398424,0.519094,1.25082)（约 1.398×0.519×1.251m）；未修改模型/贴图/材质，仅运行时缩放/居中；已登记 CREDITS 登记表 + 必须展示署名 + README + 游戏内 CreditsPanel（19 → 20 条，第 20 条 Ladybug）。**D-028 的永久取消对其它新美术仍有效，本轮不重开环境套件/HDRI/其它新美术导入。**

## 4. 下载与交付规格（减少返工）

1. **格式**：`.glb` 优先（`.gltf + .bin + 贴图` 可）；`.fbx` 可接受；避免 `.blend`（本机无 Blender 流程）。
2. **贴图**：png/jpg ≤ 1024（UI 除外），与模型同包。
3. **体积**：单包尽量 < 100 MB；同风格包成套下载（不要两套明显不同风格混搭）。
4. **放法**：
   ```text
   Assets/_inbox/
     <pack名>/                 ← 原始压缩包解压内容（保留 zip 也行）
       SOURCE.txt              ← 来源URL / 作者 / 许可 / 下载日期
   ```
   `Assets/_inbox/.gdignore`（已随工程维护）会让 Godot 跳过整个原始包目录；**不要删除它**。
   采用/试用的单个资产由 AI 在验收后复制到 `Assets/Models|Textures|Audio/...` 对应类别目录（新模型用运行时 `load` + 占位回退，不写死进 `.tscn`）。
5. **不要**改工程内场景/代码；素材由 AI 导入。下载完告诉 AI 包名清单即可。

## 5. 到货后 AI 做什么

- 用 `tools/probe_glb.gd` 对每件资产做 headless 只读验收（可加载性 / 三角面 / 材质 / 贴图 / 动画 / AABB 尺寸；新模型同时确认三角面/材质/贴图预算）；
- 复制到 `Assets/<类别>/` → `dev.ps1 import` → 运行时加载/归一到目标尺寸 → 接入 Visual 包装层或 HUD/ItemPickup（三层契约，见 [ARCH_LAYERS.md](ARCH_LAYERS.md)）；
- 在 [CREDITS.md](../Assets/Licenses/CREDITS.md) 逐件登记并更新署名段；
- 截图验收（`dev.ps1 shot` / `Tests/_tmp` 探针）→ check + 全量 15 测试回归 → commit。

## 6. 待下载清单（D-034 后：除已批准例外外，新美术素材永久取消；正式音频/音乐不纳入 v1.0.0-demo；当前无未登记候选）

| 优先级 | 类别 | 需求 | 候选（需逐条核实许可） | 状态 |
|---|---|---|---|---|
| P0 | 环境套件 | 地面/围栏/高台/掩体/自动售货机/飞船停靠区/装饰 一套（低模平色） | — | ⛔ **永久取消（D-028）**：不再下载/导入环境套件 |
| P1 | 害虫模型 | 小虫/甲虫低模（Pest 世界视觉） | Ladybug by Poly by Google（CC-BY 3.0，用户新下载） | ✅ **D-032 已接入**：`Assets/Models/Props/Pest/Ladybug.glb` + `PestVisual.gd`（AABB 0.30m、三轴居中；旧红球 fallback；Credits 第 20 条）；原 D-028「害虫模型永久取消」仅作历史说明；本轮为**单项例外**，不重开其它新美术导入 |
| P2（M5） | UI 套件 + 字体 | Kenney UI Pack（CC0）+ Google Fonts（OFL） | — | ⛔ **永久取消（D-028）**：不导入新美术素材；沿用现有 UI |
| P2（M5，D-029 后） | 正式音效 + 音乐 | 射击/受击/回收/UI/农务 等 ~25 音效 + 循环音乐（CC0） | Kenney Audio（CC0）、Freesound 筛 CC0 | **D-034 定稿：本版使用 4 个占位 SFX、Music 留空；正式素材不纳入；如用户以后授权再按许可/CREDITS/测试登记** |
| — | HDRI / 天空 / 光照贴图 | M4 光照用 | — | ⛔ **永久取消（D-028）**：不接 HDRI，保持现有光照 |
| — | 普通南瓜替换（可选） | 同风格 CC0/CC-BY 普通南瓜 | — | ⛔ **永久取消（D-028）**：不导入新美术素材；沿用 Quaternius |
| — | NPC/飞船替换（可选） | 同风格 CC0/CC-BY 低模 | — | ⛔ **永久取消（D-028）**：不导入新美术素材；沿用现有 Astronaut/Spaceship |
**注意**：**D-028 起不再下载/导入任何新美术素材**（环境套件、HDRI、UI 套装、模型替换等全部永久取消）；只用现有灰盒物块与已接入 Prop。**D-030 仅接入用户已下载的 Antler（地刺视觉，CC-BY 3.0），D-032 仅接入用户新下载并明确要求的 Ladybug（害虫世界视觉，CC-BY 3.0），均为单项接入，不构成新的下载/导入计划；D-028 对其它新美术素材的永久取消仍有效，当前无未登记候选**。历史流程/规格仅作存档，不再执行。

> 已完成的旧候选：`Vending Machine by J-Toastie`（CC-BY 3.0）已于 D-027 接入 `ShopTerminal` 并登记 CREDITS，D-028 更新位置/朝向；不再属于待下载/待评估清单。
