# 需求编号：未提供【桌边末日】五类独立弹窗
# 功能：从右键轮盘查看装备、技能、天赋、章节和档案。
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
const CORNER_ALPHA := 0.28
const BUBBLE_SIZE := Vector2(54, 54)
const WHEEL_RADIUS := 77.0
const TABS := ["装备", "技能", "天赋", "章节", "档案"]
const POPUP_SIZES := {
	"装备": Vector2(676, 472), "技能": Vector2(558, 322), "天赋": Vector2(520, 384),
	"章节": Vector2(500, 348), "档案": Vector2(480, 358),
}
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
const INK := Color("#3d281f")
const SOFT_INK := Color("#70523c")
const VERMILION := Color("#c85d3c")
const AMBER := Color("#e5a33a")
const GREEN_INK := Color("#316641")
const QUALITY_INKS := [
	Color("#6c5848"), Color("#306f43"), Color("#356698"), Color("#73479c"), Color("#995413"),
]
const ICON_DIR := "res://UI/Assets/UI/Icons/"
const ICON_FILES := {
	"带钉棒球棍": "weapon_bat.png", "锈铁管": "weapon_pipe.png",
	"消防斧": "weapon_axe.png", "旧菜刀": "weapon_cleaver.png", "拆箱撬棍": "weapon_crowbar.png",
	"军绿外套": "armor_jacket.png", "帆布背心": "armor_vest.png",
	"破旧风衣": "armor_coat.png", "补丁夹克": "armor_patch.png",
	"裂屏指南针": "acc_compass.png", "铜口哨": "acc_whistle.png",
	"旧徽章": "acc_badge.png", "褪色腕带": "acc_wristband.png",
	"回旋重挥": "skill_heavy_swing.png", "救急包扎": "skill_bandage.png", "铁管飞掷": "skill_toss_pipe.png",
}
const BAG_SIDE := 78
const ARCHIVE := [
	["病毒初期", "街区传出第一例感染。"],
	["城市失控", "疏散车队困在路口。"],
	["废弃城区", "空商场里只剩广播声。"],
	["污染区域", "公园的树叶染上暗斑。"],
	["实验区域", "封锁门后传来警报声。"],
	["病毒源头", "地下记录指向最初的样本。"],
]

# 圆形按钮只响应圆内的点击。
class Bubble extends Button:
	var zoom: Tween

	func _has_point(point: Vector2) -> bool:
		return point.distance_to(size * 0.5) <= size.x * 0.5

	func highlight(active: bool) -> void:
		if zoom:
			zoom.kill()
		zoom = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		zoom.tween_property(self, "scale", Vector2.ONE * (1.1 if active else 1.0), 0.13)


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
var _menu := Control.new()
var _bubbles: Array[Bubble] = []
var _tag := PanelContainer.new()
var _coins := Label.new()
var _summary := Label.new()
var _open := false
var _pop: Tween
var _windows := HBoxContainer.new()
var _pin: Button
var _border: Button
var _in_corner := false
var _window_fade: Tween
var _popup := Panel.new()
var _header := Panel.new()
var _heading := Label.new()
var _page := Control.new()
var _tab := ""
var _dragging := false
var _drag_offset := Vector2.ZERO
var _chapter_progress := 0
var _chapter_count: Label
var _chapter_bar: ProgressBar
var _equipped: Dictionary
var _bag: Array
var _stats: Dictionary
var _on_equip: Callable
var _selected_slot := 0
var _bag_cells: Array[Button] = []
var _comparison: Panel
var _talent_id := ""
var _talents: Array = []
var _on_select_talent: Callable
var _skills: Array = []
var _skill_times: Array[Label] = []
var _skill_bars: Array[ProgressBar] = []
var _banner := Label.new()
var _fade: Tween


## 1. 读取章节，准备隐藏的地图。
## 1.1. 在地图右侧预留居中的大叔血条。
## 2. 准备轮盘、弹窗和字幕。
## 3. 在右下角绑定菜单和窗口按钮。
func setup(titles: Array, needs: Array, icon: Texture2D, pin: Callable, border: Callable) -> void:
	# 步骤1：开局不显示进度。
	_titles = titles
	_needs = needs
	_build_map()
	# 步骤1.1：平时整张纸条都隐藏。
	_build_boss_bar()

	# 步骤2：轮盘与主角位置相互独立。
	_build_menu(icon)
	_build_popup()
	_banner.position = Vector2(0, 62)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_stylebox_override("normal", _style(BASE, 24, 8, 20))
	add_child(_banner)
	_banner.hide()

	# 步骤3：鼠标离开时仍能看见淡色入口。
	_windows.add_theme_constant_override("separation", 6)
	_windows.modulate.a = CORNER_ALPHA
	add_child(_windows)
	_button(_windows, "菜单", _open_corner_menu, 62)
	_pin = _button(_windows, "置顶", pin, 68)
	_border = _button(_windows, "无边框", border, 78)
	_windows.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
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


func _button(parent: Node, caption: String, action: Callable, width: int, round_button := false) -> Button:
	var button := Bubble.new() if round_button else Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = BUBBLE_SIZE if round_button else Vector2(width, 34)
	button.add_theme_font_size_override("font_size", 15 if round_button else 16)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_hover_pressed_color", GOLD)
	var radius := 27 if round_button else 14
	var normal := _style(BASE, 0, 0, radius)
	var hover := _style(Color("#59402b"), 0, 0, radius)
	hover.border_color = GOLD
	var selected := _style(Color("#704827"), 0, 0, radius)
	selected.border_color = GOLD
	for box: StyleBoxFlat in [normal, hover, selected]:
		box.shadow_color = Color("#170e0b66")
		box.shadow_offset = Vector2(0, 2)
		box.shadow_size = 3
		if round_button:
			box.content_margin_top = 17
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _format(label: Label, pixels: int, color: Color) -> void:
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
	var frame := _style(BASE, 0, 0, 12)
	frame.shadow_size = 4
	frame.shadow_offset = Vector2(0, 2)
	frame.shadow_color = Color("#170e0b55")
	_map.add_theme_stylebox_override("panel", frame)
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
	_format(_map_name, 15, PAPER)
	_format(_map_count, 14, GOLD)
	for label: Label in [_map_name, _map_count]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map.add_child(label)
	_marker.draw.connect(func():
		_marker.draw_circle(Vector2.ZERO, 10, Color(GOLD, 0.12), true, -1, true)
		_marker.draw_circle(Vector2.ZERO, 6, Color(GOLD, 0.32), true, -1, true)
		_marker.draw_circle(Vector2.ZERO, 3.5, GOLD, true, -1, true)
		_marker.draw_circle(Vector2.ZERO, 1.7, PAPER, true, -1, true)
	)
	_map.add_child(_marker)


func _draw_street(street: Node2D) -> void:
	for i in range(1, _route.point_count):
		var a := _route.get_point_position(i - 1)
		var b := _route.get_point_position(i)
		street.draw_dashed_line(a, b, BRASS, 1.5, 4.0, true, true)
	for i in [0, 2, 4, 6]:
		var p := _route.get_point_position(i)
		street.draw_circle(p, 3.5, BRASS, true, -1, true)
		street.draw_circle(p, 2.0, Color("#35251d"), true, -1, true)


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
	watch.draw_rect(Rect2(-7, -20, 14, 40), Color("#36211b"))
	watch.draw_rect(Rect2(-5, -19, 10, 38), Color("#985536"))
	for y in [-16, 16]:
		watch.draw_line(Vector2(-5, y), Vector2(5, y), BRASS, 2)
	watch.draw_rect(Rect2(11, -4, 3, 7), BRASS)
	watch.draw_style_box(_style(Color("#221814"), 0, 0, 6), Rect2(-12, -12, 24, 24))
	watch.draw_arc(Vector2.ZERO, 9, -2.8, 1.4, 28, Color(BRASS, 0.65), 1.4, true)
	watch.draw_polyline(PackedVector2Array([Vector2(-8, 1), Vector2(-4, 1), Vector2(-2, -5),
			Vector2(1, 5), Vector2(4, 0), Vector2(8, 0)]), GOLD, 2.0, true)


func _draw_paper(paper: Node2D) -> void:
	var edge := PackedVector2Array([Vector2(-20, -12), Vector2(-6, -17), Vector2(6, -12),
			Vector2(15, -15), Vector2(21, -9), Vector2(21, 12), Vector2(6, 17),
			Vector2(-6, 12), Vector2(-20, 17), Vector2(-20, -12)])
	paper.draw_colored_polygon(edge, PAPER)
	paper.draw_colored_polygon(PackedVector2Array([edge[1], edge[2], edge[6], edge[7]]), Color("#d7b888"))
	paper.draw_colored_polygon(PackedVector2Array([edge[3], edge[4], Vector2(14, -8)]), BRASS)
	paper.draw_polyline(edge, Color("#64442d"), 1.6, true)
	paper.draw_dashed_line(Vector2(-16, 9), Vector2(-5, -4), BASE, 1.8, 3)
	paper.draw_dashed_line(Vector2(-5, -4), Vector2(4, 5), BASE, 1.8, 3)
	paper.draw_dashed_line(Vector2(4, 5), Vector2(12, -1), BASE, 1.8, 3)
	for side in [-1, 1]:
		paper.draw_line(Vector2(12 - side * 4, -6), Vector2(12 + side * 4, 2), Color("#b63926"), 2.6, true)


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


## 1. 等角排好五个按钮，中间留出关闭键。
## 2. 在轮盘上方居中显示统计签条。
func _build_menu(icon: Texture2D) -> void:
	# 步骤1：围绕点击处弹出，悬停只放大单颗。
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.draw.connect(_draw_ring)
	var close := _button(_menu, "×", _close_menu, 34)
	close.position = Vector2(-17, -17)
	close.add_theme_font_size_override("font_size", 21)
	_menu.hide()
	add_child(_menu)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab: String = TABS[i]
		var bubble := _button(_menu, tab, _open_card.bind(tab), 54, true) as Bubble
		bubble.size = BUBBLE_SIZE
		bubble.pivot_offset = BUBBLE_SIZE * 0.5
		bubble.position = Vector2.UP.rotated(TAU * i / TABS.size()) * WHEEL_RADIUS - bubble.pivot_offset
		bubble.toggle_mode = true
		bubble.button_group = group
		bubble.draw.connect(_draw_symbol.bind(bubble, tab))
		bubble.mouse_entered.connect(bubble.highlight.bind(true))
		bubble.mouse_exited.connect(bubble.highlight.bind(false))
		_bubbles.append(bubble)

	# 步骤2：金币和进度变长时仍保持居中。
	var center := CenterContainer.new()
	center.position = Vector2(-200, -154)
	center.size = Vector2(400, 40)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(center)
	_tag.add_theme_stylebox_override("panel", _style(BASE, 13, 3, 16))
	center.add_child(_tag)
	var row := _row(_tag)
	row.add_theme_constant_override("separation", 5)
	var coin := TextureRect.new()
	coin.texture = icon
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Vector2(25, 24)
	row.add_child(coin)
	_format(_coins, 16, GOLD)
	row.add_child(_coins)
	_format(_summary, 15, PAPER)
	row.add_child(_summary)


func _draw_ring() -> void:
	_menu.draw_circle(Vector2.ZERO, WHEEL_RADIUS, Color("#30191244"))
	_menu.draw_arc(Vector2.ZERO, WHEEL_RADIUS, 0, TAU, 96, BRASS, 1.5, true)


# 用黄铜细线画出剑、闪电、星、地图和档案夹。
func _draw_symbol(button: Button, tab: String) -> void:
	var ink := GOLD if button.button_pressed or button.is_hovered() else BRASS
	var lines: Array
	match tab:
		"装备":
			lines = [[21,22,25,18,32,11,35,10,34,14,27,21], [22,16,29,23], [20,21,23,24]]
		"技能":
			lines = [[29,9,21,18,27,18,25,24,34,14,28,14,29,9]]
		"天赋":
			lines = [[27,9,29,15,35,17,29,19,27,25,25,19,19,17,25,15,27,9]]
		"章节":
			lines = [[19,12,24,10,30,13,35,11,35,22,30,24,24,21,19,23,19,12], [24,10,24,21], [30,13,30,24]]
		"档案":
			lines = [[19,11,25,11,27,13,35,13,35,23,19,23,19,11], [19,16,35,16]]
	for line: Array in lines:
		var points := PackedVector2Array()
		for i in range(0, line.size(), 2):
			points.append(Vector2(line[i], line[i + 1]))
		button.draw_polyline(points, ink, 1.6, true)


func _paper_box(fill: Color, edge := INK, radius := 8, stroke := 2) -> StyleBoxFlat:
	var box := _style(fill, 0, 0, radius)
	box.border_color = edge
	box.set_border_width_all(stroke)
	box.shadow_color = Color("#60381d33")
	box.shadow_size = 2
	box.shadow_offset = Vector2(0, 2)
	return box


func _plate(parent: Control, rect: Rect2, fill := NOTE, edge := INK, radius := 8, stroke := 2) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _paper_box(fill, edge, radius, stroke))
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
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_stylebox_override("normal", _paper_box(fill))
	button.add_theme_stylebox_override("hover", _paper_box(fill.lerp(Color("#ffca73"), 0.55), INK, 8, 3))
	button.add_theme_stylebox_override("pressed", _paper_box(AMBER, INK, 8, 3))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, INK)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _icon_tex(file: String) -> Texture2D:
	if file.is_empty() or not ResourceLoader.exists(ICON_DIR + file):
		return null
	return load(ICON_DIR + file) as Texture2D


func _add_icon(parent: Control, pos: Vector2, title: String, side: int) -> void:
	var file: String = ICON_FILES.get(title, "")
	var texture := _icon_tex(file)
	if texture == null:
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


func _label(parent: Control, rect: Rect2, caption: String, pixels: int, ink: Color, centered := false) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	_format(label, pixels, ink)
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
	bar.position = Vector2(2, 2)
	bar.size = rect.size - Vector2(4, 4)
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


## 1. 标题两侧贴纸胶带，下方画横线。
## 2. 在右下角空白处印一枚猫爪。
func _draw_journal() -> void:
	# 步骤1：右边留出关闭按钮。
	var width := _popup.size.x
	var tape := Color("#fffdf0cf")
	_draw_tape(_popup, Vector2(59, 15), -0.14, tape)
	_draw_tape(_popup, Vector2(width - 96, 15), 0.12, tape)
	_popup.draw_line(Vector2(17, 49), Vector2(width - 17, 49), Color(SOFT_INK, 0.4), 1.5, true)
	# 步骤2：爪印不盖住卡片。
	var paw := Color(INK, 0.13)
	_popup.draw_set_transform(_popup.size - Vector2(25, 13), 0.32)
	_popup.draw_circle(Vector2(0, 2), 4.0, paw, true, -1.0, true)
	for toe: Vector2 in [Vector2(-7, -1), Vector2(-3, -6), Vector2(3, -6), Vector2(7, -1)]:
		_popup.draw_circle(toe, 2.1, paw, true, -1.0, true)
	_popup.draw_set_transform(Vector2.ZERO, 0.0)


## 1. 准备带阴影的窗框和可拖动的标题栏。
## 2. 给各页留独立绘制区，窗口缩放时重新定位。
func _build_popup() -> void:
	# 步骤1：关闭按钮独立接收点击。
	var frame := _paper_box(JOURNAL, INK, 14, 3)
	frame.shadow_color = Color("#4c281b66")
	frame.shadow_size = 9
	frame.shadow_offset = Vector2(1, 5)
	_popup.add_theme_stylebox_override("panel", frame)
	_popup.draw.connect(_draw_journal)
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
	_format(_heading, 20, INK)
	_header.add_child(_heading)
	var close := _paper_button(_header, Rect2(0, 0, 34, 34), "×", _close_menu, Color("#f3bd92"))
	close.add_theme_font_size_override("font_size", 22)
	close.custom_minimum_size = Vector2(34, 34)
	close.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 4)

	# 步骤2：内容区不拦截子按钮的点击。
	_page.position = Vector2(18, 58)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.add_child(_page)
	get_viewport().size_changed.connect(_fit_popup)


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
	var limit := get_viewport().get_visible_rect().size - _popup.size * _popup.scale
	_popup.position = pos.clamp(Vector2.ZERO, limit.max(Vector2.ZERO))


func _fit_popup() -> void:
	if _popup.visible:
		var ratio := get_viewport().get_visible_rect().size / _popup.size
		_popup.scale = Vector2.ONE * minf(1.0, minf(ratio.x, ratio.y))
		_move_popup(_popup.position)


func set_player_screen_pos(pos: Vector2) -> void:
	_player_pos = pos


func set_coins(value: int) -> void:
	_coins.text = str(value)


## 1. 记住当前穿戴、背包、属性和换装动作。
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


## 1. 保存天赋列表、当前选择和切换回调。
## 2. 如果正在看天赋，就立即刷新金边。
func set_talent_state(current_id: String, talents: Array, on_select_cb: Callable) -> void:
	# 步骤1：卡片和战斗共用同一份天赋表。
	_talent_id = current_id
	_talents = talents
	_on_select_talent = on_select_cb
	# 步骤2：只重画已经打开的天赋卡。
	if _tab == "天赋":
		_render()


## 1. 保存最新技能数据，供下次打开时读取。
## 2. 如果技能页已打开，就更新计时和进度。
func set_skills_state(items: Array) -> void:
	# 步骤1：读取战斗系统算好的技能状态。
	_skills = items
	# 步骤2：仅在技能数量变化时重新排卡。
	if _tab == "技能":
		if _skill_times.size() != items.size():
			_render()
		else:
			_update_skill_times()


## 1. 更新实际冷却秒数和剩余时间。
## 2. 按已冷却比例填条，就绪时亮金色。
func _update_skill_times() -> void:
	for i in _skill_times.size():
		# 步骤1：剩余时间向上取整到十分之一秒。
		var skill: Dictionary = _skills[i]
		var is_ready: bool = skill.active
		var cd: float = skill.cd
		var remain: float = skill.remain
		var status := "就绪" if is_ready else "剩余 %.1f 秒" % (ceilf(remain * 10.0) / 10.0)
		_skill_times[i].text = "冷却 %.2f 秒\n%s" % [cd, status]
		_skill_times[i].add_theme_color_override("font_color", GREEN_INK if is_ready else INK)
		# 步骤2：只改原有进度条的长度和颜色。
		var bar := _skill_bars[i]
		bar.value = 1.0 if is_ready else 1.0 - remain / cd
		var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = AMBER if is_ready else VERMILION


## 1. 同步签条、地图标题和章节卡。
## 2. 随进度沿街道移动金色光点。
func update_stats(coins: int, kills: int, chapter: int, progress: int) -> void:
	# 步骤1：只在换章时刷新标题。
	set_coins(coins)
	var need: int = _needs[chapter]
	_summary.text = " ·  击杀 %d  ·  Ch%d  %d / %d" % [kills, chapter + 1, progress, need]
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


func _open_corner_menu() -> void:
	_toggle_menu(_windows.get_global_rect().get_center() - Vector2(0, 166))


## 1. 再次打开时收起轮盘和卡片。
## 2. 在点击位置为签条和弹跳预留空间。
## 3. 从中心弹出整组按钮。
func _toggle_menu(pos: Vector2) -> void:
	# 步骤1：右键和固定入口共用开关。
	if _open:
		_close_menu()
		return
	# 步骤2：靠近左上角时让开已展开的地图。
	var screen := get_viewport().get_visible_rect().size
	var margin := maxf(123.0, _tag.get_combined_minimum_size().x * 0.56 + 8.0)
	var top := 176.0
	if _map.visible and pos.x < MAP_POS.x + MAP_SIZE.x + margin:
		top += MAP_POS.y + MAP_SIZE.y
	var corner := _windows.get_global_rect()
	var bottom := corner.position.y if pos.x >= corner.position.x - 116.0 else screen.y
	_menu.position = pos.clamp(Vector2(margin, top), Vector2(screen.x - margin, bottom - 116.0))
	# 步骤3：中途重开时从当前大小继续。
	_open = true
	if _pop:
		_pop.kill()
	if not _menu.visible:
		_menu.scale = Vector2.ONE * 0.1
		_menu.modulate.a = 0.0
	_menu.show()
	_pop = create_tween().set_parallel()
	_pop.tween_property(_menu, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop.tween_property(_menu, "modulate:a", 1.0, 0.15)

## 1. 按入口调整标题和尺寸，替换上一页。
## 2. 优先放在地图下方，给轮盘留出空间。
func _open_card(tab: String) -> void:
	# 步骤1：收起轮盘后忽略迟到的松手事件。
	if not _open:
		return
	_dragging = false
	_tab = tab
	_popup.size = POPUP_SIZES[tab]
	_header.size = Vector2(_popup.size.x - 16, 40)
	_heading.size = _header.size
	_heading.text = POPUP_TITLES[tab]
	_page.size = _popup.size - Vector2(36, 82)
	_render()
	_popup.show()
	_fit_popup()

	# 步骤2：轮盘在左边时，弹窗紧靠它右侧。
	var screen := get_viewport().get_visible_rect().size
	var extent := _popup.size * _popup.scale
	var pos := Vector2(40, MAP_POS.y + MAP_SIZE.y + 14)
	var gap := maxf(126.0, _tag.get_combined_minimum_size().x * 0.5 + 12.0)
	if _menu.position.x < pos.x + extent.x + gap:
		var beside := maxf(MAP_POS.x + MAP_SIZE.x + 16, _menu.position.x + gap)
		if beside + extent.x <= screen.x:
			pos = Vector2(beside, 16)
		else:
			_menu.position.x = minf(screen.x - gap, pos.x + extent.x + gap)
	_move_popup(pos)


## 1. 关闭当前弹窗并取消拖动和选中。
## 2. 把轮盘缩回点击处。
func _close_menu() -> void:
	# 步骤1：关窗后不再接收该页的刷新。
	_open = false
	_dragging = false
	_tab = ""
	_popup.hide()
	for bubble in _bubbles:
		bubble.set_pressed_no_signal(false)

	# 步骤2：停止弹出动画，再缩回轮盘。
	_pop.kill()
	_pop = create_tween().set_parallel()
	_pop.tween_property(_menu, "scale", Vector2.ONE * 0.6, 0.16).set_trans(Tween.TRANS_QUAD)
	_pop.tween_property(_menu, "modulate:a", 0.0, 0.16)
	_pop.chain().tween_callback(_menu.hide)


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
	_chapter_count = null

	# 步骤2：各页使用自己的卡片排列。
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
	var seam := Control.new()
	seam.position = Vector2(293, 0)
	seam.size = Vector2(10, 390)
	seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seam.draw.connect(_draw_stitches.bind(seam))
	_page.add_child(seam)
	_label(_page, Rect2(0, 0, 286, 22), "已穿戴", 16, INK)
	var y := 28
	for slot: String in EquipSystem.SLOTS:
		_worn_card(y, slot, _equipped[slot])
		y += 76
	_label(_page, Rect2(0, 256, 286, 22), "实时属性", 16, INK)
	var values := [
		"生命  %d" % _stats.max_hp, "攻击  %d" % _stats.atk, "防御  %d" % _stats.def,
		"暴击  %d%%" % _stats.crit, "暴伤  %d%%" % _stats.crit_dmg, "攻速  %.2fx" % _stats.atk_speed,
		"冷却  %d%%" % _stats.cdr, "吸血  %d%%" % _stats.lifesteal, "穿透  %d" % _stats.pen,
	]
	for i in values.size():
		var rect := Rect2((i % 3) * 97, 284 + floori(i / 3.0) * 36, 92, 32)
		var cell := _plate(_page, rect, NOTE, INK, 5)
		_label(cell, Rect2(0, 0, 92, 32), values[i], 13, INK, true)

	# 步骤2：装备被移出背包后，越界就选第一格。
	var count := "背包    %d / %d" % [_bag.size(), EquipSystem.BAG_LIMIT]
	_label(_page, Rect2(310, 0, 330, 22), count, 16, INK)
	for i in EquipSystem.BAG_LIMIT:
		_bag_cell(i, Vector2(310 + (i % 4) * 84, 28 + floori(i / 4.0) * 84))
	_comparison = _plate(_page, Rect2(310, 202, 330, 186))
	if not _bag.is_empty():
		_comparison.draw.connect(_draw_divider.bind(_comparison))
	_select_slot(_selected_slot if _selected_slot < _bag.size() else 0)


func _draw_stitches(seam: Control) -> void:
	for y in range(3, 385, 12):
		var tilt := sin(y * 0.7)
		seam.draw_line(Vector2(5 + tilt, y), Vector2(5 - tilt, y + 7), SOFT_INK, 1.8, true)


## 1. 属性超过三项时分成两行，保留完整数值。
func _item_summary(item: Dictionary) -> String:
	# 步骤1：沿用装备系统的属性名称和单位。
	var summary := EquipSystem.format_item_summary(item)
	var parts := summary.split("  ")
	if parts.size() > 3:
		return "  ".join(parts.slice(0, 2)) + "\n" + "  ".join(parts.slice(2))
	return summary


func _item_icon(parent: Control, pos: Vector2, item: Dictionary) -> void:
	var tint: Color = EquipSystem.COLORS[item.quality]
	var pad := _plate(parent, Rect2(pos, Vector2(56, 56)), NOTE.lerp(tint, 0.48))
	_add_icon(pad, Vector2(4, 4), item.name, 48)


## 1. 空槽标明部位，已穿戴的槽画装备图标。
## 2. 写出装备名称、品质和实际加成。
func _worn_card(y: int, slot: String, item: Dictionary) -> void:
	# 步骤1：按当前穿戴状态画卡片。
	var card := _plate(_page, Rect2(0, y, 286, 70))
	var slot_name: String = EquipSystem.SLOTS[slot]
	if item.is_empty():
		var empty := _plate(card, Rect2(7, 7, 56, 56), JOURNAL, SOFT_INK)
		_label(empty, Rect2(0, 0, 56, 56), slot_name, 14, SOFT_INK, true)
		_label(card, Rect2(75, 0, 195, 70), "尚未穿戴", 14, SOFT_INK)
		return

	# 步骤2：为多条属性留出两行。
	_item_icon(card, Vector2(7, 7), item)
	var quality: Color = QUALITY_INKS[item.quality]
	_label(card, Rect2(72, 4, 112, 22), item.name, 16, INK)
	var caption: String = "%s · %s" % [slot_name, EquipSystem.QUALITIES[item.quality]]
	_label(card, Rect2(193, 4, 85, 22), caption, 13, quality, true)
	_label(card, Rect2(72, 26, 208, 39), _item_summary(item), 13, SOFT_INK)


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
	_label(cell, Rect2(2, 55, 74, 19), caption, 12, QUALITY_INKS[item.quality], true)


func _draw_empty_cell(cell: Control) -> void:
	var end := BAG_SIDE - 2
	var corners := [Vector2(2, 2), Vector2(end, 2), Vector2(end, end), Vector2(2, end)]
	for i in 4:
		cell.draw_dashed_line(corners[i], corners[(i + 1) % 4], Color(SOFT_INK, 0.4), 1.6, 5.0)


func _draw_selection(cell: Button, index: int) -> void:
	if index == _selected_slot:
		var ring := _paper_box(Color.TRANSPARENT, AMBER, 10, 3)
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
		_label(_comparison, Rect2(10, 61, 310, 64), "背包空空\n击败丧尸有机会获得装备", 15, SOFT_INK, true)
		return

	# 步骤2：换装成功后由主场景回传最新状态。
	var item: Dictionary = _bag[index]
	var current: Dictionary = _equipped[item.slot]
	_item_icon(_comparison, Vector2(12, 9), item)
	_label(_comparison, Rect2(79, 9, 145, 24), item.name, 17, INK)
	var title: String = "%s · %s" % [EquipSystem.SLOTS[item.slot], EquipSystem.QUALITIES[item.quality]]
	_label(_comparison, Rect2(79, 34, 145, 22), title, 14, QUALITY_INKS[item.quality])
	_paper_button(_comparison, Rect2(231, 15, 86, 38), "换上", _on_equip.bind(item.id), Color("#f49a5d"))
	_label(_comparison, Rect2(14, 66, 302, 40), _item_summary(item), 14, INK)
	var worn := "当前 · 空槽"
	if not current.is_empty():
		worn = "当前 · %s  %s" % [EquipSystem.QUALITIES[current.quality], current.name]
		_label(_comparison, Rect2(14, 137, 302, 41), _item_summary(current), 14, SOFT_INK)
	_label(_comparison, Rect2(14, 112, 302, 24), worn, 15, SOFT_INK)


func _draw_divider(panel: Panel) -> void:
	panel.draw_dashed_line(Vector2(12, 109), Vector2(318, 109), Color(SOFT_INK, 0.55), 1.5, 5.0)


## 1. 横排技能卡，分别绘制图标、名称和效果。
## 2. 保存计时和进度控件，按当前状态填充。
func _render_skills() -> void:
	for i in _skills.size():
		# 步骤1：每张卡预留三行说明。
		var skill: Dictionary = _skills[i]
		var card := _plate(_page, Rect2(i * 178, 0, 166, 240))
		_add_icon(card, Vector2(51, 9), skill.name, 64)
		_label(card, Rect2(8, 75, 150, 26), skill.name, 18, INK, true)
		_label(card, Rect2(10, 103, 146, 60), skill.desc, 14, SOFT_INK, true)
		# 步骤2：后续冷却变化复用这两个控件。
		_skill_times.append(_label(card, Rect2(6, 166, 154, 46), "", 14, INK, true))
		_skill_bars.append(_meter(card, Rect2(12, 216, 142, 13)))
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


## 1. 按两列排列路线，标明定位和实际加成。
## 2. 已选卡使用金边，其他按钮绑定切换动作。
func _render_talents() -> void:
	for i in _talents.size():
		# 步骤1：用路线编号查找色标。
		var talent: Dictionary = _talents[i]
		var selected: bool = talent.id == _talent_id
		var accent: Color = TALENT_COLORS[talent.id]
		var rect := Rect2(i % 2 * 248, floori(i / 2.0) * 156, 236, 146)
		var card := _plate(_page, rect, Color("#fff0ce") if selected else NOTE,
				AMBER if selected else INK, 9, 4 if selected else 2)
		var angle := -0.04 if i % 2 == 0 else 0.04
		card.draw.connect(_draw_tape.bind(card, Vector2(118, 4), angle, accent))
		_label(card, Rect2(13, 14, 210, 27), talent.name, 18, INK, true)
		_label(card, Rect2(13, 42, 210, 23), talent.desc, 15, SOFT_INK, true)
		_label(card, Rect2(8, 66, 220, 27), _talent_summary(talent.bonus), 13, INK, true)

		# 步骤2：保留已选状态，防止重复切换。
		var caption := "已选" if selected else "选择"
		var button := _paper_button(card, Rect2(67, 99, 102, 34), caption,
				_on_select_talent.bind(talent.id), KRAFT)
		if selected:
			button.disabled = true
			button.add_theme_stylebox_override("disabled", _paper_box(AMBER, INK, 6, 3))
			button.add_theme_color_override("font_disabled_color", INK)
			button.pivot_offset = button.size * 0.5
			button.rotation = -0.055


## 1. 每行串起四个章节节点。
## 2. 标记已完成、进行中和未抵达的章节。
func _render_chapters() -> void:
	for i in _titles.size():
		# 步骤1：沿道路标记章节序号。
		var active := i == _chapter
		var reached := i <= _chapter
		var ink := INK if reached else SOFT_INK
		var rect := Rect2(i % 4 * 118, floori(i / 4.0) * 138, 110, 128)
		var card := _plate(_page, rect, Color("#ffebd4") if active else NOTE,
				VERMILION if active else INK, 8, 3 if active else 2)
		card.draw.connect(_draw_waypoint.bind(card, i))
		_label(card, Rect2(35, 7, 40, 30), "%02d" % (i + 1), 15, ink, true)
		var title: String = _titles[i]
		var pixels := 12 if title.length() > 7 else 14
		_label(card, Rect2(4, 40, 102, 41), title, pixels, ink, true)

		# 步骤2：只给当前章节保留动态计数和进度条。
		if active:
			_chapter_count = _label(card, Rect2(1, 81, 108, 24), "", 12, INK, true)
			_chapter_bar = _meter(card, Rect2(9, 107, 92, 12))
			_update_chapter_progress()
		else:
			if reached:
				_label(card, Rect2(39, 82, 48, 20), "已完成", 13, GREEN_INK, true)
			else:
				_label(card, Rect2(3, 82, 104, 20), "未抵达", 13, SOFT_INK, true)
			_label(card, Rect2(3, 102, 104, 20), "%d 击杀" % _needs[i], 12, SOFT_INK, true)


## 1. 画公路和章节路牌。
## 2. 在已完成的章节旁打勾。
func _draw_waypoint(card: Panel, index: int) -> void:
	# 步骤1：每排四个路牌，用虚线串起来。
	var start := 7 if index % 4 == 0 else -4
	var end_x := 103 if index % 4 == 3 else 114
	card.draw_dashed_line(Vector2(start, 22), Vector2(end_x, 22), SOFT_INK, 2.0, 5.0)
	var active := index == _chapter
	card.draw_circle(Vector2(55, 22), 15, Color("#ffc487") if active else KRAFT, true, -1.0, true)
	card.draw_arc(Vector2(55, 22), 15, 0, TAU, 40, VERMILION if active else INK, 2.0, true)
	# 步骤2：用墨线画勾，避免字体缺字。
	if index < _chapter:
		var check := PackedVector2Array([Vector2(24, 92), Vector2(29, 97), Vector2(38, 86)])
		card.draw_polyline(check, GREEN_INK, 3.0, true)


func _update_chapter_progress() -> void:
	var need: int = _needs[_chapter]
	_chapter_count.text = "进行中 %d/%d" % [_chapter_progress, need]
	_chapter_bar.value = float(_chapter_progress) / need


## 1. 画出档案袋折角和六张阶段卡。
## 2. 底部保留原有三个空收集槽。
func _render_archive() -> void:
	# 步骤1：把六张便签夹在牛皮纸夹里。
	var folder := _plate(_page, Rect2(0, 0, 444, 276), Color("#d7ae77"))
	folder.draw.connect(_draw_clip.bind(folder))
	for i in ARCHIVE.size():
		var stage: Array = ARCHIVE[i]
		var rect := Rect2(10 + i % 2 * 216, 26 + floori(i / 2.0) * 69, 208, 62)
		var sheet := _plate(folder, rect, NOTE, INK, 5)
		sheet.draw.connect(_draw_fold.bind(sheet))
		_label(sheet, Rect2(11, 5, 180, 24), "%02d   %s" % [i + 1, stage[0]], 16, INK)
		_label(sheet, Rect2(11, 29, 186, 26), stage[1], 14, SOFT_INK)

	# 步骤2：预留收集状态行。
	var strip := _plate(folder, Rect2(10, 234, 424, 32), Color("#563b2a"), INK, 5)
	_label(strip, Rect2(12, 0, 90, 32), "收集槽", 14, GOLD)
	for i in 3:
		_label(strip, Rect2(106 + i * 104, 0, 104, 32), "◇  空槽", 13, NOTE, true)


func _draw_clip(folder: Panel) -> void:
	folder.draw_line(Vector2(12, 14), Vector2(432, 14), SOFT_INK, 1.5)
	folder.draw_style_box(_paper_box(Color("#c28a4f"), INK, 4), Rect2(172, -3, 100, 22))
	for x: int in [183, 261]:
		folder.draw_circle(Vector2(x, 8), 3, INK)
	folder.draw_line(Vector2(196, 8), Vector2(248, 8), KRAFT, 3.0)


func _draw_fold(sheet: Panel) -> void:
	var corner := PackedVector2Array([Vector2(188, 2), Vector2(188, 19), Vector2(206, 19)])
	sheet.draw_colored_polygon(corner, KRAFT)
	sheet.draw_polyline(corner, INK, 2.0, true)
	sheet.draw_line(corner[0], corner[2], INK, 1.5, true)


## 1. 居中贴上一张暖米黄纸条。
## 2. 上排放名字和预警，下排画橘红血条。
func _build_boss_bar() -> void:
	# 步骤1：沿用手账的墨线、纸色和胶带。
	_boss_bar.hide()
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_theme_stylebox_override("panel", _paper_box(JOURNAL, INK, 10, 3))
	_boss_bar.size = Vector2(376, 58)
	add_child(_boss_bar)
	_boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar.position = Vector2((get_viewport().get_visible_rect().size.x - _boss_bar.size.x) * 0.5, 14)
	_boss_bar.draw.connect(_draw_tape.bind(_boss_bar, Vector2(14, 6), -0.35, Color("#e5b962cc")))
	# 步骤2：两个标题各占一侧，不压住血条。
	_boss_name = _label(_boss_bar, Rect2(29, 4, 172, 27), "", 18, INK)
	_boss_hint = _label(_boss_bar, Rect2(201, 5, 157, 26), "", 16, Color("#a53820"))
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
	_format(_banner, pixels, PAPER)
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
	if _menu.visible:
		if _tag.get_global_rect().has_point(pos) or pos.distance_to(_menu.position) <= 17.0:
			return true
		for bubble in _bubbles:
			if bubble._has_point(bubble.get_global_transform().affine_inverse() * pos):
				return true
	return false


func is_over_player() -> bool:
	return PLAYER_ZONE.has_point(get_viewport().get_mouse_position() - _player_pos)


func is_pointer_over_ui() -> bool:
	return _over_controls(get_viewport().get_mouse_position())


## 1. 靠近右下角时亮起按钮，Esc 收起菜单。
## 2. 右键切换轮盘，左键点空白收起。
func _input(event: InputEvent) -> void:
	# 步骤1：悬停主角只影响手表。
	if event is InputEventMouseMotion:
		_show_windows(_windows.get_global_rect().grow(40).has_point(event.position))
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and _open:
		_close_menu()
		get_viewport().set_input_as_handled()

	# 步骤2：让按钮自行接收左键，收起时不拖窗。
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_toggle_menu(event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT and _open and not _over_controls(event.position):
			_close_menu()
		else:
			return
		get_viewport().set_input_as_handled()
