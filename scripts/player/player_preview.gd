## 需求编号：未提供【主角动画预览】
## 功能：单独播放主角动作，检查握柄、朝向和鞋底位置。
## @author liusai
extends Control

const ACTIONS := [&"idle", &"walk", &"attack", &"hit", &"death"]
const SPEEDS := [0.5, 1.0, 1.5]
const PLAYER_SCRIPT = preload("res://scripts/player/player_controller.gd")

@onready var player: PLAYER_SCRIPT = $Player
@onready var sprite: AnimatedSprite2D = $Player/AnimatedSprite2D
@onready var controls: HBoxContainer = $Controls
@onready var status: Label = $Status

var action_buttons: Array[Button] = []
var auto_button: Button
var line_button: Button
var action_index := 0
var elapsed := 0.0


## 1. 建立动作和播放按钮。2. 居中展示待机动作。
func _ready() -> void:
    # 步骤1：动作和倍速各自保持单选。
    var actions := ButtonGroup.new()
    for i in ACTIONS.size():
        var button := _button(str(ACTIONS[i]).capitalize(), _play.bind(i), true)
        button.button_group = actions
        action_buttons.append(button)
    _gap()
    auto_button = _button("Auto", _toggle_auto, true)
    _button("Flip", _flip)
    line_button = _button("Line", queue_redraw, true)
    line_button.button_pressed = true
    _gap()
    var speeds := ButtonGroup.new()
    for speed in SPEEDS:
        var button := _button(_speed_text(speed), _set_speed.bind(speed), true)
        button.button_group = speeds
        button.button_pressed = speed == 1.0

    # 步骤2：根据窗口大小定位脚底，保留挥棒空间。
    resized.connect(_center_player)
    _center_player()
    _play(0)


func _center_player() -> void:
    player.position = Vector2(size.x * 0.5, size.y * 0.5 + 97.0)
    queue_redraw()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("#302c2a"))
    if line_button.button_pressed:
        var foot := player.position
        draw_line(Vector2(0, foot.y), Vector2(size.x, foot.y), Color("#b49c7c"), 2.0)


func _gap() -> void:
    var space := Control.new()
    space.custom_minimum_size.x = 14.0
    controls.add_child(space)


func _button(title: String, callback: Callable, toggle := false) -> Button:
    var button := Button.new()
    button.text = title
    button.focus_mode = Control.FOCUS_NONE
    button.toggle_mode = toggle
    button.custom_minimum_size.x = 84.0
    button.add_theme_font_size_override("font_size", 20)
    button.add_theme_stylebox_override("normal", _style("#49423e"))
    button.add_theme_stylebox_override("hover", _style("#64564c"))
    button.add_theme_stylebox_override("pressed", _style("#f0bc78"))
    button.add_theme_color_override("font_pressed_color", Color("#30251e"))
    button.add_theme_color_override("font_hover_pressed_color", Color("#30251e"))
    button.pressed.connect(callback)
    controls.add_child(button)
    return button


func _style(color: String) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(color)
    style.set_corner_radius_all(9)
    return style


func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode >= KEY_1 and event.keycode <= KEY_5:
            _play(event.keycode - KEY_1)
            get_viewport().set_input_as_handled()


## 1. 手动选择时停止轮播。2. 从第一帧重播动作。
func _play(index: int, automatic := false) -> void:
    # 步骤1：手动选择保留朝向和倍速。
    if not automatic:
        auto_button.button_pressed = false
    action_index = index
    action_buttons[index].button_pressed = true
    # 步骤2：只播放动画，不调用战斗方法。
    elapsed = 0.0
    sprite.stop()
    sprite.play(ACTIONS[index])


func _toggle_auto() -> void:
    if auto_button.button_pressed:
        _play(0, true)


func _flip() -> void:
    player.direction *= -1.0


func _set_speed(speed: float) -> void:
    sprite.speed_scale = speed


func _speed_text(speed: float) -> String:
    return "1x" if speed == 1.0 else String.num(speed, 1) + "x"


## 1. 根据实际播放倍速轮播。2. 显示当前帧和朝向。
func _process(delta: float) -> void:
    # 步骤1：循环动作展示两轮，单次动作停留片刻。
    var frames := sprite.sprite_frames
    if auto_button.button_pressed:
        elapsed += delta * sprite.speed_scale
        var duration := frames.get_frame_count(sprite.animation) / frames.get_animation_speed(sprite.animation)
        var interval := duration * 2.0 if frames.get_animation_loop(sprite.animation) else duration + 0.55
        if elapsed >= interval:
            _play((action_index + 1) % ACTIONS.size(), true)

    # 步骤2：帧号从 1 开始，与原图编号一致。
    status.text = "%s     /     %02d of %02d     /     %s     /     %s" % [
        str(sprite.animation).capitalize(), sprite.frame + 1, frames.get_frame_count(sprite.animation),
        "Left" if player.direction < 0.0 else "Right", _speed_text(sprite.speed_scale),
    ]
