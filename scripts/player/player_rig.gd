## 需求编号：未提供【主角分层动画】
## 功能：按原图轴心播放五套动作，固定握点并计算落地位置。
## @author liusai
extends Node2D

const PARTS := "res://UI/Assets/Characters/Player/Parts/"
const BAT_CORRECTION := 46.4
const BAT_REST_Y := -22.4
const KNEES := {"leg_back": Vector2(215, 386), "leg_front": Vector2(277, 388)}
const TRACKS := {
    "tilt": "Facing/Pose:rotation_degrees",
    "lean": "Facing/Pose/Upper:rotation_degrees",
    "bob": "Facing/Pose/Upper:position:y",
    "head": "Facing/Pose/Upper/head:rotation_degrees",
    "tail": "Facing/Pose/Upper/scarf_tail:rotation_degrees",
    "near_arm": "Facing/Pose/Upper/arm_front:rotation_degrees",
    "far_arm": "Facing/Pose/Upper/arm_back:rotation_degrees",
    "near_leg": "Facing/Pose/leg_front:rotation_degrees",
    "far_leg": "Facing/Pose/leg_back:rotation_degrees",
    "bat": ":bat_angle", "arc": ":arc_opacity", "flash": ":flash",
    "bend": ":bend", "release": ":release", "slide": ":slide",
}

@onready var player: AnimationPlayer = $AnimationPlayer
@onready var facing: Node2D = $Facing
@onready var pose: Node2D = $Facing/Pose
@onready var upper: Node2D = $Facing/Pose/Upper
@onready var arm: Sprite2D = $Facing/Pose/Upper/arm_front
@onready var weapon: Sprite2D = $Facing/Pose/Upper/arm_front/WeaponSprite
@onready var effect: Sprite2D = $Facing/AttackEffect

var bat_angle := -163.0
var arc_opacity := 0.0
var flash := 0.0
var bend := 0.0
var release := 0.0
var slide := 0.0
var grip: Vector2
var hulls := {}
var boots: Array[Sprite2D] = []


## 1. 以胯部为原点安装部件。2. 注册动作并播放待机。
func _ready() -> void:
    # 步骤1：把原图坐标换成关节的局部坐标。
    var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PARTS + "parts_meta.json"))
    var origin := _point(meta.torso.pivot)
    for key: String in meta:
        var data: Dictionary = meta[key]
        var joint: Sprite2D = pose.find_child(key)
        var pivot := _point(data.pivot)
        var path := PARTS + key + ".png"
        # 首次在编辑器导入前，也可以直接从拆件目录运行。
        if ResourceLoader.exists(path):
            joint.texture = load(path)
        else:
            joint.texture = ImageTexture.create_from_image(Image.load_from_file(path))
        joint.centered = false
        joint.offset = _point(data.bbox) - pivot
        joint.position = pivot - origin
        joint.z_index = int(data.z_index)
        joint.material = pose.material
        var points := PackedVector2Array()
        for vertex: Array in data.hull:
            points.append(_point(vertex))
        hulls[joint] = points
        if key in KNEES:
            _split_boot(joint, KNEES[key] - pivot)
    grip = _point(meta.arm_front.grip) - _point(meta.arm_front.pivot)
    weapon.material = pose.material
    # 步骤2：先更新关键帧，再按该帧计算握点和脚底。
    player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    _build_clips()
    play_action(&"idle")


func _point(pair: Array) -> Vector2:
    return Vector2(pair[0], pair[1])


## 1. 沿靴筒分出下半段。2. 把鞋底的轮廓交给膝关节。
func _split_boot(leg: Sprite2D, knee: Vector2) -> void:
    # 步骤1：靴筒两段重叠，弯膝时盖住切线。
    var size := leg.texture.get_size()
    var cut := knee.y - leg.offset.y
    var boot := Sprite2D.new()
    boot.name = "Boot"
    boot.texture = leg.texture
    boot.centered = false
    boot.material = leg.material
    boot.position = knee
    boot.offset = Vector2(leg.offset.x - knee.x, -3)
    boot.region_enabled = true
    boot.region_rect = Rect2(0, cut - 3, size.x, size.y - cut + 3)
    leg.region_enabled = true
    leg.region_rect = Rect2(0, 0, size.x, cut + 4)
    leg.add_child(boot)
    boots.append(boot)
    # 步骤2：旋转时使用各自的局部坐标。
    var thigh := PackedVector2Array()
    var sole := PackedVector2Array()
    for vertex: Vector2 in hulls[leg]:
        if vertex.y >= knee.y:
            sole.append(vertex - knee)
        else:
            thigh.append(vertex)
    hulls[leg] = thigh
    hulls[boot] = sole


## 1. 记录每个动作的关键姿势。2. 把五套动作装进同一动画库。
func _build_clips() -> void:
    # 步骤1：角度用度数，起伏用原图像素，时间用秒。
    var library := AnimationLibrary.new()
    _clip(library, &"idle", [0, 0.65, 1.3, 1.95, 2.6], {
        "bob": [0, -2.6, 0, 1.3, 0], "head": [0, 1.4, 0, -1, 0],
        "tail": [-4, -14, -6, -10, -4], "near_arm": [0, 2.5, 0, -1, 0],
        "bat": [-163, -159, -162, -166, -163],
    })
    _clip(library, &"walk", [0, .12, .24, .36, .48, .60, .72, .84, .96], {
        "near_leg": [7, 19, 28, 19, 7, -5, -12, -5, 7],
        "far_leg": [-3, -12, -16, -12, -3, 7, 13, 7, -3],
        "near_arm": [1, -12, -18, -12, 1, 14, 20, 14, 1],
        "far_arm": [0, 10, 17, 10, 0, -13, -20, -13, 0],
        "lean": [-3, -4, -5, -4, -3, -4, -5, -4, -3],
        "head": [1, 2, 1, -1, 1, 2, 1, -1, 1],
        "bob": [-2, 0, 2, 0, -2, 0, 2, 0, -2],
        "bat": [-165, -163, -162, -163, -165, -167, -169, -167, -165],
        "tail": [-19, -25, -21, -14, -19, -25, -21, -14, -19],
    })
    _clip(library, &"attack", [0, .14, .30, .36, .41, .47, .56, .74, .94], {
        "lean": [0, 6, 13, 6, -6, -14, -12, -4, 0],
        "head": [0, -3, -8, -5, 2, 6, 4, 1, 0],
        "near_arm": [0, -45, -86, -73, -15, 65, 77, 22, 0],
        "far_arm": [0, 10, 23, 14, -9, -32, -27, -8, 0],
        "bat": [-163, -139, -58, -60, -153, -184, -198, -186, -163],
        "tail": [-4, 2, 6, 2, -14, -32, -28, -13, -4],
        "bob": [0, 2, 4, 2, 0, 3, 4, -1, 0],
        "arc": [0, 0, 0, 0, 0, 1, .34, 0, 0],
    })
    _clip(library, &"hit", [0, .045, .11, .16, .23, .34, .5], {
        "flash": [0, .94, .12, .66, 0, 0, 0],
        "lean": [0, 9, 15, 13, 9, -2, 0], "head": [0, 5, 8, 7, 3, -1, 0],
        "near_arm": [0, -25, -55, -51, -35, 6, 0],
        "bat": [-163, -129, -57, -39, -75, -175, -163],
        "tail": [-4, -24, -52, -49, -34, -2, -4],
    })
    _clip(library, &"death", [0, .18, .34, .54, .69, .78, .93, 1.15], {
        "bend": [0, -11, -18, -15, -8, -12, -10, -10],
        "tilt": [0, -3, -13, -48, -84, -78, -83, -83],
        "bob": [0, 4, 6, 3, 0, 0, 0, 0],
        "lean": [0, -6, -10, -5, 0, 0, 0, 0],
        "near_leg": [0, 7, 12, 17, 35, 27, 31, 31],
        "far_leg": [0, 9, 11, 12, 12, 8, 9.3, 9.3],
        "near_arm": [0, 13, 30, 59, 79, 70, 77, 77],
        "far_arm": [0, 10, 21, 18, 19, 14, 16, 16],
        "bat": [-163, -174, -183, -182, -180, -180, -180, -180],
        "release": [0, 0, 0, .7, 1, 1, 1, 1],
        "slide": [0, 0, 0, 0, 0, .42, .84, 1],
        "tail": [-4, -17, -7, 3, 19, 10, 15, 15],
    })
    # 步骤2：每个动作都写入所有通道，切换时清除上次姿势。
    player.add_animation_library(&"", library)


## 1. 设置循环类型和时长。2. 写入关节插值轨道。
func _clip(library: AnimationLibrary, action: StringName, times: Array, keys: Dictionary) -> void:
    # 步骤1：只有待机和走路重复播放。
    var clip := Animation.new()
    clip.length = times.back()
    if action in [&"idle", &"walk"]:
        clip.loop_mode = Animation.LOOP_LINEAR
    # 步骤2：关节用平滑曲线，透明度和脱手进度用线性插值。
    for channel: String in TRACKS:
        var track := clip.add_track(Animation.TYPE_VALUE)
        clip.track_set_path(track, NodePath(TRACKS[channel]))
        if not keys.has(channel):
            clip.track_insert_key(track, 0, -163.0 if channel == "bat" else 0.0)
            continue
        if channel not in ["flash", "arc", "release", "slide"]:
            clip.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
        for i in times.size():
            clip.track_insert_key(track, times[i], float(keys[channel][i]))
    library.add_animation(action, clip)


func set_right(right: bool) -> void:
    facing.scale.x = -1.0 if right else 1.0


func set_speed(speed: float) -> void:
    player.speed_scale = speed


func play_action(action: StringName) -> void:
    player.stop()
    player.play(action)
    _process(0.0)


## 1. 播放动作并弯膝。2. 沿轮廓求最低点。3. 调整球棍和弧光。
func _process(delta: float) -> void:
    # 步骤1：腿长固定，只有倒地会转动靴筒。
    player.advance(delta)
    for boot in boots:
        boot.rotation_degrees = bend
    # 步骤2：在镜像之前求轮廓高度，翻转不会移动脚影。
    pose.position.y = 0
    var floor_y := -INF
    for joint: Sprite2D in hulls:
        var relative := joint.get_relative_transform_to_parent(facing)
        for vertex: Vector2 in hulls[joint]:
            floor_y = maxf(floor_y, (relative * vertex).y)
    pose.position.y = -floor_y
    # 步骤3：手臂带动球棍，倒地脱手后改用地面坐标。
    var hand := arm.get_relative_transform_to_parent(facing)
    var target := Vector2(-103.0 - slide * 93.0, BAT_REST_Y)
    weapon.position = grip.lerp(hand.affine_inverse() * target, release)
    weapon.rotation = deg_to_rad(bat_angle + BAT_CORRECTION) - hand.get_rotation()
    weapon.z_index = 15 if release > 0 else -1
    effect.visible = arc_opacity > 0
    effect.modulate.a = arc_opacity
    effect.rotation_degrees = bat_angle + 180.0
    effect.position = hand * grip + Vector2(-84, 0).rotated(effect.rotation)
    pose.material.set_shader_parameter("flash", flash)
    queue_redraw()


## 1. 跟随倒地角度改变投影范围。2. 沿地面画柔边脚影。
func _draw() -> void:
    # 步骤1：脚影只在水平方向移动。
    var falling := absf(sin(pose.rotation))
    var center := -79.0 * falling * facing.scale.x
    draw_set_transform(Vector2(center, 0), 0, Vector2(1.0 + falling, .11))
    # 步骤2：半透明圆叠成柔边椭圆。
    for i in 10:
        draw_circle(Vector2.ZERO, 98 - i * 5, Color(0.03, 0.018, 0.015, .075))
