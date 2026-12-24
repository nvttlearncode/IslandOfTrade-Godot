extends Node
## Chạy: godot --headless res://tests/TestRunner.tscn
## Mỗi hàm test_* chạy với một ván mới; thoát với mã 1 nếu có kiểm tra nào sai.

# Dài hơn 20 ký tự nên không thể trùng với tài khoản người chơi đăng ký.
const USERNAME := "test_runner_khong_phai_nguoi_choi"

var main: Control
var failures := 0
var checks := 0

func _ready() -> void:
	AccountManager.current_username = USERNAME
	var save_path := ProjectSettings.globalize_path(AccountManager.get_save_path())
	for method in get_method_list():
		if not method["name"].begins_with("test_"):
			continue
		DirAccess.remove_absolute(save_path)
		main = load("res://scenes/Main.tscn").instantiate()
		add_child(main)
		main._enter_authenticated_game()
		var before := failures
		await call(method["name"])
		print("%s %s" % ["ok  " if failures == before else "FAIL", method["name"]])
		main.free()
	DirAccess.remove_absolute(save_path)
	print("%d kiểm tra, %d lỗi" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("  sai: " + message)

func has_toast(part: String) -> bool:
	return main.toasts.get_texts().any(func(t): return t.contains(part))

func find_buttons(root: Node, text: String) -> Array:
	return root.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(text) and not _is_dying(b))

func _is_dying(node: Node) -> bool:
	while node != null:
		if node.is_queued_for_deletion():
			return true
		node = node.get_parent()
	return false

func depart_all_ships() -> void:
	for i in main._dock_slots.size():
		main._on_dock_timer_timeout(i)

func test_new_game_news_affects_prices() -> void:
	for region_id in RegionDatabase.get_all_ids():
		var expected: Array = ForecastManager.active_forecasts[region_id].affected_items
		check(GameData.regional_shortages.get(region_id, {}).keys() == expected, "tin %s chưa tác động tới giá" % region_id)

func test_island_shows_ten_lands_and_unlocks() -> void:
	main._show_panel("hidden_lands")
	check(find_buttons(main.hidden_lands_panel, "Mở khóa").size() == 10, "phải có 10 ô đất khóa")
	GameData.cent = 9000
	find_buttons(main.hidden_lands_panel, "Mở khóa")[0].pressed.emit()
	check(has_toast("còn thiếu 1000 cent"), "phải báo số tiền còn thiếu")
	GameData.cent = 10000
	find_buttons(main.hidden_lands_panel, "Mở khóa")[0].pressed.emit()
	check(has_toast("nô lệ để mở"), "phải báo thiếu nhân công")
	check(not GameData.hidden_lands[0].is_unlocked and GameData.cent == 10000, "mở hụt không được trừ tiền")
	GameData.warehouse.add_item("slave", 2, 10000, 0)
	find_buttons(main.hidden_lands_panel, "Mở khóa")[0].pressed.emit()
	check(GameData.hidden_lands[0].is_unlocked and GameData.cent == 0, "đủ điều kiện thì phải mở được")
	check(GameData.warehouse.get_quantity("slave") == 2 - GameData.hidden_lands[0].required_slave_count, "nhân công phải ở lại vùng đất")

func test_island_choose_production() -> void:
	var land := GameData.hidden_lands[0]
	land.is_unlocked = true
	main._show_panel("hidden_lands")
	var option: OptionButton = find_buttons(main.hidden_lands_panel, "Chọn hàng")[0]
	check(option.selected == 0, "đất trống không được hiện sẵn mặt hàng")
	option.item_selected.emit(1)
	check(land.assigned_item == "rice", "chọn mục đầu tiên phải ra lúa")
	GameData.advance_turn()
	check(land.get_turns_until_harvest() == 2, "còn 2 lượt tới khi thu hoạch")
	main._assign_land(land, "rice")
	check(land.get_turns_until_harvest() == 2, "chọn lại hàng cũ không được mất tiến độ")
	GameData.advance_turn()
	GameData.advance_turn()
	check(GameData.warehouse.get_quantity("rice") == land.get_yield(1, 1), "thu hoạch phải vào kho")

func test_all_lands_completed() -> void:
	for land in GameData.hidden_lands.slice(1):
		land.is_unlocked = true
	GameData.cent = 10000
	GameData.warehouse.add_item("slave", 2, 10000, 0)
	main._unlock_hidden_land(0)
	check(has_toast("Chúc mừng"), "mở đủ 10 vùng phải có lời chúc mừng")

func test_warehouse_upgrade() -> void:
	main._show_panel("warehouse")
	find_buttons(main.warehouse_panel, "Mở rộng")[0].pressed.emit()
	check(GameData.warehouse.capacity == 100 and has_toast("Không đủ tiền"), "thiếu tiền không được mở rộng kho")
	GameData.cent = 40000
	find_buttons(main.warehouse_panel, "Mở rộng")[0].pressed.emit()
	check(GameData.warehouse.capacity == 125 and GameData.cent == 0, "mở rộng kho giá 40000")
	check(find_buttons(main.warehouse_panel, "Mở rộng +25 ô (48000").size() == 1, "giá lần sau phải tăng 20%")

func test_upgrade_panel() -> void:
	GameData.cent = 50000 + 40000 + 30000
	main._show_panel("upgrades")
	for i in 3:
		find_buttons(main.upgrades_panel, "Nâng cấp (")[i].pressed.emit()
	check(GameData.dock.level == 2 and GameData.warehouse.capacity == 125 and GameData.house_level == 2, "ba nút phải nâng đúng ba hạng mục")
	check(GameData.cent == 0, "trừ đúng tổng chi phí")
	check(main._dock_slots.size() == 2 and main._dock_slots[1]["ship"] != null, "đang có tàu thì bến mới nhận tàu ngay")
	check(main._dock_slots[1]["timer"].paused, "tàu mới phải dừng giờ khi bảng còn mở")

func test_dock_upgrade_between_waves() -> void:
	depart_all_ships()
	GameData.cent = 50000
	main._upgrade_dock()
	check(main._dock_slots[1]["ship"] == null, "bến mới phải chờ đợt tàu kế tiếp")
	main._spawn_ships_wave()
	check(main._dock_slots.all(func(s): return s["ship"] != null), "đợt kế tiếp phải lấp cả hai bến")
	check(GameData.current_turn == 1, "chỉ tính một lượt")

func test_max_level_hides_upgrade() -> void:
	GameData.dock.level = 3
	GameData.house_level = GameData.HOUSE_MAX_LEVEL
	GameData.warehouse.capacity = Warehouse.MAX_CAPACITY
	main._show_panel("upgrades")
	check(find_buttons(main.upgrades_panel, "Nâng cấp (").is_empty(), "cấp tối đa không còn nút nâng cấp")
	main._show_panel("warehouse")
	check(find_buttons(main.warehouse_panel, "Mở rộng").is_empty(), "kho tối đa không còn nút mở rộng")

func test_captain_lines_match_ship() -> void:
	for i in 600:
		var region_id: String = RegionDatabase.get_all_ids()[i % 6]
		var ship := Ship.new(region_id)
		ship.generate_offers(GameData.regional_shortages[region_id], GameData.global_shortages)
		var line := CaptainDialogue.line_for(ship)
		check(line != "" and not line.contains("%s"), "lời thoại lỗi: " + line)
		var needed: Array = ship.offers.keys().filter(func(id): return ship.offers[id]["abnormal"])
		if needed.is_empty():
			check(ship.offers.keys().any(func(id): return line.to_lower().contains(ItemDatabase.get_item(id).display_name.to_lower())), "nhắc hàng không có trên tàu: " + line)
		else:
			check(needed.any(func(id): return line.contains(CaptainDialogue.get_category(id))), "không khớp hàng đang thiếu: " + line)
	for item_id in ItemDatabase.get_all_ids():
		check(item_id == "slave" or CaptainDialogue.get_category(item_id) != "", "%s chưa có nhóm hàng" % item_id)

func test_captain_line_on_dock() -> void:
	var slot: Dictionary = main._dock_slots[0]
	check(slot["captain_label"].text.contains(slot["ship"].captain_line), "bến phải hiện lời thuyền trưởng")
	depart_all_ships()
	check(slot["captain_label"].text == "", "tàu rời thì lời thoại phải mất")

func test_trade_errors() -> void:
	main._toggle_market(0)
	var item_id: String = main._market_ship.offers.keys()[0]
	main._confirm_buy(item_id, 0, 1)
	check(has_toast("chọn số lượng"), "mua 0 phải nhắc chọn số lượng")
	GameData.cent = 0
	main._confirm_buy(item_id, 1, 500)
	check(has_toast("còn thiếu 500 cent"), "phải báo thiếu 500")
	GameData.cent = 1000
	GameData.warehouse.add_item("salt", 100, 1, 0)
	main._confirm_buy(item_id, 1, 500)
	check(has_toast("còn trống 0 ô"), "phải báo kho đầy")
	check(GameData.cent == 1000, "mua hụt không được trừ tiền")

func test_expiry_warning() -> void:
	GameData.warehouse.add_item("sugar", 1, 100, 0)
	for i in 3:
		GameData.advance_turn()
	check(not has_toast("Sắp hết hạn"), "chưa tới lúc cảnh báo")
	GameData.advance_turn()
	check(has_toast("Sắp hết hạn sau 2 lượt: Đường"), "phải cảnh báo trước 2 lượt")

func test_toasts_stack_and_expire() -> void:
	for i in 6:
		main._show_message("tin %d" % i)
	check(main.toasts.get_texts() == ["tin 2", "tin 3", "tin 4", "tin 5"], "chỉ giữ 4 thông báo mới nhất")
	await get_tree().create_timer(2.0).timeout
	main._show_message("tin muộn")
	await get_tree().create_timer(1.8).timeout
	check(main.toasts.get_texts() == ["tin muộn"], "thông báo cũ hết giờ không được xóa thông báo mới")

func test_audio_without_files() -> void:
	check(AudioManager.find_stream("khong_co_file") == null, "thiếu file phải trả về null")
	for play in [AudioManager.play_click, AudioManager.play_confirm, AudioManager.play_error, AudioManager.play_horn, AudioManager.play_unlock]:
		var before: int = AudioManager.fx_buffer.size()
		play.call()
		check(AudioManager.fx_buffer.size() > before, "thiếu file phải dùng âm thanh tổng hợp")

func test_save_and_load() -> void:
	GameData.cent = 777
	GameData.hidden_lands[3].is_unlocked = true
	GameData.hidden_lands[3].assign_production("wine")
	main._save_game()
	GameData.reset_new_game()
	main._load_game()
	check(GameData.cent == 777 and GameData.hidden_lands[3].assigned_item == "wine", "tải lại phải đúng trạng thái đã lưu")
	var file := FileAccess.open(AccountManager.get_save_path(), FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	main._load_game()
	check(has_toast("File save bị lỗi") and GameData.cent == 777, "save hỏng phải báo lỗi và giữ ván hiện tại")
