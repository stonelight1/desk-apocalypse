# 需求编号：未提供【桌边末日】皮质挂带与活页本
# 功能：用常驻徽章切换旅行箱和四页活页本。
# @author liusai
extends CanvasLayer

const EquipSystem := preload("res://scripts/vertical_slice/equip_system.gd")
const PAPER := Color("#f5ead6")
const GOLD := Color("#ffda86")
const BRASS := Color("#d8b16a")
const BASE := Color(Color("#221814"), 0.87)
const MAP_POS := Vector2(18, 16)
const MAP_SIZE := Vector2(220, 68)
const PLAYER_ZONE := Rect2(-70, -165, 140, 170)
const CORNER_ALPHA := 0.62
const STRAP_SIZE := Vector2(102, 468)
const BADGE_SIZE := Vector2(54, 54)
const STICKER := Color("#ffe9a8")
const TABS := ["装备", "技能", "天赋", "章节", "档案"]
const BADGES := {
	"装备": preload("res://UI/Assets/UI/Badges/badge_equip.png"),
	"技能": preload("res://UI/Assets/UI/Badges/badge_skill.png"),
	"天赋": preload("res://UI/Assets/UI/Badges/badge_talent.png"),
	"章节": preload("res://UI/Assets/UI/Badges/badge_chapter.png"),
	"档案": preload("res://UI/Assets/UI/Badges/badge_archive.png"),
}
const SUITCASE_BG := preload("res://UI/Assets/UI/Panels/ui_suitcase_bg.png")
const NOTEBOOK_BG := preload("res://UI/Assets/UI/Panels/ui_notebook_bg.png")
const STRAP_BG := preload("res://UI/Assets/UI/Panels/ui_sidebar_strap.png")
const NOTEBOOK_SIZE := Vector2(700, 376)
const SUITCASE_SIZE := Vector2(720, 472)
const POPUP_TITLES := {
	"装备": "随身背包 · 装备", "技能": "技能 · 作战手册", "天赋": "天赋 · 生存路线",
	"章节": "章节 · 公路图册", "档案": "档案 · 感染纪事",
}
const TALENT_COLORS := {
	"melee": Color("#c96b59"), "ranged": Color("#629fb5"),
	"ability": Color("#8b6bb5"), "survival": Color("#669660"),
}
const JOURNAL := Color("#f4e7cf")
const NOTE := Color("#fbf3e4")
const KRAFT := Color("#e8d4b4")
const INK := Color("#482C20")
const BODY_INK := Color("#5A3B2B")
const SOFT_INK := Color("#7D5F49")
const ACCENT := Color("#C66A2B")
const TINT := Color("#fce2ad")
const READY_INK := Color("#2d8a68")
const READY_FILL := Color("#47b590")
const COOLDOWN_FILL := Color("#d96342")
const AMBER := Color("#e5a33a")
enum TextRole { BODY, TITLE, NUMBER }
const ICON_DIR := "res://UI/Assets/UI/Icons/"
const ICON_FILES := {
	"带钉棒球棍": "weapon_bat.png", "锈铁管": "weapon_pipe.png",
	"消防斧": "weapon_axe.png", "旧菜刀": "weapon_cleaver.png", "拆箱撬棍": "weapon_crowbar.png",
	"破盾重管棒": "weapon_shield_breaker.png",
	"军绿外套": "armor_jacket.png", "帆布背心": "armor_vest.png",
	"破旧风衣": "armor_coat.png", "补丁夹克": "armor_patch.png",
	"裂屏指南针": "acc_compass.png", "铜口哨": "acc_whistle.png",
	"旧徽章": "acc_badge.png", "褪色腕带": "acc_wristband.png",
	"回旋重挥": "skill_heavy_swing.png", "救急包扎": "skill_bandage.png", "铁管飞掷": "skill_toss_pipe.png",
	"废料零件": "parts_icon.png", "图纸": "blueprint_icon.png",
}
const BAG_SIDE := 79
const BAG_X := 312
const BAG_WIDTH := BAG_SIDE * 4 + 8 * 3
const ARCHIVE := [
	["病毒初期", "街区传出第一例感染。"],
	["城市失控", "疏散车队困在路口。"],
	["废弃城区", "空商场里只剩广播声。"],
	["污染区域", "公园的树叶染上暗斑。"],
	["实验区域", "封锁门后传来警报声。"],
	["病毒源头", "地下记录指向最初的样本。"],
]

var TITLE_FONT: Font
var BODY_FONT: Font
var NUM_FONT: Font
var _titles: Array
var _needs: Array
var _chapter := -1
var _map := Panel.new()
var _map_name := Label.new()
var _map_count := Label.new()
var _boss_bar := Panel.new()
var _boss_name: Label
var _boss_meter: ProgressBar
var _boss_hint: Label
var _route := Curve2D.new()
var _marker := Node2D.new()
var _travel: Tween
var _player_pos: Vector2
var _menu := TextureRect.new()
var _badges: Array[Button] = []
var _tag := PanelContainer.new()
var _bandages := Label.new()
var _parts := Label.new()
var _kills := Label.new()
var _windows := HBoxContainer.new()
var _pin: Button
var _border: Button
var _mute: Button
var _on_ui_click := Callable()
var _on_toggle_mute := Callable()
var _in_corner := false
var _window_fade: Tween
var _popup := Panel.new()
var _header := Panel.new()
var _heading := Label.new()
var _popup_close: Button
var _page := Control.new()
var _tab := ""
var _dragging := false
var _drag_offset := Vector2.ZERO
var _chapter_progress := 0
var _chapter_bar: ProgressBar
var _equipped: Dictionary
var _bag: Array
var _stats: Dictionary
var _on_equip: Callable
var _on_salvage := Callable()
var _on_craft := Callable()
var _player_level := 1
var _player_exp := 0
var _player_exp_need := 35
var _parts_count := 0
var _blueprints: Array = []
var _selected_slot := 0
var _bag_cells: Array[Button] = []
var _comparison: Panel
var _talent_id := ""
var _talents: Array = []
var _on_select_talent: Callable
var _skills: Array = []
var _skill_times: Array[Label] = []
var _skill_bars: Array[ProgressBar] = []
var _archives: Array = []
var _selected_archive := ""
var _banner := Label.new()
var _fade: Tween


## 1. 在创建主角血条前准备正文字体。
## 2. 标题和数字缺字时用文楷补齐。
func _init() -> void:
	# 步骤1：正文保留字体原有字重。
	BODY_FONT = _load_font("res://UI/Fonts/LXGWWenKai-Regular.ttf", "文", ThemeDB.fallback_font)
	# 步骤2：数字和中文可以放在同一行。
	TITLE_FONT = _load_font("res://UI/Fonts/ZCOOLKuaiLe-Regular.ttf", "章", BODY_FONT)
	NUM_FONT = _load_font("res://UI/Fonts/Fredoka-Regular.ttf", "0", BODY_FONT)


## 1. 检查字体能否显示代表字符。
## 2. 用独立字体变体设置缺字时的替代字体。
func _load_font(path: String, sample: String, fallback: Font) -> Font:
	# 步骤1：导入失败时仍能看清文字。
	var font: Font = load(path) as Font if ResourceLoader.exists(path) else null
	if font == null or not font.has_char(sample.unicode_at(0)):
		push_warning("字体不可用，已改用备用字体：%s" % path)
		return fallback
	# 步骤2：不修改共享的字体资源。
	var variant_font := FontVariation.new()
	variant_font.base_font = font
	variant_font.fallbacks = [fallback]
	return variant_font


## 1. 读取章节，准备隐藏的地图。
## 1.1. 在地图右侧预留居中的大叔血条。
## 2. 准备挂带、统计牌、弹窗和字幕。
## 3. 在左下角绑定窗口按钮。
func setup(titles: Array, needs: Array, icon: Texture2D, pin: Callable, border: Callable) -> void:
	# 步骤1：开局不显示进度。
	_titles = titles
	_needs = needs
	_build_map()
	# 步骤1.1：平时整张纸条都隐藏。
	_build_boss_bar()

	# 步骤2：挂带和统计牌常驻右侧。
	_build_menu(icon)
	_build_popup()
	_banner.position = Vector2(0, 62)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_stylebox_override("normal", _paper_tag(24, 8, 14))
	_banner.draw.connect(func():
		_draw_tape(_banner, Vector2(_banner.size.x * 0.5, -1), -0.04, Color(TINT, 0.88))
	)
	add_child(_banner)
	_banner.hide()

	# 步骤3：鼠标离开时仍能看见淡色入口。
	_windows.add_theme_constant_override("separation", 6)
	_windows.modulate.a = CORNER_ALPHA
	add_child(_windows)
	_pin = _window_button("置顶", pin, 68)
	_border = _window_button("无边框", border, 78)
	_mute = _window_button("音效", _click_mute, 68)
	_windows.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	get_window().mouse_exited.connect(_show_windows.bind(false))


func _style(color: Color, horizontal := 0, vertical := 0, radius := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = BRASS
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.corner_detail = 12
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	return box


func _paper_tag(horizontal: int, vertical: int, radius := 12) -> StyleBoxFlat:
	var box := _paper_box(JOURNAL, INK, radius)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	return box


func _window_button(caption: String, action: Callable, width: int) -> Button:
	var button := _paper_button(_windows, Rect2(0, 0, width, 30), caption, action, JOURNAL)
	button.custom_minimum_size = Vector2(width, 30)
	button.add_theme_font_size_override("font_size", 15)
	return button


func _style_title(control: Control) -> void:
	control.add_theme_font_override("font", TITLE_FONT)
	control.add_theme_color_override("font_outline_color", NOTE)
	control.add_theme_constant_override("outline_size", 2)


func _format(label: Label, pixels: int, color: Color, role: TextRole = TextRole.BODY) -> void:
	if role == TextRole.TITLE:
		_style_title(label)
	else:
		label.add_theme_font_override("font", NUM_FONT if role == TextRole.NUMBER else BODY_FONT)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	return row


## 1. 画一条带转角的街道。
## 2. 在上面放章节、进度和移动光点。
func _build_map() -> void:
	# 步骤1：先藏好地图，拾取后再展开。
	_map.position = MAP_POS
	_map.size = MAP_SIZE
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_theme_stylebox_override("panel", _paper_box(JOURNAL))
	_map.hide()
	add_child(_map)
	for point: Vector2 in [Vector2(17, 49), Vector2(59, 49), Vector2(77, 39),
			Vector2(117, 39), Vector2(134, 51), Vector2(173, 51), Vector2(203, 39)]:
		_route.add_point(point)
	var street := Node2D.new()
	street.draw.connect(_draw_street.bind(street))
	_map.add_child(street)

	# 步骤2：文字和路线互不遮挡。
	_map_name.position = Vector2(14, 8)
	_map_count.position = Vector2(136, 8)
	_map_count.size = Vector2(70, 21)
	_map_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_format(_map_name, 15, INK, TextRole.TITLE)
	_format(_map_count, 14, ACCENT, TextRole.NUMBER)
	for label: Label in [_map_name, _map_count]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map.add_child(label)
	_marker.draw.connect(func():
		_marker.draw_circle(Vector2.ZERO, 10, Color(ACCENT, 0.16), true, -1, true)
		_marker.draw_circle(Vector2.ZERO, 6, ACCENT, true, -1, true)
		_marker.draw_circle(Vector2.ZERO, 2.6, GOLD, true, -1, true)
	)
	_map.add_child(_marker)


func _draw_street(street: Node2D) -> void:
	for x in [73, 147]:
		street.draw_line(Vector2(x, 3), Vector2(x, 65), Color(SOFT_INK, 0.15), 2)
		street.draw_line(Vector2(x + 1, 3), Vector2(x + 1, 65), Color(NOTE, 0.8), 1)
	for i in range(1, _route.point_count):
		var a := _route.get_point_position(i - 1)
		var b := _route.get_point_position(i)
		street.draw_dashed_line(a, b, SOFT_INK, 2.0, 4.0, true, true)
	for i in [0, 2, 4, 6]:
		var p := _route.get_point_position(i)
		street.draw_circle(p, 4.2, INK, true, -1, true)
		street.draw_circle(p, 2.2, NOTE, true, -1, true)


## 1. 将地图摊开的起点放在左上角。
## 2. 淡入并展开至原宽。
func show_map() -> void:
	# 步骤1：从折起的窄幅开始。
	_map.scale = Vector2(0.18, 0.85)
	_map.modulate.a = 0.0
	_map.show()
	# 步骤2：展开后保持可见。
	var tw := _map.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_map, "scale", Vector2.ONE, 0.48)
	tw.tween_property(_map, "modulate:a", 1.0, 0.32)


func _move_marker(distance: float) -> void:
	_marker.position = _route.sample_baked(distance)


func make_watch() -> Node2D:
	var watch := Node2D.new()
	watch.draw.connect(_draw_watch.bind(watch))
	return watch


func _draw_watch(watch: Node2D) -> void:
	watch.draw_rect(Rect2(-7, -20, 14, 40), INK)
	watch.draw_rect(Rect2(-5, -18, 10, 36), Color("#b57449"))
	for y in [-16, 16]:
		watch.draw_line(Vector2(-4, y), Vector2(4, y), KRAFT, 1.5)
	watch.draw_rect(Rect2(11, -4, 4, 8), INK)
	var face := _style(NOTE, 0, 0, 7)
	face.border_color = INK
	face.set_border_width_all(3)
	watch.draw_style_box(face, Rect2(-12, -12, 24, 24))
	watch.draw_polyline(PackedVector2Array([Vector2(-8, 1), Vector2(-4, 1), Vector2(-2, -5),
			Vector2(1, 5), Vector2(4, 0), Vector2(8, 0)]), ACCENT, 2.4, true)


func _draw_paper(paper: Node2D) -> void:
	var edge := PackedVector2Array([Vector2(-20, -12), Vector2(-6, -17), Vector2(6, -12),
			Vector2(15, -15), Vector2(21, -9), Vector2(21, 12), Vector2(6, 17),
			Vector2(-6, 12), Vector2(-20, 17), Vector2(-20, -12)])
	paper.draw_colored_polygon(edge, JOURNAL)
	paper.draw_colored_polygon(PackedVector2Array([edge[1], edge[2], edge[6], edge[7]]), KRAFT)
	paper.draw_colored_polygon(PackedVector2Array([edge[3], edge[4], Vector2(14, -8)]), TINT)
	paper.draw_polyline(edge, INK, 2.0, true)
	paper.draw_dashed_line(Vector2(-16, 9), Vector2(-5, -4), SOFT_INK, 1.8, 3)
	paper.draw_dashed_line(Vector2(-5, -4), Vector2(4, 5), SOFT_INK, 1.8, 3)
	paper.draw_dashed_line(Vector2(4, 5), Vector2(12, -1), SOFT_INK, 1.8, 3)
	for side in [-1, 1]:
		paper.draw_line(Vector2(12 - side * 4, -6), Vector2(12 + side * 4, 2), ACCENT, 2.6, true)


func _draw_glow(glow: Node2D) -> void:
	for radius in range(36, 11, -3):
		glow.draw_circle(Vector2.ZERO, radius, Color(GOLD, 0.085), true, -1, true)
	for p: Vector2 in [Vector2(-24, -15), Vector2(23, 12), Vector2(18, -22)]:
		glow.draw_line(p - Vector2(4, 0), p + Vector2(4, 0), GOLD, 1.6, true)
		glow.draw_line(p - Vector2(0, 5), p + Vector2(0, 5), PAPER, 1.6, true)


## 1. 在丧尸倒下处画带微光的道具。
## 2. 弹起后稍停，飞到手腕或左上角。
## 3. 抵达后通知场景启用道具。
func fly_pickup(origin: Vector2, is_watch: bool, arrived: Callable) -> void:
	# 步骤1：道具和微光一起移动。
	var drop := Node2D.new()
	drop.position = origin + Vector2(0, -36)
	drop.rotation_degrees = -16.0
	drop.draw.connect(_draw_glow.bind(drop))
	add_child(drop)
	if is_watch:
		drop.add_child(make_watch())
	else:
		var paper := Node2D.new()
		paper.draw.connect(_draw_paper.bind(paper))
		drop.add_child(paper)

	# 步骤2：弹到金币上方，避开伤害数字。
	var rest := origin + Vector2(-18, -151)
	var target := _player_pos + Vector2(14, -58) if is_watch else MAP_POS + MAP_SIZE * 0.5
	var duration := 0.44 if is_watch else 0.72
	var tw := drop.create_tween().set_trans(Tween.TRANS_QUAD)
	tw.tween_property(drop, "position", rest + Vector2(0, -35), 0.32).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(drop, "rotation_degrees", 9.0, 0.32)
	tw.tween_property(drop, "position", rest, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.36)
	tw.tween_property(drop, "position", target, duration).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(drop, "rotation", 0.0, duration)
	tw.parallel().tween_property(drop, "scale", Vector2.ONE * 0.32, duration).set_ease(Tween.EASE_IN)
	# 步骤3：移走掉落物并启用道具。
	tw.tween_callback(drop.queue_free)
	tw.tween_callback(arrived)


## 1. 把五枚徽章排在上下铆钉之间。
## 2. 让统计牌随数字变宽，右边保持对齐。
func _build_menu(icon: Texture2D) -> void:
	# 步骤1：整块贴纸都能点，再点一次取消。
	_menu.texture = STRAP_BG
	_menu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_menu.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_menu.size = STRAP_SIZE
	add_child(_menu)
	for i in TABS.size():
		var tab: String = TABS[i]
		var badge := Button.new()
		badge.position = Vector2(11, 26 + i * 84)
		badge.size = Vector2(80, 80)
		badge.focus_mode = Control.FOCUS_NONE
		badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		badge.toggle_mode = true
		badge.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		badge.add_theme_stylebox_override("hover", _style(Color(STICKER, 0.14), 0, 0, 14))
		var sticker := _style(STICKER, 0, 0, 14)
		sticker.border_color = INK
		sticker.set_border_width_all(3)
		badge.add_theme_stylebox_override("pressed", sticker)
		badge.add_theme_stylebox_override("hover_pressed", sticker)
		badge.pressed.connect(_open_card.bind(tab))
		_menu.add_child(badge)
		_badges.append(badge)
		var emblem := TextureRect.new()
		emblem.texture = BADGES[tab]
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.position = Vector2(13, 3)
		emblem.size = BADGE_SIZE
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(emblem)
		var caption := _label(badge, Rect2(0, 54, 80, 22), tab, 17, NOTE, true, TextRole.TITLE)
		caption.add_theme_color_override("font_outline_color", INK)
		caption.add_theme_constant_override("outline_size", 4)
		badge.toggled.connect(func(selected: bool):
			caption.add_theme_color_override("font_color", INK if selected else NOTE)
			caption.add_theme_constant_override("outline_size", 0 if selected else 4)
		)

	# 步骤2：统计牌显示随身绷带、废料零件和击杀数。
	var leather := _style(Color("#572e21"), 15, 6, 14)
	leather.set_border_width_all(2)
	leather.shadow_color = Color("#30130ca0")
	leather.shadow_size = 3
	leather.shadow_offset = Vector2(0, 2)
	_tag.add_theme_stylebox_override("panel", leather)
	_tag.custom_minimum_size = Vector2(0, 40)
	_tag.draw.connect(_draw_stitches)
	add_child(_tag)
	var row := _row(_tag)
	row.add_theme_constant_override("separation", 6)
	var bandage_icon := TextureRect.new()
	bandage_icon.texture = _icon_tex("skill_bandage.png") if _icon_tex("skill_bandage.png") != null else icon
	bandage_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bandage_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bandage_icon.custom_minimum_size = Vector2(24, 24)
	row.add_child(bandage_icon)
	row.add_child(_bandages)
	var parts_icon := TextureRect.new()
	parts_icon.texture = _icon_tex("parts_icon.png") if _icon_tex("parts_icon.png") != null else icon
	parts_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parts_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parts_icon.custom_minimum_size = Vector2(24, 24)
	row.add_child(parts_icon)
	row.add_child(_parts)
	var skull := Control.new()
	skull.custom_minimum_size = Vector2(32, 24)
	skull.draw.connect(_draw_skull.bind(skull))
	row.add_child(skull)
	row.add_child(_kills)
	for number: Label in [_bandages, _parts, _kills]:
		_format(number, 18, NOTE, TextRole.NUMBER)
		number.custom_minimum_size.x = 34
	_bandages.custom_minimum_size.x = 42
	_tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _draw_stitches() -> void:
	var thread := Color("#edc58cbb")
	var corner := Vector2(13, 5)
	var right := _tag.size.x - corner.x
	for y: float in [corner.y, _tag.size.y - corner.y]:
		_tag.draw_dashed_line(Vector2(corner.x, y), Vector2(right, y), thread, 1.3, 4.0)
	for x: float in [5.0, _tag.size.x - 5.0]:
		_tag.draw_dashed_line(Vector2(x, 13), Vector2(x, _tag.size.y - 13), thread, 1.3, 4.0)
	for i in 4:
		var center := Vector2(right if i in [0, 3] else corner.x, _tag.size.y - 13 if i < 2 else 13)
		var angle := i * PI / 2.0
		_tag.draw_arc(center, 8, angle + 0.35, angle + 1.22, 8, thread, 1.3, true)


func _draw_skull(skull: Control) -> void:
	var center := Vector2(21, skull.size.y * 0.5 - 2)
	skull.draw_line(Vector2(0, 4), Vector2(0, skull.size.y - 4), Color(BRASS, 0.65), 1.5)
	skull.draw_circle(center, 9, PAPER, true, -1, true)
	for x: int in [-4, 0, 4]:
		skull.draw_rect(Rect2(center + Vector2(x - 1.5, 6), Vector2(3, 5)), PAPER)
	for x: int in [-4, 4]:
		skull.draw_circle(center + Vector2(x, 1), 2.6, INK, true, -1, true)
	skull.draw_circle(center + Vector2(0, 5), 1.4, INK, true, -1, true)


func _paper_box(fill: Color, edge := INK, radius := 14) -> StyleBoxFlat:
	var box := _style(fill, 0, 0, radius)
	box.border_color = edge
	box.set_border_width_all(3)
	box.border_width_bottom = 5
	box.shadow_color = Color("#3d281f38")
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	return box


func _plate(parent: Control, rect: Rect2, fill := NOTE, edge := INK, radius := 14) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _paper_box(fill, edge, radius))
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func _paper_button(parent: Control, rect: Rect2, caption: String, action: Callable, fill: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_title(button)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_stylebox_override("normal", _paper_box(fill, INK, 12))
	button.add_theme_stylebox_override("hover", _paper_box(fill.lerp(Color("#ffca73"), 0.55), INK, 12))
	button.add_theme_stylebox_override("pressed", _paper_box(AMBER, INK, 12))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, INK)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _icon_tex(file: String) -> Texture2D:
	if file.is_empty() or not ResourceLoader.exists(ICON_DIR + file):
		return null
	return load(ICON_DIR + file) as Texture2D


## 1. 档案直接用文件名，装备和技能按名称查图。
## 2. 缺档案图时画纸签，有图时按比例放入。
func _add_icon(parent: Control, pos: Vector2, title: String, side: int, archive_file := "") -> void:
	# 步骤1：共用图标目录和文件检查。
	var file: String = archive_file if not archive_file.is_empty() else ICON_FILES.get(title, "")
	var texture := _icon_tex(file)
	# 步骤2：纸签不拦截卡片点击。
	if texture == null:
		if not archive_file.is_empty():
			var tag := _plate(parent, Rect2(pos + Vector2(4, 1), Vector2(20, 26)), KRAFT, INK, 2)
			_label(tag, Rect2(0, 0, 20, 26), "≡", 16, SOFT_INK, true)
		return
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.position = pos
	icon.size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)


func _label(parent: Control, rect: Rect2, caption: String, pixels: int, ink: Color,
		centered := false, role: TextRole = TextRole.BODY) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	_format(label, pixels, ink, role)
	label.position = rect.position
	label.size = rect.size
	label.text = caption
	parent.add_child(label)
	return label


func _meter(parent: Control, rect: Rect2) -> ProgressBar:
	var track := _plate(parent, rect, KRAFT, INK, 6)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var fill := _style(AMBER, 0, 0, 4)
	fill.set_border_width_all(0)
	bar.add_theme_stylebox_override("fill", fill)
	# 填色避开两侧和底部加厚的墨线。
	bar.position = Vector2(3, 3)
	bar.size = rect.size - Vector2(6, 8)
	track.add_child(bar)
	return bar


## 1. 画出胶带两端的撕口。
## 2. 按指定角度贴上胶带，再还原画笔。
func _draw_tape(surface: Control, center: Vector2, angle: float, tint: Color) -> void:
	# 步骤1：两边留出小锯齿。
	var tape := PackedVector2Array([
		Vector2(-35, -7), Vector2(35, -7), Vector2(32, -3), Vector2(35, 0),
		Vector2(33, 3), Vector2(35, 7), Vector2(-35, 7), Vector2(-33, 3),
		Vector2(-36, 0), Vector2(-33, -3),
	])
	# 步骤2：沿胶带四周勾一圈淡边。
	surface.draw_set_transform(center, angle)
	surface.draw_colored_polygon(tape, tint)
	tape.append(tape[0])
	surface.draw_polyline(tape, Color(SOFT_INK, 0.25), 1.0, true)
	surface.draw_set_transform(Vector2.ZERO, 0.0)


func _draw_popup() -> void:
	var cover := SUITCASE_BG if _tab == "装备" else NOTEBOOK_BG
	_popup.draw_texture_rect(cover, Rect2(Vector2.ZERO, _popup.size), false)


## 1. 使用素材自带的边框，标题栏可拖动。
## 2. 给各页留独立绘制区，窗口缩放时重新定位。
func _build_popup() -> void:
	# 步骤1：关闭按钮独立接收点击。
	_popup.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_popup.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_popup.draw.connect(_draw_popup)
	_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	_popup.hide()
	add_child(_popup)
	_header.position = Vector2(8, 8)
	_header.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_header.mouse_filter = Control.MOUSE_FILTER_STOP
	_header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_header.gui_input.connect(_drag_header)
	_popup.add_child(_header)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(_heading)
	_popup_close = Button.new()
	_popup_close.text = "×"
	_popup_close.focus_mode = Control.FOCUS_NONE
	_popup_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_popup_close.add_theme_font_override("font", NUM_FONT)
	_popup_close.add_theme_font_size_override("font_size", 24)
	for state: String in ["normal", "hover", "pressed"]:
		var disc := _style(INK if state == "normal" else BODY_INK, 0, 0, 17)
		disc.set_border_width_all(2)
		_popup_close.add_theme_stylebox_override(state, disc)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_popup_close.add_theme_color_override(state, NOTE)
	_popup_close.size = Vector2(34, 34)
	_popup_close.pressed.connect(_close_menu)
	_header.add_child(_popup_close)

	# 步骤2：内容区不拦截子按钮的点击。
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page_lines)
	_popup.add_child(_page)
	get_viewport().size_changed.connect(_fit_hud)
	_fit_hud()


## 1. 按下左键记住鼠标与窗角的距离。
## 2. 拖动时按视口坐标移动，松手停止。
func _drag_header(event: InputEvent) -> void:
	# 步骤1：只从标题栏开始拖动。
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_drag_offset = get_viewport().get_mouse_position() - _popup.position
	# 步骤2：鼠标移出标题栏也能继续拖动。
	elif event is InputEventMouseMotion and _dragging:
		_dragging = (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if _dragging:
			_move_popup(get_viewport().get_mouse_position() - _drag_offset)


func _move_popup(pos: Vector2) -> void:
	var bounds := Vector2(_menu.position.x - 12, get_viewport().get_visible_rect().size.y)
	var limit := bounds - _popup.size * _popup.scale
	_popup.position = pos.clamp(Vector2.ZERO, limit.max(Vector2.ZERO))


## 1. 挂带靠右居中，顶部让开统计牌。
## 2. 缩放弹窗，给挂带留出点击空间。
func _fit_hud() -> void:
	# 步骤1：上下各留出统计牌的高度。
	var screen := get_viewport().get_visible_rect().size
	_menu.scale = Vector2.ONE * clampf((screen.y - 124) / STRAP_SIZE.y, 0.1, 1.0)
	var strap := STRAP_SIZE * _menu.scale
	_menu.position = Vector2(screen.x - strap.x - 16, (screen.y - strap.y) * 0.5)
	# 步骤2：拖过的弹窗仍留在可见范围内。
	if _popup.visible:
		var ratio := Vector2(_menu.position.x - 12, screen.y) / _popup.size
		_popup.scale = Vector2.ONE * clampf(minf(ratio.x, ratio.y), 0.01, 1.0)
		_move_popup(_popup.position)


func set_player_screen_pos(pos: Vector2) -> void:
	_player_pos = pos


func set_supplies(bandages: int, max_bandages: int, parts: int) -> void:
	_bandages.text = "%d/%d" % [bandages, max_bandages]
	_parts.text = str(parts)
	_parts_count = parts


## 1. 记住当前穿戴、背包、属性、等级和制作回调。
## 2. 如果正在看装备，就原地刷新。
func set_equipment_state(equipped: Dictionary, bag: Array, stats: Dictionary, on_equip_cb: Callable) -> void:
	# 步骤1：属性和战斗共用同一份计算结果。
	_equipped = equipped
	_bag = bag
	_stats = stats
	_on_equip = on_equip_cb
	# 步骤2：保留选中格和弹窗位置。
	if _tab == "装备":
		_render()


## 1. 更新主角等级、经验、已解锁图纸以及拆解/制作回调。
func set_progression_state(level: int, exp_now: int, exp_need: int, blueprints: Array,
		on_salvage_cb: Callable, on_craft_cb: Callable) -> void:
	# 步骤1：与背包共用刷新节奏。
	_player_level = level
	_player_exp = exp_now
	_player_exp_need = exp_need
	_blueprints = blueprints
	_on_salvage = on_salvage_cb
	_on_craft = on_craft_cb
	if _tab == "装备":
		_render()


## 1. 保存天赋列表、当前选择和切换回调。
## 2. 如果正在看天赋，就立即刷新选中项。
func set_talent_state(current_id: String, talents: Array, on_select_cb: Callable) -> void:
	# 步骤1：天赋页和战斗共用同一份天赋表。
	_talent_id = current_id
	_talents = talents
	_on_select_talent = on_select_cb
	# 步骤2：只重画已经打开的天赋页。
	if _tab == "天赋":
		_render()


## 1. 保存只读档案列表，打开时刷新收集槽。
func set_archive_state(items: Array) -> void:
	# 步骤1：只重画已打开的档案页。
	_archives = items
	if _tab == "档案":
		_render()


## 1. 保存最新技能数据，供下次打开时读取。
## 2. 如果技能页已打开，就更新计时和进度。
func set_skills_state(items: Array) -> void:
	# 步骤1：读取战斗系统算好的技能状态。
	_skills = items
	# 步骤2：仅在技能数量变化时重新排版。
	if _tab == "技能":
		if _skill_times.size() != items.size():
			_render()
		else:
			_update_skill_times()


## 1. 显示就绪提示或剩余秒数。
## 2. 按已冷却比例填条，就绪时变青绿。
func _update_skill_times() -> void:
	for i in _skill_times.size():
		# 步骤1：剩余时间向上取整到十分之一秒。
		var skill: Dictionary = _skills[i]
		var is_ready: bool = skill.active
		var cd: float = skill.cd
		var remain: float = skill.remain
		_skill_times[i].text = "就绪 ✓" if is_ready else "%.1f 秒" % (ceilf(remain * 10.0) / 10.0)
		_skill_times[i].add_theme_color_override("font_color", READY_INK if is_ready else INK)
		# 步骤2：只改原有进度条的长度和颜色。
		var bar := _skill_bars[i]
		bar.value = 1.0 if is_ready else 1.0 - remain / cd
		var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = READY_FILL if is_ready else COOLDOWN_FILL


## 1. 同步物资统计牌、地图标题和章节页。
## 2. 随进度沿街道移动金色光点。
func update_stats(bandages: int, max_bandages: int, parts: int, kills: int, chapter: int, progress: int) -> void:
	# 步骤1：只在换章时刷新标题。
	set_supplies(bandages, max_bandages, parts)
	var need: int = _needs[chapter]
	_kills.text = str(kills)
	_chapter_progress = progress
	if _chapter != chapter:
		_chapter = chapter
		_map_name.text = "Ch%d  %s" % [chapter + 1, _titles[chapter]]
		_move_marker(0.0)
		if _tab == "章节":
			_render()
	elif _tab == "章节":
		_update_chapter_progress()

	# 步骤2：进度变化时移动地图上的光点。
	var count := "%d / %d" % [progress, need]
	if _map_count.text == count:
		return
	_map_count.text = count
	var distance := _route.get_baked_length() * clampf(float(progress) / need, 0.0, 1.0)
	if _travel:
		_travel.kill()
	_travel = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_travel.tween_method(_move_marker, _route.get_closest_offset(_marker.position), distance, 0.45)


func set_window_state(pinned: bool, borderless: bool) -> void:
	_pin.text = "已置顶" if pinned else "置顶"
	_border.text = "带边框" if borderless else "无边框"


## 1. 绑定按钮音效和左下角静音开关。
func set_audio_callbacks(on_click: Callable, on_toggle_mute: Callable) -> void:
	# 步骤1：由主场景统一管理声音播放。
	_on_ui_click = on_click
	_on_toggle_mute = on_toggle_mute


func _click_mute() -> void:
	if not _on_toggle_mute.is_valid():
		return
	var is_muted := bool(_on_toggle_mute.call())
	_mute.text = "已静音" if is_muted else "音效"
	if not is_muted and _on_ui_click.is_valid():
		_on_ui_click.call()


## 1. 进出角落时中断旧动画。
## 2. 靠近亮起，离开恢复淡色。
func _show_windows(inside: bool) -> void:
	# 步骤1：只在跨过边界时切换。
	if _in_corner == inside:
		return
	_in_corner = inside
	if _window_fade:
		_window_fade.kill()
	# 步骤2：按钮始终可点。
	_window_fade = create_tween().set_trans(Tween.TRANS_SINE)
	_window_fade.tween_property(_windows, "modulate:a", 1.0 if inside else CORNER_ALPHA, 0.2)


## 1. 旅行箱沿用原有提手和帆布标题。
## 2. 活页本标题和关闭钮避开铆钉及书签。
func _layout_popup() -> void:
	_heading.text = POPUP_TITLES[_tab]
	# 步骤1：右上角让开黄铜包角。
	if _tab == "装备":
		_popup.size = SUITCASE_SIZE
		_header.size = Vector2(_popup.size.x - 16, 100)
		_heading.position = Vector2(34, 68)
		_heading.size = Vector2(156, 30)
		_format(_heading, 20, INK, TextRole.TITLE)
		_popup_close.position = Vector2(642, 66)
		_page.position = Vector2(32, 80)
		_page.size = Vector2(652, 358)
	# 步骤2：铭牌中心在底图的 (235, 40)。
	else:
		_popup.size = NOTEBOOK_SIZE
		_header.size = Vector2(_popup.size.x - 16, 52)
		_heading.position = Vector2(72, 1)
		_heading.size = Vector2(184, 40)
		_format(_heading, 21, NOTE, TextRole.TITLE)
		_heading.add_theme_color_override("font_outline_color", Color("#113935"))
		_popup_close.position = Vector2(609, 9)
		_page.position = Vector2(72, 65)
		_page.size = Vector2(588, 270)
	_popup.queue_redraw()


## 1. 再点同一枚徽章就收起弹窗。
## 2. 切换页面时只点亮当前徽章。
## 3. 弹窗靠左居中，避开右侧主角。
func _open_card(tab: String) -> void:
	# 步骤1：挂带始终保留。
	if _tab == tab:
		_close_menu()
		return
	if _on_ui_click.is_valid():
		_on_ui_click.call()
	# 步骤2：按钮和弹窗共用同一个选中项。
	_dragging = false
	_tab = tab
	for i in _badges.size():
		_badges[i].button_pressed = TABS[i] == tab
	_layout_popup()
	_render()
	_popup.show()
	# 步骤3：按窗口实际大小定位。
	_fit_hud()
	var height := get_viewport().get_visible_rect().size.y
	_move_popup(Vector2(40, (height - _popup.size.y * _popup.scale.y) * 0.5))


## 1. 停止拖动和页面刷新，清除贴纸高亮。
func _close_menu() -> void:
	# 步骤1：关闭按钮和快捷键共用此处。
	if not _tab.is_empty() and _on_ui_click.is_valid():
		_on_ui_click.call()
	_dragging = false
	_tab = ""
	_popup.hide()
	for badge in _badges:
		badge.button_pressed = false


func _clear_children(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


## 1. 移除旧内容和控件引用，保留窗框位置。
## 2. 只创建当前入口的布局。
func _render() -> void:
	# 步骤1：移除上一页，避免旧按钮响应点击。
	_clear_children(_page)
	_bag_cells.clear()
	_comparison = null
	_skill_times.clear()
	_skill_bars.clear()
	_chapter_bar = null
	_page.queue_redraw()

	# 步骤2：只绘制已经打开的页面。
	match _tab:
		"装备":
			_render_equipment()
		"技能":
			_render_skills()
		"天赋":
			_render_talents()
		"章节":
			_render_chapters()
		"档案":
			_render_archive()


## 1. 左栏展示穿戴和九项实时属性。
## 2. 右栏排列八格背包，恢复选中格。
func _render_equipment() -> void:
	# 步骤1：穿戴槽下方用三行三列显示属性。
	# 底图缝线在窗内横坐标 315～328，左栏到 302。
	_label(_page, Rect2(202, 0, 68, 22), "已穿戴", 16, INK, true, TextRole.TITLE)
	var y := 32
	for slot: String in EquipSystem.SLOTS:
		_worn_card(y, slot, _equipped[slot])
		y += 69
	_label(_page, Rect2(0, 239, 80, 22), "实时属性", 16, INK, false, TextRole.TITLE)
	var lv_text := "Lv.%d  经验 %d/%d" % [_player_level, _player_exp, _player_exp_need]
	_label(_page, Rect2(84, 239, 186, 22), lv_text, 14, ACCENT, true, TextRole.NUMBER)
	var values := [
		["生命", "%d" % _stats.max_hp], ["攻击", "%d" % _stats.atk], ["防御", "%d" % _stats.def],
		["暴击", "%d%%" % _stats.crit], ["暴伤", "%d%%" % _stats.crit_dmg], ["攻速", "%.2fx" % _stats.atk_speed],
		["冷却", "%d%%" % _stats.cdr], ["吸血", "%d%%" % _stats.lifesteal], ["穿透", "%d" % _stats.pen],
	]
	for i in values.size():
		var rect := Rect2((i % 3) * 92, 264 + floori(i / 3.0) * 33, 86, 28)
		var cell := _plate(_page, rect, NOTE, INK, 10)
		_label(cell, Rect2(4, 0, 28, 26), values[i][0], 12, SOFT_INK, true)
		_label(cell, Rect2(32, 0, 50, 26), values[i][1], 15, ACCENT, true, TextRole.NUMBER)

	# 步骤2：装备被移出背包后，越界就选第一格。
	_label(_page, Rect2(BAG_X, 0, 42, 22), "背包", 16, INK, false, TextRole.TITLE)
	var count := "%d / %d" % [_bag.size(), EquipSystem.BAG_LIMIT]
	_label(_page, Rect2(BAG_X + 42, 0, 90, 22), count, 16, ACCENT, false, TextRole.NUMBER)
	var stride := BAG_SIDE + 8
	for i in EquipSystem.BAG_LIMIT:
		_bag_cell(i, Vector2(BAG_X + (i % 4) * stride, 32 + floori(i / 4.0) * stride))
	var has_bp := not _blueprints.is_empty()
	var comp_h := 108 if has_bp else 150
	_comparison = _plate(_page, Rect2(BAG_X, 206, BAG_WIDTH, comp_h))
	if not _bag.is_empty():
		_comparison.draw.connect(_draw_divider.bind(_comparison))
	if has_bp:
		_render_blueprint_bar(String(_blueprints[0]))
	_select_slot(_selected_slot if _selected_slot < _bag.size() else 0)


## 1. 属性超过三项时分成两行，保留完整数值。
func _item_summary(item: Dictionary) -> String:
	# 步骤1：沿用装备系统的属性名称和单位。
	var summary := EquipSystem.format_item_summary(item)
	var parts := summary.split("  ")
	if parts.size() > 3:
		return "  ".join(parts.slice(0, 2)) + "\n" + "  ".join(parts.slice(2))
	return summary


func _item_icon(parent: Control, pos: Vector2, item: Dictionary, side: int) -> void:
	var tint: Color = EquipSystem.COLORS[item.quality]
	var pad := _plate(parent, Rect2(pos, Vector2(side, side)), NOTE.lerp(tint, 0.48))
	_add_icon(pad, Vector2(4, 4), item.name, side - 8)


## 1. 空槽标明部位，已穿戴的槽画装备图标。
## 2. 写出装备名称、品质和实际加成。
func _worn_card(y: int, slot: String, item: Dictionary) -> void:
	# 步骤1：按当前穿戴状态画卡片。
	var card := _plate(_page, Rect2(0, y, 270, 64))
	var slot_name: String = EquipSystem.SLOTS[slot]
	if item.is_empty():
		var empty := _plate(card, Rect2(7, 7, 50, 50), JOURNAL, SOFT_INK)
		_label(empty, Rect2(0, 0, 50, 50), slot_name, 14, SOFT_INK, true)
		_label(card, Rect2(68, 0, 190, 64), "尚未穿戴", 14, SOFT_INK)
		return

	# 步骤2：为多条属性留出两行。
	_item_icon(card, Vector2(7, 7), item, 50)
	_label(card, Rect2(65, 3, 110, 21), item.name, 16, BODY_INK)
	var caption: String = "%s · %s" % [slot_name, EquipSystem.QUALITIES[item.quality]]
	_label(card, Rect2(178, 3, 85, 21), caption, 13, SOFT_INK, true)
	_label(card, Rect2(65, 24, 198, 35), _item_summary(item), 13, BODY_INK)


## 1. 画方格，空格只显示虚线。
## 2. 有装备时绑定格号并标明品质和部位。
func _bag_cell(index: int, pos: Vector2) -> void:
	# 步骤1：空格没有可选的装备。
	var rect := Rect2(pos, Vector2(BAG_SIDE, BAG_SIDE))
	if index >= _bag.size():
		var empty := Control.new()
		empty.position = pos
		empty.size = rect.size
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.draw.connect(_draw_empty_cell.bind(empty))
		_page.add_child(empty)
		return

	# 步骤2：用浅色底垫标品质，全名放在详情条。
	var item: Dictionary = _bag[index]
	var tint: Color = EquipSystem.COLORS[item.quality]
	var cell := _paper_button(_page, rect, "", _select_slot.bind(index), NOTE.lerp(tint, 0.29))
	cell.draw.connect(_draw_selection.bind(cell, index))
	_bag_cells.append(cell)
	_add_icon(cell, Vector2(13, 4), item.name, 52)
	var caption: String = "%s · %s" % [EquipSystem.SLOTS[item.slot], EquipSystem.QUALITIES[item.quality]]
	_label(cell, Rect2(2, 55, BAG_SIDE - 4, 19), caption, 12, BODY_INK, true)


func _draw_empty_cell(cell: Control) -> void:
	var end := BAG_SIDE - 2
	var corners := [Vector2(2, 2), Vector2(end, 2), Vector2(end, end), Vector2(2, end)]
	for i in 4:
		cell.draw_dashed_line(corners[i], corners[(i + 1) % 4], Color(SOFT_INK, 0.4), 1.6, 5.0)


func _draw_selection(cell: Button, index: int) -> void:
	if index == _selected_slot:
		var ring := _paper_box(Color.TRANSPARENT, AMBER, 15)
		ring.shadow_size = 0
		cell.draw_style_box(ring, Rect2(Vector2.ZERO, cell.size).grow(3))


## 1. 高亮选中格，空背包显示提示。
## 2. 展示新装备和同部位旧装备，按编号换装。
func _select_slot(index: int) -> void:
	# 步骤1：只更新格子描边和详情条。
	_selected_slot = index
	for cell in _bag_cells:
		cell.queue_redraw()
	_clear_children(_comparison)
	if _bag.is_empty():
		_label(_comparison, Rect2(Vector2.ZERO, _comparison.size), "背包空空\n翻开路边纸箱可搜刮装备与零件", 15, SOFT_INK, true)
		return

	# 步骤2：换装或拆解成功后由主场景回传最新状态。
	var item: Dictionary = _bag[index]
	var current: Dictionary = _equipped[item.slot]
	_item_icon(_comparison, Vector2(10, 6), item, 42)
	_label(_comparison, Rect2(60, 5, 118, 22), item.name, 16, BODY_INK)
	var title: String = "%s · %s" % [EquipSystem.SLOTS[item.slot], EquipSystem.QUALITIES[item.quality]]
	_label(_comparison, Rect2(60, 26, 118, 19), title, 13, SOFT_INK)
	if _on_salvage.is_valid():
		var salvage_gain := EquipSystem.salvage_value(item)
		var salvage_btn := _paper_button(_comparison, Rect2(180, 8, 74, 34), "拆 +%d" % salvage_gain, _on_salvage.bind(item.id), KRAFT)
		salvage_btn.add_theme_font_size_override("font_size", 14)
	_paper_button(_comparison, Rect2(260, 8, 68, 34), "换上", _on_equip.bind(item.id), Color("#f49a5d"))
	_label(_comparison, Rect2(12, 49, BAG_WIDTH - 24, 24), _item_summary(item), 13, BODY_INK)
	var worn := "当前 · 空槽"
	if not current.is_empty():
		worn = "当前 · %s  %s" % [EquipSystem.QUALITIES[current.quality], current.name]
	_label(_comparison, Rect2(12, 76, BAG_WIDTH - 24, 24), worn, 13, SOFT_INK)


## 1. 展示当前已解锁的剧情图纸、所需零件和一键制作按钮。
func _render_blueprint_bar(bp_id: String) -> void:
	# 步骤1：已持有破盾武器时显示绿色完成标记。
	if not EquipSystem.BLUEPRINTS.has(bp_id):
		return
	var bp: Dictionary = EquipSystem.BLUEPRINTS[bp_id]
	var bar := _plate(_page, Rect2(BAG_X, 318, BAG_WIDTH, 42), TINT.lerp(NOTE, 0.55), INK, 12)
	_add_icon(bar, Vector2(8, 5), "图纸", 32)
	var cost := int(bp.cost_parts)
	var owned := EquipSystem.owns_blueprint_item(bp_id, _equipped, _bag)
	var info := "%s · %d零件" % [bp.name, cost]
	_label(bar, Rect2(44, 0, 198, 42), info, 15, INK, false, TextRole.TITLE)
	if owned:
		var done := _label(bar, Rect2(246, 7, 82, 28), "已持有 ✓", 14, READY_INK, true, TextRole.TITLE)
		done.add_theme_stylebox_override("normal", _style(Color(READY_FILL, 0.25), 0, 0, 10))
	else:
		var can_craft := _parts_count >= cost
		var btn := _paper_button(bar, Rect2(246, 5, 82, 32), "制作" if can_craft else "缺零件",
			_on_craft.bind(bp_id) if _on_craft.is_valid() else func(): pass,
			Color("#f49a5d") if can_craft else KRAFT)
		btn.disabled = not can_craft
		btn.add_theme_font_size_override("font_size", 14)


func _draw_divider(panel: Panel) -> void:
	panel.draw_dashed_line(Vector2(12, 74), Vector2(panel.size.x - 12, 74), Color(SOFT_INK, 0.55), 1.5, 5.0)


## 1. 技能按行分隔，天赋和档案按两列分隔。
## 2. 档案下方单独留出旧物与故事的位置。
func _draw_page_lines() -> void:
	# 步骤1：虚线直接画在纸上。
	var line := Color(BODY_INK, 0.30)
	match _tab:
		"技能":
			for y: int in [90, 180]:
				_page.draw_dashed_line(Vector2(0, y), Vector2(_page.size.x, y), line, 1.5, 5.0)
		"天赋":
			_page.draw_dashed_line(Vector2(294, 4), Vector2(294, 266), line, 1.4, 5.0)
			_page.draw_dashed_line(Vector2(0, 135), Vector2(588, 135), line, 1.4, 5.0)
		"档案":
			# 步骤2：旧物横跨两列。
			_page.draw_dashed_line(Vector2(294, 4), Vector2(294, 163), line, 1.4, 5.0)
			_page.draw_dashed_line(Vector2(0, 173), Vector2(588, 173), line, 1.4, 5.0)


## 1. 每行左侧摆技能图标，中间写名称和效果。
## 2. 右侧保留计时和进度控件，供冷却刷新。
func _render_skills() -> void:
	for i in _skills.size():
		# 步骤1：每行高九十像素，图标垂直居中。
		var skill: Dictionary = _skills[i]
		var y := i * 90
		_add_icon(_page, Vector2(4, y + 13), skill.name, 64)
		_label(_page, Rect2(84, y + 12, 322, 31), skill.name, 23, INK, false, TextRole.TITLE)
		_label(_page, Rect2(84, y + 44, 326, 34), skill.desc, 16, BODY_INK)
		# 步骤2：计时文字与进度条居中对齐。
		_skill_times.append(_label(_page, Rect2(420, y + 12, 164, 32), "", 20, INK, true, TextRole.NUMBER))
		_skill_bars.append(_meter(_page, Rect2(420, y + 50, 164, 21)))
	_update_skill_times()


## 1. 按天赋表的顺序列出属性和单位。
func _talent_summary(bonus: Dictionary) -> String:
	# 步骤1：沿用装备属性名称，穿透按点数显示。
	var parts := PackedStringArray()
	for key in bonus:
		var stat_key: String = "hp" if key == "max_hp" else key
		var title: String = EquipSystem.BASE_NAMES.get(stat_key, EquipSystem.AFFIX_NAMES.get(stat_key))
		var percent: bool = EquipSystem.AFFIX_NAMES.has(stat_key) and stat_key != "pen"
		parts.append("%s+%d%s" % [title, bonus[key], "%" if percent else ""])
	return "  ".join(parts)


## 1. 用浅色底标出可以点击的区域。
## 2. 选中的天赋和档案使用暖黄色。
func _note_button(rect: Rect2, action: Callable) -> Button:
	# 步骤1：文字和图标交给各页摆放。
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _style(Color(NOTE, 0.48), 0, 0, 10))
	button.add_theme_stylebox_override("hover", _style(NOTE, 0, 0, 10))
	# 步骤2：选中后保留底色。
	for state: String in ["pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _style(STICKER, 0, 0, 10))
	button.pressed.connect(action)
	_page.add_child(button)
	return button


## 1. 每条路线写明效果和加成，右侧标记选择状态。
## 2. 未选路线整块可点，沿用原切换动作。
func _render_talents() -> void:
	for i in _talents.size():
		# 步骤1：两列各放两条路线。
		var talent: Dictionary = _talents[i]
		var selected: bool = talent.id == _talent_id
		var accent: Color = TALENT_COLORS[talent.id]
		var rect := Rect2(3 + i % 2 * 302, 6 + floori(i / 2.0) * 136, 280, 122)
		var button := _note_button(rect, _on_select_talent.bind(talent.id))
		_label(button, Rect2(16, 9, 148, 33), talent.name, 22, INK, false, TextRole.TITLE)
		_label(button, Rect2(16, 45, 250, 27), talent.desc, 17, BODY_INK)
		_label(button, Rect2(16, 78, 254, 29), _talent_summary(talent.bonus), 15, ACCENT, false, TextRole.NUMBER)
		# 步骤2：选中后不能重复选择。
		button.disabled = selected
		var mark := _label(button, Rect2(184, 11, 80, 28), "已选 ✓" if selected else "选择", 16, NOTE, true, TextRole.TITLE)
		mark.add_theme_stylebox_override("normal", _style(READY_INK if selected else accent.darkened(0.25), 0, 0, 12))
		mark.add_theme_color_override("font_outline_color", Color(INK, 0.5))


## 1. 每行串起四个章节节点。
## 2. 当前章节保留进度条，具体数字只写在地图上。
func _render_chapters() -> void:
	for i in _titles.size():
		# 步骤1：用浅黄色标记当前站点。
		var active := i == _chapter
		var reached := i <= _chapter
		var ink := INK if reached else SOFT_INK
		var stop := Panel.new()
		stop.position = Vector2(2 + i % 4 * 147, 3 + floori(i / 4.0) * 135)
		stop.size = Vector2(142, 128)
		stop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if active:
			stop.add_theme_stylebox_override("panel", _style(Color(STICKER, 0.68)))
		else:
			stop.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		stop.draw.connect(_draw_waypoint.bind(stop, i))
		_page.add_child(stop)
		_label(stop, Rect2(51, 9, 40, 32), "%02d" % (i + 1), 17, ink, true, TextRole.NUMBER)
		_label(stop, Rect2(0, 46, 142, 29), _titles[i], 16, ink, true, TextRole.TITLE)
		# 步骤2：换章时重新标记已完成和未抵达的站点。
		if active:
			_label(stop, Rect2(0, 75, 142, 24), "进行中", 15, ACCENT, true)
			_chapter_bar = _meter(stop, Rect2(15, 102, 112, 15))
			_update_chapter_progress()
		elif reached:
			_label(stop, Rect2(0, 79, 142, 25), "已完成 ✓", 15, READY_INK, true)
		else:
			_label(stop, Rect2(0, 75, 142, 23), "未抵达", 15, SOFT_INK, true)
			_label(stop, Rect2(0, 98, 142, 23), "%d 击杀" % _needs[i], 14, SOFT_INK, true, TextRole.NUMBER)


func _draw_waypoint(stop: Panel, index: int) -> void:
	var start := 10 if index % 4 == 0 else -3
	var end_x := 132 if index % 4 == 3 else 144
	stop.draw_dashed_line(Vector2(start, 25), Vector2(end_x, 25), Color(SOFT_INK, 0.7), 1.5, 5.0)
	var active := index == _chapter
	stop.draw_circle(Vector2(71, 25), 16, Color("#ffc487") if active else KRAFT, true, -1.0, true)
	stop.draw_arc(Vector2(71, 25), 16, 0, TAU, 40, ACCENT if active else SOFT_INK, 2.0, true)


func _update_chapter_progress() -> void:
	var need: int = _needs[_chapter]
	_chapter_bar.value = float(_chapter_progress) / need


## 1. 直接在纸面上分两列写六段纪事。
## 2. 下方保留三个旧物位置，点击后显示故事。
## 3. 拾取新档案时保留正在读的故事。
func _render_archive() -> void:
	# 步骤1：每段两行，编号和标题放在一起。
	for i in ARCHIVE.size():
		var stage: Array = ARCHIVE[i]
		var x := 12 + i % 2 * 302
		var y := floori(i / 2.0) * 56
		_label(_page, Rect2(x, y, 260, 27), "%02d   %s" % [i + 1, stage[0]], 18, INK, false, TextRole.TITLE)
		_label(_page, Rect2(x, y + 26, 260, 25), stage[1], 15, BODY_INK)

	# 步骤2：只给已发现的旧物绑定阅读动作。
	var story := _label(_page, Rect2(0, 228, 588, 42), "", 16, INK, true)
	var group := ButtonGroup.new()
	var found := 0
	for i in _archives.size():
		var item: Dictionary = _archives[i]
		var rect := Rect2(2 + i * 198, 182, 188, 44)
		if not item.collected:
			var empty := _label(_page, rect, "未发现", 15, SOFT_INK, true)
			var empty_box := _style(Color(KRAFT, 0.56), 0, 0, 10)
			empty_box.border_color = Color(SOFT_INK, 0.55)
			empty.add_theme_stylebox_override("normal", empty_box)
			continue
		found += 1
		var card := _note_button(rect, _read_archive.bind(item, story))
		card.toggle_mode = true
		card.button_group = group
		_add_icon(card, Vector2(12, 5), item.title, 34, item.icon_file)
		_label(card, Rect2(48, 0, 130, 44), item.title, 17, BODY_INK, true)
		# 步骤3：重新选中正在读的旧物。
		if item.id == _selected_archive:
			card.set_pressed_no_signal(true)
			story.text = item.story
	if story.text.is_empty():
		story.text = "%s  ·  已发现 %d / %d" % [_titles[0], found, _archives.size()]


## 1. 记下点开的档案，在原处展开一行故事。
func _read_archive(item: Dictionary, story: Label) -> void:
	# 步骤1：切换旧物时直接换掉上一行。
	_selected_archive = item.id
	story.text = item.story


## 1. 居中贴上一张暖米黄纸条。
## 2. 上排放名字和预警，下排画橘红血条。
func _build_boss_bar() -> void:
	# 步骤1：沿用手账的墨线、纸色和胶带。
	_boss_bar.hide()
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_theme_stylebox_override("panel", _paper_box(JOURNAL))
	_boss_bar.size = Vector2(376, 58)
	add_child(_boss_bar)
	_boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar.position = Vector2((get_viewport().get_visible_rect().size.x - _boss_bar.size.x) * 0.5, 14)
	_boss_bar.draw.connect(_draw_tape.bind(_boss_bar, Vector2(14, 6), -0.35, Color("#e5b962cc")))
	# 步骤2：两个标题各占一侧，不压住血条。
	_boss_name = _label(_boss_bar, Rect2(29, 4, 172, 27), "", 18, INK, false, TextRole.TITLE)
	_boss_hint = _label(_boss_bar, Rect2(201, 5, 157, 26), "", 16, ACCENT)
	_boss_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_boss_meter = _meter(_boss_bar, Rect2(16, 33, 344, 15))
	var fill := _boss_meter.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Color("#ee6635")


## 1. 显示本次名字和血量，把字幕移到纸条下。
func show_boss_bar(boss_name: String, hp: int, max_hp: int) -> void:
	# 步骤1：清掉上次蓄力提示再显示。
	_boss_name.text = boss_name
	update_boss_bar(hp, max_hp, "")
	_banner.position.y = 82
	_boss_bar.show()


## 1. 按当前血量填色，只在蓄力时显示提示。
func update_boss_bar(hp: int, max_hp: int, skill_hint: String) -> void:
	# 步骤1：沿用手账进度条的零到一比例。
	_boss_meter.value = float(hp) / max_hp
	_boss_hint.text = skill_hint
	_boss_hint.visible = not skill_hint.is_empty()


## 1. 收起整张纸条，恢复原来的字幕高度。
func hide_boss_bar() -> void:
	# 步骤1：让击倒字幕在原位置出现。
	_boss_bar.hide()
	_banner.position.y = 62


func show_chapter_banner(index: int) -> void:
	show_banner("第%d章  ·  %s" % [index + 1, _titles[index]], 24)


## 1. 替换章节或拾取提示并居中。
## 2. 共显示 2.8 秒，结束后隐藏。
func show_banner(message: String, pixels := 18) -> void:
	# 步骤1：连续换章时只留最新一条。
	if _fade:
		_fade.kill()
	_format(_banner, pixels, INK, TextRole.TITLE)
	_banner.text = message
	_banner.reset_size()
	_banner.position.x = roundf((1280.0 - _banner.size.x) * 0.5)
	_banner.modulate.a = 0.0
	_banner.show()
	# 步骤2：淡入、停留、淡出。
	_fade = create_tween().set_trans(Tween.TRANS_SINE)
	_fade.tween_property(_banner, "modulate:a", 1.0, 0.4)
	_fade.tween_interval(1.8)
	_fade.tween_property(_banner, "modulate:a", 0.0, 0.6)
	_fade.tween_callback(_banner.hide)


func _over_controls(pos: Vector2) -> bool:
	if _windows.visible and _windows.get_global_rect().has_point(pos):
		return true
	if _popup.visible and (_dragging or Rect2(_popup.position, _popup.size * _popup.scale).has_point(pos)):
		return true
	return _menu.get_global_rect().has_point(pos) or _tag.get_global_rect().has_point(pos)


func is_over_player() -> bool:
	return PLAYER_ZONE.has_point(get_viewport().get_mouse_position() - _player_pos)


func is_pointer_over_ui() -> bool:
	return _over_controls(get_viewport().get_mouse_position())


## 1. 靠近左下角时亮起窗口按钮。
## 2. 按 Esc 或点空白处关闭弹窗。
func _input(event: InputEvent) -> void:
	# 步骤1：悬停主角仍只影响血条。
	if event is InputEventMouseMotion:
		_show_windows(_windows.get_global_rect().grow(40).has_point(event.position))
		return
	# 步骤2：挂带和弹窗内的点击交给控件。
	if not _popup.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not _over_controls(event.position):
			_close_menu()
			get_viewport().set_input_as_handled()
