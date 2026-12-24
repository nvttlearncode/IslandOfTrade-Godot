class_name HiddenLand
extends RefCounted

const TOTAL_LANDS := 10
const FIRST_LAND_COST := 10000

# Mặt hàng có thể trồng/chế biến, kèm chu kỳ (số lượt) và sản lượng/chu kỳ ở mức 1 bến.
const PRODUCTION_TABLE := {
	"rice": {"cycle": 3, "yield": 2},
	"cotton": {"cycle": 3, "yield": 2},
	"tobacco": {"cycle": 3, "yield": 2},
	"coffee": {"cycle": 4, "yield": 2},
	"glassware": {"cycle": 4, "yield": 1},
	"medicine": {"cycle": 4, "yield": 1},
	"wine": {"cycle": 5, "yield": 1},
	"clock": {"cycle": 6, "yield": 1},
	"jewelry": {"cycle": 6, "yield": 1},
}

var index: int # 0-9
var is_unlocked: bool = false
var assigned_item: String = ""
var turns_since_last_harvest: int = 0
var required_slave_count: int = 0

func _init(p_index: int) -> void:
	index = p_index
	required_slave_count = randi_range(1, 2)

static func get_unlock_cost(land_index: int) -> int:
	# vùng đất index 0 -> 10000, mỗi vùng sau gấp đôi
	return FIRST_LAND_COST * (1 << land_index)

static func get_required_slaves() -> int:
	return randi_range(1, 2)

func assign_production(item_id: String) -> bool:
	if not PRODUCTION_TABLE.has(item_id):
		return false
	assigned_item = item_id
	turns_since_last_harvest = 0
	return true

func get_yield(dock_level: int, house_level: int) -> int:
	if assigned_item == "":
		return 0
	return PRODUCTION_TABLE[assigned_item]["yield"] * dock_level * house_level

func get_turns_until_harvest() -> int:
	if assigned_item == "":
		return -1
	return PRODUCTION_TABLE[assigned_item]["cycle"] - turns_since_last_harvest

## Gọi mỗi lượt tàu. dock_level dùng để scale sản lượng (theo ví dụ: 3 bến x3 sản lượng lúa).
## Trả về số lượng thu hoạch được (0 nếu chưa đến chu kỳ).
func process_turn(dock_level: int) -> int:
	if assigned_item == "" or not is_unlocked:
		return 0
	turns_since_last_harvest += 1
	var info: Dictionary = PRODUCTION_TABLE[assigned_item]
	if turns_since_last_harvest >= info["cycle"]:
		turns_since_last_harvest = 0
		return get_yield(dock_level, GameData.house_level)
	return 0

func to_dict() -> Dictionary:
	return {
		"index": index,
		"is_unlocked": is_unlocked,
		"assigned_item": assigned_item,
		"turns_since_last_harvest": turns_since_last_harvest,
		"required_slave_count": required_slave_count,
	}

static func from_dict(d: Dictionary) -> HiddenLand:
	var land := HiddenLand.new(d["index"])
	land.is_unlocked = d["is_unlocked"]
	land.assigned_item = d["assigned_item"]
	land.turns_since_last_harvest = d["turns_since_last_harvest"]
	land.required_slave_count = d.get("required_slave_count", randi_range(1, 2))
	return land
