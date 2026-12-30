# 需求编号：未提供【桌边末日】第 1 章双层 Boss 节奏
# 功能：控制便利店员和盾卫出场、蓄力与攻击。
# @author liusai
extends Node2D

## 落地时通知场景检查主角是否在圈内。
signal impact(center: Vector2, radius: float, damage: int, slam: bool)

const FIRST_KILLS := 35
const KILL_INTERVAL := 35
const CH1_MINI := {
	"name": "晚班便利店员", "is_final": false, "max_hp": 520, "def": 8, "broken_def": 8, "speed": 92.0, "reach": 142.0,
	"frames_path": "res://UI/Assets/Enemies/MiniBoss_Ch1_Clerk/mini_clerk_frames.tres", "scale": 0.44, "foot_offset": 240.0,
	"skill_anim": &"attack", "hit_offset": Vector2(55, -88), "shadow": Vector2(142.0, 22.0),
	"parts_reward": 6, "bandage_reward": 2, "exp_reward": 45, "min_quality": 1,
	"story_blueprint": "ch1_shield_breaker",
	"pounce": {"name": "拖把轻拍", "cooldown": 1.9, "windup": 0.35, "damage": 12, "radius": 62.0},
	"slam": {"name": "拖把横扫", "cooldown": 6.0, "windup": 0.65, "damage": 20, "radius": 128.0},
}
const CH1 := {
	"name": "铁链路障盾卫", "is_final": true, "max_hp": 1400, "def": 60, "broken_def": 15, "speed": 72.0, "reach": 152.0,
	"frames_path": "res://UI/Assets/Enemies/Boss_Ch1_Heavy/boss_ch1_heavy_frames.tres", "scale": 0.56, "foot_offset": 320.0,
	"skill_anim": &"slam", "hit_offset": Vector2(215, -180) * 0.56, "shadow": Vector2(186.0, 28.0),
	"parts_reward": 10, "bandage_reward": 2, "exp_reward": 90, "min_quality": 2,
	"requires_anti_shield": true,
	"pounce": {"name": "重压扑击", "cooldown": 2.1, "windup": 0.35, "damage": 18, "radius": 68.0},
	"slam": {"name": "路障震地", "cooldown": 7.5, "windup": 0.9, "damage": 32, "radius": 158.0},
}
const INK := Color("#402820")
const RECOVERY := 0.28
enum Phase { APPROACH, POUNCE, SLAM, RECOVER, DEAD }

var definition: Dictionary
var target: Dictionary
var phase := Phase.APPROACH
var skill_hint := ""
var shield_broken := false
var _body := AnimatedSprite2D.new()
var _has_skill_anim := false
var _pounce_cd := 0.0
var _slam_cd := 0.0
var _left := 0.0
var _attack: Dictionary
var _center := Vector2.ZERO
var _clock := 0.0


## 1. 第十杀出店员，之后每隔二十五杀再来。
static func mini_boss_kill_goal(mini_defeated_count: int) -> int:
	return FIRST_KILLS + KILL_INTERVAL * mini_defeated_count


## 1. 检查店员能否出场。
static func should_spawn_mini_boss(kills: int, boss_active: bool, mini_defeated_count: int) -> bool:
	# 步骤1：场上没有 Boss 才检查下一次击杀数。
	return not boss_active and kills >= mini_boss_kill_goal(mini_defeated_count)


## 1. 当前章进度满且场上没有 Boss 时出盾卫。
static func should_spawn_final_boss(_chapter_idx: int, chapter_progress: int, chapter_need: int, boss_active: bool) -> bool:
	# 步骤1：由场景传入当前章节需要的击杀数。
	return not boss_active and chapter_progress >= chapter_need


## 1. 单独记录生命，供主角选敌和吸血。
## 2. 有专属帧就换装，否则给安全帽加盾和灯。
func setup(config: Dictionary, helmet_frames: SpriteFrames) -> void:
	# 步骤1：第一次使用技能也要等冷却。
	definition = config
	target = {"node": self, "hp": int(config.max_hp), "dead": false}
	_slam_cd = float(config.slam.cooldown)
	# 步骤2：盾和灯跟随身体一起扑击。
	var path := String(config.frames_path)
	if path.is_empty():
		_body.sprite_frames = helmet_frames
		_body.draw.connect(_draw_gear)
	else:
		_body.sprite_frames = load(path) as SpriteFrames
	_has_skill_anim = _body.sprite_frames.has_animation(config.skill_anim)
	_body.offset.y = -float(config.foot_offset)
	_body.scale = Vector2.ONE * float(config.scale)
	add_child(_body)
	_body.play(&"walk")


## 1. 同时计算两种攻击的冷却。
## 2. 前摇结束才出手，收招后再靠近。
## 3. 走到近处停步，优先使用技能。
## 4. 显示招式名，从头播放攻击动作。
func advance(delta: float, player_pos: Vector2) -> void:
	# 步骤1：主场景顿帧时不会推进这里。
	if phase == Phase.DEAD:
		return
	_clock += delta
	_pounce_cd = maxf(0.0, _pounce_cd - delta)
	_slam_cd = maxf(0.0, _slam_cd - delta)
	_left = maxf(0.0, _left - delta)
	_body.queue_redraw()
	# 步骤2：倒计时结束后只结算一次。
	if phase == Phase.POUNCE or phase == Phase.SLAM:
		_wind_up()
		return
	if phase == Phase.RECOVER:
		if not _has_skill_anim:
			var weight := pow(_left / RECOVERY, 2.0)
			_body.position = Vector2(24.0, 4.0) * weight
			_body.rotation = 0.16 * weight
		if _left > 0.0:
			return
		_body.position = Vector2.ZERO
		_body.rotation = 0.0
		phase = Phase.APPROACH
		skill_hint = ""
	# 步骤3：从左边走近，停在主角挥棒范围内。
	var stop_x := player_pos.x - float(definition.reach)
	if position.x < stop_x:
		position.x = move_toward(position.x, stop_x, float(definition.speed) * delta)
		if _body.animation != &"walk" or not _body.is_playing():
			_body.play(&"walk")
		return
	_body.pause()
	if _slam_cd <= 0.0:
		phase = Phase.SLAM
		_attack = definition.slam
		_slam_cd = float(_attack.cooldown)
	elif _pounce_cd <= 0.0:
		phase = Phase.POUNCE
		_attack = definition.pounce
		_pounce_cd = float(_attack.cooldown)
	else:
		return
	# 步骤4：每次都从起手帧开始，避免接着上次的动作播。
	skill_hint = ("蓄力 · " if phase == Phase.SLAM else "快攻 · ") + String(_attack.name)
	if _has_skill_anim:
		_body.position = Vector2.ZERO
		_body.rotation = 0.0
		_body.stop()
		_body.play(definition.skill_anim)
	_left = float(_attack.windup)
	_center = player_pos - position
	if phase == Phase.SLAM:
		_center.x *= 0.5
	queue_redraw()


## 1. 按剩余时间摆出蓄力动作。
## 2. 时间到就收起红圈并结算一次。
func _wind_up() -> void:
	# 步骤1：只有缺少专属攻击帧时才用程序摆动。
	var progress := 1.0 - _left / float(_attack.windup)
	var slam := phase == Phase.SLAM
	if not _has_skill_anim:
		var lift := sin(PI * minf(progress / 1.6, 0.5))
		var strike := smoothstep(0.8, 1.0, progress)
		var start := Vector2(-10, -62) if slam else Vector2(-18, 3)
		_body.position = (start * lift).lerp(Vector2(24, 4), strike)
		_body.rotation = lerpf(-0.16 * lift, 0.16, strike)
	queue_redraw()
	# 步骤2：落点固定在开始蓄力的位置。
	if _left <= 0.0:
		phase = Phase.RECOVER
		_left = RECOVERY
		skill_hint = ""
		impact.emit(position + _center, float(_attack.radius), int(_attack.damage), slam)


## 1. 返回当前生效防御力（盾卫破盾后防御从 60 骤降到 15）。
func current_def() -> int:
	# 步骤1：破盾后立即切换为破盾防御。
	if shield_broken:
		return int(definition.get("broken_def", definition.get("def", 0)))
	return int(definition.get("def", 0))


## 1. 触发破盾：防御骤降并让 Boss 陷入 1.6 秒眩晕硬直。
func break_shield() -> void:
	# 步骤1：同一场战斗只触发一次破盾硬直。
	if shield_broken or phase == Phase.DEAD:
		return
	shield_broken = true
	phase = Phase.RECOVER
	_left = 1.6
	skill_hint = "破盾眩晕！"
	_body.pause()
	queue_redraw()


## 1. 让命中点跟随身体移动和转动。
func hit_offset() -> Vector2:
	# 步骤1：配置已按显示尺寸换算，不再缩放。
	var offset: Vector2 = definition.hit_offset
	return _body.position + offset.rotated(_body.rotation)


## 1. 扣血闪白，不打断正在蓄力的技能。
## 2. 倒下时取消预警，淡出后移除。
func take_damage(amount: int) -> void:
	# 步骤1：飘字和吸血共用这份生命值。
	target.hp = maxi(0, int(target.hp) - amount)
	_body.modulate = Color(1.8, 1.65, 1.45)
	_body.create_tween().tween_property(_body, "modulate", Color.WHITE, 0.12)
	if int(target.hp) > 0:
		return
	# 步骤2：在飞的铁管也能识别已死亡的目标。
	target.dead = true
	phase = Phase.DEAD
	skill_hint = ""
	queue_redraw()
	_body.pause()
	var fall := create_tween().set_parallel()
	fall.tween_property(_body, "position", Vector2.ZERO, 0.18)
	fall.tween_property(_body, "rotation", -1.28, 0.35)
	fall.tween_property(self, "modulate:a", 0.0, 0.32).set_delay(0.18)
	fall.chain().tween_callback(queue_free)


## 1. 按公路透视画出真实落点。
## 2. 内圈涨满时砸地。
func _draw() -> void:
	# 步骤1：扑击小圈，震地大圈。
	if phase != Phase.POUNCE and phase != Phase.SLAM:
		return
	var radius := float(_attack.radius)
	var progress := 1.0 - _left / float(_attack.windup)
	draw_set_transform(_center, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, radius, Color("#ec352837"))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 96, Color("#831c18"), 11.0, true)
	draw_arc(Vector2.ZERO, radius, 0, TAU, 96, Color("#ff6246"), 6.0, true)
	# 步骤2：亮边随蓄力逼近外圈。
	draw_circle(Vector2.ZERO, radius * progress, Color("#ff362f66"))
	draw_arc(Vector2.ZERO, radius * progress, 0, TAU, 96, Color("#ffd4a0"), 4.0, true)


## 1. 给左肩装上闪烁的警示灯。
## 2. 在双手前画出缺角的橘白路障。
## 3. 加上铆钉、磕痕和裂缝。
func _draw_gear() -> void:
	# 步骤1：震地时警示灯闪得更快。
	var lamp := Vector2(-86, -180)
	var pulse := 0.5 + 0.5 * sin(_clock * (26.0 if phase == Phase.SLAM else 6.0))
	_body.draw_circle(lamp, 33 + pulse * 13, Color(1, 0.58, 0.12, 0.12 + pulse * 0.22))
	_body.draw_circle(lamp, 21, INK)
	_body.draw_circle(lamp, 16, Color("#ed552b").lerp(Color("#ffdc55"), pulse))
	_body.draw_circle(lamp + Vector2(-5, -6), 5, Color("#fff5cb"))
	_body.draw_line(lamp + Vector2(-25, 16), lamp + Vector2(25, 16), INK, 13)
	_body.draw_line(lamp + Vector2(-20, 15), lamp + Vector2(20, 15), Color("#95705a"), 5)
	# 步骤2：盾牌斜靠在手臂上，露出脸和鞋。
	_body.draw_set_transform(Vector2(79, -101), -0.12)
	var rim := PackedVector2Array([
		Vector2(-76,-46), Vector2(-66,-56), Vector2(23,-56), Vector2(31,-44),
		Vector2(42,-56), Vector2(72,-56), Vector2(79,-48), Vector2(79,15),
		Vector2(66,23), Vector2(78,30), Vector2(70,51), Vector2(-64,51), Vector2(-76,40),
	])
	_body.draw_colored_polygon(rim, Color("#e96b34"))
	for x in [-45, 0, 45]:
		_body.draw_colored_polygon(PackedVector2Array([
			Vector2(x, -36), Vector2(x + 24, -36), Vector2(x - 1, 30), Vector2(x - 25, 30),
		]), Color("#fff0ce"))
	# 步骤3：沿破口描深色粗线。
	rim.append(rim[0])
	_body.draw_polyline(rim, INK, 8.0, true)
	_body.draw_line(Vector2(-65, 40), Vector2(64, 40), Color("#ac4127"), 7)
	_body.draw_line(Vector2(-61, -46), Vector2(13, -46), Color("#ffb663"), 5)
	for x in [-62, 62]:
		_body.draw_circle(Vector2(x, -21), 7, INK)
		_body.draw_circle(Vector2(x, -23), 4, Color("#dac6a5"))
	_body.draw_polyline(PackedVector2Array([
		Vector2(31,-44), Vector2(18,-23), Vector2(28,-22), Vector2(12,-2),
	]), INK, 4.0, true)
