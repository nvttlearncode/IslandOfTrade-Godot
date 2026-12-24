class_name Warehouse
extends RefCounted

const BASE_CAPACITY := 100
const MAX_CAPACITY := 2000
const SLOT_STEP := 25
const FIRST_UPGRADE_COST := 40000
const UPGRADE_COST_MULTIPLIER := 1.2

var capacity: int = BASE_CAPACITY
var upgrade_count: int = 0
var lots: Dictionary = {} # item_id -> InventoryLot

func get_total_quantity() -> int:
	var total := 0
	for lot in lots.values():
		total += lot.quantity
	return total

func get_free_space() -> int:
	return capacity - get_total_quantity()

func can_add(qty: int) -> bool:
	return get_free_space() >= qty

## Thêm hàng vào kho (khi mua). Trả về false nếu không đủ chỗ trống.
func add_item(item_id: String, qty: int, unit_price: float, current_turn: int) -> bool:
	if not can_add(qty):
		return false
	if not lots.has(item_id):
		lots[item_id] = InventoryLot.new(item_id)
	var item_def = ItemDatabase.get_item(item_id)
	var expiry_turns: int = -1
	if item_def != null:
		expiry_turns = item_def.expiry_turns
	lots[item_id].add_purchase(qty, unit_price, current_turn, expiry_turns)
	return true

## Trừ hàng khỏi kho (khi bán). Trả về số lượng thực sự trừ được.
func remove_item(item_id: String, qty: int) -> int:
	if not lots.has(item_id):
		return 0
	var lot: InventoryLot = lots[item_id]
	var actual: int = min(qty, lot.quantity)
	var emptied: bool = lot.remove_quantity(actual)
	if emptied:
		lots.erase(item_id)
	return actual

func get_quantity(item_id: String) -> int:
	if lots.has(item_id):
		return lots[item_id].quantity
	return 0

func get_avg_cost(item_id: String) -> float:
	if lots.has(item_id):
		return lots[item_id].avg_cost
	return 0.0

## Gọi mỗi khi có một lượt tàu mới trôi qua. Trả về danh sách các item đã hết hạn
## (dùng để hiển thị thông báo / trừ tiền hoàn lại 1/3 giá).
func process_turn_expiry(current_turn: int) -> Array:
	var expired_summary: Array = []
	var to_remove: Array = []
	for item_id in lots.keys():
		var lot: InventoryLot = lots[item_id]
		if lot.is_expired(current_turn):
			expired_summary.append({
				"item_id": item_id,
				"quantity": lot.quantity,
				"refund": lot.quantity * lot.avg_cost / 3.0,
			})
			to_remove.append(item_id)
	for item_id in to_remove:
		lots.erase(item_id)
	return expired_summary

## Các mặt hàng còn đúng số lượt cho trước là hết hạn.
func get_items_expiring_in(turns: int, current_turn: int) -> Array:
	return lots.keys().filter(func(id): return lots[id].expiry_turn >= 0 and lots[id].expiry_turn - current_turn == turns)

## Chi phí nâng cấp kho lần tiếp theo, hoặc -1 nếu đã đạt tối đa.
func get_next_upgrade_cost() -> int:
	if capacity >= MAX_CAPACITY:
		return -1
	if upgrade_count == 0:
		return FIRST_UPGRADE_COST
	return int(round(FIRST_UPGRADE_COST * pow(UPGRADE_COST_MULTIPLIER, upgrade_count)))

## Trả về true nếu nâng cấp thành công.
func upgrade(available_cent: int) -> bool:
	var cost := get_next_upgrade_cost()
	if cost == -1 or available_cent < cost:
		return false
	capacity = min(capacity + SLOT_STEP, MAX_CAPACITY)
	upgrade_count += 1
	return true

func to_dict() -> Dictionary:
	var lots_dict := {}
	for item_id in lots.keys():
		lots_dict[item_id] = lots[item_id].to_dict()
	return {
		"capacity": capacity,
		"upgrade_count": upgrade_count,
		"lots": lots_dict,
	}

static func from_dict(d: Dictionary) -> Warehouse:
	var wh := Warehouse.new()
	wh.capacity = d["capacity"]
	wh.upgrade_count = d["upgrade_count"]
	for item_id in d["lots"].keys():
		wh.lots[item_id] = InventoryLot.from_dict(d["lots"][item_id])
	return wh
