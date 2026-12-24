extends Node
## Quản lý tài khoản offline. Chỉ lưu danh sách tài khoản và password hash;
## dữ liệu ván chơi được tách thành một file JSON riêng cho từng tài khoản.

const ACCOUNTS_PATH := "user://accounts.json"
const PROFILES_DIR := "user://profiles"

var _accounts: Dictionary = {}
var current_username: String = ""

func _ready() -> void:
	_load_accounts()

func _load_accounts() -> void:
	_accounts.clear()
	if not FileAccess.file_exists(ACCOUNTS_PATH):
		return
	var file := FileAccess.open(ACCOUNTS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed_variant: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed_variant is Dictionary:
		_accounts = parsed_variant

func _save_accounts() -> bool:
	var file := FileAccess.open(ACCOUNTS_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_accounts))
	file.close()
	return true

func _normalize_username(username: String) -> String:
	return username.strip_edges().to_lower()

func _is_valid_username(username: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[a-z0-9_-]+$")
	return regex.search(username) != null

func _safe_profile_name(username: String) -> String:
	var safe := _normalize_username(username)
	var regex := RegEx.new()
	regex.compile("[^a-z0-9_-]")
	return regex.sub(safe, "_", true)

func register_account(username: String, password: String) -> Dictionary:
	var normalized := _normalize_username(username)
	if not _is_valid_username(normalized):
		return {"success": false, "message": "Tên chỉ dùng a-z, 0-9, gạch ngang hoặc gạch dưới"}
	if normalized.length() < 3 or normalized.length() > 20:
		return {"success": false, "message": "Tên tài khoản cần dài 3–20 ký tự"}
	if password.length() < 4:
		return {"success": false, "message": "Mật khẩu cần ít nhất 4 ký tự"}
	if _accounts.has(normalized):
		return {"success": false, "message": "Tài khoản đã tồn tại"}
	_accounts[normalized] = {
		"username": normalized,
		"password_hash": password.sha256_text(),
		"created_at": Time.get_datetime_string_from_system(),
	}
	if not _save_accounts():
		_accounts.erase(normalized)
		return {"success": false, "message": "Không thể lưu tài khoản"}
	return {"success": true, "message": "Tạo tài khoản thành công"}

func login(username: String, password: String) -> Dictionary:
	var normalized := _normalize_username(username)
	if not _accounts.has(normalized):
		return {"success": false, "message": "Không tìm thấy tài khoản"}
	var account: Dictionary = _accounts[normalized]
	if account.get("password_hash", "") != password.sha256_text():
		return {"success": false, "message": "Mật khẩu không đúng"}
	current_username = normalized
	_migrate_legacy_save_if_needed()
	return {"success": true, "message": "Đăng nhập thành công"}

func is_logged_in() -> bool:
	return current_username != ""

func get_save_path() -> String:
	if not is_logged_in():
		return ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PROFILES_DIR))
	return "%s/%s.json" % [PROFILES_DIR, _safe_profile_name(current_username)]

func _migrate_legacy_save_if_needed() -> void:
	var legacy_path := "user://savegame.json"
	var profile_path := get_save_path()
	if profile_path == "" or not FileAccess.file_exists(legacy_path) or FileAccess.file_exists(profile_path):
		return
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(legacy_path)
	var file := FileAccess.open(profile_path, FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
		file.close()

func logout() -> void:
	current_username = ""
