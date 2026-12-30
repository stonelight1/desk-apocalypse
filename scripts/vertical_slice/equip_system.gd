# 需求编号：未提供【桌边末日】装备、升级与图纸制作系统 v1.2
# 功能：生成日常搜刮装备、拆解零件、按剧情图纸制作破盾武器、计算等级与装备属性并读写存档。
# @author liusai
extends RefCounted

const BAG_LIMIT := 8
const SLOTS := {"weapon": "武器", "armor": "防具", "accessory": "饰品"}
const NAMES := {
	"weapon": ["锈铁管", "消防斧", "拆箱撬棍"],
	"armor": ["军绿外套", "帆布背心", "破旧风衣", "补丁夹克"],
	"accessory": ["裂屏指南针", "铜口哨", "旧徽章", "褪色腕带"],
}
const QUALITIES := ["普通", "精良", "稀有", "史诗", "传奇"]
const COLORS := [
	Color("#dcd2be"), Color("#79c388"), Color("#6aa9e8"), Color("#b78be8"), Color("#f0b454"),
]
const SALVAGE_PARTS := [2, 3, 5, 8, 12]
const AFFIX_COUNTS := [0, 1, 1, 2, 3]
const AFFIX_NAMES := {
	"crit": "暴击", "atk_speed": "攻速", "crit_dmg": "暴伤",
	"cdr": "冷却", "lifesteal": "吸血", "pen": "穿透",
}
const AFFIX_VALUES := {"crit": 3, "atk_speed": 5, "crit_dmg": 10, "cdr": 3, "lifesteal": 2, "pen": 2}
const BASE_NAMES := {"atk": "攻击", "hp": "生命", "def": "防御"}
const BASE_HP := 120
const BASE_ATK := 12
const LEVEL_ATK_STEP := 2
const LEVEL_CRIT_DMG_STEP := 2
const LEVEL_SPEED_STEP := 0.015
const DEF_CONSTANT := 50.0
const MELEE_UNSKILLED_GLANCE_PCT := 15
const MELEE_GLANCE_MULT := 0.75
const RANGED_CLASSES := ["throw", "bow", "pistol", "smg", "shotgun", "tech"]
const WEAPON_ACCURACY := {
	"throw": [65, 80, 92, 100, 100],
	"smg": [65, 80, 92, 100, 100],
	"bow": [75, 86, 94, 100, 100],
	"pistol": [75, 86, 94, 100, 100],
	"shotgun": [85, 94, 100, 100, 100],
	"tech": [100, 100, 100, 100, 100],
}
const WEAPON_CLASSES := {
	"club": "棍棒类", "axe": "斧类", "blade": "长刃刀", "heavy": "重械类",
	"polearm": "长柄类", "shield": "拳盾类", "throw": "投掷类", "bow": "弓弩类",
	"pistol": "手枪气钉", "smg": "连射冲锋", "shotgun": "霰弹重火", "tech": "科技充能",
}
const MASTERY_TIERS := [
	{"name": "生疏", "hits": 0, "atk_pct": 0, "atk_speed": 0, "crit": 0},
	{"name": "顺手", "hits": 25, "atk_pct": 8, "atk_speed": 5, "crit": 3},
	{"name": "趁手", "hits": 80, "atk_pct": 16, "atk_speed": 10, "crit": 6},
	{"name": "精通", "hits": 180, "atk_pct": 25, "atk_speed": 15, "crit": 10},
	{"name": "本命", "hits": 350, "atk_pct": 36, "atk_speed": 22, "crit": 15},
]
const TALENTS := [
	{"id": "melee", "name": "近战", "desc": "快速挥击，暴击吸血",
		"bonus": {"crit": 12, "atk_speed": 12, "lifesteal": 4}},
	{"id": "ranged", "name": "远程", "desc": "提高攻速，增强穿透",
		"bonus": {"atk": 10, "pen": 6, "atk_speed": 8}},
	{"id": "ability", "name": "异能", "desc": "缩短冷却，强化暴伤",
		"bonus": {"cdr": 15, "crit_dmg": 25, "max_hp": 15}},
	{"id": "survival", "name": "生存", "desc": "增强防护，吸血续战",
		"bonus": {"max_hp": 45, "def": 4, "lifesteal": 3}},
]
const BLUEPRINTS := {
	"ch1_shield_breaker": {
		"id": "ch1_shield_breaker",
		"name": "破盾重管棒",
		"slot": "weapon",
		"quality": 2,
		"cost_parts": 12,
		"base": {"atk": 42},
		"affixes": {"pen": 8},
		"anti_shield": true,
		"desc": "加固重型铁管，可击穿第1章盾卫的铁链大盾",
	},
}

var next_item_id := 2


## 1. 起始球棍占用编号 1，自带 26 基础攻击。
static func initial_equipment() -> Dictionary:
	# 步骤1：主角基础力气为 12，加上起始木棒 26 攻后与原开局 38 攻保持一致。
	return {
		"weapon": {"id": 1, "slot": "weapon", "name": "带钉棒球棍", "quality": 0,
			"base": {"atk": 26}, "affixes": {}},
		"armor": {}, "accessory": {},
	}


## 1. 按当前等级计算升到下一级需要的经验。
static func exp_for_level(level: int) -> int:
	# 步骤1：保留旧存档的升级经验要求。
	return 35 + maxi(level - 1, 0) * 25


## 1. 按品质返回拆解可获得的零件数。
static func salvage_value(item: Dictionary) -> int:
	# 步骤1：越稀有的旧装备拆出的零件越多。
	var q := clampi(int(item.get("quality", 0)), 0, SALVAGE_PARTS.size() - 1)
	return SALVAGE_PARTS[q]


## 1. 按编号从背包移除装备，返回拆得的零件数。
static func salvage_item(bag: Array, item_id: int) -> int:
	# 步骤1：找到目标就移除并返回零件数量，找不到返回 0。
	for i in bag.size():
		var item: Dictionary = bag[i]
		if int(item.id) == item_id:
			var gain := salvage_value(item)
			bag.remove_at(i)
			return gain
	return 0


## 1. 检查当前装备的武器是否带破盾特性。
static func has_anti_shield(equipped: Dictionary) -> bool:
	# 步骤1：只看当前拿在手里的武器。
	var weapon: Dictionary = equipped.get("weapon", {})
	return bool(weapon.get("anti_shield", false))


## 1. 检查身上或背包里是否已经拥有某张图纸做出的装备。
static func owns_blueprint_item(blueprint_id: String, equipped: Dictionary, bag: Array) -> bool:
	# 步骤1：防止重复消耗零件做出多把相同破关武器。
	if not BLUEPRINTS.has(blueprint_id):
		return false
	var target_name := String(BLUEPRINTS[blueprint_id].name)
	for item: Dictionary in equipped.values():
		if not item.is_empty() and String(item.get("name", "")) == target_name:
			return true
	for item: Dictionary in bag:
		if String(item.get("name", "")) == target_name:
			return true
	return false


## 1. 按图纸编号打造新装备并分配唯一编号。
func craft_blueprint(blueprint_id: String) -> Dictionary:
	# 步骤1：复制基础属性和词条，避免外部改动污染常量表。
	if not BLUEPRINTS.has(blueprint_id):
		return {}
	var bp: Dictionary = BLUEPRINTS[blueprint_id]
	var item := {
		"id": next_item_id,
		"slot": String(bp.slot),
		"quality": int(bp.quality),
		"name": String(bp.name),
		"base": bp.base.duplicate(true),
		"affixes": bp.affixes.duplicate(true),
		"anti_shield": bool(bp.get("anti_shield", false)),
	}
	next_item_id += 1
	return item


## 1. 按章节抽品质和槽位（可限制日常纸箱最高品质）。
## 2. 按槽位给基础属性，抽取不同词条。
## 3. 选名字并分配编号。
func roll_drop(chapter_idx: int, rng: RandomNumberGenerator, max_quality := 4) -> Dictionary:
	# 步骤1：每章从普通挪出 2% 给其他品质。
	var weights := PackedFloat32Array([
		600 - 20 * chapter_idx, 250 + 8 * chapter_idx, 100 + 6 * chapter_idx,
		40 + 4 * chapter_idx, 10 + 2 * chapter_idx,
	])
	for q in range(max_quality + 1, weights.size()):
		weights[q] = 0.0
	var quality := rng.rand_weighted(weights)
	var slot: String = SLOTS.keys()[rng.randi_range(0, SLOTS.size() - 1)]
	# 步骤2：抽过的词条移出候选列表，武器承担主要攻击力，防具提供免伤防御。
	var tier := quality + 1
	var names: Array = NAMES[slot]
	var picked_name: String = names[rng.randi_range(0, names.size() - 1)]
	var base := {}
	match slot:
		"weapon":
			var heavy_bonus := 4 if picked_name == "消防斧" else 0
			base = {"atk": 22 + 5 * tier + heavy_bonus}
		"armor":
			base = {"hp": 14 * tier, "def": 6 * tier}
		"accessory":
			base = {"atk": 3 * tier, "hp": 8 * tier}
	var choices := AFFIX_NAMES.keys()
	var affixes := {}
	for i in range(AFFIX_COUNTS[quality]):
		var key: String = choices.pop_at(rng.randi_range(0, choices.size() - 1))
		affixes[key] = AFFIX_VALUES[key] + quality - 1
	# 步骤3：同名装备也能按编号区分。
	var item := {
		"id": next_item_id, "slot": slot, "quality": quality,
		"name": picked_name, "base": base, "affixes": affixes,
	}
	next_item_id += 1
	return item


## 1. 掉落和换回旧武器共用八格上限。
static func has_bag_space(bag: Array) -> bool:
	# 步骤1：检查背包还能否放下一件装备。
	return bag.size() < BAG_LIMIT


## 1. 背包有空位才收下装备。
static func add_to_bag(bag: Array, item: Dictionary) -> bool:
	# 步骤1：最多保留八件，不覆盖旧装备。
	if not has_bag_space(bag):
		return false
	bag.append(item)
	return true


## 1. 按编号找到要换上的装备。
## 2. 旧装备放回原位，空槽就腾出背包格。
static func equip_item(equipped: Dictionary, bag: Array, item_id: int) -> bool:
	# 步骤1：按编号查找，不依赖列表顺序。
	for i in bag.size():
		var item: Dictionary = bag[i]
		if item.id != item_id:
			continue
		# 步骤2：直接交换，满包也能换装。
		var previous: Dictionary = equipped[item.slot]
		equipped[item.slot] = item
		if previous.is_empty():
			bag.remove_at(i)
		else:
			bag[i] = previous
		return true
	return false


## 1. 按当前武器名称或自带字段判断所属武器大类。
static func get_weapon_class(weapon: Dictionary) -> String:
	# 步骤1：优先读取武器自带大类字段，老存档按名称兼容推断。
	if weapon.is_empty():
		return "club"
	var declared := String(weapon.get("weapon_class", ""))
	if WEAPON_CLASSES.has(declared):
		return declared
	var wname := String(weapon.get("name", ""))
	if wname.contains("斧"):
		return "axe"
	if bool(weapon.get("anti_shield", false)) or wname.contains("重管"):
		return "heavy"
	return "club"


## 1. 返回武器大类的中文名称。
static func get_weapon_class_name(cls: String) -> String:
	# 步骤1：未知大类默认显示棍棒类。
	return String(WEAPON_CLASSES.get(cls, "棍棒类"))


## 1. 按累计命中次数返回当前熟练度档位索引（0~4）。
static func get_mastery_tier(hits: int) -> int:
	# 步骤1：从高档位往下找第一个满足命中次数的档位。
	for i in range(MASTERY_TIERS.size() - 1, -1, -1):
		if hits >= int(MASTERY_TIERS[i].hits):
			return i
	return 0


## 1. 汇总当前武器的所属大类、档位、下一档目标和加成数值。
static func get_mastery_view(weapon: Dictionary, mastery_map: Dictionary) -> Dictionary:
	# 步骤1：查出该大类当前命中数和档位。
	var cls := get_weapon_class(weapon)
	var hits := maxi(0, int(mastery_map.get(cls, 0)))
	var tier_idx := get_mastery_tier(hits)
	var tier: Dictionary = MASTERY_TIERS[tier_idx]
	var next_hits := int(MASTERY_TIERS[tier_idx + 1].hits) if tier_idx + 1 < MASTERY_TIERS.size() else int(tier.hits)
	return {
		"class_id": cls,
		"class_name": get_weapon_class_name(cls),
		"hits": hits,
		"tier_index": tier_idx,
		"tier_name": String(tier.name),
		"next_hits": next_hits,
		"is_max": tier_idx + 1 >= MASTERY_TIERS.size(),
		"atk_pct": int(tier.atk_pct),
		"atk_speed": int(tier.atk_speed),
		"crit": int(tier.crit),
	}


## 1. 判断武器大类是否属于远程类。
static func is_ranged_class(cls: String) -> bool:
	# 步骤1：远程 6 大类按各自准头随熟练度成长。
	return cls in RANGED_CLASSES


## 1. 计算当前武器在对应熟练度档位下的命中率（百分比）。
static func get_accuracy_pct(weapon: Dictionary, mastery_map: Dictionary) -> int:
	# 步骤1：近战默认 100% 命中，远程按大类基础准头与熟练度查表。
	var cls := get_weapon_class(weapon)
	if not WEAPON_ACCURACY.has(cls):
		return 100
	var hits := maxi(0, int(mastery_map.get(cls, 0)))
	var tier_idx := clampi(get_mastery_tier(hits), 0, 4)
	var table: Array = WEAPON_ACCURACY[cls]
	return int(table[tier_idx])


## 1. 计算近战武器在生疏档的擦伤概率（顺手后归零）。
static func get_glancing_pct(weapon: Dictionary, mastery_map: Dictionary) -> int:
	# 步骤1：远程用命中率，近战仅在生疏档有 15% 擦伤（打 75 折）。
	var cls := get_weapon_class(weapon)
	if is_ranged_class(cls):
		return 0
	var hits := maxi(0, int(mastery_map.get(cls, 0)))
	return MELEE_UNSKILLED_GLANCE_PCT if get_mastery_tier(hits) == 0 else 0


## 1. 按防御/(防御+50)计算免伤百分比（供界面展示）。
static func def_reduction_pct(def_val: int) -> int:
	# 步骤1：防御非负时平滑趋近上限，永不 100% 无敌。
	var d := maxi(0, def_val)
	return roundi(float(d) / (float(d) + DEF_CONSTANT) * 100.0)


## 1. 扣除穿透后的有效防御，按防御/(防御+50)折算实际伤害。
static func calc_mitigated_damage(raw_damage: int, target_def: int, attacker_pen := 0) -> int:
	# 步骤1：穿透直接抵消目标防御，至少造成 1 点伤害。
	var eff_def := maxi(0, target_def - maxi(0, attacker_pen))
	var reduction := float(eff_def) / (float(eff_def) + DEF_CONSTANT)
	return maxi(1, roundi(float(raw_damage) * (1.0 - reduction)))


## 1. 按体能等级计算基础属性（升级长爆发/攻速/耐力，不凭空暴涨生命）。
## 2. 累加穿戴装备的基础属性与词条（兼容老存档 0 攻木棒自动补 26 攻）。
static func calc_stats(equipped: Dictionary, level := 1) -> Dictionary:
	# 步骤1：主角基础力气 12，每级体能提升力量+2、暴伤+2%、攻速+1.5%，每2级冷却+1%。
	var bonus_levels := maxi(level - 1, 0)
	var stats := {
		"max_hp": BASE_HP,
		"atk": BASE_ATK + bonus_levels * LEVEL_ATK_STEP,
		"def": 0, "crit": 0, "crit_dmg": 150 + bonus_levels * LEVEL_CRIT_DMG_STEP,
		"atk_speed": 1.0 + float(bonus_levels) * LEVEL_SPEED_STEP,
		"cdr": floori(float(bonus_levels) / 2.0), "lifesteal": 0, "pen": 0,
	}
	# 步骤2：只计算身上三件装备，老存档 0 攻起始木棒自动补回 26 攻。
	for item: Dictionary in equipped.values():
		if item.is_empty():
			continue
		for key in item.base:
			var val := int(item.base[key])
			if key == "atk" and val == 0 and String(item.get("name", "")) == "带钉棒球棍":
				val = 26
			stats["max_hp" if key == "hp" else key] += val
		for key in item.affixes:
			if key == "atk_speed":
				stats.atk_speed += float(item.affixes[key]) / 100.0
			else:
				stats[key] += int(item.affixes[key])
	return stats


## 1. 按编号查找天赋，未选或未知时返回空加成。
static func get_talent_bonus(talent_id: String) -> Dictionary:
	# 步骤1：只取当前方向的加成。
	for talent: Dictionary in TALENTS:
		if talent.id == talent_id:
			return talent.bonus
	return {}


## 1. 先计算体能等级和装备属性。
## 2. 叠加当前天赋加成。
## 3. 叠加当前手里武器大类的熟练度加成（攻/速/暴）。
static func calc_stats_with_talent(equipped: Dictionary, talent_id: String, level := 1,
		weapon_mastery: Dictionary = {}) -> Dictionary:
	# 步骤1：复用体能等级和装备计算。
	var stats := calc_stats(equipped, level)
	var bonus := get_talent_bonus(talent_id)
	# 步骤2：叠加天赋加成，攻速按倍数累加。
	for key in bonus:
		if key == "atk_speed":
			stats.atk_speed += float(bonus[key]) / 100.0
		else:
			stats[key] += int(bonus[key])
	# 步骤3：叠加当前武器大类的熟练度档位加成。
	var mv := get_mastery_view(equipped.get("weapon", {}), weapon_mastery)
	if int(mv.atk_pct) > 0:
		stats.atk = roundi(float(stats.atk) * (1.0 + float(mv.atk_pct) / 100.0))
	if int(mv.atk_speed) > 0:
		stats.atk_speed += float(mv.atk_speed) / 100.0
	if int(mv.crit) > 0:
		stats.crit += int(mv.crit)
	return stats


## 1. 先列基础属性，再列词条和单位，破盾武器补简短标记。
static func format_item_summary(item: Dictionary) -> String:
	# 步骤1：穿透用点数，其他词条用百分比。
	var parts := PackedStringArray()
	for key in BASE_NAMES:
		if item.base.has(key):
			parts.append("%s+%d" % [BASE_NAMES[key], item.base[key]])
	for key in AFFIX_NAMES:
		if item.affixes.has(key):
			parts.append("%s+%d%s" % [AFFIX_NAMES[key], item.affixes[key], "" if key == "pen" else "%"])
	if bool(item.get("anti_shield", false)):
		parts.append("破盾")
	return "  ".join(parts)


## 1. 保存两处装备和下一个可用编号。
func serialize(equipped: Dictionary, bag: Array) -> Dictionary:
	# 步骤1：颜色和合计属性在读档后重新计算。
	return {"equipped": equipped, "bag": bag, "next_item_id": next_item_id}


## 1. 检查装备字段和编号。
## 2. 检查基础属性和词条，将读回的数字转成整数。
## 3. 恢复破盾标记，兼容旧存档。
static func _read_item(item: Variant, ids: Dictionary, next_id: int) -> bool:
	# 步骤1：拒绝重复编号和未知槽位。
	if not item is Dictionary or not item.has_all(["id", "slot", "quality", "name", "base", "affixes"]):
		return false
	if not item.name is String or item.slot not in SLOTS or not item.base is Dictionary or not item.affixes is Dictionary:
		return false
	for key in ["id", "quality"]:
		if typeof(item[key]) not in [TYPE_INT, TYPE_FLOAT] or item[key] != int(item[key]):
			return false
		item[key] = int(item[key])
	if item.id < 1 or item.id >= next_id or ids.has(item.id) or item.quality < 0 or item.quality >= QUALITIES.size():
		return false
	ids[item.id] = true
	# 步骤2：按品质核对词条数量和属性名称。
	if item.affixes.size() != AFFIX_COUNTS[item.quality]:
		return false
	for group in ["base", "affixes"]:
		var names := BASE_NAMES if group == "base" else AFFIX_NAMES
		for key in item[group]:
			var value: Variant = item[group][key]
			if key not in names or typeof(value) not in [TYPE_INT, TYPE_FLOAT] or value < 0 or value != int(value):
				return false
			item[group][key] = int(value)
	# 步骤3：旧重管棒缺少标记时才补上。
	if item.has("anti_shield"):
		item["anti_shield"] = bool(item["anti_shield"])
	elif item.name == "破盾重管棒":
		item["anti_shield"] = true
	return true


## 1. 检查三个槽位、容量和编号。
## 2. 全部装备可读才恢复编号和装备。
func deserialize(data: Dictionary) -> Dictionary:
	# 步骤1：先检查存档的结构。
	if not data.get("equipped") is Dictionary or not data.get("bag") is Array:
		return {}
	if data.bag.size() > BAG_LIMIT or data.equipped.size() != SLOTS.size():
		return {}
	if typeof(data.get("next_item_id")) not in [TYPE_INT, TYPE_FLOAT]:
		return {}
	var next_id := int(data.next_item_id)
	if next_id != data.next_item_id or next_id < 2:
		return {}
	# 步骤2：穿戴栏和背包共用一份编号表。
	var ids := {}
	for slot in SLOTS:
		var item: Variant = data.equipped.get(slot)
		if not item is Dictionary:
			return {}
		if item.is_empty() and slot != "weapon":
			continue
		if not _read_item(item, ids, next_id) or item.slot != slot:
			return {}
	for item in data.bag:
		if not _read_item(item, ids, next_id):
			return {}
	next_item_id = next_id
	return serialize(data.equipped, data.bag)
