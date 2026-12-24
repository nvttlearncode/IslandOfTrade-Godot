extends Control
## Màn hình bến tàu: hiển thị các chỗ neo (theo level DockManager), đếm giờ tàu,
## cho phép mở gian hàng để mua/bán khi nhấn vào tàu đang neo.

const COIN_ICON := "¤" # ký hiệu trung tính, không phụ thuộc font emoji của thiết bị
const ICON_MAX_WIDTH := 20 # giới hạn icon nút bấm để không bị to đè lên chữ
const SHIP_TEXTURE_PATH := "res://assets/ships/ship_merchant_day.png"
const PARCHMENT_PATH := "res://assets/paper/parchment.png"
const WAREHOUSE_ART_PATH := "res://assets/buildings/warehouse.png"
const LOGIN_BACKGROUND_PATH := "res://assets/backgrounds/loading_login_bg.png"
const ITEM_ICON_DIR := "res://assets/items/"
const BACKGROUND_PATH := "res://assets/backgrounds/trading_port_day_bg.png"
const NAVY_LIGHT := Color(0.08, 0.14, 0.20, 0.96)
const WOOD := Color(0.20, 0.12, 0.07, 0.96)
const BRASS := Color(0.78, 0.58, 0.25, 1.0)
const PARCHMENT_TEXT := Color(0.25, 0.15, 0.05, 1.0)
const UI_TEXT := Color(0.93, 0.88, 0.75, 1.0)
const HOUSE_ICON_PATHS := {
	1: "res://assets/buildings/house_tier1.png",
	2: "res://assets/buildings/house_tier1.png",
	3: "res://assets/buildings/house_tier2.png",
	4: "res://assets/buildings/house_tier2.png",
	5: "res://assets/buildings/house_tier3.png",
}
const LAND_ICON_PATHS := {
	"locked": "res://assets/land/land_locked.png",
	"empty": "res://assets/land/land_empty.png",
	"growing": "res://assets/land/land_growing.png",
}
# Ảnh đất và nhà dính viền của ảnh bên cạnh, chỉ lấy phần có hình chính.
const LAND_ART_REGION := Rect2(0, 255, 492, 520)
const HOUSE_ART_REGIONS := {
	"res://assets/buildings/house_tier1.png": Rect2(16, 380, 448, 436),
	"res://assets/buildings/house_tier2.png": Rect2(0, 180, 530, 635),
	"res://assets/buildings/house_tier3.png": Rect2(0, 62, 576, 758),
}
var _parchment_theme: Theme = null
var _house_icons: Dictionary = {}
var _land_icons: Dictionary = {}
var _warehouse_art: Texture2D = null
var _item_icons: Dictionary = {}
var _water_glints: Array[ColorRect] = []
# Mỗi vùng 1 màu tint riêng để phân biệt tàu dù dùng chung 1 ảnh gốc.
const REGION_TINTS := {
	"china": Color(1.0, 0.85, 0.6),
	"arabia": Color(0.9, 0.75, 0.5),
	"africa": Color(0.85, 0.6, 0.4),
	"europe": Color(0.7, 0.8, 1.0),
	"america": Color(0.75, 1.0, 0.75),
	"india": Color(1.0, 0.7, 0.85),
}
var _ship_texture: Texture2D = null
const ICON_PATHS := {
	"warehouse": "res://assets/icon_warehouse.svg",
	"hidden_lands": "res://assets/icon_house.svg",
	"upgrades": "res://assets/icon_upgrade.svg",
	"save": "res://assets/icon_save.svg",
	"load": "res://assets/icon_load.svg",
	"forecast": "res://assets/icon_plan.svg",
}

var _icons: Dictionary = {}
var _dock_slots: Array = []   # Array[Dictionary] — 1 phần tử / 1 chỗ neo
var _wait_timers: Array[Timer] = []
var _market_ship: Ship = null
var _market_dock_index: int = -1
var _pending_buy_item: String = ""
var _pending_buy_qty: int = 0
var _current_panel: String = ""
var _trade_paused: bool = false
var _authenticated: bool = false
var _login_overlay: Control = null
var _login_username: LineEdit = null
var _login_password: LineEdit = null
var _login_confirm: LineEdit = null
var _login_status: Label = null
const EXPIRY_WARNING_TURNS := 2

# Container gốc xếp dọc toàn bộ khu HUD phía trên (top bar, thông báo, nút tin tức,
# khu bến tàu) — thay cho việc gán position tay từng khối một dễ đè lên nhau.
@onready var hud_container: VBoxContainer = VBoxContainer.new()
@onready var top_bar: HBoxContainer = HBoxContainer.new()
@onready var cent_label: Label = Label.new()
@onready var turn_label: Label = Label.new()
@onready var rep_label: Label = Label.new()
@onready var house_label: Label = Label.new()
@onready var space_label: Label = Label.new()
@onready var warehouse_button: Button = Button.new()
@onready var hidden_lands_button: Button = Button.new()
@onready var upgrades_button: Button = Button.new()
@onready var save_button: Button = Button.new()
@onready var load_button: Button = Button.new()
@onready var forecast_button: Button = Button.new()
@onready var pause_button: Button = Button.new()
@onready var toasts: ToastLayer = ToastLayer.new()
@onready var dock_area: VBoxContainer = VBoxContainer.new()
@onready var dock_scroll: ScrollContainer = ScrollContainer.new()
@onready var warehouse_panel: Panel = Panel.new()
@onready var hidden_lands_panel: Panel = Panel.new()
@onready var upgrades_panel: Panel = Panel.new()
@onready var forecast_panel: Panel = Panel.new()

func _ready() -> void:
	_ensure_account_manager()
	_create_background()
	_load_icons()
	_build_hud_container()
	_build_top_bar()
	add_child(toasts)
	_build_dock_area()
	_build_forecast_panel()
	_build_warehouse_panel()
	_build_hidden_lands_panel()
	_build_upgrades_panel()
	_build_login_overlay()
	_refresh_top_bar()
	GameData.cent_changed.connect(func(_v): _refresh_top_bar())
	GameData.turn_advanced.connect(func(turn):
		_refresh_top_bar()
		_warn_expiring_items(turn)
	)
	GameData.item_expired.connect(func(item_id, qty, refund): _show_message("%d %s đã hết hạn, hoàn %d" % [qty, ItemDatabase.get_item(item_id).display_name, int(round(refund))], Color.YELLOW))
	GameData.production_harvested.connect(func(_item_id, _qty):
		_refresh_top_bar()
		if _current_panel == "warehouse":
			_render_warehouse_panel()
	)
	GameData.production_blocked.connect(func(item_id, qty):
		_show_message("Kho đầy: không thể nhập %d %s từ đất" % [qty, ItemDatabase.get_item(item_id).display_name], Color.YELLOW)
	)

func _ensure_account_manager() -> Node:
	var root := get_tree().root
	var manager := root.get_node_or_null("AccountManager")
	if manager != null:
		return manager
	# Fallback khi editor chưa nạp lại mục autoload mới trong project.godot.
	var manager_script := load("res://scripts/autoload/AccountManager.gd") as Script
	if manager_script == null:
		return null
	manager = Node.new()
	manager.name = "AccountManager"
	manager.set_script(manager_script)
	root.add_child(manager)
	return manager

func _create_background() -> void:
	var ocean_texture: Texture2D = load(BACKGROUND_PATH) as Texture2D
	if ocean_texture != null:
		var bg := TextureRect.new()
		bg.texture = ocean_texture
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.anchor_right = 1.0
		bg.anchor_bottom = 1.0
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
	else:
		# Chưa có ảnh nền -> tạm dùng màu xanh biển thay vì đen, dễ nhìn hơn khi test.
		var bg := ColorRect.new()
		bg.color = Color(0.05, 0.2, 0.35)
		bg.anchor_right = 1.0
		bg.anchor_bottom = 1.0
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)

	# Lớp phủ xanh navy giúp nền mới vẫn đọc được chữ và giữ cảm giác cổ điển.
	var atmosphere := ColorRect.new()
	atmosphere.color = Color(0.01, 0.025, 0.06, 0.08)
	atmosphere.anchor_right = 1.0
	atmosphere.anchor_bottom = 1.0
	atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(atmosphere)
	_create_water_glints()

func _create_water_glints() -> void:
	# Các vệt phản sáng nhỏ chuyển động chậm, tạo cảm giác mặt nước sống động
	# mà không cần shader hoặc hệ thống particle nặng.
	var positions := [
		Vector2(70, 548), Vector2(190, 604), Vector2(330, 522), Vector2(470, 650),
		Vector2(610, 570), Vector2(760, 625), Vector2(900, 540), Vector2(1050, 660),
		Vector2(1180, 585), Vector2(1260, 690),
	]
	for i in range(positions.size()):
		var glint := ColorRect.new()
		glint.color = Color(0.72, 0.83, 0.95, 0.10)
		glint.size = Vector2(42.0 + float((i % 3) * 18), 2.0)
		glint.position = positions[i]
		glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(glint)
		_water_glints.append(glint)
		var drift := create_tween().set_loops()
		drift.tween_property(glint, "position:x", glint.position.x + 42.0, 2.2 + i * 0.08)
		drift.tween_property(glint, "position:x", glint.position.x - 18.0, 2.2 + i * 0.08)

func _load_icons() -> void:
	_ship_texture = load(SHIP_TEXTURE_PATH) as Texture2D
	_warehouse_art = load(WAREHOUSE_ART_PATH) as Texture2D
	for item_id in ItemDatabase.get_all_ids():
		if item_id == "slave":
			continue
		var item_texture := load(ITEM_ICON_DIR + item_id + ".png") as Texture2D
		if item_texture != null:
			_item_icons[item_id] = item_texture

	for tier in HOUSE_ICON_PATHS.keys():
		_house_icons[tier] = _crop_texture(HOUSE_ICON_PATHS[tier], HOUSE_ART_REGIONS[HOUSE_ICON_PATHS[tier]])
	for state in LAND_ICON_PATHS.keys():
		_land_icons[state] = _crop_texture(LAND_ICON_PATHS[state], LAND_ART_REGION)

	var parchment_tex: Texture2D = load(PARCHMENT_PATH) as Texture2D
	if parchment_tex != null:
		var style := StyleBoxTexture.new()
		style.texture = parchment_tex
		style.texture_margin_left = 70
		style.texture_margin_right = 70
		style.texture_margin_top = 70
		style.texture_margin_bottom = 70
		var theme := Theme.new()
		theme.set_stylebox("panel", "Panel", style)
		# Chữ màu nâu sậm để đọc được trên nền giấy da vàng — áp dụng mặc định
		# cho mọi Label con chưa tự set màu riêng.
		theme.set_color("font_color", "Label", Color(0.25, 0.15, 0.05))
		_parchment_theme = theme
	if _parchment_theme == null:
		_parchment_theme = Theme.new()
	_build_ui_theme()
	theme = _parchment_theme

	for key in ICON_PATHS.keys():
		var path: String = ICON_PATHS[key]
		var texture: Texture2D = load(path) as Texture2D
		if texture != null:
			_icons[key] = texture
		else:
			_icons[key] = null

func _crop_texture(path: String, region: Rect2) -> Texture2D:
	var texture := load(path) as Texture2D
	if texture == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	return atlas

func _build_ui_theme() -> void:
	_parchment_theme.set_color("font_color", "Label", PARCHMENT_TEXT)
	_parchment_theme.set_color("font_color", "Button", UI_TEXT)
	_parchment_theme.set_color("font_hover_color", "Button", Color.WHITE)
	_parchment_theme.set_color("font_pressed_color", "Button", Color(1.0, 0.92, 0.68))
	_parchment_theme.set_color("font_disabled_color", "Button", Color(0.55, 0.52, 0.45))
	_parchment_theme.set_stylebox("normal", "Button", _make_flat_style(NAVY_LIGHT, BRASS, 1, 7))
	_parchment_theme.set_stylebox("hover", "Button", _make_flat_style(Color(0.14, 0.22, 0.28, 0.98), Color(0.95, 0.75, 0.36), 2, 7))
	_parchment_theme.set_stylebox("pressed", "Button", _make_flat_style(WOOD, BRASS, 2, 7))
	_parchment_theme.set_stylebox("disabled", "Button", _make_flat_style(Color(0.10, 0.11, 0.12, 0.82), Color(0.24, 0.24, 0.22), 1, 7))
	_parchment_theme.set_stylebox("focus", "Button", _make_flat_style(Color(0.14, 0.22, 0.28, 0.98), BRASS, 2, 7))
	_parchment_theme.set_stylebox("background", "ProgressBar", _make_flat_style(Color(0.03, 0.05, 0.08, 0.82), Color(0.28, 0.22, 0.14), 1, 5))
	_parchment_theme.set_stylebox("fill", "ProgressBar", _make_flat_style(Color(0.68, 0.48, 0.20, 0.92), Color(0.94, 0.76, 0.34), 1, 5))

func _make_flat_style(bg_color: Color, border_color: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	return style

# ---------------------------------------------------------------------------
# XÂY DỰNG GIAO DIỆN
# ---------------------------------------------------------------------------

## Container gốc: mọi khối HUD (top bar, thông báo, nút tin tức, bến tàu) đều
## là con của container này, xếp dọc tự động — không còn cần tính tay vị trí y.
func _build_hud_container() -> void:
	hud_container.position = Vector2(16, 16)
	hud_container.custom_minimum_size = Vector2(1248, 0)
	hud_container.add_theme_constant_override("separation", 8)
	add_child(hud_container)

func _build_top_bar() -> void:
	top_bar.add_theme_constant_override("separation", 10)
	hud_container.add_child(top_bar)

	for lbl in [cent_label, turn_label, rep_label, house_label, space_label]:
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", UI_TEXT)
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		top_bar.add_child(lbl)

	_setup_icon_button(warehouse_button, "Kho", "warehouse")
	warehouse_button.pressed.connect(func(): _show_panel("warehouse"))
	top_bar.add_child(warehouse_button)

	_setup_icon_button(hidden_lands_button, "Đảo", "hidden_lands")
	hidden_lands_button.pressed.connect(func(): _show_panel("hidden_lands"))
	top_bar.add_child(hidden_lands_button)

	_setup_icon_button(upgrades_button, "Nâng cấp", "upgrades")
	upgrades_button.pressed.connect(func(): _show_panel("upgrades"))
	top_bar.add_child(upgrades_button)

	_setup_icon_button(save_button, "Save", "save")
	save_button.pressed.connect(func(): _save_game())
	top_bar.add_child(save_button)

	_setup_icon_button(load_button, "Load", "load")
	load_button.pressed.connect(func(): _load_game())
	top_bar.add_child(load_button)

	_setup_icon_button(forecast_button, "Tin tức", "forecast")
	forecast_button.pressed.connect(_toggle_forecast_panel)
	top_bar.add_child(forecast_button)

	pause_button.text = "Tạm nghỉ"
	pause_button.pressed.connect(_toggle_trade_pause)
	top_bar.add_child(pause_button)

## Gán icon cho nút nhưng giới hạn kích thước để không đè lên chữ xung quanh.
func _setup_icon_button(button: Button, text: String, icon_key: String) -> void:
	button.text = text
	button.icon = _icons.get(icon_key, null)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", ICON_MAX_WIDTH)

func _make_quantity_arrow(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(26, 16)
	button.add_theme_font_size_override("font_size", 10)
	var compact_style := _make_flat_style(NAVY_LIGHT, BRASS, 1, 4)
	compact_style.content_margin_left = 2.0
	compact_style.content_margin_right = 2.0
	compact_style.content_margin_top = 0.0
	compact_style.content_margin_bottom = 0.0
	button.add_theme_stylebox_override("normal", compact_style)
	return button

func _make_art(texture: Texture2D, size: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.custom_minimum_size = size
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return art

func _make_text(text: String, font_size: int = 16) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _make_action_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button

func _make_item_icon(item_id: String, size: Vector2 = Vector2(58, 58)) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = _item_icons.get(item_id, null)
	icon.custom_minimum_size = size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon

func _refresh_top_bar() -> void:
	cent_label.text = "%s %d cent" % [COIN_ICON, GameData.cent]
	turn_label.text = "Lượt: %d" % GameData.current_turn
	rep_label.text = "Uy tín: %d/10" % GameData.reputation.reputation
	house_label.text = "Nhà: cấp %d" % GameData.house_level
	space_label.text = "Kho: %d/%d" % [GameData.warehouse.get_total_quantity(), GameData.warehouse.capacity]
	pause_button.text = "Tiếp tục" if _trade_paused else "Tạm nghỉ"

func _toggle_trade_pause() -> void:
	_trade_paused = not _trade_paused
	_update_timer_pause_state()
	_show_message("Đã tạm nghỉ — thời gian tàu được giữ nguyên" if _trade_paused else "Đã tiếp tục chuyến giao thương", Color.YELLOW)
	_refresh_top_bar()

func _build_login_overlay() -> void:
	_login_overlay = Control.new()
	_login_overlay.anchor_right = 1.0
	_login_overlay.anchor_bottom = 1.0
	_login_overlay.z_index = 200
	_login_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_login_overlay)

	var background := TextureRect.new()
	background.texture = load(LOGIN_BACKGROUND_PATH) as Texture2D
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_overlay.add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.07, 0.12, 0.28)
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_overlay.add_child(shade)
	_create_login_water_glints()

	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -220
	panel.offset_bottom = 220
	_apply_parchment(panel)
	_login_overlay.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 72)
	margin.add_theme_constant_override("margin_right", 72)
	margin.add_theme_constant_override("margin_top", 62)
	margin.add_theme_constant_override("margin_bottom", 62)
	panel.add_child(margin)

	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 12)
	margin.add_child(form)

	var title := Label.new()
	title.text = "ĐẠO TRUNG CHUYỂN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.40, 0.16, 0.04))
	form.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Đăng nhập để tiếp tục hành trình giao thương"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD
	form.add_child(subtitle)

	_login_username = LineEdit.new()
	_login_username.placeholder_text = "Tên tài khoản"
	form.add_child(_login_username)

	_login_password = LineEdit.new()
	_login_password.placeholder_text = "Mật khẩu"
	_login_password.secret = true
	form.add_child(_login_password)

	_login_confirm = LineEdit.new()
	_login_confirm.placeholder_text = "Nhập lại mật khẩu khi tạo tài khoản"
	_login_confirm.secret = true
	form.add_child(_login_confirm)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	form.add_child(action_row)

	var login_button := Button.new()
	login_button.text = "Đăng nhập"
	login_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	login_button.pressed.connect(_on_login_pressed)
	action_row.add_child(login_button)

	var register_button := Button.new()
	register_button.text = "Tạo tài khoản"
	register_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	register_button.pressed.connect(_on_register_pressed)
	action_row.add_child(register_button)

	_login_status = Label.new()
	_login_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_login_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	_login_status.custom_minimum_size = Vector2(0, 42)
	form.add_child(_login_status)

	var note := Label.new()
	note.text = "Tài khoản được lưu cục bộ trên máy này. Mật khẩu được lưu dưới dạng hash."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	note.add_theme_font_size_override("font_size", 12)
	form.add_child(note)

func _create_login_water_glints() -> void:
	var positions := [Vector2(90, 580), Vector2(250, 650), Vector2(470, 610), Vector2(760, 665), Vector2(1080, 590)]
	for i in range(positions.size()):
		var glint := ColorRect.new()
		glint.color = Color(0.95, 0.98, 0.88, 0.18)
		glint.size = Vector2(54 + i * 8, 2)
		glint.position = positions[i]
		glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_login_overlay.add_child(glint)
		var tween := create_tween().set_loops()
		tween.tween_property(glint, "position:x", glint.position.x + 38.0, 2.2 + i * 0.15)
		tween.tween_property(glint, "position:x", glint.position.x - 12.0, 2.2 + i * 0.15)

func _set_login_status(text: String, color: Color = Color(0.30, 0.16, 0.06)) -> void:
	if _login_status != null:
		_login_status.text = text
		_login_status.add_theme_color_override("font_color", color)

func _on_login_pressed() -> void:
	var manager := _ensure_account_manager()
	if manager == null:
		_set_login_status("Không thể khởi tạo hệ thống tài khoản", Color(0.65, 0.12, 0.05))
		return
	var result: Dictionary = manager.call("login", _login_username.text, _login_password.text)
	if not result.get("success", false):
		_set_login_status(result.get("message", "Đăng nhập thất bại"), Color(0.65, 0.12, 0.05))
		return
	_enter_authenticated_game()

func _on_register_pressed() -> void:
	if _login_password.text != _login_confirm.text:
		_set_login_status("Mật khẩu nhập lại không khớp", Color(0.65, 0.12, 0.05))
		return
	var manager := _ensure_account_manager()
	if manager == null:
		_set_login_status("Không thể khởi tạo hệ thống tài khoản", Color(0.65, 0.12, 0.05))
		return
	var result: Dictionary = manager.call("register_account", _login_username.text, _login_password.text)
	if not result.get("success", false):
		_set_login_status(result.get("message", "Không thể tạo tài khoản"), Color(0.65, 0.12, 0.05))
		return
	_login_password.clear()
	_login_confirm.clear()
	_set_login_status("Tạo tài khoản thành công. Hãy bấm Đăng nhập để tiếp tục.", Color(0.18, 0.40, 0.12))

func _enter_authenticated_game() -> void:
	# Chỉ chuyển vào màn chơi sau khi AccountManager đã xác nhận phiên hợp lệ.
	var manager := _ensure_account_manager()
	if manager == null or not bool(manager.call("is_logged_in")):
		_set_login_status("Phiên đăng nhập không hợp lệ", Color(0.65, 0.12, 0.05))
		return
	_authenticated = true
	_login_overlay.visible = false
	_trade_paused = false
	GameData.reset_new_game()
	if not SaveManager.has_save():
		ForecastManager.generate_all()
	elif not SaveManager.load_game():
		ForecastManager.generate_all()
		_show_message("File save bị lỗi, bắt đầu ván mới", Color.RED)
	_refresh_forecast_panel()
	_spawn_all_docks()
	_refresh_top_bar()
	_update_timer_pause_state()

## Các panel nổi (forecast, gian hàng, kho, đất ẩn, nâng cấp) KHÔNG nằm trong
## hud_container — chúng là overlay độc lập nên vẫn cần vị trí/anchor riêng.
func _build_forecast_panel() -> void:
	# Tin tức là một cửa sổ riêng; không chiếm chỗ và không đè lên bến tàu.
	forecast_panel.visible = false
	forecast_panel.anchor_left = 0.5
	forecast_panel.anchor_right = 0.5
	forecast_panel.anchor_top = 0.5
	forecast_panel.anchor_bottom = 0.5
	forecast_panel.offset_left = -380
	forecast_panel.offset_right = 380
	forecast_panel.offset_top = -300
	forecast_panel.offset_bottom = 300
	forecast_panel.z_index = 100
	_apply_parchment(forecast_panel)
	add_child(forecast_panel)
	_refresh_forecast_panel()

func _toggle_forecast_panel() -> void:
	forecast_panel.visible = not forecast_panel.visible
	if forecast_panel.visible:
		_close_market()
		_hide_all_side_panels()
		_refresh_forecast_panel()
	_update_timer_pause_state()

## Áp giao diện "tờ giấy da cổ" (nền vàng ố, viền rách) cho 1 panel menu.
func _apply_parchment(panel: Panel) -> void:
	if _parchment_theme != null:
		panel.theme = _parchment_theme

## Xóa nội dung cũ của panel và tạo lại 1 VBoxContainer bên trong 1
## MarginContainer (chừa lề để chữ không nằm sát mép rách của giấy da).
## Dùng hàm này thay cho việc tự tạo vbox thủ công trong các hàm _render_*.
func _prepare_panel_content(panel: Panel) -> VBoxContainer:
	for child in panel.get_children():
		child.queue_free()

	var margin := MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	# Chừa vùng an toàn lớn hơn để chữ không chạm phần mép giấy bị rách.
	margin.add_theme_constant_override("margin_left", 80)
	margin.add_theme_constant_override("margin_right", 80)
	margin.add_theme_constant_override("margin_top", 62)
	margin.add_theme_constant_override("margin_bottom", 62)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)
	return vbox

func _refresh_forecast_panel() -> void:
	var outer := _prepare_panel_content(forecast_panel)
	outer.add_theme_constant_override("separation", 6)

	var header := Label.new()
	header.text = "TIN TỨC CÁC VÙNG"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", Color(0.45, 0.15, 0.05))
	outer.add_child(header)
	outer.add_child(HSeparator.new())

	var global_title := Label.new()
	global_title.text = "TIN TOÀN CẦU"
	global_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	global_title.add_theme_font_size_override("font_size", 15)
	global_title.add_theme_color_override("font_color", Color(0.45, 0.15, 0.05))
	outer.add_child(global_title)
	var global_text := Label.new()
	global_text.text = ForecastManager.get_global_forecast_text()
	global_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	global_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	global_text.custom_minimum_size = Vector2(650, 0)
	outer.add_child(global_text)
	outer.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.custom_minimum_size = Vector2(300, 0)
	scroll.add_child(vbox)

	var region_ids: Array = RegionDatabase.get_all_ids()
	for i in range(region_ids.size()):
		var region_id: String = region_ids[i]
		var region_def = RegionDatabase.get_region(region_id)
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)

		var name_label := Label.new()
		name_label.text = region_def.display_name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 16)
		name_label.add_theme_color_override("font_color", Color(0.35, 0.2, 0.05))
		row.add_child(name_label)

		var text_label := Label.new()
		text_label.text = ForecastManager.get_forecast_text(region_id)
		text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		text_label.custom_minimum_size = Vector2(300, 0)
		row.add_child(text_label)

		var hint_label := Label.new()
		hint_label.text = "(quan sát kỹ để đoán mặt hàng liên quan)"
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint_label.add_theme_font_size_override("font_size", 12)
		hint_label.add_theme_color_override("font_color", Color(0.5, 0.4, 0.3))
		row.add_child(hint_label)

		vbox.add_child(row)
		if i < region_ids.size() - 1:
			vbox.add_child(HSeparator.new())

	var close_button := Button.new()
	close_button.text = "Đóng tin tức"
	close_button.pressed.connect(_toggle_forecast_panel)
	outer.add_child(close_button)

func _build_dock_area() -> void:
	dock_area.add_theme_constant_override("separation", 20)
	dock_area.custom_minimum_size = Vector2(1160, 0)
	dock_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_scroll.custom_minimum_size = Vector2(1248, 650)
	dock_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock_scroll.add_child(dock_area)
	hud_container.add_child(dock_scroll)

func _build_warehouse_panel() -> void:
	warehouse_panel.visible = false
	warehouse_panel.anchor_right = 1.0
	warehouse_panel.anchor_bottom = 1.0
	warehouse_panel.offset_left = 40
	warehouse_panel.offset_top = 60
	warehouse_panel.offset_right = -40
	warehouse_panel.offset_bottom = -60
	_apply_parchment(warehouse_panel)
	add_child(warehouse_panel)

func _build_hidden_lands_panel() -> void:
	hidden_lands_panel.visible = false
	hidden_lands_panel.anchor_right = 1.0
	hidden_lands_panel.anchor_bottom = 1.0
	hidden_lands_panel.offset_left = 40
	hidden_lands_panel.offset_top = 60
	hidden_lands_panel.offset_right = -40
	hidden_lands_panel.offset_bottom = -60
	_apply_parchment(hidden_lands_panel)
	add_child(hidden_lands_panel)

func _build_upgrades_panel() -> void:
	upgrades_panel.visible = false
	upgrades_panel.anchor_right = 1.0
	upgrades_panel.anchor_bottom = 1.0
	upgrades_panel.offset_left = 40
	upgrades_panel.offset_top = 60
	upgrades_panel.offset_right = -40
	upgrades_panel.offset_bottom = -60
	_apply_parchment(upgrades_panel)
	add_child(upgrades_panel)

func _show_panel(panel_name: String) -> void:
	forecast_panel.visible = false
	_hide_all_side_panels()
	_close_market()
	_current_panel = panel_name
	AudioManager.play_click()
	match panel_name:
		"warehouse":
			warehouse_panel.visible = true
			_render_warehouse_panel()
		"hidden_lands":
			hidden_lands_panel.visible = true
			_render_hidden_lands_panel()
		"upgrades":
			upgrades_panel.visible = true
			_render_upgrades_panel()
	_update_timer_pause_state()

func _hide_all_side_panels() -> void:
	warehouse_panel.visible = false
	hidden_lands_panel.visible = false
	upgrades_panel.visible = false

## Menu mua bán (gắn theo từng bến) và bảng tin tức (forecast_panel, giờ luôn hiện
## cố định) KHÔNG nằm trong danh sách này — chỉ menu toàn màn hình (kho, đất
## ẩn, nâng cấp) mới tạm dừng đồng hồ tàu, để người chơi không mất thời gian
## giao dịch khi đang xem/quản lý thứ khác.
func _update_timer_pause_state() -> void:
	var should_pause: bool = _trade_paused or warehouse_panel.visible or hidden_lands_panel.visible or upgrades_panel.visible or forecast_panel.visible or _market_dock_index != -1
	for slot in _dock_slots:
		if slot["ship"] != null:
			slot["timer"].paused = should_pause
	for wait_timer in _wait_timers:
		if is_instance_valid(wait_timer):
			wait_timer.paused = should_pause

func _show_message(text: String, color: Color = Color.WHITE) -> void:
	if color == Color.RED:
		AudioManager.play_error()
	elif color == Color.GREEN:
		AudioManager.play_confirm()
	elif color == Color.YELLOW:
		AudioManager.play_click()
	var shown_color := Color(1.0, 0.55, 0.45) if color == Color.RED else color
	toasts.show_toast(text, shown_color, _make_flat_style(NAVY_LIGHT, shown_color, 2, 8))

func _show_not_enough_cent(cost: int) -> void:
	_show_message("Không đủ tiền: cần %d, còn thiếu %d cent" % [cost, cost - GameData.cent], Color.RED)

func _warn_expiring_items(turn: int) -> void:
	var names := GameData.warehouse.get_items_expiring_in(EXPIRY_WARNING_TURNS, turn).map(func(id): return ItemDatabase.get_item(id).display_name)
	if not names.is_empty():
		_show_message("Sắp hết hạn sau %d lượt: %s" % [EXPIRY_WARNING_TURNS, ", ".join(names)], Color.YELLOW)

func _save_game() -> void:
	if not _authenticated:
		return
	AudioManager.play_click()
	if SaveManager.save_game():
		_show_message("Lưu game thành công", Color.GREEN)
	else:
		_show_message("Lưu game thất bại", Color.RED)

func _load_game() -> void:
	if not _authenticated:
		return
	AudioManager.play_click()
	if SaveManager.load_game():
		# Save không lưu timer/gian hàng đang dở; sau khi load, bắt đầu một wave mới
		# theo dock level đã lưu để UI và GameData không bị lệch trạng thái.
		_close_market()
		_spawn_all_docks()
		_refresh_forecast_panel()
		_refresh_top_bar()
		_show_message("Tải game thành công", Color.GREEN)
		if _current_panel == "warehouse":
			_render_warehouse_panel()
		elif _current_panel == "hidden_lands":
			_render_hidden_lands_panel()
		elif _current_panel == "upgrades":
			_render_upgrades_panel()
	else:
		_show_message("File save bị lỗi, không tải được" if SaveManager.has_save() else "Không có file save", Color.YELLOW)

func _render_warehouse_panel() -> void:
	var vbox := _prepare_panel_content(warehouse_panel)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	vbox.add_child(top)
	top.add_child(_make_art(_warehouse_art, Vector2(130, 110)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(info)
	info.add_child(_make_text("Kho — %d / %d" % [GameData.warehouse.get_total_quantity(), GameData.warehouse.capacity], 22))
	var space_bar := ProgressBar.new()
	space_bar.max_value = GameData.warehouse.capacity
	space_bar.value = GameData.warehouse.get_total_quantity()
	space_bar.show_percentage = false
	space_bar.custom_minimum_size = Vector2(0, 14)
	info.add_child(space_bar)
	var upgrade_cost := GameData.warehouse.get_next_upgrade_cost()
	if upgrade_cost == -1:
		top.add_child(_make_text("Kho đã tối đa"))
	else:
		var upgrade_btn := _make_action_button("Mở rộng +%d ô (%d cent)" % [Warehouse.SLOT_STEP, upgrade_cost], _upgrade_warehouse)
		upgrade_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(upgrade_btn)

	if GameData.warehouse.lots.is_empty():
		vbox.add_child(_make_text("Kho đang trống. Mua hàng từ tàu hoặc trồng trọt trên đảo để có hàng."))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for item_id in GameData.warehouse.lots.keys():
		var lot: InventoryLot = GameData.warehouse.lots[item_id]
		var item_def := ItemDatabase.get_item(item_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(_make_item_icon(item_id, Vector2(52, 52)))
		var name_label := Label.new()
		name_label.text = item_def.display_name
		name_label.custom_minimum_size = Vector2(180, 0)
		row.add_child(name_label)

		var qty_label := Label.new()
		qty_label.text = "Số lượng: %d" % lot.quantity
		row.add_child(qty_label)

		var avg_label := Label.new()
		avg_label.text = "Giá vốn: %d" % int(round(lot.avg_cost))
		row.add_child(avg_label)

		if lot.expiry_turn >= 0:
			var remaining: int = max(0, lot.expiry_turn - GameData.current_turn)
			var expiry_label := Label.new()
			expiry_label.text = "Hết hạn sau %d lượt" % remaining
			if remaining <= EXPIRY_WARNING_TURNS:
				expiry_label.add_theme_color_override("font_color", Color(0.75, 0.15, 0.05))
			row.add_child(expiry_label)

		list.add_child(row)

	var close_btn := Button.new()
	close_btn.text = "Đóng"
	close_btn.pressed.connect(func():
		warehouse_panel.visible = false
		_update_timer_pause_state()
	)
	vbox.add_child(close_btn)

func _render_hidden_lands_panel() -> void:
	var vbox := _prepare_panel_content(hidden_lands_panel)
	var unlocked := GameData.hidden_lands.filter(func(l): return l.is_unlocked).size()

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 28)
	header.add_child(_make_text("Đảo — đã mở %d/%d vùng đất" % [unlocked, HiddenLand.TOTAL_LANDS], 22))
	header.add_child(_make_text("Nô lệ trong kho: %d" % GameData.warehouse.get_quantity("slave")))
	vbox.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for land in GameData.hidden_lands:
		grid.add_child(_build_land_card(land))

	vbox.add_child(_make_action_button("Đóng", func():
		hidden_lands_panel.visible = false
		_update_timer_pause_state()
	))

func _build_land_card(land: HiddenLand) -> Control:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 2)
	var state := "locked"
	if land.is_unlocked:
		state = "growing" if land.assigned_item != "" else "empty"
	card.add_child(_make_art(_land_icons.get(state, null), Vector2(150, 84)))
	card.add_child(_make_text("Vùng đất %d" % (land.index + 1)))

	if not land.is_unlocked:
		card.add_child(_make_text("Giá mở: %d" % HiddenLand.get_unlock_cost(land.index), 13))
		card.add_child(_make_text("Cần nô lệ: %d" % land.required_slave_count, 13))
		card.add_child(_make_action_button("Mở khóa", _unlock_hidden_land.bind(land.index)))
		return card

	card.add_child(_make_text("Nhân công: %d" % land.required_slave_count, 13))
	if land.assigned_item == "":
		card.add_child(_make_text("Chưa sản xuất", 13))
	else:
		card.add_child(_make_text("+%d sau %d lượt" % [land.get_yield(GameData.dock.level, GameData.house_level), land.get_turns_until_harvest()], 13))
	var option := OptionButton.new()
	option.clip_text = true
	option.add_item("Chọn hàng...")
	for item_id in HiddenLand.PRODUCTION_TABLE:
		option.add_item(ItemDatabase.get_item(item_id).display_name)
		option.set_item_metadata(option.item_count - 1, item_id)
		if item_id == land.assigned_item:
			option.select(option.item_count - 1)
	option.set_item_disabled(0, true)
	option.item_selected.connect(func(i: int): _assign_land(land, option.get_item_metadata(i)))
	card.add_child(option)
	return card

func _assign_land(land: HiddenLand, item_id: String) -> void:
	if item_id == land.assigned_item:
		return
	if land.assign_production(item_id):
		_show_message("Vùng đất %d bắt đầu sản xuất %s" % [land.index + 1, ItemDatabase.get_item(item_id).display_name], Color.GREEN)
	else:
		_show_message("Không sản xuất được mặt hàng này", Color.RED)
	_render_hidden_lands_panel()

func _unlock_hidden_land(land_index: int) -> void:
	var land := GameData.hidden_lands[land_index]
	if land.is_unlocked:
		return
	var cost := HiddenLand.get_unlock_cost(land_index)
	var slave_qty := GameData.warehouse.get_quantity("slave")
	if GameData.cent < cost:
		_show_not_enough_cent(cost)
		return
	if slave_qty < land.required_slave_count:
		_show_message("Cần %d nô lệ để mở, trong kho có %d" % [land.required_slave_count, slave_qty], Color.RED)
		return
	GameData.spend_cent(cost)
	GameData.warehouse.remove_item("slave", land.required_slave_count)
	land.is_unlocked = true
	AudioManager.play_unlock()
	_refresh_top_bar()
	if GameData.hidden_lands.all(func(l): return l.is_unlocked):
		_show_message("Chúc mừng! Bạn đã khai phá toàn bộ hòn đảo", Color.WHITE)
	else:
		_show_message("Đã mở vùng đất %d" % (land_index + 1), Color.WHITE)
	_render_hidden_lands_panel()

func _render_upgrades_panel() -> void:
	var vbox := _prepare_panel_content(upgrades_panel)
	vbox.add_child(_make_text("Nâng cấp", 22))

	var cards := HBoxContainer.new()
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 24)
	vbox.add_child(cards)

	var dock := GameData.dock
	var dock_next := ""
	if dock.get_next_dock_cost() != -1:
		dock_next = "Cấp %d: %d tàu mỗi lượt, neo %d giây" % [dock.level + 1, dock.level + 1, int(DockManager.DOCK_TIMES[dock.level + 1])]
	cards.add_child(_build_upgrade_card(_ship_texture, "Bến tàu — cấp %d" % dock.level,
		"%d tàu mỗi lượt, neo %d giây" % [dock.get_ship_count_per_wave(), int(dock.get_dock_time())],
		dock_next, dock.get_next_dock_cost(), _upgrade_dock))

	var warehouse := GameData.warehouse
	var warehouse_cost := warehouse.get_next_upgrade_cost()
	cards.add_child(_build_upgrade_card(_warehouse_art, "Kho — %d ô" % warehouse.capacity,
		"Đang dùng %d ô" % warehouse.get_total_quantity(),
		"" if warehouse_cost == -1 else "Tiếp theo: %d ô" % min(warehouse.capacity + Warehouse.SLOT_STEP, Warehouse.MAX_CAPACITY),
		warehouse_cost, _upgrade_warehouse))

	var house_cost := GameData.get_house_upgrade_cost()
	cards.add_child(_build_upgrade_card(_house_icons.get(clampi(GameData.house_level, 1, 5), null), "Nhà — cấp %d" % GameData.house_level,
		"Sản lượng đất nhân %d" % GameData.house_level,
		"" if house_cost == -1 else "Cấp %d: sản lượng nhân %d" % [GameData.house_level + 1, GameData.house_level + 1],
		house_cost, _upgrade_house))

	var rep_row := HBoxContainer.new()
	rep_row.add_theme_constant_override("separation", 16)
	rep_row.add_child(_make_text("Uy tín: %d/%d" % [GameData.reputation.reputation, ReputationManager.MAX_REP]))
	if GameData.reputation.can_buy_back():
		rep_row.add_child(_make_action_button("Mua lại uy tín (%d cent)" % ReputationManager.BUY_BACK_COST, _buy_back_reputation))
	else:
		rep_row.add_child(_make_text("Chỉ mua lại được khi uy tín bằng 0"))
	vbox.add_child(rep_row)

	vbox.add_child(_make_action_button("Đóng", func():
		upgrades_panel.visible = false
		_update_timer_pause_state()
	))

## next_effect và cost chỉ dùng khi còn nâng cấp được (cost khác -1).
func _build_upgrade_card(texture: Texture2D, title: String, effect: String, next_effect: String, cost: int, action: Callable) -> Control:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 6)
	card.add_child(_make_art(texture, Vector2(280, 210)))
	card.add_child(_make_text(title, 20))
	card.add_child(_make_text(effect))
	if cost == -1:
		card.add_child(_make_text("Đã đạt cấp tối đa"))
	else:
		card.add_child(_make_text(next_effect))
		card.add_child(_make_action_button("Nâng cấp (%d cent)" % cost, action))
	return card

func _upgrade_dock() -> void:
	var cost := GameData.dock.get_next_dock_cost()
	if cost == -1:
		return
	if not GameData.spend_cent(cost):
		_show_not_enough_cent(cost)
		return
	GameData.dock.upgrade(cost)
	_sync_dock_slots()
	_show_message("Bến tàu đã lên cấp %d" % GameData.dock.level, Color.GREEN)
	_render_upgrades_panel()

func _upgrade_warehouse() -> void:
	var cost := GameData.warehouse.get_next_upgrade_cost()
	if cost == -1:
		return
	if not GameData.spend_cent(cost):
		_show_not_enough_cent(cost)
		return
	GameData.warehouse.upgrade(cost)
	_refresh_top_bar()
	_show_message("Kho đã mở rộng lên %d ô" % GameData.warehouse.capacity, Color.GREEN)
	if warehouse_panel.visible:
		_render_warehouse_panel()
	else:
		_render_upgrades_panel()

func _upgrade_house() -> void:
	var cost := GameData.get_house_upgrade_cost()
	if cost == -1:
		return
	if not GameData.upgrade_house(GameData.cent):
		_show_not_enough_cent(cost)
		return
	GameData.spend_cent(cost)
	_show_message("Nhà đã lên cấp %d" % GameData.house_level, Color.GREEN)
	_render_upgrades_panel()

func _buy_back_reputation() -> void:
	if not GameData.reputation.buy_back(GameData.cent):
		_show_not_enough_cent(ReputationManager.BUY_BACK_COST)
		return
	GameData.spend_cent(ReputationManager.BUY_BACK_COST)
	_show_message("Uy tín đã tăng lên 1", Color.GREEN)
	_render_upgrades_panel()

# ---------------------------------------------------------------------------
# QUẢN LÝ CÁC CHỖ NEO (DOCK SLOTS)
# ---------------------------------------------------------------------------

func _spawn_all_docks() -> void:
	_clear_runtime_timers()
	for child in dock_area.get_children():
		child.queue_free()
	_dock_slots.clear()

	var count: int = GameData.dock.get_ship_count_per_wave()
	for i in range(count):
		_dock_slots.append(_create_dock_slot(i))
	_spawn_ships_wave()
	_update_timer_pause_state()

func _clear_runtime_timers() -> void:
	for slot in _dock_slots:
		var timer: Timer = slot.get("timer", null)
		if timer != null and is_instance_valid(timer):
			timer.stop()
			timer.queue_free()
	for wait_timer in _wait_timers:
		if is_instance_valid(wait_timer):
			wait_timer.stop()
			wait_timer.queue_free()
	_wait_timers.clear()

func _create_dock_slot(index: int) -> Dictionary:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(760, 112)
	panel.add_theme_stylebox_override("panel", _make_flat_style(Color(0.07, 0.10, 0.13, 0.90), Color(0.55, 0.39, 0.20, 0.95), 2, 10))
	dock_area.add_child(panel)

	var row := HBoxContainer.new()
	row.anchor_right = 1.0
	row.anchor_bottom = 1.0
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)

	var ship_icon := TextureRect.new()
	ship_icon.texture = _ship_texture
	ship_icon.custom_minimum_size = Vector2(112, 80)
	ship_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ship_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	ship_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ship_icon.visible = _ship_texture != null
	if _ship_texture != null:
		var bob_tween := create_tween()
		bob_tween.set_loops()
		bob_tween.tween_property(ship_icon, "position:y", 4.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob_tween.parallel().tween_property(ship_icon, "rotation", deg_to_rad(1.2), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob_tween.parallel().tween_property(ship_icon, "scale", Vector2(1.01, 1.01), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob_tween.chain().tween_property(ship_icon, "position:y", -4.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob_tween.parallel().tween_property(ship_icon, "rotation", deg_to_rad(-1.2), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob_tween.parallel().tween_property(ship_icon, "scale", Vector2(0.99, 0.99), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	row.add_child(ship_icon)

	var info_box := VBoxContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_box.add_theme_constant_override("separation", 6)
	row.add_child(info_box)

	var region_label := Label.new()
	region_label.text = "Chỗ neo %d (chờ tàu...)" % (index + 1)
	region_label.add_theme_color_override("font_color", UI_TEXT)
	region_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	info_box.add_child(region_label)

	var captain_label := Label.new()
	captain_label.add_theme_font_size_override("font_size", 14)
	captain_label.add_theme_color_override("font_color", Color(0.95, 0.80, 0.48))
	info_box.add_child(captain_label)

	var progress := ProgressBar.new()
	progress.min_value = 0
	progress.max_value = 1
	progress.value = 0
	info_box.add_child(progress)

	var open_button := Button.new()
	open_button.text = "Xem gian hàng"
	open_button.disabled = true
	open_button.custom_minimum_size = Vector2(140, 0)
	open_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	open_button.pressed.connect(func(): _toggle_market(index))
	row.add_child(open_button)

	# Panel gian hàng gắn NGAY DƯỚI bến này trong dock_area — khi mở ra sẽ tự
	# đẩy các bến phía dưới xuống, đóng lại thì các bến bên dưới cuộn lên lại.
	var market_container := Panel.new()
	market_container.visible = false
	market_container.custom_minimum_size = Vector2(1160, 700)
	_apply_parchment(market_container)
	dock_area.add_child(market_container)

	var timer := Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(_on_dock_timer_timeout.bind(index))

	return {
		"index": index,
		"panel": panel,
		"market_container": market_container,
		"ship_icon": ship_icon,
		"region_label": region_label,
		"captain_label": captain_label,
		"progress": progress,
		"open_button": open_button,
		"timer": timer,
		"ship": null,
		"had_transaction": false,
		"waiting": false,
		"last_region_id": "",
	}

## Sinh một đợt tàu mới cho toàn bộ chỗ neo còn trống (gọi khi bắt đầu game
## hoặc sau khi tàu cũ rời + hết thời gian chờ theo uy tín).
func _spawn_ships_wave() -> void:
	for slot in _dock_slots:
		_spawn_ship_for_slot(slot)
	AudioManager.play_horn()

	GameData.active_ships.clear()
	for slot in _dock_slots:
		GameData.active_ships.append(slot["ship"])

## Thêm chỗ neo mới khi bến tàu vừa được nâng cấp (không đụng tới các bến đang
## có tàu hoạt động sẵn) — gọi ngay sau khi GameData.dock.upgrade() thành công.
func _sync_dock_slots() -> void:
	var target_count: int = GameData.dock.get_ship_count_per_wave()
	# Đang chờ đợt tàu mới thì để đợt đó lấp bến mới, tránh hai đợt chồng lên nhau.
	var wave_docked: bool = _dock_slots.any(func(s): return s["ship"] != null)
	while _dock_slots.size() < target_count:
		var new_slot: Dictionary = _create_dock_slot(_dock_slots.size())
		_dock_slots.append(new_slot)
		if wave_docked:
			_spawn_ship_for_slot(new_slot)
			GameData.active_ships.append(new_slot["ship"])
			AudioManager.play_horn()
	_update_timer_pause_state()

func _spawn_ship_for_slot(slot: Dictionary) -> void:
	var region_ids: Array = RegionDatabase.get_all_ids()
	var is_slave_slot: bool = slot["index"] == 1 and GameData.dock.roll_slave_ship()
	var region_id: String
	if is_slave_slot:
		region_id = "africa"
	else:
		# Không cho 2 lượt tàu liên tiếp ở cùng 1 bến là cùng 1 vùng, tránh
		# gây khó cho việc mua bán khi ngữ cảnh game còn đơn giản.
		var last_region: String = slot.get("last_region_id", "")
		var candidates: Array = region_ids
		if last_region != "":
			candidates = region_ids.filter(func(r): return r != last_region)
			if candidates.is_empty():
				candidates = region_ids
		region_id = candidates[randi() % candidates.size()]

	var ship := Ship.new(region_id, is_slave_slot)
	var shortages: Dictionary = GameData.regional_shortages.get(region_id, {})
	ship.generate_offers(shortages, ForecastManager.get_global_shortages())
	ship.dock_index = slot["index"]
	ship.arrival_turn = GameData.current_turn
	ship.captain_line = CaptainDialogue.line_for(ship)

	slot["ship"] = ship
	slot["had_transaction"] = false

	var region_def = RegionDatabase.get_region(region_id)
	var title: String = "Tàu buôn nô lệ" if is_slave_slot else region_def.display_name
	slot["region_label"].text = title
	slot["captain_label"].text = "Thuyền trưởng: “%s”" % ship.captain_line
	slot["open_button"].disabled = false
	if slot["ship_icon"].texture != null:
		slot["ship_icon"].visible = true
		slot["ship_icon"].modulate = REGION_TINTS.get(region_id, Color.WHITE)

	var dock_time: float = GameData.dock.get_dock_time()
	slot["progress"].max_value = dock_time
	slot["progress"].value = dock_time
	slot["timer"].wait_time = dock_time
	slot["timer"].start()

func _process(_delta: float) -> void:
	for slot in _dock_slots:
		if slot["ship"] != null and not slot["timer"].is_stopped():
			slot["progress"].value = slot["timer"].time_left

func _on_dock_timer_timeout(index: int) -> void:
	var slot: Dictionary = _dock_slots[index]

	# Nếu người chơi đang mở gian hàng đúng tàu này và đang có giao dịch mua dở dang
	# (đã chọn số lượng nhưng chưa bấm Mua) -> phạt 20%, không nhận hàng.
	if _market_dock_index == index and _pending_buy_qty > 0:
		var ship: Ship = slot["ship"]
		var unit_price: int = ship.get_price(_pending_buy_item)
		var penalty := int(round(unit_price * _pending_buy_qty * 0.2))
		GameData.spend_cent(min(penalty, GameData.cent))
		_pending_buy_qty = 0
		_close_market()

	if _market_dock_index == index:
		_close_market()

	var departed_ship: Ship = slot["ship"]
	if departed_ship != null and not departed_ship.is_slave_ship:
		ForecastManager.reset_forecast(departed_ship.region_id)
		_refresh_forecast_panel()
		slot["last_region_id"] = departed_ship.region_id
	slot["ship"] = null
	slot["open_button"].disabled = true
	slot["region_label"].text = "Chỗ neo %d (chờ tàu...)" % (index + 1)
	slot["captain_label"].text = ""
	slot["progress"].value = 0
	slot["ship_icon"].visible = false

	# Một wave nhiều tàu vẫn chỉ tính là một lượt. Chỉ xử lý hạn sử dụng,
	# sản xuất và uy tín sau khi toàn bộ tàu trong wave đã rời bến.
	# (đơn giản hoá: cả đợt cùng đến/cùng đi theo đúng thiết kế "level 2/3 tàu đến cùng lúc").
	var all_empty: bool = _dock_slots.all(func(s): return s["ship"] == null)
	if all_empty:
		ForecastManager.reset_global_forecast()
		_refresh_forecast_panel()
		GameData.advance_turn()
		# Tính điểm uy tín đúng 1 LẦN cho cả đợt (không phải từng bến riêng lẻ) —
		# nếu có giao dịch với BẤT KỲ tàu nào trong đợt thì coi là đợt "thành công".
		var any_transaction: bool = _dock_slots.any(func(s): return s["had_transaction"])
		GameData.reputation.on_ship_departed(any_transaction)

		var wait_time: float = GameData.reputation.get_wait_time_seconds()
		var wait_timer := Timer.new()
		wait_timer.one_shot = true
		wait_timer.wait_time = wait_time
		add_child(wait_timer)
		wait_timer.timeout.connect(func():
			_spawn_ships_wave()
			_wait_timers.erase(wait_timer)
			wait_timer.queue_free()
		)
		_wait_timers.append(wait_timer)
		wait_timer.start()

# ---------------------------------------------------------------------------
# GIAN HÀNG MUA BÁN
# ---------------------------------------------------------------------------

## Bấm "Xem gian hàng" ở 1 bến: nếu gian hàng bến đó đang mở thì đóng lại
## (cuộn về), nếu đang đóng thì mở ra (đóng gian hàng bến khác đang mở, nếu có)
## — panel này nằm NGAY DƯỚI đúng bến đó trong dock_area, nên các bến phía dưới
## sẽ tự bị đẩy xuống khi mở, và cuộn lên lại khi đóng.
func _toggle_market(dock_index: int) -> void:
	if _market_dock_index == dock_index:
		_close_market()
		return

	var slot: Dictionary = _dock_slots[dock_index]
	if slot["ship"] == null:
		return

	forecast_panel.visible = false
	_hide_all_side_panels()
	_close_market() # đóng gian hàng bến khác đang mở (nếu có) trước khi mở bến này

	_market_dock_index = dock_index
	_market_ship = slot["ship"]
	_pending_buy_qty = 0
	_render_market()
	slot["market_container"].visible = true
	slot["open_button"].text = "Đóng gian hàng"
	_set_other_docks_visible(dock_index, false)
	_update_timer_pause_state()

func _close_market() -> void:
	if _market_dock_index != -1:
		var slot: Dictionary = _dock_slots[_market_dock_index]
		slot["market_container"].visible = false
		slot["open_button"].text = "Xem gian hàng"
	_market_ship = null
	_market_dock_index = -1
	_pending_buy_qty = 0
	_set_other_docks_visible(-1, true)
	_update_timer_pause_state()

func _set_other_docks_visible(active_index: int, visible: bool) -> void:
	for slot in _dock_slots:
		if active_index == -1 or slot["index"] != active_index:
			slot["panel"].visible = visible

func _render_market() -> void:
	var container: Panel = _dock_slots[_market_dock_index]["market_container"]
	var vbox := _prepare_panel_content(container)

	var region_def = RegionDatabase.get_region(_market_ship.region_id)
	var header := Label.new()
	header.text = "Gian hàng — %s" % (region_def.display_name if region_def != null else _market_ship.region_id)
	header.add_theme_font_size_override("font_size", 22)
	vbox.add_child(header)
	vbox.add_child(_make_text("Thuyền trưởng: “%s”" % _market_ship.captain_line))

	# Gộp mua và bán vào cùng 1 màn: cột trái là hàng trên tàu (để mua),
	# cột phải là hàng trong kho của bạn (để bán) — cùng chung giá tàu.
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(columns)

	var buy_column := VBoxContainer.new()
	buy_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_column.add_theme_constant_override("separation", 6)
	columns.add_child(buy_column)

	var buy_title := Label.new()
	buy_title.text = "Mua từ tàu"
	buy_title.add_theme_font_size_override("font_size", 18)
	buy_column.add_child(buy_title)

	var buy_scroll := ScrollContainer.new()
	buy_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buy_column.add_child(buy_scroll)

	var buy_list := VBoxContainer.new()
	buy_list.add_theme_constant_override("separation", 6)
	buy_scroll.add_child(buy_list)

	for item_id in _market_ship.offers.keys():
		buy_list.add_child(_build_buy_row(item_id))

	var sell_column := VBoxContainer.new()
	sell_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_column.add_theme_constant_override("separation", 6)
	columns.add_child(sell_column)

	var sell_title := Label.new()
	sell_title.text = "Bán từ kho của bạn"
	sell_title.add_theme_font_size_override("font_size", 18)
	sell_column.add_child(sell_title)

	var sell_scroll := ScrollContainer.new()
	sell_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sell_column.add_child(sell_scroll)

	var sell_list := VBoxContainer.new()
	sell_list.add_theme_constant_override("separation", 6)
	sell_scroll.add_child(sell_list)

	var has_sellable_item := false
	for item_id in GameData.warehouse.lots.keys():
		if GameData.warehouse.get_quantity(item_id) > 0:
			sell_list.add_child(_build_sell_row(item_id))
			has_sellable_item = true
	if not has_sellable_item:
		var empty_label := Label.new()
		empty_label.text = "(Kho trống)"
		sell_list.add_child(empty_label)

	var close_btn := Button.new()
	close_btn.text = "Đóng"
	close_btn.pressed.connect(_close_market)
	vbox.add_child(close_btn)

func _build_buy_row(item_id: String) -> Control:
	var item_def = ItemDatabase.get_item(item_id)
	var offer: Dictionary = _market_ship.offers[item_id]
	var price: int = offer["price"]
	var stock: int = _market_ship.get_stock(item_id)
	# Không hiển thị màu hoặc biểu tượng cho giá bất thường; người chơi phải
	# tự nhận biết qua bảng tin, lịch sử giá và so sánh giữa các tàu.

	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 4)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_row.add_child(_make_item_icon(item_id))
	var name_label := Label.new()
	name_label.text = item_def.display_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(name_label)
	var price_label := Label.new()
	price_label.text = "%s %d" % [COIN_ICON, price]
	top_row.add_child(price_label)
	var stock_label := Label.new()
	stock_label.text = "Còn: %d" % stock
	top_row.add_child(stock_label)
	var buy_btn := Button.new()
	buy_btn.text = "Mua" if stock > 0 else "Hết hàng"
	buy_btn.custom_minimum_size = Vector2(70, 0)
	buy_btn.disabled = stock <= 0
	top_row.add_child(buy_btn)
	card.add_child(top_row)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 8)

	var qty_label := Label.new()
	qty_label.custom_minimum_size = Vector2(34, 0)
	qty_label.text = "0"
	bottom_row.add_child(qty_label)

	var qty_slider := HSlider.new()
	qty_slider.min_value = 0
	qty_slider.max_value = min(1000, stock)
	qty_slider.step = 1
	qty_slider.custom_minimum_size = Vector2(260, 0)
	qty_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qty_slider.value_changed.connect(func(v):
		qty_label.text = str(int(v))
		_pending_buy_item = item_id
		_pending_buy_qty = int(v)
	)
	bottom_row.add_child(qty_slider)
	var arrow_box := VBoxContainer.new()
	arrow_box.add_theme_constant_override("separation", 1)
	var increase_btn := _make_quantity_arrow("▲")
	increase_btn.pressed.connect(func(): qty_slider.value = min(qty_slider.max_value, qty_slider.value + 1.0))
	arrow_box.add_child(increase_btn)
	var decrease_btn := _make_quantity_arrow("▼")
	decrease_btn.pressed.connect(func(): qty_slider.value = max(qty_slider.min_value, qty_slider.value - 1.0))
	arrow_box.add_child(decrease_btn)
	bottom_row.add_child(arrow_box)
	card.add_child(bottom_row)

	buy_btn.pressed.connect(func(): _confirm_buy(item_id, int(qty_slider.value), price))

	card.add_child(HSeparator.new())
	return card

func _build_sell_row(item_id: String) -> Control:
	var item_def = ItemDatabase.get_item(item_id)
	var owned: int = GameData.warehouse.get_quantity(item_id)
	var avg_cost: float = GameData.warehouse.get_avg_cost(item_id)
	# Giá thực tế tàu này trả khi bán (dùng cho giao dịch thật) — khác với giá
	# vốn hiển thị, để người chơi so sánh nhanh chênh lệch lời/lỗ.
	var sell_price: int
	if _market_ship.has_item(item_id):
		sell_price = _market_ship.get_price(item_id)
	else:
		sell_price = int(round(avg_cost * 0.5))
	var can_sell: bool = item_def.sellable

	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 4)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_row.add_child(_make_item_icon(item_id))
	var name_label := Label.new()
	name_label.text = item_def.display_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(name_label)
	# Hiện GIÁ VỐN từ kho (giá bạn đã mua vào trung bình), không phải giá tàu
	# đang trưng bày — để so sánh nhanh với cột "Mua từ tàu" bên trái.
	var price_label := Label.new()
	price_label.text = "Vốn: %s %d" % [COIN_ICON, int(round(avg_cost))]
	top_row.add_child(price_label)
	var owned_label := Label.new()
	owned_label.text = "Có: %d" % owned
	top_row.add_child(owned_label)
	var sell_btn := Button.new()
	sell_btn.text = "Bán (%d)" % sell_price
	sell_btn.custom_minimum_size = Vector2(90, 0)
	sell_btn.disabled = not can_sell or owned <= 0
	top_row.add_child(sell_btn)
	card.add_child(top_row)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 8)

	var qty_label := Label.new()
	qty_label.custom_minimum_size = Vector2(34, 0)
	qty_label.text = "0"
	bottom_row.add_child(qty_label)

	var qty_slider := HSlider.new()
	qty_slider.min_value = 0
	qty_slider.max_value = min(1000, owned)
	qty_slider.step = 1
	qty_slider.custom_minimum_size = Vector2(260, 0)
	qty_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qty_slider.value_changed.connect(func(v): qty_label.text = str(int(v)))
	bottom_row.add_child(qty_slider)
	var arrow_box := VBoxContainer.new()
	arrow_box.add_theme_constant_override("separation", 1)
	var increase_btn := _make_quantity_arrow("▲")
	increase_btn.pressed.connect(func(): qty_slider.value = min(qty_slider.max_value, qty_slider.value + 1.0))
	arrow_box.add_child(increase_btn)
	var decrease_btn := _make_quantity_arrow("▼")
	decrease_btn.pressed.connect(func(): qty_slider.value = max(qty_slider.min_value, qty_slider.value - 1.0))
	arrow_box.add_child(decrease_btn)
	bottom_row.add_child(arrow_box)
	card.add_child(bottom_row)

	sell_btn.pressed.connect(func(): _confirm_sell(item_id, int(qty_slider.value), sell_price))

	card.add_child(HSeparator.new())
	return card

func _confirm_buy(item_id: String, qty: int, unit_price: int) -> void:
	if qty <= 0:
		_show_message("Hãy kéo thanh trượt để chọn số lượng", Color.YELLOW)
		return
	if _market_ship == null or _market_ship.get_stock(item_id) < qty:
		_show_message("Tàu không còn đủ hàng", Color.RED)
		_render_market()
		return
	var total_cost: int = qty * unit_price
	if GameData.cent < total_cost:
		_show_not_enough_cent(total_cost)
		return
	if not GameData.warehouse.can_add(qty):
		_show_message("Kho không đủ chỗ: còn trống %d ô" % GameData.warehouse.get_free_space(), Color.RED)
		return

	GameData.spend_cent(total_cost)
	GameData.warehouse.add_item(item_id, qty, unit_price, GameData.current_turn)
	_market_ship.consume_stock(item_id, qty)
	_mark_transaction()
	_pending_buy_qty = 0
	_show_message("Mua %d %s thành công" % [qty, ItemDatabase.get_item(item_id).display_name], Color.GREEN)
	_refresh_top_bar()
	_render_market()

func _confirm_sell(item_id: String, qty: int, unit_price: int) -> void:
	if qty <= 0:
		_show_message("Hãy kéo thanh trượt để chọn số lượng", Color.YELLOW)
		return
	var item_def := ItemDatabase.get_item(item_id)
	if item_def != null and not item_def.sellable:
		_show_message("Không thể bán mặt hàng này", Color.RED)
		return
	# Lưu giá vốn trước khi remove_item(), vì bán hết lô sẽ xóa lot khỏi kho.
	var avg_cost_before_sale: float = GameData.warehouse.get_avg_cost(item_id)
	var actual: int = GameData.warehouse.remove_item(item_id, qty)
	if actual <= 0:
		_show_message("Không có đủ hàng để bán", Color.RED)
		return
	var price := unit_price
	if not _market_ship.has_item(item_id):
		price = int(round(avg_cost_before_sale * 0.5))
	GameData.add_cent(actual * price)
	_mark_transaction()
	_show_message("Bán %d %s thành công" % [actual, item_def.display_name], Color.GREEN)
	_refresh_top_bar()
	_render_market()

func _mark_transaction() -> void:
	if _market_dock_index >= 0:
		_dock_slots[_market_dock_index]["had_transaction"] = true
