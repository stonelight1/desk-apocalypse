# 需求编号：未提供【桌边末日】自动技能系统 v1.2
# 功能：管理战斗专注值、主动技能冷却与触发时机。
# @author liusai
extends RefCounted

const MAX_FOCUS := 100.0
const FOCUS_PER_SECOND := 6.0
const FOCUS_ON_HIT := 12.0
const FOCUS_ON_CRIT := 16.0
const SKILLS := [
	{
		"id": "heavy_swing", "name": "回旋重挥", "base_cd": 6.0,
		"radius": 185, "power": 165, "focus_cost": 35,
		"desc": "半径 {radius} 像素内，造成 {power}% 攻击力伤害",
	},
	{
		"id": "toss_pipe", "name": "铁管飞掷", "base_cd": 8.5,
		"power": 140, "focus_cost": 30,
		"desc": "投向最近丧尸，造成 {power}% 攻击力伤害",
	},
]

# 专注只在本局使用，开局自动回满。
var focus := MAX_FOCUS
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


## 1. 恢复专注，最多回到满值。
## 2. 如果刚够释放技能，就通知手册刷新。
func recover_focus(amount: float) -> bool:
	# 步骤1：记住恢复前的专注值。
	var previous := focus
	focus = minf(MAX_FOCUS, focus + amount)
	# 步骤2：蓄力结束时才需要更新提示。
	for skill: Dictionary in SKILLS:
		if previous < float(skill.focus_cost) and can_trigger(skill):
			return true
	return false


## 1. 冷却结束且专注足够时才能自动释放。
func can_trigger(skill: Dictionary) -> bool:
	# 步骤1：按策划案 22.4 检查技能所需专注。
	return float(_remaining_ratio.get(skill.id, 0.0)) <= 0.0 and focus >= float(skill.focus_cost)


## 1. 技能出手时扣除专注并开始冷却。
func spend_focus_and_start_cooldown(skill: Dictionary) -> void:
	# 步骤1：每次出手只扣一次专注。
	focus -= float(skill.focus_cost)
	_remaining_ratio[skill.id] = 1.0


## 1. 同步技能消耗、冷却时间和就绪状态。
## 2. 只发给面板独立的只读数据。
func get_view(cdr: float) -> Array:
	# 步骤1：手册和自动释放共用就绪条件。
	var items := []
	for skill: Dictionary in SKILLS:
		var cd := effective_cd(float(skill.base_cd), cdr)
		var remain := float(_remaining_ratio.get(skill.id, 0.0)) * cd
		var item := {
			"name": skill.name, "desc": String(skill.desc).format(skill),
			"focus_cost": skill.focus_cost, "cd": cd, "remain": remain, "active": can_trigger(skill),
		}
		# 步骤2：单条内容和列表都禁止改写。
		item.make_read_only()
		items.append(item)
	items.make_read_only()
	return items
