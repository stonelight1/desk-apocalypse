# 需求编号：未提供【桌边末日】装备系统第一阶段
# 功能：生成装备、交换背包和穿戴栏，计算属性并保存装备。
# @author liusai
extends RefCounted

const BAG_LIMIT := 8
const SLOTS := {"weapon": "武器", "armor": "防具", "accessory": "饰品"}
const NAMES := {
	"weapon": ["锈铁管", "消防斧", "旧菜刀", "拆箱撬棍"],
	"armor": ["军绿外套", "帆布背心", "破旧风衣", "补丁夹克"],
	"accessory": ["裂屏指南针", "铜口哨", "旧徽章", "褪色腕带"],
}
const QUALITIES := ["普通", "精良", "稀有", "史诗", "传奇"]
const COLORS := [
	Color("#dcd2be"), Color("#79c388"), Color("#6aa9e8"), Color("#b78be8"), Color("#f0b454"),
]
const AFFIX_COUNTS := [0, 1, 1, 2, 3]
const AFFIX_NAMES := {
	"crit": "暴击", "atk_speed": "攻速", "crit_dmg": "暴伤",
	"cdr": "冷却", "lifesteal": "吸血", "pen": "穿透",
}
const AFFIX_VALUES := {"crit": 3, "atk_speed": 5, "crit_dmg": 10, "cdr": 3, "lifesteal": 2, "pen": 2}
const BASE_NAMES := {"atk": "攻击", "hp": "生命", "def": "防御"}
const BASE_HP := 120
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

var next_item_id := 2


## 1. 起始球棍占用编号 1，不加攻击。
static func initial_equipment() -> Dictionary:
	# 步骤1：防具和饰品留空。
	return {
		"weapon": {"id": 1, "slot": "weapon", "name": "带钉棒球棍", "quality": 0,
			"base": {"atk": 0}, "affixes": {}},
		"armor": {}, "accessory": {},
	}


## 1. 按章节抽品质和槽位。
## 2. 按槽位给基础属性，抽取不同词条。
## 3. 选名字并分配编号。
func roll_drop(chapter_idx: int, rng: RandomNumberGenerator) -> Dictionary:
	# 步骤1：每章从普通挪出 2% 给其他品质。
	var weights := PackedFloat32Array([
		600 - 20 * chapter_idx, 250 + 8 * chapter_idx, 100 + 6 * chapter_idx,
		40 + 4 * chapter_idx, 10 + 2 * chapter_idx,
	])
	var quality := rng.rand_weighted(weights)
	var slot: String = SLOTS.keys()[rng.randi_range(0, SLOTS.size() - 1)]
	# 步骤2：抽过的词条移出候选列表。
	var tier := quality + 1
	var base := {}
	match slot:
		"weapon":
			base = {"atk": 4 * tier}
		"armor":
			base = {"hp": 12 * tier, "def": tier}
		"accessory":
			base = {"atk": 2 * tier, "hp": 6 * tier}
	var choices := AFFIX_NAMES.keys()
	var affixes := {}
	for i in range(AFFIX_COUNTS[quality]):
		var key: String = choices.pop_at(rng.randi_range(0, choices.size() - 1))
		affixes[key] = AFFIX_VALUES[key] + quality - 1
	# 步骤3：同名装备也能按编号区分。
	var names: Array = NAMES[slot]
	var item := {
		"id": next_item_id, "slot": slot, "quality": quality,
		"name": names[rng.randi_range(0, names.size() - 1)], "base": base, "affixes": affixes,
	}
	next_item_id += 1
	return item


## 1. 背包有空位才收下装备。
static func add_to_bag(bag: Array, item: Dictionary) -> bool:
	# 步骤1：最多保留八件，不覆盖旧装备。
	if bag.size() >= BAG_LIMIT:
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


## 1. 从主角初始属性开始计算。
## 2. 累加穿戴加成，把攻速百分比转成倍数。
static func calc_stats(equipped: Dictionary) -> Dictionary:
	# 步骤1：每次重算，换下的装备不再加成。
	var stats := {
		"max_hp": BASE_HP, "atk": 38, "def": 0, "crit": 0, "crit_dmg": 150,
		"atk_speed": 1.0, "cdr": 0, "lifesteal": 0, "pen": 0,
	}
	# 步骤2：只计算身上三件装备。
	for item: Dictionary in equipped.values():
		if item.is_empty():
			continue
		for key in item.base:
			stats["max_hp" if key == "hp" else key] += int(item.base[key])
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


## 1. 先计算装备属性，清除上次天赋的影响。
## 2. 叠加当前天赋，把攻速百分比转成倍数。
static func calc_stats_with_talent(equipped: Dictionary, talent_id: String) -> Dictionary:
	# 步骤1：复用原有装备计算。
	var stats := calc_stats(equipped)
	var bonus := get_talent_bonus(talent_id)
	# 步骤2：只有攻速按倍数计算。
	for key in bonus:
		if key == "atk_speed":
			stats.atk_speed += float(bonus[key]) / 100.0
		else:
			stats[key] += int(bonus[key])
	return stats


## 1. 先列基础属性，再列词条和单位。
static func format_item_summary(item: Dictionary) -> String:
	# 步骤1：穿透用点数，其他词条用百分比。
	var parts := PackedStringArray()
	for key in BASE_NAMES:
		if item.base.has(key):
			parts.append("%s+%d" % [BASE_NAMES[key], item.base[key]])
	for key in AFFIX_NAMES:
		if item.affixes.has(key):
			parts.append("%s+%d%s" % [AFFIX_NAMES[key], item.affixes[key], "" if key == "pen" else "%"])
	return "  ".join(parts)


## 1. 保存两处装备和下一个可用编号。
func serialize(equipped: Dictionary, bag: Array) -> Dictionary:
	# 步骤1：颜色和合计属性在读档后重新计算。
	return {"equipped": equipped, "bag": bag, "next_item_id": next_item_id}


## 1. 检查装备字段和编号。
## 2. 检查基础属性和词条，将读回的数字转成整数。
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
