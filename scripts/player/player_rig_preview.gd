## 需求编号：未提供【主角分层动画预览台】
## 功能：独立切换动作、方向、参考线和速度，按指定时刻保存实拍图。
## @author liusai
extends Control

const ACTIONS := [&"idle", &"walk", &"attack", &"hit", &"death"]
const SPEEDS := [0.5, 1.0, 1.5]
const GOLD := Color("#efbf73")
const SHOTS := "res://.godot/player_rig_shots/"
const RIG_SCRIPT := preload("res://scripts/player/player_rig.gd")

@onready var rig: RIG_SCRIPT = $PlayerRig
@onready var ground: Node2D = $Ground
@onready var toolbar: HBoxContainer = $Toolbar
@onready var status: Label = $Status
@onready var details: Label = $Details

var actions: Array[Button] = []
var speeds: Array[Button] = []
var auto_button: Button
var flip_button: Button
var line_button: Button
var current := 0
var elapsed := 0.0


## 1. 建立操作栏。2. 按窗口居中。3. 按命令行参数截图。
func _ready() -> void:
    # 步骤1：手动选动作时停止轮播。
    for i in ACTIONS.size():
        actions.append(_button("%d  %s" % [i+1, ACTIONS[i].capitalize()], _select.bind(i)))
    _divider()
    auto_button = _button("Auto", _auto)
    flip_button = _button("Flip", _flip)
    line_button = _button("Line", _line)
    line_button.button_pressed = true
    _divider()
    for speed in SPEEDS:
        speeds.append(_button(str(speed).trim_suffix(".0") + "x", _speed.bind(speed)))
    # 步骤2：不读取游戏场景的尺寸或状态。
    ground.draw.connect(_reference)
    resized.connect(_layout)
    _layout()
    _speed(1.0)
    _select(0)
    # 步骤3：正常打开预览台时不写文件。
    if "--rig-shots" in OS.get_cmdline_user_args():
        _capture.call_deferred()


func _layout() -> void:
    var zoom := minf((size.y - 210.0) / 350.0, size.x / 870.0)
    rig.scale = Vector2.ONE * zoom
    rig.position = Vector2(size.x * .5, size.y - 119.0)
    ground.position = rig.position
    ground.queue_redraw()
    status.position = Vector2(40, 26)
    details.position = Vector2(size.x - 400, 29)
    details.size.x = 360
    toolbar.size = Vector2(size.x, 56)
    toolbar.position = Vector2(0, size.y - 79)


func _reference() -> void:
    var half := size.x * .41
    ground.draw_line(Vector2(-half, 0), Vector2(half, 0), Color(GOLD, .76), 2)
    for sign_x in [-1, 1]:
        var x: float = half * sign_x
        ground.draw_circle(Vector2(x, 0), 4, GOLD)
        for n in range(1, 6):
            var t := x * n / 6
            ground.draw_line(Vector2(t, 0), Vector2(t, 6), Color(GOLD, .55), 2)


func _button(title: String, callback: Callable) -> Button:
    var button := Button.new()
    button.text = title
    button.toggle_mode = true
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.add_theme_font_size_override("font_size", 21)
    button.add_theme_color_override("font_color", Color("#ece4db"))
    button.add_theme_color_override("font_pressed_color", Color("#271b14"))
    button.add_theme_color_override("font_hover_pressed_color", Color("#271b14"))
    button.add_theme_stylebox_override("normal", _style(Color("#413b39")))
    button.add_theme_stylebox_override("hover", _style(Color("#5b5049")))
    button.add_theme_stylebox_override("pressed", _style(GOLD))
    button.add_theme_stylebox_override("hover_pressed", _style(GOLD.lightened(.12)))
    button.pressed.connect(callback)
    toolbar.add_child(button)
    return button


func _style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(10)
    style.content_margin_left = 17
    style.content_margin_right = 17
    return style


func _divider() -> void:
    var gap := VSeparator.new()
    gap.custom_minimum_size.x = 19
    toolbar.add_child(gap)


func _select(index: int, automatic := false) -> void:
    current = index
    elapsed = 0
    auto_button.button_pressed = automatic
    for i in actions.size():
        actions[i].button_pressed = i == current
    rig.play_action(ACTIONS[index])
    _refresh()


func _auto() -> void:
    elapsed = 0
    if auto_button.button_pressed:
        _select(current, true)


func _flip() -> void:
    rig.set_right(flip_button.button_pressed)
    _refresh()


func _line() -> void:
    ground.visible = line_button.button_pressed


func _speed(speed: float) -> void:
    rig.set_speed(speed)
    for i in speeds.size():
        speeds[i].button_pressed = SPEEDS[i] == speed
    _refresh()


func _refresh() -> void:
    status.text = "%02d   /   %s" % [current+1, ACTIONS[current].capitalize()]
    var direction := "Right" if flip_button.button_pressed else "Left"
    details.text = "Facing %s     /     %s" % [direction, speeds[SPEEDS.find(rig.player.speed_scale)].text]


func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode >= KEY_1 and event.keycode <= KEY_5:
            _select(event.keycode - KEY_1)


func _process(delta: float) -> void:
    if auto_button.button_pressed:
        elapsed += delta * rig.player.speed_scale
        var clip := rig.player.get_animation(ACTIONS[current])
        var duration := clip.length * 2 if current == 1 else clip.length
        if elapsed >= duration + (0.45 if current >= 2 else 0.0):
            _select((current + 1) % ACTIONS.size(), true)


## 1. 定位动作和方向。2. 等待显卡画完再保存整张视口。
func _capture() -> void:
    # 步骤1：停止实时时钟，复用按钮对应的动作和翻转逻辑。
    rig.set_process(false)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
    var frames := [
        ["idle", 0, 0.0], ["idle_right", 0, 0.0],
        ["walk_a", 1, .24], ["walk_b", 1, .72],
        ["attack_windup", 2, .30], ["attack_hit", 2, .47],
        ["hit", 3, .13], ["death", 4, 1.15],
    ]
    for frame in frames:
        flip_button.button_pressed = frame[0] == "idle_right"
        _flip()
        _select(frame[1])
        rig.player.seek(frame[2], true)
        rig._process(0.0)
        # 步骤2：保存失败就返回错误，避免把旧图当成新图。
        await RenderingServer.frame_post_draw
        var path := SHOTS + "rig_" + str(frame[0]) + ".png"
        var result := get_viewport().get_texture().get_image().save_png(path)
        if result != OK:
            push_error("截图失败 %s %s" % [path, error_string(result)])
            get_tree().quit(1)
            return
        print("Saved ", path)
    get_tree().quit()
