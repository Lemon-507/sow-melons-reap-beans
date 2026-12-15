extends Control
## D-029 M5 游戏外壳：制作名单面板（MainMenu/PauseMenu 共用实例）。
##
## CREDITS.md「必须展示的署名」的 20 条（D-030：新增 Antler；D-032：新增 Ladybug，均为 CC-BY 3.0）由本脚本常量逐字持有；
## 测试逐条对照该段校验。仅展示（可滚动）；不打开浏览器、不发网络请求、不暂停/恢复游戏、不改鼠标、不处理 ESC。

signal opened
signal closed

const CREDITS_HEADER := "素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）"
## 与 Assets/Licenses/CREDITS.md「必须展示的署名」20 条逐字一致；第 13 条原始排版为标题行 + URL 行。
const CREDITS_ENTRIES: Array[String] = [
	"First Aid Kit by Quaternius via Poly Pizza — https://poly.pizza/m/wP00rePSRD（Public domain / CC0；医疗包）",
	"Bag Open by Quaternius via Poly Pizza — https://poly.pizza/m/rJuZexcuhU（Public domain / CC0；肥料）",
	"Pistol by Quaternius via Poly Pizza — https://poly.pizza/m/J3i9KDQ3kt（Public domain / CC0）",
	"Carrot by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/3oFkNid6ofx",
	"Carrot Character by Polygonal Mind via Poly Pizza — https://poly.pizza/m/iLXK3xuc0y（Public domain / CC0）",
	"Pumpkin by CreativeTrio via Poly Pizza — https://poly.pizza/m/XYPzyxSw3c（Public domain / CC0；霸主南瓜）",
	"Pumpkin by Quaternius via Poly Pizza — https://poly.pizza/m/bvLvqnU1jX（Public domain / CC0；普通南瓜）",
	"Astronaut by Quaternius via Poly Pizza — https://poly.pizza/m/zbtPq4dOJL（Public domain / CC0；NPC「阿豆」）",
	"Spaceship by Quaternius via Poly Pizza — https://poly.pizza/m/Jqfed124pQ（Public domain / CC0；坠毁货船「瓜豆号」）",
	"Water Can by Zoe XR [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/7EfDXOcziyF",
	"Assault Rifle by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/XGeBGFQxYg",
	"Pitchfork by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/edEe1ygZiHf",
	"Particle Pack (1.1) & Voiceover Pack: Fighter by Kenney Vleugels (Kenney.nl) — CC0 1.0 —\nhttps://kenney.nl/assets/particle-pack · https://kenney.nl/assets/voiceover-pack-fighter",
	"Gem by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/09p9-Mnp4Sc)",
	"Jewel by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/KfOELiDp7l)",
	"Mushrooms by Danni Bittman [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/f35tumnmt3N)",
	"Gem Green by Quaternius (https://poly.pizza/m/kbgiCMzdxg)（Public domain / CC0；强化核心）",
	"Vending Machine by J-Toastie [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/ZhziWexNWk)",
	"Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/bZJwq9J1glX)",
	"Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)",
]

@onready var _credits_text: Label = $Center/Card/Margin/VBox/Scroll/CreditsText
@onready var _back_button: Button = $Center/Card/Margin/VBox/Buttons/BackButton


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_credits_text.text = _build_text()
	_back_button.pressed.connect(close)


func open() -> void:
	if visible:
		return
	visible = true
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func _build_text() -> String:
	return CREDITS_HEADER + "\n\n" + "\n\n".join(CREDITS_ENTRIES)
