# 需求：桌边末日第一版垂直切片
# 功能：控制街区战斗、物资掉落、章节推进与桌面窗口。
# @author liusai
extends Node2D

const DeskHud := preload("res://scripts/vertical_slice/desk_hud.gd")
const EquipSystem := preload("res://scripts/vertical_slice/equip_system.gd")
const SkillSystem := preload("res://scripts/vertical_slice/skill_system.gd")
const BossSystem := preload("res://scripts/vertical_slice/boss_system.gd")
const ArchiveSystem := preload("res://scripts/vertical_slice/archive_system.gd")
const WeatherSystem := preload("res://scripts/vertical_slice/weather_system.gd")
const SoundBank := preload("res://scripts/vertical_slice/sound_bank.gd")
const TALENTS := EquipSystem.TALENTS
const PIPE_FLIGHT_TIME := 0.78

const VIEW_SIZE := Vector2(1280.0, 720.0)
const VIGNETTE_Z := 64
const GROUND_Y := 676.0
const CURB_HEIGHT := VIEW_SIZE.y - GROUND_Y
const SKY_LIFT := 32.0
# 原图从第 540 行开始露出旧路沿。
const WALL_FOOT_Y := 540.0
const WALL_SCALE := 0.82
const STORE_BLOCK_SCALE := 0.56
const STORE_BLOCK_GROUND_SINK := 3.0
const STREET_BLOCK_OVERLAP := 16.0
const LAMP_SCALE := 0.75
# 只压低预警圈，横向攻击距离保持原样。
const WARNING_SCALE_Y := 0.58
const HEAVY_VISUAL_SCALE := 0.84
# 后脚也走进画面后再扬尘。
const ENTRY_STEP_X := 42.0
const SUNSET_DIR := "res://UI/Assets/Environment/Stages/SunsetLayers/"
const CAMP_DIR := "res://UI/Assets/Environment/Camp/"
const RV_LV1_FILE := "rv_lv1_van.png"
const RV_LV2_FILE := "rv_lv2_bus.png"
const RV_LV1_SCALE := 0.42
const RV_LV2_SCALE := 0.58
const RV_GROUND_SINK := 4.0
const PLAYER_STREET_X := 880.0
const FLOCK_DURATION := 12.0
const FLOCK_OFFSETS: Array[Vector2] = [Vector2.ZERO, Vector2(24, -10), Vector2(38, 9)]
const PLAYER_SCALE := 0.39
const WALK_FPS := 6.4
const WALK_STEP_FRAMES := 3
const WALK_DUST_INTERVAL := WALK_STEP_FRAMES / WALK_FPS
# 鞋底第462行，按落地后跟到离地脚尖估算。
# 两步分别为405-356和427-349像素。
const WALK_STEP_PIXELS := (49.0 + 78.0) * 0.5 * PLAYER_SCALE
const ROAD_SPEED := WALK_STEP_PIXELS / WALK_DUST_INTERVAL
const WALL_SPEED := ROAD_SPEED * 0.5
# 保留纸箱原来的靠近速度，不随路速翻倍。
const CRATE_SPEED := 26.0 * 2.2
const CAT_NEAR := 114.0
const ROADSIDE_MARGIN := 220.0
const ROAD_DETAIL_PERIOD := VIEW_SIZE.x + 2.0 * ROADSIDE_MARGIN
const CAT_FADE_TIME := 0.55
const CAT_OPENING_TIME := 4.0
const CAT_MIDPOINT_TIME := 10.0
const CAT_CLEAR_TIME := 9.0
const CAT_SCALE := 0.22
const CAT_PET_COOLDOWN := 1.2
enum CatVisit { OPENING, MIDPOINT, CLEAR }
const SHAKE_MARGIN := 12.0
const CHAPTER_TITLES := [
	"没关灯的街角", "停在半路的早高峰", "风干的晒衣场", "打烊后的小诊所",
	"起雾的儿童乐园", "长锈的汽修铺", "拉上帘的旧实验楼", "零号温室",
]
const PLAYER_ATTACK_RANGE := 142.0
const PLAYER_ATTACK_COOLDOWN := 0.25
const SHIELD_REACH_BONUS := 26.0
enum Strike { NORMAL, HEAVY, THROW }
enum PlayerSpark { LEVEL_UP, BANDAGE, CHAPTER_CLEAR }
enum Impact { BAT, AXE, PIPE, BLOCK, BREAK_SHIELD, PROJECTILE }

const ZOMBIE_FRAMES := [
	preload("res://UI/Assets/Enemies/GPT_Zombies/zombie_helmet_frames.tres"),
	preload("res://UI/Assets/Enemies/GPT_Zombies/zombie_rag_frames.tres"),
	preload("res://UI/Assets/Enemies/GPT_Zombies/zombie_box_frames.tres"),
]
const ZOMBIE_SCALE := Vector2.ONE * 0.39
const ZOMBIE_TYPE_SCALES := [1.05, 0.86, 0.98]
const PLAYER_FRAMES_PATH := "res://UI/Assets/Characters/Player/Config/player_gpt_frames.tres"
const PLAYER_SB_FRAMES_PATH := "res://UI/Assets/Characters/Player/Config/player_shield_breaker_frames.tres"
const PLAYER_AXE_FRAMES_PATH := "res://UI/Assets/Characters/Player/Config/player_fire_axe_frames.tres"
const HIT_TEX := preload("res://UI/Assets/Effects/melee_hit_01.png")
const CAT_GREY_FRAMES_PATH := "res://UI/Assets/Companions/Cat_Grey/cat_grey_frames.tres"
const CRATE_TEX := preload("res://UI/Assets/Environment/Props/Roadside/scavenge_crate.png")
# 箱面 240×196，按 0.42 缩放，去掉透明边和光晕。
const CRATE_BODY := Rect2(-50, -82, 100, 82)
const GOLD_STAR: Array[Vector2] = [
	Vector2(0, -8), Vector2(1.8, -2), Vector2(6, 0), Vector2(1.8, 2),
	Vector2(0, 8), Vector2(-1.8, 2), Vector2(-6, 0), Vector2(-1.8, -2),
]
const BANDAGE_ICON_TEX := preload("res://UI/Assets/UI/Icons/skill_bandage.png")
const UNLOCK_PATH := "user://desk_slice_unlocks.json"
const SAVE_PATH := "user://desk_slice_save.json"
const MAX_BANDAGES := 9
const BANDAGE_HEAL_PCT := 30
const BANDAGE_THRESHOLD := 70
const BANDAGE_COOLDOWN := 6.0
const CRATE_KILL_INTERVAL := 3
const EXP_PER_ZOMBIE := 12
const EXP_PER_CRATE := 15
const WATCH_KILLS := 3
const MAP_KILLS := 6
const DAMAGE_DISPLAY_SECONDS := 3.0
const LOW_HP_PERCENT := 35
const HEARTBEAT_SECONDS := 1.35
const FOCUS_FULL_HOLD := 0.45
const HP_BAR_SIZE := Vector2(78.0, 8.0)
const HP_FILL_SIZE := HP_BAR_SIZE - Vector2(2.0, 2.0)

const MAX_ZOMBIES := 3
const ZOMBIE_SPAWN_INTERVAL := 2.2
const ZOMBIE_SPEED := 68.0
const CH1_ZOMBIE_SPEEDS := [68.0, 72.0, 64.0]
const CH1_ZOMBIE_HP := 108
const CH1_ZOMBIE_DAMAGE := 10
const CH1_ATTACK_INTERVAL := 1.32
const CH1_BANDAGE_CHANCE := 0.10
const CH1_CRATE_BANDAGE_CHANCE := 0.45
const ZOMBIE_MAX_HP := 100
const ZOMBIE_ATTACK_RANGE := 125.0
const ZOMBIE_DAMAGE := 8
const ZOMBIE_ATTACK_INTERVAL := 1.45
const ZOMBIE_WINDUP_TIME := 0.16
const SHIELD_BLOCK_TEXT_INTERVAL := 2.4

# 策划案 v1.0 章节 ProgressNeed 数值
const CHAPTER_NEEDS := [180, 270, 400, 540, 675, 765, 810, 900]

class FallingLeaf extends Polygon2D:
	var velocity: Vector2
	var phase: float
	var frequency: float
	var amplitude: float
	var spin: float
	var flip_speed: float


const ROOFS := [Vector2(58, 195), Vector2(676, 242), Vector2(1218, 199)]
const LEAF_COLORS := [Color("ed8736"), Color("efbc53"), Color("945136"), Color("d89b60"), Color("dfcfb2")]
var leaf_shapes := [
	PackedVector2Array([Vector2(-8,2), Vector2(-4,-1), Vector2(2,-2), Vector2(8,-1), Vector2(2,1), Vector2(-5,2)]),
	PackedVector2Array([Vector2(-6,0), Vector2(-3,-4), Vector2(1,-4), Vector2(5,-2), Vector2(7,1), Vector2(3,4), Vector2(-2,4)]),
	PackedVector2Array([Vector2(-6,3), Vector2(-4,0), Vector2(-6,-3), Vector2(-1,-2), Vector2(0,-6), Vector2(2,-2), Vector2(7,-3), Vector2(4,1), Vector2(5,3), Vector2(0,4), Vector2(-2,6), Vector2(-2,3)]),
	PackedVector2Array([Vector2(-5,-3), Vector2(4,-2), Vector2(5,2), Vector2(1,3), Vector2(-4,2)]),
]
var leaves: Array[FallingLeaf] = []
var event_rng := RandomNumberGenerator.new()
var next_gust := 3.7
var gust_start := -2.0
var alarm: Sprite2D
var sun_glow: Sprite2D
var lamp_light: Node2D
var lamp_moth_near: Sprite2D
var lamp_moth_far: Sprite2D
var shoe_shadow := _make_shoe_shadow()
var beacon: Sprite2D
var next_alarm := 1.5
var alarm_start := 0.0
var alarm_count := 0

var player_frames: SpriteFrames
var player_sb_frames: SpriteFrames
var player_axe_frames: SpriteFrames
var next_zombie_index := 0

var world_root: Node2D
var sky_layer := Node2D.new()
var vignette := ColorRect.new()
var pinned_before_transparency := false
var wall_ribbon: Node2D
var road: Sprite2D
var wall_weather_mat: ShaderMaterial
var street_blocks: Array[Dictionary] = []
var road_sample_x: float
# 保留旧场景的道具字段，不再生成前景杂物。
var props: Array[Dictionary] = []
var prop_textures: Array[Texture2D] = []
var roadside_props: Array[Sprite2D] = []
var road_details := Node2D.new()
var street_lamp: Node2D
var skyline_sprite: Sprite2D
var weather_system := WeatherSystem.new()
var camp_root: Node2D
var camp_rv: Sprite2D
var camp_shadow: Node2D
var camp_lights: Array[Node2D] = []
var camp_active := false
var camp_rv_level := 1
var actor_weather_mat: ShaderMaterial
var prop_rng := RandomNumberGenerator.new()
var mist: Sprite2D
var flock: Node2D
var flock_time := 0.0
var flock_count := 0
var next_flock_at := 0.0
var sky_time := 0.0
var sky_rng := RandomNumberGenerator.new()
var player_node: Node2D
var player_sprite: AnimatedSprite2D
var hp_holder := Node2D.new()
var heart := Node2D.new()
var heart_phase := 0.0
var player_hp_bar: Panel
var player_focus_bar: Panel
var player_hp_trail: Panel
var hp_trail_tween: Tween
var player_hp_label: Label
var equip_system := EquipSystem.new()
var skill_system := SkillSystem.new()
var pipe_flight := {}
var combat_rng := RandomNumberGenerator.new()
var equipped := EquipSystem.initial_equipment()
var bag: Array = []
var talent_id := ""
var stats := EquipSystem.calc_stats_with_talent(equipped, talent_id)
var player_hp := EquipSystem.BASE_HP
var has_dropped_equip := false
var save_read_failed := false
var player_attacking := false
var player_skill_anim := false
var swap_pending := false
var player_hit_done := false
var pending_skill: Dictionary = {}
var pending_skill_fired := false
var player_cd := 0.0
var wall_cat := AnimatedSprite2D.new()
var cat_visits: Array[CatVisit] = []
var cat_opening_pending := false
var cat_visit := CatVisit.OPENING
var cat_elapsed := 0.0
var cat_time_left := 0.0
var cat_masks: Dictionary[Texture2D, BitMap] = {}
var cat_hop: Tween
var next_cat_pet := 0.0

var zombies: Array[Dictionary] = []
var boss: BossSystem
var boss_defeated_count := 0
var boss_kill_offset := 0
var mini_boss_defeated_count := 0
var mini_boss_kill_offset := 0
var last_chapter_cleared := false
var spawn_timer := 0.45

var parts := 0
var bandages := 3
var bandage_cd := 0.0
var player_level := 1
var player_exp := 0
var unlocked_blueprints: Array[String] = []
var shield_retreated := false
var shield_hint_cd := 0.0
var shield_block_text_cd := 0.0
var shield_break_shown := false
var kills_since_crate := 0
var crates_opened := 0
var active_crate: Node2D = null
var opening_crate: Node2D
var kills := 0
var collected_archives: Array[String] = []
var fresh_run := "--desk-fresh" in OS.get_cmdline_user_args()
var watch_unlocked := false
var map_unlocked := false
var watch_display_left := 0.0
var chapter_idx := 0
var chapter_progress := 0

var hud := DeskHud.new()
var sound_bank := SoundBank.new()

var shake_timer := 0.0
var shake_power := 0.0
var hitstop_timer := 0.0


## 1. 加载资源，搭好场景并恢复道具。
## 1.1. 调试换武器也要留空位并分配编号。
## 1.2. 按调试参数或已保存的进度放出 Boss。
## 2. 从前到后放出三款丧尸。
func _ready() -> void:
	# 步骤1：加载主角并搭好场景。
	add_child(sound_bank)
	_restore_progress()
	stats = EquipSystem.calc_stats_with_talent(equipped, talent_id, player_level)
	player_hp = stats.max_hp
	player_frames = load(PLAYER_FRAMES_PATH) as SpriteFrames
	player_sb_frames = load(PLAYER_SB_FRAMES_PATH) as SpriteFrames
	player_axe_frames = load(PLAYER_AXE_FRAMES_PATH) as SpriteFrames
	world_root = Node2D.new()
	add_child(world_root)
	_build_background()
	_build_player()
	_build_wall_cat()
	_build_hud()
	_restore_unlocks()
	# 步骤1.1：上次在拾取动画中退出就补发道具。
	if kills >= WATCH_KILLS and not watch_unlocked:
		_equip_watch()
	if kills >= MAP_KILLS and not map_unlocked:
		_unfold_map()
	# 步骤1.1：满包不发调试武器，避免丢装备。
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	const PIPE_ID := "ch1_shield_breaker"
	if "--desk-pipe" in args and not EquipSystem.owns_blueprint_item(PIPE_ID, equipped, bag):
		if EquipSystem.has_bag_space(bag):
			if PIPE_ID not in unlocked_blueprints:
				unlocked_blueprints.append(PIPE_ID)
			parts += int(EquipSystem.BLUEPRINTS[PIPE_ID].cost_parts)
			_craft_blueprint(PIPE_ID)
			player_hp = stats.max_hp
		else:
			hud.show_banner("背包已满，请先为原武器腾出一格")
	if "--desk-axe" in args:
		if EquipSystem.add_to_bag(bag, equipped.weapon):
			equipped.weapon = {"id": equip_system.next_item_id, "slot": "weapon", "quality": 1,
				"name": "消防斧", "base": {"atk": 8}, "affixes": {"crit": 3}}
			equip_system.next_item_id += 1
			_apply_build_changes()
			player_hp = stats.max_hp
		else:
			hud.show_banner("背包已满，请先为原武器腾出一格")
	# 步骤1.2：调试只跳过这一次出场等待。
	if "--desk-boss" in args:
		_spawn_boss(BossSystem.CH1)
	elif "--desk-miniboss" in args:
		_spawn_boss(BossSystem.CH1_MINI)
	else:
		_spawn_due_boss()
	if boss != null:
		return
	# 步骤2：开局三只丧尸从屏幕左侧外依次走入画面，不凭空闪现。
	_spawn_zombie(-110.0)
	_spawn_zombie(-250.0)
	_spawn_zombie(-390.0)


## 1. 退场时停止血条残影。
## 2. 停止丧尸扑击和受击动画，放开引用。
func _exit_tree() -> void:
	# 步骤1：子节点离树后不再更新它们。
	if hp_trail_tween and hp_trail_tween.is_valid():
		hp_trail_tween.kill()
	hp_trail_tween = null
	# 步骤2：倒地动作由丧尸节点自行回收。
	for zombie in zombies:
		var motion: Tween = zombie.get("motion")
		if motion and motion.is_valid():
			motion.kill()
		zombie.erase("motion")


## 1. 将天空和远景特效放到同一层。
## 2. 将墙脚对齐地面，裁掉原图旧路沿。
## 3. 画薄台沿、木牌、路灯和暗角。
func _build_background() -> void:
	# 步骤1：只上移远景，街景仍跟随震屏。
	add_child(sky_layer)
	var skyline := Sprite2D.new()
	skyline.texture = _stage_texture(SUNSET_DIR + "layer1_sky.jpg")
	skyline.centered = false
	skyline.scale = Vector2.ONE * ((VIEW_SIZE.y + 2.0 * SHAKE_MARGIN) / skyline.texture.get_height())
	skyline.position = (VIEW_SIZE - skyline.texture.get_size() * skyline.scale) * 0.5
	skyline.position.y -= SKY_LIFT
	skyline.z_index = -102
	skyline_sprite = skyline
	sky_layer.add_child(skyline)
	_build_sky(skyline)

	# 步骤2：保留墙面墨线，让墙脚落在台沿上。
	var contrast := Shader.new()
	contrast.code = """
		shader_type canvas_item;
		uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
		uniform float wet_amount : hint_range(0.0, 1.0) = 0.0;
		uniform float ember_amount : hint_range(0.0, 1.0) = 0.0;
		void fragment() {
			vec3 col = max((COLOR.rgb - 0.28) * 1.10 + 0.28, vec3(0.0));
			vec2 uv1 = UV - vec2(0.0, 10.0 * TEXTURE_PIXEL_SIZE.y);
			vec2 uv2 = UV - vec2(0.0, 22.0 * TEXTURE_PIXEL_SIZE.y);
			float a1 = uv1.y < 0.0 ? 0.0 : texture(TEXTURE, uv1).a;
			float a2 = uv2.y < 0.0 ? 0.0 : texture(TEXTURE, uv2).a;
			float top_edge = clamp((1.0 - a1) * 0.78 + (1.0 - a2) * 0.52, 0.0, 1.0);
			float grit = fract(sin(dot(floor(UV * 360.0), vec2(12.9898, 78.233))) * 43758.5453);
			float snow_mask = smoothstep(0.22, 0.66, top_edge + (grit - 0.5) * 0.22) * snow_amount;
			// 雨天湿润：压暗吸水的墙砖与金属，并在朝上边缘泛冷湿微光
			col = mix(col, col * vec3(0.74, 0.78, 0.88), wet_amount * 0.66);
			col += vec3(0.18, 0.23, 0.32) * top_edge * wet_amount * 0.62;
			// 大火余烬：底部泛出暖红火光与微弱烟熏感
			col += vec3(0.22, 0.07, 0.02) * ember_amount * smoothstep(0.45, 0.95, UV.y);
			// 冬季/飘雪：砖墙顶、锈车顶、油桶盖盖上厚实自然积雪
			col = mix(col, vec3(0.91, 0.95, 1.0), snow_mask * 0.94);
			COLOR.rgb = col;
		}
	"""
	var street_ink := ShaderMaterial.new()
	street_ink.shader = contrast
	wall_weather_mat = street_ink
	_build_street_blocks()

	# 步骤3：台沿比窗口多铺一圈，震屏时不露底。
	road = Sprite2D.new()
	road.position.y = GROUND_Y
	road.z_index = -98
	road.draw.connect(_draw_curb)
	world_root.add_child(road)
	_build_roadside_props()
	_build_street_lamp()
	weather_system.setup(GROUND_Y)
	var actor_sh := Shader.new()
	actor_sh.code = """
		shader_type canvas_item;
		uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
		uniform float wet_amount : hint_range(0.0, 1.0) = 0.0;
		void fragment() {
			vec4 c = COLOR;
			// 检测角色头盔、肩膀、背包和丧尸帽子顶部的朝上边缘
			float up1 = texture(TEXTURE, UV - vec2(0.0, 9.0 * TEXTURE_PIXEL_SIZE.y)).a;
			float up2 = texture(TEXTURE, UV - vec2(0.0, 19.0 * TEXTURE_PIXEL_SIZE.y)).a;
			float top_cap = clamp((1.0 - up1) * 0.78 + (1.0 - up2) * 0.48, 0.0, 1.0);
			// 只落在头顶、肩膀、背包等上半身朝上处，不糊靴子
			float upper_mask = 1.0 - smoothstep(0.72, 0.90, UV.y);
			float snow_cap = smoothstep(0.26, 0.68, top_cap) * upper_mask * snow_amount;
			// 下雨淋湿：角色略微压暗并沿头盔/肩膀顶泛出冷湿高光
			c.rgb = mix(c.rgb, c.rgb * vec3(0.84, 0.88, 0.96), wet_amount * 0.42);
			c.rgb += vec3(0.24, 0.30, 0.40) * top_cap * upper_mask * wet_amount * 0.68;
			// 下雪落雪：头盔、帽子和肩膀顶自然落一层轻雪，不糊住五官和墨线
			c.rgb = mix(c.rgb, vec3(0.94, 0.97, 1.0), snow_cap * 0.86);
			COLOR = c;
		}
	"""
	actor_weather_mat = ShaderMaterial.new()
	actor_weather_mat.shader = actor_sh
	weather_system.z_index = VIGNETTE_Z - 1
	add_child(weather_system)
	_build_camp()
	_build_vignette()


## 1. 创建默认隐藏的房车大本营节点，挂上与街区共用的天气着色器。
## 2. 按当前房车等级加载贴图并布置遮阳棚暖灯光晕。
func _build_camp() -> void:
	# 步骤1：房车停在街区和路沿前面、主角身后。
	camp_root = Node2D.new()
	camp_root.visible = false
	camp_root.z_index = 4
	world_root.add_child(camp_root)

	camp_shadow = Node2D.new()
	camp_shadow.draw.connect(func() -> void:
		var rx := 315.0 if camp_rv_level == 1 else 455.0
		camp_shadow.draw_set_transform(Vector2(rx, GROUND_Y + 2.0), 0.0, Vector2(rx, 18.0))
		camp_shadow.draw_circle(Vector2.ZERO, 1.0, Color(0.06, 0.04, 0.08, 0.46))
	)
	camp_root.add_child(camp_shadow)

	camp_rv = Sprite2D.new()
	camp_rv.centered = false
	camp_rv.material = wall_weather_mat
	camp_root.add_child(camp_rv)
	_apply_rv_level()


## 1. 按房车等级切换贴图、比例和贴地位置。
## 2. 重新放置遮阳棚暖黄串灯光晕。
## 3. 若当前就在营地，把主角移到新遮阳棚下。
func _apply_rv_level() -> void:
	# 步骤1：两版房车保持同样车身高度，Lv.2 车身更长。
	if not is_instance_valid(camp_rv):
		return
	var is_lv2 := camp_rv_level >= 2
	var file := RV_LV2_FILE if is_lv2 else RV_LV1_FILE
	var sc := RV_LV2_SCALE if is_lv2 else RV_LV1_SCALE
	var tex := _stage_texture(CAMP_DIR + file)
	camp_rv.texture = tex
	camp_rv.scale = Vector2.ONE * sc
	var rv_x := 40.0 if is_lv2 else 52.0
	var rv_y := GROUND_Y - tex.get_height() * sc + RV_GROUND_SINK
	camp_rv.position = Vector2(rv_x, rv_y)
	camp_shadow.position.x = rv_x
	camp_shadow.queue_redraw()
	# 步骤2：清理旧灯晕，沿新遮阳棚底边挂上暖黄光点。
	for node in camp_lights:
		if is_instance_valid(node):
			node.queue_free()
	camp_lights.clear()
	var bulb_y := GROUND_Y - (168.0 if is_lv2 else 174.0)
	var start_x := rv_x + (625.0 if is_lv2 else 430.0)
	var count := 6 if is_lv2 else 4
	var gap := 54.0 if is_lv2 else 56.0
	for i in count:
		var glow := _add_warm_light(camp_root, Vector2(start_x + i * gap, bulb_y),
			Vector2(96, 86), Color(1.0, 0.72, 0.34, 0.24))
		glow.z_index = 2
		camp_lights.append(glow)
	# 步骤3：停靠中切换车型时，同步调整主角站位。
	if camp_active and is_instance_valid(player_node):
		player_node.position.x = 815.0 if is_lv2 else 605.0


## 1. 切换街道前进模式与房车大本营休息模式。
## 2. 进营地时暂隐敌人、纸箱和路猫，主角站到遮阳棚下。
## 3. 回街上时恢复原画面和站位，不丢失当前进度。
func _toggle_camp() -> void:
	# 步骤1：切换状态并同步左下角按钮文字。
	camp_active = not camp_active
	camp_root.visible = camp_active
	hud.set_camp_state(camp_active)
	# 步骤2：进营地时暂停战斗画面，让主角面向营地休息。
	if camp_active:
		if is_instance_valid(street_lamp):
			street_lamp.hide()
		if is_instance_valid(active_crate):
			active_crate.hide()
		if is_instance_valid(wall_cat):
			wall_cat.hide()
		for z in zombies:
			if is_instance_valid(z.node):
				(z.node as Node2D).hide()
		if boss != null and is_instance_valid(boss):
			boss.hide()
		player_node.position.x = 815.0 if camp_rv_level >= 2 else 605.0
		player_sprite.flip_h = false
		player_sprite.play(&"idle")
		var lv_name := "Lv.2 加长大巴房车" if camp_rv_level >= 2 else "Lv.1 露营面包车"
		hud.show_banner("房车营地 · %s（C 返回，V 换车型）" % lv_name, 17)
	else:
		# 步骤3：回街上时恢复街道物件和敌人显示。
		if is_instance_valid(street_lamp):
			street_lamp.show()
		if is_instance_valid(active_crate) and boss == null:
			active_crate.show()
		for z in zombies:
			if is_instance_valid(z.node):
				(z.node as Node2D).show()
		if boss != null and is_instance_valid(boss):
			boss.show()
		player_node.position.x = PLAYER_STREET_X
		_play_player_walk()
		hud.show_banner("回到街道，继续出发", 17)


## 1. 在房车营地内切换 Lv.1 露营面包车与 Lv.2 加长大巴房车。
func _cycle_rv_level() -> void:
	# 步骤1：只在营地模式生效，方便预览升级前后造型。
	if not camp_active:
		return
	camp_rv_level = 2 if camp_rv_level == 1 else 1
	_apply_rv_level()
	var lv_name := "Lv.2 加长大巴房车" if camp_rv_level >= 2 else "Lv.1 露营面包车"
	hud.show_banner("已切换 · %s" % lv_name, 17)


## 1. 用矩形覆盖场景，鼠标操作交给下层。
## 2. 从画面边缘向四角渐变，不采样屏幕。
func _build_vignette() -> void:
	# 步骤1：暗角不跟随震屏，留在默认画布。
	var edge := vignette
	edge.size = VIEW_SIZE
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.z_index = VIGNETTE_Z
	# 步骤2：上沿偏蓝，下沿偏褐，中心全透。
	var shader := Shader.new()
	shader.code = """
		shader_type canvas_item;
		render_mode unshaded;
		void fragment() {
			vec2 p = UV * 2.0 - 1.0;
			float shade = smoothstep(0.40, 2.0, dot(p, p));
			vec3 ink = mix(vec3(0.075, 0.065, 0.14), vec3(0.15, 0.075, 0.07), UV.y);
			COLOR = vec4(ink, 0.31 * shade);
		}
	"""
	var veil := ShaderMaterial.new()
	veil.shader = shader
	edge.material = veil
	add_child(edge)


## 1. 优先读取已导入的纹理。
## 2. 首次导入前直接读取原图。
func _stage_texture(path: String) -> Texture2D:
	# 步骤1：编辑器导入后复用缓存。
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	# 步骤2：支持直接启动新场景。
	return ImageTexture.create_from_image(Image.load_from_file(path))


## 1. 创建街区父节点并加载铁网围墙与 24H 便利店贴图。
## 2. 按废车铁网→便利店→废车铁网的顺序从右向左排成循环街区。
## 3. 共用天气着色器，让所有街区同步积雪和雨湿。
func _build_street_blocks() -> void:
	# 步骤1：街区共用一个父节点统一调整昼夜色温。
	wall_ribbon = Node2D.new()
	wall_ribbon.modulate = Color(0.76, 0.70, 0.75, 0.98)
	world_root.add_child(wall_ribbon)
	street_blocks.clear()
	var fence_tex := _stage_texture(SUNSET_DIR + "layer2_wall.png")
	var store_tex := _stage_texture(SUNSET_DIR + "block_store_24h.png")
	var fence_step := fence_tex.get_width() * WALL_SCALE - STREET_BLOCK_OVERLAP
	var store_step := store_tex.get_width() * STORE_BLOCK_SCALE - STREET_BLOCK_OVERLAP
	# 步骤2：开场停在废车铁网，往左滑几秒就会遇到 24H 便利店。
	var fence_a_x := -150.0
	var store_x := fence_a_x - store_step
	var fence_b_x := store_x - fence_step
	var specs := [
		{
			"tex": fence_tex, "x": fence_a_x, "scale": WALL_SCALE, "z": -100,
			"y": GROUND_Y - WALL_FOOT_Y * WALL_SCALE, "region": true, "step": fence_step,
		},
		{
			"tex": store_tex, "x": store_x, "scale": STORE_BLOCK_SCALE, "z": -99,
			"y": GROUND_Y - store_tex.get_height() * STORE_BLOCK_SCALE + STORE_BLOCK_GROUND_SINK,
			"region": false, "step": store_step,
		},
		{
			"tex": fence_tex, "x": fence_b_x, "scale": WALL_SCALE, "z": -100,
			"y": GROUND_Y - WALL_FOOT_Y * WALL_SCALE, "region": true, "step": fence_step,
		},
	]
	# 步骤3：按顺序创建街区精灵并记录横向步长，方便滚动时回收。
	for spec in specs:
		var sp := Sprite2D.new()
		var tex: Texture2D = spec["tex"]
		sp.texture = tex
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		sp.centered = false
		sp.scale = Vector2.ONE * float(spec["scale"])
		sp.position = Vector2(float(spec["x"]), float(spec["y"]))
		sp.z_index = int(spec["z"])
		if bool(spec["region"]):
			sp.region_enabled = true
			sp.region_rect = Rect2(0, 0, tex.get_width(), WALL_FOOT_Y)
		sp.material = wall_weather_mat
		wall_ribbon.add_child(sp)
		street_blocks.append({"sprite": sp, "step": float(spec["step"])})


## 1. 画出台沿的深色断面和底边阴影。
## 2. 用窄亮边接住墙脚和鞋底。
func _draw_curb() -> void:
	# 步骤1：底边留出震屏余量。
	var width := VIEW_SIZE.x + SHAKE_MARGIN * 2.0
	road.draw_rect(Rect2(-SHAKE_MARGIN, 0, width, CURB_HEIGHT + SHAKE_MARGIN), Color("#211c28"))
	road.draw_rect(Rect2(-SHAKE_MARGIN, CURB_HEIGHT - 5, width, 5 + SHAKE_MARGIN), Color("#100f19"))
	# 步骤2：亮面只占最上方几像素。
	road.draw_rect(Rect2(-SHAKE_MARGIN, 0, width, 9), Color("#51404a"))
	road.draw_rect(Rect2(-SHAKE_MARGIN, 0, width, 2), Color("#ac8366"))
	road.draw_rect(Rect2(-SHAKE_MARGIN, 9, width, 3), Color("#17141f"))


## 1. 将木牌和碎石放在统一的地面线上。
## 2. 左右各铺一段，滚动时首尾相接。
func _build_roadside_props() -> void:
	# 步骤1：木牌底部和路灯底座等高。
	road_details.position.y = GROUND_Y
	road_details.z_index = -97
	world_root.add_child(road_details)
	# 步骤2：两段复用相同的石子分布。
	for offset_x: float in [-ROAD_DETAIL_PERIOD, 0.0]:
		var strip := Node2D.new()
		strip.position.x = offset_x
		strip.draw.connect(_draw_road_details.bind(strip))
		road_details.add_child(strip)


## 1. 沿亮边画零散碎石和微弱暖色反光。
## 2. 点缀几簇枯草和慢行木牌。
func _draw_road_details(strip: Node2D) -> void:
	# 步骤1：固定石子位置，重绘时不闪动。
	prop_rng.seed = 20261224
	for i in 76:
		var x := prop_rng.randf_range(6.0, ROAD_DETAIL_PERIOD - 6.0)
		var y := prop_rng.randf_range(2.0, 7.0)
		var size := prop_rng.randf_range(1.5, 4.5)
		strip.draw_rect(Rect2(x, y, size, 2), Color("#251d29"))
		if i % 3 == 0:
			strip.draw_rect(Rect2(x, y - 1, size, 1), Color("#edb37585"))
	for x: float in [108.0, 482.0, 696.0, 1018.0, 1254.0, 1580.0]:
		strip.draw_rect(Rect2(x, 3, 42, 2), Color("#f6b66c36"))
	# 步骤2：草根和木桩都贴着台沿。
	for x: float in [300.0, 570.0, 1202.0, 1500.0]:
		strip.draw_set_transform(Vector2(x, 0), 0, Vector2.ONE * 0.65)
		_draw_curb_patch(strip)
	strip.draw_set_transform(Vector2(608, 0), -0.12)
	_draw_slow_sign(strip)


## 1. 用深褐轮廓和枯黄色短笔画草叶。
## 2. 用不规则墨边和亮面画碎石。
func _draw_curb_patch(strip: Node2D) -> void:
	# 步骤1：草叶朝不同方向弯折。
	var ink := Color("#39252ad6")
	strip.draw_line(Vector2(-19, 2), Vector2(24, 2), Color("#341f2861"), 4, true)
	for tip: Vector2 in [Vector2(-12, -8), Vector2(-4, -15), Vector2(7, -11)]:
		var bend := Vector2(tip.x * 0.35, tip.y * 0.7)
		var leaf := PackedVector2Array([Vector2.ZERO, bend, tip])
		strip.draw_polyline(leaf, ink, 5, true)
		strip.draw_polyline(leaf, Color("#967038"), 2, true)
	# 步骤2：石子上沿留一点夕阳的颜色。
	strip.draw_colored_polygon(PackedVector2Array([
		Vector2(2, 3), Vector2(5, -4), Vector2(13, -6), Vector2(18, -1), Vector2(17, 3)
	]), ink)
	strip.draw_line(Vector2(6, -2), Vector2(13, -3), Color("#9b7562"), 2.6, true)
	strip.draw_circle(Vector2(-12, 1), 3, ink, true, -1, true)
	strip.draw_circle(Vector2(24, 3), 2, ink, true, -1, true)


## 1. 画木桩和边缘磕缺的旧木板。
## 2. 补木纹、钉帽和手写字。
func _draw_slow_sign(strip: Node2D) -> void:
	# 步骤1：木桩扎在路沿，牌顶低于血条。
	var ink := Color("#39232a")
	strip.draw_line(Vector2(-15, 0), Vector2(14, 2), Color(ink, 0.45), 5, true)
	strip.draw_line(Vector2.ZERO, Vector2(1, -51), ink, 11, true)
	strip.draw_line(Vector2(0, -2), Vector2(1, -49), Color("#83503a"), 6, true)
	var board := PackedVector2Array([
		Vector2(-34, -45), Vector2(-8, -46), Vector2(31, -44), Vector2(34, -34),
		Vector2(29, -31), Vector2(33, -29), Vector2(32, -18), Vector2(-33, -19),
		Vector2(-31, -27), Vector2(-35, -31)
	])
	strip.draw_colored_polygon(board, Color("#af744b"))
	board.append(board[0])
	strip.draw_polyline(board, ink, 3.5, true)
	# 步骤2：沿用手账的文楷字体。
	strip.draw_line(Vector2(-30, -42), Vector2(28, -41), Color("#d99e63"), 2, true)
	strip.draw_line(Vector2(12, -22), Vector2(29, -23), Color("#774336"), 1.5, true)
	for x: int in [-25, 24]:
		strip.draw_circle(Vector2(x, -32), 2.4, ink, true, -1, true)
	strip.draw_string(hud.BODY_FONT, Vector2(-18, -25), "慢行", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)


## 1. 在主角身后立灯，灯脚贴住路沿。
## 2. 让灯晕、光锥和路面光斑一起明暗变化。
## 3. 用两粒暖黄光点画绕灯的飞蛾。
func _build_street_lamp() -> void:
	# 步骤1：缩小整盏灯，灯脚和墙脚平齐。
	var post := Node2D.new()
	street_lamp = post
	post.position = Vector2(1132, GROUND_Y)
	post.scale = Vector2.ONE * LAMP_SCALE
	post.z_index = -97
	post.draw.connect(_draw_street_lamp.bind(post))
	world_root.add_child(post)
	var foot := _make_shadow(54, 10)
	foot.position.y = -1.0
	post.add_child(foot)

	# 步骤2：将光锥和脚下反光收在台沿内。
	lamp_light = Node2D.new()
	post.add_child(lamp_light)
	_add_warm_light(lamp_light, Vector2(-66, -224), Vector2(164, 128), Color(1, 0.46, 0.12, 0.24))
	_add_warm_light(lamp_light, Vector2(-66, -224), Vector2(88, 94), Color(1, 0.68, 0.26, 0.44))
	_add_lamp_beam()
	_add_warm_light(lamp_light, Vector2(-81, 5), Vector2(252, 24), Color(1, 0.62, 0.23, 0.14))

	# 步骤3：复用灯晕渐变，柔化飞蛾边缘。
	lamp_moth_near = _add_warm_light(lamp_light, Vector2.ZERO, Vector2(7, 6), Color(1, 0.79, 0.33, 0.84))
	lamp_moth_far = _add_warm_light(lamp_light, Vector2.ZERO, Vector2(5, 5), Color(1, 0.75, 0.28, 0.74))
	_update_lamp_moths()


## 1. 从灯罩下沿向下铺光，不接收鼠标。
## 2. 光束向左微倾，两侧和落地处渐隐。
func _add_lamp_beam() -> void:
	# 步骤1：灯罩下沿到地面光斑下半部。
	var beam := ColorRect.new()
	beam.position = Vector2(-210, -209)
	beam.size = Vector2(288, 224)
	beam.color = Color(1.0, 0.60, 0.20, 0.10)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 步骤2：越靠近地面越宽，只叠加暖光。
	var shader := Shader.new()
	shader.code = """
		shader_type canvas_item;
		render_mode unshaded, blend_add;
		void fragment() {
			float axis = 0.5 - 0.056 * UV.y;
			float radius = mix(0.055, 0.44, UV.y);
			float soft_edge = 1.0 - smoothstep(0.0, radius, abs(UV.x - axis));
			float fade = smoothstep(0.0, 0.045, UV.y) * (1.0 - smoothstep(0.78, 1.0, UV.y));
			COLOR.a *= soft_edge * fade;
		}
	"""
	var light_material := ShaderMaterial.new()
	light_material.shader = shader
	beam.material = light_material
	lamp_light.add_child(beam)


## 1. 让两只飞蛾沿错开的椭圆慢飞。
func _update_lamp_moths() -> void:
	# 步骤1：内圈快些，外圈略向下倾。
	var center := Vector2(-66, -224)
	var inner := sky_time * 1.18
	var outer := sky_time * 0.86 + 2.7
	lamp_moth_near.position = center + Vector2(37 * cos(inner), 28 * sin(inner))
	lamp_moth_far.position = center + Vector2(49 * cos(outer), 36 * sin(outer)).rotated(0.24)


## 1. 复用夕阳渐变，按像素尺寸压成椭圆。
func _add_warm_light(parent: Node2D, center: Vector2, size: Vector2, tint: Color) -> Sprite2D:
	# 步骤1：叠加暖光，保留底下的路面笔触。
	var light := Sprite2D.new()
	light.texture = sun_glow.texture
	light.material = sun_glow.material
	light.position = center
	light.scale = size / light.texture.get_size()
	light.modulate = tint
	parent.add_child(light)
	return light


## 1. 用粗墨线勾出弯铁杆、支架和底座。
## 2. 画搪瓷灯帽、暖白灯芯和护栏。
func _draw_street_lamp(post: Node2D) -> void:
	# 步骤1：铁杆略弯，朝灯一侧留出锈金亮边。
	var ink := Color("#2c2026")
	var iron := Color("#594449")
	var rust := Color("#c07b48")
	var stem := PackedVector2Array([
		Vector2(0, -5), Vector2(-2, -124), Vector2(1, -233),
		Vector2(-3, -249), Vector2(-13, -261), Vector2(-31, -267),
		Vector2(-50, -265), Vector2(-63, -257), Vector2(-66, -245)
	])
	post.draw_polyline(stem, ink, 13.0, true)
	post.draw_polyline(stem, iron, 7.0, true)
	post.draw_line(Vector2(-5, -120), Vector2(-2, -231), rust, 2.0, true)
	post.draw_arc(Vector2(-35, -219), 35, -PI * 0.5, 0, 14, ink, 5, true)
	post.draw_arc(Vector2(-25, -244), 8, -1.7, 3.8, 14, ink, 4, true)
	post.draw_colored_polygon(PackedVector2Array([
		Vector2(-17, 0), Vector2(-16, -9), Vector2(-10, -14), Vector2(-8, -45),
		Vector2(7, -45), Vector2(10, -12), Vector2(16, -8), Vector2(17, 0)
	]), ink)
	post.draw_line(Vector2(-5, -41), Vector2(-7, -12), iron, 5, true)
	for y in [-218, -48, -12]:
		post.draw_line(Vector2(-11, y), Vector2(10, y), ink, 9, true)
		post.draw_line(Vector2(-9, y - 1), Vector2(3, y - 1), rust, 2, true)

	# 步骤2：灯帽挑出两边，灯芯留白。
	post.draw_set_transform(Vector2(-66, -224), 0.055)
	post.draw_colored_polygon(PackedVector2Array([
		Vector2(-18, -10), Vector2(18, -10), Vector2(12, 16), Vector2(-11, 16)
	]), Color("#ffae3f"))
	post.draw_circle(Vector2.ZERO, 10.0, Color("#fff9d6"), true, -1, true)
	post.draw_polyline(PackedVector2Array([
		Vector2(-18, -10), Vector2(-12, 16), Vector2(12, 16), Vector2(18, -10)
	]), ink, 4.5, true)
	post.draw_line(Vector2(-14, 17), Vector2(14, 17), ink, 6, true)
	post.draw_colored_polygon(PackedVector2Array([
		Vector2(-28, -8), Vector2(-25, -14), Vector2(-12, -21), Vector2(-8, -26),
		Vector2(8, -26), Vector2(13, -20), Vector2(26, -14), Vector2(28, -8)
	]), ink)
	post.draw_line(Vector2(-17, -14), Vector2(-6, -20), rust, 3, true)
	post.draw_line(Vector2(-21, -9), Vector2(21, -9), Color("#ffbe61"), 2, true)


## 1. 点亮夕阳，按离太阳的距离调冷远景。
## 1.1 保留日轮和金色云边，压暗楼群。
## 2. 在远处楼群前铺薄雾，定下首次归鸟时间。
## 3. 添加微尘、警报灯和落叶。
func _build_sky(skyline: Sprite2D) -> void:
	# 步骤1：脚边浮尘和纸箱共用太阳的光晕。
	var radial := GradientTexture2D.new()
	radial.width = 512
	radial.height = 512
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	radial.gradient = Gradient.new()
	radial.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	radial.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.38), Color(1, 1, 1, 0)])
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sun_glow = Sprite2D.new()
	sun_glow.texture = radial
	sun_glow.position = Vector2(1138, 430)
	sun_glow.scale = Vector2(1.15, 0.92)
	sun_glow.modulate = Color(1.0, 0.56, 0.22, 0.075)
	sun_glow.material = additive
	skyline.add_child(sun_glow)
	# 步骤1.1：只保留夕阳附近的亮色，楼群沉入暮色。
	var dusk := Shader.new()
	dusk.code = """
		shader_type canvas_item;
		uniform vec2 sun_uv;
		void fragment() {
			vec2 delta = (UV - sun_uv) / TEXTURE_PIXEL_SIZE;
			float warmth = 1.0 - smoothstep(68.0, 465.0, length(delta * vec2(0.78, 1.45)));
			warmth *= smoothstep(0.56, 0.78, dot(COLOR.rgb, vec3(0.3, 0.6, 0.1)));
			float horizon = smoothstep(0.02, 0.35, UV.y);
			vec3 tint = mix(vec3(0.55, 0.65, 0.89), vec3(0.82, 0.77, 0.82), horizon);
			vec3 blue = COLOR.rgb * tint + vec3(0.012, 0.028, 0.075);
			blue *= 1.0 - 0.20 * smoothstep(0.34, 0.53, UV.y);
			COLOR.rgb = mix(blue, COLOR.rgb, warmth);
		}
	"""
	var sky_paint := ShaderMaterial.new()
	sky_paint.shader = dusk
	sky_paint.set_shader_parameter("sun_uv", sun_glow.position / skyline.texture.get_size())
	skyline.material = sky_paint
	var pulse := sun_glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sun_glow.tree_exiting.connect(pulse.kill, CONNECT_ONE_SHOT)
	pulse.tween_property(sun_glow, "modulate:a", 0.125, 4.5)
	pulse.tween_property(sun_glow, "modulate:a", 0.075, 4.5)
	# 步骤2：压扁渐变光斑，淡化远方楼群。
	mist = Sprite2D.new()
	mist.texture = radial
	mist.scale = Vector2(3.6, 0.31)
	mist.position = Vector2(640, 480 - SKY_LIFT)
	mist.modulate = Color(0.46, 0.43, 0.57, 0.09)
	mist.z_index = -101
	sky_layer.add_child(mist)
	next_flock_at = sky_rng.randf_range(18.0, 26.0)

	# 步骤3：金色微尘集中在右上方天空。
	var dust := CPUParticles2D.new()
	dust.texture = radial
	dust.material = additive
	dust.z_index = -96
	dust.amount = 22
	dust.lifetime = 9.0
	dust.preprocess = dust.lifetime
	dust.position = Vector2(940.0, 244.0)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(360.0, 150.0)
	dust.gravity = Vector2.ZERO
	dust.direction = Vector2.UP
	dust.spread = 32.0
	dust.initial_velocity_min = 5.0
	dust.initial_velocity_max = 13.0
	dust.scale_amount_min = 0.008
	dust.scale_amount_max = 0.015
	dust.color = Color(1.0, 0.78, 0.38, 0.68)
	var clear := Color(1, 1, 1, 0)
	dust.color_ramp = Gradient.new()
	dust.color_ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	dust.color_ramp.colors = PackedColorArray([clear, Color.WHITE, Color.WHITE, clear])
	sky_layer.add_child(dust)
	_build_alarm(radial, additive)
	_build_leaves()


## 1. 把圆形光晕放在固定楼群和铁丝网之间。
## 2. 在光晕中心放一盏小灯。
func _build_alarm(radial: GradientTexture2D, additive: CanvasItemMaterial) -> void:
	# 步骤1：复用太阳的渐变和叠加材质。
	alarm = Sprite2D.new()
	alarm.texture = radial
	alarm.material = additive
	alarm.scale = Vector2.ONE * 0.074
	alarm.z_index = -101
	alarm.hide()
	sky_layer.add_child(alarm)
	# 步骤2：灯芯单独着色，避免蓝光被晚霞冲淡。
	beacon = Sprite2D.new()
	beacon.texture = radial
	beacon.scale = Vector2.ONE * 0.24
	alarm.add_child(beacon)


## 1. 到点随机选择楼顶和闪烁次数。
## 2. 红蓝交替亮起，最后一次结束后熄灯。
func _update_alarm() -> void:
	# 步骤1：从本次亮灯开始计算下次时间。
	if sky_time >= next_alarm:
		alarm.position = ROOFS[event_rng.randi_range(0, ROOFS.size() - 1)] - Vector2(0, SKY_LIFT)
		alarm_start = sky_time
		alarm_count = event_rng.randi_range(3, 5)
		next_alarm = sky_time + event_rng.randf_range(10, 16)
		alarm.show()
	# 步骤2：每次闪光先亮后暗。
	if not alarm.visible:
		return
	var pulse := (sky_time - alarm_start) / 0.42
	if pulse >= alarm_count:
		alarm.hide()
		return
	var tint := Color("ff3028") if int(pulse) % 2 == 0 else Color("419fff")
	alarm.modulate.a = sin(PI * fmod(pulse, 1.0))
	alarm.self_modulate = Color(tint, 0.31)
	beacon.self_modulate = tint


## 1. 建好叶片池，随机散布在画面内。
func _build_leaves() -> void:
	# 步骤1：每片只创建一次，初始高度各不相同。
	for i in 16:
		var leaf := FallingLeaf.new()
		leaf.z_index = -95
		sky_layer.add_child(leaf)
		leaves.append(leaf)
		_reset_leaf(leaf, event_rng.randf_range(0, VIEW_SIZE.y))


## 1. 随机选择叶形、颜色和大小。
## 2. 给每片叶子独立的风速和翻滚节奏。
func _reset_leaf(leaf: FallingLeaf, y: float) -> void:
	# 步骤1：每次重生重新抽取外形和颜色。
	leaf.polygon = leaf_shapes[event_rng.randi_range(0, leaf_shapes.size() - 1)]
	leaf.color = LEAF_COLORS[event_rng.randi_range(0, LEAF_COLORS.size() - 1)]
	leaf.scale = Vector2.ONE * event_rng.randf_range(0.55, 1.7)
	leaf.position = Vector2(event_rng.randf_range(0, VIEW_SIZE.x), y)
	# 步骤2：随机初始角度，避免一起摆动。
	leaf.rotation = event_rng.randf_range(-PI, PI)
	leaf.velocity = Vector2(event_rng.randf_range(-30, 6), event_rng.randf_range(22, 58))
	leaf.phase = event_rng.randf_range(0, TAU)
	leaf.frequency = event_rng.randf_range(0.75, 2.1)
	leaf.amplitude = event_rng.randf_range(9, 32)
	leaf.spin = event_rng.randf_range(-2.6, 2.6)
	leaf.flip_speed = event_rng.randf_range(1.3, 3.7)


## 1. 间歇吹起一阵向左的风。
## 2. 更新每片叶子的位置、翻面和重生。
func _update_leaves(delta: float) -> void:
	# 步骤1：阵风持续两秒，逐渐增强再减弱。
	if sky_time >= next_gust:
		gust_start = sky_time
		next_gust = sky_time + event_rng.randf_range(5, 10)
	var gust := 46.0 * sin(PI * clampf((sky_time - gust_start) / 2.0, 0, 1))
	# 步骤2：左右越界绕回，落到底部从上方重生。
	var show_leaf := weather_system.weather != WeatherSystem.Weather.SNOW and weather_system.weather != WeatherSystem.Weather.HAIL
	for leaf in leaves:
		leaf.visible = show_leaf
		if not show_leaf:
			continue
		var wave := leaf.phase + sky_time * leaf.frequency
		leaf.position += leaf.velocity * delta
		leaf.position.x += (leaf.amplitude * leaf.frequency * cos(wave) - gust) * delta
		leaf.position.x = wrapf(leaf.position.x, -18, VIEW_SIZE.x + 18)
		leaf.rotation += leaf.spin * delta
		var face := sin(leaf.phase + sky_time * leaf.flip_speed)
		leaf.scale.y = leaf.scale.x * (0.22 + 0.78 * absf(face))
		leaf.modulate.a = (0.78 + 0.13 * face) * (1.0 - smoothstep(630, 720, leaf.position.y))
		if leaf.position.y >= VIEW_SIZE.y:
			_reset_leaf(leaf, -18.0)


## 1. 更新灯光、飞蛾、警报、落叶和薄雾。
## 2. 每隔十八到二十六秒飞过一群归鸟。
## 3. 飞远后回收整群剪影。
func _update_sky(delta: float) -> void:
	# 步骤1：慢呼吸里叠一点电流起伏。
	sky_time += delta
	var lamp_power := weather_system.get_lamp_intensity()
	lamp_light.visible = lamp_power > 0.01
	lamp_light.modulate.a = (0.93 + 0.055 * sin(sky_time * 1.7) + 0.014 * sin(sky_time * 16.3)) * lamp_power
	if is_instance_valid(skyline_sprite):
		skyline_sprite.modulate = weather_system.get_sky_modulate()
	if is_instance_valid(wall_ribbon):
		wall_ribbon.modulate = weather_system.get_wall_modulate()
		if wall_weather_mat != null:
			var surf := weather_system.get_surface_state()
			wall_weather_mat.set_shader_parameter("snow_amount", float(surf["snow"]))
			wall_weather_mat.set_shader_parameter("wet_amount", float(surf["wet"]))
			wall_weather_mat.set_shader_parameter("ember_amount", float(surf["ember"]))
			if actor_weather_mat != null:
				actor_weather_mat.set_shader_parameter("snow_amount", float(surf["snow"]))
				actor_weather_mat.set_shader_parameter("wet_amount", float(surf["wet"]))
	if is_instance_valid(camp_rv):
		camp_rv.modulate = weather_system.get_wall_modulate()
		var rv_glow_alpha := lerpf(0.32, 1.0, lamp_power)
		for glow in camp_lights:
			if is_instance_valid(glow):
				glow.modulate.a = rv_glow_alpha * (0.94 + 0.06 * sin(sky_time * 1.9))
	_update_lamp_moths()
	_update_alarm()
	_update_leaves(delta)
	mist.position.x = 640.0 + sin(sky_time * 0.12) * 220.0
	# 步骤2：鸟群在天空与围墙之间，不随震屏移动。
	if flock == null:
		if sky_time < next_flock_at:
			return
		next_flock_at = sky_time + sky_rng.randf_range(18.0, 26.0)
		flock_time = 0.0
		flock_count = sky_rng.randi_range(2, 3)
		flock = Node2D.new()
		flock.z_index = -101
		flock.position = Vector2(sky_rng.randf_range(820, 885), sky_rng.randf_range(148, 184) - SKY_LIFT)
		flock.draw.connect(_draw_flock)
		sky_layer.add_child(flock)
	# 步骤3：从夕阳上方向左滑翔，淡出后移除。
	flock_time += delta
	if flock_time >= FLOCK_DURATION:
		flock.queue_free()
		flock = null
		return
	flock.position += Vector2(-40, -2.5) * delta
	flock.modulate.a = smoothstep(0.0, 1.5, flock_time) * smoothstep(0.0, 2.0, FLOCK_DURATION - flock_time)
	flock.queue_redraw()


## 1. 错开振翅时间，远处的鸟画得更小。
func _draw_flock() -> void:
	# 步骤1：翅尖起伏，身体只轻轻浮动。
	for i in flock_count:
		var phase := flock_time * 4.6 + i * 2.2
		var wing := -2.4 - 4.0 * sin(phase)
		var offset := FLOCK_OFFSETS[i] + Vector2(0, sin(phase * 0.5) * 1.5)
		flock.draw_set_transform(offset, -0.08, Vector2.ONE * (0.57 - i * 0.06))
		flock.draw_colored_polygon(PackedVector2Array([
			Vector2(-11, wing), Vector2(-5, wing * 0.5 - 1.5), Vector2(0, 0),
			Vector2(5, wing * 0.5 - 1.5), Vector2(11, wing), Vector2(5, wing * 0.5 + 1),
			Vector2(0, 3), Vector2(-5, wing * 0.5 + 1)
		]), Color("#67405082"))

## 1. 对齐猫爪，停在四脚靠地的姿势。
## 2. 只有进度为零时才安排开场。
func _build_wall_cat() -> void:
	# 步骤1：原图朝右，翻转后看向主角。
	wall_cat.sprite_frames = load(CAT_GREY_FRAMES_PATH)
	wall_cat.offset = Vector2(0, -208)
	wall_cat.scale = Vector2.ONE * CAT_SCALE
	wall_cat.animation = &"run"
	wall_cat.frame = 3
	wall_cat.flip_h = true
	# 步骤2：读档时不重播走过的开场。
	cat_opening_pending = chapter_progress == 0 and not last_chapter_cleared
	wall_cat.z_index = 5
	wall_cat.hide()
	world_root.add_child(wall_cat)


## 1. 把点击位置换到当前帧，扣掉脚底偏移。
## 2. 按朝向检查像素，透明处留给拖窗。
func _hit_wall_cat(screen_pos: Vector2) -> bool:
	# 步骤1：逆变换同时处理震屏和呼吸缩放。
	if not wall_cat.is_visible_in_tree() or wall_cat.modulate.a <= 0.0:
		return false
	var frame := wall_cat.sprite_frames.get_frame_texture(wall_cat.animation, wall_cat.frame)
	var local := wall_cat.get_global_transform_with_canvas().affine_inverse() * screen_pos
	var pixel := local - wall_cat.offset + frame.get_size() * 0.5
	if not Rect2(Vector2.ZERO, frame.get_size()).has_point(pixel):
		return false
	# 步骤2：每帧贴图只在首次点到时读一次。
	var point := Vector2i(pixel)
	if wall_cat.flip_h:
		point.x = frame.get_width() - 1 - point.x
	if not cat_masks.has(frame):
		var mask := BitMap.new()
		mask.create_from_image_alpha(frame.get_image())
		cat_masks[frame] = mask
	return cat_masks[frame].get_bitv(point)


## 1. 冷却结束后轻跳再回到原位。
## 2. 在头顶画一颗心，缓慢飘远后移除。
func _pet_wall_cat() -> void:
	# 步骤1：只动贴图偏移，不改地面落脚点。
	if sky_time < next_cat_pet:
		return
	next_cat_pet = sky_time + CAT_PET_COOLDOWN
	wall_cat.pause()
	var rest := wall_cat.offset.y
	cat_hop = wall_cat.create_tween().set_trans(Tween.TRANS_QUAD)
	cat_hop.tween_property(wall_cat, "offset:y", rest - 14.0 / CAT_SCALE, 0.14).set_ease(Tween.EASE_OUT)
	cat_hop.tween_property(wall_cat, "offset:y", rest, 0.17).set_ease(Tween.EASE_IN)

	# 步骤2：爱心沿用血条的墨边和高光。
	var love := Node2D.new()
	var facing := -1.0 if wall_cat.flip_h else 1.0
	love.position = wall_cat.position + Vector2(16 * facing, -72)
	love.z_index = wall_cat.z_index + 1
	love.rotation = -0.14
	love.scale = Vector2.ONE * 0.77
	love.draw.connect(_draw_heart.bind(love))
	world_root.add_child(love)
	var drift := love.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	drift.tween_property(love, "position", love.position + Vector2(6 * facing, -42), 1.05).set_ease(Tween.EASE_OUT)
	drift.tween_property(love, "rotation", 0.13, 1.05)
	drift.tween_property(love, "modulate:a", 0.0, 0.74).set_delay(0.31)
	drift.chain().tween_callback(love.queue_free)


## 1. 每章每个节点只出现一次。
## 2. 让猫面朝主角，从路边淡入。
func _show_chapter_cat(visit: CatVisit, duration: float) -> void:
	# 步骤1：只在运行时记住已演过的节点。
	if visit in cat_visits:
		return
	cat_visits.append(visit)
	cat_visit = visit
	cat_opening_pending = false
	cat_elapsed = 0.0
	cat_time_left = duration
	# 步骤2：在主角右侧留出抚摸空间。
	wall_cat.position = player_node.position + Vector2(CAT_NEAR, 0)
	wall_cat.stop()
	wall_cat.frame = 3
	wall_cat.modulate.a = 0.0
	wall_cat.show()
	print("第%d章小猫出场：%s" % [chapter_idx + 1, ["开头", "途中", "庆祝"][visit]])


## 1. 等上一章庆祝结束，再随新章第一步出场。
## 2. 开场遇战就退场，途中和通关按时停留。
## 3. 停步时呼吸，通关时蹦一下，最后淡出。
## 4. 途中和庆祝后跟着主角走，抚摸时停步。
func _update_wall_cat(delta: float) -> void:
	# 步骤1：上一章庆祝完再演新章开场。
	if not wall_cat.visible:
		if not cat_opening_pending or player_sprite.animation != &"walk" or boss != null:
			return
		_show_chapter_cat(CatVisit.OPENING, CAT_OPENING_TIME)
	# 步骤2：抚摸不延长停留时间。
	cat_elapsed += delta
	cat_time_left -= delta
	if cat_visit == CatVisit.OPENING and (player_attacking or boss != null):
		cat_time_left = minf(cat_time_left, CAT_FADE_TIME)
	if cat_time_left <= 0.0:
		wall_cat.stop()
		wall_cat.hide()
		return
	# 步骤3：跳跃只动位置，抚摸仍用贴图偏移。
	wall_cat.modulate.a = smoothstep(0.0, CAT_FADE_TIME, minf(cat_elapsed, cat_time_left))
	wall_cat.scale.y = CAT_SCALE * (1.0 + 0.018 * sin(cat_elapsed * TAU / 2.4))
	if cat_visit == CatVisit.CLEAR:
		var hop := clampf((cat_elapsed - CAT_FADE_TIME) / 0.42, 0.0, 1.0)
		wall_cat.position.y = GROUND_Y - 12.0 * sin(PI * hop)
	# 步骤4：开场留在原地，陪走时才迈步。
	if cat_visit == CatVisit.OPENING or (cat_hop and cat_hop.is_running()):
		return
	if player_sprite.animation == &"walk" and (cat_visit != CatVisit.CLEAR or cat_elapsed >= 1.0):
		if not wall_cat.is_playing():
			wall_cat.play(&"run", 0.8)
	elif wall_cat.is_playing() or wall_cat.frame != 3:
		wall_cat.stop()
		wall_cat.frame = 3


## 1. 在落脚处放几粒暖灰浮尘。
## 2. 朝跑动反方向散开，淡去后移除。
func _puff_dust(origin: Vector2, trail: float, depth: int, count: int, size_factor := 1.0,
		opacity := 0.52) -> void:
	# 步骤1：用柔边贴图，浮尘留在原地。
	for i in count:
		var puff := Sprite2D.new()
		puff.texture = sun_glow.texture
		puff.z_index = depth
		puff.position = origin + Vector2(trail * (6 + i * 5), -3)
		puff.scale = Vector2(0.022, 0.014) * size_factor
		puff.modulate = Color(0.88, 0.79, 0.68, opacity)
		world_root.add_child(puff)
		# 步骤2：错开飘散高度和消失时间。
		var drift := Vector2(trail * (7 + i * 4), -5 - (i % 2) * 6)
		var duration := 0.28 + i * 0.045
		var fade := puff.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		fade.tween_property(puff, "position", puff.position + drift, duration).set_ease(Tween.EASE_OUT)
		fade.tween_property(puff, "scale", Vector2(0.042, 0.031) * size_factor, duration)
		fade.tween_property(puff, "modulate:a", 0.0, duration).set_ease(Tween.EASE_IN)
		fade.chain().tween_callback(puff.queue_free)


func _make_shadow(width: float, height: float) -> Polygon2D:
	var s := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * width * 0.5, sin(a) * height * 0.5))
	s.polygon = pts
	s.color = Color(0.05, 0.03, 0.02, 0.42)
	s.z_index = -1
	return s


## 1. 做一张中心深、边缘渐隐的共用鞋底影。
func _make_shoe_shadow() -> GradientTexture2D:
	# 步骤1：中间六成保持深褐，向外逐渐透明。
	var tex := GradientTexture2D.new()
	tex.width = 192
	tex.height = 192
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = Gradient.new()
	tex.gradient.offsets = PackedFloat32Array([0.0, 0.58, 0.82, 1.0])
	tex.gradient.colors = PackedColorArray([
		Color(0.10, 0.045, 0.03, 0.72), Color(0.10, 0.045, 0.03, 0.65),
		Color(0.10, 0.045, 0.03, 0.38), Color(0.10, 0.045, 0.03, 0.0)
	])
	return tex


## 1. 把宽而淡的影子铺在脚下。
## 2. 靠近鞋底再压一层窄的深褐影。
func _add_contact_shadow(actor: Node2D, size: Vector2) -> void:
	# 步骤1：外沿渐隐，不盖住路面纹理。
	var soft := Sprite2D.new()
	soft.texture = sun_glow.texture
	soft.scale = size * 1.48 / soft.texture.get_size()
	soft.modulate = Color(0.085, 0.045, 0.055, 0.53)
	soft.z_index = -1
	actor.add_child(soft)
	# 步骤2：暗芯向上搭住鞋底一像素。
	var core := Sprite2D.new()
	core.texture = shoe_shadow
	core.scale = size * Vector2(1.04, 0.53) / core.texture.get_size()
	core.position.y = -1.0
	core.z_index = -1
	actor.add_child(core)


## 1. 放置主角、路面反光和脚下双层影。
## 2. 对齐鞋底，启动走路动画和血条。
func _build_player() -> void:
	# 步骤1：反光在角色和阴影下面。
	player_node = Node2D.new()
	player_node.position = Vector2(880.0, GROUND_Y)
	player_node.z_index = 10
	world_root.add_child(player_node)

	_add_warm_light(world_root, player_node.position + Vector2(8, -5),
		Vector2(282, 35), Color(1, 0.63, 0.29, 0.085))
	_add_contact_shadow(player_node, Vector2(116, 20))

	# 步骤2：让动画鞋底对齐地面。
	player_sprite = AnimatedSprite2D.new()
	player_sprite.sprite_frames = _frames_for_weapon()
	# 原图 680x512、脚底 y=464，中心 y=256，向上偏移 208 让鞋底精确落地面。
	player_sprite.offset = Vector2(0.0, -208.0)
	player_sprite.scale = Vector2.ONE * PLAYER_SCALE
	player_sprite.material = actor_weather_mat
	player_sprite.flip_h = false
	player_node.add_child(player_sprite)
	player_sprite.animation_finished.connect(_on_player_anim_finished)
	player_sprite.frame_changed.connect(_on_player_walk_frame)
	_play_player_walk()
	_build_hp_bar()


## 1. 沿轮廓填暖红色，补上墨边和高光。
func _draw_heart(canvas: Node2D) -> void:
	# 步骤1：血条和小猫共用同一颗手绘心。
	var shape := PackedVector2Array([
		Vector2(0, -6), Vector2(3, -9), Vector2(6, -10), Vector2(9, -9),
		Vector2(11, -7), Vector2(12, -4), Vector2(11, 0), Vector2(8, 4),
		Vector2(0, 11), Vector2(-7, 5), Vector2(-11, 0), Vector2(-12, -4),
		Vector2(-11, -7), Vector2(-9, -9), Vector2(-6, -10), Vector2(-3, -9)
	])
	canvas.draw_colored_polygon(shape, Color("#ef5140"))
	shape.append(shape[0])
	canvas.draw_polyline(shape, DeskHud.INK, 3.0, true)
	canvas.draw_arc(Vector2(-6, -4), 2.5, PI, PI * 1.55, 8, Color("#ffd6b5"), 2.0, true)


## 1. 在暗角上方画血条和受击残影。

## 2. 在血条左端画爱心，上方标出生命值。

## 3. 在血条下方画深棕描边的暖金专注线。

func _build_hp_bar() -> void:
	# 步骤1：双倍绘制后缩小，墨线宽 2.5 像素。
	hp_holder.position = Vector2(7, -196)
	hp_holder.z_as_relative = false
	hp_holder.z_index = VIGNETTE_Z + 2
	hp_holder.modulate.a = 0.0
	hp_holder.hide()
	player_node.add_child(hp_holder)
	var frame_size := Vector2(104, 18)
	var base := _hp_panel(frame_size * 2.0, DeskHud.NOTE, 18)
	base.scale = Vector2.ONE * 0.5
	base.position = -frame_size * 0.5
	var style := base.get_theme_stylebox("panel") as StyleBoxFlat
	style.border_color = DeskHud.INK
	style.set_border_width_all(5)
	hp_holder.add_child(base)
	# 保留原始宽度，扣血和残影只缩放显示。
	var inset := Vector2(2.5, 2.5)
	var fill_size := Vector2(HP_FILL_SIZE.x, frame_size.y - inset.y * 2)
	player_hp_trail = _hp_panel(fill_size, Color("#ffba82"), 7)
	player_hp_bar = _hp_panel(fill_size, Color("#e05b3e"), 7)
	for layer: Panel in [player_hp_trail, player_hp_bar]:
		layer.position = base.position + inset
		layer.scale.x = (frame_size.x - inset.x * 2) / HP_FILL_SIZE.x
		hp_holder.add_child(layer)

	heart.position = Vector2(-56, 0)
	heart.rotation = -0.10
	heart.draw.connect(_draw_heart.bind(heart))
	hp_holder.add_child(heart)

	player_hp_label = Label.new()
	player_hp_label.position = Vector2(-52, -33)
	player_hp_label.size = Vector2(104, 23)
	player_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	player_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_hp_label.add_theme_font_override("font", hud.NUM_FONT)
	player_hp_label.add_theme_font_size_override("font_size", 18)
	player_hp_label.add_theme_color_override("font_color", Color.WHITE)
	player_hp_label.add_theme_color_override("font_outline_color", DeskHud.INK)
	player_hp_label.add_theme_constant_override("outline_size", 4)
	player_hp_label.text = "%d/%d" % [player_hp, stats.max_hp]
	hp_holder.add_child(player_hp_label)

	# 步骤3：金线高四像素，四周留一像素棕边。
	var focus_track := _hp_panel(Vector2(100, 6), DeskHud.INK, 3)
	focus_track.position = Vector2(-50, frame_size.y * 0.5 + 2)
	hp_holder.add_child(focus_track)
	player_focus_bar = _hp_panel(Vector2(98, 4), Color("#ffce56"), 2)
	player_focus_bar.position = Vector2.ONE
	focus_track.add_child(player_focus_bar)


func _hp_panel(panel_size: Vector2, color: Color, radius: int) -> Panel:
	var panel := Panel.new()
	panel.position = -panel_size * 0.5
	panel.size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	panel.add_theme_stylebox_override("panel", style)
	return panel


## 1. 建好界面，显示战斗状态和已找到的档案。
## 2. 默认显示暗景，保留原置顶选择。
func _build_hud() -> void:
	# 步骤1：首次打开档案时就能看到存档内容。
	add_child(hud)
	hud.setup(CHAPTER_TITLES, CHAPTER_NEEDS, BANDAGE_ICON_TEX, _toggle_pin, _toggle_borderless)
	hud.set_audio_callbacks(sound_bank.play.bind("ui_click", -8.0, 0.04), _toggle_mute)
	hud.set_camp_callback(_toggle_camp)
	hud.set_player_screen_pos(player_node.get_global_transform_with_canvas().origin)
	hud.set_skill_focus(floori(skill_system.focus), int(SkillSystem.MAX_FOCUS))
	_sync_build_hud()
	hud.set_archive_state(ArchiveSystem.get_view(collected_archives))
	# 步骤2：默认让天空填满窗口。
	pinned_before_transparency = get_window().always_on_top
	_set_desktop_mode(false)


## 1. 更新血条、装备、天赋和技能有效冷却。
func _sync_build_hud() -> void:
	# 步骤1：使用同一份战斗属性刷新各张卡片。
	_refresh_hud()
	hud.set_equipment_state(equipped, bag, stats, _equip_item)
	hud.set_progression_state(player_level, player_exp, EquipSystem.exp_for_level(player_level),
		unlocked_blueprints, _salvage_item, _craft_blueprint)
	hud.set_talent_state(talent_id, TALENTS, _select_talent)
	hud.set_skills_state(skill_system.get_view(float(stats.cdr)))


## 1. 切换置顶，再按窗口实际状态更新按钮。
func _toggle_pin() -> void:
	# 步骤1：单独切换置顶，保持当前背景。
	sound_bank.play("ui_click", -4.0, 0.02)
	var window := get_window()
	window.always_on_top = not window.always_on_top
	hud.set_window_state(window.always_on_top, get_viewport().transparent_bg)


## 1. 沿用原按钮回调，切换桌边透明模式。
func _toggle_borderless() -> void:
	# 步骤1：以视口背景为准，置顶可单独操作。
	sound_bank.play("ui_click", -4.0, 0.02)
	_set_desktop_mode(not get_viewport().transparent_bg)


## 1. 进入时记住置顶状态，退出时恢复。
## 2. 同步系统窗口和视口的透明设置。
## 3. 一起切换天空特效和暗角，更新胶囊。
func _set_desktop_mode(enabled: bool) -> void:
	# 步骤1：透明窗口默认置顶。
	var window := get_window()
	if enabled:
		pinned_before_transparency = window.always_on_top
	window.borderless = enabled
	window.always_on_top = enabled or pinned_before_transparency
	# 步骤2：逐像素透明需要视口和窗口同时开启。
	get_viewport().transparent_bg = enabled
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT, enabled, window.get_window_id())
	# 步骤3：新出现的归鸟也随天空一起隐藏。
	sky_layer.visible = not enabled
	weather_system.set_desktop_transparent(enabled)
	vignette.visible = not enabled
	hud.set_window_state(window.always_on_top, enabled)
	print("窗口模式：%s，置顶：%s" % ["桌边透明" if enabled else "暗景窗口", window.always_on_top])


func _toggle_mute() -> bool:
	return sound_bank.toggle_mute()


## 1. 左键按下时跳过弹窗和按钮，统计牌可拖窗。
## 2. 点中猫就互动，其余空白处可拖动无边框窗口。
func _unhandled_input(event: InputEvent) -> void:
	# 步骤1：系统拖窗期间的移动和松手不触发互动。
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_W:
			var wname := weather_system.cycle_weather()
			hud.show_banner("天气 · %s（%s）" % [wname, WeatherSystem.SEASON_NAMES[weather_system.season]], 17)
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_T:
			var tname := weather_system.cycle_time_preset()
			hud.show_banner("时段 · %s" % tname, 17)
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_S:
			var sname := weather_system.cycle_season()
			hud.show_banner("季节 · %s（%s）" % [sname, WeatherSystem.WEATHER_NAMES[weather_system.weather]], 17)
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_C:
			_toggle_camp()
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_V and camp_active:
			_cycle_rv_level()
			get_viewport().set_input_as_handled()
			return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	# 统计牌只显示提示，按住它也能拖动窗口。
	if hud.is_popup_open() or hud.is_pointer_over_ui(false):
		return
	# 步骤2：先判断猫，避免同一次按下又开始拖窗。
	if _hit_wall_cat(event.position):
		get_viewport().set_input_as_handled()
		_pet_wall_cat()
	elif get_window().borderless:
		get_window().start_drag()


## 1. 更新天空、震屏和主角悬停位置。
## 1.1 命中停顿时仍检查箱面悬停，结束后恢复动作。
## 2. 更新格挡提示计时、刷怪和自动战斗。
## 2.1 两种 Boss 刚走进画面时扬尘，同步招式提示。
## 2.2 推进自动技能，按实际余额更新专注。
## 3. 行走时滚动街景，更新小猫和箱面提示。
func _process(delta: float) -> void:
	# 步骤1：顿帧时也检查主角悬停和手表。
	_update_sky(delta)
	if shake_timer > 0.0:
		shake_timer = maxf(shake_timer - delta, 0.0)
		var mag := shake_power * (shake_timer / 0.14)
		world_root.position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		world_root.position = Vector2.ZERO
	hud.set_player_screen_pos(player_node.get_global_transform_with_canvas().origin)
	_update_watch(delta)
	if camp_active:
		if player_sprite.animation != &"idle":
			player_sprite.play(&"idle")
		return

	# 步骤1.1：只恢复命中时暂停的动作。
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(hitstop_timer - delta, 0.0)
		if hitstop_timer <= 0.0 and not player_sprite.is_playing() and (player_attacking or player_skill_anim):
			player_sprite.play()
		_update_wall_cat(delta)
		_update_crate_hint()
		return

	# 步骤2：按间隔补怪并驱动主角与丧尸状态机。
	shield_block_text_cd = maxf(0.0, shield_block_text_cd - delta)
	_spawn_due_boss()
	if boss == null:
		spawn_timer -= delta
		# 按同屏不重复的要求，倒地淡出后才腾出名额。
		if spawn_timer <= 0.0 and zombies.size() < MAX_ZOMBIES:
			var entry_x := -110.0
			for item in zombies:
				entry_x = minf(entry_x, (item["node"] as Node2D).position.x - 135.0)
			_spawn_zombie(entry_x)
			spawn_timer = ZOMBIE_SPAWN_INTERVAL

	_update_player(delta)
	_update_zombies(delta)
	# 步骤2.1：盾卫可能在击倒主角时立即退场。
	if boss != null:
		var previous_x := boss.position.x
		var previous_hint := boss.skill_hint
		boss.advance(delta, player_node.position)
		if boss != null and previous_x < ENTRY_STEP_X and boss.position.x >= ENTRY_STEP_X:
			_puff_dust(boss.position, -1.0, boss.z_index + 1, 3, 1.3)
		if boss != null and previous_hint != boss.skill_hint:
			_refresh_boss_bar()
	# 步骤2.2：普攻刚命中时也暂停技能。
	bandage_cd = maxf(0.0, bandage_cd - delta)
	shield_hint_cd = maxf(0.0, shield_hint_cd - delta)
	if hitstop_timer <= 0.0:
		_update_skills(delta)
	# 步骤2.2：命中回精和技能消耗都计入页眉。
	hud.set_skill_focus(floori(skill_system.focus), int(SkillSystem.MAX_FOCUS))

	# 步骤3：只在走路时推移街景和纸箱。
	if player_sprite.animation == &"walk" and hitstop_timer <= 0.0:
		_scroll_street(delta)
		_update_scavenge_crate(delta)
	_update_wall_cat(delta)
	_update_crate_hint()


## 1. 不同武器只对齐走路帧率，攻速保持原样。
func _play_player_walk() -> void:
	# 步骤1：三套走路动画都是六帧两步。
	var fps := player_sprite.sprite_frames.get_animation_speed(&"walk")
	player_sprite.play(&"walk", WALK_FPS / fps)


## 1. 只在第1、4帧落脚时扬尘。
func _on_player_walk_frame() -> void:
	# 步骤1：直接跟随鞋底，停走后不用补计时。
	if player_sprite.animation == &"walk" and player_sprite.frame % WALK_STEP_FRAMES == 0:
		_puff_dust(player_node.position, 1.0, player_node.z_index - 1, 1, 0.82, 0.23)


## 1. 推动街区向右滚动，走出画面后接到最左侧。
## 2. 沿地面循环移动碎石和木牌。
## 3. 让开场小猫站定目送主角。
func _scroll_street(delta: float) -> void:
	# 步骤1：先全体右移，再把离开右边界的街区接到最左边。
	var move_dx := WALL_SPEED * delta
	for block in street_blocks:
		var sp: Sprite2D = block["sprite"]
		sp.position.x += move_dx
	for block in street_blocks:
		var sp: Sprite2D = block["sprite"]
		if sp.position.x > VIEW_SIZE.x + SHAKE_MARGIN + 20.0:
			var min_x := INF
			for other in street_blocks:
				var other_sp: Sprite2D = other["sprite"]
				min_x = minf(min_x, other_sp.position.x)
			sp.position.x = min_x - float(block["step"])
	# 步骤2：保留越过接缝的距离，避免跳动。
	road_sample_x = fposmod(road_sample_x + ROAD_SPEED * delta, ROAD_DETAIL_PERIOD)
	road_details.position.x = road_sample_x
	if is_instance_valid(street_lamp):
		street_lamp.position.x += ROAD_SPEED * delta
		if street_lamp.position.x > VIEW_SIZE.x + 260.0:
			street_lamp.position.x = -220.0
	# 步骤3：开场小猫站在路边，随碎石向后移。
	if wall_cat.visible and cat_visit == CatVisit.OPENING:
		wall_cat.position.x += ROAD_SPEED * delta


## 1. 更新冷却并结算挥棒伤害。
## 2. 近身时攻击或停步等待。
## 3. 其余时间向左行走。
func _update_player(delta: float) -> void:
	# 步骤1：挥棒期间只结算一次伤害。
	player_cd = maxf(player_cd - delta * float(stats.atk_speed), 0.0)
	if player_skill_anim:
		if not pending_skill_fired and not pending_skill.is_empty():
			var sid := String(pending_skill.id)
			if sid == "heavy_swing" and player_sprite.frame >= 4:
				pending_skill_fired = true
				_fire_heavy_swing(pending_skill)
			elif sid == "toss_pipe" and player_sprite.frame >= 3:
				pending_skill_fired = true
				_fire_toss_pipe(pending_skill)
		return
	if player_attacking:
		# 第 4 帧（索引 3，attack_04）棍尖完全伸出碰到丧尸时结算伤害并出特效。
		if not player_hit_done and player_sprite.frame >= 3:
			player_hit_done = true
			_resolve_player_attack()
		return

	# 步骤2：进入攻击范围就挥棒或等冷却。
	var target := _find_closest_zombie()
	if not target.is_empty():
		var dist := absf((target["node"] as Node2D).position.x - player_node.position.x)
		var face_right := (target["node"] as Node2D).position.x > player_node.position.x
		player_sprite.flip_h = face_right
		var pipe_trim := -12.0 if EquipSystem.has_anti_shield(equipped) and not _is_shield_target(target) else 0.0
		var reach := PLAYER_ATTACK_RANGE + (SHIELD_REACH_BONUS if _is_shield_target(target) else pipe_trim)
		if dist <= reach:
			if player_cd <= 0.0:
				player_attacking = true
				player_hit_done = false
				player_sprite.speed_scale = stats.atk_speed
				player_sprite.play(&"attack")
				sound_bank.play("player_voice", -4.0, 0.04)
			else:
				if player_sprite.animation != &"idle":
					player_sprite.play(&"idle")
			return

	# 步骤3：没有近身目标时，朝左迈步。
	player_sprite.flip_h = false
	if player_sprite.animation != &"walk":
		_play_player_walk()


## 1. 普攻结束后计时，技能结束后清掉待命中记录。
## 2. 连点换装只处理最后一套外观。
func _on_player_anim_finished() -> void:
	# 步骤1：先收完当前动作，再切换武器动画集。
	var finished_swap := player_sprite.animation == &"equip_swap"
	if player_sprite.animation == &"attack":
		player_attacking = false
		player_cd = PLAYER_ATTACK_COOLDOWN
		player_sprite.speed_scale = 1.0
		player_sprite.play(&"idle")
	elif player_skill_anim and player_sprite.animation in [&"heavy_swing", &"bandage", &"toss_pipe", &"equip_swap"]:
		player_skill_anim = false
		pending_skill = {}
		pending_skill_fired = false
		player_sprite.speed_scale = 1.0
		player_sprite.play(&"idle")
	# 步骤2：换装期间再换一次，只更新外观。
	if swap_pending:
		swap_pending = false
		_sync_weapon_frames(not finished_swap)


## 1. 释放技能时切到对应动画，结束前不被走路/普攻打断。
func _play_skill_anim(anim_name: StringName, skill: Dictionary = {}) -> void:
	# 步骤1：普攻被打断时先复位状态，等指定动画帧再结算伤害或投掷。
	player_attacking = false
	player_hit_done = true
	player_skill_anim = true
	pending_skill = skill
	pending_skill_fired = skill.is_empty()
	player_sprite.flip_h = false
	player_sprite.speed_scale = 0.70 if anim_name == &"toss_pipe" else 1.0
	player_sprite.play(anim_name)


## 1. 只有盾卫的盾牌能提前碰到球棒。
func _is_shield_target(target: Dictionary) -> bool:
	# 步骤1：店员与普通丧尸使用相同的近战距离。
	return boss != null and target == boss.target and boss.definition.is_final


## 1. 每个目标分别计算暴击和穿透伤害。
## 1.1 命中后只画一道刀光，按目标恢复专注。
## 2. 按挡盾后实际扣掉的血量吸血。
func _resolve_player_attack() -> void:
	# 步骤1：穿透按固定伤害加在暴击之后。
	var dealt := 0
	var focus_gain := 0.0
	for z in _combat_targets():
		if z["dead"]:
			continue
		var znode: Node2D = z["node"]
		var dist := absf(znode.position.x - player_node.position.x)
		var hit_reach := PLAYER_ATTACK_RANGE + (42.0 if _is_shield_target(z) else 8.0)
		if dist <= hit_reach:
			var critical := combat_rng.randi_range(1, 100) <= int(stats.crit)
			var damage := int(stats.atk)
			if critical:
				damage = roundi(damage * float(stats.crit_dmg) / 100.0)
			damage += int(stats.pen)
			var before := int(z.hp)
			_damage_zombie(z, damage, critical)
			dealt += before - int(z.hp)
			focus_gain += SkillSystem.FOCUS_ON_CRIT if critical else SkillSystem.FOCUS_ON_HIT
	# 步骤1.1：命中才画刀光，多目标只画一次。
	if focus_gain > 0.0:
		_spawn_swing_arc(false)
		if skill_system.recover_focus(focus_gain):
			hud.set_skills_state(skill_system.get_view(float(stats.cdr)))
	# 步骤2：挡掉的伤害和溢出伤害都不吸血。
	if dealt > 0:
		var recovered := roundi(dealt * float(stats.lifesteal) / 100.0)
		if recovered > 0 and player_hp < stats.max_hp:
			player_hp = mini(player_hp + recovered, stats.max_hp)
			_refresh_hud()


## 1. 推进飞行中的铁管和技能冷却。
## 1.1 走路或待机时自然恢复专注。
## 1.2 缺血时优先自动包扎。
## 2. 等普攻命中后再接技能，有目标才扣专注。
## 3. 释放、蓄力结束或倒计时变化时更新手册。
func _update_skills(delta: float) -> void:
	# 步骤1：铁管先结算，后续攻击跳过死者。
	_update_pipe(delta)
	var cdr := float(stats.cdr)
	var changed := skill_system.advance(delta, cdr)
	# 步骤1.1：自然恢复不受手表解锁影响。
	if player_sprite.animation == &"walk" or player_sprite.animation == &"idle":
		if skill_system.recover_focus(SkillSystem.FOCUS_PER_SECOND * delta):
			changed = true
	# 步骤1.2：血量低于阈值且有存货时自动包扎。
	if not player_skill_anim and bandages > 0 and bandage_cd <= 0.0 and player_hp * 100 < int(stats.max_hp) * BANDAGE_THRESHOLD:
		_use_bandage()
		_play_skill_anim(&"bandage")
	# 步骤2：普攻还没落下时不切换攻击动作。
	for skill: Dictionary in SkillSystem.SKILLS:
		if player_skill_anim or (player_attacking and not player_hit_done):
			break
		if not skill_system.can_trigger(skill):
			continue
		match skill.id:
			"heavy_swing":
				if not _has_zombie_in_radius(float(skill.radius)):
					continue
				_play_skill_anim(&"heavy_swing", skill)
			"toss_pipe":
				if _find_visible_closest_zombie().is_empty():
					continue
				_play_skill_anim(&"toss_pipe", skill)
		skill_system.spend_focus_and_start_cooldown(skill)
		changed = true
	# 步骤3：同帧多个技能只刷新一次。
	if changed:
		hud.set_skills_state(skill_system.get_view(cdr))


## 1. 共用选敌列表，Boss 单独计算攻击时间。
func _combat_targets() -> Array[Dictionary]:
	# 步骤1：保留原目标，铁管才能识别死亡。
	if boss == null:
		return zombies
	var targets: Array[Dictionary] = zombies.duplicate()
	targets.append(boss.target)
	return targets


## 1. 重挥起手和命中都按盾面距离判断。
func _in_swing_range(z: Dictionary, radius: float) -> bool:
	# 步骤1：盾卫站得远，盾面却够得着。
	var target: Node2D = z.node
	var dx := player_node.position.x - target.position.x
	return dx >= -20.0 and dx <= radius + (SHIELD_REACH_BONUS if _is_shield_target(z) else 0.0)


## 1. 找到第一个能打中的活目标。
func _has_zombie_in_radius(radius: float) -> bool:
	# 步骤1：倒地的丧尸不会触发重挥。
	for z in _combat_targets():
		if not z.dead and _in_swing_range(z, radius):
			return true
	return false


func _find_visible_closest_zombie() -> Dictionary:
	var best := {}
	var best_dist := INF
	for z in _combat_targets():
		if z.dead:
			continue
		var node: Node2D = z.node
		if node.position.x < 40.0 or node.position.x > VIEW_SIZE.x - 40.0:
			continue
		var dist := absf(node.position.x - player_node.position.x)
		if dist < best_dist:
			best_dist = dist
			best = z
	return best


## 1. 在挥棒扫出的那一帧结算伤害。
## 2. 命中多个目标也只画一道弧、响一次。
func _fire_heavy_swing(skill: Dictionary) -> void:
	# 步骤1：与普攻共用扣血、击退和击杀奖励。
	var radius := float(skill.radius)
	var damage := roundi(int(stats.atk) * int(skill.power) / 100.0)
	var hit := false
	for z in _combat_targets():
		if z.dead:
			continue
		if _in_swing_range(z, radius):
			_damage_zombie(z, damage, false, Strike.HEAVY)
			hit = true
	if not hit:
		return

	# 步骤2：重挥共用一道大弧，火花各自保留。
	_spawn_swing_arc(true)
	sound_bank.play("heavy_swing", -2.0, 0.03)
	sound_bank.play("player_voice", -3.0, 0.04)


## 1. 按命中帧选弧线，重挥向两侧拉长。
## 2. 按角色朝向翻转弧线，放在火花下方。
## 3. 顺着挥击方向掠过，淡出后回收。
func _spawn_swing_arc(heavy: bool) -> void:
	# 步骤1：木棒尖在肩高，斧刃和管口贴地。
	var path := PackedVector2Array([
		Vector2(-58, -148), Vector2(-134, -132), Vector2(-150, -63), Vector2(-80, -27)
	])
	var width := 7.0
	var gold := Color("#ffca68")
	var duration := 0.16
	if heavy:
		path = PackedVector2Array([
			Vector2(-45, -119), Vector2(-223, -108), Vector2(-206, -4), Vector2(-24, -26)
		])
		width = 14.0
		gold = Color("#ff922e")
		duration = 0.20
	elif player_sprite.sprite_frames == player_axe_frames:
		path = PackedVector2Array([
			Vector2(-54, -146), Vector2(-108, -104), Vector2(-145, -35), Vector2(-94, -3)
		])
		width = 8.0
		gold = Color("#ffae47")
	elif player_sprite.sprite_frames == player_sb_frames:
		path = PackedVector2Array([
			Vector2(-67, -133), Vector2(-143, -92), Vector2(-150, -34), Vector2(-83, -5)
		])
		width = 12.0
		gold = Color("#ff811e")
		duration = 0.19

	# 步骤2：跟着实际播放的动作，换装不串色。
	var arc := Node2D.new()
	arc.z_index = 33
	arc.position = player_node.position
	arc.scale.x = -1.0 if player_sprite.flip_h else 1.0
	arc.material = sun_glow.material
	arc.draw.connect(_draw_swing_arc.bind(arc, path, width, gold))
	world_root.add_child(arc)

	# 步骤3：先亮后收，停顿时刀光仍会消退。
	var drift := Vector2(-16, 2) if heavy else Vector2(-6, 9)
	drift.x *= arc.scale.x
	var tw := arc.create_tween().set_parallel()
	tw.tween_property(arc, "position", arc.position + drift, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(arc.queue_free)


## 1. 沿曲线算出笔画方向，两头收尖。
## 2. 从外到内叠橘色光晕、金边和奶白亮芯。
func _draw_swing_arc(arc: Node2D, path: PackedVector2Array, width: float, gold: Color) -> void:
	# 步骤1：落笔轻，过半压粗，末端提笔。
	var centers := PackedVector2Array()
	var offsets := PackedVector2Array()
	for i in range(1, 28):
		var t := float(i) / 28.0
		var point := path[0].bezier_interpolate(path[1], path[2], path[3], t)
		var tangent := path[0].bezier_derivative(path[1], path[2], path[3], t)
		var pressure := sin(PI * t) * (0.65 + 0.7 * t + 0.045 * sin(23.0 * t))
		centers.append(point)
		offsets.append(tangent.orthogonal().normalized() * width * pressure * 0.5)

	# 步骤2：宽笔淡、窄笔亮，沿原路描出刀锋。
	var sizes := PackedFloat32Array([3.6, 2.6, 1.8, 1.0, 0.54])
	var colors := PackedColorArray([
		Color(gold, 0.055), Color(gold, 0.10), Color(gold, 0.20),
		Color(gold, 0.54), Color("#fff7d6")
	])
	for layer in sizes.size():
		var stroke := PackedVector2Array([path[0]])
		for i in centers.size():
			stroke.append(centers[i] + offsets[i] * sizes[layer])
		stroke.append(path[3])
		for i in range(centers.size() - 1, -1, -1):
			stroke.append(centers[i] - offsets[i] * sizes[layer])
		arc.draw_colored_polygon(stroke, colors[layer])


## 1. 震地还在强震时，不用挥棒的小震动盖住它。
func _shake_on_hit(power: float) -> void:
	# 步骤1：按当前剩余振幅比较。
	if shake_power * shake_timer / 0.14 <= power:
		shake_timer = 0.14
		shake_power = power


## 1. 消耗 1 卷绷带按最大生命比例回血。
## 2. 更新血条和物资数，飘出绿十字和回复量。
## 3. 在主角身后淡出暖绿光晕并保存进度。
func _use_bandage() -> void:
	# 步骤1：扣除 1 卷绷带并进入短冷却。
	bandages = maxi(bandages - 1, 0)
	bandage_cd = BANDAGE_COOLDOWN
	var max_hp := int(stats.max_hp)
	var recovered := mini(max_hp - player_hp, roundi(max_hp * BANDAGE_HEAL_PCT / 100.0))
	player_hp += recovered
	# 步骤2：绿十字从身旁升起，回复量显示在头顶。
	sound_bank.play("bandage", -5.0, 0.03)
	_refresh_hud()
	_spawn_player_sparks(PlayerSpark.BANDAGE)
	_spawn_float_text(player_node.position + Vector2(0, -210), "绷带 +%d" % recovered, Color("#baf3bc"), 18)
	# 步骤3：单独画光晕，保留受击闪白和复位。
	var glow := Sprite2D.new()
	glow.texture = sun_glow.texture
	glow.material = sun_glow.material
	glow.z_index = -1
	glow.position = Vector2(0, -84)
	glow.scale = Vector2(0.41, 0.44)
	glow.modulate = Color(0.68, 1.0, 0.52, 0.32)
	player_node.add_child(glow)
	var fade := glow.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(glow, "modulate:a", 0.0, 0.22)
	fade.tween_callback(glow.queue_free)
	_save_progress()


## 1. 升级和通关画金星，包扎画浅绿十字。
## 2. 通关时星光围成一圈，其他光点从两侧升起。
## 3. 整组淡出后移除。
func _spawn_player_sparks(kind: PlayerSpark) -> void:
	# 步骤1：同一组光点共用形状和颜色。
	var celebrating := kind == PlayerSpark.CHAPTER_CLEAR
	var stars := kind != PlayerSpark.BANDAGE
	var tint := Color("#ffdf8b") if stars else Color("#baf3bc")
	var shape: PackedVector2Array
	if stars:
		shape = PackedVector2Array(GOLD_STAR)
	else:
		shape = PackedVector2Array([
			Vector2(-2, -6), Vector2(2, -6), Vector2(2, -2), Vector2(6, -2),
			Vector2(6, 2), Vector2(2, 2), Vector2(2, 6), Vector2(-2, 6),
			Vector2(-2, 2), Vector2(-6, 2), Vector2(-6, -2), Vector2(-2, -2),
		])

	# 步骤2：通关星光沿椭圆散开，避开血条。
	var burst := Node2D.new()
	burst.z_index = 26
	player_node.add_child(burst)
	var starts: Array[Vector2] = [Vector2(-46, -92), Vector2(52, -65), Vector2(42, -103), Vector2(-54, -46)]
	var duration := 0.85 if celebrating else 0.55
	var count := 10 if celebrating else starts.size()
	var tw := burst.create_tween().set_parallel()
	for i in count:
		var spark := Polygon2D.new()
		spark.polygon = shape
		spark.color = DeskHud.GOLD if celebrating and i % 2 == 0 else tint
		spark.scale = Vector2.ONE * (0.75 if i % 2 == 1 else 1.0)
		burst.add_child(spark)
		var destination: Vector2
		if celebrating:
			var direction := Vector2.from_angle(TAU * i / count)
			spark.position = Vector2(0, -70) + direction * Vector2(48, 50)
			destination = Vector2(0, -76) + direction * Vector2(88, 76)
		else:
			spark.position = starts[i]
			var drift := Vector2(signf(spark.position.x) * 17.0, -46.0 if stars else -36.0)
			destination = spark.position + drift * spark.scale.x
		tw.tween_property(spark, "position", destination, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# 步骤3：先看清形状，再整组淡出。
	tw.tween_property(burst, "modulate:a", 0.0, duration - 0.15).set_delay(0.15)
	tw.chain().tween_callback(burst.queue_free)


## 1. 在松手那一帧找到画面内最近的存活丧尸。
## 2. 投出更醒目的锈铁管，清晰旋转飞向目标。
func _fire_toss_pipe(skill: Dictionary) -> void:
	# 步骤1：优先砸向迎面走来的第一只丧尸。
	var target := _find_visible_closest_zombie()
	if target.is_empty():
		return

	# 步骤2：加大尺寸并加深描边，飞在空中一眼就能看清。
	var pipe := Node2D.new()
	pipe.position = player_node.position + Vector2(-38, -94)
	pipe.z_index = 34
	pipe.draw.connect(func():
		pipe.draw_rect(Rect2(-28, -7, 56, 14), Color("#2c1f1a"))
		pipe.draw_rect(Rect2(-26, -5, 52, 10), Color("#9d7b64"))
		pipe.draw_rect(Rect2(-26, -4, 52, 3), Color("#e7d3bf"))
		pipe.draw_rect(Rect2(14, -8, 9, 16), DeskHud.BRASS)
		pipe.draw_rect(Rect2(-21, -7, 6, 14), Color("#5c4135"))
	)
	world_root.add_child(pipe)
	pipe_flight = {
		"node": pipe, "target": target, "start": pipe.position, "elapsed": 0.0,
		"damage": roundi(int(stats.atk) * int(skill.power) / 100.0),
	}


## 1. 如果目标已死或正在退场，就收回铁管。
## 2. 旋转飞向火花落点，抵达时只扣一次血。
func _update_pipe(delta: float) -> void:
	# 步骤1：盾卫退场当帧，节点还没释放。
	if pipe_flight.is_empty():
		return
	var pipe: Node2D = pipe_flight.node
	var target: Dictionary = pipe_flight.target
	if target.dead or not is_instance_valid(target.node) or target.node.is_queued_for_deletion():
		pipe.queue_free()
		pipe_flight.clear()
		return

	# 步骤2：每帧跟随目标身上的命中点。
	pipe_flight.elapsed += delta
	var progress := minf(float(pipe_flight.elapsed) / PIPE_FLIGHT_TIME, 1.0)
	var start: Vector2 = pipe_flight.start
	pipe.position = start.lerp(_target_hit_position(target), progress)
	pipe.position.y -= sin(PI * progress) * 76.0
	pipe.rotation = -TAU * 3.5 * progress
	if progress >= 1.0:
		sound_bank.play("pipe_toss", -4.0, 0.06)
		_damage_zombie(target, int(pipe_flight.damage), false, Strike.THROW)
		pipe.queue_free()
		pipe_flight.clear()


## 1. 按 Boss 的姿势找到命中点。
## 2. 普通丧尸按朝向和前扑位置找命中点。
func _target_hit_position(target: Dictionary) -> Vector2:
	# 步骤1：让铁管和火花都落在盾面或身体上。
	var node: Node2D = target.node
	if node is BossSystem:
		var enemy := node as BossSystem
		var ratio := HEAVY_VISUAL_SCALE if enemy.definition.is_final else 1.0
		return node.position + enemy.hit_offset() * ratio
	# 步骤2：取丧尸朝向主角的一侧。
	var sp: AnimatedSprite2D = target.sprite
	var side := -1.0 if sp.flip_h else 1.0
	return node.position + sp.position + Vector2(side * 27.0, -62.0)


## 1. 在击中位置点亮小火花。
## 2. 火花稍微散开后消失。
func _spawn_hit_spark(pos: Vector2) -> void:
	# 步骤1：只在丧尸扣血时创建。
	var fx := Sprite2D.new()
	fx.texture = HIT_TEX
	fx.z_index = 35
	fx.scale = Vector2.ONE * 0.045
	fx.modulate.a = 0.85
	fx.position = pos
	world_root.add_child(fx)
	# 步骤2：在 0.13 秒内散开并淡出。
	var tw := fx.create_tween().set_parallel()
	tw.tween_property(fx, "scale", Vector2.ONE * 0.068, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.13)
	tw.chain().tween_callback(fx.queue_free)


## 1. 盾面优先区分挡住和击穿。
## 2. 其余命中区分飞掷、重管棒和斧头。
func _impact_for(z: Dictionary, strike: Strike) -> Impact:
	# 步骤1：沿用盾卫实际减伤条件。
	var breaker := EquipSystem.has_anti_shield(equipped)
	if _is_shield_target(z) and boss.definition.get("requires_anti_shield", false):
		return Impact.BREAK_SHIELD if breaker else Impact.BLOCK
	# 步骤2：飞掷的铁管不带斧头斜劈效果。
	if strike == Strike.THROW:
		return Impact.PROJECTILE
	if breaker:
		return Impact.PIPE
	return Impact.AXE if equipped.weapon.get("name") == "消防斧" else Impact.BAT


## 1. 从命中点沿指定方向散出尖细火星。
## 2. 火星向外飞，尾端收短并淡出。
func _spray_sparks(pos: Vector2, axis: Vector2, tint: Color, count: int, reach: float, spread: float) -> void:
	# 步骤1：交错长短，中间一束贴着劈砍方向。
	var burst := Node2D.new()
	burst.position = pos
	burst.z_index = 36
	world_root.add_child(burst)
	var tw := burst.create_tween().set_parallel()
	for i in count:
		var side := 2.0 * i / (count - 1) - 1.0
		var ray := axis.normalized().rotated(side * spread)
		var short_ray := i % 2 == 1
		var distance := reach * (1.0 - 0.32 * absf(side)) * (0.7 if short_ray else 1.0)
		var shard := Polygon2D.new()
		shard.polygon = PackedVector2Array([Vector2(-distance * 0.48, 0), Vector2(0, -2), Vector2(8, 0), Vector2(0, 2)])
		shard.rotation = ray.angle()
		shard.position = ray * distance * 0.28
		shard.color = tint.lerp(Color.WHITE, 0.75 if short_ray else 0.0)
		burst.add_child(shard)
		# 步骤2：整束火星共用一次回收。
		var duration := 0.13 + distance * 0.001
		tw.tween_property(shard, "position", ray * distance, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "scale", Vector2(0.18, 0.35), duration)
		tw.tween_property(shard, "modulate:a", 0.0, duration - 0.05).set_delay(0.05)
	tw.chain().tween_callback(burst.queue_free)


## 1. 按武器和盾面结果选择火花、停顿和震幅。
## 1.1 格挡时限频提示，只让盾卫身体受震。
## 1.2 每战首次破盾时补上飘字和三粒金色火星。
## 2. 飞掷不打断主角，近战停在命中帧。
func _play_impact(pos: Vector2, impact: Impact, strike: Strike, direction: float) -> void:
	# 步骤1：球棍轻快，斧头斜劈，管棒直砸。
	var pause_time := 0.035
	var power := 4.5
	match impact:
		Impact.BLOCK:
			_spray_sparks(pos, Vector2(-direction, -0.55), Color("#b4e5ff"), 5, 42.0, 0.85)
			# 步骤1.1：只震动贴图，脚下的预警圈不动。
			if shield_block_text_cd <= 0.0:
				shield_block_text_cd = SHIELD_BLOCK_TEXT_INTERVAL
				_spawn_float_text(pos + Vector2(0, -78), "铁盾格挡", Color("#e6daca"), 19)
				var body := boss._body
				var recoil := body.create_tween().set_ease(Tween.EASE_OUT)
				recoil.tween_property(body, "offset:x", direction * 7.0, 0.045).set_trans(Tween.TRANS_QUAD)
				recoil.tween_property(body, "offset:x", 0.0, 0.16).set_trans(Tween.TRANS_BACK)
			pause_time = 0.018
			power = 2.0
			if strike != Strike.THROW:
				player_sprite.position.x = -direction * 5.0
				player_sprite.create_tween().tween_property(player_sprite, "position:x", 0.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		Impact.BREAK_SHIELD:
			_spawn_hit_spark(pos)
			_spray_sparks(pos, Vector2(direction, -0.2), Color("#ff9024"), 13, 88.0, 2.85)
			# 步骤1.2：换下再换上重管棒也不重复提示。
			if not shield_break_shown:
				shield_break_shown = true
				_spawn_float_text(pos + Vector2(0, -78), "破盾！", Color("#ff9e45"), 30, 0.52)
				_spray_sparks(pos, Vector2.UP, Color("#ffda79"), 3, 104.0, 0.58)
			pause_time = 0.088
			power = 10.0
		Impact.AXE:
			_spawn_hit_spark(pos)
			_spray_sparks(pos, Vector2(direction, 0.95), Color("#ffc066"), 5, 76.0, 0.38)
			pause_time = 0.062
			power = 6.5
		Impact.PIPE:
			_spawn_hit_spark(pos)
			_spray_sparks(pos, Vector2(direction, 0), Color("#ffac44"), 5, 54.0, 0.75)
			pause_time = 0.052
			power = 5.8
		_:
			_spawn_hit_spark(pos)
	# 步骤2：一击扫中多人只保留最强的一次。
	if strike == Strike.THROW:
		if impact != Impact.PROJECTILE:
			_shake_on_hit(power)
		return
	if strike == Strike.HEAVY and impact != Impact.BLOCK:
		pause_time += 0.009
		power += 0.8
	hitstop_timer = maxf(hitstop_timer, pause_time)
	player_sprite.pause()
	_shake_on_hit(power)


## 1. 满进度先出盾卫，末章通关后不重复出。
## 2. 进度未满时按普通击杀数出店员。
func _spawn_due_boss() -> void:
	# 步骤1：两种出场条件同时满足时优先打盾卫。
	var need: int = CHAPTER_NEEDS[chapter_idx]
	if BossSystem.should_spawn_final_boss(chapter_idx, chapter_progress, need, boss != null):
		if not last_chapter_cleared and not shield_retreated:
			_spawn_boss(BossSystem.CH1)
			return
	# 步骤2：旧档超过门槛时，从本次出场重新计数。
	if BossSystem.should_spawn_mini_boss(kills - mini_boss_kill_offset, boss != null, mini_boss_defeated_count):
		mini_boss_kill_offset = kills - BossSystem.mini_boss_kill_goal(mini_boss_defeated_count)
		_spawn_boss(BossSystem.CH1_MINI)


## 1. 重置本场盾牌提示，再设置外观和攻击。
## 1.1 压低红圈，保持身体比例和脚底位置。
## 1.2 暂藏未开纸箱，清除已领取的箱子和碎星。
## 2. 接收落地通知，亮出顶部血条。
## 3. 按出场角色显示街头见闻。
func _spawn_boss(config: Dictionary) -> void:
	# 步骤1：新一场战斗可以再次提示格挡和破盾。
	shield_block_text_cd = 0.0
	shield_break_shown = false
	boss = BossSystem.new()
	boss.name = "StreetBarricadeBoss" if config.is_final else "NightClerkBoss"
	boss.position = Vector2(-140.0, GROUND_Y)
	boss.z_index = 9
	world_root.add_child(boss)
	_add_contact_shadow(boss, config.shadow)
	boss.setup(config, ZOMBIE_FRAMES[0])
	# 步骤1.1：红圈半高约 30 像素，震屏时也能放下。
	boss.scale.y = WARNING_SCALE_Y
	var ratio := HEAVY_VISUAL_SCALE if config.is_final else 1.0
	boss._body.scale = boss._body.scale * ratio / boss.scale
	if actor_weather_mat != null:
		boss._body.material = actor_weather_mat
	# 步骤1.2：避免纸箱和刚出场的 Boss 重叠。
	if is_instance_valid(active_crate):
		active_crate.hide()
	if is_instance_valid(opening_crate):
		opening_crate.hide()
		opening_crate.queue_free()
		opening_crate = null
	# 步骤2：只有前摇结束时才会收到通知。
	boss.impact.connect(_on_boss_impact)
	sound_bank.play("boss_spawn", -4.0, 0.02)
	hud.show_boss_bar(String(config.name), int(boss.target.hp), int(config.max_hp))
	# 步骤3：店员拎着拖把，盾卫堵住街口。
	var intro := "强敌 · %s挡住了街口！" if config.is_final else "注意 · %s拎着拖把走来了"
	hud.show_banner(intro % config.name)
	print("第%d章出场：%s，累计击杀%d" % [chapter_idx + 1, config.name, kills])


## 1. 同步血量和当前技能提示。
func _refresh_boss_bar() -> void:
	# 步骤1：受伤不清掉正在显示的蓄力提示。
	hud.update_boss_bar(int(boss.target.hp), int(boss.definition.max_hp), boss.skill_hint)


## 1. 震地时在落点两侧打出火花并强震。
## 2. 按预警圈检查主角脚下的位置再扣血。
func _on_boss_impact(center: Vector2, radius: float, damage: int, slam: bool) -> void:
	# 步骤1：最大振幅不超过背景预留的边缘。
	if slam:
		sound_bank.play("boss_slam", -2.0, 0.04)
		shake_timer = 0.28
		shake_power = SHAKE_MARGIN * 0.5
		_spawn_hit_spark(center + Vector2(-54, -12))
		_spawn_hit_spark(center + Vector2(54, -12))
	else:
		sound_bank.play("hit", -5.0, 0.08)
	# 步骤2：仍按主角当前防御减伤。
	if absf(player_node.position.x - center.x) <= radius:
		_spawn_hit_spark(player_node.position + Vector2(-22, -58))
		_damage_player(damage)


## 1. 按盾面结果扣血，分开显示伤害和武器提示。
## 1.1 倒下时收窄贴图，避免穿过窗口底边。
## 2. 击倒后发奖励，显示实际收下的绷带数。
## 2.1 如果首次拿到图纸，就记下制作提示。
## 3. 店员累计次数，盾卫倒下时小猫庆祝。
## 3.1 换章后重新安排小猫出场。
## 4. 首章通关时庆祝，合并档案提示并保存。
func _damage_boss(amount: int, critical: bool, prefix: String, blocked: bool) -> void:
	# 步骤1：被挡时只造成原伤害的 15%。
	var pos := boss.position
	var final_dmg := maxi(1, roundi(amount * 0.15)) if blocked else amount
	boss.take_damage(final_dmg)
	# 格挡单独限时显示，伤害数字不重复带提示。
	var height := -224.0 if prefix.is_empty() else -254.0
	_spawn_damage_text(pos + Vector2(0, height), prefix + "-%d" % final_dmg, critical, blocked)
	if blocked and shield_hint_cd <= 0.0:
		shield_hint_cd = 4.5
		hud.show_banner("铁链大盾太硬！需要装备《破盾重管棒》")
	if not boss.target.dead:
		_refresh_boss_bar()
		return
	# 步骤1.1：配合原有翻倒动画，收回站立时的纵向补偿。
	var body := boss._body
	body.create_tween().tween_property(body, "scale", body.scale * Vector2(0.4, WARNING_SCALE_Y), 0.26)
	# 步骤2：按发放前后的差额显示绷带数量。
	var config: Dictionary = boss.definition
	boss = null
	hud.hide_boss_bar()
	var gain_parts := int(config.get("parts_reward", 6))
	var previous_bandages := bandages
	parts += gain_parts
	bandages = mini(MAX_BANDAGES, bandages + int(config.get("bandage_reward", 1)))
	var gain_bandages := bandages - previous_bandages
	var clears_first_chapter: bool = config.is_final and chapter_idx == 0
	_gain_exp(int(config.get("exp_reward", 45)), clears_first_chapter)
	var bandage_note := "绷带+%d" % gain_bandages if gain_bandages > 0 else "绷带已满"
	_spawn_float_text(pos + Vector2(0, -134), "零件+%d  %s" % [gain_parts, bandage_note], DeskHud.GOLD, 18, 1.4)
	_drop_boss_equipment(pos, int(config.min_quality))
	# 步骤2.1：先记下提示，等档案一起显示。
	var reward := "击倒 · %s！" % config.name
	var bp_id := String(config.get("story_blueprint", ""))
	var new_blueprint := not bp_id.is_empty() and bp_id not in unlocked_blueprints
	if new_blueprint:
		unlocked_blueprints.append(bp_id)
		var bp: Dictionary = EquipSystem.BLUEPRINTS[bp_id]
		reward = "获得《%s草图》 · 背包制作需%d零件" % [bp.name, bp.cost_parts]
	print("第%d章击倒：%s，获得零件+%d 绷带+%d" % [chapter_idx + 1, config.name, gain_parts, gain_bandages])
	# 步骤3：先让小猫为刚打完的章节庆祝。
	if config.is_final:
		_show_chapter_cat(CatVisit.CLEAR, CAT_CLEAR_TIME)
		boss_defeated_count += 1
		shield_retreated = false
		if chapter_idx < CHAPTER_NEEDS.size() - 1:
			var need: int = CHAPTER_NEEDS[chapter_idx]
			chapter_progress = maxi(0, chapter_progress - need)
			chapter_idx += 1
			# 步骤3.1：只重置标记，不打断庆祝。
			cat_visits.clear()
			cat_opening_pending = true
		else:
			last_chapter_cleared = true
	else:
		mini_boss_defeated_count += 1
	# 步骤4：通关和新档案共用一张纸条。
	var archive := ArchiveSystem.next_drop_for_boss(config.is_final, collected_archives)
	var discovery := _collect_archive(archive)
	if clears_first_chapter:
		_spawn_player_sparks(PlayerSpark.CHAPTER_CLEAR)
		hud.show_first_chapter_clear(discovery)
	else:
		if new_blueprint and discovery.is_empty():
			sound_bank.play("loot", -3.0, 0.02)
		hud.show_banner(reward if discovery.is_empty() else reward + "\n" + discovery)
	_sync_build_hud()
	_save_progress()


## 1. 按本章掉落表抽到指定品质或更高品质。
## 2. 满包时提示，收下装备后更新背包。
func _drop_boss_equipment(pos: Vector2, min_quality: int) -> void:
	# 步骤1：整件重抽，让基础属性和词条符合品质。
	var item := equip_system.roll_drop(chapter_idx, combat_rng)
	while int(item.quality) < min_quality:
		item = equip_system.roll_drop(chapter_idx, combat_rng)
	# 步骤2：奖励提示跟着掉落飘起，不覆盖击倒字幕。
	var notice_pos := pos + Vector2(-70, -170)
	if not EquipSystem.add_to_bag(bag, item):
		_spawn_float_text(notice_pos, "背包已满，装备未收下", DeskHud.GOLD, 20, 1.8)
		return
	has_dropped_equip = true
	sound_bank.play("loot", -4.0, 0.02)
	hud.set_equipment_state(equipped, bag, stats, _equip_item)
	var message := "[%s] %s" % [EquipSystem.QUALITIES[item.quality], item.name]
	_spawn_float_text(notice_pos, message, EquipSystem.COLORS[item.quality], 20, 1.8)


## 1. 按顺序选场上缺少的款式。
## 2. 按款式设置步速，让脚步跟上位移。
## 3. 记录出生时的血量和出手间隔。
func _spawn_zombie(start_x: float) -> void:
	# 步骤1：按要求跳过仍在场的款式。
	var active_frames: Array[SpriteFrames] = []
	for z in zombies:
		active_frames.append((z["sprite"] as AnimatedSprite2D).sprite_frames)
	while ZOMBIE_FRAMES[next_zombie_index] in active_frames:
		next_zombie_index = (next_zombie_index + 1) % ZOMBIE_FRAMES.size()

	# 步骤2：第一章破衣快，纸箱慢，安全帽居中。
	var first_chapter := chapter_idx == 0
	var speed: float = CH1_ZOMBIE_SPEEDS[next_zombie_index] if first_chapter else ZOMBIE_SPEED
	var node := Node2D.new()
	node.position = Vector2(start_x, GROUND_Y)
	node.z_index = 8
	world_root.add_child(node)

	var variant_idx := next_zombie_index
	var height_mult: float = ZOMBIE_TYPE_SCALES[variant_idx] * randf_range(0.96, 1.04)
	var base_scale := ZOMBIE_SCALE * height_mult
	_add_contact_shadow(node, Vector2(90.0 * height_mult, 16.0))

	var sp := AnimatedSprite2D.new()
	sp.sprite_frames = ZOMBIE_FRAMES[variant_idx]
	sp.speed_scale = speed / ZOMBIE_SPEED
	next_zombie_index = (next_zombie_index + 1) % ZOMBIE_FRAMES.size()
	sp.offset = Vector2(0.0, -208.0)
	sp.scale = base_scale
	sp.material = actor_weather_mat
	sp.flip_h = player_node.position.x < start_x
	node.add_child(sp)
	sp.play(&"walk")

	# 步骤3：场上的丧尸不会在换章时突然变强。
	zombies.append({
		"node": node,
		"sprite": sp,
		"base_scale": base_scale,
		"speed": speed,
		"hp": CH1_ZOMBIE_HP if first_chapter else ZOMBIE_MAX_HP,
		"damage": CH1_ZOMBIE_DAMAGE if first_chapter else ZOMBIE_DAMAGE,
		"interval": CH1_ATTACK_INTERVAL if first_chapter else ZOMBIE_ATTACK_INTERVAL,
		"dead": false,
		"cd": 0.4,
		"hit_timer": 0.0,
		"atk_timer": 0.0,
	})


## 1. 跳过死亡或正在做动作的丧尸。
## 2. 按走近时间和冷却时间预估出手，提前后仰。
## 2.1 冷却结束时照常扣血，身体前扑再回弹。
## 3. 远处继续走，跨过左侧路缘时扬尘。
func _update_zombies(delta: float) -> void:
	# 步骤1：更新冷却和动作剩余时间。
	for i in range(zombies.size() - 1, -1, -1):
		var z := zombies[i]
		if z["dead"]:
			continue
		var node: Node2D = z["node"]
		var sp: AnimatedSprite2D = z["sprite"]
		z["cd"] = maxf(float(z["cd"]) - delta, 0.0)
		z["hit_timer"] = maxf(float(z["hit_timer"]) - delta, 0.0)
		z["atk_timer"] = maxf(float(z["atk_timer"]) - delta, 0.0)
		if float(z["hit_timer"]) > 0.0 or float(z["atk_timer"]) > 0.0:
			continue

		# 步骤2：首击常在走近前就已冷却完毕。
		var dx := player_node.position.x - node.position.x
		sp.flip_h = dx < 0.0
		var walk_time := (absf(dx) - ZOMBIE_ATTACK_RANGE) / float(z.speed)
		var until_attack := maxf(float(z["cd"]), walk_time)
		if until_attack > 0.0:
			var lean := 1.0 - smoothstep(0.0, ZOMBIE_WINDUP_TIME, until_attack)
			sp.rotation_degrees = -signf(dx) * 4.0 * lean
		if absf(dx) <= ZOMBIE_ATTACK_RANGE:
			sp.pause()
			if float(z["cd"]) <= 0.0:
				# 步骤2.1：从当前角度前扑，不移动脚下节点。
				z["atk_timer"] = 0.5
				z["cd"] = z.interval
				var lunge := sp.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				z["motion"] = lunge
				lunge.tween_property(sp, "rotation_degrees", signf(dx) * 14.0, 0.12)
				lunge.parallel().tween_property(sp, "position:x", signf(dx) * 15.0, 0.12)
				lunge.tween_property(sp, "rotation_degrees", 0.0, 0.32).set_trans(Tween.TRANS_BACK)
				lunge.parallel().tween_property(sp, "position:x", 0.0, 0.32).set_trans(Tween.TRANS_BACK)
				_damage_player(int(z.damage))
		else:
			# 步骤3：只在后脚进画面的那一帧扬尘。
			var previous_x := node.position.x
			node.position.x += signf(dx) * float(z.speed) * delta
			if previous_x < ENTRY_STEP_X and node.position.x >= ENTRY_STEP_X:
				_puff_dust(node.position, -1.0, node.z_index + 1, 2)
			if not sp.is_playing():
				sp.play(&"walk")


## 1. 在接触位置播放本次攻击的反馈。
## 1.1. Boss 受伤不后退，倒下时单独发奖励。
## 2. 打断前扑，闪白并后退。
## 3. 死亡时发奖励并翻倒淡出，否则压缩回弹。
## 3.1 翻倒时收窄身体，重击时多翻一点再弹回。
## 3.2 仅存活时保留可打断的受击动画。
func _damage_zombie(z: Dictionary, amount: int, critical := false, strike: Strike = Strike.NORMAL) -> void:
	# 步骤1：先取命中点，再移动受击目标。
	if strike == Strike.NORMAL:
		sound_bank.play("hit", -4.0 if not critical else -1.5, 0.04)
	var node: Node2D = z["node"]
	var impact := _impact_for(z, strike)
	var direction := -1.0 if node.position.x < player_node.position.x else 1.0
	_play_impact(_target_hit_position(z), impact, strike, direction)
	var prefix := "重挥 " if strike == Strike.HEAVY else ""
	# 步骤1.1：普攻、重挥和飞来的铁管共用此处。
	if node is BossSystem:
		_damage_boss(amount, critical, prefix, impact == Impact.BLOCK)
		return
	var sp: AnimatedSprite2D = z["sprite"]
	z["hp"] = maxi(int(z["hp"]) - amount, 0)
	var text_pos := node.position + Vector2(0.0, -135.0 if prefix.is_empty() else -165.0)
	_spawn_damage_text(text_pos, prefix + "-%d" % amount, critical)

	# 步骤2：取消前扑，从当前姿势后退。
	var motion: Tween = z.get("motion")
	if motion and motion.is_valid():
		motion.kill()
	sp.pause()
	var push := 18.0
	if impact == Impact.AXE:
		push = 28.0
	elif impact == Impact.PIPE:
		push = 23.0
	sp.modulate = Color(1.8, 1.8, 1.8)
	var tw := sp.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	tw.tween_property(sp, "modulate", Color.WHITE, 0.12)
	node.position.x += direction * push
	sp.position.x -= direction * push
	tw.tween_property(sp, "position:x", 0.0, 0.12)

	# 步骤3：死亡时立即结算，倒地后淡出。
	if int(z["hp"]) <= 0:
		# 倒地回调会引用丧尸，丧尸不再引用动画。
		z.erase("motion")
		z["dead"] = true
		_on_zombie_killed(node.position)
		# 步骤3.1：翻倒时先收窄身体，给震屏留出底边。
		if critical or strike == Strike.HEAVY:
			tw.tween_property(sp, "rotation_degrees", direction * 88.0, 0.27).set_ease(Tween.EASE_IN)
			var rebound := tw.tween_property(sp, "rotation_degrees", direction * 78.0, 0.12)
			rebound.from(direction * 88.0).set_delay(0.27).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(sp, "rotation_degrees", direction * 78.0, 0.32).set_ease(Tween.EASE_IN)
		var z_scale: Vector2 = z.get("base_scale", ZOMBIE_SCALE)
		tw.tween_property(sp, "scale", z_scale * Vector2(0.46, 0.88), 0.16).set_delay(0.11)
		tw.tween_property(node, "modulate:a", 0.0, 0.3).set_delay(0.28)
		tw.chain().tween_callback(func():
			zombies.erase(z)
			node.queue_free()
		)
	else:
		# 步骤3.2：存活时才记录可打断的动画。
		var z_scale: Vector2 = z.get("base_scale", ZOMBIE_SCALE)
		z["motion"] = tw
		z["hit_timer"] = 0.24
		tw.tween_property(sp, "rotation_degrees", direction * 9.0, 0.08)
		tw.tween_property(sp, "scale", z_scale * Vector2(0.88, 1.04), 0.08)
		tw.chain().tween_property(sp, "rotation_degrees", 0.0, 0.12).set_trans(Tween.TRANS_BACK)
		tw.tween_property(sp, "scale", z_scale, 0.12).set_trans(Tween.TRANS_BACK)


## 1. 扣血，重新计算手表显示时间。
## 2. 生命归零时复活，撤离盾卫后立即保存。
func _damage_player(amount: int) -> void:
	# 步骤1：连续受伤从最后一次计时。
	if watch_unlocked:
		watch_display_left = DAMAGE_DISPLAY_SECONDS
	amount = maxi(1, amount - int(stats.def))
	player_hp = maxi(player_hp - amount, 0)
	_spawn_float_text(player_node.position + Vector2(0.0, -155.0), "-%d" % amount, Color(1.0, 0.45, 0.42), 18)
	player_sprite.modulate = Color(1.5, 0.9, 0.9)
	player_sprite.create_tween().tween_property(player_sprite, "modulate", Color.WHITE, 0.12)
	# 步骤2：未装破盾武器不敌盾卫时安全撤回街区攒零件，绝不卡死。
	if player_hp <= 0:
		player_hp = stats.max_hp
		if boss != null and bool(boss.definition.get("requires_anti_shield", false)) and not EquipSystem.has_anti_shield(equipped):
			boss.queue_free()
			boss = null
			hud.hide_boss_bar()
			shield_retreated = true
			hud.show_banner("盾卫太强，先回街区攒零件制作《破盾重管棒》！")
			_save_progress()
	_refresh_hud()


## 1. 累计进度，首次过半时让小猫现身。
## 2. 发放经验和物资，第三和第六杀掉道具。
## 3. 累计击杀，检查是否生成纸箱。
## 3.1. 保存前收下本次掉落的小票。
func _on_zombie_killed(pos: Vector2) -> void:
	# 步骤1：满进度只触发盾卫，不在这里换章。
	kills += 1
	chapter_progress += 1
	# 每次加一，奇数目标向上取整才算过半。
	if chapter_progress == ceili(CHAPTER_NEEDS[chapter_idx] * 0.5):
		_show_chapter_cat(CatVisit.MIDPOINT, CAT_MIDPOINT_TIME)
	# 步骤2：发经验，随机掉落绷带或零件。
	_gain_exp(EXP_PER_ZOMBIE)
	var bandage_chance := CH1_BANDAGE_CHANCE if chapter_idx == 0 else 0.20
	if bandages < MAX_BANDAGES and combat_rng.randf() < bandage_chance:
		bandages += 1
		_spawn_float_text(pos + Vector2(0, -110), "绷带 +1", Color("#baf3bc"), 16, 0.7)
	elif combat_rng.randf() < 0.28:
		parts += 1
		_spawn_float_text(pos + Vector2(0, -110), "零件 +1", DeskHud.GOLD, 16, 0.7)
	_refresh_hud()
	if kills == WATCH_KILLS and not watch_unlocked:
		hud.fly_pickup(world_root.to_global(pos), true, _equip_watch)
	elif kills == MAP_KILLS and not map_unlocked:
		hud.fly_pickup(world_root.to_global(pos), false, _unfold_map)
	# 步骤3：累计清怪后在路边刷出可翻开的废墟纸箱（大件日常装备和主要零件从这里出）。
	kills_since_crate += 1
	if active_crate == null and boss == null and (kills == 2 or kills_since_crate >= CRATE_KILL_INTERVAL):
		kills_since_crate = 0
		_spawn_scavenge_crate()
	# 步骤3.1：小票和本次击杀一起写入存档。
	var discovery := _collect_archive(ArchiveSystem.next_drop_for_kill(kills, collected_archives))
	if not discovery.is_empty():
		hud.show_banner(discovery)
	_save_progress()


## 1. 如果本次有新档案，就记下编号。
## 2. 更新手账，把提示交给本次击倒一起显示。
func _collect_archive(item: Dictionary) -> String:
	# 步骤1：没有新档案就不附加提示。
	if item.is_empty():
		return ""
	collected_archives.append(item.id)
	sound_bank.play("loot", -3.0, 0.02)
	# 步骤2：档案立即可读，不必等横幅消失。
	hud.set_archive_state(ArchiveSystem.get_view(collected_archives))
	return "发现档案 · " + String(item.title)


## 1. 把纸箱和接地阴影放在左侧路沿。
## 2. 用晚霞的渐变纹理在箱子背后点暖光。
## 3. 循环明暗变化，纸箱离树时停止。
func _spawn_scavenge_crate() -> void:
	# 步骤1：箱底和接地阴影都贴着台沿。
	var crate := Node2D.new()
	crate.position = Vector2(-90.0, GROUND_Y)
	crate.z_index = 7
	var body := Node2D.new()
	body.name = "Body"
	crate.add_child(body)
	body.add_child(_make_shadow(96.0, 16.0))
	# 步骤2：光晕越过箱沿，保留箱面细节。
	var glow := Sprite2D.new()
	glow.texture = sun_glow.texture
	glow.material = sun_glow.material
	glow.position = Vector2(0, -48)
	glow.scale = Vector2(0.38, 0.30)
	glow.modulate = Color(1.0, 0.76, 0.30, 0.26)
	body.add_child(glow)
	var sp := Sprite2D.new()
	sp.name = "Box"
	sp.texture = CRATE_TEX
	sp.scale = Vector2.ONE * 0.42
	sp.offset = Vector2(0.0, -124.0)
	body.add_child(sp)
	world_root.add_child(crate)
	active_crate = crate
	# 步骤3：光晕跟随纸箱一起退场。
	var pulse := glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glow.tree_exiting.connect(pulse.kill, CONNECT_ONE_SHOT)
	pulse.tween_property(glow, "modulate:a", 0.66, 1.0)
	pulse.tween_property(glow, "modulate:a", 0.26, 1.0)


## 1. Boss 在场、箱子隐藏或已开箱时取消悬停。
## 2. 把箱面换算到窗口坐标，跟随震屏移动。
func _update_crate_hint() -> void:
	# 步骤1：开箱动画期间也不再命中。
	if boss != null or not is_instance_valid(active_crate) or not active_crate.is_visible_in_tree():
		hud.update_crate_hint(Rect2())
		return
	# 步骤2：只检查箱面，不包含外围光晕。
	hud.update_crate_hint(active_crate.get_global_transform_with_canvas() * CRATE_BODY)


## 1. Boss 退场后纸箱才继续靠近。
## 2. 走到纸箱旁自动翻开搜刮。
func _update_scavenge_crate(delta: float) -> void:
	# 步骤1：战斗期间不移动也不开箱。
	if boss != null or not is_instance_valid(active_crate):
		return
	active_crate.show()
	active_crate.position.x += CRATE_SPEED * delta
	# 步骤2：靠近主角脚前约 120 像素时翻开纸箱。
	if absf(player_node.position.x - active_crate.position.x) <= 122.0:
		_open_scavenge_crate()


## 1. 翻开纸箱，发放零件、经验和绷带。
## 2. 检查装备掉落并保存奖励。
## 3. 箱子轻弹后淡出，碎星飞散后一起回收。
func _open_scavenge_crate() -> void:
	# 步骤1：先解除引用防止重复触发。
	var crate := active_crate
	active_crate = null
	crates_opened += 1
	var pos := crate.position
	sound_bank.play("loot", -4.0, 0.03)
	var gain_parts := combat_rng.randi_range(2, 4)
	parts += gain_parts
	_gain_exp(EXP_PER_CRATE)
	var notes := PackedStringArray(["零件+%d" % gain_parts])
	var bandage_chance := CH1_CRATE_BANDAGE_CHANCE if chapter_idx == 0 else 0.55
	if bandages < MAX_BANDAGES and combat_rng.randf() < bandage_chance:
		bandages += 1
		notes.append("绷带+1")
	# 步骤2：首个纸箱必出日常装备，后续按 55% 概率翻出普通/精良装备。
	if bag.size() < EquipSystem.BAG_LIMIT and (not has_dropped_equip or combat_rng.randf() < 0.55):
		var item := equip_system.roll_drop(chapter_idx, combat_rng, 1)
		if EquipSystem.add_to_bag(bag, item):
			has_dropped_equip = true
			hud.show_banner("搜刮纸箱 · 获得 [%s] %s" % [EquipSystem.QUALITIES[item.quality], item.name])
	_spawn_float_text(pos + Vector2(0, -110), "翻开纸箱  " + " ".join(notes), DeskHud.GOLD, 18, 1.1)
	_sync_build_hud()
	_save_progress()
	# 步骤3：只弹起箱子，影子留在地面。
	opening_crate = crate
	var body := crate.get_node("Body") as Node2D
	var box := body.get_node("Box") as Sprite2D
	var size := box.scale
	var tw := crate.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "scale", size * 1.12, 0.07)
	tw.parallel().tween_property(box, "position:y", -6.0, 0.07)
	tw.tween_property(box, "scale", size, 0.11)
	tw.parallel().tween_property(box, "position:y", 0.0, 0.11)
	tw.parallel().tween_property(body, "modulate:a", 0.0, 0.11).set_ease(Tween.EASE_IN)
	_burst_crate_stars(crate)


## 1. 从箱口向两边撒出五颗金褐色碎星。
## 2. 碎星缩小淡出，连同箱子一起回收。
func _burst_crate_stars(crate: Node2D) -> void:
	# 步骤1：让小星落在两颗亮星之间。
	var burst := Node2D.new()
	burst.position = Vector2(0, -76)
	crate.add_child(burst)
	var tw := burst.create_tween().set_parallel()
	for i in 5:
		var star := Polygon2D.new()
		star.polygon = PackedVector2Array(GOLD_STAR)
		var small := i % 2 == 1
		star.color = Color("#c7864e") if small else DeskHud.GOLD
		star.scale = Vector2.ONE * (0.52 if small else 0.78)
		var angle := (i - 2) * 0.55
		star.rotation = angle * 0.4
		burst.add_child(star)
		var end := Vector2.UP.rotated(angle) * (38.0 if small else 56.0)
		tw.tween_property(star, "position", end, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(star, "scale", Vector2.ONE * 0.18, 0.2).set_delay(0.12)
	# 步骤2：纸箱先消失，星星多留一瞬。
	tw.tween_property(burst, "modulate:a", 0.0, 0.2).set_delay(0.12)
	tw.chain().tween_callback(crate.queue_free)


## 1. 在主角身后铺一层独立的暖金光。
## 2. 光晕向外散开，淡出后移除。
func _spawn_level_glow() -> void:
	# 步骤1：共用太阳纹理，避开角色的受击变色。
	var glow := Sprite2D.new()
	glow.texture = sun_glow.texture
	glow.material = sun_glow.material
	glow.z_index = -1
	glow.position = Vector2(0, -86)
	glow.scale = Vector2(0.34, 0.4)
	glow.modulate = Color(1.0, 0.68, 0.23, 0.48)
	player_node.add_child(glow)
	# 步骤2：柔光只改变自身的大小和亮度。
	var tw := glow.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(glow, "scale", Vector2(0.54, 0.45), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(glow, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(glow.queue_free)


## 1. 累加经验，满额时连续升级。
## 2. 只补上本次升级增加的生命上限。
## 2.1 显示光晕和最终等级，通关时共用庆祝星光。
func _gain_exp(amount: int, celebrating := false) -> void:
	# 步骤1：先算完这次一共升到几级。
	player_exp += amount
	var leveled := false
	while player_exp >= EquipSystem.exp_for_level(player_level):
		player_exp -= EquipSystem.exp_for_level(player_level)
		player_level += 1
		leveled = true
	# 步骤2：连升多级也按总差额补血。
	if leveled:
		var old_max := int(stats.max_hp)
		stats = EquipSystem.calc_stats_with_talent(equipped, talent_id, player_level)
		player_hp = mini(player_hp + int(stats.max_hp) - old_max, int(stats.max_hp))
		# 步骤2.1：同时通关时只撒一圈金星。
		sound_bank.play("loot", -3.5, 0.02)
		_spawn_level_glow()
		if not celebrating:
			_spawn_player_sparks(PlayerSpark.LEVEL_UP)
		_spawn_float_text(player_node.position + Vector2(0, -235), "升级！Lv.%d" % player_level, Color("#ffe38a"), 22, 1.2)
		_sync_build_hud()


## 1. 拆解背包里不需要的旧装备换取废料零件。
func _salvage_item(item_id: int) -> void:
	# 步骤1：按装备品质折算零件数并刷新背包。
	var gain := EquipSystem.salvage_item(bag, item_id)
	if gain <= 0:
		return
	parts += gain
	sound_bank.play("ui_click", -5.0, 0.04)
	hud.show_banner("拆解旧装备 · 获得 %d 废料零件" % gain)
	_sync_build_hud()
	_save_progress()


## 1. 检查图纸、零件和原武器的存放位置。
## 2. 制作成功后扣费、收回原武器并换装。
func _craft_blueprint(bp_id: String) -> void:
	# 步骤1：校验图纸、持有状态和零件数量。
	if not EquipSystem.BLUEPRINTS.has(bp_id) or EquipSystem.owns_blueprint_item(bp_id, equipped, bag):
		return
	var bp: Dictionary = EquipSystem.BLUEPRINTS[bp_id]
	var cost := int(bp.cost_parts)
	if parts < cost:
		hud.show_banner("废料零件不足（需要 %d）" % cost)
		return
	# 本轮满包制作要求保留原武器，先查空位。
	var prev: Dictionary = equipped[bp.slot]
	if not prev.is_empty() and not EquipSystem.has_bag_space(bag):
		hud.show_banner("背包已满，请先为原武器腾出一格")
		return
	# 步骤2：有位置才分配编号、扣费并换装。
	var crafted := equip_system.craft_blueprint(bp_id)
	if crafted.is_empty():
		return
	parts -= cost
	if not prev.is_empty():
		bag.append(prev)
	equipped[crafted.slot] = crafted
	shield_retreated = false
	sound_bank.play("loot", -3.0, 0.02)
	hud.show_banner("制作成功 · 已装备《%s》！" % crafted.name)
	_apply_build_changes(true)


## 1. 换上指定装备，重算属性和当前挥棒速度。
## 2. 同步血条和装备卡，保存结果。
func _equip_item(item_id: int) -> void:
	# 步骤1：换装不额外回血，血量不超过上限。
	if not EquipSystem.equip_item(equipped, bag, item_id):
		return
	if EquipSystem.has_anti_shield(equipped):
		shield_retreated = false
	sound_bank.play("ui_click", -7.0, 0.04)
	# 步骤2：按当前天赋同步换装结果并播放掏包换装动作。
	_apply_build_changes(true)


## 1. 替换当前天赋。
## 2. 立即应用属性并保存选择。
func _select_talent(id: String) -> void:
	# 步骤1：一次只保留一个方向。
	talent_id = id
	sound_bank.play("ui_click", -7.0, 0.04)
	print("切换天赋：%s" % talent_id)
	# 步骤2：沿用换装时的血量和攻速处理。
	_apply_build_changes()


## 1. 按当前手里拿的武器名称返回专属动画集。
func _frames_for_weapon() -> SpriteFrames:
	# 步骤1：没有专属动作的武器自动回退到默认棒球棍动画。
	var weapon: Dictionary = equipped.get("weapon", {})
	var wname := String(weapon.get("name", ""))
	if (bool(weapon.get("anti_shield", false)) or wname == "破盾重管棒") and player_sb_frames != null:
		return player_sb_frames
	if wname == "消防斧" and player_axe_frames != null:
		return player_axe_frames
	return player_frames


## 1. 替换动画集前记下走路或待机动作。
## 2. 播放换装或恢复原动作。
func _sync_weapon_frames(play_swap: bool) -> void:
	# 步骤1：替换动画集会重置动作，先记下名称。
	var previous := player_sprite.animation
	var frames := _frames_for_weapon()
	var changed := player_sprite.sprite_frames != frames
	if changed:
		player_sprite.sprite_frames = frames
	# 步骤2：连点时沿用刚播完的换装动作。
	if play_swap and frames.has_animation(&"equip_swap"):
		_play_skill_anim(&"equip_swap")
		_spawn_hit_spark(player_node.position + Vector2(0.0, -72.0))
	elif changed:
		if previous == &"walk" or not frames.has_animation(previous):
			_play_player_walk()
		else:
			player_sprite.play(previous)


## 1. 重算属性，限制血量并同步攻速。
## 1.1. 动作未结束时只记下换装请求。
## 2. 立即刷新卡片并保存进度。
func _apply_build_changes(play_swap := false) -> void:
	# 步骤1：提高生命上限时不额外回血。
	stats = EquipSystem.calc_stats_with_talent(equipped, talent_id, player_level)
	player_hp = mini(player_hp, stats.max_hp)
	# 步骤1.1：保留命中帧，避免技能扣了专注却落空。
	if player_attacking or player_skill_anim:
		swap_pending = swap_pending or play_swap
	else:
		_sync_weapon_frames(play_swap)
	if player_attacking:
		player_sprite.speed_scale = stats.atk_speed
	# 步骤2：卡片打开时也立即更新。
	_sync_build_hud()
	_save_progress()


## 1. 正常开局才读进度，读失败时保护原文件。
## 2. 检查章节和装备，完整后一起恢复。
## 2.1. 旧档补齐计数和标记，检查字段类型。
## 3. 恢复天赋，旧存档按未选择处理。
## 4. 只恢复已知档案，旧档缺少时留空。
func _restore_progress() -> void:
	# 步骤1：从零验收不读正式存档。
	if fresh_run or not FileAccess.file_exists(SAVE_PATH):
		return
	save_read_failed = true
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		push_error("读取进度失败：%s" % error_string(FileAccess.get_open_error()))
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	# 步骤2：章节编号会直接用来查标题和进度。
	if not data is Dictionary:
		push_error("进度存档格式有误：%s" % SAVE_PATH)
		return
	# 步骤2.1：先检查标记，异常时保护原档。
	for key in ["has_dropped_equip", "last_chapter_cleared", "shield_retreated"]:
		if not data.get_or_add(key, false) is bool:
			push_error("进度存档标记有误：%s" % key)
			return
	data.get_or_add("boss_defeated_count", 0)
	data.get_or_add("boss_kill_offset", 0)
	data.get_or_add("mini_boss_defeated_count", 0)
	data.get_or_add("mini_boss_kill_offset", 0)
	data.get_or_add("parts", 0)
	data.get_or_add("bandages", 3)
	data.get_or_add("player_level", 1)
	data.get_or_add("player_exp", 0)
	for key in ["kills", "chapter_idx", "chapter_progress", "boss_defeated_count", "boss_kill_offset",
			"mini_boss_defeated_count", "mini_boss_kill_offset", "parts", "bandages", "player_level", "player_exp"]:
		var value: Variant = data.get(key)
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or value < 0 or int(value) != value:
			push_error("进度存档字段有误：%s" % key)
			return
	if data.chapter_idx >= CHAPTER_NEEDS.size():
		push_error("存档章节不存在：%s" % data.chapter_idx)
		return
	var equipment := equip_system.deserialize(data)
	if equipment.is_empty():
		push_error("装备存档格式有误：%s" % SAVE_PATH)
		return
	equipped = equipment.equipped
	bag = equipment.bag
	parts = int(data.parts)
	bandages = clampi(int(data.bandages), 0, MAX_BANDAGES)
	player_level = maxi(1, int(data.player_level))
	player_exp = maxi(0, int(data.player_exp))
	unlocked_blueprints.clear()
	var saved_bps: Variant = data.get("unlocked_blueprints", [])
	if saved_bps is Array:
		for bp_id in saved_bps:
			if bp_id is String and EquipSystem.BLUEPRINTS.has(bp_id) and bp_id not in unlocked_blueprints:
				unlocked_blueprints.append(bp_id)
	kills = int(data.kills)
	boss_defeated_count = int(data.boss_defeated_count)
	boss_kill_offset = int(data.boss_kill_offset)
	mini_boss_defeated_count = int(data.mini_boss_defeated_count)
	mini_boss_kill_offset = int(data.mini_boss_kill_offset)
	last_chapter_cleared = data.last_chapter_cleared
	shield_retreated = data.shield_retreated
	chapter_idx = int(data.chapter_idx)
	chapter_progress = int(data.chapter_progress)
	has_dropped_equip = data.has_dropped_equip
	# 步骤3：未知天赋只清空选择，保留其他进度。
	var saved_talent: Variant = data.get("talent_id", "")
	if not saved_talent is String or (saved_talent != "" and EquipSystem.get_talent_bonus(saved_talent).is_empty()):
		push_error("存档中的天赋编号无效，已按未选择处理：%s" % SAVE_PATH)
		talent_id = ""
	else:
		talent_id = saved_talent
	# 步骤4：按档案表读取，忽略未知和重复编号。
	var saved_archives: Variant = data.get("collected_archives", [])
	collected_archives.clear()
	if saved_archives is Array:
		for item: Dictionary in ArchiveSystem.get_all():
			if item.id in saved_archives:
				collected_archives.append(item.id)
	save_read_failed = false


## 1. 保存战斗进度、盾卫撤退状态和装备。
## 1.1. 一起保存已收集的档案编号。
## 2. 写完临时文件再替换进度存档。
func _save_progress() -> void:
	# 步骤1：验收或读档失败时不覆盖原文件。
	if fresh_run or save_read_failed:
		return
	var data := equip_system.serialize(equipped, bag)
	# 步骤1.1：档案只存编号，故事从档案表读取。
	data.merge({
		"parts": parts, "bandages": bandages, "player_level": player_level, "player_exp": player_exp,
		"unlocked_blueprints": unlocked_blueprints,
		"kills": kills, "chapter_idx": chapter_idx,
		"boss_defeated_count": boss_defeated_count, "boss_kill_offset": boss_kill_offset,
		"mini_boss_defeated_count": mini_boss_defeated_count, "mini_boss_kill_offset": mini_boss_kill_offset,
		"last_chapter_cleared": last_chapter_cleared, "shield_retreated": shield_retreated,
		"chapter_progress": chapter_progress, "has_dropped_equip": has_dropped_equip,
		"talent_id": talent_id,
		"collected_archives": collected_archives,
	})
	# 步骤2：只替换进度文件，保留独立解锁存档。
	var temp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if not file:
		push_error("打开进度存档失败：%s" % error_string(FileAccess.get_open_error()))
		return
	if not file.store_string(JSON.stringify(data)):
		push_error("写入进度失败：%s" % error_string(file.get_error()))
		return
	file.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(SAVE_PATH))
	if err != OK:
		push_error("替换进度存档失败：%s" % error_string(err))


## 1. 手表落到手腕后启用监测。
## 2. 保存道具并提示玩家。
func _equip_watch() -> void:
	# 步骤1：刚戴上时也能看清两条刻度。
	watch_unlocked = true
	watch_display_left = DAMAGE_DISPLAY_SECONDS
	# 步骤2：记录解锁并提示。
	_save_unlocks()
	hud.show_banner("获得 · 旧智能手表（生命监测已启用）")


## 1. 地图飞到左上角后展开。
## 2. 保存道具并提示玩家。
func _unfold_map() -> void:
	# 步骤1：展开后保持可见。
	map_unlocked = true
	hud.show_map()
	# 步骤2：记录解锁并提示。
	_save_unlocks()
	hud.show_banner("获得 · 手绘街区地图")


## 1. 从零验收时跳过读档。
## 2. 读取两件道具，已有地图就展开。
func _restore_unlocks() -> void:
	# 步骤1：--desk-fresh 只影响本次运行。
	if fresh_run or not FileAccess.file_exists(UNLOCK_PATH):
		return
	# 步骤2：只恢复解锁状态，章节沿用本局进度。
	var file := FileAccess.open(UNLOCK_PATH, FileAccess.READ)
	if not file:
		push_error("读取道具存档失败：%s" % error_string(FileAccess.get_open_error()))
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or not data.get("watch") is bool or not data.get("map") is bool:
		push_error("道具存档格式有误：%s" % UNLOCK_PATH)
		return
	watch_unlocked = data.watch
	map_unlocked = data.map
	if map_unlocked:
		hud.show_map()


## 1. 从零验收时跳过存档。
## 2. 仅在拿到新道具时保存。
func _save_unlocks() -> void:
	# 步骤1：不覆盖正式进度。
	if fresh_run:
		return
	# 步骤2：只写两件道具的解锁状态。
	var file := FileAccess.open(UNLOCK_PATH, FileAccess.WRITE)
	if not file:
		push_error("打开道具存档失败：%s" % error_string(FileAccess.get_open_error()))
		return
	if not file.store_string(JSON.stringify({"watch": watch_unlocked, "map": map_unlocked})):
		push_error("写入道具存档失败：%s" % error_string(file.get_error()))


## 1. 普攻和首领战共用暴击字色，保留格挡提示。
func _spawn_damage_text(pos: Vector2, caption: String, critical: bool, blocked := false) -> void:
	# 步骤1：格挡保留小字号，暴击用金橙色。
	var color := Color("#cfd6de") if blocked else Color(1.0, 0.94, 0.72)
	if critical:
		color = Color("#ffab32")
	_spawn_float_text(pos, caption, color, 30 if critical and not blocked else 20, 0.25, critical)


## 1. 按文字实际宽度居中，给屏幕两侧留边。
## 2. 暴击数字从中心弹回原大，飘字淡出后移除。
func _spawn_float_text(pos: Vector2, text_value: String, color: Color, font_size: int,
		fade_delay := 0.25, critical := false) -> void:
	# 步骤1：应用字号后再量宽度，长奖励文字也能居中。
	var lbl := Label.new()
	lbl.text = text_value
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = VIGNETTE_Z + 1
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.09, 0.07))
	lbl.add_theme_constant_override("outline_size", 4)
	world_root.add_child(lbl)
	lbl.reset_size()
	var margin := SHAKE_MARGIN
	if critical:
		lbl.pivot_offset = lbl.size * 0.5
		lbl.scale = Vector2.ONE * 1.24
		margin += lbl.size.x * (lbl.scale.x - 1.0) * 0.5
	var left := clampf(pos.x - lbl.size.x * 0.5, margin, VIEW_SIZE.x - margin - lbl.size.x)
	lbl.position = Vector2(left, pos.y)

	# 步骤2：上飘和淡出同时安排，结束后回收。
	var tw := lbl.create_tween().set_parallel(true)
	if critical:
		tw.tween_property(lbl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", pos.y - 42.0, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(fade_delay)
	tw.chain().tween_callback(lbl.queue_free)


## 1. 受伤或恢复专注时保留亮屏时间。
## 2. 满足任一条件就亮起，否则淡出。
## 3. 让专注线平滑跟随当前专注值。
## 4. 低于 35% 血量时，让表上的爱心轻跳。
func _update_watch(delta: float) -> void:
	# 步骤1：专注回满后稍停，不缩短受伤亮屏。
	if not watch_unlocked:
		return
	watch_display_left = maxf(0.0, watch_display_left - delta)
	if skill_system.focus < SkillSystem.MAX_FOCUS:
		watch_display_left = maxf(watch_display_left, FOCUS_FULL_HOLD)
	var lit := watch_display_left > 0.0 or player_hp < int(stats.max_hp) or hud.is_over_player()
	# 步骤2：从当前亮度过渡，连续受伤不闪烁。
	hp_holder.modulate.a = move_toward(hp_holder.modulate.a, 1.0 if lit else 0.0, delta / (0.16 if lit else 0.4))
	hp_holder.visible = hp_holder.modulate.a > 0.0
	# 步骤3：从左端伸缩，隐藏时直接同步长度。
	var ratio := skill_system.focus / SkillSystem.MAX_FOCUS
	player_focus_bar.scale.x = lerpf(player_focus_bar.scale.x, ratio, 1.0 - exp(-14.0 * delta)) if hp_holder.visible else ratio
	# 步骤4：只缩放爱心，恢复到 35% 就停。
	if player_hp * 100 < int(stats.max_hp) * LOW_HP_PERCENT:
		heart_phase = fmod(heart_phase + TAU * delta / HEARTBEAT_SECONDS, TAU)
		var beat := (1.0 - cos(heart_phase)) * 0.5
		heart.scale = Vector2.ONE * lerpf(1.0, 1.18, beat)
	elif heart_phase != 0.0:
		heart_phase = 0.0
		heart.scale = Vector2.ONE


## 1. 根据剩余生命更新填充长度。
## 2. 扣血后延迟收回白条，复活时直接回满。
func _update_hp_bar() -> void:
	# 步骤1：血量没变时不重播受击效果。
	var width := HP_FILL_SIZE.x * player_hp / float(stats.max_hp)
	if is_equal_approx(player_hp_bar.size.x, width):
		return
	player_hp_bar.size.x = width

	# 步骤2：连续受击时从当前白条宽度接着收回。
	if hp_trail_tween and hp_trail_tween.is_valid():
		hp_trail_tween.kill()
	if width >= player_hp_trail.size.x:
		player_hp_trail.size.x = width
		return
	hp_trail_tween = player_hp_trail.create_tween()
	hp_trail_tween.tween_property(player_hp_trail, "size:x", width, 0.23).set_delay(0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## 1. 更新角色血量。
## 2. 同步物资、击杀和章节进度。
func _refresh_hud() -> void:
	# 步骤1：刷新战斗数据。
	_update_hp_bar()
	player_hp_label.text = "%d/%d" % [player_hp, stats.max_hp]
	# 步骤2：同步物资统计牌和地图。
	hud.update_stats(bandages, MAX_BANDAGES, parts, kills, chapter_idx, chapter_progress)


func _find_closest_zombie() -> Dictionary:
	var best := {}
	var best_dist := INF
	for z in _combat_targets():
		if z["dead"]:
			continue
		var d := absf((z["node"] as Node2D).position.x - player_node.position.x)
		if d < best_dist:
			best_dist = d
			best = z
	return best
