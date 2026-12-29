# 需求编号：V1.6【桌边末日】流动四季、动态天气与昼夜自动亮灯
# 功能：统一驱动全场景四季色调、7 种动态天气粒子（晴/雨/雷电/落叶/余烬/雪/冰雹）与昼夜循环。
# @author liusai
extends Node2D

enum Season { SPRING, SUMMER, AUTUMN, WINTER }
enum Weather { CLEAR, RAIN, STORM, LEAVES, EMBER, SNOW, HAIL }

const SEASON_NAMES := ["春", "夏", "秋", "冬"]
const WEATHER_NAMES := ["晴朗微风", "细雨", "暴雨雷电", "秋风落叶", "大火余烬", "冬日飘雪", "冰雹"]

const VIEW_SIZE := Vector2(1280.0, 720.0)
const DAY_HOURS_PER_SECOND := 24.0 / 720.0  # 挂机约 12 分钟走完一整天昼夜
const DAYS_PER_SEASON := 3

# 四季对天空与中景的轻量色彩倾向（叠加在昼夜色调上）
const SEASON_SKY_TINT := [
	Color(1.02, 0.99, 1.00),  # 春：微暖清透
	Color(0.95, 1.03, 1.08),  # 夏：青蓝略闷热
	Color(1.08, 0.96, 0.88),  # 秋：琥珀枫黄
	Color(0.86, 0.93, 1.08),  # 冬：冷冽蓝白
]
const SEASON_WALL_TINT := [
	Color(0.98, 0.96, 0.96),
	Color(0.92, 0.98, 1.02),
	Color(1.04, 0.93, 0.86),
	Color(0.84, 0.91, 1.04),
]

var season: int = Season.SPRING
var weather: int = Weather.CLEAR
var time_of_day: float = 18.6  # 默认停在最经典的黄昏暮色
var day_count: int = 1
var auto_cycle: bool = true

var _ground_y: float = 676.0
var _desktop_transparent: bool = false
var _particles: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _flash_alpha: float = 0.0
var _next_flash_in: float = 4.5
var _ember_glow_phase: float = 0.0
var _snow_alpha: float = 0.0
var _wet_alpha: float = 0.0
var _leaves_alpha: float = 0.0
var _ember_alpha: float = 0.0


## 1. 返回当前积雪/湿润/余烬表面覆盖度（0~1），供墙面着色器与路面共用。
func get_surface_state() -> Dictionary:
	return {
		"snow": _snow_alpha,
		"wet": _wet_alpha,
		"leaves": _leaves_alpha,
		"ember": _ember_alpha,
	}


## 1. 初始化随机种子与地面高度。
## 2. 按默认天气预热粒子池。
func setup(ground_y: float) -> void:
	# 步骤1：记录地面台沿基准线，让雨花和冰雹精准落点。
	_ground_y = ground_y
	_rng.seed = 20261229
	z_index = 42
	_rebuild_particles()


## 1. 切换桌面透明状态（透明模式跳过全屏闪电白幕和雪雾底，保留局部粒子）。
func set_desktop_transparent(enabled: bool) -> void:
	_desktop_transparent = enabled
	queue_redraw()


## 1. 切换当前天气并重建对应粒子。
func set_weather(next_weather: int) -> String:
	weather = posmod(next_weather, WEATHER_NAMES.size())
	_flash_alpha = 0.0
	_next_flash_in = _rng.randf_range(3.2, 7.5)
	_rebuild_particles()
	queue_redraw()
	return WEATHER_NAMES[weather]


## 1. 顺序切到下一种天气，返回中文名称。
func cycle_weather() -> String:
	return set_weather(weather + 1)


## 1. 切换当前季节，返回中文名称。
func set_season(next_season: int) -> String:
	season = posmod(next_season, SEASON_NAMES.size())
	queue_redraw()
	return SEASON_NAMES[season]


## 1. 顺序切到下一个季节。
func cycle_season() -> String:
	return set_season(season + 1)


## 1. 在清晨、午后、晚霞、深夜四个典型时段间切换，方便实机体验路灯开关。
func cycle_time_preset() -> String:
	# 步骤1：按当前小时跳到下一个时段并暂停瞬间漂移感。
	if time_of_day < 9.0:
		time_of_day = 12.5
		return "午后（路灯熄灭）"
	if time_of_day < 16.0:
		time_of_day = 18.6
		return "晚霞（路灯渐亮）"
	if time_of_day < 21.0:
		time_of_day = 23.0
		return "深夜（满灯星夜）"
	time_of_day = 6.8
	return "清晨（天色微亮）"


## 1. 根据当前昼夜返回路灯与招牌应有的亮度（0=白天熄灭，1=入夜全亮）。
func get_lamp_intensity() -> float:
	# 步骤1：早晨 7:30 后熄灯，傍晚 17:20 起渐亮，19:00 后全亮。
	if time_of_day >= 19.0 or time_of_day < 5.5:
		return 1.0
	if time_of_day >= 17.2:
		return clampf((time_of_day - 17.2) / 1.8, 0.0, 1.0)
	if time_of_day <= 7.5:
		return clampf((7.5 - time_of_day) / 2.0, 0.0, 1.0)
	return 0.0


## 1. 组合昼夜曲线与季节色温，输出天空层调制色。
func get_sky_modulate() -> Color:
	# 步骤1：先算昼夜基准色（清早微粉、白天通透、黄昏暖暮、深夜深蓝）。
	var base := _sample_day_color(
		Color(0.92, 0.86, 0.95),  # 06:00 清晨
		Color(1.16, 1.15, 1.18),  # 12:00 午后
		Color(0.95, 0.88, 0.92),  # 18:30 晚霞
		Color(0.46, 0.50, 0.72)   # 23:00 深夜
	)
	var tinted: Color = base * (SEASON_SKY_TINT[season] as Color)
	# 步骤2：暴雨和余烬天略压暗天空，闪电瞬间照亮剪影。
	if weather == Weather.STORM:
		tinted = tinted.lerp(Color(0.54, 0.60, 0.76), 0.35)
	elif weather == Weather.EMBER:
		tinted = tinted.lerp(Color(1.06, 0.72, 0.58), 0.25)
	if _flash_alpha > 0.01:
		tinted = tinted.lerp(Color(1.38, 1.44, 1.58), _flash_alpha * 0.72)
	return tinted


## 1. 组合昼夜与季节，输出中景断墙调制色。
func get_wall_modulate() -> Color:
	var base := _sample_day_color(
		Color(0.84, 0.80, 0.86),
		Color(0.98, 0.96, 0.95),
		Color(0.76, 0.70, 0.75),
		Color(0.54, 0.58, 0.72)
	)
	var tinted: Color = base * (SEASON_WALL_TINT[season] as Color)
	if _flash_alpha > 0.01:
		tinted = tinted.lerp(Color(1.18, 1.24, 1.36), _flash_alpha * 0.55)
	tinted.a = 0.98
	return tinted


## 1. 推进昼夜时钟、粒子运动、水花/冰雹弹跳与雷电闪烁。
func _process(delta: float) -> void:
	# 步骤1：推进游戏内昼夜，满天数后自动切换下一季。
	if auto_cycle:
		time_of_day += DAY_HOURS_PER_SECOND * delta
		if time_of_day >= 24.0:
			time_of_day -= 24.0
			day_count += 1
			if day_count % DAYS_PER_SEASON == 1:
				season = (season + 1) % SEASON_NAMES.size()

	# 步骤2：平滑过渡墙面与地面的积雪、雨湿、落叶与余烬覆层。
	var want_snow := 1.0 if (season == Season.WINTER or weather == Weather.SNOW or weather == Weather.HAIL) else 0.0
	var want_wet := 1.0 if (weather == Weather.RAIN or weather == Weather.STORM) else 0.0
	var want_leaves := 1.0 if (season == Season.AUTUMN or weather == Weather.LEAVES) else 0.0
	var want_ember := 1.0 if weather == Weather.EMBER else 0.0
	var blend := minf(1.0, delta * 3.0)
	_snow_alpha = lerpf(_snow_alpha, want_snow, blend)
	_wet_alpha = lerpf(_wet_alpha, want_wet, blend)
	_leaves_alpha = lerpf(_leaves_alpha, want_leaves, blend)
	_ember_alpha = lerpf(_ember_alpha, want_ember, blend)
	_ember_glow_phase += delta

	# 步骤3：暴雨雷电随机远景闪白（柔和衰减，绝不刺眼频闪）。
	if weather == Weather.STORM:
		_next_flash_in -= delta
		if _next_flash_in <= 0.0:
			_flash_alpha = 0.85
			_next_flash_in = _rng.randf_range(4.5, 9.5)
	_flash_alpha = maxf(0.0, _flash_alpha - delta * 4.2)

	# 步骤4：更新天气粒子与地面水花/弹跳。
	_step_particles(delta)
	_step_splashes(delta)
	queue_redraw()


## 1. 按当前天气生成克制数量的轻量粒子。
func _rebuild_particles() -> void:
	_particles.clear()
	_splashes.clear()
	var count := 0
	match weather:
		Weather.CLEAR:
			count = 14
		Weather.RAIN:
			count = 68
		Weather.STORM:
			count = 110
		Weather.LEAVES:
			count = 24
		Weather.EMBER:
			count = 36
		Weather.SNOW:
			count = 58
		Weather.HAIL:
			count = 46
	for _i in count:
		_particles.append(_spawn_particle(true))


## 1. 生成单颗天气粒子，支持初始满屏分布或边缘重生。
func _spawn_particle(initial: bool) -> Dictionary:
	var x := _rng.randf_range(-40.0, VIEW_SIZE.x + 120.0)
	var y := _rng.randf_range(0.0, _ground_y) if initial else -16.0
	match weather:
		Weather.CLEAR:
			return {
				"pos": Vector2(x, y),
				"vel": Vector2(_rng.randf_range(-18.0, -8.0), _rng.randf_range(-6.0, 6.0)),
				"size": _rng.randf_range(1.6, 3.0),
				"phase": _rng.randf_range(0.0, TAU),
				"alpha": _rng.randf_range(0.18, 0.42),
			}
		Weather.RAIN, Weather.STORM:
			var fast := 1.35 if weather == Weather.STORM else 1.0
			return {
				"pos": Vector2(x, y),
				"vel": Vector2(_rng.randf_range(-190.0, -135.0) * fast, _rng.randf_range(560.0, 740.0) * fast),
				"len": _rng.randf_range(14.0, 24.0) * fast,
				"alpha": _rng.randf_range(0.22, 0.48),
			}
		Weather.LEAVES:
			var colors := [Color("#e08a42"), Color("#c95b38"), Color("#e8b85a"), Color("#b86b3a")]
			return {
				"pos": Vector2(x, y),
				"vel": Vector2(_rng.randf_range(-95.0, -52.0), _rng.randf_range(28.0, 56.0)),
				"size": _rng.randf_range(4.0, 7.0),
				"phase": _rng.randf_range(0.0, TAU),
				"spin": _rng.randf_range(2.2, 4.5),
				"color": colors[_rng.randi() % colors.size()],
			}
		Weather.EMBER:
			var ey := _rng.randf_range(_ground_y - 320.0, _ground_y + 20.0) if initial else _ground_y + _rng.randf_range(0.0, 24.0)
			return {
				"pos": Vector2(x, ey),
				"vel": Vector2(_rng.randf_range(-34.0, 14.0), _rng.randf_range(-88.0, -38.0)),
				"size": _rng.randf_range(1.8, 3.8),
				"phase": _rng.randf_range(0.0, TAU),
				"alpha": _rng.randf_range(0.45, 0.90),
			}
		Weather.SNOW:
			return {
				"pos": Vector2(x, y),
				"vel": Vector2(_rng.randf_range(-32.0, -10.0), _rng.randf_range(38.0, 76.0)),
				"size": _rng.randf_range(2.0, 4.4),
				"phase": _rng.randf_range(0.0, TAU),
				"alpha": _rng.randf_range(0.45, 0.85),
			}
		Weather.HAIL:
			return {
				"pos": Vector2(x, y),
				"vel": Vector2(_rng.randf_range(-140.0, -90.0), _rng.randf_range(640.0, 820.0)),
				"size": _rng.randf_range(2.6, 4.2),
				"alpha": _rng.randf_range(0.65, 0.92),
			}
	return {"pos": Vector2(x, y), "vel": Vector2.ZERO, "size": 2.0, "alpha": 0.3}


## 1. 推动每颗粒子并处理越界重生与落地水花/弹跳。
func _step_particles(delta: float) -> void:
	for i in _particles.size():
		var pt: Dictionary = _particles[i]
		var pos: Vector2 = pt["pos"]
		var vel: Vector2 = pt["vel"]
		if weather in [Weather.SNOW, Weather.LEAVES, Weather.EMBER, Weather.CLEAR]:
			pt["phase"] = float(pt.get("phase", 0.0)) + delta * float(pt.get("spin", 2.0))
			pos.x += sin(float(pt["phase"])) * (22.0 if weather == Weather.LEAVES else 14.0) * delta
		pos += vel * delta

		# 步骤1：雨丝与冰雹落到纯2D台沿时触发微水花/弹跳并重生。
		if weather == Weather.EMBER:
			if pos.y < -20.0 or pos.x < -60.0:
				_particles[i] = _spawn_particle(false)
			else:
				pt["pos"] = pos
		elif pos.y >= _ground_y:
			if (weather == Weather.RAIN or weather == Weather.STORM) and _splashes.size() < 28 and _rng.randf() < 0.35:
				_splashes.append({"pos": Vector2(pos.x, _ground_y), "age": 0.0, "life": 0.22, "kind": "rain"})
			elif weather == Weather.HAIL and _splashes.size() < 24 and _rng.randf() < 0.55:
				_splashes.append({
					"pos": Vector2(pos.x, _ground_y - 1.0),
					"vel": Vector2(_rng.randf_range(-65.0, 45.0), _rng.randf_range(-155.0, -90.0)),
					"age": 0.0, "life": 0.34, "kind": "hail",
				})
			_particles[i] = _spawn_particle(false)
		elif pos.x < -80.0:
			pos.x = VIEW_SIZE.x + 60.0
			pt["pos"] = pos
		else:
			pt["pos"] = pos


## 1. 更新地面雨花涟漪与冰雹弹跳碎粒。
func _step_splashes(delta: float) -> void:
	for i in range(_splashes.size() - 1, -1, -1):
		var sp: Dictionary = _splashes[i]
		sp["age"] = float(sp["age"]) + delta
		if float(sp["age"]) >= float(sp["life"]):
			_splashes.remove_at(i)
			continue
		if sp["kind"] == "hail":
			var vel: Vector2 = sp["vel"]
			vel.y += 680.0 * delta
			sp["vel"] = vel
			sp["pos"] = Vector2(sp["pos"]) + vel * delta


## 1. 在纯 2D 街景与 HUD 之间绘制所有天气粒子、薄雪边、火光余晖与闪电。
func _draw() -> void:
	# 步骤1：按天气在 2D 地面台沿铺出厚实积雪堆、湿滑水洼与散落枯叶。
	if _snow_alpha > 0.02:
		draw_rect(Rect2(0.0, _ground_y - 5.0, VIEW_SIZE.x, 9.0), Color(0.90, 0.94, 1.0, 0.78 * _snow_alpha))
		for sx: float in [58.0, 174.0, 296.0, 424.0, 558.0, 692.0, 828.0, 964.0, 1098.0, 1216.0]:
			var mound := PackedVector2Array([
				Vector2(sx - 56.0, _ground_y + 4.0),
				Vector2(sx - 34.0, _ground_y - 7.5),
				Vector2(sx - 4.0, _ground_y - 10.5),
				Vector2(sx + 28.0, _ground_y - 8.0),
				Vector2(sx + 58.0, _ground_y + 4.0),
			])
			draw_colored_polygon(mound, Color(0.94, 0.97, 1.0, 0.88 * _snow_alpha))
		draw_rect(Rect2(0.0, _ground_y + 4.0, VIEW_SIZE.x, 9.0), Color(0.72, 0.82, 0.96, 0.32 * _snow_alpha))
	if _wet_alpha > 0.02:
		# 湿润压暗整个台沿并画 5 处带暖微光倒影的水洼
		draw_rect(Rect2(0.0, _ground_y - 1.0, VIEW_SIZE.x, 18.0), Color(0.08, 0.11, 0.18, 0.34 * _wet_alpha))
		for px: float in [136.0, 396.0, 650.0, 916.0, 1120.0]:
			draw_rect(Rect2(px - 44.0, _ground_y + 1.0, 88.0, 6.0), Color(0.24, 0.32, 0.46, 0.48 * _wet_alpha))
			draw_rect(Rect2(px - 30.0, _ground_y + 2.5, 60.0, 2.2), Color(0.95, 0.78, 0.54, 0.34 * _wet_alpha))
	if _leaves_alpha > 0.02:
		var rest_cols := [Color("#d67c38"), Color("#b84f30"), Color("#e0a94c")]
		for li in 14:
			var lx := 42.0 + float(li) * 90.0 + sin(float(li) * 2.7) * 18.0
			var lc: Color = rest_cols[li % rest_cols.size()]
			lc.a = 0.78 * _leaves_alpha
			draw_rect(Rect2(lx, _ground_y - 1.5, 7.0, 3.0), lc)

	# 步骤2：大火余烬天在底边叠一层微弱暖红摇曳微光（透明模式跳过全屏层）。
	if weather == Weather.EMBER and not _desktop_transparent:
		var pulse := 0.06 + 0.03 * sin(_ember_glow_phase * 2.6)
		draw_rect(Rect2(0.0, _ground_y - 160.0, VIEW_SIZE.x, 160.0), Color(1.0, 0.34, 0.12, pulse))

	# 步骤3：逐类绘制粒子。
	match weather:
		Weather.CLEAR:
			for pt in _particles:
				var a := float(pt["alpha"]) * (0.65 + 0.35 * sin(float(pt["phase"])))
				draw_circle(pt["pos"], float(pt["size"]), Color(1.0, 0.92, 0.74, a))
		Weather.RAIN, Weather.STORM:
			var col := Color(0.80, 0.88, 1.0, 0.38 if weather == Weather.RAIN else 0.48)
			for pt in _particles:
				var p: Vector2 = pt["pos"]
				var dir: Vector2 = Vector2(pt["vel"]).normalized() * float(pt["len"])
				draw_line(p, p - dir, Color(col.r, col.g, col.b, float(pt["alpha"])), 1.35, true)
		Weather.LEAVES:
			for pt in _particles:
				var p: Vector2 = pt["pos"]
				var s := float(pt["size"])
				var ang := sin(float(pt["phase"])) * 0.9
				draw_set_transform(p, ang)
				var leaf := PackedVector2Array([
					Vector2(-s, 0.0), Vector2(0.0, -s * 0.48), Vector2(s, 0.0), Vector2(0.0, s * 0.48)
				])
				draw_colored_polygon(leaf, pt["color"])
			draw_set_transform(Vector2.ZERO, 0.0)
		Weather.EMBER:
			for pt in _particles:
				var p: Vector2 = pt["pos"]
				var s := float(pt["size"])
				var a := float(pt["alpha"]) * (0.6 + 0.4 * sin(float(pt["phase"]) * 2.0))
				draw_circle(p, s * 1.7, Color(1.0, 0.35, 0.10, a * 0.28))
				draw_circle(p, s, Color(1.0, 0.78, 0.32, a))
		Weather.SNOW:
			for pt in _particles:
				var p: Vector2 = pt["pos"]
				draw_circle(p, float(pt["size"]), Color(0.95, 0.97, 1.0, float(pt["alpha"])))
		Weather.HAIL:
			for pt in _particles:
				var p: Vector2 = pt["pos"]
				var s := float(pt["size"])
				draw_circle(p, s, Color(0.86, 0.94, 1.0, float(pt["alpha"])))
				draw_circle(p + Vector2(-0.6, -0.6), s * 0.45, Color(1.0, 1.0, 1.0, 0.9))

	# 步骤4：绘制雨花涟漪与冰雹弹跳。
	for sp in _splashes:
		var t := float(sp["age"]) / float(sp["life"])
		var p: Vector2 = sp["pos"]
		if sp["kind"] == "rain":
			var r := lerpf(2.0, 7.5, t)
			draw_arc(p, r, PI, TAU, 8, Color(0.85, 0.92, 1.0, (1.0 - t) * 0.45), 1.2, true)
		else:
			draw_circle(p, 2.2 * (1.0 - t * 0.5), Color(0.92, 0.97, 1.0, (1.0 - t) * 0.85))

	# 步骤5：暴雨远景柔白闪光（透明模式不刷满屏白幕）。
	if _flash_alpha > 0.02 and not _desktop_transparent:
		draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color(0.90, 0.94, 1.0, _flash_alpha * 0.16))


## 1. 按 24 小时循环在四个时段色之间平滑插值。
func _sample_day_color(dawn: Color, noon: Color, dusk: Color, night: Color) -> Color:
	var h := fposmod(time_of_day, 24.0)
	if h < 6.0:
		return night.lerp(dawn, h / 6.0)
	if h < 12.0:
		return dawn.lerp(noon, (h - 6.0) / 6.0)
	if h < 18.5:
		return noon.lerp(dusk, (h - 12.0) / 6.5)
	if h < 22.0:
		return dusk.lerp(night, (h - 18.5) / 3.5)
	return night
