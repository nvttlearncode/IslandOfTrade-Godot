class_name InventoryLot
extends RefCounted
## Một lô hàng trong kho: gộp tất cả các lần mua của cùng 1 mặt hàng.
## Hạn sử dụng tính từ lượt mua ĐẦU TIÊN, không reset khi mua thêm.
## Giá vốn là trung bình cộng đơn giản của các lần mua (không theo trọng số số lượng).

var item_id: String
var quantity: int = 0
var avg_cost: float = 0.0
var _purchase_prices: Array = [] # lưu lại từng giá mua để tính trung bình đơn giản
var first_purchase_turn: int = -1
var expiry_turn: int = -1 # lượt mà lô hàng này sẽ hết hạn (-1 = không áp dụng)

func _init(p_item_id: String) -> void:
	item_id = p_item_id

## Thêm hàng mới mua vào lô. current_turn là lượt hiện tại của game.
func add_purchase(qty: int, unit_price: float, current_turn: int, expiry_turns: int) -> void:
	quantity += qty
	_purchase_prices.append(unit_price)
	var sum := 0.0
	for p in _purchase_prices:
		sum += p
	avg_cost = sum / _purchase_prices.size()

	if first_purchase_turn == -1:
		first_purchase_turn = current_turn
		if expiry_turns >= 0:
			expiry_turn = current_turn + expiry_turns
		else:
			expiry_turn = -1

func is_expired(current_turn: int) -> bool:
	if expiry_turn == -1:
		return false
	return current_turn >= expiry_turn

## Trả về true nếu lô hàng hết sạch sau khi trừ.
func remove_quantity(qty: int) -> bool:
	quantity -= qty
	if quantity <= 0:
		quantity = 0
		return true
	return false

func to_dict() -> Dictionary:
	return {
		"item_id": item_id,
		"quantity": quantity,
		"avg_cost": avg_cost,
		"purchase_prices": _purchase_prices,
		"first_purchase_turn": first_purchase_turn,
		"expiry_turn": expiry_turn,
	}

static func from_dict(d: Dictionary) -> InventoryLot:
	var lot := InventoryLot.new(d["item_id"])
	lot.quantity = d["quantity"]
	lot.avg_cost = d["avg_cost"]
	lot._purchase_prices = d["purchase_prices"]
	lot.first_purchase_turn = d["first_purchase_turn"]
	lot.expiry_turn = d["expiry_turn"]
	return lot
