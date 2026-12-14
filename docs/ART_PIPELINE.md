# 美术管线（ART_PIPELINE，M2 Spike 验证结果）

> 目的：验证「公共素材下载 → 导入 Godot → 三层拆分包进实体」的可复制管线，供 M3 批量资产量产使用。
> 状态：M2 四件套管线已跑通（2026-12-13）；M3/D-019 新增普通南瓜（Quaternius）与强化萝卜怪外观；**D-021 新增 Astronaut（阿豆）与 Spaceship（瓜豆号）**；风格见 [ART_BIBLE.md](ART_BIBLE.md)。
> 关联：[ARCH_LAYERS.md](ARCH_LAYERS.md)（三层契约）· [ASSET_LIST.md](ASSET_LIST.md)（下载清单）· [CREDITS.md](../Assets/Licenses/CREDITS.md)。

## 1. 管线步骤（每件资产照做）

```text
① 用户在浏览器下载公共素材（CC0 / 明确 CC-BY）→ Assets/_inbox/<pack名>/
   └─ 同目录 SOURCE.txt：来源 URL / 作者 / 许可 / 下载日期
② AI 复制“选中/试用”的单个文件到 Assets/<类别>/（Assets/** 不入 git，见 D-003）
③ AI 运行只读探针验收：
   tools/engine/godot.exe --headless --path . --script res://tools/probe_glb.gd -- res://Assets/Models/.../x.glb
   输出：可加载性 / 网格节点 / 三角面 / 材质 / 贴图 / 动画 / AABB 尺寸与建议缩放
④ Godot 无头导入：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 import（exit=0 且日志 0 工程错误）
⑤ 新建 Visual 子场景（Node3D 根，无碰撞）→ 挂到实体三层结构（见 ARCH_LAYERS.md）
⑥ 在 Assets/Licenses/CREDITS.md 登记（文件名/作者/来源/许可/用途/日期/路径）+ 游戏内 Credits
```

## 2. 导入规范（M2 实测结论）

| 项 | 规范 | 实测备注 |
|---|---|---|
| 格式 | `.glb` 优先（`.gltf` 可）；`.fbx` 可接受；避免 `.blend/.psd` | Poly Pizza/Kenney 均 glb 可用 |
| 单位/缩放 | **不信任文件自称单位**：按探针 `suggested_scale` 与目标尺寸换算 | Poly Pizza 模型经 FBX2glTF 转换，**内部子节点常带 scale×100**（Pistol 子节点 scale=100/88.9，Carrot Character=100）；缩放必须乘在**外层包装节点**上 |
| 朝向 | 统一「-Z 为正面、脚底/底部对齐原点」在 Visual 包装场景里校正 | 各包朝向不一致，包装层解决，不改模型。D-020 四向 yaw 探针实测：Pistol 枪口=局部 +X、CarrotCharacter 脸=局部 +X、Pumpkin 脸=局部 +Z |
| 材质 | 扁平色/单贴图优先；每模型材质数记录 | Pistol 3 材质（已知例外，保留记录）；Carrot 2；Carrot Character 1 贴图；Pumpkin（Quaternius 普通南瓜）2 材质无贴图；Pumpkin（CreativeTrio 霸主南瓜）1 贴图；Particle 贴图 1 |
| 贴图 | ≤1024²（UI 除外）；透明贴图仅 VFX/粒子 | 四件套最大 512²（Kenney spark_04） |
| 动画 | 命名 `idle/move/attack/hit/death/grow`，阶段动画 `stage_0..n` | M2 到货模型**均无骨骼动画**（无 animations/skins）→ 按 BOOTSTRAP §8 用程序化动作；M3 优先选自带动画包 |
| 碰撞 | Visual 场景**不得含碰撞**；碰撞在实体层（`arch_layers_test` 兜底） | 三层拆分后已验证 |

### 2.1 四件套实测数据（M2 Spike 记录）

| 资产 | 三角面 | 材质 | 贴图/动画/骨骼 | 包装缩放 | 用作 |
|---|---|---|---|---|---|
| Pistol.glb | 968 | 3 | 无/无/无 | 外层 ×0.121；代码设 yaw +90°（模型枪口在局部 +X → −Z 正面；D-020 修正，原 −90° 朝向玩家）；内部子节点 scale×100 | 手枪 ViewModel（D-015：自动售货机购买） |
| Carrot.glb | 598 | 2 | 无/无/无 | 由 `PlotVisual` 测量包围盒自动归一（成熟株高 0.85m） | 胡萝卜 4 阶段（D-019：10s 成熟 / 早收 45） |
| CarrotCharacter.glb | 3272 | 1 | 1 贴图/无/无 | 外层 ×0.24（内部子节点 ×100 → 高 ≈1.38m）+ Visual 垂直 −0.8m（怪物体原点=胶囊中心，距地 0.8m）；Model 包装层 yaw +90°（脸在局部 +X，D-020）；D-019 强化萝卜怪：`CarrotCharacter` 节点 ×1.25 + 橙红染色（只读 kind，不改模型文件） | 萝卜怪 / 强化萝卜怪 |
| spark_04.png + KillBurst | 28 粒子 | 1 | 512² 贴图 | — | 击杀 VFX |
| kill_it.ogg | — | — | ogg（≈0.5s） | — | 击杀音效占位 |
| Pumpkin.glb（CreativeTrio） | 711 | 1 | 1 贴图/无/无 | 运行时自动归一：目标高 2.6m（内部子节点 ×100；AABB 底部对齐胶囊底 −1.6m）；model_yaw 180°（脸在局部 +Z，D-020） | **霸主南瓜** BOSS（D-019 正名） |
| **Pumpkin.glb（Quaternius，D-019 到货）** | 644 | 2（Brown/Orange） | 无/无/无 | `PlotVisual` 运行时 load + 存在性检查（普通南瓜 → BOSS 南瓜 → 程序化占位球回退）；按包围盒归一到成熟高 0.9m | **普通南瓜** 作物（D-019） |
| WaterCan.glb | 566 | 1 | 无/无/无 | 外层 ×0.05（模型 AABB 长 6.28 单位 → 约 0.31m），按包围盒中心摆放 | 喷壶 viewmodel |
| **Astronaut.glb（D-021）** | 7938 | 1（Atlas 贴图） | 1 贴图 / **18 动画** / 43 骨骼（2 网格：身体 + 随包 Pistol） | 运行时自动归一：目标高 1.85m（内部子节点 ×100）；`GuideNPCVisual` 播 `CharacterArmature|Idle` → seek 0.1s → pause（静态站姿，AP 保留）；4 向 yaw 探针：正面 = 局部 **+Z** → MODEL_YAW 180；默认 Idle 时 AABB 高约 3.24m；隐藏随包 `Pistol` 网格；朝向出生点 | NPC 阿豆 |
| **Spaceship.glb（D-021）** | 2814 | 1（Atlas 贴图） | 1 贴图 / **0 动画** / 无 | 运行时自动归一：4.6m 长（原始 AABB 11.14×2.53×8.66m，内部 ×100）；半埋 0.22m + yaw 160° + tilt (-6°, 0, 9°)；探针：机头 = 局部 **+X**；自带动画（若有）冻结；碰撞在 `CrashedShip/Collision` | 坠毁货船「瓜豆号」 |

## 3. 性能预算核对（BOOTSTRAP §4.7）

- 1080p 60 FPS 目标：四件套新增面数 < 5k tris、粒子 < 30、贴图 ≤ 512² → 远低于预算。
- 单场景 draw call < 800：当前灰盒场景远低于；M3 量产时按资产类别复核。
- 每个模型材质 ≤ 2：**Pistol 3 材质为已知例外**，M3 合并材质或换 2 材质版本后消除。

## 4. 已知技术债 / 下一阶段

1. **Pistol 3 材质** → M3 材质合并（或保留并记录例外）。
2. **无骨骼动画** → 萝卜怪 / 强化萝卜怪用程序化 bobbing/受击闪红；M3 换带 `idle/move/attack` 动画的怪物包后删程序化。
3. ~~许可证文本~~ 已解决（2026-12-13 晚 / 2026-12-14）：Pistol / Carrot Character / Pumpkin（CreativeTrio 霸主南瓜）/ Pumpkin（Quaternius 普通南瓜）为 Public domain（CC0），Water Can / Carrot / Pitchfork / Assault Rifle 为 CC-BY 3.0；全部登记 CREDITS。
4. **ViewModel 手感**：后坐力用临界阻尼弹簧（k=250/c=22，注速 1.0 m/s，位移上限 0.05m）避免高频抖动频闪；M5 再做武器手感打磨（克制）。
5. 模型朝向若后续发现反转，只需改对应 Visual 包装场景/配置，不动逻辑（D-020）。新模型一律运行时 `load` + `ResourceLoader.exists` 检查 + 占位回退，不写死进 `.tscn` ext_resource（D-019 普通南瓜即如此），保证干净 clone 无 Assets 也能启动。
6. **强化萝卜怪外观**：复用 CarrotCharacter，放大 1.25× + 橙红染色（Color 1.0,0.28,0.10 × 0.5）+ 更久受击闪红（0.18s vs 0.12s）；如需更明显可再加角/光效（M5 打磨）。
7. **NPC 动画（D-021）**：Astronaut 到货含 18 个动画（`CharacterArmature|Idle/Wave/Yes/No/...`，43 骨骼），本次只用 Idle 静态站姿（seek+pause）并保留 AnimationPlayer；Idle 循环/靠近 Wave 待用户决定，按 D-008 由逻辑信号 + VisualController 驱动。随包 `Pistol` 网格在 NPC 上隐藏。
8. **D-021 探针结论**：Astronaut 正面 = 局部 +Z、Spaceship 机头 = 局部 +X、内部子节点均 ×100；模型缺失回退灰盒（NPC 胶囊 / 飞船盒体）；新模型均运行时 load + exists，不写死 ext_resource。
