## 需求编号：未提供【像素主角第一版】
## 功能：独立预览五组动作，支持按键移动和实机截图。
## @author liusai
extends Control

const ASSETS := "res://pixel_v1/assets/player/"
const SHOTS := "res://.godot/pixel_v1_shots/"
const ACTIONS := ["idle", "walk", "attack", "hit", "death"]
const LABELS := ["1   待机", "2   行走", "3   挥棒", "4   受击", "5   倒地",
		"自动轮播", "翻转", "地面线", "0.5x", "1x", "1.5x"]
const SPEEDS := [0.5, 1.0, 1.5]
const GOLD := Color("#ffc078")
const INK := Color("#2b211b")
const TEXT := Color("#f6e6d3")
const MUTED := Color("#bcaba0")

var frames: Dictionary
var sheets := {}
var cell: Vector2i
var baseline: int
var action := 0
var frame := 0
var elapsed := 0.0
var cycle_time := 0.0
var speed := 1.0
var automatic := false
var flipped := false
var ground_visible := true
var manual_walk := false
var offset_x := 0.0
var capturing := false
var font := SystemFont.new()
var buttons: Array[Button] = []
var zoom := 1
var ui_scale := 1.0


## 1. 窗口使用实际像素。2. 读取本目录图集。3. 创建操作栏。
func _ready() -> void:
	# 步骤1：避免项目窗口缩放再次缩小像素。
	var window := get_window()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var screen := DisplayServer.screen_get_usable_rect()
	if not window.is_embedded() and screen.size.x > 0:
		window.size = Vector2i(1280, 720).min(screen.size - Vector2i(40, 80))
		window.position = screen.position + (screen.size - window.size) / 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 步骤2：用原始 PNG，首次启动无需编辑器导入。
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ASSETS + "player_frames.json"))
	cell = Vector2i(data.frame_width, data.frame_height)
	baseline = int(data.foot_y) + 1
	frames = data.animations
	for key in ACTIONS:
		var source := Image.load_from_file(ASSETS + str(frames[key].sheet))
		if source == null or source.get_size() != Vector2i(cell.x * int(frames[key].frames), cell.y):
			push_error("图集缺失或尺寸错误 " + key)
			get_tree().quit(1)
			return
		sheets[key] = ImageTexture.create_from_image(source)
	# 步骤3：中文使用系统字体，按钮和键盘共用操作。
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "PingFang SC", "Noto Sans CJK SC"])
	for index in LABELS.size():
		var button := Button.new()
		button.text = LABELS[index]
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_override("font", font)
		button.pressed.connect(_choose.bind(index))
		add_child(button)
		buttons.append(button)
	resized.connect(_layout)
	_layout()
	_play(0)
	if "--shots" in OS.get_cmdline_user_args():
		capturing = true
		_capture.call_deferred()


## 1. 按可用空间确定整数倍率。2. 分两排放置操作按钮。
func _layout() -> void:
	# 步骤1：角色始终以整像素显示。
	ui_scale = minf(1.0, minf(size.x / 1040.0, size.y / 560.0))
	zoom = clampi(floori((size.y - 240 * ui_scale) / (cell.y + 6)), 1, 10)
	# 步骤2：动作靠左，显示选项和倍速靠右。
	var s := ui_scale
	for i in buttons.size():
		var pos := Vector2(48 + i * 112, -134)
		var box := Vector2(102, 46)
		if i >= 8:
			pos = Vector2(-298 + (i - 8) * 86, -66)
			box = Vector2(78, 36)
		elif i >= 5:
			pos = Vector2(-368 + (i - 5) * 110, -134)
		buttons[i].add_theme_font_size_override("font_size", roundi(18 * s))
		buttons[i].position = (Vector2(size.x if i >= 5 else 0.0, size.y) + pos * s).round()
		buttons[i].size = (box * s).round()
	queue_redraw()


func _style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(6)
	return box


func _highlight() -> void:
	for i in buttons.size():
		var selected: bool = i == action or (i == 5 and automatic) or (i == 6 and flipped) \
				or (i == 7 and ground_visible) or (i >= 8 and speed == SPEEDS[i - 8])
		var base := Color("#433d3b")
		if selected:
			base = GOLD if i < 5 else Color("#cad78b")
		var b := buttons[i]
		b.add_theme_stylebox_override("normal", _style(base))
		b.add_theme_stylebox_override("hover", _style(base.lightened(0.12)))
		b.add_theme_stylebox_override("pressed", _style(base.darkened(0.12)))
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(state, INK if selected else TEXT)


func _play(index: int) -> void:
	action = index
	frame = 0
	elapsed = 0.0
	cycle_time = 0.0
	_highlight()
	queue_redraw()


func _choose(index: int) -> void:
	match index:
		0, 1, 2, 3, 4:
			automatic = false
			manual_walk = false
			_play(index)
			return
		5:
			automatic = not automatic
			manual_walk = false
			cycle_time = 0.0
			if automatic:
				offset_x = 0
				_play(0)
		6:
			flipped = not flipped
		7:
			ground_visible = not ground_visible
		_:
			speed = SPEEDS[index - 8]
	_highlight()
	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			_choose(event.keycode - KEY_1)
		elif event.keycode in [KEY_SPACE, KEY_J] and action != 2:
			_choose(2)


## 1. 读取方向键。2. 移动并限制画布。3. 推进动画。
func _process(delta: float) -> void:
	if capturing:
		return
	# 步骤1：同时按左右时停下，挥棒和受击先播完。
	var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var direction := int(right) - int(left)
	# 步骤2：移动速度随动画倍速变化。
	if direction != 0 and action not in [2, 3]:
		var changed := automatic or flipped != (direction < 0)
		automatic = false
		manual_walk = true
		flipped = direction < 0
		if action != 1:
			_play(1)
		elif changed:
			_highlight()
		offset_x += direction * 36.0 * speed * delta
		queue_redraw()
	elif manual_walk and direction == 0:
		manual_walk = false
		_play(0)
	var limit := maxf(0, (size.x / zoom - cell.x) * 0.5)
	offset_x = clampf(offset_x, -limit, limit)
	# 步骤3：同一时钟控制帧长和轮播。
	_advance(delta * speed)


## 1. 轮播切换动作。2. 按拍数换帧。3. 单次动作结束后复位或停住。
func _advance(dt: float) -> void:
	# 步骤1：待机与行走多播几轮。
	cycle_time += dt
	if automatic and cycle_time >= [2.0, 2.4, 0.9, 0.75, 1.6][action]:
		_play((action + 1) % ACTIONS.size())
		return
	# 步骤2：蓄力帧多停片刻，保留剩余时间。
	var info: Dictionary = frames[ACTIONS[action]]
	elapsed += dt * float(info.fps)
	while elapsed >= info.duration_ticks[frame]:
		elapsed -= float(info.duration_ticks[frame])
		if frame + 1 < int(info.frames):
			frame += 1
		elif info.loop:
			frame = 0
		# 步骤3：倒地停在末帧，手动挥棒和受击回待机。
		elif automatic or action == 4:
			elapsed = 0
			return
		else:
			_play(0)
			return
		queue_redraw()


func _caption(value: String, x: float, y: float, font_size: int, color: Color) -> void:
	draw_string(font, Vector2(x, y).round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1,
			roundi(font_size * ui_scale), color)


## 1. 画舞台与地面。2. 对齐靴底绘制选中的帧。3. 标注操作和播放状态。
func _draw() -> void:
	if sheets.is_empty():
		return
	# 步骤1：地面线位于靴底最后一行的下方。
	var s := ui_scale
	var floor_y := roundi((size.y - 82 * s) * 0.5 + 13 * zoom)
	var center := roundi(size.x * 0.5 + offset_x * zoom)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#383331"))
	draw_rect(Rect2(0, floor_y, size.x, size.y - floor_y), Color("#332e2c"))
	if ground_visible:
		draw_rect(Rect2(0, floor_y, size.x, 2), Color("#786658"))
		for x in range(roundi(size.x * 0.5) % (zoom * 4), int(size.x), zoom * 4):
			draw_rect(Rect2(x, floor_y + 2, 2, 5), Color("#68584e"))
	var shadow := 17 if action == 4 and frame >= 3 else 9
	draw_rect(Rect2(center - shadow * zoom, floor_y, 2 * shadow * zoom, zoom), Color("#211d1c"))
	draw_rect(Rect2(center - (shadow - 3) * zoom, floor_y + zoom,
			2 * (shadow - 3) * zoom, zoom), Color("#292421"))
	# 步骤2：只在显示时左右翻转，始终取整张图里的一个格子。
	draw_set_transform(Vector2(center, floor_y), 0, Vector2(-1 if flipped else 1, 1))
	var dest := Rect2(-cell.x * zoom * 0.5, -baseline * zoom, cell.x * zoom, cell.y * zoom)
	var key: String = ACTIONS[action]
	draw_texture_rect_region(sheets[key], dest, Rect2(frame * cell.x, 0, cell.x, cell.y))
	draw_set_transform(Vector2.ZERO)
	# 步骤3：显示动作帧号、帧率、放大倍率与操作提示。
	for i in 3:
		draw_rect(Rect2((48 + i * 10) * s, (39 - i * 5) * s, 6 * s, (12 + i * 5) * s), GOLD)
	_caption("像素主角", 88 * s, 51 * s, 26, TEXT)
	_caption("动作预览", 214 * s, 50 * s, 18, MUTED)
	_caption(key.to_upper(), size.x - 395 * s, 50 * s, 20, GOLD)
	_caption("%02d / %02d" % [frame + 1, frames[key].frames], size.x - 282 * s, 50 * s, 18, TEXT)
	_caption("%d FPS     %d×" % [frames[key].fps, zoom], size.x - 166 * s, 50 * s, 18, MUTED)
	draw_rect(Rect2(0, size.y - 160 * s, size.x, 160 * s), Color("#292523"))
	draw_rect(Rect2(0, size.y - 160 * s, size.x, 1), Color("#534944"))
	_caption("A / D   或   ← / →   移动", 48 * s, size.y - 42 * s, 18, MUTED)
	_caption("空格 / J   挥棒", 315 * s, size.y - 42 * s, 18, MUTED)
	_caption("倍速", size.x - 358 * s, size.y - 42 * s, 18, MUTED)


## 1. 推进到目标帧。2. 等待显卡绘制后保存窗口截图。
func _capture() -> void:
	var files := ["v1_idle", "v1_walk", "v1_attack_hit", "v1_hit", "v1_death"]
	var targets := [0, 3, 2, 1, 4]
	for i in ACTIONS.size():
		# 步骤1：使用正常播放的换帧逻辑。
		_choose(i)
		var info: Dictionary = frames[ACTIONS[i]]
		for j in targets[i]:
			_advance((float(info.duration_ticks[j]) + 0.001) / float(info.fps))
		if frame != targets[i]:
			push_error("截图帧号异常 " + files[i])
			get_tree().quit(1)
			return
		# 步骤2：读取渲染完成的视口。
		await RenderingServer.frame_post_draw
		var result := get_viewport().get_texture().get_image().save_png(SHOTS + files[i] + ".png")
		if result != OK:
			push_error("截图保存失败 " + error_string(result))
			get_tree().quit(1)
			return
		print("Saved ", files[i], " frame ", frame + 1)
	get_tree().quit()
