# 需求编号：未提供【桌边末日】第 1 章档案收集掉落系统
# 功能：记录「没关灯的街角」的三件旧物，按击杀情况发放档案。
# @author liusai
extends RefCounted

const RECEIPT_KILLS := 8
const RECEIPT := {
	"id": "ch1_receipt", "title": "便利店旧小票", "icon_file": "archive_receipt.png",
	"hint": "再往街角走走吧，那盏灯还亮着。",
	"story": "21:47 关东煮×2、创可贴×1。背面写着：灯别关，晚点还有人回来。",
}
const PHOTO := {
	"id": "ch1_photo", "title": "街角拍立得", "icon_file": "archive_photo.png",
	"hint": "留意晚班便利店员，找找小灰猫的踪迹吧。",
	"story": "照片背面用红笔圈出墙头的小灰猫：“它每天傍晚都会来这里等晚饭。”",
}
const LOGBOOK := {
	"id": "ch1_log", "title": "夜班值班手记", "icon_file": "archive_log.png",
	"hint": "击倒街口的铁链路障盾卫后，找找有人留下的字迹吧。",
	"story": "最后一行字迹很潦草：“门口的路障锁好了，看到这张纸就往早高峰那边走。”",
}
const ARCHIVES := [RECEIPT, PHOTO, LOGBOOK]


## 1. 按收集槽从左到右返回档案。
static func get_all() -> Array:
	return ARCHIVES


## 1. 逐件检查三件旧物是否都已找到。
static func has_all(collected: Array) -> bool:
	# 步骤1：只看已知编号，重复的不多算。
	for item: Dictionary in ARCHIVES:
		if item.id not in collected:
			return false
	return true


## 1. 普通怪累计八杀后，首次掉落小票。
static func next_drop_for_kill(kills: int, collected: Array) -> Dictionary:
	# 步骤1：旧档超过八杀也能在下次拿到。
	if kills >= RECEIPT_KILLS and RECEIPT.id not in collected:
		return RECEIPT
	return {}


## 1. 店员掉照片，盾卫掉手记，已有的不再掉。
static func next_drop_for_boss(is_final_boss: bool, collected: Array) -> Dictionary:
	# 步骤1：按击倒的 Boss 选择对应旧物。
	var item: Dictionary = LOGBOOK if is_final_boss else PHOTO
	return {} if item.id in collected else item


## 1. 给每件旧物标明是否已找到。
## 2. 锁定每张卡片和整个列表，供弹窗读取。
static func get_view(collected: Array) -> Array:
	# 步骤1：复制档案，保留原始记录。
	var items: Array = []
	for archive: Dictionary in ARCHIVES:
		var item: Dictionary = archive.duplicate()
		item["collected"] = item.id in collected
		# 步骤2：弹窗只能读取卡片和列表。
		item.make_read_only()
		items.append(item)
	items.make_read_only()
	return items
