# 需求：桌边末日第一版垂直切片
# 功能：在桌面晚霞公路舞台上跑通主角自动巡逻、打丧尸、掉金币+12、章节进度推进及置顶/无边框窗口控制。
# @author liusai
extends Node2D

const DeskHud := preload("res://scripts/vertical_slice/desk_hud.gd")
const EquipSystem := preload("res://scripts/vertical_slice/equip_system.gd")
const SkillSystem := preload("res://scripts/vertical_slice/skill_system.gd")
const BossSystem := preload("res://scripts/vertical_slice/boss_system.gd")
const ArchiveSystem := preload("res://scripts/vertical_slice/archive_system.gd")
const SoundBank := preload("res://scripts/vertical_slice/sound_bank.gd")
const TALENTS := EquipSystem.TALENTS
const PIPE_FLIGHT_TIME := 0.78

const VIEW_SIZE := Vector2(1280.0, 720.0)
# 公路可见范围约为 y=499～720。
const GROUND_Y := 610.0
const SUNSET_DIR := "res://UI/Assets/Environment/Stages/SunsetLayers/"
const WALL_SPEED := 14.0
const ROAD_SPEED := 26.0
const PROP_SPEED := 44.0
# 原图墙顶和网绳的落脚点，立柱两侧留出起跳距离。
const CAT_PATH: Array[Vector2] = [
	Vector2(0, 387), Vector2(80, 387), Vector2(118, 382), Vector2(160, 379),
	Vector2(195, 378), Vector2(216, 378), Vector2(230, 375), Vector2(262, 323),
	Vector2(282, 323), Vector2(310, 354), Vector2(390, 364), Vector2(455, 364),
	Vector2(566, 353), Vector2(594, 322), Vector2(620, 322), Vector2(664, 395),
	Vector2(740, 402), Vector2(772, 376), Vector2(793, 376), Vector2(826, 419),
	Vector2(846, 434), Vector2(876, 409), Vector2(896, 406), Vector2(945, 406),
	Vector2(964, 415), Vector2(1040, 415), Vector2(1060, 406), Vector2(1135, 406),
	Vector2(1162, 430), Vector2(1190, 411), Vector2(1225, 372), Vector2(1248, 372),
	Vector2(1278, 401), Vector2(1320, 401), Vector2(1370, 395), Vector2(1406, 386),
	Vector2(1430, 353), Vector2(1452, 353), Vector2(1482, 402), Vector2(1550, 398),
	Vector2(1630, 386), Vector2(1680, 382), Vector2(1708, 382), Vector2(1728, 384),
	Vector2(1742, 384), Vector2(1762, 385), Vector2(1784, 386), Vector2(1810, 387),
	Vector2(1914, 387),
]
const PROP_MARGIN := 120.0
const PROP_PATHS := [
	"res://UI/Assets/Environment/Props/Wasteland/concrete_rebar.png",
	"res://UI/Assets/Environment/Props/Wasteland/traffic_cone.png",
	"res://UI/Assets/Environment/Props/Wasteland/dry_grass.png",
	"res://UI/Assets/Environment/Props/Wasteland/fence_post.png",
	"res://UI/Assets/Environment/Props/Wasteland/tire_can.png",
]
const PROP_BASE_SCALE := [0.36, 0.36, 0.35, 0.38, 0.36]
const PROP_SPEED_FAR := 40.0
const PROP_SPEED_NEAR := 66.0
const PROP_TINT_FAR := Color(0.28, 0.19, 0.18, 0.88)
const PROP_TINT_NEAR := Color(0.12, 0.08, 0.09, 0.96)
const ROADSIDE_DIR := "res://UI/Assets/Environment/Props/Roadside/"
const ROADSIDE_TINT := Color(0.72, 0.58, 0.54, 0.92)
const ROADSIDE_MARGIN := 220.0
const FIRST_CAT_TIME := 1.5
const CAT_SCALE := 0.30
const CAT_MARGIN := 52.0
enum CatState { PROWL, TROT, DASH, PAUSE }
const SHAKE_MARGIN := 12.0
const CHAPTER_TITLES := [
	"没关灯的街角", "停在半路的早高峰", "风干的晒衣场", "打烊后的小诊所",
	"起雾的儿童乐园", "长锈的汽修铺", "拉上帘的旧实验楼", "零号温室",
]
const PLAYER_PATROL_LEFT := 780.0
const PLAYER_PATROL_RIGHT := 950.0
const PLAYER_SPEED := 72.0
const PLAYER_ATTACK_RANGE := 142.0
const PLAYER_ATTACK_COOLDOWN := 0.25

const ZOMBIE_FRAMES := [
	preload("res://UI/Assets/Enemies/GPT_Zombies/zombie_helmet_frames.tres"),
	preload("res://UI/Assets/Enemies/GPT_Zombies/zombie_rag_frames.tres"),
	preload("res://UI/Assets/Enemies/GPT_Zombies/zombie_box_frames.tres"),
]
const ZOMBIE_SCALE := Vector2.ONE * 0.39
const PLAYER_FRAMES_PATH := "res://UI/Assets/Characters/Player/Config/player_gpt_frames.tres"
const PLAYER_SB_FRAMES_PATH := "res://UI/Assets/Characters/Player/Config/player_shield_breaker_frames.tres"
const PLAYER_AXE_FRAMES_PATH := "res://UI/Assets/Characters/Player/Config/player_fire_axe_frames.tres"
const HIT_TEX := preload("res://UI/Assets/Effects/melee_hit_01.png")
const CAT_GREY_FRAMES_PATH := "res://UI/Assets/Companions/Cat_Grey/cat_grey_frames.tres"
const CRATE_TEX := preload("res://UI/Assets/Environment/Props/Roadside/scavenge_crate.png")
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
const HP_BAR_SIZE := Vector2(78.0, 8.0)
const HP_FILL_SIZE := HP_BAR_SIZE - Vector2(2.0, 2.0)

const MAX_ZOMBIES := 3
const ZOMBIE_SPAWN_INTERVAL := 2.2
const ZOMBIE_SPEED := 68.0
const ZOMBIE_MAX_HP := 100
const ZOMBIE_ATTACK_RANGE := 125.0
const ZOMBIE_DAMAGE := 8
const ZOMBIE_ATTACK_INTERVAL := 1.45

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
var beacon: Sprite2D
var next_alarm := 1.5
var alarm_start := 0.0
var alarm_count := 0

var player_frames: SpriteFrames
var player_sb_frames: SpriteFrames
var player_axe_frames: SpriteFrames
var next_zombie_index := 0

var world_root: Node2D
var wall: Sprite2D
var road: Sprite2D
var wall_sample_x: float
var road_sample_x: float
var props: Array[Dictionary] = []
var prop_textures: Array[Texture2D] = []
var roadside_props: Array[Sprite2D] = []
var prop_rng := RandomNumberGenerator.new()
var mist: Sprite2D
var flock: Node2D
var flock_time := -1.2
var sky_time := 0.0
var sky_rng := RandomNumberGenerator.new()
var player_node: Node2D
var player_sprite: AnimatedSprite2D
var hp_holder := Node2D.new()
var player_hp_bar: Panel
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
var player_dir := -1.0
var player_attacking := false
var player_skill_anim := false
var player_hit_done := false
var pending_skill: Dictionary = {}
var pending_skill_fired := false
var player_cd := 0.0
var wall_cat := AnimatedSprite2D.new()
var next_cat := FIRST_CAT_TIME
var cat_state := CatState.TROT
var cat_state_left := 0.0
var cat_speed := 150.0
var cat_peek_left := 0.0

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
var kills_since_crate := 0
var crates_opened := 0
var active_crate: Node2D = null
var kills := 0
var collected_archives: Array[String] = []
var fresh_run := "--desk-fresh" in OS.get_cmdline_user_args()
var watch_unlocked := false
var map_unlocked := false
var damage_display_left := 0.0
var chapter_idx := 0
var chapter_progress := 0

var hud := DeskHud.new()
var sound_bank := SoundBank.new()
var is_pinned := false
var is_borderless := false
var dragging_window := false
var drag_start_mouse := Vector2i.ZERO
var drag_start_win := Vector2i.ZERO

var shake_timer := 0.0
var shake_power := 0.0
var hitstop_timer := 0.0


## 1. 加载资源，搭好场景并恢复道具。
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
	# 步骤1.2：调试只跳过这一次出场等待。
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	if "--desk-pipe" in args and not EquipSystem.has_anti_shield(equipped):
		if "ch1_shield_breaker" not in unlocked_blueprints:
			unlocked_blueprints.append("ch1_shield_breaker")
		parts += 12
		_craft_blueprint("ch1_shield_breaker")
		player_hp = stats.max_hp
	if "--desk-axe" in args:
		var axe_item := {"id": 999, "slot": "weapon", "quality": 1, "name": "消防斧", "base": {"atk": 8}, "affixes": {"crit": 3}}
		bag.append(equipped.weapon)
		equipped.weapon = axe_item
		_apply_build_changes()
		player_hp = stats.max_hp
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


## 1. 让静止的天空居中，上下各多铺一段。
## 2. 把路沿盖在墙底，留足震屏空间。
## 3. 在画面下沿摆放五件前景物件。
func _build_background() -> void:
	# 步骤1：天空不跟随场景震动。
	var skyline := Sprite2D.new()
	skyline.texture = _stage_texture(SUNSET_DIR + "layer1_sky.jpg")
	skyline.centered = false
	skyline.scale = Vector2.ONE * ((VIEW_SIZE.y + 2.0 * SHAKE_MARGIN) / skyline.texture.get_height())
	skyline.position = (VIEW_SIZE - skyline.texture.get_size() * skyline.scale) * 0.5
	skyline.z_index = -101
	add_child(skyline)
	_build_sky(skyline)

	# 步骤2：原墙底 y=565，路沿 y=564；压低围墙比例，完整露出摩天轮与晚霞。
	wall = _make_band("layer2_wall.png", Vector2(0.82, 0.82), 42.0, -100)
	wall.modulate = Color(0.90, 0.80, 0.76, 0.96)
	wall_sample_x = wall.region_rect.position.x
	road = _make_band("layer3_road.png", Vector2(1.04, 1.04), -88.0, -98)
	road.modulate = Color(1.0, 0.91, 0.83)
	road_sample_x = road.region_rect.position.x

	# 步骤2.5：在路沿上摆电线杆、垃圾桶和倒地的单车/电驴。
	_build_roadside_props()
	# 步骤3：贴近镜头压暗，分前后两层交错滚动。
	_build_foreground_shadow()
	_build_foreground_props()


## 1. 优先读取已导入的纹理。
## 2. 首次导入前直接读取原图。
func _stage_texture(path: String) -> Texture2D:
	# 步骤1：编辑器导入后复用缓存。
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	# 步骤2：支持直接启动新场景。
	return ImageTexture.create_from_image(Image.load_from_file(path))


## 1. 使用完整透明图，左右镜像循环。
## 2. 向屏幕两侧多铺一段，避免震屏露底。
func _make_band(file: String, ratio: Vector2, top: float, depth: int) -> Sprite2D:
	# 步骤1：单个精灵跨过接缝，避免分块取整。
	var band := Sprite2D.new()
	band.texture = _stage_texture(SUNSET_DIR + file)
	band.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	band.centered = false
	band.scale = ratio
	band.z_index = depth
	band.region_enabled = true
	# 步骤2：宽度包含左右震屏余量。
	band.position = Vector2(-SHAKE_MARGIN, top)
	var width := (VIEW_SIZE.x + 2.0 * SHAKE_MARGIN) / ratio.x
	band.region_rect = Rect2((band.texture.get_width() - width) * 0.5, 0, width, band.texture.get_height())
	world_root.add_child(band)
	return band


## 1. 在墙脚与路沿之间稀疏摆放城市废土道具，不挡摩天轮和角色。
func _build_roadside_props() -> void:
	# 步骤1：电线杆靠左立高，垃圾桶和倒地车辆贴近路面边沿。
	var layout := [
		{"file": "utility_pole.png", "x": 145.0, "bottom": 520.0, "scale": 0.60, "flip": false, "sw": 86.0, "sh": 14.0},
		{"file": "trash_bin.png", "x": 370.0, "bottom": 520.0, "scale": 0.34, "flip": false, "sw": 118.0, "sh": 16.0},
	]
	for item in layout:
		var sprite := Sprite2D.new()
		var tex := _stage_texture(ROADSIDE_DIR + String(item["file"]))
		sprite.texture = tex
		sprite.flip_h = bool(item["flip"])
		sprite.modulate = ROADSIDE_TINT
		sprite.offset.y = -tex.get_height() * 0.5
		sprite.scale = Vector2.ONE * float(item["scale"])
		sprite.position = Vector2(float(item["x"]), float(item["bottom"]))
		sprite.z_index = -97
		# 补一块接地阴影，把道具按进路面里不发飘。
		var shadow := _make_shadow(float(item["sw"]) / float(item["scale"]), float(item["sh"]) / float(item["scale"]))
		shadow.position = Vector2(0.0, -4.0 / float(item["scale"]))
		shadow.color = Color(0.09, 0.05, 0.05, 0.44)
		sprite.add_child(shadow)
		world_root.add_child(sprite)
		roadside_props.append(sprite)


## 1. 在画面最底部铺一层淡阴影，托住前景暗影。
func _build_foreground_shadow() -> void:
	# 步骤1：从透明柔和过渡到暖黑色暗角。
	var grad := GradientTexture2D.new()
	grad.width = 4
	grad.height = 128
	grad.fill = GradientTexture2D.FILL_LINEAR
	grad.fill_from = Vector2(0.5, 0.0)
	grad.fill_to = Vector2(0.5, 1.0)
	grad.gradient = Gradient.new()
	grad.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.gradient.colors = PackedColorArray([
		Color(0.06, 0.03, 0.04, 0.0),
		Color(0.06, 0.03, 0.04, 0.18),
		Color(0.05, 0.02, 0.03, 0.52),
	])
	var shade := Sprite2D.new()
	shade.texture = grad
	shade.centered = false
	shade.position = Vector2(-SHAKE_MARGIN, VIEW_SIZE.y - 118.0)
	shade.scale = Vector2((VIEW_SIZE.x + 2.0 * SHAKE_MARGIN) / 4.0, 1.0)
	shade.z_index = 58
	world_root.add_child(shade)


## 1. 预加载五件前景贴图，固定随机种子保证画面稳重。
## 2. 按远近两层交错摆放暗影道具，留出疏密空隙。
func _build_foreground_props() -> void:
	# 步骤1：把五件贴图一次性读进内存，轮换时不卡顿。
	prop_rng.seed = 20261224
	for path in PROP_PATHS:
		prop_textures.append(_stage_texture(path))
	# 步骤2：远层略小略浅慢滚，近层更大更暗快滚。
	var far_layout := [
		{"idx": 1, "x": 140.0, "scale_mul": 0.92, "bottom": 736.0, "flip": false},
		{"idx": 4, "x": 495.0, "scale_mul": 0.95, "bottom": 734.0, "flip": true},
		{"idx": 2, "x": 790.0, "scale_mul": 0.88, "bottom": 734.0, "flip": false},
		{"idx": 3, "x": 1090.0, "scale_mul": 0.96, "bottom": 740.0, "flip": false},
	]
	var near_layout := [
		{"idx": 0, "x": 38.0, "scale_mul": 1.32, "bottom": 756.0, "flip": false},
		{"idx": 3, "x": 345.0, "scale_mul": 1.24, "bottom": 768.0, "flip": true},
		{"idx": 4, "x": 655.0, "scale_mul": 1.28, "bottom": 752.0, "flip": false},
		{"idx": 1, "x": 965.0, "scale_mul": 1.34, "bottom": 774.0, "flip": true},
	]
	for item in far_layout:
		_add_prop_entry(item["idx"], item["x"], item["bottom"], item["scale_mul"], item["flip"], false)
	for item in near_layout:
		_add_prop_entry(item["idx"], item["x"], item["bottom"], item["scale_mul"], item["flip"], true)


## 1. 按所在层压暗贴图，并把底座对齐画面下沿。
## 2. 记下速度和层级，方便出屏后轮换替换。
func _add_prop_entry(idx: int, x: float, bottom: float, scale_mul: float, flip: bool, is_near: bool) -> void:
	# 步骤1：贴图底部中心为锚点，让物体稳稳探出画面下沿。
	var prop := Sprite2D.new()
	var tex := prop_textures[idx]
	prop.texture = tex
	prop.flip_h = flip
	prop.modulate = PROP_TINT_NEAR if is_near else PROP_TINT_FAR
	prop.offset.y = -tex.get_height() * 0.5
	prop.scale = Vector2.ONE * (PROP_BASE_SCALE[idx] * scale_mul)
	prop.position = Vector2(x, bottom)
	prop.z_index = 62 if is_near else 55
	world_root.add_child(prop)
	# 步骤2：存入池里，右侧出屏后从左侧换新重入。
	props.append({
		"node": prop,
		"idx": idx,
		"is_near": is_near,
		"speed": PROP_SPEED_NEAR if is_near else PROP_SPEED_FAR,
	})


## 1. 在固定的太阳周围铺暖光。
## 2. 在远处楼群前铺薄雾，准备鸟群。
## 3. 添加微尘、警报灯和落叶。
func _build_sky(skyline: Sprite2D) -> void:
	# 步骤1：把暖光固定在远景太阳上。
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
	var light := Sprite2D.new()
	light.texture = radial
	light.position = Vector2(1134, 283)
	light.scale = Vector2(1.15, 0.92)
	light.modulate = Color(1.0, 0.56, 0.22, 0.10)
	light.material = additive
	skyline.add_child(light)
	# 步骤2：压扁渐变光斑，淡化远方楼群。
	mist = Sprite2D.new()
	mist.texture = radial
	mist.scale = Vector2(3.6, 0.31)
	mist.position = Vector2(640, 280)
	mist.modulate = Color(1.0, 0.69, 0.58, 0.14)
	mist.z_index = -98
	world_root.add_child(mist)
	flock = Node2D.new()
	flock.z_index = -97
	flock.position = Vector2(916, 230)
	flock.draw.connect(_draw_flock)
	flock.hide()
	world_root.add_child(flock)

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
	world_root.add_child(dust)
	_build_alarm(radial, additive)
	# 等真小猫 GIF 素材接入。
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
	add_child(alarm)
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
		alarm.position = ROOFS[event_rng.randi_range(0, ROOFS.size() - 1)]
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
		world_root.add_child(leaf)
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
	for leaf in leaves:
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


## 1. 更新警报、落叶、薄雾和鸟群。
## 2. 让四只鸟掠过晚霞，逐渐飞远。
func _update_sky(delta: float) -> void:
	# 步骤1：飞行六秒后，再等两到六秒。
	sky_time += delta
	_update_alarm()
	_update_leaves(delta)
	mist.position.x = 640.0 + sin(sky_time * 0.12) * 220.0
	flock_time += delta
	if flock_time >= 6.0:
		flock.hide()
		flock_time = -sky_rng.randf_range(2.0, 6.0)
		flock.position = Vector2(sky_rng.randf_range(800, 1190), sky_rng.randf_range(135, 222))
	if flock_time < 0.0:
		return

	# 步骤2：起飞和飞远时淡入淡出。
	flock.show()
	flock.position += Vector2(-84, -9) * delta
	flock.modulate.a = smoothstep(0.0, 0.8, flock_time) * (1.0 - smoothstep(4.6, 6.0, flock_time))
	flock.queue_redraw()


func _draw_flock() -> void:
	var offsets := [Vector2.ZERO, Vector2(31, -14), Vector2(48, 14), Vector2(82, 3)]
	for i in offsets.size():
		var phase := flock_time * 8.0 + i * 2.2
		var wing := -3.0 - 4.0 * sin(phase)
		flock.draw_set_transform(offsets[i] + Vector2(0, sin(phase * 0.5) * 2), 0, Vector2.ONE * (1.0 - i * 0.09))
		flock.draw_colored_polygon(PackedVector2Array([
			Vector2(-11, wing), Vector2(-5, wing * 0.5 - 1.5), Vector2(0, 0),
			Vector2(5, wing * 0.5 - 1.5), Vector2(11, wing), Vector2(5, wing * 0.5 + 1),
			Vector2(0, 3), Vector2(-5, wing * 0.5 + 1)
		]), Color("#533540dc"))

## 1. 用原图脚底位置对齐奔跑动画。
## 2. 将野猫放在围墙前、公路后。
func _build_wall_cat() -> void:
	# 步骤1：原图中心为 256，脚底为 464。
	wall_cat.sprite_frames = load(CAT_GREY_FRAMES_PATH)
	wall_cat.offset = Vector2(0, -208)
	wall_cat.scale = Vector2.ONE * CAT_SCALE
	# 步骤2：等首次出场再播放。
	wall_cat.z_index = -99
	wall_cat.hide()
	world_root.add_child(wall_cat)


## 1. 到点从屏幕外出现，随机选好起步节奏。
## 2. 按停顿、慢步、小跑、冲刺四种状态自然切换，偶尔回头张望或折返。
## 3. 按镜像墙顶找落脚点，越过凸起的立柱。
func _update_wall_cat(delta: float) -> void:
	# 步骤1：首次向右出现，之后随机从左侧或右侧进场。
	if not wall_cat.visible and sky_time >= next_cat:
		wall_cat.flip_h = next_cat > FIRST_CAT_TIME and event_rng.randf() < 0.5
		wall_cat.position.x = VIEW_SIZE.x + CAT_MARGIN if wall_cat.flip_h else -CAT_MARGIN
		wall_cat.show()
		_pick_cat_state(true)
		next_cat = sky_time + event_rng.randf_range(12.0, 18.0)
	# 步骤2：到点切换动作节奏；停顿的时候会偶尔扭头看看。
	if not wall_cat.visible:
		return
	cat_state_left -= delta
	if cat_state == CatState.PAUSE:
		cat_peek_left -= delta
		if cat_peek_left <= 0.0:
			wall_cat.flip_h = not wall_cat.flip_h
			cat_peek_left = event_rng.randf_range(0.6, 1.2)
	if cat_state_left <= 0.0:
		_pick_cat_state(false)
	wall_cat.position.x += (-cat_speed if wall_cat.flip_h else cat_speed) * delta
	if wall_cat.position.x < -CAT_MARGIN or wall_cat.position.x > VIEW_SIZE.x + CAT_MARGIN:
		wall_cat.stop()
		wall_cat.hide()
		return
	# 步骤3：按墙的镜像方向换算原图坐标。
	var uv_x := wall.region_rect.position.x + (wall_cat.position.x - wall.position.x) / wall.scale.x
	var source_x := pingpong(uv_x, wall.texture.get_width())
	for i in range(1, CAT_PATH.size()):
		var end := CAT_PATH[i]
		if source_x <= end.x:
			var start := CAT_PATH[i - 1]
			var height := lerpf(start.y, end.y, smoothstep(start.x, end.x, source_x))
			wall_cat.position.y = wall.position.y + height * wall.scale.y + 2.0
			break


## 1. 在画面中间才允许停下张望，避免停在屏幕外面。
## 2. 按权重随机选慢步、小跑、冲刺或停顿，并同步调整播帧速度。
func _pick_cat_state(just_spawned: bool) -> void:
	# 步骤1：刚进场时直接小跑进画面，不立刻发呆。
	var inside := wall_cat.position.x > 80.0 and wall_cat.position.x < VIEW_SIZE.x - 80.0
	var roll := event_rng.randf()
	if just_spawned:
		cat_state = CatState.TROT
	elif inside and cat_state != CatState.PAUSE and roll < 0.28:
		cat_state = CatState.PAUSE
	elif roll < 0.56:
		cat_state = CatState.PROWL
	elif roll < 0.84:
		cat_state = CatState.TROT
	else:
		cat_state = CatState.DASH
	# 步骤2：不同状态配不同速度和播帧快慢，停下后偶尔直接掉头走。
	match cat_state:
		CatState.PAUSE:
			cat_speed = 0.0
			cat_state_left = event_rng.randf_range(0.9, 2.1)
			cat_peek_left = event_rng.randf_range(0.5, 1.0)
			wall_cat.pause()
			wall_cat.frame = 0
			if event_rng.randf() < 0.35:
				sound_bank.play("cat_meow", -6.0, 0.05)
		CatState.PROWL:
			cat_speed = event_rng.randf_range(65.0, 95.0)
			cat_state_left = event_rng.randf_range(1.1, 2.2)
			wall_cat.speed_scale = 0.55
			wall_cat.play(&"run")
		CatState.TROT:
			cat_speed = event_rng.randf_range(145.0, 185.0)
			cat_state_left = event_rng.randf_range(1.2, 2.5)
			wall_cat.speed_scale = 0.95
			wall_cat.play(&"run")
		CatState.DASH:
			cat_speed = event_rng.randf_range(260.0, 315.0)
			cat_state_left = event_rng.randf_range(0.6, 1.2)
			wall_cat.speed_scale = 1.45
			wall_cat.play(&"run")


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


func _build_player() -> void:
	player_node = Node2D.new()
	player_node.position = Vector2(880.0, GROUND_Y)
	player_node.z_index = 10
	world_root.add_child(player_node)

	player_node.add_child(_make_shadow(116.0, 20.0))

	player_sprite = AnimatedSprite2D.new()
	player_sprite.sprite_frames = _frames_for_weapon()
	# 原图 680x512、脚底 y=464，中心 y=256，向上偏移 208 让鞋底精确落地面。
	player_sprite.offset = Vector2(0.0, -208.0)
	player_sprite.scale = Vector2.ONE * 0.39
	player_sprite.flip_h = false
	player_node.add_child(player_sprite)
	player_sprite.animation_finished.connect(_on_player_anim_finished)
	player_sprite.play(&"walk")
	_build_hp_bar()


## 1. 画胶囊底、受击残影和当前血量。
## 2. 在血条左端画爱心，上方标出生命值。
func _build_hp_bar() -> void:
	# 步骤1：双倍绘制后缩小，墨线宽 2.5 像素。
	hp_holder.position = Vector2(7, -174)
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

	# 步骤2：爱心压住左端，数字不遮挡填色。
	var heart := Node2D.new()
	heart.position = Vector2(-56, 0)
	heart.rotation = -0.10
	heart.draw.connect(func():
		var shape := PackedVector2Array([
			Vector2(0, -6), Vector2(3, -9), Vector2(6, -10), Vector2(9, -9),
			Vector2(11, -7), Vector2(12, -4), Vector2(11, 0), Vector2(8, 4),
			Vector2(0, 11), Vector2(-7, 5), Vector2(-11, 0), Vector2(-12, -4),
			Vector2(-11, -7), Vector2(-9, -9), Vector2(-6, -10), Vector2(-3, -9)
		])
		heart.draw_colored_polygon(shape, Color("#ef5140"))
		shape.append(shape[0])
		heart.draw_polyline(shape, DeskHud.INK, 3.0, true)
		heart.draw_arc(Vector2(-6, -4), 2.5, PI, PI * 1.55, 8, Color("#ffd6b5"), 2.0, true)
	)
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
func _build_hud() -> void:
	# 步骤1：首次打开档案时就能看到存档内容。
	add_child(hud)
	hud.setup(CHAPTER_TITLES, CHAPTER_NEEDS, BANDAGE_ICON_TEX, _toggle_pin, _toggle_borderless)
	hud.set_audio_callbacks(sound_bank.play.bind("ui_click", -8.0, 0.04), _toggle_mute)
	hud.set_player_screen_pos(player_node.get_global_transform_with_canvas().origin)
	_sync_build_hud()
	hud.set_archive_state(ArchiveSystem.get_view(collected_archives))


## 1. 更新血条、装备、天赋和技能有效冷却。
func _sync_build_hud() -> void:
	# 步骤1：使用同一份战斗属性刷新各张卡片。
	_refresh_hud()
	hud.set_equipment_state(equipped, bag, stats, _equip_item)
	hud.set_progression_state(player_level, player_exp, EquipSystem.exp_for_level(player_level),
		unlocked_blueprints, _salvage_item, _craft_blueprint)
	hud.set_talent_state(talent_id, TALENTS, _select_talent)
	hud.set_skills_state(skill_system.get_view(float(stats.cdr)))


func _toggle_pin() -> void:
	sound_bank.play("ui_click", -4.0, 0.02)
	is_pinned = not is_pinned
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, is_pinned)
	hud.set_window_state(is_pinned, is_borderless)


func _toggle_borderless() -> void:
	sound_bank.play("ui_click", -4.0, 0.02)
	is_borderless = not is_borderless
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, is_borderless)
	hud.set_window_state(is_pinned, is_borderless)


func _toggle_mute() -> bool:
	return sound_bank.toggle_mute()


func _unhandled_input(event: InputEvent) -> void:
	if not is_borderless:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if hud.is_pointer_over_ui():
				return
			dragging_window = true
			drag_start_mouse = DisplayServer.mouse_get_position()
			drag_start_win = DisplayServer.window_get_position()
		else:
			dragging_window = false
	elif event is InputEventMouseMotion and dragging_window:
		var delta := DisplayServer.mouse_get_position() - drag_start_mouse
		DisplayServer.window_set_position(drag_start_win + delta)


## 1. 更新天空、震屏和主角悬停位置。
## 2. 更新刷怪、主角自动战斗和全部丧尸。
## 2.1 如果普攻未触发顿帧，就推进自动技能。
## 3. 只在行走时滚动三层街景，再定位野猫。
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

	if hitstop_timer > 0.0:
		hitstop_timer = maxf(hitstop_timer - delta, 0.0)
		_update_wall_cat(delta)
		return

	# 步骤2：按间隔补怪并驱动主角与丧尸状态机。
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
	if boss != null:
		var previous_hint := boss.skill_hint
		boss.advance(delta, player_node.position)
		if previous_hint != boss.skill_hint:
			_refresh_boss_bar()
	# 步骤2.1：普攻刚命中时也暂停技能。
	bandage_cd = maxf(0.0, bandage_cd - delta)
	shield_hint_cd = maxf(0.0, shield_hint_cd - delta)
	if hitstop_timer <= 0.0:
		_update_skills(delta)

	# 步骤3：挥棒或停步时三层一起暂停。
	if player_sprite.animation == &"walk" and hitstop_timer <= 0.0:
		_scroll_street(delta)
		_update_scavenge_crate(delta)
	_update_wall_cat(delta)


## 1. 围墙与公路各按自己的速度移动取样区域。
## 2. 前景按远近两层各自滑行，出屏后随机换件错位重入。
func _scroll_street(delta: float) -> void:
	# 步骤1：单独累加，避免纹理坐标逐帧舍入。
	wall_sample_x = fposmod(wall_sample_x - WALL_SPEED * delta / wall.scale.x, 2.0 * wall.texture.get_width())
	road_sample_x = fposmod(road_sample_x - ROAD_SPEED * delta / road.scale.x, 2.0 * road.texture.get_width())
	wall.region_rect.position.x = wall_sample_x
	road.region_rect.position.x = road_sample_x
	# 步骤1.5：路沿道具跟着路面同速移动，出屏后拉宽间隔绕回左侧。
	for item in roadside_props:
		item.position.x += ROAD_SPEED * delta
		if item.position.x > VIEW_SIZE.x + ROADSIDE_MARGIN:
			var leftmost := -ROADSIDE_MARGIN
			for other in roadside_props:
				if other != item and other.position.x < leftmost:
					leftmost = other.position.x
			item.position.x = minf(-ROADSIDE_MARGIN, leftmost - prop_rng.randf_range(310.0, 480.0))
	# 步骤2：远层慢、近层快；滑出右侧就换成别的道具并拉开随机间距。
	for entry in props:
		var node := entry["node"] as Sprite2D
		node.position.x += float(entry["speed"]) * delta
		if node.position.x > VIEW_SIZE.x + PROP_MARGIN:
			_recycle_prop(entry)


## 1. 避开上一件和同层最左边的道具，随机挑新图案。
## 2. 放到左侧屏幕外，并微调大小、镜像和露出高度。
func _recycle_prop(entry: Dictionary) -> void:
	var is_near := bool(entry["is_near"])
	var leftmost := -PROP_MARGIN
	var avoid_idx := int(entry["idx"])
	# 步骤1：找同层当前最靠左的位置，防止新道具叠在旧道具上。
	for other in props:
		if other == entry or bool(other["is_near"]) != is_near:
			continue
		var ox := (other["node"] as Sprite2D).position.x
		if ox < leftmost:
			leftmost = ox
			avoid_idx = int(other["idx"])
	var next_idx := prop_rng.randi_range(0, prop_textures.size() - 1)
	if next_idx == avoid_idx or next_idx == int(entry["idx"]):
		next_idx = (next_idx + 1) % prop_textures.size()
	# 步骤2：随机留白、缩放和探出深度，形成自然高低错落。
	var node := entry["node"] as Sprite2D
	var tex := prop_textures[next_idx]
	var scale_mul := prop_rng.randf_range(1.16, 1.44) if is_near else prop_rng.randf_range(0.84, 1.04)
	var bottom := prop_rng.randf_range(748.0, 778.0) if is_near else prop_rng.randf_range(730.0, 744.0)
	var gap := prop_rng.randf_range(240.0, 420.0) if is_near else prop_rng.randf_range(220.0, 390.0)
	node.texture = tex
	node.offset.y = -tex.get_height() * 0.5
	node.flip_h = prop_rng.randf() < 0.5
	node.scale = Vector2.ONE * (PROP_BASE_SCALE[next_idx] * scale_mul)
	node.position = Vector2(minf(-PROP_MARGIN, leftmost - gap), bottom)
	entry["idx"] = next_idx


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
		var reach := PLAYER_ATTACK_RANGE + (61.0 if _is_shield_target(target) else pipe_trim)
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
		player_sprite.play(&"walk")


## 1. 挥棒结束后恢复原速，开始计算冷却。
func _on_player_anim_finished() -> void:
	# 步骤1：待机和走路不受攻速影响。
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
## 2. 按实际扣血总量吸血，播放命中效果。
func _resolve_player_attack() -> void:
	# 步骤1：穿透按固定伤害加在暴击之后。
	var hit_any := false
	var dealt := 0
	for z in _combat_targets():
		if z["dead"]:
			continue
		var znode: Node2D = z["node"]
		var dist := absf(znode.position.x - player_node.position.x)
		var hit_reach := PLAYER_ATTACK_RANGE + (85.0 if _is_shield_target(z) else 8.0)
		if dist <= hit_reach:
			hit_any = true
			var critical := combat_rng.randi_range(1, 100) <= int(stats.crit)
			var damage := int(stats.atk)
			if critical:
				damage = roundi(damage * float(stats.crit_dmg) / 100.0)
			damage += int(stats.pen)
			dealt += mini(damage, int(z.hp))
			_damage_zombie(z, damage, critical)
	# 步骤2：超出丧尸剩余血量的伤害不吸血。
	if hit_any:
		var recovered := roundi(dealt * float(stats.lifesteal) / 100.0)
		if recovered > 0 and player_hp < stats.max_hp:
			player_hp = mini(player_hp + recovered, stats.max_hp)
			_refresh_hud()
		hitstop_timer = 0.035
		_shake_on_hit(4.5)


## 1. 推进飞行中的铁管和技能冷却。
## 2. 按顺序释放技能，找到目标才消耗冷却。
## 3. 释放或倒计时变化时更新面板数据。
func _update_skills(delta: float) -> void:
	# 步骤1：铁管先结算，后续攻击跳过死者。
	_update_pipe(delta)
	var cdr := float(stats.cdr)
	var changed := skill_system.advance(delta, cdr)
	# 步骤1.5：绷带改为消耗品，血量低于阈值且有存货时自动包扎。
	if not player_skill_anim and bandages > 0 and bandage_cd <= 0.0 and player_hp * 100 < int(stats.max_hp) * BANDAGE_THRESHOLD:
		_use_bandage()
		_play_skill_anim(&"bandage")
	# 步骤2：重挥后重新为铁管选择存活目标。
	for skill: Dictionary in SkillSystem.SKILLS:
		if not skill_system.can_trigger(skill, player_hp, int(stats.max_hp)):
			continue
		if player_skill_anim:
			break
		match skill.id:
			"heavy_swing":
				if not _has_zombie_in_radius(float(skill.radius)):
					continue
				_play_skill_anim(&"heavy_swing", skill)
			"toss_pipe":
				if _find_visible_closest_zombie().is_empty():
					continue
				_play_skill_anim(&"toss_pipe", skill)
		skill_system.start_cooldown(skill)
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


func _has_zombie_in_radius(radius: float) -> bool:
	for z in _combat_targets():
		if z.dead:
			continue
		var target: Node2D = z.node
		var dx := player_node.position.x - target.position.x
		if dx >= -20.0 and dx <= radius:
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
## 2. 只有真的打中丧尸才亮出暖金冲击环和震屏。
func _fire_heavy_swing(skill: Dictionary) -> void:
	# 步骤1：与普攻共用扣血、击退和击杀奖励。
	var radius := float(skill.radius)
	var damage := roundi(int(stats.atk) * int(skill.power) / 100.0)
	var hit := false
	for z in _combat_targets():
		if z.dead:
			continue
		var target: Node2D = z.node
		var dx := player_node.position.x - target.position.x
		if dx >= -20.0 and dx <= radius:
			_damage_zombie(z, damage, false, "重挥 ")
			hit = true
	if not hit:
		return

	# 步骤2：只保留纯粹的打击火花、顿帧和轻微震屏。
	sound_bank.play("heavy_swing", -2.0, 0.03)
	sound_bank.play("player_voice", -3.0, 0.04)
	hitstop_timer = 0.04
	_shake_on_hit(4.2)


## 1. 震地还在强震时，不用挥棒的小震动盖住它。
func _shake_on_hit(power: float) -> void:
	# 步骤1：按当前剩余振幅比较。
	if shake_power * shake_timer / 0.14 <= power:
		shake_timer = 0.14
		shake_power = power


## 1. 消耗 1 卷绷带按最大生命比例回血。
## 2. 更新血条和物资数，头顶显示回复量。
func _use_bandage() -> void:
	# 步骤1：扣除 1 卷绷带并进入短冷却。
	bandages = maxi(bandages - 1, 0)
	bandage_cd = BANDAGE_COOLDOWN
	var max_hp := int(stats.max_hp)
	var recovered := mini(max_hp - player_hp, roundi(max_hp * BANDAGE_HEAL_PCT / 100.0))
	player_hp += recovered
	# 步骤2：浅绿数字从血条上方飘起并存档。
	sound_bank.play("bandage", -5.0, 0.03)
	_refresh_hud()
	_spawn_float_text(player_node.position + Vector2(0, -210), "绷带 +%d" % recovered, Color("#baf3bc"), 18)
	_save_progress()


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


## 1. 如果目标已死或移除，就收回铁管。
## 2. 旋转飞向目标当前位置，抵达时只扣一次血。
func _update_pipe(delta: float) -> void:
	# 步骤1：先检查目标，再读取节点位置。
	if pipe_flight.is_empty():
		return
	var pipe: Node2D = pipe_flight.node
	var target: Dictionary = pipe_flight.target
	if target.dead or not is_instance_valid(target.node):
		pipe.queue_free()
		pipe_flight.clear()
		return

	# 步骤2：沿小弧线飞向丧尸胸前。
	pipe_flight.elapsed += delta
	var progress := minf(float(pipe_flight.elapsed) / PIPE_FLIGHT_TIME, 1.0)
	var start: Vector2 = pipe_flight.start
	var node: Node2D = target.node
	pipe.position = start.lerp(node.position + Vector2(0, -68), progress)
	pipe.position.y -= sin(PI * progress) * 76.0
	pipe.rotation = -TAU * 3.5 * progress
	if progress >= 1.0:
		sound_bank.play("pipe_toss", -4.0, 0.06)
		_damage_zombie(target, int(pipe_flight.damage), false, "", false)
		pipe.queue_free()
		pipe_flight.clear()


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


## 1. 满进度先出盾卫，末章通关后不重复出。
## 2. 进度未满时按普通击杀数出店员。
func _spawn_due_boss() -> void:
	# 步骤1：两种出场条件同时满足时优先打盾卫。
	var need: int = CHAPTER_NEEDS[chapter_idx]
	if BossSystem.should_spawn_final_boss(chapter_idx, chapter_progress, need, boss != null):
		if not last_chapter_cleared and not shield_retreated:
			_spawn_boss(BossSystem.CH1)
			return
	# 步骤2：旧档超过门槛时，从本次出场再数二十五杀。
	if BossSystem.should_spawn_mini_boss(kills - mini_boss_kill_offset, boss != null, mini_boss_defeated_count):
		mini_boss_kill_offset = kills - BossSystem.mini_boss_kill_goal(mini_boss_defeated_count)
		_spawn_boss(BossSystem.CH1_MINI)


## 1. 按配置设置 Boss 的外观、阴影和攻击。
## 2. 接收落地通知，亮出顶部血条。
func _spawn_boss(config: Dictionary) -> void:
	# 步骤1：不占用普通丧尸的三个位置。
	boss = BossSystem.new()
	boss.name = "StreetBarricadeBoss" if config.is_final else "NightClerkBoss"
	boss.position = Vector2(-140.0, GROUND_Y)
	boss.z_index = 9
	world_root.add_child(boss)
	var shadow: Vector2 = config.shadow
	boss.add_child(_make_shadow(shadow.x, shadow.y))
	boss.setup(config, ZOMBIE_FRAMES[0])
	# 步骤2：只有前摇结束时才会收到通知。
	boss.impact.connect(_on_boss_impact)
	sound_bank.play("boss_spawn", -4.0, 0.02)
	hud.show_boss_bar(String(config.name), int(boss.target.hp), int(config.max_hp))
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


## 1. 显示命中火花和伤害，更新血条。
## 2. 倒下时移出选敌列表，按本章发奖励。
## 3. 店员累计击倒次数，盾卫推进章节。
## 4. 收下对应档案，和击倒进度一起保存。
func _damage_boss(amount: int, critical: bool, prefix: String) -> void:
	# 步骤1：若盾卫开启铁链大盾且主角未装破盾武器，伤害被大幅弹开并提示。
	var pos := boss.position
	var blocked := bool(boss.definition.get("requires_anti_shield", false)) and not EquipSystem.has_anti_shield(equipped)
	var final_dmg := maxi(1, roundi(amount * 0.15)) if blocked else amount
	boss.take_damage(final_dmg)
	_spawn_hit_spark(pos + boss.hit_offset())
	var color := Color("#cfd6de") if blocked else (Color("#ffad38") if critical else Color(1.0, 0.94, 0.72))
	var label_prefix := "铁盾弹开 " if blocked else prefix
	var height := -224.0 if label_prefix.is_empty() else -254.0
	_spawn_float_text(pos + Vector2(0, height), label_prefix + "-%d" % final_dmg, color, 20 if blocked else (30 if critical else 20))
	if blocked and shield_hint_cd <= 0.0:
		shield_hint_cd = 4.5
		hud.show_banner("铁链大盾太硬！需要装备《破盾重管棒》")
	if not boss.target.dead:
		_refresh_boss_bar()
		return
	# 步骤2：发放零件、绷带、经验与对应补给箱装备。
	var config: Dictionary = boss.definition
	boss = null
	hud.hide_boss_bar()
	var gain_parts := int(config.get("parts_reward", 6))
	var gain_bandages := int(config.get("bandage_reward", 1))
	parts += gain_parts
	bandages = mini(MAX_BANDAGES, bandages + gain_bandages)
	_gain_exp(int(config.get("exp_reward", 45)))
	_spawn_float_text(pos + Vector2(0, -145), "零件+%d  绷带+%d" % [gain_parts, gain_bandages], DeskHud.GOLD, 18, 1.4)
	_drop_boss_equipment(pos, int(config.min_quality))
	# 步骤2.5：若 Boss 绑定剧情图纸，立即解锁并提示制作。
	var bp_id := String(config.get("story_blueprint", ""))
	if not bp_id.is_empty() and bp_id not in unlocked_blueprints:
		unlocked_blueprints.append(bp_id)
		sound_bank.play("loot", -3.0, 0.02)
		hud.show_banner("剧情发现 · 《破盾重管棒草图》！攒够12零件在背包制作")
	else:
		hud.show_banner("击倒 · %s！" % config.name)
	print("第%d章击倒：%s，获得零件+%d 绷带+%d" % [chapter_idx + 1, config.name, gain_parts, gain_bandages])
	# 步骤3：只有击倒盾卫才能换章。
	if config.is_final:
		boss_defeated_count += 1
		shield_retreated = false
		if chapter_idx < CHAPTER_NEEDS.size() - 1:
			var need: int = CHAPTER_NEEDS[chapter_idx]
			chapter_progress = maxi(0, chapter_progress - need)
			chapter_idx += 1
		else:
			last_chapter_cleared = true
	else:
		mini_boss_defeated_count += 1
	# 步骤4：发放档案、同步背包图纸并存档。
	_collect_archive(ArchiveSystem.next_drop_for_boss(config.is_final, collected_archives))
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
## 2. 对齐脚底，开始走路并记录状态。
func _spawn_zombie(start_x: float) -> void:
	# 步骤1：按要求跳过仍在场的款式。
	var active_frames: Array[SpriteFrames] = []
	for z in zombies:
		active_frames.append((z["sprite"] as AnimatedSprite2D).sprite_frames)
	while ZOMBIE_FRAMES[next_zombie_index] in active_frames:
		next_zombie_index = (next_zombie_index + 1) % ZOMBIE_FRAMES.size()

	# 步骤2：脚底在原图中心下方 208 像素。
	var node := Node2D.new()
	node.position = Vector2(start_x, GROUND_Y)
	node.z_index = 8
	world_root.add_child(node)

	node.add_child(_make_shadow(90.0, 16.0))

	var sp := AnimatedSprite2D.new()
	sp.sprite_frames = ZOMBIE_FRAMES[next_zombie_index]
	next_zombie_index = (next_zombie_index + 1) % ZOMBIE_FRAMES.size()
	sp.offset = Vector2(0.0, -208.0)
	sp.scale = ZOMBIE_SCALE
	sp.flip_h = player_node.position.x < start_x
	node.add_child(sp)
	sp.play(&"walk")

	zombies.append({
		"node": node,
		"sprite": sp,
		"hp": ZOMBIE_MAX_HP,
		"dead": false,
		"cd": 0.4,
		"hit_timer": 0.0,
		"atk_timer": 0.0,
	})


## 1. 跳过死亡或正在做动作的丧尸。
## 2. 近身停步，冷却结束后前扑回弹。
## 3. 远处继续朝主角走。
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

		# 步骤2：原图朝右，向左时翻转。
		var dx := player_node.position.x - node.position.x
		sp.flip_h = dx < 0.0
		if absf(dx) <= ZOMBIE_ATTACK_RANGE:
			sp.pause()
			if float(z["cd"]) <= 0.0:
				z["atk_timer"] = 0.5
				z["cd"] = ZOMBIE_ATTACK_INTERVAL
				var lunge := sp.create_tween().set_trans(Tween.TRANS_QUAD)
				z["motion"] = lunge
				lunge.tween_property(sp, "rotation_degrees", signf(dx) * 14.0, 0.12)
				lunge.parallel().tween_property(sp, "position:x", signf(dx) * 15.0, 0.12)
				lunge.tween_property(sp, "rotation_degrees", 0.0, 0.32).set_trans(Tween.TRANS_BACK)
				lunge.parallel().tween_property(sp, "position:x", 0.0, 0.32).set_trans(Tween.TRANS_BACK)
				_damage_player(ZOMBIE_DAMAGE)
		else:
			# 步骤3：从暂停的帧继续走。
			node.position.x += signf(dx) * ZOMBIE_SPEED * delta
			if not sp.is_playing():
				sp.play(&"walk")


## 1. 扣血并显示伤害。
## 1.1. Boss 受伤不后退，倒下时单独发奖励。
## 2. 打断前扑，闪白并后退。
## 3. 死亡时发奖励并翻倒淡出，否则压缩回弹。
func _damage_zombie(z: Dictionary, amount: int, critical := false, prefix := "", play_hit := true) -> void:
	# 步骤1：扣血并显示伤害。
	if play_hit and prefix.is_empty():
		sound_bank.play("hit", -4.0 if not critical else -1.5, 0.04)
	var node: Node2D = z["node"]
	# 步骤1.1：普攻、重挥和飞来的铁管共用此处。
	if node is BossSystem:
		_damage_boss(amount, critical, prefix)
		return
	var sp: AnimatedSprite2D = z["sprite"]
	z["hp"] = maxi(int(z["hp"]) - amount, 0)
	var side := -1.0 if sp.flip_h else 1.0
	_spawn_hit_spark(node.position + sp.position + Vector2(side * 27.0, -62.0))
	var color := Color("#ffad38") if critical else Color(1.0, 0.94, 0.72)
	var text_pos := node.position + Vector2(0.0, -135.0 if prefix.is_empty() else -165.0)
	_spawn_float_text(text_pos, prefix + "-%d" % amount, color, 30 if critical else 20)

	# 步骤2：取消前扑，从当前姿势后退。
	var motion: Tween = z.get("motion")
	if motion and motion.is_valid():
		motion.kill()
	sp.pause()
	var back := 1.0 if sp.flip_h else -1.0
	sp.modulate = Color(1.8, 1.8, 1.8)
	var tw := sp.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	z["motion"] = tw
	tw.tween_property(sp, "modulate", Color.WHITE, 0.12)
	node.position.x += back * 18.0
	sp.position.x -= back * 18.0
	tw.tween_property(sp, "position:x", 0.0, 0.12)

	# 步骤3：死亡时立即结算，倒地后淡出。
	if int(z["hp"]) <= 0:
		z["dead"] = true
		_on_zombie_killed(node.position)
		tw.tween_property(sp, "rotation_degrees", back * 78.0, 0.32).set_ease(Tween.EASE_IN)
		tw.tween_property(sp, "scale", ZOMBIE_SCALE * Vector2(0.55, 0.88), 0.16).set_delay(0.16)
		tw.tween_property(node, "modulate:a", 0.0, 0.3).set_delay(0.28)
		tw.chain().tween_callback(func():
			zombies.erase(z)
			node.queue_free()
		)
	else:
		# 步骤3.1：受击后仰，横向压缩再回弹。
		z["hit_timer"] = 0.24
		tw.tween_property(sp, "rotation_degrees", back * 9.0, 0.08)
		tw.tween_property(sp, "scale", ZOMBIE_SCALE * Vector2(0.88, 1.04), 0.08)
		tw.chain().tween_property(sp, "rotation_degrees", 0.0, 0.12).set_trans(Tween.TRANS_BACK)
		tw.tween_property(sp, "scale", ZOMBIE_SCALE, 0.12).set_trans(Tween.TRANS_BACK)


## 1. 扣血，重新计算手表显示时间。
## 2. 生命归零时满血复活。
func _damage_player(amount: int) -> void:
	# 步骤1：连续受伤从最后一次计时。
	if watch_unlocked:
		damage_display_left = DAMAGE_DISPLAY_SECONDS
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
	_refresh_hud()


## 1. 累计击杀和进度，满进度等待盾卫。
## 2. 结算金币，第 3 和第 6 杀掉落道具。
## 3. 尝试掉落装备并保存本次击杀。
## 3.1. 保存前收下本次掉落的小票。
func _on_zombie_killed(pos: Vector2) -> void:
	# 步骤1：满进度只触发盾卫，不在这里换章。
	kills += 1
	chapter_progress += 1
	# 步骤2：普通丧尸给经验与少量随身小物（不爆大件装备、不掉金币）。
	_gain_exp(EXP_PER_ZOMBIE)
	if bandages < MAX_BANDAGES and combat_rng.randf() < 0.20:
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
	_collect_archive(ArchiveSystem.next_drop_for_kill(kills, collected_archives))
	_save_progress()


## 1. 如果本次有新档案，就记下编号。
## 2. 提示玩家并刷新档案收集槽。
func _collect_archive(item: Dictionary) -> void:
	# 步骤1：没有新掉落就保留原来的提示。
	if item.is_empty():
		return
	collected_archives.append(item.id)
	sound_bank.play("loot", -3.0, 0.02)
	# 步骤2：弹窗已经打开时也立即显示。
	hud.show_banner("发现档案 · " + item.title)
	hud.set_archive_state(ArchiveSystem.get_view(collected_archives))


## 1. 在屏幕左侧路沿生成可翻开的废墟补给纸箱。
func _spawn_scavenge_crate() -> void:
	# 步骤1：纸箱带接地阴影，放在路面稍靠后位置。
	var crate := Node2D.new()
	crate.position = Vector2(-90.0, GROUND_Y - 2.0)
	crate.z_index = 7
	crate.add_child(_make_shadow(96.0, 16.0))
	var sp := Sprite2D.new()
	sp.texture = CRATE_TEX
	sp.scale = Vector2.ONE * 0.42
	sp.offset = Vector2(0.0, -124.0)
	crate.add_child(sp)
	world_root.add_child(crate)
	active_crate = crate


## 1. 主角向前行走时，路边纸箱随路面一起滑近。
## 2. 走到纸箱旁自动翻开搜刮。
func _update_scavenge_crate(delta: float) -> void:
	# 步骤1：没有纸箱时直接返回。
	if active_crate == null or not is_instance_valid(active_crate):
		active_crate = null
		return
	active_crate.position.x += ROAD_SPEED * 2.2 * delta
	# 步骤2：靠近主角脚前约 120 像素时翻开纸箱。
	if absf(player_node.position.x - active_crate.position.x) <= 122.0:
		_open_scavenge_crate()


## 1. 翻开路边纸箱，产出零件、经验、绷带和日常装备。
## 2. 播轻跳淡出动画并存档。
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
	if bandages < MAX_BANDAGES and combat_rng.randf() < 0.55:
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
	# 步骤3：纸箱轻跳淡出消失。
	var tw := crate.create_tween().set_parallel()
	tw.tween_property(crate, "position:y", pos.y - 26.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(crate, "modulate:a", 0.0, 0.26)
	tw.chain().tween_callback(crate.queue_free)


## 1. 累加经验，满额时连续升级并按新上限回满对应增量。
func _gain_exp(amount: int) -> void:
	# 步骤1：每升一级都重算基础属性并在头顶给轻量提示。
	player_exp += amount
	var leveled := false
	while player_exp >= EquipSystem.exp_for_level(player_level):
		player_exp -= EquipSystem.exp_for_level(player_level)
		player_level += 1
		leveled = true
	if leveled:
		stats = EquipSystem.calc_stats_with_talent(equipped, talent_id, player_level)
		player_hp = mini(player_hp + EquipSystem.LEVEL_HP_STEP, int(stats.max_hp))
		sound_bank.play("loot", -3.5, 0.02)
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


## 1. 消耗废料零件按剧情图纸亲手打造破关武器。
## 2. 打造后直接装到手里并解除盾卫撤退暂停。
func _craft_blueprint(bp_id: String) -> void:
	# 步骤1：校验图纸、持有状态和零件数量。
	if not EquipSystem.BLUEPRINTS.has(bp_id) or EquipSystem.owns_blueprint_item(bp_id, equipped, bag):
		return
	var bp: Dictionary = EquipSystem.BLUEPRINTS[bp_id]
	var cost := int(bp.cost_parts)
	if parts < cost:
		hud.show_banner("废料零件不足（需要 %d）" % cost)
		return
	var crafted := equip_system.craft_blueprint(bp_id)
	if crafted.is_empty():
		return
	parts -= cost
	# 步骤2：优先直接装上，原武器放回背包。
	var prev: Dictionary = equipped[crafted.slot]
	equipped[crafted.slot] = crafted
	if not prev.is_empty() and bag.size() < EquipSystem.BAG_LIMIT:
		bag.append(prev)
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


## 1. 重算装备和天赋，限制血量并同步攻速。
## 2. 刷新各张卡片并保存进度。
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


func _apply_build_changes(play_swap := false) -> void:
	# 步骤1：提高生命上限时不额外回血。
	stats = EquipSystem.calc_stats_with_talent(equipped, talent_id, player_level)
	player_hp = mini(player_hp, stats.max_hp)
	if player_sprite != null:
		var want_frames := _frames_for_weapon()
		var swapped_frames := player_sprite.sprite_frames != want_frames
		if swapped_frames:
			player_sprite.sprite_frames = want_frames
		if play_swap and want_frames.has_animation(&"equip_swap"):
			_play_skill_anim(&"equip_swap")
			_spawn_hit_spark(player_node.position + Vector2(0.0, -72.0))
		elif swapped_frames:
			var cur_anim := player_sprite.animation
			player_sprite.play(cur_anim if want_frames.has_animation(cur_anim) else &"walk")
	if player_attacking:
		player_sprite.speed_scale = stats.atk_speed
	# 步骤2：卡片打开时也立即更新。
	_sync_build_hud()
	_save_progress()


## 1. 正常开局才读进度，读失败时保护原文件。
## 2. 检查章节和装备，完整后一起恢复。
## 2.1. 旧档缺少的 Boss 计数补零。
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
	if not data is Dictionary or not data.get("has_dropped_equip") is bool:
		push_error("进度存档格式有误：%s" % SAVE_PATH)
		return
	# 步骤2.1：兼容旧档，缺少的新物资/等级字段自动补默认值。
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
	last_chapter_cleared = data.get("last_chapter_cleared", false)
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


## 1. 合并战斗进度和装备，计入飞行中的金币。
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
		"last_chapter_cleared": last_chapter_cleared,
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
	# 步骤1：受伤、非满血或悬停时亮屏。
	watch_unlocked = true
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


func _spawn_float_text(pos: Vector2, text_value: String, color: Color, font_size: int, fade_delay := 0.25) -> void:
	var lbl := Label.new()
	lbl.text = text_value
	lbl.position = pos - Vector2(40.0, 0.0)
	lbl.size = Vector2(80.0, 28.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.z_index = 50
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.09, 0.07))
	lbl.add_theme_constant_override("outline_size", 4)
	world_root.add_child(lbl)

	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - 42.0, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(fade_delay)
	tw.chain().tween_callback(lbl.queue_free)


## 1. 拿到手表后检查受伤、非满血和悬停。
## 2. 满足任一条件就亮起，否则淡出。
func _update_watch(delta: float) -> void:
	# 步骤1：非满血常亮，受伤后至少保留三秒。
	if not watch_unlocked:
		return
	damage_display_left = maxf(0.0, damage_display_left - delta)
	var lit: bool = damage_display_left > 0.0 or player_hp < int(stats.max_hp) or hud.is_over_player()
	# 步骤2：从当前亮度过渡，连续受伤不闪烁。
	hp_holder.modulate.a = move_toward(hp_holder.modulate.a, 1.0 if lit else 0.0, delta / (0.16 if lit else 0.4))
	hp_holder.visible = hp_holder.modulate.a > 0.0


## 1. 根据剩余生命更新填充长度。
## 2. 扣血后延迟收回白条，复活时直接回满。
func _update_hp_bar() -> void:
	# 步骤1：金币到账时不重播受击效果。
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
## 2. 同步金币、击杀和章节进度。
func _refresh_hud() -> void:
	# 步骤1：刷新战斗数据。
	_update_hp_bar()
	player_hp_label.text = "%d/%d" % [player_hp, stats.max_hp]
	# 步骤2：同步轮盘签条和地图。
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
