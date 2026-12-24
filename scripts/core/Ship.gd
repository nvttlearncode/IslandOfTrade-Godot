class_name Ship
extends RefCounted

const MIN_ITEMS := 8
const MAX_ITEMS := 12
const MAX_ABNORMAL_ITEMS := 4

var region_id: String
var is_slave_ship: bool = false
var offers: Dictionary = {} # item_id -> { "price": int, "abnormal": bool, "stock": int }
var dock_index: int = -1
var arrival_turn: int = -1
var captain_line: String = ""

func _init(p_region_id: String, p_is_slave_ship: bool = false) -> void:
	region_id = p_region_id
	is_slave_ship = p_is_slave_ship

## regional_shortages: Dictionary item_id -> true, nếu vùng này đang báo thiếu hàng đó
## (dùng để kích hoạt giá bất thường). Đây là dữ liệu do hệ thống dự báo mùa vụ cung cấp.
func generate_offers(regional_shortages: Dictionary, global_shortages: Dictionary = {}) -> void:
	offers.clear()

	if is_slave_ship:
		offers["slave"] = {"price": ItemDatabase.get_item("slave").base_price, "abnormal": false, "stock": randi_range(10, 20)}
		return

	var item_count: int = randi_range(MIN_ITEMS, MAX_ITEMS)
	var region := RegionDatabase.get_region(region_id)
	# Nô lệ chỉ được bán trên tàu nô lệ đặc biệt tại bến số 2.
	# Không để mặt hàng này lọt vào các tàu Châu Phi thông thường.
	var native_pool: Array = region.native_items.filter(func(id): return id != "slave")
	var foreign_pool: Array = []
	for id in ItemDatabase.get_all_ids():
		if id == "slave":
			continue
		if not native_pool.has(id):
			foreign_pool.append(id)

	native_pool.shuffle()
	foreign_pool.shuffle()

	var chosen: Array = []
	var native_count := int(ceil(item_count / 2.0))
	var foreign_count := item_count - native_count
	for i in range(min(native_count, native_pool.size())):
		chosen.append(native_pool[i])
	for i in range(min(foreign_count, foreign_pool.size())):
		chosen.append(foreign_pool[i])

	# Chọn ngẫu nhiên 0-MAX_ABNORMAL_ITEMS mặt hàng bị giá bất thường, ưu tiên các mặt hàng
	# đang được báo là thiếu hụt ở vùng này.
	var shortage_candidates: Array = []
	for id in chosen:
		if regional_shortages.has(id) or global_shortages.has(id):
			shortage_candidates.append(id)
	shortage_candidates.shuffle()
	var abnormal_count: int = randi_range(0, MAX_ABNORMAL_ITEMS)
	var abnormal_items: Array = shortage_candidates.slice(0, min(abnormal_count, shortage_candidates.size()))

	for id in chosen:
		var base_price: float = _compute_base_layer_price(id)
		var is_abnormal: bool = abnormal_items.has(id)
		if is_abnormal:
			# +100% đến +400% trên giá đã tính ở lớp nền
			var multiplier := randi_range(100, 400) / 100.0
			base_price += base_price * multiplier
		offers[id] = {
			"price": int(round(base_price)),
			"abnormal": is_abnormal,
			"stock": _get_offer_stock(id),
		}

func _get_offer_stock(item_id: String) -> int:
	var item_def = ItemDatabase.get_item(item_id)
	if item_def == null:
		return 1
	# Hàng giá trị cao có lô nhỏ; hàng thiết yếu có nhiều hơn nhưng vẫn hữu hạn.
	if item_id == "gold":
		return randi_range(10, 40)
	if item_def.base_price >= 2000:
		return randi_range(10, 50)
	if item_def.base_price >= 1000:
		return randi_range(20, 80)
	return randi_range(60, 180)

## Lớp giá nền: giá trần +/- dao động ngẫu nhiên theo quy tắc "tự sản xuất được thì chỉ giảm,
## phải nhập thì chỉ tăng" (tổng quát hoá quy tắc Trung Quốc cho mọi vùng).
func _compute_base_layer_price(item_id: String) -> float:
	var item_def = ItemDatabase.get_item(item_id)
	var base_price: float = item_def.base_price
	var produced_locally: bool = RegionDatabase.is_native(region_id, item_id)

	if produced_locally:
		var pct_options := [0.0, 5.0, 10.0, 15.0, 20.0]
		var pct: float = pct_options[randi() % pct_options.size()]
		return base_price * (1.0 - pct / 100.0)
	else:
		var pct_options := [0.0, 5.0, 10.0, 15.0, 20.0, 25.0, 30.0]
		var pct: float = pct_options[randi() % pct_options.size()]
		return base_price * (1.0 + pct / 100.0)

func get_price(item_id: String) -> int:
	if offers.has(item_id):
		return offers[item_id]["price"]
	return -1

func has_item(item_id: String) -> bool:
	return offers.has(item_id)

func get_stock(item_id: String) -> int:
	if not offers.has(item_id):
		return 0
	return int(offers[item_id].get("stock", 0))

func consume_stock(item_id: String, quantity: int) -> bool:
	if quantity <= 0 or get_stock(item_id) < quantity:
		return false
	offers[item_id]["stock"] = get_stock(item_id) - quantity
	return true
