class_name DockManager
extends RefCounted

const DOCK_2_COST := 50000
const DOCK_3_COST := 150000
const DOCK_TIMES := {1: 30.0, 2: 55.0, 3: 70.0} # level -> giây neo đậu
const SLAVE_SHIP_CHANCE := 0.10 # ~10% mỗi lượt ở bến số 2
const SLAVE_SHIP_GUARANTEE_WINDOW := 15 # đảm bảo tối thiểu 1 chuyến / 15 lượt

var level: int = 1
var _turns_since_last_slave_ship: int = 0 # thực tế đếm số wave có bến số 2

func get_dock_time() -> float:
	return DOCK_TIMES.get(level, 30.0)

func get_ship_count_per_wave() -> int:
	return level # level 1 -> 1 tàu, level 2 -> 2 tàu, level 3 -> 3 tàu

func get_next_dock_cost() -> int:
	if level == 1:
		return DOCK_2_COST
	elif level == 2:
		return DOCK_3_COST
	return -1 # đã tối đa

func upgrade(available_cent: int) -> bool:
	var cost := get_next_dock_cost()
	if cost == -1 or available_cent < cost:
		return false
	level += 1
	return true

## Gọi đúng một lần cho mỗi wave để xác định liệu wave này (tại bến số 2)
## có phải tàu nô lệ hay không.
## Chỉ có ý nghĩa khi level >= 2.
func roll_slave_ship() -> bool:
	if level < 2:
		return false
	_turns_since_last_slave_ship += 1
	var forced: bool = _turns_since_last_slave_ship >= SLAVE_SHIP_GUARANTEE_WINDOW
	var rolled: bool = randf() < SLAVE_SHIP_CHANCE
	if forced or rolled:
		_turns_since_last_slave_ship = 0
		return true
	return false

func to_dict() -> Dictionary:
	return {"level": level, "turns_since_last_slave_ship": _turns_since_last_slave_ship}

static func from_dict(d: Dictionary) -> DockManager:
	var dm := DockManager.new()
	dm.level = d["level"]
	dm._turns_since_last_slave_ship = d["turns_since_last_slave_ship"]
	return dm
