extends Node
## Autoload: trạng thái toàn cục của ván chơi hiện tại.
## UI và các hệ thống khác đọc/ghi trạng thái qua đây, không tự giữ state riêng.

var cent: int = 0
var current_turn: int = 0

const HOUSE_BASE_COST := 30000
const HOUSE_COST_MULTIPLIER := 1.5
const HOUSE_MAX_LEVEL := 5

var house_level: int = 1
var warehouse: Warehouse = Warehouse.new()
var reputation: ReputationManager = ReputationManager.new()
var dock: DockManager = DockManager.new()
var hidden_lands: Array[HiddenLand] = []

var active_ships: Array = [] # Array[Ship] — các tàu đang neo ở bến hiện tại
var regional_shortages: Dictionary = {} # region_id -> {item_id: true} — dữ liệu dự báo mùa vụ hiện tại
var global_shortages: Dictionary = {} # item_id -> true — tác động từ tin toàn cầu hiện tại

signal cent_changed(new_amount: int)
signal turn_advanced(new_turn: int)
signal item_expired(item_id: String, quantity: int, refund: int)
signal production_harvested(item_id: String, quantity: int)
signal production_blocked(item_id: String, quantity: int)

func _ready() -> void:
	reset_new_game()

func add_cent(amount: int) -> void:
	cent += amount
	cent_changed.emit(cent)

func get_house_upgrade_cost() -> int:
	if house_level >= HOUSE_MAX_LEVEL:
		return -1
	return int(round(HOUSE_BASE_COST * pow(HOUSE_COST_MULTIPLIER, house_level - 1)))

func upgrade_house(available_cent: int) -> bool:
	var cost := get_house_upgrade_cost()
	if cost == -1 or available_cent < cost:
		return false
	house_level += 1
	return true

## Trả về false nếu không đủ tiền.
func spend_cent(amount: int) -> bool:
	if cent < amount:
		return false
	cent -= amount
	cent_changed.emit(cent)
	return true

func advance_turn() -> void:
	current_turn += 1
	var expired := warehouse.process_turn_expiry(current_turn)
	for entry in expired:
		add_cent(int(round(entry["refund"])))
		item_expired.emit(entry["item_id"], entry["quantity"], int(round(entry["refund"])))
	for land in hidden_lands:
		var harvested: int = land.process_turn(dock.level)
		if harvested > 0:
			var free_space: int = max(0, warehouse.get_free_space())
			var storable: int = min(harvested, free_space)
			if storable > 0:
				var item_def = ItemDatabase.get_item(land.assigned_item)
				var production_cost: float = item_def.base_price if item_def != null else 0.0
				if warehouse.add_item(land.assigned_item, storable, production_cost, current_turn):
					production_harvested.emit(land.assigned_item, storable)
				else:
					storable = 0
			var blocked: int = harvested - storable
			if blocked > 0:
				production_blocked.emit(land.assigned_item, blocked)
	turn_advanced.emit(current_turn)

func reset_new_game() -> void:
	cent = 20000
	current_turn = 0
	house_level = 1
	warehouse = Warehouse.new()
	reputation = ReputationManager.new()
	dock = DockManager.new()
	hidden_lands.clear()
	for i in range(HiddenLand.TOTAL_LANDS):
		hidden_lands.append(HiddenLand.new(i))
	active_ships.clear()
	regional_shortages.clear()
	global_shortages.clear()
