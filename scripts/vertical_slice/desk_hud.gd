# 需求编号：未提供【桌边末日】皮质挂带与活页本
# 功能：用常驻徽章切换旅行箱和四页活页本。
# @author liusai
extends CanvasLayer

const EquipSystem := preload("res://scripts/vertical_slice/equip_system.gd")
const PAPER := Color("#f5ead6")
const GOLD := Color("#ffda86")
const BRASS := Color("#d8b16a")
const MAP_POS := Vector2(18, 16)
const MAP_SIZE := Vector2(276, 68)
const PLAYER_ZONE := Rect2(-70, -165, 140, 170)
const CORNER_ALPHA := 0.62
const BOSS_BAR_TOP := 14.0
const BOSS_INTRO_TIME := 0.2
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
const GAIN_INK := Color("#397448")
const LOSS_INK := Color("#b34f48")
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
const BAG_DOUBLE_CLICK_MIN_MS := 65
const BAG_DOUBLE_CLICK_MAX_MS := 450
const BAG_X := 312
const BAG_WIDTH := BAG_SIDE * 4 + 8 * 3
const ZERO_BONUS_SUMMARY := "随身防身木棒"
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
var _boss_intro: Tween
var _boss_name: Label
var _boss_meter: ProgressBar
var _boss_hint: Label
var _route := Curve2D.new()
var _marker := Node2D.new()
var _travel: Tween
var _player_pos: Vector2
var _menu := TextureRect.new()
var _badges: Array[Button] = []
var _craft_glow := Panel.new()
var _craft_pulse: Tween
var _tag := PanelContainer.new()
var _bandages := Label.new()
var _parts := Label.new()
var _kills := Label.new()
var _number_pulses: Dictionary[Label, Tween] = {}
var _windows := HBoxContainer.new()
var _pin: Button
var _border: Button
var _mute: Button
var _on_ui_click := Callable()
var _on_toggle_mute := Callable()
var _in_corner := false
var _window_fade: Tween
var _popup := Panel.new()
var _popup_fade: Tween
var _closing := false
var _header := Panel.new()
var _heading := Label.new()
var _focus_label: Label
var _shown_focus := -1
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
var _weapon_mastery: Dictionary = {}
var _parts_count := 0
var _blueprint_progress: Label
var _blueprints: Array = []
var _selected_slot := 0
var _last_bag_item_id := -1
var _last_bag_click_ms := 0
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
var _crate_hint := Label.new()
var _banner := Label.new()
var _fade: Tween
var _showing_clear := false
var _after_clear := Callable()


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
## 2. 准备补给箱提示、挂带、统计牌、弹窗和字幕。
## 3. 在左下角绑定窗口按钮。
func setup(titles: Array, needs: Array, icon: Texture2D, pin: Callable, border: Callable) -> void:
	# 步骤1：开局不显示进度。
	_titles = titles
	_needs = needs
	_build_map()
	# 步骤1.1：平时整张纸条都隐藏。
	_build_boss_bar()


	# 步骤2：纸条画在手账下方，不接管鼠标。
	_crate_hint.text = "路边补给箱 · 靠近自动翻开"
	_crate_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_format(_crate_hint, 15, BODY_INK)
	_crate_hint.add_theme_stylebox_override("normal", _style(Color(JOURNAL, 0.95), 10, 4, 8))
	_crate_hint.hide()
	add_child(_crate_hint)
	_crate_hint.reset_size()

	_build_popup()
	_banner.position = Vector2(0, 62)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.draw.connect(func():
		_draw_tape(_banner, Vector2(_banner.size.x * 0.5, -1), -0.04, Color(TINT, 0.88))
	)
	add_child(_banner)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.hide()

	# 步骤3：鼠标离开时仍能看见淡色入口。
	_windows.add_theme_constant_override("separation", 6)
	_windows.modulate.a = CORNER_ALPHA
	add_child(_windows)
	_pin = _window_button("置顶", pin, 68)
	_border = _window_button("桌边透明", border, 92)
	_mute = _window_button("音效", _click_mute, 68)
	_set_mute_state(false)
	# 胶囊留在台沿内，避开入场的鞋底和箱子。
	_windows.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 7)
	_windows.position.x = 16.0
	get_window().mouse_exited.connect(_show_windows.bind(false))


## 1. 离开场景时停止提示、呼吸和弹窗动画。
## 2. 解除统计数字和动画的对应关系。
func _exit_tree() -> void:
	# 步骤1：只停止本页持有的动画。
	for tween: Tween in [_boss_intro, _travel, _craft_pulse, _window_fade, _popup_fade, _fade]:
		if tween and tween.is_valid():
			tween.kill()
	_boss_intro = null
	_travel = null
	_craft_pulse = null
	_craft_glow.hide()
	_window_fade = null
	_popup_fade = null
	_fade = null
	_showing_clear = false
	_after_clear = Callable()
	# 步骤2：连点期间退出也不再回弹。
	for pulse: Tween in _number_pulses.values():
		if pulse.is_valid():
			pulse.kill()
	_number_pulses.clear()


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


## 1. 开启时加暖橙边，关闭时恢复原纸色。
func _style_window_button(button: Button, active: bool) -> void:
	# 步骤1：悬停和按下时也保留当前边色。
	var fill := Color("#ffdbad") if active else JOURNAL
	var edge := Color("#aa592d") if active else INK
	_set_paper_colors(button, fill, edge)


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
	for point: Vector2 in [Vector2(17, 49), Vector2(72, 49), Vector2(96, 39),
			Vector2(146, 39), Vector2(168, 51), Vector2(219, 51), Vector2(MAP_SIZE.x - 17, 39)]:
		_route.add_point(point)
	var street := Node2D.new()
	street.draw.connect(_draw_street.bind(street))
	_map.add_child(street)

	# 步骤2：右侧留给计数，标题与数字间隔八像素。
	_map_count.size = Vector2(78, 21)
	_map_count.position = Vector2(MAP_SIZE.x - 14 - _map_count.size.x, 8)
	_map_name.position = Vector2(14, 8)
	_map_name.size = Vector2(_map_count.position.x - _map_name.position.x - 8, 21)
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
	for x in [MAP_SIZE.x / 3.0, MAP_SIZE.x * 2.0 / 3.0]:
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

	# 步骤2：道具弹起稍停，再飞向目标。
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
## 3. 图标和数字共用提示，按下时仍能拖窗。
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
		badge.tooltip_text = "%s（快捷键 %d）" % [tab, i + 1]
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
		if tab == "装备":
			_build_craft_glow(badge)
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
	_tag.mouse_filter = Control.MOUSE_FILTER_PASS
	row.mouse_filter = Control.MOUSE_FILTER_PASS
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

	# 步骤3：鼠标停在图标或数字上都能看说明。
	_set_supply_hint(bandage_icon, _bandages, "绷带：生命低于 70% 时自动使用，每次回复 30% 最大生命（上限 9 个）")
	_set_supply_hint(parts_icon, _parts, "零件：可用于制作图纸装备，拆解背包里多余装备也能获得")
	_set_supply_hint(skull, _kills, "击杀：累计击退的丧尸数量")


## 1. 让同组控件显示相同说明，鼠标按键交给上层。
func _set_supply_hint(icon: Control, number: Label, hint: String) -> void:
	# 步骤1：数字默认忽略鼠标，需要开启悬停。
	for control: Control in [icon, number]:
		control.mouse_filter = Control.MOUSE_FILTER_PASS
		control.tooltip_text = hint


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


func _set_paper_colors(button: Button, fill: Color, edge: Color) -> void:
	button.add_theme_stylebox_override("normal", _paper_box(fill, edge, 12))
	button.add_theme_stylebox_override("hover", _paper_box(fill.lerp(Color("#ffca73"), 0.55), edge, 12))
	button.add_theme_stylebox_override("pressed", _paper_box(AMBER, edge, 12))


func _paper_button(parent: Control, rect: Rect2, caption: String, action: Callable, fill: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_title(button)
	button.add_theme_font_size_override("font_size", 16)
	_set_paper_colors(button, fill, INK)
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


## 1. 按实际字体和内边距量宽，只保留手动分行。
## 2. 从原字号开始缩小，极长文字用省略号收尾。
func _fit_text(label: Label, caption: String, pixels: int) -> void:
	# 步骤1：左右各留两像素，避免贴住描边。
	var font := label.get_theme_font("font")
	var room := label.size - label.get_theme_stylebox("normal").get_minimum_size()
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# 步骤2：换到较短的文字时恢复原字号。
	while pixels > 12:
		var extent := font.get_multiline_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels)
		if extent.x <= room.x - 4.0 and extent.y <= room.y:
			break
		pixels -= 1
	label.add_theme_font_size_override("font_size", pixels)
	label.text = caption


## 1. 先固定文字区域，再按可用空间排字。
func _fixed_label(parent: Control, rect: Rect2, caption: String, pixels: int, ink: Color,
		centered := false, role: TextRole = TextRole.BODY) -> Label:
	# 步骤1：先放空标签，避免长文字撑大区域。
	var label := _label(parent, rect, "", pixels, ink, centered, role)
	_fit_text(label, caption, pixels)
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
	_focus_label = _label(_header, Rect2(372, 9, 186, 28), "", 16, GOLD, true, TextRole.NUMBER)
	_focus_label.add_theme_stylebox_override("normal", _style(Color(INK, 0.88), 6, 0, 12))
	_focus_label.hide()
	_popup_close = Button.new()
	_popup_close.text = "×"
	_popup_close.tooltip_text = "Esc · 收起手账"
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
## 2.1. 拖动中缩放时，重新记录鼠标偏移。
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
		# 步骤2.1：按调整后的窗角继续拖动。
		if _dragging:
			_drag_offset = get_viewport().get_mouse_position() - _popup.position


## 1. 鼠标在可见箱面上才显示纸条，避开手账。
## 2. 纸条跟随箱顶，靠左进场时留在窗口内。
func update_crate_hint(bounds: Rect2) -> void:
	# 步骤1：空矩形不会命中，提示也不拦截点击。
	var mouse := get_viewport().get_mouse_position()
	var screen := get_viewport().get_visible_rect()
	_crate_hint.visible = bounds.has_point(mouse) and screen.has_point(mouse) and not _over_controls(mouse)
	if not _crate_hint.visible:
		return
	# 步骤2：箱子只露出一角时也能读完整行。
	var x := bounds.get_center().x - _crate_hint.size.x * 0.5
	_crate_hint.position = Vector2(clampf(x, 8.0, screen.end.x - _crate_hint.size.x - 8.0),
			bounds.position.y - _crate_hint.size.y - 8.0).round()


func set_player_screen_pos(pos: Vector2) -> void:
	_player_pos = pos


## 1. 沿装备贴纸内沿铺一圈暖金细边。
## 2. 让点击落在原来的徽章上。
func _build_craft_glow(badge: Button) -> void:
	# 步骤1：中间留空，不遮图案和字。
	var rim := _style(Color.TRANSPARENT, 0, 0, 13)
	rim.border_color = GOLD
	rim.set_border_width_all(2)
	rim.shadow_color = Color(GOLD, 0.46)
	rim.shadow_size = 5
	_craft_glow.add_theme_stylebox_override("panel", rim)
	_craft_glow.position = Vector2(3, 3)
	_craft_glow.size = badge.size - Vector2(6, 6)
	# 步骤2：只有能制作时才亮起。
	_craft_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_craft_glow.hide()
	badge.add_child(_craft_glow)


## 1. 检查图纸、零件、背包空位和已有武器。
## 2. 能制作时缓慢明暗交替，否则熄灭。
func _update_craft_glow() -> void:
	# 步骤1：穿戴和背包都按图纸栏的规则查。
	const BP_ID := "ch1_shield_breaker"
	var can_craft := (
		BP_ID in _blueprints
		and _parts_count >= int(EquipSystem.BLUEPRINTS[BP_ID].cost_parts)
		and EquipSystem.has_bag_space(_bag)
		and not EquipSystem.owns_blueprint_item(BP_ID, _equipped, _bag)
	)
	if _craft_glow.visible == can_craft:
		return
	# 步骤2：状态不变时不重播呼吸。
	_craft_glow.visible = can_craft
	if not can_craft:
		if _craft_pulse != null:
			_craft_pulse.kill()
			_craft_pulse = null
		return
	if _craft_pulse != null:
		_craft_pulse.kill()
	_craft_glow.modulate.a = 0.20
	_craft_pulse = _craft_glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_craft_pulse.tween_property(_craft_glow, "modulate:a", 0.65, 1.35)
	_craft_pulse.tween_property(_craft_glow, "modulate:a", 0.20, 1.35)


## 1. 首次填数和重复刷新时不播放动效。
## 2. 只让变化的数字变暖、放大再回落。
func _update_number(number: Label, value: String) -> void:
	# 步骤1：读档时直接显示原有数量。
	if number.text == value:
		return
	var first := number.text.is_empty()
	number.text = value
	if first:
		return
	# 步骤2：只改显示颜色和大小，避免重排统计牌。
	if _number_pulses.has(number):
		_number_pulses[number].kill()
	number.pivot_offset = number.size * 0.5
	var pulse := number.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_number_pulses[number] = pulse
	pulse.tween_property(number, "scale", Vector2.ONE * 1.10, 0.065)
	pulse.parallel().tween_property(number, "self_modulate", GOLD, 0.065)
	pulse.tween_property(number, "scale", Vector2.ONE, 0.115)
	pulse.parallel().tween_property(number, "self_modulate", Color.WHITE, 0.115)


## 1. 分别更新绷带和零件数量。
## 2. 同步零件进度，够制作时点亮按钮。
func set_supplies(bandages: int, max_bandages: int, parts: int) -> void:
	# 步骤1：只弹本次变化的数字。
	_update_number(_bandages, "%d/%d" % [bandages, max_bandages])
	_update_number(_parts, str(parts))
	# 步骤2：制作状态没变时只更新进度文字。
	if _parts_count != parts:
		_parts_count = parts
		var was_ready := _craft_glow.visible
		_update_craft_glow()
		if _tab == "装备" and was_ready != _craft_glow.visible:
			_render()
		elif _tab == "装备" and _blueprint_progress != null:
			_update_blueprint_progress(EquipSystem.BLUEPRINTS[_blueprints[0]])


## 1. 更新穿戴、背包、属性和制作提示。
## 2. 如果正在看装备，就原地刷新。
func set_equipment_state(equipped: Dictionary, bag: Array, stats: Dictionary, on_equip_cb: Callable) -> void:
	# 步骤1：属性和战斗共用同一份计算结果。
	_equipped = equipped
	_bag = bag
	_stats = stats
	_on_equip = on_equip_cb
	_update_craft_glow()
	# 步骤2：保留选中格和弹窗位置。
	if _tab == "装备":
		_render()


## 1. 更新等级、经验、图纸和制作提示。
func set_progression_state(level: int, exp_now: int, exp_need: int, blueprints: Array,
		on_salvage_cb: Callable, on_craft_cb: Callable) -> void:
	# 步骤1：与背包共用刷新节奏。
	_player_level = level
	_player_exp = exp_now
	_player_exp_need = exp_need
	_blueprints = blueprints
	_on_salvage = on_salvage_cb
	_on_craft = on_craft_cb
	_update_craft_glow()
	if _tab == "装备":
		_render()


## 1. 更新各武器大类的熟练度记录，正在看装备页时同步刷新。
func set_weapon_mastery(mastery: Dictionary) -> void:
	# 步骤1：保留副本用于武器卡片和悬停提示展示。
	_weapon_mastery = mastery.duplicate()
	if _tab == "装备":
		_render()


## 1. 保存天赋列表、当前选择和切换回调。
## 2. 切换路线后，只让新选中的卡片轻弹。
func set_talent_state(current_id: String, talents: Array, on_select_cb: Callable) -> void:
	# 步骤1：天赋页和战斗共用同一份天赋表。
	var changed := current_id != _talent_id
	var refresh := changed or talents != _talents
	_talent_id = current_id
	_talents = talents
	_on_select_talent = on_select_cb
	# 步骤2：经验刷新时不打断正在播放的轻弹。
	if _tab == "天赋" and refresh:
		_render(changed)


## 1. 保存只读档案列表，打开时刷新收集槽。
func set_archive_state(items: Array) -> void:
	# 步骤1：只重画已打开的档案页。
	_archives = items
	if _tab == "档案":
		_render()


## 1. 专注整数变化时更新页眉，保留技能进度条。
func set_skill_focus(current: int, maximum: int) -> void:
	# 步骤1：自然恢复时只改变化的数字。
	if current != _shown_focus:
		_shown_focus = current
		_focus_label.text = "当前专注 %d / %d" % [current, maximum]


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


## 1. 显示剩余秒数、蓄力中或就绪。
## 2. 按冷却进度填条，蓄力时金黄，就绪时青绿。
func _update_skill_times() -> void:
	for i in _skill_times.size():
		# 步骤1：冷却已好但专注不足时提示蓄力。
		var skill: Dictionary = _skills[i]
		var is_ready: bool = skill.active
		var cd: float = skill.cd
		var remain: float = skill.remain
		var charging := remain <= 0.0 and not is_ready
		var label := _skill_times[i]
		var caption := "%.1f 秒" % (ceilf(remain * 10.0) / 10.0)
		var ink := INK
		if charging:
			caption = "蓄力中"
			ink = SOFT_INK
		elif is_ready:
			caption = "就绪 ✓"
			ink = READY_INK
		if label.text != caption:
			_fit_text(label, caption, 20)
			label.add_theme_color_override("font_color", ink)
		# 步骤2：只改原有进度条的长度和颜色。
		var bar := _skill_bars[i]
		bar.value = 1.0 - remain / cd
		var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = AMBER if charging else (READY_FILL if is_ready else COOLDOWN_FILL)


## 1. 同步物资统计牌、地图标题和章节页。
## 2. 进度变化时，金色光点轻轻跳一下再收小。
func update_stats(bandages: int, max_bandages: int, parts: int, kills: int, chapter: int, progress: int) -> void:
	# 步骤1：只在换章时刷新标题。
	set_supplies(bandages, max_bandages, parts)
	var need: int = _needs[chapter]
	_update_number(_kills, str(kills))
	_chapter_progress = progress
	if _chapter != chapter:
		_chapter = chapter
		_fit_text(_map_name, "Ch%d  %s" % [chapter + 1, _titles[chapter]], 15)
		_move_marker(0.0)
		if _tab == "章节":
			_render()
	elif _tab == "章节":
		_update_chapter_progress()

	# 步骤2：光点沿街道前进，逐渐收回原大小。
	var count := "%d / %d" % [progress, need]
	if _map_count.text == count:
		return
	_fit_text(_map_count, count, 14)
	var distance := _route.get_baked_length() * clampf(float(progress) / need, 0.0, 1.0)
	if _travel:
		_travel.kill()
	_travel = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_travel.tween_method(_move_marker, _route.get_closest_offset(_marker.position), distance, 0.45)
	_travel.parallel().tween_property(_marker, "scale", Vector2.ONE, 0.38).from(Vector2.ONE * 1.22)


## 1. 显示当前窗口状态，悬停说明点击效果。
func set_window_state(pinned: bool, desktop_transparent: bool) -> void:
	# 步骤1：按钮文字和边框都跟随实际状态。
	_pin.text = "已置顶" if pinned else "置顶"
	_pin.tooltip_text = "窗口已置顶，点击取消置顶" if pinned else "点击让窗口保持在最上层"
	_style_window_button(_pin, pinned)
	_border.tooltip_text = "点击恢复暗景窗口，拖动空白处可移动" if desktop_transparent else "点击隐藏天空和边框，并置顶窗口"
	_style_window_button(_border, desktop_transparent)


## 1. 绑定按钮音效和左下角静音开关。
func set_audio_callbacks(on_click: Callable, on_toggle_mute: Callable) -> void:
	# 步骤1：由主场景统一管理声音播放。
	_on_ui_click = on_click
	_on_toggle_mute = on_toggle_mute


## 1. 同步静音文字、快捷键提示和边色。
func _set_mute_state(is_muted: bool) -> void:
	# 步骤1：静音时点亮胶囊。
	_mute.text = "已静音" if is_muted else "音效"
	_mute.tooltip_text = "已静音，点击或按 M 恢复音效" if is_muted else "音效已开启，点击或按 M 静音"
	_style_window_button(_mute, is_muted)


## 1. 点击和按 M 都按实际静音结果更新按钮。
func _click_mute() -> void:
	# 步骤1：恢复音效时再播放点击声。
	if not _on_toggle_mute.is_valid():
		return
	var is_muted := bool(_on_toggle_mute.call())
	_set_mute_state(is_muted)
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
	_focus_label.visible = _tab == "技能"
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
## 3. 弹窗靠左居中并淡入，避开主角。
func _open_card(tab: String) -> void:
	# 步骤1：淡出时再点同一枚就重新打开。
	if _tab == tab and not _closing:
		_close_menu()
		return
	if _on_ui_click.is_valid():
		_on_ui_click.call()
	# 步骤2：按钮和弹窗共用同一个选中项。
	_dragging = false
	_tab = tab
	_last_bag_item_id = -1
	for i in _badges.size():
		_badges[i].button_pressed = TABS[i] == tab
	_layout_popup()
	_render()
	if not _popup.visible:
		_popup.modulate.a = 0.0
	_popup.show()
	# 步骤3：先按窗口大小定位，再淡入。
	_fit_hud()
	var height := get_viewport().get_visible_rect().size.y
	_move_popup(Vector2(40, (height - _popup.size.y * _popup.scale.y) * 0.5))
	_fade_popup(true)


## 1. 停止拖动，清除贴纸高亮并淡出。
func _close_menu() -> void:
	# 步骤1：关闭按钮和快捷键共用此处。
	if _closing or _tab.is_empty():
		return
	if _on_ui_click.is_valid():
		_on_ui_click.call()
	_dragging = false
	for badge in _badges:
		badge.button_pressed = false
	_fade_popup(false)


## 1. 快速开合时，从当前透明度接着播。
## 2. 淡出时停用点击，播完才收起整页。
func _fade_popup(opening: bool) -> void:
	# 步骤1：中断旧动画，避免误关新页面。
	if _popup_fade:
		_popup_fade.kill()
	_closing = not opening
	_popup_fade = _popup.create_tween().set_trans(Tween.TRANS_SINE)
	_popup_fade.set_ease(Tween.EASE_OUT if opening else Tween.EASE_IN)
	_popup_fade.tween_property(_popup, "modulate:a", 1.0 if opening else 0.0, 0.14)
	# 步骤2：保留原页签，让封面和内容一起消失。
	_popup.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if opening else Control.MOUSE_BEHAVIOR_DISABLED
	if _closing:
		_popup_fade.tween_callback(func():
			_popup.hide()
			_tab = ""
			_closing = false
		)


func _clear_children(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


## 1. 移除旧内容和控件引用，保留窗框位置。
## 2. 只创建当前入口的布局。
func _render(pulse_talent := false) -> void:
	# 步骤1：移除上一页，避免旧按钮响应点击。
	_clear_children(_page)
	_bag_cells.clear()
	_comparison = null
	_blueprint_progress = null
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
			_render_talents(pulse_talent)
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
	var lv_text := "体能 Lv.%d  %d/%d" % [_player_level, _player_exp, _player_exp_need]
	var lv_lbl := _fixed_label(_page, Rect2(84, 239, 186, 22), lv_text, 14, ACCENT, true, TextRole.NUMBER)
	lv_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	lv_lbl.tooltip_text = "体能 Lv.%d\n升级提升：爆发(攻击/暴伤)、速度(攻速)、耐力(冷却)\n生命上限来自防具、饰品与生存天赋" % _player_level
	var values := [
		["生命", "%d" % _stats.max_hp], ["攻击", "%d" % _stats.atk], ["防御", "%d" % _stats.def],
		["暴击", "%d%%" % _stats.crit], ["暴伤", "%d%%" % _stats.crit_dmg], ["攻速", "%.2fx" % _stats.atk_speed],
		["冷却", "%d%%" % _stats.cdr], ["吸血", "%d%%" % _stats.lifesteal], ["穿透", "%d" % _stats.pen],
	]
	for i in values.size():
		var rect := Rect2((i % 3) * 92, 264 + floori(i / 3.0) * 33, 86, 28)
		var cell := _plate(_page, rect, NOTE, INK, 10)
		_label(cell, Rect2(4, 0, 28, 26), values[i][0], 12, SOFT_INK, true)
		_fixed_label(cell, Rect2(32, 0, 50, 26), values[i][1], 15, ACCENT, true, TextRole.NUMBER)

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


## 1. 基础属性或附加词条有一项非零就算有加成。
func _has_item_bonus(item: Dictionary) -> bool:
	# 步骤1：只看装备数值，不根据名称判断。
	for value in item.base.values() + item.affixes.values():
		if value != 0:
			return true
	return false


## 1. 零加成装备显示防身说明。
## 2. 属性超过三项时分成两行，保留完整数值。
func _item_summary(item: Dictionary) -> String:
	# 步骤1：只替换文案，保留装备原值。
	if not _has_item_bonus(item):
		return ZERO_BONUS_SUMMARY
	# 步骤2：沿用装备系统的属性名称和单位。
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
## 3. 悬停显示完整属性和破盾说明。
func _worn_card(y: int, slot: String, item: Dictionary) -> void:
	# 步骤1：按当前穿戴状态画卡片。
	var card := _plate(_page, Rect2(0, y, 270, 64))
	var slot_name: String = EquipSystem.SLOTS[slot]
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	if item.is_empty():
		var empty := _plate(card, Rect2(7, 7, 50, 50), JOURNAL, SOFT_INK)
		_label(empty, Rect2(0, 0, 50, 50), slot_name, 14, SOFT_INK, true)
		_label(card, Rect2(68, 0, 190, 64), "尚未穿戴", 14, SOFT_INK)
		card.tooltip_text = "%s · 尚未穿戴" % slot_name
		return

	# 步骤2：为多条属性留出两行。
	_item_icon(card, Vector2(7, 7), item, 50)
	_fixed_label(card, Rect2(65, 3, 110, 21), item.name, 16, BODY_INK)
	var caption: String = "%s · %s" % [slot_name, EquipSystem.QUALITIES[item.quality]]
	var mv := {}
	if slot == "weapon":
		mv = EquipSystem.get_mastery_view(item, _weapon_mastery)
		caption = "%s · %s" % [String(mv.class_name).replace("类", ""), String(mv.tier_name)]
	_label(card, Rect2(174, 3, 92, 21), caption, 13, SOFT_INK, true)
	var summary := _item_summary(item)
	_fixed_label(card, Rect2(65, 23, 198, 37), summary, 13, BODY_INK)
	# 步骤3：悬停文字不受卡片宽度限制。
	card.tooltip_text = "%s · %s\n%s" % [item.name, EquipSystem.QUALITIES[item.quality], summary]
	if slot == "weapon" and not mv.is_empty():
		var prog := "已满阶" if bool(mv.is_max) else "%d/%d" % [int(mv.hits), int(mv.next_hits)]
		card.tooltip_text += "\n%s熟练度：%s（%s）\n熟练加成：攻击+%d%%  攻速+%d%%  暴击+%d%%" % [
			String(mv.class_name), String(mv.tier_name), prog,
			int(mv.atk_pct), int(mv.atk_speed), int(mv.crit),
		]
	if bool(item.get("anti_shield", false)):
		card.tooltip_text += "\n特性：可击碎铁链路障盾卫护盾"


## 1. 画方格，空格只显示虚线。
## 2. 有装备时绑定格号并标明品质和部位。
## 3. 悬停零加成装备时补上防身说明。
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
	var cell := _paper_button(_page, rect, "", _click_bag_cell.bind(index, int(item.id)), NOTE.lerp(tint, 0.29))
	cell.tooltip_text = "%s · 双击换上" % item.name
	cell.draw.connect(_draw_selection.bind(cell, index))
	_bag_cells.append(cell)
	_add_icon(cell, Vector2(13, 4), item.name, 52)
	var caption: String = "%s · %s" % [EquipSystem.SLOTS[item.slot], EquipSystem.QUALITIES[item.quality]]
	_label(cell, Rect2(2, 55, BAG_SIDE - 4, 19), caption, 12, BODY_INK, true)
	# 步骤3：保留双击提示，另起一行显示说明。
	if not _has_item_bonus(item):
		cell.tooltip_text += "\n" + ZERO_BONUS_SUMMARY


## 1. 只记录玩家实际点击的装备，自动选中不计。
## 2. 在双击间隔内再点同一件，就按编号换上。
func _click_bag_cell(index: int, item_id: int) -> void:
	# 步骤1：格子换了装备就重新计时。
	var now := Time.get_ticks_msec()
	var elapsed := now - _last_bag_click_ms
	var same_item := index == _selected_slot and item_id == _last_bag_item_id
	# 步骤2：先结束这次双击，避免连点换回去。
	if same_item and elapsed >= BAG_DOUBLE_CLICK_MIN_MS and elapsed <= BAG_DOUBLE_CLICK_MAX_MS:
		_last_bag_item_id = -1
		_on_equip.call(item_id)
		return
	_last_bag_item_id = item_id
	_last_bag_click_ms = now
	_select_slot(index)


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
## 3. 对比换上后会发生的变化。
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
	_fixed_label(_comparison, Rect2(60, 4, 104, 22), item.name, 16, BODY_INK)
	var title: String = "%s · %s" % [EquipSystem.SLOTS[item.slot], EquipSystem.QUALITIES[item.quality]]
	_label(_comparison, Rect2(60, 25, 104, 19), title, 13, SOFT_INK)
	if _on_salvage.is_valid():
		var salvage_gain := EquipSystem.salvage_value(item)
		var salvage_btn := _paper_button(_comparison, Rect2(168, 8, 86, 34), "拆解 +%d" % salvage_gain, _on_salvage.bind(item.id), KRAFT)
		salvage_btn.add_theme_font_size_override("font_size", 14)
	_paper_button(_comparison, Rect2(260, 8, 68, 34), "换上", _on_equip.bind(item.id), Color("#f49a5d"))
	var summary := _fixed_label(_comparison, Rect2(12, 46, BAG_WIDTH - 24, 36), _item_summary(item), 13, BODY_INK)
	summary.mouse_filter = Control.MOUSE_FILTER_PASS
	summary.tooltip_text = String(item.name) + "\n" + summary.text
	# 步骤3：同一行保留旧装备名称和关键差值。
	_show_item_changes(item, current)


## 1. 优先标明换装会获得或失去破盾。
## 2. 先算基础属性，再算词条，保留原单位。
## 3. 只平铺两项，悬停查看全部变化。
func _show_item_changes(item: Dictionary, current: Dictionary) -> void:
	# 步骤1：旧装备没有破盾标记时按普通装备比较。
	var changes: Array[Dictionary] = []
	var breaks_shield := bool(item.get("anti_shield", false))
	if breaks_shield != bool(current.get("anti_shield", false)):
		changes.append({"text": "获得破盾 ↑" if breaks_shield else "失去破盾 ↓", "gain": breaks_shield})

	# 步骤2：遍历两件装备可能带的属性，算上失去的词条。
	for group: String in ["base", "affixes"]:
		var names := EquipSystem.BASE_NAMES if group == "base" else EquipSystem.AFFIX_NAMES
		var previous: Dictionary = current.get(group, {})
		for key: String in names:
			var delta := int(item[group].get(key, 0)) - int(previous.get(key, 0))
			if delta == 0:
				continue
			var unit := "%" if group == "affixes" and key != "pen" else ""
			var caption := "%s%+d%s %s" % [names[key], delta, unit, "↑" if delta > 0 else "↓"]
			changes.append({"text": caption, "gain": delta > 0})

	# 步骤3：在虚线下显示差值，给图纸按钮留出位置。
	var worn := "当前 · 空槽"
	if not current.is_empty():
		worn = "当前 %s·%s" % [EquipSystem.QUALITIES[current.quality], current.name]
	var row := Control.new()
	row.position = Vector2(12, 84)
	row.size = Vector2(BAG_WIDTH - 24, 19)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = worn
	_comparison.add_child(row)
	_fixed_label(row, Rect2(0, 0, 136, 19), worn, 13, SOFT_INK)
	if changes.is_empty():
		_label(row, Rect2(138, 0, 178, 19), "属性相同", 13, SOFT_INK, true)
		return
	var details := PackedStringArray()
	for i in changes.size():
		var change := changes[i]
		details.append(change.text)
		if i < 2:
			var ink := GAIN_INK if change.gain else LOSS_INK
			_fixed_label(row, Rect2(138 + i * 81, 0, 81, 19), change.text, 13, ink, true)
	if changes.size() > 2:
		_label(row, Rect2(300, 0, 16, 19), "…", 13, SOFT_INK, true)
	row.tooltip_text = worn + "\n换上后\n" + "\n".join(details)


## 1. 显示未制作图纸的当前零件数和所需数量。
func _update_blueprint_progress(bp: Dictionary) -> void:
	# 步骤1：零件超过需求时仍显示实际数量。
	var info := "%s · 零件 %d/%d" % [bp.name, _parts_count, bp.cost_parts]
	_fit_text(_blueprint_progress, info, 15)


## 1. 显示图纸、零件进度和持有状态。
## 2. 满包时提示先给原武器腾一格。
func _render_blueprint_bar(bp_id: String) -> void:
	# 步骤1：已持有破盾武器时显示绿色完成标记。
	if not EquipSystem.BLUEPRINTS.has(bp_id):
		return
	var bp: Dictionary = EquipSystem.BLUEPRINTS[bp_id]
	var bar := _plate(_page, Rect2(BAG_X, 318, BAG_WIDTH, 40), TINT.lerp(NOTE, 0.55), INK, 12)
	_add_icon(bar, Vector2(8, 4), "图纸", 32)
	var cost := int(bp.cost_parts)
	var owned := EquipSystem.owns_blueprint_item(bp_id, _equipped, _bag)
	var info := _label(bar, Rect2(44, 0, 198, 40), "", 15, INK, false, TextRole.TITLE)
	if owned:
		_fit_text(info, "%s · %d零件" % [bp.name, cost], 15)
		var done := _label(bar, Rect2(246, 6, 82, 28), "已持有 ✓", 14, READY_INK, true, TextRole.TITLE)
		done.add_theme_stylebox_override("normal", _style(Color(READY_FILL, 0.25), 0, 0, 10))
	else:
		_blueprint_progress = info
		_update_blueprint_progress(bp)
		# 步骤2：按本轮满包制作要求保留原武器。
		var has_space := EquipSystem.has_bag_space(_bag)
		var can_craft := has_space and _parts_count >= cost
		var caption := "制作" if can_craft else ("缺零件" if has_space else "背包已满")
		var btn := _paper_button(bar, Rect2(246, 4, 82, 32), caption,
			_on_craft.bind(bp_id) if _on_craft.is_valid() else func(): pass,
			Color("#f49a5d") if can_craft else KRAFT)
		btn.disabled = not can_craft
		btn.add_theme_font_size_override("font_size", 14)


func _draw_divider(panel: Panel) -> void:
	panel.draw_dashed_line(Vector2(12, 83), Vector2(panel.size.x - 12, 83), Color(SOFT_INK, 0.55), 1.5, 5.0)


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


## 1. 每行左侧摆图标，中间写名称、消耗和效果。
## 2. 右侧保留计时和进度控件，供冷却刷新。
func _render_skills() -> void:
	for i in _skills.size():
		# 步骤1：专注消耗与技能名并排显示。
		var skill: Dictionary = _skills[i]
		var y := i * 90
		_add_icon(_page, Vector2(4, y + 13), skill.name, 64)
		_label(_page, Rect2(84, y + 12, 116, 31), skill.name, 23, INK, false, TextRole.TITLE)
		_fixed_label(_page, Rect2(202, y + 17, 204, 26), "消耗 %d 专注" % skill.focus_cost, 16, SOFT_INK)
		_fixed_label(_page, Rect2(84, y + 44, 326, 34), skill.desc, 16, BODY_INK)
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
## 3. 切换成功时给新路线一次暖黄轻弹。
func _render_talents(pulse_selected: bool) -> void:
	for i in _talents.size():
		# 步骤1：两列各放两条路线。
		var talent: Dictionary = _talents[i]
		var selected: bool = talent.id == _talent_id
		var accent: Color = TALENT_COLORS[talent.id]
		var rect := Rect2(3 + i % 2 * 302, 6 + floori(i / 2.0) * 136, 280, 122)
		var button := _note_button(rect, _on_select_talent.bind(talent.id))
		_label(button, Rect2(16, 9, 148, 33), talent.name, 22, INK, false, TextRole.TITLE)
		_label(button, Rect2(16, 45, 250, 27), talent.desc, 17, BODY_INK)
		var summary := _talent_summary(talent.bonus)
		_label(button, Rect2(16, 78, 254, 29), summary, 15, ACCENT, false, TextRole.NUMBER)
		# 步骤2：路线加成固定，只有选中才生效。
		if selected:
			button.tooltip_text = "当前加成　%s\n已满级（固定加成）" % summary
		else:
			button.tooltip_text = "选中后　%s\n固定加成，无下一级" % summary
		button.disabled = selected
		var mark := _label(button, Rect2(184, 11, 80, 28), "已选 ✓" if selected else "选择", 16, NOTE, true, TextRole.TITLE)
		mark.add_theme_stylebox_override("normal", _style(READY_INK if selected else accent.darkened(0.25), 0, 0, 12))
		mark.add_theme_color_override("font_outline_color", Color(INK, 0.5))
		# 步骤3：只让卡底变暖，文字保持原色。
		if selected and pulse_selected:
			button.pivot_offset = button.size * 0.5
			var pulse := button.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			pulse.tween_property(button, "scale", Vector2.ONE * 1.035, 0.065)
			pulse.parallel().tween_property(button, "self_modulate", GOLD, 0.065)
			pulse.tween_property(button, "scale", Vector2.ONE, 0.095)
			pulse.parallel().tween_property(button, "self_modulate", Color.WHITE, 0.095)


## 1. 每行串起四个章节节点。
## 2. 当前章节保留进度条，具体数字只写在地图上。
## 3. 页底只写当前街区的守关提示。
func _render_chapters() -> void:
	for i in _titles.size():
		# 步骤1：用浅黄色标记当前站点。
		var active := i == _chapter
		var reached := i <= _chapter
		var ink := INK if reached else SOFT_INK
		var stop := Panel.new()
		stop.position = Vector2(2 + i % 4 * 147, 1 + floori(i / 4.0) * 120)
		stop.size = Vector2(142, 116)
		stop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if active:
			stop.add_theme_stylebox_override("panel", _style(Color(STICKER, 0.68)))
		else:
			stop.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		stop.draw.connect(_draw_waypoint.bind(stop, i))
		_page.add_child(stop)
		_label(stop, Rect2(51, 9, 40, 32), "%02d" % (i + 1), 17, ink, true, TextRole.NUMBER)
		_fixed_label(stop, Rect2(0, 42, 142, 24), _titles[i], 16, ink, true, TextRole.TITLE)
		# 步骤2：换章时重新标记已完成和未抵达的站点。
		if active:
			_label(stop, Rect2(0, 66, 142, 24), "进行中", 15, ACCENT, true)
			_chapter_bar = _meter(stop, Rect2(15, 93, 112, 15))
			_update_chapter_progress()
		elif reached:
			_label(stop, Rect2(0, 70, 142, 25), "已完成 ✓", 15, READY_INK, true)
		else:
			_label(stop, Rect2(0, 66, 142, 23), "未抵达", 15, SOFT_INK, true)
			_label(stop, Rect2(0, 89, 142, 23), "%d 击杀" % _needs[i], 14, SOFT_INK, true, TextRole.NUMBER)
	# 步骤3：第一章写明两次相遇，后续街区保留悬念。
	var hint := "探索中 · 满进度迎战街区守关"
	if _chapter == 0:
		hint = "中途 35 击杀：晚班便利店员 · 满进度：铁链路障盾卫"
	_fixed_label(_page, Rect2(0, 241, 588, 28), hint, 16, BODY_INK, true)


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
## 2. 空格悬停显示线索，找到的旧物可点开。
## 3. 拾取新档案时保留正在读的故事。
func _render_archive() -> void:
	# 步骤1：每段两行，编号和标题放在一起。
	for i in ARCHIVE.size():
		var stage: Array = ARCHIVE[i]
		var x := 12 + i % 2 * 302
		var y := floori(i / 2.0) * 56
		_label(_page, Rect2(x, y, 260, 27), "%02d   %s" % [i + 1, stage[0]], 18, INK, false, TextRole.TITLE)
		_label(_page, Rect2(x, y + 26, 260, 25), stage[1], 15, BODY_INK)

	# 步骤2：空格只响应悬停，旧物可以点开。
	var story := _label(_page, Rect2(2, 230, 584, 40), "", 16, INK, true)
	var group := ButtonGroup.new()
	var found := 0
	for i in _archives.size():
		var item: Dictionary = _archives[i]
		var rect := Rect2(2 + i * 198, 182, 188, 44)
		if not item.collected:
			var empty := _label(_page, rect, "未发现", 15, SOFT_INK, true)
			empty.mouse_filter = Control.MOUSE_FILTER_PASS
			empty.tooltip_text = item.hint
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
			_read_archive(item, story)
	if story.text.is_empty():
		story.text = "%s  ·  已发现 %d / %d" % [_titles[0], found, _archives.size()]


## 1. 记下点开的旧物，给便签四边留白。
## 2. 按实际字宽排成一行。
func _read_archive(item: Dictionary, story: Label) -> void:
	# 步骤1：切换旧物和重开档案时沿用同一款便签。
	_selected_archive = item.id
	var note := _style(Color(TINT, 0.32), 12, 4, 7)
	note.border_color = Color(ACCENT, 0.22)
	story.add_theme_stylebox_override("normal", note)
	# 步骤2：按便签内侧宽度量字。
	_fit_text(story, item.story, 16)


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
	_boss_bar.position = Vector2((get_viewport().get_visible_rect().size.x - _boss_bar.size.x) * 0.5, BOSS_BAR_TOP)
	_boss_bar.draw.connect(_draw_tape.bind(_boss_bar, Vector2(14, 6), -0.35, Color("#e5b962cc")))
	# 步骤2：两个标题各占一侧，不压住血条。
	_boss_name = _label(_boss_bar, Rect2(29, 4, 172, 27), "", 18, INK, false, TextRole.TITLE)
	_boss_hint = _label(_boss_bar, Rect2(201, 5, 157, 26), "", 16, ACCENT)
	_boss_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_boss_meter = _meter(_boss_bar, Rect2(16, 33, 344, 15))
	var fill := _boss_meter.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Color("#ee6635")


## 1. 显示本次名字和血量，把字幕移到纸条下。
## 2. 出场时让血条从上方轻轻滑入。
func show_boss_bar(boss_name: String, hp: int, max_hp: int) -> void:
	# 步骤1：清掉上次蓄力提示再显示。
	_fit_text(_boss_name, boss_name, 18)
	update_boss_bar(hp, max_hp, "")
	_banner.position.y = 82
	# 步骤2：只在出场时淡入，扣血时不重播。
	if _boss_intro:
		_boss_intro.kill()
	_boss_bar.position.y = BOSS_BAR_TOP - 10.0
	_boss_bar.modulate.a = 0.0
	_boss_bar.show()
	_boss_intro = _boss_bar.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_boss_intro.tween_property(_boss_bar, "position:y", BOSS_BAR_TOP, BOSS_INTRO_TIME)
	_boss_intro.tween_property(_boss_bar, "modulate:a", 1.0, BOSS_INTRO_TIME)


## 1. 按当前血量填色，只在蓄力时显示提示。
func update_boss_bar(hp: int, max_hp: int, skill_hint: String) -> void:
	# 步骤1：沿用手账进度条的零到一比例。
	_boss_meter.value = float(hp) / max_hp
	if _boss_hint.text != skill_hint:
		_fit_text(_boss_hint, skill_hint, 16)
	_boss_hint.visible = not skill_hint.is_empty()


## 1. 收起整张纸条，恢复原来的字幕高度。
func hide_boss_bar() -> void:
	# 步骤1：停止入场动画，让击倒字幕回到原位。
	if _boss_intro:
		_boss_intro.kill()
	_boss_bar.hide()
	_banner.position.y = 62


func show_chapter_banner(index: int) -> void:
	show_banner("第%d章  ·  %s" % [index + 1, _titles[index]], 24)


## 1. 用真实章名写通关和下一站，档案附在下方。
func show_first_chapter_clear(discovery: String) -> void:
	# 步骤1：两行标题共用一张暖黄纸条。
	_showing_clear = true
	var message := "第 1 章 · %s 通关！\n前方：第 2 章 · %s" % [_titles[0], _titles[1]]
	_play_banner(message, 21, discovery)


## 1. 通关时暂存最新提示，其他时候直接显示。
func show_banner(message: String, pixels := 18) -> void:
	# 步骤1：拾取和出场消息不盖住通关纸条。
	if _showing_clear:
		_after_clear = show_banner.bind(message, pixels)
		return
	_play_banner(message, pixels)


## 1. 按内容调整纸条大小并居中。
## 2. 如果发现档案，就在标题下方另留一行小字。
## 3. 通关纸条多停一会儿，方便读完两行章名。
func _play_banner(message: String, pixels: int, discovery := "") -> void:
	# 步骤1：清掉上一张纸条的动画和附注。
	if _fade:
		_fade.kill()
	_clear_children(_banner)
	var paper := _paper_tag(24, 8, 14)
	if _showing_clear:
		paper.bg_color = JOURNAL.lerp(STICKER, 0.65)
	if not discovery.is_empty():
		paper.content_margin_bottom += 26
	_banner.add_theme_stylebox_override("normal", paper)
	_format(_banner, pixels, INK, TextRole.TITLE)
	_banner.text = message
	_banner.reset_size()
	_banner.position.x = roundf((get_viewport().get_visible_rect().size.x - _banner.size.x) * 0.5)
	# 步骤2：档案跟着标题一起淡入淡出。
	if not discovery.is_empty():
		var note := Rect2(0, _banner.size.y - 32, _banner.size.x, 24)
		_label(_banner, note, discovery, 16, SOFT_INK, true)
	_banner.modulate.a = 0.0
	_banner.show()
	# 步骤3：普通提示仍共显示 2.8 秒。
	_fade = create_tween().set_trans(Tween.TRANS_SINE)
	_fade.tween_property(_banner, "modulate:a", 1.0, 0.4)
	_fade.tween_interval(3.2 if _showing_clear else 1.8)
	_fade.tween_property(_banner, "modulate:a", 0.0, 0.6)
	_fade.tween_callback(_finish_banner)


## 1. 收起纸条，再显示通关期间收到的最新提示。
func _finish_banner() -> void:
	# 步骤1：先清空记录，避免重复播放。
	_banner.hide()
	_fade = null
	_showing_clear = false
	if _after_clear.is_valid():
		var pending := _after_clear
		_after_clear = Callable()
		pending.call()


## 1. 检查界面占用的区域，拖窗时允许按住统计牌。
func _over_controls(pos: Vector2, include_tag := true) -> bool:
	# 步骤1：窗口按钮、手账和菜单始终保留点击。
	if _windows.visible and _windows.get_global_rect().has_point(pos):
		return true
	if _popup.visible and _popup.get_global_rect().has_point(pos):
		return true
	return _menu.get_global_rect().has_point(pos) or (include_tag and _tag.get_global_rect().has_point(pos))


func is_over_player() -> bool:
	return PLAYER_ZONE.has_point(get_viewport().get_mouse_position() - _player_pos)


func is_popup_open() -> bool:
	return _popup.visible


func is_pointer_over_ui(include_tag := true) -> bool:
	return _over_controls(get_viewport().get_mouse_position(), include_tag)


## 1. 只响应单键首次按下，留出组合键。
## 2. 数字切页，M 切静音，Esc 收起手账。
func _handle_shortcut(event: InputEventKey) -> void:
	# 步骤1：长按不重复开关，组合键交给其他操作。
	if not event.pressed or event.echo:
		return
	var key := event.get_keycode_with_modifiers()
	# 步骤2：复用鼠标操作，同步徽章和静音文字。
	if key >= KEY_1 and key <= KEY_5:
		_open_card(TABS[key - KEY_1])
	elif key == KEY_M:
		_click_mute()
	elif key == KEY_ESCAPE and _popup.visible:
		_close_menu()
	else:
		return
	get_viewport().set_input_as_handled()


## 1. 手账收起时也能用快捷键。
## 2. 靠近左下角时亮起窗口按钮。
## 3. 点空白处关闭弹窗。
func _input(event: InputEvent) -> void:
	# 步骤1：先处理按键，再判断鼠标位置。
	if event is InputEventKey:
		_handle_shortcut(event)
		return
	# 步骤2：悬停主角仍只影响血条。
	if event is InputEventMouseMotion:
		_show_windows(_windows.get_global_rect().grow(40).has_point(event.position))
		return
	# 步骤3：挂带和弹窗内的点击交给控件。
	if not _popup.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not _over_controls(event.position):
			_close_menu()
			get_viewport().set_input_as_handled()
