extends Node
## Autoload: định nghĩa 6 vùng buôn và mặt hàng đặc trưng (tự sản xuất) của mỗi vùng.
## TODO: bổ sung chi tiết đặc sản/nhu cầu chính xác cho từng vùng (mục 12 trong GDD).

class RegionDef:
	var id: String
	var display_name: String
	var native_items: Array # các mặt hàng vùng này tự sản xuất được

	func _init(p_id: String, p_name: String, p_native: Array) -> void:
		id = p_id
		display_name = p_name
		native_items = p_native

var regions: Dictionary = {}

func _ready() -> void:
	_register("china", "Trung Quốc", ["rice", "cotton", "silk", "tea", "coal"])
	_register("arabia", "Ả Rập", ["spice", "gold", "silver", "weapon", "medicine"])
	_register("africa", "Châu Phi", ["gold", "spice", "coffee", "slave"])
	_register("europe", "Châu Âu", ["wine", "weapon", "clock", "glassware", "gunpowder"])
	_register("america", "Châu Mỹ", ["cotton", "tobacco", "sugar", "silver", "wood"])
	_register("india", "Ấn Độ", ["spice", "silk", "tea", "cotton", "jewelry"])

func _register(id: String, name_: String, native: Array) -> void:
	regions[id] = RegionDef.new(id, name_, native)

func get_region(id: String) -> RegionDef:
	return regions.get(id, null)

func get_all_ids() -> Array:
	return regions.keys()

func is_native(region_id: String, item_id: String) -> bool:
	var r := get_region(region_id)
	if r == null:
		return false
	return r.native_items.has(item_id)
