## 需求编号待确认【GPT 动图主角预览台】
## 功能：预览待机、行走和单次挥棒。
## @author liusai
extends Node2D

const MOVE_SPEED := 220.0
const SPEEDS := [0.5, 0.75, 1.0, 1.25]

@onready var actor: Node2D = $Ground/Actor
@onready var sprite: AnimatedSprite2D = $Ground/Actor/Sprite
@onready var line: Line2D = $Ground/Line
@onready var toolbar: HBoxContainer = $Toolbar
var moving := false
var limit: float

## 1. 创建动作、方向、参考线和倍速按钮。
## 2. 按窗口大小摆放控件，播放待机。
func _ready() -> void:
	# 步骤1：按钮和数字键共用动作切换。
	_add_button("1 Idle", _play_action.bind(&"idle"))
	_add_button("2 Walk", _play_action.bind(&"walk"))
	_add_button("3 Attack", _play_action.bind(&"attack"))
	sprite.animation_finished.connect(_on_animation_finished)
	$Hint.text = "A/D 移动 · Space/J 攻击 · 1~3 切动作"
	_add_button("Flip", func(): sprite.flip_h = not sprite.flip_h)
	_add_button("Line", func(): line.visible = not line.visible)
	for speed in SPEEDS:
		_add_button(str(float(speed)).trim_suffix(".0") + "x", _set_speed.bind(speed))

	# 步骤2：窗口变化时重新计算地面位置。
	get_viewport().size_changed.connect(_layout)
	_layout()
	sprite.play(&"idle")


func _add_button(caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(124, 64)
	button.add_theme_font_size_override("font_size", 26)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	toolbar.add_child(button)


func _set_speed(speed: float) -> void:
	sprite.speed_scale = speed


## 1. 把地面原点放到舞台中下方。
## 2. 按整帧宽度限制移动，居中显示控件。
func _layout() -> void:
	# 步骤1：参考线和角色共享局部坐标零点。
	var area := get_viewport_rect().size
	$Background.size = area
	$Ground.position = Vector2(area.x / 2, round(area.y * 0.68))
	line.points = PackedVector2Array([Vector2(-area.x / 2, 0), Vector2(area.x / 2, 0)])

	# 步骤2：左右各留半帧，避免武器出屏。
	limit = maxf(0, area.x / 2 - 340 * sprite.scale.x)
	actor.position.x = clampf(actor.position.x, -limit, limit)
	$Status.position = Vector2(0, 32)
	$Hint.position = Vector2(0, 85)
	toolbar.position = Vector2(0, area.y - 104)
	for control in [$Status, $Hint, toolbar]:
		control.size.x = area.x


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		match event.keycode:
			KEY_1: _play_action(&"idle")
			KEY_2: _play_action(&"walk")
			KEY_3, KEY_SPACE, KEY_J: _play_action(&"attack")


## 1. 挥棒期间忽略动作切换和重复攻击。
func _play_action(action: StringName) -> void:
	# 步骤1：等挥棒播完才能切动作。
	if sprite.animation != &"attack":
		sprite.play(action)


func _move_direction() -> int:
	var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	return int(right) - int(left)


## 1. 挥棒结束时按当前方向键恢复行走或待机。
func _on_animation_finished() -> void:
	# 步骤1：只在收棒后恢复移动。
	if sprite.animation == &"attack":
		moving = _move_direction() != 0
		sprite.play(&"walk" if moving else &"idle")


## 1. 挥棒时停步，其他时间按方向键移动。
## 2. 显示实际播放的动作、帧号、朝向和倍速。
func _process(delta: float) -> void:
	# 步骤1：挥棒时清除移动状态，保持攻击动作。
	var direction := 0 if sprite.animation == &"attack" else _move_direction()
	if direction != 0:
		sprite.flip_h = direction > 0
		sprite.play(&"walk")
		var step := direction * MOVE_SPEED * sprite.speed_scale * delta
		actor.position.x = clampf(actor.position.x + step, -limit, limit)
	elif moving and sprite.animation != &"attack":
		sprite.play(&"idle")
	moving = direction != 0

	# 步骤2：帧号从一开始，与图片编号一致。
	$Status.text = "%s    %02d / %02d    %s    %sx" % [
		sprite.animation.capitalize(), sprite.frame + 1,
		sprite.sprite_frames.get_frame_count(sprite.animation),
		"朝右" if sprite.flip_h else "朝左", str(sprite.speed_scale).trim_suffix(".0")
	]
