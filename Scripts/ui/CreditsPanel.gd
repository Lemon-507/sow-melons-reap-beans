class_name CreditsPanel
extends Control
## 制作名单子面板：展示 Assets/Licenses/CREDITS.md 的全部 22 条署名。

signal opened
signal closed

const HEADER := "素材与致谢（Assets/Licenses/CREDITS.md · 全部 22 条必须展示署名）"
const ENTRIES := [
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
	"Jewel by Zsky [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/KfOELiDp7l",
	"Mushrooms by Danni Bittman [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/f35tumnmt3N",
	"Gem Green by Quaternius (https://poly.pizza/m/kbgiCMzdxg)（Public domain / CC0；强化核心）",
	"Vending Machine by J-Toastie [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/ZhziWexNWk",
	"Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/bZJwq9J1glX",
	"Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza — https://poly.pizza/m/0k_YwE0g_C9",
	"Nature Kit by Kenney (www.kenney.nl) — CC0 1.0 — https://kenney.nl/assets/nature-kit（环境套件）",
	"Impact Sounds (1.0) & Sci-Fi Sounds (1.0) by Kenney Vleugels (Kenney.nl) — CC0 1.0 — https://kenney.nl/assets/impact-sounds · https://kenney.nl/assets/sci-fi-sounds（音效）",
]

var _text_label: Label


static func build_credits_text() -> String:
	return HEADER + "\n\n" + "\n\n".join(ENTRIES)


func _ready() -> void:
	name = "CreditsPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _build_ui() -> void:
	add_child(UiKit.make_dim(Color(0.0, 0.0, 0.0, 0.72)))
	var center := UiKit.make_center_container()
	add_child(center)
	var card := UiKit.make_card(1000.0, 28.0, 24.0)
	center.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)
	vbox.add_child(UiKit.make_title("制作名单"))
	var scroll := ScrollContainer.new()
	scroll.name = "ScrollContainer"
	scroll.custom_minimum_size = Vector2(940.0, 420.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(scroll)
	_text_label = Label.new()
	_text_label.name = "CreditsText"
	_text_label.text = build_credits_text()
	_text_label.custom_minimum_size = Vector2(910.0, 0.0)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", 14)
	_text_label.add_theme_color_override("font_color", Color(0.88, 0.9, 0.94, 1.0))
	_text_label.add_theme_constant_override("line_spacing", 4)
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(_text_label)
	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.text = "返回"
	back_button.custom_minimum_size = Vector2(170.0, 44.0)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiKit.style_button(back_button, 20, 44.0, 170.0)
	back_button.pressed.connect(func() -> void: close())
	vbox.add_child(back_button)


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


func get_credits_text() -> String:
	return _text_label.text if _text_label != null else build_credits_text()
