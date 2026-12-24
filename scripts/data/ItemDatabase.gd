extends Node
## Autoload: bảng dữ liệu tĩnh cho toàn bộ mặt hàng trong game.
## Mỗi mặt hàng có: id, tên hiển thị, giá trần (cent), hạn sử dụng (số lượt tàu).

class ItemDef:
	var id: String
	var display_name: String
	var base_price: int
	var expiry_turns: int # -1 nghĩa là không áp dụng hạn sử dụng (vd: nô lệ)
	var sellable: bool

	func _init(p_id: String, p_name: String, p_price: int, p_expiry: int, p_sellable: bool = true) -> void:
		id = p_id
		display_name = p_name
		base_price = p_price
		expiry_turns = p_expiry
		sellable = p_sellable

var items: Dictionary = {} # id -> ItemDef

func _ready() -> void:
	_register("salt", "Muối", 100, 18)
	_register("sugar", "Đường", 110, 6)
	_register("rice", "Lúa", 160, 8)
	_register("tobacco", "Thuốc lá", 220, 11)
	_register("cotton", "Bông", 200, 12)
	_register("coal", "Than", 250, 17)
	_register("wood", "Gỗ", 280, 16)
	_register("coffee", "Cà phê", 320, 9)
	_register("tea", "Trà", 450, 10)
	_register("glassware", "Đồ thủy tinh", 550, 15)
	_register("spice", "Gia vị", 650, 10)
	_register("medicine", "Dược liệu", 700, 9)
	_register("gunpowder", "Thuốc súng", 800, 12)
	_register("wine", "Rượu", 1000, 11)
	_register("silk", "Lụa", 1100, 12)
	_register("clock", "Đồng hồ cơ", 1350, 13)
	_register("silver", "Bạc", 1500, 13)
	_register("weapon", "Vũ khí", 1750, 14)
	_register("jewelry", "Trang sức", 2500, 17)
	_register("gold", "Vàng", 3000, 18)
	_register("slave", "Nô lệ", 10000, -1, false) # đặc biệt: không bán lại được, không hết hạn theo cách thông thường

func _register(id: String, name_: String, price: int, expiry: int, sellable: bool = true) -> void:
	items[id] = ItemDef.new(id, name_, price, expiry, sellable)

func get_item(id: String) -> ItemDef:
	return items.get(id, null)

func get_all_ids() -> Array:
	return items.keys()

func get_items_above_price(min_price: int) -> Array:
	var result: Array = []
	for id in items.keys():
		if items[id].base_price >= min_price:
			result.append(id)
	return result
