# Ported from: src/save.rs
# Ghi chú khác biệt:
#   - %APPDATA%\TheSkyline\save.txt -> user://save.txt (Godot tự chọn thư mục dữ liệu theo hệ điều hành).
#   - Ghi file tạm rồi đổi tên: giữ nguyên cơ chế an toàn khi tắt ngang.
#   - Sao lưu save.bak1..3, mỗi bản cách nhau tối thiểu 5 phút, giữ nguyên.
#   - Option<(SaveData, bool)> -> Array [data, from_backup] hoặc null.
#   - Các hàm trả về io::Result -> Error của Godot.
class_name Save
extends RefCounted

## Số bản sao lưu được giữ (save.bak1 là mới nhất)
const BACKUPS: int = 3
## Khoảng cách tối thiểu giữa hai lần sao lưu (giây)
const BACKUP_EVERY: float = 300.0


## Những gì được giữ lại giữa các lần chơi
class Data:
	var money: int = 0
	var hp: float = 0.0
	var ammo: int = 0
	var debt: int = 0
	var debt_t: float = 0.0
	## Thời gian giam còn lại, 0 nghĩa là không ở tù
	var jail_t: float = 0.0

	func _init(p_money: int = 0, p_hp: float = 0.0, p_ammo: int = 0, p_debt: int = 0, p_debt_t: float = 0.0, p_jail_t: float = 0.0) -> void:
		money = p_money
		hp = p_hp
		ammo = p_ammo
		debt = p_debt
		debt_t = p_debt_t
		jail_t = p_jail_t

	func equals(o: Data) -> bool:
		return money == o.money and is_equal_approx(hp, o.hp) and ammo == o.ammo and debt == o.debt and is_equal_approx(debt_t, o.debt_t) and is_equal_approx(jail_t, o.jail_t)


static func path() -> String:
	return "user://save.txt"


static func _backup_path(p: String, i: int) -> String:
	return "%s.bak%d" % [p.get_basename(), i]


## Ghi dữ liệu game ra file lưu
static func write(d: Data) -> Error:
	return write_at(path(), d)


## Trả về [dữ liệu, có phải từ bản sao lưu không] hoặc null
static func read():
	return read_at(path())


static func _load_file(p: String):
	if not FileAccess.file_exists(p):
		return null
	return parse(FileAccess.get_file_as_string(p))


## Trả về giá trị của khoá (chuỗi) hoặc null
static func _get_val(lines: Array, key: String):
	for line in lines:
		var idx: int = line.find("=")
		if idx < 0:
			continue
		var k: String = line.substr(0, idx).strip_edges()
		if k == key:
			return line.substr(idx + 1).strip_edges()
	return null


static func _int(lines: Array, key: String):
	var v = _get_val(lines, key)
	if v == null or not String(v).is_valid_int():
		return null
	var n := int(v)
	if n < 0:
		return null
	return n


static func _num(lines: Array, key: String):
	var v = _get_val(lines, key)
	if v == null or not String(v).is_valid_float():
		return null
	var f := float(v)
	if not is_finite(f) or f < 0.0:
		return null
	return f


## Đọc văn bản dạng khoá=giá trị. Trả về Data hoặc null nếu thiếu/hỏng khoá nào đó.
static func parse(text: String):
	var lines := text.split("\n")
	var money = _int(lines, "money")
	var hp = _num(lines, "hp")
	var ammo = _int(lines, "ammo")
	var debt = _int(lines, "debt")
	var debt_t = _num(lines, "debt_t")
	var jail_t = _num(lines, "jail_t")
	if money == null or hp == null or ammo == null or debt == null or debt_t == null or jail_t == null:
		return null
	return Data.new(money, hp, ammo, debt, debt_t, jail_t)


## Chép file lưu hiện tại vào bak1, đẩy các bản cũ xuống. File hỏng thì bỏ qua.
static func _backup(p: String) -> void:
	if _load_file(p) == null:
		return
	var newest := _backup_path(p, 1)
	if FileAccess.file_exists(newest):
		var age := Time.get_unix_time_from_system() - FileAccess.get_modified_time(newest)
		if age < BACKUP_EVERY:
			return
	for i in range(BACKUPS - 1, 0, -1):
		var from := _backup_path(p, i)
		if FileAccess.file_exists(from):
			DirAccess.rename_absolute(from, _backup_path(p, i + 1))
	DirAccess.copy_absolute(p, newest)


## Ghi ra file tạm rồi đổi tên, để tắt ngang không làm hỏng file cũ
static func write_at(p: String, d: Data) -> Error:
	# Sao lưu lỗi không được chặn việc lưu chính
	_backup(p)
	var text := "money=%d\nhp=%s\nammo=%d\ndebt=%d\ndebt_t=%s\njail_t=%s\n" % [d.money, d.hp, d.ammo, d.debt, d.debt_t, d.jail_t]
	var tmp := p.get_basename() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(text)
	f.close()
	return DirAccess.rename_absolute(tmp, p)


static func read_at(p: String):
	if not FileAccess.file_exists(p):
		return null
	var d = _load_file(p)
	if d != null:
		return [d, false]
	for i in range(1, BACKUPS + 1):
		var b = _load_file(_backup_path(p, i))
		if b != null:
			return [b, true]
	return null

# === End of file ===
