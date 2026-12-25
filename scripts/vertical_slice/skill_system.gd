# 需求编号：未提供【桌边末日】自动技能系统第一阶段
# 功能：按装备缩短冷却，判断自动释放时机并提供面板数据。
# @author liusai
extends RefCounted

const SKILLS := [
	{
		"id": "heavy_swing", "name": "回旋重挥", "base_cd": 6.0,
		"radius": 185, "power": 165,
		"desc": "半径 {radius} 像素内，造成 {power}% 攻击力伤害",
	},
	{
		"id": "bandage", "name": "救急包扎", "base_cd": 14.0,
		"threshold": 85, "heal": 22,
		"desc": "生命低于 {threshold}% 时，回复最大生命的 {heal}%",
	},
	{
		"id": "toss_pipe", "name": "铁管飞掷", "base_cd": 8.5,
		"power": 140,
		"desc": "投向最近丧尸，造成 {power}% 攻击力伤害",
	},
]

# 记录剩余比例，换装后保留冷却进度。
var _remaining_ratio := {}


## 1. 装备按百分数缩短冷却，最多缩短 60%。
static func effective_cd(base_cd: float, cdr: float) -> float:
	# 步骤1：把装备百分数换成实际秒数。
	return base_cd * (1.0 - clampf(cdr, 0.0, 60.0) / 100.0)


## 1. 按当前装备推进正在冷却的技能。
## 2. 面板显示的十分之一秒变化时通知刷新。
func advance(delta: float, cdr: float) -> bool:
	# 步骤1：已就绪的技能等待释放。
	var changed := false
	for skill: Dictionary in SKILLS:
		var ratio := float(_remaining_ratio.get(skill.id, 0.0))
		if ratio <= 0.0:
			continue
		var cd := effective_cd(float(skill.base_cd), cdr)
		var remain := maxf(ratio * cd - delta, 0.0)
		_remaining_ratio[skill.id] = remain / cd
		# 步骤2：向上取整，冷却结束前不显示零秒。
		if ceili(ratio * cd * 10.0) != ceili(remain * 10.0):
			changed = true
	return changed


## 1. 如果还在冷却，就等待。
## 2. 包扎只在生命严格低于指定比例时触发。
func can_trigger(skill: Dictionary, hp: int, max_hp: int) -> bool:
	# 步骤1：首次进入战斗时技能就绪。
	if float(_remaining_ratio.get(skill.id, 0.0)) > 0.0:
		return false
	# 步骤2：用整数比较，等于 85% 时不包扎。
	return skill.id != "bandage" or hp * 100 < max_hp * int(skill.threshold)


## 1. 实际出手后才开始冷却。
func start_cooldown(skill: Dictionary) -> void:
	# 步骤1：本次冷却还剩完整一轮。
	_remaining_ratio[skill.id] = 1.0


## 1. 计算各技能的有效冷却和剩余秒数。
## 2. 只发给面板独立的只读数据。
func get_view(cdr: float) -> Array:
	# 步骤1：active 表示冷却已结束。
	var items := []
	for skill: Dictionary in SKILLS:
		var cd := effective_cd(float(skill.base_cd), cdr)
		var remain := float(_remaining_ratio.get(skill.id, 0.0)) * cd
		var item := {
			"name": skill.name, "desc": String(skill.desc).format(skill),
			"cd": cd, "remain": remain, "active": remain <= 0.0,
		}
		# 步骤2：单条内容和列表都禁止改写。
		item.make_read_only()
		items.append(item)
	items.make_read_only()
	return items
