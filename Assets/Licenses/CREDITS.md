# 第三方素材许可清单（CREDITS）

> 项目：Sow Melons, Reap Beans! — 作品集垂直切片
> 更新：2026-12-15（D-032 后） · 状态：**M3 + D-019 + D-021 + D-023 + D-025 + D-026 + D-027 + D-028 布局定稿 + D-029 游戏外壳/音频总线 + D-030 Boss 招式重做（Antler 地刺美术）+ D-032 成长硬暂停与 Ladybug 害虫视觉已接入**（胡萝卜 / 萝卜怪 / 强化萝卜怪 / 普通南瓜 / 霸主南瓜 / 武器 / 医疗包与肥料 / 蘑菇 / 基础核心 / 强化核心 / 霸主核心 / VFX / 音效 / NPC 阿豆 / 坠毁飞船「瓜豆号」/ 自动售货机 / Antler 地刺 / Ladybug 害虫）；美术风格已冻结
> 规则来源：旧仓 `docs/VSLICE_BOOTSTRAP.md` §1.3 / §5（只读）
> 2026-12-17（新复刻工程）：新增 **Kenney Nature Kit 2.1**（CC0，329 个 GLB 环境模型）作为环境套件；当时游戏内必须展示署名由 20 条增至 **21 条**。下文 D-032 及更早的计数说明为历史记录。
> 2026-12-17（音频补充）：新增 **Kenney Impact Sounds 1.0** 与 **Kenney Sci-Fi Sounds 1.0** 的 11 个 CC0 音效；游戏内必须展示署名增至 **22 条**。

## 登记规则（硬性）

1. 只允许 **CC0 / Public domain**，或**明确允许商用 / 可署名的 CC-BY**；禁止 NC / ND / 来源不明 / 需注册才能商用的素材。
2. 每个文件一行，逐件登记：`文件名 | 作者 | 来源URL | 许可 | 用途 | 下载日期 | 存放路径`；未登记素材不得进入构建。
3. 下载的原始包放 `Assets/_inbox/<pack名>/` 留档（不入 git；该目录由 `Assets/_inbox/.gdignore` 阻止引擎导入原始包）；
   同目录 `SOURCE.txt` 记录下载日期与来源页。
4. 素材进入构建前必须在本表补登，并在游戏内 Credits 页面与 README 的"许可与致谢"同步展示。
5. 修改 / 裁剪 / 换材质等衍生使用需在"用途"列注明；CC-BY 必须保留可识别的署名。
6. 许可文本 / 截图存 `Assets/Licenses/`，与来源 URL 一一对应。

## 素材登记表

| 文件名 | 作者 | 来源URL | 许可 | 用途 | 下载日期 | 存放路径 |
|---|---|---|---|---|---|---|
| Pistol.glb | Quaternius | https://poly.pizza/m/J3i9KDQ3kt | **Public domain / CC0**（官网 Public domain 区段；保留署名作为礼节） | **手枪**（D-015：商店 150 金购买；第一人称 viewmodel；未修改，仅缩放/重定向）〔原文保留；D-025 现状：自动售货机 150 金、选中后左键使用，物品栏 1 格实体物品〕 | 2026-12-13 | `Assets/Models/Weapons/Pistol/`（本地，不入 git） |
| Carrot.glb | Poly by Google | https://poly.pizza/m/3oFkNid6ofx | **CC-BY 3.0**（须署名） | **胡萝卜** 作物 4 阶段模型（D-019：10s 成熟、早收 45 金；按阶段缩放/换色）；D-025 起收获的胡萝卜作为物品入 5 格物品栏、可交付阿豆换 45 金 | 2026-12-13 | `Assets/Models/Crops/Carrot/`（本地，不入 git） |
| CarrotCharacter.glb | Polygonal Mind | https://poly.pizza/m/iLXK3xuc0y | **Public domain / CC0**（官网 Public domain 区段；保留署名作为礼节） | **萝卜怪 / 强化萝卜怪**（D-019：萝卜怪 HP 30；强化萝卜怪 HP 200、放大 1.25× + 橙红染色；无骨骼动画 → 程序化动作） | 2026-12-13 | `Assets/Models/Monsters/CarrotCharacter/`（本地，不入 git） |
| **Pumpkin.glb**（CreativeTrio） | **CreativeTrio** | https://poly.pizza/m/XYPzyxSw3c | **Public domain / CC0**（官网 Public domain 区段；保留署名作为礼节） | **霸主南瓜** BOSS 模型（D-019 正名；`BossVisual` 自动缩放至 2.6m；未修改模型）；D-025 起其模型另复用于霸主种子 HUD 图标（Boss/Pumpkin） | 2026-12-13 | `Assets/Models/Boss/Pumpkin/`（本地，不入 git） |
| **Pumpkin.glb**（Quaternius，D-019 新到货） | **Quaternius** | https://poly.pizza/m/bvLvqnU1jX | **Public domain / CC0**（官网 Public domain 区段；保留署名作为礼节） | **普通南瓜** 作物模型（D-019：`PlotVisual` 运行时加载并归一到成熟高 0.9m；644 tris、2 材质、无贴图/动画；未修改模型，仅缩放）；D-025 起南瓜种子 HUD 图标复用本模型（Crops/Pumpkin） | 2026-12-14 | `Assets/Models/Crops/Pumpkin/`（本地，不入 git）；原始包 `Assets/_inbox/Pumpkin by Quaternius - bvLvqnU1jX.glb` |
| **WaterCan.glb** | **Zoe XR** | https://poly.pizza/m/7EfDXOcziyF | **CC-BY 3.0**（须署名） | **喷壶** viewmodel（第一人称，`TOOL_MODELS["watering_can"]`；未修改，仅缩放/重定向）；D-025 现状：初始不自带，自动售货机 20 金购买，选中后左键浇水 | 2026-12-13 | `Assets/Models/Weapons/WateringCan/`（本地，不入 git） |
| spark_04.png（Kenney Particle Pack 1.1） | Kenney Vleugels（Kenney.nl） | https://kenney.nl/assets/particle-pack | **CC0 1.0**（可商用，署名可选） | **M2 四件套 #4** 击杀 VFX 粒子贴图（512×512，KillBurst） | 2026-12-13 | `Assets/Textures/VFX/spark_04.png`；原始包 `Assets/_inbox/kenney_particle-pack/` |
| kill_it.ogg（Kenney Voiceover Pack: Fighter） | Kenney Vleugels（Kenney.nl） | https://kenney.nl/assets/voiceover-pack-fighter | **CC0 1.0**（可商用，署名可选） | **M2 附加音效** 击杀确认音占位（走 Sfx.play_by_name；M5 换正式音效） | 2026-12-13 | `Assets/Audio/SFX/kill_it.ogg`；原始包 `Assets/_inbox/kenney_voiceover-pack-fighter/` |
| **Astronaut.glb**（D-021 新到货） | **Quaternius** | https://poly.pizza/m/zbtPq4dOJL | **Public domain / CC0**（官网 Public domain 区段；保留署名作为礼节） | **NPC「阿豆」** 视觉（`GuideNPCVisual` 运行时加载并归一到约 1.85m；默认 Idle 站姿；隐藏随包 Pistol 网格；7938 tris、2 网格、18 动画；未修改模型） | 2026-12-14 | `Assets/Models/Characters/Astronaut/`（本地，不入 git）；原始包 `Assets/_inbox/Astronaut by Quaternius - zbtPq4dOJL.glb` |
| **Spaceship.glb**（D-021 新到货） | **Quaternius** | https://poly.pizza/m/Jqfed124pQ | **Public domain / CC0**（官网 Public domain 区段；保留署名作为礼节） | **坠毁货船「瓜豆号」** 视觉（`CrashedShipVisual` 运行时加载并归一到约 4.6m；半埋/倾斜做坠毁感；2814 tris、1 网格；未修改模型；碰撞在 CrashedShip 根下单独提供） | 2026-12-14 | `Assets/Models/Props/Spaceship/`（本地，不入 git）；原始包 `Assets/_inbox/Spaceship by Quaternius - Jqfed124pQ.glb` |
| Assault_Rifle.glb | Zsky | https://poly.pizza/m/XGeBGFQxYg | **CC-BY 3.0**（须署名） | **步枪**（D-015 正式武器，300 金 + 消耗 1 个普通核心；viewmodel；未修改，仅缩放/重定向）〔原文保留；D-025 现状：自动售货机 300 金 + 栏内 1 个基础核心（购买消耗价值最低者），选中后左键长按连发〕 | 2026-12-13 | `Assets/Models/Weapons/AssaultRifle/`（本地，不入 git） |
| Pitchfork.glb | Poly by Google | https://poly.pizza/m/edEe1ygZiHf | **CC-BY 3.0**（须署名） | **草叉**（D-015 初始近战武器；D-017 参数 10 伤害/2.2m/0.6s；viewmodel；未修改）〔原文保留；D-025 现状：初始 5 格空、无草叉，自动售货机 20 金购买，选中后左键近战〕 | 2026-12-13 | `Assets/Models/Weapons/Pitchfork/`（本地，不入 git） |
| **FirstAidKit.glb**（D-025 新到货） | **Quaternius** | https://poly.pizza/m/wP00rePSRD | **Public domain / CC0**（官网 Public domain 区段；保留署名作为礼节） | **医疗包**（D-025：自动售货机 30 金；HUD 物品栏 3D 图标 + `ItemPickup` 地面 3D 掉落模型；选中后左键回复 50 HP、满血拒绝不消耗；探针 754 tris、3 材质 Red/Black/White、无贴图/无动画；原始 AABB 最长边约 0.0079m，由取景逻辑按 AABB 自动归一） | 2026-12-15 | `Assets/Models/Items/Medkit/`（本地，不入 git）；原始包 `Assets/_inbox/First Aid Kit by Quaternius - wP00rePSRD.glb` |
| **FertilizerBag.glb**（D-025 新到货） | **Quaternius** | https://poly.pizza/m/rJuZexcuhU | **Public domain / CC0**（官网 Public domain 区段；保留署名作为礼节） | **肥料**（D-025：自动售货机 10 金；HUD 物品栏 3D 图标 + `ItemPickup` 地面 3D 掉落模型；**D-033 用途更新：选中后左键对 2m 内作物施肥，每株最多 1 次、不再加 care/品质，最终收获售价或变异核心价值 +30，成功才消耗（第 2 次失败不消耗）**；探针 280 tris、2 材质 Bag/Bag_Inside、无贴图/无动画；原始 AABB 最长边约 0.002m，由取景逻辑按 AABB 自动归一） | 2026-12-15 | `Assets/Models/Items/Fertilizer/`（本地，不入 git）；原始包 `Assets/_inbox/Bag Open by Quaternius - rJuZexcuhU.glb` |
| **Mushrooms.glb**（D-026 新到货；源：`Mushrooms by Danni Bittman - f35tumnmt3N.glb`） | **Danni Bittman** | https://poly.pizza/m/f35tumnmt3N | **CC-BY 3.0**（必须署名） | **蘑菇**：世界刷新 / 掉落物 / HUD 图标 / 第一人称手持（D-026；未修改模型，仅缩放/朝向） | 2026-12-15 | `Assets/Models/Items/Mushroom/`（本地，不入 git）；原始包 `Assets/_inbox/Mushrooms by Danni Bittman - f35tumnmt3N.glb` |
| **Gem.glb**（D-026 新到货；源：`Gem by Poly by Google - 09p9-Mnp4Sc.glb`） | **Poly by Google** | https://poly.pizza/m/09p9-Mnp4Sc | **CC-BY 3.0**（必须署名） | **基础核心**：CorePickup / 掉落物 / HUD 图标 / 第一人称手持（D-026；未修改模型，仅缩放/朝向） | 2026-12-15 | `Assets/Models/Items/BaseCore/`（本地，不入 git）；原始包 `Assets/_inbox/Gem by Poly by Google - 09p9-Mnp4Sc.glb` |
| **GemGreen.glb**（D-026 新到货；源：`Gem Green by Quaternius - kbgiCMzdxg.glb`） | **Quaternius** | https://poly.pizza/m/kbgiCMzdxg | **Public domain / CC0**（SOURCE 无 [CC-BY] 标记；保留礼节署名） | **强化核心**：CorePickup / 掉落物 / HUD 图标 / 第一人称手持（D-026；未修改模型，仅缩放/朝向） | 2026-12-15 | `Assets/Models/Items/EliteCore/`（本地，不入 git）；原始包 `Assets/_inbox/Gem Green by Quaternius - kbgiCMzdxg.glb` |
| **Jewel.glb**（D-026 新到货；源：`Jewel by Zsky - KfOELiDp7l.glb`） | **Zsky** | https://poly.pizza/m/KfOELiDp7l | **CC-BY 3.0**（必须署名） | **霸主核心**：Boss 掉落 / ItemPickup / HUD 图标 / 第一人称手持（D-026；未修改模型，仅缩放/朝向） | 2026-12-15 | `Assets/Models/Items/BossCore/`（本地，不入 git）；原始包 `Assets/_inbox/Jewel by Zsky - KfOELiDp7l.glb` |
| **VendingMachine.glb**（D-027 接入；源：`Vending Machine by J-Toastie - ZhziWexNWk.glb`） | **J-Toastie** | https://poly.pizza/m/ZhziWexNWk | **CC-BY 3.0**（必须署名） | **自动售货机**世界外观：`ShopTerminal` 运行时加载，按网格 AABB 高度归一到 2.0m、底部贴地；D-028 起正面朝世界 -Z（背靠飞船；D-027 旧朝向仅历史）；模型缺失回退旧黄色长方体；未修改模型，仅缩放/朝向（探针：2383 tris、2 网格、5 surfaces、4 材质、1 贴图、0 动画；原始世界 AABB 约 2.17×3.21×1.09m） | 2026-12-15 | `Assets/Models/Props/VendingMachine/`（本地，不入 git）；原始包 `Assets/_inbox/Vending Machine by J-Toastie - ZhziWexNWk.glb` |
| **Antler.glb**（D-030 接入；源：`Antler by Poly by Google - bZJwq9J1glX.glb`） | **Poly by Google** | https://poly.pizza/m/bZJwq9J1glX | **CC-BY 3.0**（必须署名；SOURCE.txt 第 11 行 CC-BY 段，后面 Public domain 段不适用于本素材） | **地刺** 一二阶段世界视觉：`BossVisual` 在 `spikes_emerged(points)` 时于每个地刺点表面生成 1 个 Antler 从地下冒出（纯视觉、无碰撞、不参与判定；AABB 高度归一到约 1.2m；未修改模型，仅缩放/朝向） | 2026-12-15 | `Assets/Models/Props/Antler/`（本地，不入 git）；原始包 `Assets/_inbox/Antler by Poly by Google - bZJwq9J1glX.glb` |
| **Ladybug.glb**（D-032 接入；源：`Ladybug by Poly by Google - 0k_YwE0g_C9.glb`） | **Poly by Google** | https://poly.pizza/m/0k_YwE0g_C9 | **CC-BY 3.0**（必须署名；SOURCE.txt 第 12 行 CC-BY 段） | **害虫** Pest 世界视觉：`PestVisual` 运行时加载；按可见 `MeshInstance3D` 合并 AABB 最长边归一到 0.30m、三轴居中到 Visual 原点；旧红球 `Visual/Body` 仅作 fallback；不改 Pest 逻辑/碰撞/HP/绕圈/瞄准；探针：1 个 glTF 节点/场景、1 网格节点、1 网格、2 primitives/surfaces、760 tris、691 顶点（初查）、2 材质（lambert2SG、lambert3SG）、1 张内嵌 PNG 贴图（ladyBugTxt）、0 动画、0 骨骼；原始世界 AABB pos=(-0.699212,-0.074549,-0.585715) size=(1.398424,0.519094,1.25082)（约 1.398×0.519×1.251m）；未修改模型/贴图/材质，仅运行时缩放/居中 | 2026-12-15 | `Assets/Models/Props/Pest/`（本地，不入 git）；原始包 `Assets/_inbox/Ladybug by Poly by Google - 0k_YwE0g_C9.glb` |
| **Kenney Nature Kit 2.1**（329 个 GLB 子集；原包 `Assets/_inbox/kenney_nature-kit/`） | **Kenney (www.kenney.nl)** | https://kenney.nl/assets/nature-kit | **CC0 1.0**（可商用；礼节署名） | **环境套件**：Level01 环境视觉与装饰（草地、树木、岩石、崖壁、花草、栅栏、木桩、路径、平台、营地道具等），替代白模；规则/碰撞/关卡坐标/交互逻辑不得因换皮改变；GLB 仅从原包原样复制，未修改模型 | 2026-12-17 | `Assets/Models/Environment/NatureKit/`（本地，不入 git）；原始包 `Assets/_inbox/kenney_nature-kit/`；许可 `Assets/Licenses/KenneyNatureKit-License.txt` |
| **Kenney Impact Sounds 1.0**（使用 `footstep_grass_000.ogg`、`footstep_wood_003.ogg`、`impactPlank_medium_003.ogg`、`impactGlass_light_000.ogg`、`impactMetal_light_000.ogg`；原包 `Assets/_inbox/kenney_impact-sounds/`） | **Kenney (www.kenney.nl)** | https://kenney.nl/assets/impact-sounds | **CC0 1.0**（可商用；礼节署名） | 步行、种植作物、草叉攻击、阿豆对话、开启自动售货机的音效；5 个 OGG 原样复制到 `Assets/Audio/SFX/`，未修改 | 2026-12-17 | `Assets/Audio/SFX/`；原始包 `Assets/_inbox/kenney_impact-sounds/`；许可 `Assets/Licenses/KenneyImpactSounds-License.txt` |
| **Kenney Sci-Fi Sounds 1.0**（使用 `slime_000.ogg`、`explosionCrunch_004.ogg`、`forceField_000.ogg`、`laserLarge_000.ogg`、`laserRetro_004.ogg`、`explosionCrunch_002.ogg`；原包 `Assets/_inbox/kenney_sci-fi-sounds/`） | **Kenney (www.kenney.nl)** | https://kenney.nl/assets/sci-fi-sounds | **CC0 1.0**（可商用；礼节署名） | 浇水/施肥、Boss 出现/地刺/冲撞/孢子/震地的音效；6 个 OGG 原样复制到 `Assets/Audio/SFX/`，未修改 | 2026-12-17 | `Assets/Audio/SFX/`；原始包 `Assets/_inbox/kenney_sci-fi-sounds/`；许可 `Assets/Licenses/KenneySciFiSounds-License.txt` |

## 必须展示的署名

游戏内 Credits 页面、README 与发布说明必须包含（CC-BY 为强制；CC0/Public domain 条目为礼节性署名，也一并展示）：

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
>
> Nature Kit by Kenney (www.kenney.nl) — CC0 1.0 — https://kenney.nl/assets/nature-kit（环境套件）
>
> Impact Sounds (1.0) & Sci-Fi Sounds (1.0) by Kenney Vleugels (Kenney.nl) — CC0 1.0 — https://kenney.nl/assets/impact-sounds · https://kenney.nl/assets/sci-fi-sounds（音效）

## 许可信息完整性说明

- 2026-12-13 用户更新 `Assets/_inbox/SOURCE.txt`：明确 **Pistol（Quaternius）、Carrot Character（Polygonal Mind）、Pumpkin（CreativeTrio）** 属于素材站的 **Public domain（CC0）** 区段 → 许可已明确；本表仍保留作者/来源署名作为礼节（多署名不违规）。
- 2026-12-14 用户更新 `Assets/_inbox/SOURCE.txt`：新增 **Pumpkin（Quaternius）** 属于 **Public domain（CC0）** 区段 → 作为普通南瓜作物模型；**Water Can（Zoe XR）** 为明确 **CC-BY 3.0**，必须署名。
- 2026-12-14 用户更新 `Assets/_inbox/SOURCE.txt`：新增 **Astronaut（Quaternius）** 与 **Spaceship（Quaternius）** 属于 **Public domain（CC0）** 区段 → 分别作为 NPC「阿豆」与坠毁货船「瓜豆号」视觉；本表已登记并加入礼节署名。
- 2026-12-15 用户更新 `Assets/_inbox/SOURCE.txt`（D-025）：新增 **First Aid Kit（Quaternius）** 与 **Bag Open（Quaternius）** 属于 **Public domain（CC0）** 区段 → 分别作为医疗包与肥料的 HUD 图标、3D 掉落/ItemPickup 模型；本表已登记并加入礼节署名；两件均按 AABB 自动归一，未修改模型内容。
- 2026-12-15 用户更新 `Assets/_inbox/SOURCE.txt`（D-026）：四行新素材许可为 **Gem by Poly by Google [CC-BY] 3.0**、**Jewel by Zsky [CC-BY] 3.0**、**Mushrooms by Danni Bittman [CC-BY] 3.0**、**Gem Green by Quaternius（SOURCE 无 [CC-BY] 标记 → Public domain/CC0，保留礼节署名）** → 分别接入基础核心 / 霸主核心 / 蘑菇 / 强化核心；本表已逐件登记并加入必须展示的署名；四件均未修改模型，仅缩放/朝向。
- 2026-12-15 用户更新 `Assets/_inbox/SOURCE.txt`（D-027）：**Vending Machine by J-Toastie [CC-BY] 3.0** 已从中确认来源与许可（之前已下载留档、未接入；本轮首次用于 `ShopTerminal`）→ 本表已登记、加入必须展示的署名；未修改模型，仅缩放/朝向。
- 2026-12-15（D-029）：**游戏内制作名单页面（MainMenu/PauseMenu → CreditsPanel）已逐条显示本文件「必须展示的署名」的全部 18 条**（含 CC-BY 链接/URL/许可说明；CC0 条目也展示）；D-029 无新素材登记；正式音乐/音效仍未接入，Music 总线留空。
- 2026-12-15（D-030）：用户确认 `Assets/_inbox/SOURCE.txt` 第 11 行 **Antler by Poly by Google [CC-BY] 3.0**（CC-BY 段落；其后的 Public domain 段属于 Quaternius 等其它素材，**不适用于 Antler**）→ 仅接入用户已下载的 `Assets/_inbox/Antler by Poly by Google - bZJwq9J1glX.glb`（复制到 `Assets/Models/Props/Antler/Antler.glb`）作为地刺视觉；本表已登记并加入必须展示的署名；游戏内 Credits（CreditsPanel）由 18 条增至 **19 条**、CREDITS_HEADER 同步为 19 条；未修改模型，仅缩放/朝向（probe：1 网格、1 surface、424 tris、1 材质 lambert2SG、0 贴图、0 动画、原始 AABB 22.29×40.71×21.08m）。
- 2026-12-15（D-032）：用户新下载并在 `Assets/_inbox/SOURCE.txt` 第 12 行给出 CC-BY 段 **Ladybug by Poly by Google [CC-BY] 3.0**，并明确要求接入 → 复制 `Assets/_inbox/Ladybug by Poly by Google - 0k_YwE0g_C9.glb` 到 `Assets/Models/Props/Pest/Ladybug.glb`，作为害虫 Pest 世界视觉（`PestVisual.gd` 运行时加载；旧红球 `Visual/Body` 仅作 fallback）；本表已登记并加入必须展示的署名；游戏内 Credits（CreditsPanel）由 19 条增至 **20 条**、`CREDITS_HEADER` 同步为 `全部 20 条必须展示署名`，第 19 条仍是 Antler、第 20 条为 Ladybug；未修改模型，仅运行时按 AABB 归一 0.30m/三轴居中（引擎 probe：1 网格节点、2 surfaces、760 tris、2 材质 lambert2SG/lambert3SG、1 贴图 `ladyBugTxt`、0 动画、原始 AABB pos=(-0.699212,-0.074549,-0.585715) size=(1.398424,0.519094,1.25082)）。**D-028 的「环境套件/HDRI/新美术导入永久取消」对其它新素材仍有效；本轮是用户新下载并明确要求的单项例外。** 当时完整署名数 20。
- 2026-12-17（新复刻工程）：用户提供 **Kenney Nature Kit 2.1**（`Assets/_inbox/kenney_nature-kit/`，随包 `License.txt` 为 **CC0 1.0**）作为环境套件，并明确要求新游戏不再白模。本表已登记 pack 级条目；329 个 GLB 原样复制到 `Assets/Models/Environment/NatureKit/`，许可文本存 `Assets/Licenses/KenneyNatureKit-License.txt`；游戏内制作名单由 20 条增至 **21 条**、头部同步为 `全部 21 条必须展示署名`；README 同步展示。原包保留，GLB 未修改。
- 2026-12-17（音频补充）：用户指定使用 **Kenney Impact Sounds 1.0**（`footstep_grass_000.ogg`、`footstep_wood_003.ogg`、`impactPlank_medium_003.ogg`、`impactGlass_light_000.ogg`、`impactMetal_light_000.ogg`）与 **Kenney Sci-Fi Sounds 1.0**（`slime_000.ogg`、`explosionCrunch_004.ogg`、`forceField_000.ogg`、`laserLarge_000.ogg`、`laserRetro_004.ogg`、`explosionCrunch_002.ogg`），许可均为随包 `License.txt` 的 **CC0 1.0**。本表已登记 2 个 pack 级条目；11 个 OGG 原样复制到 `Assets/Audio/SFX/`，许可文本存 `Assets/Licenses/KenneyImpactSounds-License.txt` 和 `Assets/Licenses/KenneySciFiSounds-License.txt`；游戏内制作名单增至 **22 条**、头部同步为 `全部 22 条必须展示署名`；原包保留，音频未修改。
- 结论：当前工程内全部第三方素材（含 D-025 的 First Aid Kit / Bag Open 两件 CC0、D-026 的 Mushrooms / Gem / GemGreen / Jewel、D-027 的 Vending Machine、D-030 的 Antler、D-032 的 Ladybug、2026-12-17 的 Kenney Nature Kit 及 Kenney Impact/Sci-Fi Sounds）均为 CC0/Public domain 或明确 CC-BY 3.0，符合 BOOTSTRAP §1.3 红线；无来源不明素材。当前完整署名数 **22**。
  （原始证据：`Assets/_inbox/SOURCE.txt`、两个旧 Kenney 包与 `_inbox/kenney_nature-kit/License.txt`、`_inbox/kenney_impact-sounds/License.txt`、`_inbox/kenney_sci-fi-sounds/License.txt`，本地留档。）
- 说明（D-027）：`Assets/_inbox/` 现存的原始模型包均已登记；Nature Kit 已登记并复制 GLB 到 `Assets/Models/Environment/NatureKit/`；没有未登记的候选素材用于构建。

## 说明

- 占位音效 `Assets/Audio/SFX/{shot,hurt,recycle}.wav` 为自有占位素材（`tools/gen_placeholder_audio.py` 生成），不属第三方登记范围。
- Godot Engine 4.8 本体与导出模板不随仓库分发（`tools/engine/` 已 gitignore），其许可为 Godot Engine MIT，不入本表。
- 候选来源与风格约束见 `docs/VS_PLAN.md` §6 / BOOTSTRAP §5。
- 二进制素材按 D-003 不进 git；本表是"可复现 + 合规"的唯一依据。
