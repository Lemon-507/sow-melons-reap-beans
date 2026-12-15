# 美术圣经（ART_BIBLE，M2 拟定稿）

> 状态：**已冻结（2026-12-13，用户确认）**——路线 B（Low-poly 低模平色）为本项目唯一美术方向，M3–M6 不中途换路线。
> 依据：M2 已到货资产（Poly Pizza 低模 + Kenney 粒子）与 BOOTSTRAP §4/§5；参考路线 B（Low-poly）。
> 关联：[ART_PIPELINE.md](ART_PIPELINE.md) · [ASSET_LIST.md](ASSET_LIST.md)。

## 1. 风格裁定（三选一，拟选 B）

| 路线 | 结论 | 理由 |
|---|---|---|
| A. Blocky（Kenney 方块风） | 备选 | 风格最易统一，但与已到货 Poly Pizza 低模的圆润造型有差异 |
| **B. Low-poly 低模平色（拟选）** | **采用（待确认）** | 到货资产（Pistol/Carrot/Character）均为低多边形 + 扁平色/单贴图，统一成本最低；Kenney 粒子/音效可无缝混用 |
| C. Retro FPS | 不采用 | 与现有低模资产不匹配，且易破坏可读性 |

**M3 采购约束**：优先「低多边形 + 扁平色/≤512 贴图」的 CC0/CC-BY 包（Quaternius / Poly Pizza / Kenney）；不为单件素材破坏整体风格，宁可换件。

## 2. 色板（5–7 色，低饱和地面 + 高饱和作物/怪物）

| 用途 | 颜色（近似） | 备注 |
|---|---|---|
| 地面/环境 | 灰蓝 `#B0B4BC`、深灰 `#6F7378`、炭黑 `#3A3D42` | 低饱和，弱于玩法对象 |
| 地块（普通） | 绿 `#409E47` | 与旧灰盒一致，可读性验证过 |
| 地块（boss） | 深绿 `#1F5C29` | 与普通地块明显区分 |
| 作物（胡萝卜） | 叶绿 `#6FD35A` / 根茎橙 `#E0561E` / 成熟偏黄 `#D9C74A` | 成熟与变异用色调区分 |
| 作物（南瓜，D-019） | 橙棕 `#E0561E` / 深橙棕 `#B5662A`（Quaternius 普通南瓜自带 Brown/Orange 材质，2 材质 ≤2 预算） | 与霸主南瓜（2.6m，CreativeTrio 带雕脸）区分：普通南瓜 0.9m、无脸；胡萝卜 0.85m |
| 怪物/怪物受击 | 橙红 `#D9592B` / 受击红 `#FF5A4C` | 高饱和，战斗对象醒目；强化萝卜怪（D-019）在橙色基础上再向橙红 `#FF4719` 偏移 50% 并放大 1.25× |
| UI 强调 | 黄 `#F2CC26`（金币/提示）、青 `#26C6C6`（回收） | 沿用旧灰盒 HUD 语义色 |
| 警示（boss 预警） | 红 `#E03A2F`，贴地 y≈0.06 | 与旧仓一致，M4 保持 |

## 3. 光照与材质

- 方向光：单一主平行光（暖白），与旧仓灰盒方向一致（-30° 俯角左右）；D-028 起永久取消 HDRI/环境套件/新美术素材导入；**D-029 关闭 M4 缩减范围时确认光照/雾/后处理跳过（不做）**，保持现有光照与环境光，不新增。（**D-032 例外注记**：仅用户新下载并明确要求的 Ladybug 害虫世界视觉为 D-028 的单项例外；环境套件/HDRI/其它新美术导入仍永久取消；D-013 风格冻结与 ART_PIPELINE 管线规则不变。）
- 环境光：中性偏冷，读清作物状态优先；不做强对比。
- 材质：全部 `Metallic≈0`、`Roughness 0.4–0.9`；扁平色/单贴图；不透明优先，透明仅 VFX/粒子。
- 贴图：≤1024²（UI 除外）；M2 实测资产最大 512²。

## 4. 造型与动画规范

- 体块：低多边形硬边为主，圆润件（胡萝卜/角色）允许，但禁止写实 PBR 混入。
- 比例：写实向缩放（玩家眼高 1.6m；胡萝卜成熟 ≈0.85m；南瓜成熟 ≈0.9m；萝卜怪 ≈1.4m；强化萝卜怪 ≈1.7m；霸主南瓜 ≈2.6m；**NPC 阿豆 ≈1.85m；坠毁货船「瓜豆号」≈4.6m 长**）。
- 动画：优先模型自带；无骨骼时用程序化（Position bob / 受击闪色 / 缩放），**动画不得影响逻辑计时/判定**（BOOTSTRAP §1.1）。
- Visual 场景契约：原点脚底中心、-Z 正面、无碰撞、缩放 1（外层包装缩放除外）。

## 5. 可读性验收

- 1.6m 眼高下：作物 4 阶段 / 地块状态 / 怪物血量 / boss 预警可辨认；颜色语义统一（红=危险/预警，黄=金币/提示，青=回收）。
- M2 截图证据：`docs/images/m2_viewmodel.png`、`m2_crop_stages.png`、`m2_monster.png`、`m2_monster_kill.png`。
- D-019/D-020 截图证据：`docs/images/m3_d019_pumpkin_mature.png`（南瓜成熟 + 品质收获提示）、`m3_d019_coplant_warning.png`（混种预警双株泛红）、`m3_d019_monsters.png`（萝卜怪 vs 强化萝卜怪）、`m3_d019_elite_monster.png`（强化萝卜怪出现）、`m3_d019_cores.png`（基础/强化核心）、`m3_d019_shop.png`（自动售货机）；`m3_viewmodel_pistol.png`、`m3_monster_facing.png`、`m3_boss_facing.png`（D-020 朝向修正）。
- D-021 截图证据：`docs/images/m3_d021_npc_ship.png`（阿豆 + 坠毁飞船「瓜豆号」+ 头顶「!」+ 交互提示）、`m3_d021_opening.png`（首次自动开场）、`m3_d021_menu.png`（主题菜单 + 动态建议）、`m3_d021_topic_coplant.png`（主题页）、`m3_d021_next_step.png`（动态“现在该做什么”）、`m3_d021_deliver.png`（D-021 时期的 F 交付 toast；D-022 起 F 改为打开交付面板）。Astronaut / Spaceship 为 Quaternius 低模平色（CC0），符合路线 B；NPC 用随包 1 张 Atlas 贴图、飞船 1 张 Atlas 贴图。
- D-022 截图证据：`docs/images/m3_d022_inventory.png`（Tab 查看物品栏）、`m3_d022_inventory_bottom.png`（装备/核心用途/可卖范围）、`m3_d022_deliver_partial.png`（交付面板部分勾选 + 合计）、`m3_d022_deliver_result.png`（确认交付 toast）、`m3_d022_inventory_after.png`（交付后保留的核心）、`m3_d022_menu.png`（8 项菜单含交付物品）、`m3_d022_tutorial_controls.png`、`m3_d022_tutorial_cores.png`。UI 沿用现有深色 Panel + 中文字体 + 黄色强调，无新美术/素材。
- **D-023 截图证据（现行气泡/自动售货机 UI）**：`docs/images/m3_d023_bubble_g0.png`（组 0 气泡，自动首显）、`m3_d023_bubble_g1.png`（组 1 气泡）、`m3_d023_bubble_g2.png`（组 2 第 2 句长文案，自动换行）、`m3_d023_bubble_g3.png`（组 3 气泡）、`m3_d023_bubble_g4_settle.png`（阶段 4 最后一句 +「按 E 结算 ▸」）、`m3_d023_result.png`（通关结算）、`m3_d023_shop_locked.png`（自动售货机：南瓜/霸主种子未解锁，灰显禁用 + 条件提示）、`m3_d023_shop_pumpkin_unlocked.png`（仅南瓜种子解锁）、`m3_d023_shop_boss_unlocked.png`（霸主种子也解锁）。气泡为深色半透明面板 + 橙金描边 + 中文字体，无新美术/素材。
- **历史说明**：D-021/D-022 的教程/对话面板截图（`m3_d021_*`、`m3_d022_menu.png`、`m3_d022_tutorial_*.png` 等）按当时版本保留为历史验收证据；其中旧对话面板/主题菜单/旧称不代表 D-023 现行状态（现行见 D-023 截图与 README）。

## 6. 冻结记录

- **冻结日期**：2026-12-13
- **确认人**：用户（"美术方向允许冻结"）
- **冻结内容**：路线 B（Low-poly 低模平色）+ 本文 §2 色板 / §3 光照与材质 / §4 造型与动画规范 / §5 可读性验收
- **约束**：M3–M6 资产采购与制作必须符合本文件；不中途换风格路线。任何变更须用户明确决策并记入 `docs/DECISIONS.md`（D-013）。
- **例外**：M2 四件套中 Pistol / Carrot Character 为占位资产（许可文本已于 D-014 更新确认：均为 Public domain/CC0），M3 若采购到同风格且许可明确的更优替换品可替换，替换不视为换风格。D-019 新增的普通南瓜（Quaternius，CC0，低模平色）符合本风格；强化萝卜怪沿用 CarrotCharacter + 橙红染色/放大，符合本风格。
