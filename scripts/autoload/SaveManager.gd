extends Node
## Autoload: lưu/tải toàn bộ GameData ra file JSON.
## Lưu thủ công theo yêu cầu người chơi bấm nút Save — không auto-save,
## để tránh phải xử lý các trạng thái dở dang giữa lúc timer tàu đang chạy.

const SAVE_VERSION := 1

func _get_account_manager() -> Node:
	return get_tree().root.get_node_or_null("AccountManager")

func _get_save_path() -> String:
	var account_manager := _get_account_manager()
	if account_manager == null or not account_manager.call("is_logged_in"):
		return ""
	return account_manager.call("get_save_path")

func save_game() -> bool:
	var save_path := _get_save_path()
	if save_path == "":
		return false
	var data := {
		"save_version": SAVE_VERSION,
		"cent": GameData.cent,
		"current_turn": GameData.current_turn,
		"house_level": GameData.house_level,
		"warehouse": GameData.warehouse.to_dict(),
		"reputation": GameData.reputation.to_dict(),
		"dock": GameData.dock.to_dict(),
		"hidden_lands": GameData.hidden_lands.map(func(l): return l.to_dict()),
		"forecasts": ForecastManager.to_dict(),
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Không thể mở file để lưu game.")
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return true

func has_save() -> bool:
	var save_path := _get_save_path()
	return save_path != "" and FileAccess.file_exists(save_path)

func load_game() -> bool:
	var save_path := _get_save_path()
	if save_path == "" or not has_save():
		return false
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		push_error("Không thể mở file save để đọc.")
		return false
	var content := file.get_as_text()
	file.close()

	var parsed_variant: Variant = JSON.parse_string(content)
	if parsed_variant == null or not (parsed_variant is Dictionary):
		push_error("File save bị lỗi định dạng JSON.")
		return false
	var parsed: Dictionary = parsed_variant
	var required_keys := ["cent", "current_turn", "warehouse", "reputation", "dock", "hidden_lands"]
	for key in required_keys:
		if not parsed.has(key):
			push_error("File save thiếu trường bắt buộc: %s" % key)
			return false

	GameData.cent = parsed["cent"]
	GameData.cent_changed.emit(GameData.cent)
	GameData.current_turn = parsed["current_turn"]
	GameData.house_level = parsed.get("house_level", 1)
	GameData.warehouse = Warehouse.from_dict(parsed["warehouse"])
	GameData.reputation = ReputationManager.from_dict(parsed["reputation"])
	GameData.dock = DockManager.from_dict(parsed["dock"])
	GameData.hidden_lands.clear()
	for land_dict in parsed["hidden_lands"]:
		GameData.hidden_lands.append(HiddenLand.from_dict(land_dict))
	ForecastManager.from_dict(parsed.get("forecasts", {}))
	return true
