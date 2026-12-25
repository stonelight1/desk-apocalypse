## 需求编号：未提供【Q弹单图主角】
## 功能：用脚底固定的单图播放五种动作。
## @author liusai
extends Node2D

signal animation_finished(action: StringName)

const STANDING := preload("res://UI/Assets/Characters/Player/Animations/Aligned/idle_01.png")
const PRONE := preload("res://UI/Assets/Characters/Player/Animations/Aligned/death_06.png")
const STEP := 0.36
const TAKEOFF := 0.08
const LAND := 0.29
const FALL := 0.32
const GRIP := Vector2(40, -80)
const BAT_SCALE := 0.59
const BAT_CORRECTION := 45.6
# 四个分量依次为宽、高、后倾量和棍身角度。
const REST := Vector4(1, 1, 0, -158)
const CROUCH := Vector4(1.11, 0.86, 0.21, -50)
const STRIKE := Vector4(0.95, 1.09, -0.29, -181)
const RECOIL := Vector4(0.78, 1.095, 0.16, -76)
const FALLING := Vector4(1.19, 0.57, -0.59, -180)

@onready var body: Node2D = $Facing/BodyRoot
@onready var sprite: Sprite2D = $Facing/BodyRoot/BodySprite
@onready var glove: Polygon2D = $Facing/BodyRoot/Glove
@onready var weapon: Sprite2D = $Facing/BodyRoot/WeaponSprite
@onready var effect: Sprite2D = $Facing/AttackEffect
@onready var shadow: Sprite2D = $FootShadow
@onready var dust: CPUParticles2D = $Dust

var action: StringName = &"idle"
var speed_scale := 1.0
var elapsed := 0.0
var pose := REST
var start_pose := REST
var lift := 0.0
var start_lift := 0.0


func _ready() -> void:
	play_anim(&"idle")


## 播放动作。1. 记住当前姿势。2. 恢复站姿贴图并从头播放。
## @param name 动作名
func play_anim(name: StringName) -> void:
	# 步骤1：接住上个动作的高度和姿势。
	start_pose = REST if sprite.texture == PRONE else pose
	start_lift = lift
	action = name
	elapsed = 0.0
	# 步骤2：重新站起时恢复手套和握点。
	sprite.texture = STANDING
	sprite.offset = Vector2(-240, -435)
	glove.show()
	effect.hide()
	_sample(0.0)


func set_facing(dir: int) -> void:
	# 原图面朝左，正方向朝右。
	$Facing.scale.x = -dir


func set_speed_scale(s: float) -> void:
	speed_scale = s
	dust.speed_scale = s


func is_dead() -> bool:
	return action == &"death"


## 推进动作。1. 检查落地时刻。2. 结束单次动作或继续采样。
func _process(delta: float) -> void:
	# 步骤1：跨过落地帧也只喷一次尘土。
	var previous := elapsed
	elapsed += delta * speed_scale
	if action == &"walk":
		if floori((previous - LAND) / STEP) < floori((elapsed - LAND) / STEP):
			_puff(false)
	elif is_dead() and previous < FALL and elapsed >= FALL:
		sprite.texture = PRONE
		sprite.offset = Vector2(-256, -435)
		glove.hide()
		_puff(true)
	# 步骤2：挥棒和受击结束后回到待机。
	if (action == &"attack" and elapsed >= 0.47) or (action == &"hit" and elapsed >= 0.38):
		var finished := action
		play_anim(&"idle")
		animation_finished.emit(finished)
	else:
		_sample(elapsed)


## 计算动作。1. 取当前姿势。2. 以脚底为轴倾斜。3. 同步球棒和阴影。
func _sample(t: float) -> void:
	# 步骤1：切动作时平滑收回上次跳起的高度。
	lift = start_lift * (1.0 - smoothstep(0.0, TAKEOFF, t))
	body.modulate = Color.WHITE
	match action:
		&"idle":
			var phase := TAU * t / 1.95
			var breath := sin(phase)
			var idle := Vector4(1.0 - 0.02 * breath, 1.0 + 0.03 * breath,
					0.008 * breath, -158.0 + 3.2 * sin(phase - 0.5))
			pose = start_pose.lerp(idle, smoothstep(0.0, 0.10, t))
		&"walk":
			_walk(t)
		&"attack":
			_attack(t)
		&"hit":
			_hit(t)
		&"death":
			_death(t)

	# 步骤2：只让上方像素侧移，两只鞋始终等高。
	body.transform = _body_transform(pose, lift)
	# 步骤3：落地后让球棒独立滑行。
	if sprite.texture == PRONE:
		weapon.transform = body.transform.affine_inverse() * _dropped_bat(t - FALL)
		shadow.scale = Vector2(1.88, 1.13)
	else:
		weapon.transform = _bat_transform(pose.w, GRIP)
		shadow.scale = Vector2(1.0 - lift * 0.006, 1.0 - lift * 0.004)
	shadow.modulate.a = 1.0 - lift * 0.012


func _body_transform(shape: Vector4, height: float) -> Transform2D:
	return Transform2D(Vector2(shape.x, 0), Vector2(-shape.z * shape.y, shape.y),
			Vector2(0, -height))


func _bat_transform(angle: float, grip: Vector2) -> Transform2D:
	var bat := Transform2D(deg_to_rad(angle + BAT_CORRECTION), grip)
	return bat.scaled_local(Vector2.ONE * BAT_SCALE)


## 球棒脱手。1. 从最后的握点落下。2. 沿地面减速滑行。
func _dropped_bat(t: float) -> Transform2D:
	# 步骤1：保留脱手瞬间的位置和角度。
	var release := _body_transform(FALLING, 0.0) * _bat_transform(FALLING.w, GRIP)
	var fall := clampf(t / 0.085, 0.0, 1.0)
	var bat := release.interpolate_with(_bat_transform(-180, Vector2(release.origin.x, -26)),
			fall * fall)
	# 步骤2：棍头越过脸部后停在地面。
	var slide := 1.0 - pow(1.0 - clampf(t / 0.32, 0.0, 1.0), 2.0)
	bat.origin.x -= 132.0 * slide
	return bat


## 小跳。1. 起跳再落地。2. 蓄力、舒展、压扁、回弹。
func _walk(t: float) -> void:
	# 步骤1：在腾空期间沿抛物线移动。
	var step := fmod(t, STEP)
	var air := clampf((step - TAKEOFF) / (LAND - TAKEOFF), 0.0, 1.0)
	lift += 34.0 * 4.0 * air * (1.0 - air)
	# 步骤2：球棒比身体晚一些回摆。
	var height := 1.0 - 0.09 * smoothstep(0.0, 0.045, step)
	height += 0.17 * smoothstep(0.045, 0.108, step)
	height -= 0.10 * smoothstep(0.108, 0.19, step)
	height += 0.07 * smoothstep(0.19, 0.266, step)
	height -= 0.19 * smoothstep(0.266, 0.317, step)
	height += 0.14 * smoothstep(0.317, STEP, step)
	var stride := Vector4(1.0 - 0.78 * (height - 1.0), height,
			-0.045 - lift * 0.0021, -157.0 + 9.0 * sin(TAU * step / STEP - 0.8))
	pose = start_pose.lerp(stride, smoothstep(0.0, 0.045, t))


## 挥棒。1. 后仰蓄力。2. 前冲横扫。3. 回弹并淡出弧光。
func _attack(t: float) -> void:
	# 步骤1：后仰举棒，压低重心。
	if t < 0.16:
		pose = start_pose.lerp(CROUCH, smoothstep(0.0, 0.16, t))
		return
	# 步骤2：身体先动，球棒随后加速。
	if t < 0.25:
		pose = CROUCH.lerp(STRIKE, smoothstep(0.16, 0.242, t))
		pose.w = lerpf(CROUCH.w, STRIKE.w, smoothstep(0.178, 0.25, t))
	# 步骤3：略过中点再站稳，弧光短暂拖尾。
	else:
		var rebound := Vector4(1.045, 0.945, 0.04, -153)
		pose = STRIKE.lerp(rebound, smoothstep(0.25, 0.393, t))
		pose = pose.lerp(REST, smoothstep(0.393, 0.47, t))
	var burst := smoothstep(0.20, 0.25, t)
	effect.visible = t > 0.20 and t < 0.338
	effect.position = Vector2(-82.0 - 41.0 * burst, -107)
	effect.rotation = -0.23 + 0.32 * burst
	effect.scale = Vector2(0.115 + 0.095 * burst, 0.19)
	effect.modulate.a = burst * (1.0 - smoothstep(0.26, 0.338, t))


## 受击。1. 挤压闪白。2. 后弹再站稳。
func _hit(t: float) -> void:
	# 步骤1：瞬间挤瘦，亮度随冲击消退。
	pose = start_pose.lerp(RECOIL, smoothstep(0.0, 0.042, t))
	var flash := 1.0 - smoothstep(0.023, 0.105, t)
	body.modulate = Color.WHITE * (1.0 + 2.6 * flash)
	body.modulate.a = 1.0
	# 步骤2：向后弹，再越过原位回正。
	var back := Vector4(0.94, 0.93, 0.23, -104)
	pose = pose.lerp(back, smoothstep(0.042, 0.12, t))
	pose = pose.lerp(Vector4(1.065, 0.96, -0.045, -168), smoothstep(0.12, 0.245, t))
	pose = pose.lerp(REST, smoothstep(0.245, 0.38, t))


## 倒地。1. 短颤后仰。2. 压低身体。3. 趴下后弹一次。
func _death(t: float) -> void:
	# 步骤1：后仰，颤动逐渐减弱。
	pose = start_pose.lerp(Vector4(0.95, 1.035, 0.20, -123), smoothstep(0.0, 0.14, t))
	pose.z += 0.022 * sin(115.0 * t) * (1.0 - smoothstep(0.08, 0.17, t))
	# 步骤2：身体前倾，球棒转到水平。
	pose = pose.lerp(FALLING, smoothstep(0.14, FALL, t))
	# 步骤3：闭眼趴倒，贴着地面弹一下。
	if t >= FALL:
		pose = Vector4(1.055, 0.82, 0, -180).lerp(Vector4(0.98, 1.06, 0, -180),
				smoothstep(FALL, 0.413, t))
		pose = pose.lerp(Vector4(1, 1, 0, -180), smoothstep(0.413, 0.56, t))


## 扬尘。1. 按落地面积设置范围。2. 发出一次粒子。
func _puff(fallen: bool) -> void:
	# 步骤1：倒地时铺得更宽。
	dust.amount = 14 if fallen else 5
	dust.emission_rect_extents.x = 202.0 if fallen else 85.0
	dust.scale_amount_max = 1.65 if fallen else 0.98
	# 步骤2：只在接触地面时发出。
	dust.restart()
	dust.emitting = true
