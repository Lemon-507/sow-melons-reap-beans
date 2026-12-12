class_name CropData
extends Resource
## 作物数据表（MVP_SPEC §6.1）
##
## 每种作物一张 .tres；所有数值（价格/生长/浇水/虫害/变异怪/回收价）只从这里取，
## 代码里不硬编码作物数值，方便后续调平衡（M5 调参）。

@export var id: String = ""
@export var display_name: String = ""
## 商店购买价（M3 使用）
@export var price: int = 0
## 从种下到成熟的总时长（秒）；前 GERMINATION_TIME 秒为发芽阶段
@export var grow_time: float = 45.0
## 成熟前需要浇多少格水（每格 = 一次喷壶；每 10s 可浇 1 格）
@export var water_required: int = 1
## 施肥次数上限
@export var fertilize_max: int = 2
## 虫害生成概率（0~1）与数量范围
@export_range(0.0, 1.0) var pest_spawn_chance: float = 0.0
@export var pest_min: int = 0
@export var pest_max: int = 0
## 提前收割价（无视品质）
@export var early_harvest_price: int = 0
## 变异后的怪物（M2 只生成占位，M3 接 AI/战斗）
@export var monster_kind: String = ""
@export var monster_hp: int = 0
## 击败怪物后核心的基础回收价（M3 回收站使用）
@export var base_recycle_price: int = 0

## 阶段时长（MVP_SPEC §6.2，2026-11-13 试玩调整：成熟窗口 30s → 5s）
const GERMINATION_TIME := 5.0
const MATURE_WINDOW := 5.0
const MUTATION_WARNING := 5.0
