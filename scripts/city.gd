# Ported from: src/city.rs
# Ghi chú khác biệt:
#   - City là Node3D để tự quản lý các MeshInstance3D (đường, nhà, bóng), thay cho
#     danh sách Mesh mà game.rs phải tự vẽ.
#   - City::generate() -> hàm generate() (instance), gọi sau khi add_child.
#   - Hàm trả về Option<f32> -> trả về null khi không có tòa nào.
#   - Tham số `seed` đổi thành `seed_v` vì `seed` là hàm có sẵn của GDScript.
#   - Bóng đổ gom lại thành một mesh, cập nhật mỗi khi công trình thay đổi.
class_name City
extends Node3D

const BUILDING_COLORS: Array = [
	Color(0.85, 0.83, 0.78),
	Color(0.72, 0.76, 0.81),
	Color(0.88, 0.71, 0.54),
	Color(0.56, 0.65, 0.72),
	Color(0.79, 0.66, 0.65),
	Color(0.65, 0.72, 0.62),
	Color(0.94, 0.93, 0.91),
]
const GLASS := Color(0.2, 0.3, 0.42)
const LIT := Color(1.0, 0.86, 0.5)

## Nửa chiều rộng lối vào nhà (m)
const DOOR_HALF: float = 3.0

var roads: Array = []
var buildings: Array = []
var _shadow_node: MeshInstance3D = null
## Bóng của từng ô nhà
var _shadow_cells: Dictionary = {}
## Mỗi ô 3x3 khối là một mesh duy nhất. Ô (Vector2i) -> MeshInstance3D
var _cell_nodes: Dictionary = {}
## Các ô cần dựng lại, thực hiện ở _process
var _dirty: Dictionary = {}
## Tăng mỗi khi danh sách nhà thay đổi
var revision: int = 0
const CELL_SIZE: float = Config.BLOCK * 1.0


static func is_lit(i: int, j: int, seed_v: int) -> bool:
	return posmod(i * 31 + j * 17 + seed_v, 9) == 0


## Một ô cửa sổ: tứ giác đứng nằm trên mặt tòa nhà
static func window(out: MeshBuilder, center: Vector3, along: Vector3, normal: Vector3, lit: bool) -> void:
	var up := Vector3(0.0, 1.1, 0.0)
	var col := LIT if lit else GLASS
	Render.quad(out, [center - along - up, center + along - up, center + along + up, center - along + up], normal, col)


## Toàn bộ đỉnh của một tòa: chân đế, thân, mái, cửa sổ

## Trả về đỉnh thân nhà. Cửa sổ ghi vào `win` nếu có, không thì vào chung đỉnh thân.
static func building_verts(c: Vector3, s: Vector3, rgb: Color, dim: float, win = null) -> MeshBuilder:
	var v := MeshBuilder.new()
	var wdst: MeshBuilder = win if win != null else v
	var hx := s.x * 0.5
	var hz := s.z * 0.5

	Render.push_box(v, Vector3(c.x, 0.7, c.z), Vector3(s.x + 0.6, 1.4, s.z + 0.6), Color(0.35, 0.35, 0.37))
	House.body(v, c, s, Color(rgb.r * dim, rgb.g * dim, rgb.b * dim))

	var roof_y := c.y + s.y * 0.5 + 0.4
	if s.y > 40.0:
		Render.push_box(v, Vector3(c.x, roof_y + 1.5, c.z), Vector3(s.x * 0.4, 3.0, s.z * 0.4), Color(0.6, 0.62, 0.66))

	var seed_v := int(c.x * 7.0) + int(c.z * 13.0)
	var nx := maxi(floori((s.x - 2.0) / 4.0) + 1, 1)
	var nz := maxi(floori((s.z - 2.0) / 4.0) + 1, 1)
	var ny := clampi(floori((s.y - 4.0) / 4.0) + 1, 1, 30)

	for j in range(ny):
		var y := 3.0 + j * 4.0
		for i in range(nx):
			var x := c.x - hx + 2.0 + i * 4.0
			window(wdst, Vector3(x, y, c.z + hz + 0.12), Vector3(1, 0, 0), Vector3(0, 0, 1), is_lit(i, j, seed_v))
			window(wdst, Vector3(x, y, c.z - hz - 0.12), Vector3(1, 0, 0), Vector3(0, 0, -1), is_lit(i, j, seed_v + 1))
		for k in range(nz):
			var z := c.z - hz + 2.0 + k * 4.0
			window(wdst, Vector3(c.x + hx + 0.12, y, z), Vector3(0, 0, 1), Vector3(1, 0, 0), is_lit(k, j, seed_v + 2))
			window(wdst, Vector3(c.x - hx - 0.12, y, z), Vector3(0, 0, 1), Vector3(-1, 0, 0), is_lit(k, j, seed_v + 3))
	return v


static func make_building(c: Vector2, hw: float, hd: float) -> Building:
	var h: float
	if Config.rnd(0.0, 1.0) < 0.1:
		h = Config.rnd(90.0, 150.0)
	else:
		h = Config.rnd(12.0, 62.0)
	var idx := mini(int(Config.rnd(0.0, BUILDING_COLORS.size())), BUILDING_COLORS.size() - 1)
	var rgb: Color = BUILDING_COLORS[idx]
	# Mỗi toà một sắc độ hơi khác, để thành phố không lặp một màu
	var tint := Config.rnd(0.92, 1.04)
	rgb = Color(minf(rgb.r * tint, 1.0), minf(rgb.g * tint, 1.0), minf(rgb.b * tint, 1.0))
	var center := Vector3(c.x, h * 0.5, c.y)
	var size := Vector3(hw * 2.0, h, hd * 2.0)
	var mn := c - Vector2(hw, hd)
	var mx := c + Vector2(hw, hd)

	var shadow := MeshBuilder.new()
	Shadow.push_shadow(shadow, Shadow.box_corners(Vector3(mn.x, 0.0, mn.y), Vector3(mx.x, h, mx.y)))

	var b := Building.new()
	b.min = mn
	b.max = mx
	b.top = h
	b.rgb = rgb
	b.hp = Config.BUILDING_HP
	var win := MeshBuilder.new()
	b.verts = building_verts(center, size, rgb, 1.0, win)
	b.win = win
	b.shadow = shadow
	b.center = center
	b.size = size
	return b


## Dựng toàn bộ thành phố: mặt đất, lưới đường, vỉa hè, công viên và nhà
func generate() -> void:
	var batch := Batch.new()
	var grass := Color(0.5, 0.85, 0.3)
	var sidewalk := Color(0.72, 0.72, 0.74)
	var park := Color(0.3, 0.8, 0.3)

	batch.push_box(Vector3(0.0, -0.05, 0.0), Vector3(4000.0, 0.1, 4000.0), grass)

	var len_v := 2.0 * Config.EXT
	var road_verts := MeshBuilder.new()
	var lines: Array = []
	for k in range(-Config.GRID_N, Config.GRID_N + 1):
		lines.append(k * Config.BLOCK)
	Road.grid_roads(road_verts, lines, len_v, Config.ROAD)

	var size_v := Config.BLOCK - Config.ROAD
	# Trang trí đường phố: cây trong công viên, cột đèn ở vỉa hè
	var street := MeshBuilder.new()
	var half_v := size_v * 0.5 - 2.5
	for i in range(-Config.GRID_N, Config.GRID_N):
		for j in range(-Config.GRID_N, Config.GRID_N):
			var c := Vector2((i + 0.5) * Config.BLOCK, (j + 0.5) * Config.BLOCK)

			if not (i == 0 and j == 0) and Config.rnd(0.0, 1.0) < 0.15:
				batch.push_box(Vector3(c.x, 0.05, c.y), Vector3(size_v, 0.1, size_v), park)
				for t in [Vector2(-14.0, -12.0), Vector2(10.0, 14.0), Vector2(14.0, -8.0)]:
					var tp := Vector3(c.x + t.x, 0.1, c.y + t.y)
					Props.tree(street, Transform3D.IDENTITY, tp, Color(0.18, 0.45 + 0.1 * float(posmod(i + j, 3)), 0.2))
				continue
			batch.push_box(Vector3(c.x, 0.05, c.y), Vector3(size_v, 0.1, size_v), sidewalk)
			# Một cột đèn ở một góc vỉa hè, luân phiên theo ô
			var corners := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
			if posmod(i + j, 2) == 0:
				var k := posmod(i * 3 + j * 5, 4)
				var lp := Vector3(c.x + corners[k].x * half_v, 0.1, c.y + corners[k].y * half_v)
				Props.lamp(street, Transform3D.IDENTITY, lp)

			# Cờ ở góc đối diện cột đèn (một phần ba số ô) và cây ở góc kế bên (một phần tư số ô)
			var kf := posmod(posmod(i * 3 + j * 5, 4) + 2, 4)
			if posmod(i + j, 3) == 0:
				Props.push_obj(street, "street_flag", Transform3D(Basis(), Vector3(c.x + corners[kf].x * half_v, 0.1, c.y + corners[kf].y * half_v)))
			var kt := posmod(posmod(i * 3 + j * 5, 4) + 1, 4)
			if posmod(i * 2 + j, 4) == 1:
				Props.tree(street, Transform3D.IDENTITY, Vector3(c.x + corners[kt].x * half_v, 0.1, c.y + corners[kt].y * half_v), Color(0.2, 0.6, 0.25))

			if Config.rnd(0.0, 1.0) < 0.5:
				_register(make_building(c, Config.rnd(8.0, 26.0), Config.rnd(8.0, 26.0)))
			else:
				for dx in [-16.0, 16.0]:
					_register(make_building(c + Vector2(dx, 0.0), Config.rnd(6.0, 14.0), Config.rnd(8.0, 20.0)))

	for m in batch.finish():
		_add_road_mesh(m)
	for m in Render.chunk_meshes(road_verts):
		_add_road_mesh(m)
	if street.size() > 0:
		_add_road_mesh(Render.mesh_from(street))
	refresh_shadows()


func _add_road_mesh(m: ArrayMesh) -> void:
	roads.append(m)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Render.vertex_material()
	add_child(mi)


## Thêm một tòa vào thành phố và tạo node hiển thị cho nó
func _register(b: Building) -> void:
	buildings.append(b)
	b.cell = _cell_of(b.center)
	_mark(b.cell)
	revision += 1


func _cell_of(c: Vector3) -> Vector2i:
	return Vector2i(floori(c.x / CELL_SIZE), floori(c.z / CELL_SIZE))


func _mark(cell: Vector2i) -> void:
	_dirty[cell] = true


func _process(_delta: float) -> void:
	if not _dirty.is_empty():
		_flush()


## Áp dụng mức chất lượng hiện tại cho các ô nhà đã dựng (khoảng hiển thị và bóng)
func refresh_quality() -> void:
	for cell in _cell_nodes.keys():
		_cell_nodes[cell].visibility_range_end = Quality.draw_dist()
	for cell in _shadow_cells.keys():
		_shadow_cells[cell].visible = Quality.shadows_on()
		_shadow_cells[cell].visibility_range_end = Quality.draw_dist()


## Dựng lại mesh của các ô bẩn
func _flush() -> void:
	for cell in _dirty.keys():
		_rebuild_cell(cell)
	_dirty.clear()


func _rebuild_cell(cell: Vector2i) -> void:
	var full := MeshBuilder.new()
	for b in buildings:
		if b.cell == cell:
			full.append_builder(b.verts)
			full.append_builder(b.win)
	if full.size() == 0:
		_drop_cell_node(_cell_nodes, cell)
		return
	_set_cell_node(_cell_nodes, cell, full, 0.0, Quality.draw_dist())


func _set_cell_node(nodes: Dictionary, cell: Vector2i, mb: MeshBuilder, vis_begin: float, vis_end: float) -> void:
	if not nodes.has(cell):
		var mi := MeshInstance3D.new()
		mi.material_override = Render.building_material()
		add_child(mi)
		nodes[cell] = mi
	var node: MeshInstance3D = nodes[cell]
	node.visibility_range_begin = vis_begin
	node.visibility_range_end = vis_end
	node.mesh = Render.mesh_from(mb)


func _drop_cell_node(nodes: Dictionary, cell: Vector2i) -> void:
	if nodes.has(cell):
		nodes[cell].queue_free()
		nodes.erase(cell)


## Điểm p (mặt phẳng xz), bán kính r: đỉnh cao nhất của các toà bao quanh, hoặc null nếu không có
func roof_top(p: Vector2, r: float):
	var best = null
	for b in buildings:
		if p.x + r > b.min.x and p.x - r < b.max.x and p.y + r > b.min.y and p.y - r < b.max.y:
			best = b.top if best == null else maxf(best, b.top)
	return best


## Điểm p (mặt phẳng xz), bán kính r, độ cao y có chạm tòa nhà không
func hit(p: Vector2, r: float, y: float) -> bool:
	for b in buildings:
		# Lối vào: nhà thường có một hành lang rộng 6 m từ mặt đường vào trong, không chặn người
		if b.hp < 1.0e5 and absf((b.min.x + b.max.x) * 0.5 - p.x) + r < DOOR_HALF:
			continue
		if y < b.top and p.x + r > b.min.x and p.x - r < b.max.x and p.y + r > b.min.y and p.y - r < b.max.y:
			return true
	return false


## Độ cao nóc của nhà chứa điểm p (nếu có), dùng để đứng trên nóc. Trả về null nếu không có.
func roof_at(p: Vector2):
	var best = null
	for b in buildings:
		if p.x >= b.min.x and p.x <= b.max.x and p.y >= b.min.y and p.y <= b.max.y:
			best = b.top if best == null else maxf(best, b.top)
	return best


## Gây sát thương tòa nhà gần điểm nổ. Trả về [tâm, đỉnh] của các tòa đã sập.
func damage(p: Vector2) -> Array:
	var dead: Array = []
	for i in range(buildings.size()):
		var b = buildings[i]
		if b.hp >= 1.0e5:
			continue
		var d := p.distance_to(p.clamp(b.min, b.max))
		if d < Config.BLAST_RADIUS:
			b.hp -= Config.DIRECT_DAMAGE * (1.0 - d / Config.BLAST_RADIUS)
			if b.hp <= 0.0:
				dead.append(i)
			else:
				b.rebake()
				_mark(b.cell)
	var debris: Array = []
	dead.reverse()
	for i in dead:
		var b = buildings[i]
		buildings.remove_at(i)
		debris.append([b.center, b.top])
		_mark(b.cell)
	revision += 1
	_flush()
	refresh_shadows()
	return debris


## Công trình tùy chỉnh có cửa sổ suốt chiều cao
func add_custom(c: Vector2, hw: float, hd: float, h: float, rgb: Color, hp: float) -> void:
	add_band(c, hw, hd, 0.0, h, rgb, hp, 0.0)


## Khối trơn không cửa sổ
func add_plain(c: Vector2, hw: float, hd: float, h: float, rgb: Color, hp: float) -> void:
	add_band(c, hw, hd, 0.0, h, rgb, hp, INF)


## Khối từ độ cao y0 đến y1. Cửa sổ chỉ vẽ ở các tầng có độ cao từ win_from trở lên.
func add_band(c: Vector2, hw: float, hd: float, y0: float, y1: float, rgb: Color, hp: float, win_from: float) -> void:
	var center := Vector3(c.x, (y0 + y1) * 0.5, c.y)
	var size := Vector3(hw * 2.0, y1 - y0, hd * 2.0)
	var mn := c - Vector2(hw, hd)
	var mx := c + Vector2(hw, hd)
	var shadow := MeshBuilder.new()
	Shadow.push_shadow(shadow, Shadow.box_corners(Vector3(mn.x, 0.0, mn.y), Vector3(mx.x, y1, mx.y)))
	var v := MeshBuilder.new()
	Render.push_box(v, center, size, rgb)
	var win := MeshBuilder.new()
	band_windows(win, c, hw, hd, y0, y1, win_from)

	var b := Building.new()
	b.min = mn
	b.max = mx
	b.top = y1
	b.rgb = rgb
	b.hp = hp
	b.verts = v
	b.win = win
	b.shadow = shadow
	b.center = center
	b.size = size
	_register(b)


## Khối với mesh tự cung cấp (dùng cho tường OBJ). Va chạm theo khung min-max.
func add_verts(mn: Vector2, mx: Vector2, top: float, rgb: Color, hp: float, verts: MeshBuilder) -> void:
	var center := Vector3((mn.x + mx.x) * 0.5, top * 0.5, (mn.y + mx.y) * 0.5)
	var size := Vector3(mx.x - mn.x, top, mx.y - mn.y)
	var shadow := MeshBuilder.new()
	Shadow.push_shadow(shadow, Shadow.box_corners(Vector3(mn.x, 0.0, mn.y), Vector3(mx.x, top, mx.y)))

	var b := Building.new()
	b.min = mn
	b.max = mx
	b.top = top
	b.rgb = rgb
	b.hp = hp
	b.verts = verts
	b.shadow = shadow
	b.center = center
	b.size = size
	_register(b)


## Xóa các công trình có tâm nằm trong ô vuông quanh c (nửa cạnh half)
func clear_block(c: Vector2, half: float) -> void:
	var i := buildings.size() - 1
	while i >= 0:
		var b = buildings[i]
		var bc: Vector2 = (b.min + b.max) * 0.5
		# Giữ lại nếu nằm ngoài ô (một trong hai trục vượt half), giống retain() của Rust
		if absf(bc.x - c.x) <= half and absf(bc.y - c.y) <= half:
			buildings.remove_at(i)
			_mark(b.cell)
			revision += 1
		i -= 1
	_flush()
	refresh_shadows()


## Cập nhật một mesh gom toàn bộ bóng đổ của thành phố
func refresh_shadows() -> void:
	# Bóng gom theo ô (như mesh nhà) để ô ở xa được cull theo khoảng hiển thị, không tô bóng toàn thành phố
	var per_cell: Dictionary = {}
	for b in buildings:
		if not per_cell.has(b.cell):
			per_cell[b.cell] = MeshBuilder.new()
		per_cell[b.cell].append_builder(b.shadow)
	for cell in _shadow_cells.keys():
		if not per_cell.has(cell):
			_shadow_cells[cell].queue_free()
			_shadow_cells.erase(cell)
	for cell in per_cell.keys():
		var mb: MeshBuilder = per_cell[cell]
		if not _shadow_cells.has(cell):
			var mi := MeshInstance3D.new()
			mi.material_override = Shadow.get_material()
			mi.visibility_range_end = Quality.draw_dist()
			add_child(mi)
			_shadow_cells[cell] = mi
		_shadow_cells[cell].mesh = Render.mesh_from(mb)
	if _shadow_node != null:
		_shadow_node.visible = false
	_shadow_node = null


## Cửa sổ cho một khối, chỉ ở các tầng có độ cao >= win_from
static func band_windows(out: MeshBuilder, c: Vector2, hw: float, hd: float, y0: float, y1: float, win_from: float) -> void:
	var seed_v := int(c.x * 7.0) + int(c.y * 13.0)
	var nx := maxi(floori((2.0 * hw - 2.0) / 4.0) + 1, 1)
	var nz := maxi(floori((2.0 * hd - 2.0) / 4.0) + 1, 1)
	var y := y0 + 3.0
	var j := 0
	while y <= y1 - 2.0:
		if y >= win_from:
			for i in range(nx):
				var x := c.x - hw + 2.0 + i * 4.0
				window(out, Vector3(x, y, c.y + hd + 0.12), Vector3(1, 0, 0), Vector3(0, 0, 1), is_lit(i, j, seed_v))
				window(out, Vector3(x, y, c.y - hd - 0.12), Vector3(1, 0, 0), Vector3(0, 0, -1), is_lit(i, j, seed_v + 1))
			for k in range(nz):
				var z := c.y - hd + 2.0 + k * 4.0
				window(out, Vector3(c.x + hw + 0.12, y, z), Vector3(0, 0, 1), Vector3(1, 0, 0), is_lit(k, j, seed_v + 2))
				window(out, Vector3(c.x - hw - 0.12, y, z), Vector3(0, 0, 1), Vector3(-1, 0, 0), is_lit(k, j, seed_v + 3))
		y += 4.0
		j += 1

## Thêm các mesh phẳng (đường, vỉa hè, khu vực) vào thành phố
func add_flat_meshes(meshes: Array) -> void:
	for m in meshes:
		_add_road_mesh(m)

# === End of file ===
