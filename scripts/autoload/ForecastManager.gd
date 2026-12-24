extends Node
## Autoload: quản lý câu dự báo đang áp dụng cho mỗi vùng.
## Mỗi vùng luôn có đúng 1 dự báo đang hiện hành; dự báo chỉ đổi sang câu khác
## sau khi tàu của vùng đó đã ghé bến và rời đi (gọi reset_forecast).

var active_forecasts: Dictionary = {} # region_id -> ForecastTemplate
var active_global_forecast = null

func _ready() -> void:
	generate_all()

## Tạo tin mới cho mọi vùng và đồng bộ sang GameData (mở game, ván mới).
func generate_all() -> void:
	for region_id in RegionDatabase.get_all_ids():
		_generate_new_forecast(region_id)
	_generate_global_forecast()
	_sync_global_to_game_data()

func _generate_new_forecast(region_id: String) -> void:
	var template = ForecastDatabase.get_random_template(region_id)
	active_forecasts[region_id] = template
	_sync_to_game_data(region_id)

func _generate_global_forecast() -> void:
	active_global_forecast = ForecastDatabase.get_random_global_template()

func _sync_global_to_game_data() -> void:
	var shortages: Dictionary = {}
	if active_global_forecast != null:
		for item_id in active_global_forecast.affected_items:
			shortages[item_id] = true
	GameData.global_shortages = shortages

func _sync_to_game_data(region_id: String) -> void:
	var template = active_forecasts.get(region_id, null)
	var shortages: Dictionary = {}
	if template != null:
		for item_id in template.affected_items:
			shortages[item_id] = true
	GameData.regional_shortages[region_id] = shortages

## Gọi khi tàu của region_id vừa rời bến — đổi sang một câu dự báo khác cho vùng đó.
func reset_forecast(region_id: String) -> void:
	_generate_new_forecast(region_id)

func reset_global_forecast() -> void:
	_generate_global_forecast()
	_sync_global_to_game_data()

func get_forecast_text(region_id: String) -> String:
	var template = active_forecasts.get(region_id, null)
	if template == null:
		return "(chưa có tin tức gì từ vùng này)"
	return template.text

func get_global_forecast_text() -> String:
	if active_global_forecast == null:
		return "(chưa có tin tức toàn cầu)"
	return active_global_forecast.text

func get_global_shortages() -> Dictionary:
	return GameData.global_shortages

func to_dict() -> Dictionary:
	var result: Dictionary = {}
	for region_id in active_forecasts.keys():
		var template = active_forecasts[region_id]
		result[region_id] = _get_template_index(region_id, template)
	result["global"] = _get_global_template_index(active_global_forecast)
	return result

func from_dict(data: Dictionary) -> void:
	for region_id in RegionDatabase.get_all_ids():
		var index: int = data.get(region_id, -1)
		var pool: Array = ForecastDatabase.templates_by_region.get(region_id, [])
		if index >= 0 and index < pool.size():
			active_forecasts[region_id] = pool[index]
		else:
			_generate_new_forecast(region_id)
		_sync_to_game_data(region_id)

	var global_index: int = data.get("global", -1)
	var global_pool: Array = ForecastDatabase.global_templates
	if global_index >= 0 and global_index < global_pool.size():
		active_global_forecast = global_pool[global_index]
	else:
		_generate_global_forecast()
	_sync_global_to_game_data()

func _get_template_index(region_id: String, template) -> int:
	var pool: Array = ForecastDatabase.templates_by_region.get(region_id, [])
	for i in range(pool.size()):
		if pool[i] == template:
			return i
	return -1

func _get_global_template_index(template) -> int:
	for i in range(ForecastDatabase.global_templates.size()):
		if ForecastDatabase.global_templates[i] == template:
			return i
	return -1
