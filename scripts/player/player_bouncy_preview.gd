## 需求编号：未提供【Q弹单图主角】
## 功能：手动试走、挥棒、轮播和截图。
## @author liusai
extends Control

const ACTIONS := [&"idle", &"walk", &"attack", &"hit", &"death"]
const DURATIONS := [2.0, 2.16, 0.88, 0.8, 1.55]
const SPEEDS := [0.5, 1.0, 1.5]
const SHOTS := "res://.godot/player_bouncy_shots/"
const GOLD := Color("#ffca75")

const BouncyPlayer := preload("res://scripts/player/player_bouncy.gd")

@onready var player: BouncyPlayer = $Player
@onready var toolbar: HBoxContainer = $Toolbar
@onready var line: Node2D = $Line

var buttons := {}
var facing := 1
var auto_play := false
var auto_index := 0
var auto_time := 0.0
var moving := false
var distance := 0.0


## 准备预览台。1. 添加操作按钮。2. 放好角色。3. 按命令行参数截图。
func _ready() -> void:
	# 步骤1：数字键与动作按钮共用入口。
	for i in ACTIONS.size():
		_button(ACTIONS[i], "%d  %s" % [i + 1, ACTIONS[i].capitalize()], 112, _select.bind(i))
	_gap()
	_button("auto", "Auto", 87, _toggle_auto)
	_button("flip", "Flip", 78, _flip)
	_button("line", "Line", 78, _toggle_line)
	_gap()
	for speed in SPEEDS:
		_button(speed, str(speed).trim_suffix(".0") + "x", 78, _speed.bind(speed))
	# 步骤2：窗口变化时重新对齐脚底。
	resized.connect(_layout)
	line.draw.connect(_draw_line)
	player.animation_finished.connect(_finished)
	player.set_facing(facing)
	_layout()
	_refresh()
	# 步骤3：只有截图模式会自动退出。
	if "--bouncy-shots" in OS.get_cmdline_user_args():
		_capture.call_deferred()


func _layout() -> void:
	var zoom := minf((size.y - 250.0) / 385.0, size.x / 980.0)
	player.scale = Vector2.ONE * zoom
	line.position = Vector2(size.x * 0.5, size.y - 152.0)
	player.position = line.position + Vector2(distance, 0)
	line.queue_redraw()


func _draw_line() -> void:
	var half := size.x * 0.425
	line.draw_line(Vector2(-half, 0), Vector2(half, 0), Color(GOLD, 0.72), 2.0)
	for x in [-half, half]:
		line.draw_circle(Vector2(x, 0), 4.0, GOLD)


func _gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.x = 16
	toolbar.add_child(gap)


func _style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	return style


func _button(id: Variant, caption: String, width: int, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.x = width
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.add_theme_color_override("font_color", Color("#eee6de"))
	button.add_theme_color_override("font_pressed_color", Color("#2b2016"))
	button.add_theme_color_override("font_hover_pressed_color", Color("#2b2016"))
	button.add_theme_stylebox_override("normal", _style(Color("#3e3835"), Color("#554d48")))
	button.add_theme_stylebox_override("hover", _style(Color("#554942"), GOLD))
	button.add_theme_stylebox_override("pressed", _style(GOLD, GOLD))
	button.add_theme_stylebox_override("hover_pressed", _style(GOLD, Color.WHITE))
	button.pressed.connect(callback)
	toolbar.add_child(button)
	buttons[id] = button


func _refresh() -> void:
	$Header/Status.text = player.action.capitalize()
	var direction := "朝右" if facing > 0 else "朝左"
	$Header/Details.text = "%s    ·    %s" % [direction, buttons[player.speed_scale].text]
	for id in buttons:
		var selected: bool = id == player.speed_scale if id is float else (
				id == player.action or (id == "auto" and auto_play) or (id == "line" and line.visible))
		buttons[id].set_pressed_no_signal(selected)


func _select(index: int) -> void:
	auto_play = false
	moving = false
	player.play_anim(ACTIONS[index])
	_refresh()


func _toggle_auto() -> void:
	auto_play = not auto_play
	if auto_play:
		auto_index = 0
		auto_time = 0.0
		moving = false
		player.play_anim(ACTIONS[0])
	_refresh()


func _flip() -> void:
	facing = -facing
	player.set_facing(facing)
	_refresh()


func _toggle_line() -> void:
	line.visible = not line.visible
	_refresh()


func _speed(value: float) -> void:
	player.set_speed_scale(value)
	_refresh()


func _finished(_action: StringName) -> void:
	_refresh()


## 响应按键。1. 忽略长按重复。2. 选择动作或切换工具。
func _unhandled_key_input(event: InputEvent) -> void:
	# 步骤1：按住攻击键只挥一次。
	if not event.is_pressed() or event.is_echo():
		return
	# 步骤2：方向键在每帧单独检查。
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			_select(event.keycode - KEY_1)
		KEY_J, KEY_SPACE:
			_select(2)
		KEY_R:
			_toggle_auto()
		KEY_F:
			_flip()
		KEY_L:
			_toggle_line()
		KEY_Z, KEY_X, KEY_C:
			_speed(SPEEDS[[KEY_Z, KEY_X, KEY_C].find(event.keycode)])


## 每帧检查操作。1. 方向键接管轮播。2. 移动或停步。3. 推进轮播。
func _process(delta: float) -> void:
	# 步骤1：挥棒和受击结束后再继续移动。
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var dir := int(right) - int(left)
	if dir != 0 and player.action != &"attack" and player.action != &"hit":
		if not moving or facing != dir:
			auto_play = false
			moving = true
			facing = dir
			player.set_facing(dir)
			if player.action != &"walk":
				player.play_anim(&"walk")
			_refresh()
		# 步骤2：只在离地时前进，落地时脚底停稳。
		var now := player.elapsed
		var stride := _steps(now + delta * player.speed_scale) - _steps(now)
		var limit := size.x * 0.5 - 362.0 * player.scale.x
		distance = clampf(distance + dir * stride * 94.0 * player.scale.x, -limit, limit)
		player.position.x = line.position.x + distance
	elif moving:
		_select(0)
	# 步骤3：按当前倍速切换下一个动作。
	if auto_play:
		auto_time += delta * player.speed_scale
		if auto_time >= DURATIONS[auto_index]:
			auto_time -= DURATIONS[auto_index]
			auto_index = (auto_index + 1) % ACTIONS.size()
			player.play_anim(ACTIONS[auto_index])
			_refresh()


func _steps(t: float) -> float:
	return floorf(t / player.STEP) + smoothstep(player.TAKEOFF, player.LAND, fmod(t, player.STEP))


## 按渲染时间截图。1. 创建目录。2. 等目标帧绘制完。3. 保存并检查结果。
func _capture() -> void:
	# 步骤1：截图只写入项目缓存目录。
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	if error != OK:
		push_error("截图目录创建失败 %s" % error_string(error))
		get_tree().quit(1)
		return
	# 步骤2：走路与挥棒各取两个关键时刻。
	var frames := [[0, 0.45, "idle"], [1, 0.18, "walk_jump"], [1, 0.33, "walk_land"],
			[2, 0.16, "attack_windup"], [2, 0.25, "attack_hit"], [3, 0.065, "hit"],
			[4, 0.64, "death"]]
	for frame in frames:
		if player.action != ACTIONS[frame[0]]:
			if player.action == &"walk":
				_select(0)
				await get_tree().create_timer(0.3).timeout
			_select(frame[0])
		while player.elapsed + 0.0001 < frame[1]:
			await RenderingServer.frame_post_draw
		# 步骤3：保存失败时返回非零退出码。
		var path := SHOTS + "bouncy_%s.png" % frame[2]
		error = get_viewport().get_texture().get_image().save_png(path)
		if error != OK:
			push_error("截图失败 %s %s" % [path, error_string(error)])
			get_tree().quit(1)
			return
		print("已截图 %s  %.3fs" % [path, player.elapsed])
	get_tree().quit()
