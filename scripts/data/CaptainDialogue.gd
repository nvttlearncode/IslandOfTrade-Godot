class_name CaptainDialogue
extends RefCounted
## Lời chào của thuyền trưởng khi tàu cập bến. Câu gợi ý luôn dựa trên hàng thật
## trên tàu, nhưng chỉ nói nhóm hàng chứ không nói thẳng mặt hàng đang tăng giá.

const CATEGORIES := {
	"nông sản": ["rice", "sugar", "tobacco", "cotton", "coffee", "tea"],
	"gia vị và dược liệu": ["salt", "spice", "medicine"],
	"nguyên liệu thô": ["coal", "wood"],
	"vũ khí đạn dược": ["weapon", "gunpowder"],
	"kim loại quý và trang sức": ["gold", "silver", "jewelry"],
	"hàng xa xỉ và thủ công": ["silk", "wine", "clock", "glassware"],
}
const NEED_LINES := [
	"Quê nhà đang khan hiếm %s, ai có hàng chúng tôi trả giá cao.",
	"Chúng tôi đang cần lượng lớn %s, bạn có bán không?",
	"Chuyến này phải mang %s về bằng được, giá cả dễ thương lượng.",
]
const FOREIGN_LINES := [
	"Vừa ghé %s mua được %s, bạn xem thử nhé.",
	"Trên đường từ %s về, chúng tôi có mang theo %s.",
]
const NATIVE_LINES := [
	"%s quê tôi vừa lên tàu, còn mới nguyên đấy!",
	"Khoang tàu đang chở %s từ quê nhà, mời bạn xem hàng.",
]
const SLAVE_SHIP_LINE := "Tàu này không chở hàng hóa thông thường."

static func get_category(item_id: String) -> String:
	for category in CATEGORIES:
		if CATEGORIES[category].has(item_id):
			return category
	return ""

static func line_for(ship: Ship) -> String:
	if ship.is_slave_ship:
		return SLAVE_SHIP_LINE
	var needed: Array = []
	var foreign: Array = []
	var native: Array = []
	for item_id in ship.offers:
		if ship.offers[item_id]["abnormal"]:
			needed.append(item_id)
		elif RegionDatabase.is_native(ship.region_id, item_id):
			native.append(item_id)
		elif not _origins(item_id).is_empty():
			foreign.append(item_id)
	if not needed.is_empty():
		return NEED_LINES.pick_random() % get_category(needed.pick_random())
	if not foreign.is_empty() and (native.is_empty() or randf() < 0.5):
		var item_id: String = foreign.pick_random()
		var origin = RegionDatabase.get_region(_origins(item_id).pick_random())
		return FOREIGN_LINES.pick_random() % [origin.display_name, _item_name(item_id).to_lower()]
	if not native.is_empty():
		var template: String = NATIVE_LINES.pick_random()
		var item_name := _item_name(native.pick_random())
		return template % (item_name if template.begins_with("%s") else item_name.to_lower())
	return "Chào bạn, mời xem gian hàng."

static func _origins(item_id: String) -> Array:
	return RegionDatabase.get_all_ids().filter(func(id): return RegionDatabase.is_native(id, item_id))

static func _item_name(item_id: String) -> String:
	return ItemDatabase.get_item(item_id).display_name
