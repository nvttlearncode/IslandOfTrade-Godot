class_name ReputationManager
extends RefCounted

const MIN_REP := 0
const MAX_REP := 10
const BUY_BACK_COST := 20000 # chi phí mua lại uy tín từ mức 0 lên mức 1

var reputation: int = MAX_REP
var _consecutive_trades: int = 0 # đếm số lượt tàu liên tiếp có giao dịch, dùng để tăng lại điểm

## Gọi khi một tàu rời bến. had_transaction: có giao dịch với tàu đó hay không.
func on_ship_departed(had_transaction: bool) -> void:
	if not had_transaction:
		reputation = max(MIN_REP, reputation - 1)
		_consecutive_trades = 0
	else:
		_consecutive_trades += 1
		if _consecutive_trades >= 2:
			reputation = min(MAX_REP, reputation + 1)
			_consecutive_trades = 0

## Trả về thời gian chờ (giây) trước khi tàu tiếp theo xuất hiện, dựa trên điểm uy tín hiện tại.
func get_wait_time_seconds() -> float:
	match reputation:
		9, 10:
			return 5.0
		7, 8:
			return 10.0
		5, 6:
			return 15.0
		3, 4:
			return 20.0
		2:
			return 25.0
		1:
			return 30.0
		0:
			return 45.0
		_:
			return 5.0

func can_buy_back() -> bool:
	return reputation == MIN_REP

func buy_back(available_cent: int) -> bool:
	if not can_buy_back() or available_cent < BUY_BACK_COST:
		return false
	reputation = 1
	return true

func to_dict() -> Dictionary:
	return {"reputation": reputation, "consecutive_trades": _consecutive_trades}

static func from_dict(d: Dictionary) -> ReputationManager:
	var rm := ReputationManager.new()
	rm.reputation = d["reputation"]
	rm._consecutive_trades = d["consecutive_trades"]
	return rm
