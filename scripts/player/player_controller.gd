extends CharacterBody2D

enum State {
    IDLE,
    WALK,
    ATTACK,
    HIT,
    DEATH
}

const SPEED: float = 55.0
const BATTLE_AREA_LEFT: float = 128.0
const BATTLE_AREA_RIGHT: float = 1152.0
const BATTLE_AREA_TOP: float = 430.0
const BATTLE_AREA_BOTTOM: float = 560.0
const PATROL_LEFT: float = 760.0
const PATROL_RIGHT: float = 960.0
const DATA_LOADER = preload("res://scripts/core/data_loader.gd")
const DAMAGE_POPUP_SCENE: PackedScene = preload("res://scenes/ui/damage_popup.tscn")
const HIT_EFFECT_TEXTURE: Texture2D = preload("res://UI/Assets/Effects/melee_hit_01.png")
const WEAPON_DATA_PATH: String = "res://data/weapons/baseball_bat.json"
const ATTACK_RANGE: float = 60.0
const ATTACK_ANIMATION_DURATION: float = 0.625
const ATTACK_HIT_DELAY: float = 0.25
const HIT_ANIMATION_DURATION: float = 0.3
const RESPAWN_DELAY: float = 3.0

# 对齐帧中靠近镜头的手套中心，按动画帧序排列。
const GRIP_POINTS := {
    &"idle": [Vector2(280, 353), Vector2(280, 352), Vector2(280, 351), Vector2(280, 352)],
    &"walk": [
        Vector2(258, 355), Vector2(192, 328), Vector2(294, 344), Vector2(286, 346),
        Vector2(286, 351), Vector2(287, 343), Vector2(288, 346), Vector2(290, 346),
        Vector2(290, 350), Vector2(294, 346), Vector2(289, 344), Vector2(253, 357),
    ],
    &"attack": [Vector2(198, 342), Vector2(305, 271), Vector2(140, 296), Vector2(136, 312), Vector2(217, 329)],
    &"hit": [Vector2(255, 334), Vector2(233, 310), Vector2(244, 344)],
    # 第二帧松手后，握柄滑到手套前方。
    &"death": [Vector2(217, 352), Vector2(214, 415), Vector2(183, 440), Vector2(172, 443), Vector2(172, 443), Vector2(172, 443)],
}

# 棒图握点 (164, 367)，棒头沿右上方 46.4 度延伸。
const BAT_TEXTURE_ANGLE := 46.4
const BAT_GRIP := Vector2(164, 367)
const FRAME_CENTER := Vector2(256, 256)
# 每帧起止仰角。0 度水平向前，90 度竖直向上。
const BAT_ANGLES := {
    &"attack": [Vector2(16, 26), Vector2(145, 122), Vector2(40, -6), Vector2(-6, -14), Vector2(-10, 16)],
    &"hit": [Vector2(13, -5), Vector2(171, 159), Vector2(-7, 16)],
    &"death": [Vector2(12, -12), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0), Vector2.ZERO, Vector2.ZERO],
}
signal health_changed(current: int, maximum: int)

@export var max_hp: int = 100
@export var preview_mode := false

var current_state: State = State.WALK
var direction: float = 1.0
var hp: int
var attack_damage: int = 10
var attack_interval: float = 1.0
var attack_cooldown: float = 0.5
var attack_count: int = 0
var last_target_name: String = ""
var last_attack_damage: int = 0
var animation_timer: float = 0.0
var hit_timer: float = 0.0
var spawn_position: Vector2
var pending_target: Node2D
var pending_damage: int = 0
var pending_attack_timer: float = 0.0
var game_manager: Node

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var weapon: Sprite2D = $WeaponSprite
@onready var attack_effect: Sprite2D = $AttackEffect

## 1. 载入角色动画。2. 只在战斗中读取武器数据并限制位置。
func _ready() -> void:
    # 步骤1：预览和战斗共用动画、握点和特效。
    sprite.sprite_frames = load("res://UI/Assets/Characters/Player/Config/player_sprite_frames.tres")
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    weapon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    attack_effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    direction = -1.0
    current_state = State.IDLE
    _play_animation("idle")

    # 步骤2：预览不巡逻，也不初始化战斗数据。
    if preview_mode:
        set_physics_process(false)
        return
    game_manager = get_node("/root/GameManager")
    var weapon_data := DATA_LOADER.load_json(WEAPON_DATA_PATH)
    attack_damage = int(weapon_data.get("attack", attack_damage))
    attack_interval = float(weapon_data.get("attack_speed", attack_interval))
    hp = max_hp
    spawn_position = global_position
    _clamp_to_battle_area()


func _process(_delta: float) -> void:
    _update_weapon_pose()


## 1. 从当前帧读取手套位置。2. 镜像握点和棒身。3. 同步闪光和挥击弧。
func _update_weapon_pose() -> void:
    # 步骤1：左向原图以鞋底为基准，倒地后握柄向前滑出。
    var action := sprite.animation
    var frame := sprite.frame
    var progress := sprite.frame_progress
    var grip: Vector2 = GRIP_POINTS[action][frame]
    if action == &"death" and frame == 1:
        grip = grip.lerp(GRIP_POINTS[action][2], progress * progress)

    # 步骤2：球棍原图朝右，身体原图朝左。
    var hand := grip - FRAME_CENTER
    hand.x *= -direction
    sprite.flip_h = direction > 0.0
    weapon.position = sprite.position + hand * sprite.scale
    weapon.set_instance_shader_parameter(&"held", action != &"death" or frame == 0)
    weapon.flip_h = direction < 0.0
    weapon.offset = (FRAME_CENTER - BAT_GRIP) * Vector2(direction, 1.0)
    var angle := _bat_angle(action, frame, progress)
    weapon.rotation_degrees = direction * (BAT_TEXTURE_ANGLE - angle)

    # 步骤3：离开受击或攻击帧时，立即清除旧效果。
    var flash := 0.0
    if action == &"hit" and frame == 0:
        flash = 1.0 - smoothstep(0.25, 1.0, progress)
    sprite.modulate = Color.WHITE.lerp(Color(1.85, 1.65, 1.45), flash)
    attack_effect.visible = action == &"attack" and (frame == 2 or frame == 3)
    if attack_effect.visible:
        var sweep := frame - 2 + progress
        attack_effect.flip_h = direction < 0.0
        attack_effect.rotation = deg_to_rad(-direction * angle)
        attack_effect.position = weapon.position + Vector2(direction * 40.0, 0.0).rotated(attack_effect.rotation)
        attack_effect.modulate = Color(1.05, 1.18, 1.45, 1.0 - smoothstep(0.6, 2.0, sweep))


## 1. 随呼吸和步伐摆动。2. 按挥棒、受击和倒地的进度转动。
func _bat_angle(action: StringName, frame: int, progress: float) -> float:
    # 步骤1：用动画进度计算摆幅，变速时手和棒一起动。
    var phase := TAU * (frame + progress) / sprite.sprite_frames.get_frame_count(action)
    if action == &"idle":
        return 16.0 + 2.0 * sin(phase)
    if action == &"walk":
        return 13.0 + 3.0 * sin(phase * 2.0)

    # 步骤2：抬手时举到肩后，伸手时从脸外向前挥。
    var angles: Vector2 = BAT_ANGLES[action][frame]
    var weight := smoothstep(0.0, 1.0, progress)
    if action == &"attack" and frame == 2:
        weight = 1.0 - (1.0 - progress) * (1.0 - progress)
    return lerpf(angles.x, angles.y, weight)


func _physics_process(delta: float) -> void:
    if current_state == State.DEATH:
        velocity = Vector2.ZERO
        return

    attack_cooldown = maxf(attack_cooldown - delta, 0.0)
    animation_timer = maxf(animation_timer - delta, 0.0)
    hit_timer = maxf(hit_timer - delta, 0.0)
    if is_instance_valid(pending_target):
        pending_attack_timer = maxf(pending_attack_timer - delta, 0.0)
        if pending_attack_timer == 0.0:
            _resolve_pending_attack()
    if hit_timer > 0.0:
        current_state = State.HIT
    elif animation_timer > 0.0:
        current_state = State.ATTACK
    else:
        current_state = State.IDLE

    # 攻击/受击演出期间锁定位置，避免出现边挥棒边后退的视觉错误。
    if hit_timer > 0.0 or animation_timer > 0.0:
        velocity = Vector2.ZERO
        sprite.flip_h = direction > 0.0
        _clamp_to_battle_area()
        return

    # 玩家保持在右侧战斗位，不主动追击左侧丧尸；丧尸负责接近玩家。
    var attack_target := _find_nearest_enemy(ATTACK_RANGE)
    if is_instance_valid(attack_target):
        var horizontal_distance := attack_target.global_position.x - global_position.x
        velocity = Vector2.ZERO
        if horizontal_distance != 0.0:
            direction = 1.0 if horizontal_distance > 0.0 else -1.0
    else:
        velocity = Vector2(direction * SPEED, 0.0)
        if global_position.x <= PATROL_LEFT and direction < 0.0:
            direction = 1.0
        elif global_position.x >= PATROL_RIGHT and direction > 0.0:
            direction = -1.0
        current_state = State.WALK

    move_and_slide()
    _clamp_to_battle_area()
    # 确定朝向后只播一次，避免每帧重播走路。
    _play_animation("walk" if current_state == State.WALK else "idle")
    if is_instance_valid(attack_target) and attack_cooldown == 0.0:
        _auto_attack()
        attack_cooldown = attack_interval

func _auto_attack() -> void:
    var target := _find_nearest_enemy(ATTACK_RANGE)
    if not is_instance_valid(target):
        return

    current_state = State.ATTACK
    animation_timer = ATTACK_ANIMATION_DURATION
    _play_animation("attack")
    last_attack_damage = attack_damage + game_manager.weapon_bonus_damage
    pending_target = target
    pending_damage = last_attack_damage
    pending_attack_timer = ATTACK_HIT_DELAY
    last_target_name = target.name

func _resolve_pending_attack() -> void:
    var target := pending_target
    pending_target = null
    if not is_instance_valid(target) or not target.has_method("take_damage"):
        return
    _spawn_hit_effect(target)
    target.take_damage(pending_damage)
    attack_count += 1

func _spawn_hit_effect(target: Node2D) -> void:
    var effect := Sprite2D.new()
    effect.texture = HIT_EFFECT_TEXTURE
    effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    effect.z_index = 30
    effect.scale = Vector2.ONE * 0.07
    get_tree().current_scene.add_child(effect)
    effect.global_position = target.global_position + Vector2(0.0, -62.0)
    var tween := effect.create_tween().set_parallel(true)
    tween.tween_property(effect, "scale", Vector2.ONE * 0.1, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(effect, "modulate:a", 0.0, 0.24).set_delay(0.04)
    tween.chain().tween_callback(effect.queue_free)

func _find_nearest_enemy(max_distance: float = INF) -> Node2D:
    var nearest: Node2D
    var nearest_distance := INF
    for candidate in get_tree().get_nodes_in_group("enemies"):
        if not is_instance_valid(candidate) or not candidate.has_method("take_damage"):
            continue
        var distance := global_position.distance_to(candidate.global_position)
        if distance <= max_distance and distance < nearest_distance:
            nearest_distance = distance
            nearest = candidate as Node2D
    return nearest

func _clamp_to_battle_area() -> void:
    var clamped_x := clampf(global_position.x, BATTLE_AREA_LEFT, BATTLE_AREA_RIGHT)
    var clamped_y := clampf(global_position.y, BATTLE_AREA_TOP, BATTLE_AREA_BOTTOM)
    if global_position.x != clamped_x or global_position.y != clamped_y:
        global_position = Vector2(clamped_x, clamped_y)
    if clamped_x <= BATTLE_AREA_LEFT:
        direction = 1.0
    elif clamped_x >= BATTLE_AREA_RIGHT:
        direction = -1.0

func take_damage(value: int) -> void:
    if current_state == State.DEATH:
        return
    hp = maxi(hp - value, 0)
    health_changed.emit(hp, max_hp)
    _spawn_damage_popup(value, Color("#ff716d"))
    if hp == 0:
        current_state = State.DEATH
        velocity = Vector2.ZERO
        collision_layer = 0
        collision_mask = 0
        _play_animation("death")
        get_tree().create_timer(RESPAWN_DELAY).timeout.connect(_respawn)
    else:
        current_state = State.HIT
        hit_timer = HIT_ANIMATION_DURATION
        _play_animation("hit")

func _respawn() -> void:
    if not is_inside_tree():
        return
    global_position = spawn_position
    hp = max_hp
    collision_layer = 2
    collision_mask = 1
    direction = 1.0
    attack_cooldown = attack_interval
    animation_timer = 0.0
    hit_timer = 0.0
    pending_target = null
    pending_attack_timer = 0.0
    current_state = State.WALK
    health_changed.emit(hp, max_hp)
    _play_animation("walk")

func _spawn_damage_popup(value: int, color: Color) -> void:
    var popup := DAMAGE_POPUP_SCENE.instantiate()
    popup.position = global_position + Vector2(0.0, -92.0)
    get_tree().current_scene.add_child(popup)
    popup.setup(value, color)

## 1. 切换动作或重新受击时从头播放。2. 立即对齐武器。
func _play_animation(animation_name: String) -> void:
    # 步骤1：循环动作保持进度，重复受击重新闪亮。
    if sprite.animation == StringName(animation_name) and sprite.is_playing() and animation_name != "hit":
        return
    sprite.stop()
    sprite.play(animation_name)
    # 步骤2：转身时同步手套和球棍。
    _update_weapon_pose()
