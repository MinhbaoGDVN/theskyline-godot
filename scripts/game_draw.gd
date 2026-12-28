# Ported from: src/game.rs, hàm draw (phần 3D).
# Ghi chú khác biệt:
#   - Rust dựng vertex mới mỗi frame và gọi draw_mesh. Godot làm giống vậy:
#     mọi hình động (xe, người, dân, đạn, hạt, cửa hàng...) gom vào một MeshBuilder
#     rồi gán lên dynamic_node.
#   - Nhà và đường là node tĩnh (City). Nhà được bật/tắt theo tầm nhìn như bản Rust.
#   - Bóng đổ gom vào shadow_node, dùng vật liệu của Shadow.
#   - Đường vệt đạn dùng ImmediateMesh (PRIMITIVE_LINES).
#   - Bầu trời và mặt trời vẽ trong game_hud.gd (CanvasItem) vì Godot không có clear_background.
class_name GameDraw
extends RefCounted


## Vẽ một khối đã xoay/tịnh tiến bằng Transform3D
static func _box_xf(out: MeshBuilder, xf: Transform3D, c: Vector3, s: Vector3, rgb: Color) -> void:
	Render.push_box_xf(out, xf, c, s, rgb)


static func draw(g: Game, delta: float) -> void:
	if not g.riding:
		var rs := g.player.render_state(g.alpha)
		g.cam.follow(minf(delta, 0.05), rs[0], rs[1])
	g.cam.apply_camera()

	# Nhà nằm trong các ô mesh của City: Godot tự cull theo khung nhìn (AABB) và khoảng cách.
	_draw_shadows(g)
	_draw_dynamic(g)
	_draw_tracers(g)


static func _draw_shadows(g: Game) -> void:
	g.shadow_node.visible = Quality.shadows_on()
	if not Quality.shadows_on():
		g.shadow_node.mesh = null
		return
	# Bóng nhà do City vẽ bằng node riêng (City.refresh_shadows). Ở đây chỉ vẽ bóng vật thể động,
	# tránh vẽ bóng nhà hai lần làm vùng bóng bị đậm sai.
	var sh := MeshBuilder.new()
	for v in g.vehicles:
		var model: Models.Model = g.models.of(v.kind)
		if model.parts.is_empty():
			continue
		var vb: Array = GameWorld.vehicle_bounds(v)
		if not g.cam.visible(vb[0], vb[1] + Game.SHADOW_MARGIN):
			continue
		var bnds: Array = model.bounds()
		var m: Transform3D = v.transform()
		var corners := Shadow.box_corners(bnds[0], bnds[1])
		var mapped: Array = []
		for p in corners:
			mapped.append(m * p)
		Shadow.push_shadow(sh, mapped)
	var car_b: Array = g.models.get_car().bounds()
	for n in g.traffic:
		var center: Vector3 = n.position() + Vector3(0.0, 1.0, 0.0)
		if not g.cam.visible(center, 4.0 + Game.SHADOW_MARGIN):
			continue
		var m2: Transform3D = n.transform()
		var corners2 := Shadow.box_corners(car_b[0], car_b[1])
		var mapped2: Array = []
		for p in corners2:
			mapped2.append(m2 * p)
		Shadow.push_shadow(sh, mapped2)
	g.shadow_node.mesh = Render.mesh_from(sh) if sh.size() > 0 else null


static func _draw_dynamic(g: Game) -> void:
	var verts := MeshBuilder.new()

	# Xe NPC: đặt các xe trong tầm nhìn lên đầu MultiMesh, số lượng hiển thị = số xe đó
	var mm := g.traffic_mm.multimesh
	var k := 0
	for n in g.traffic:
		if k >= mm.instance_count:
			break
		var pos_n: Vector3 = n.position()
		if g.cam.visible(pos_n + Vector3(0.0, 1.0, 0.0), 4.0):
			mm.set_instance_transform(k, n.transform())
			k += 1
	mm.visible_instance_count = k

	# Xe của người chơi: scene OBJ; trực thăng vẫn vẽ bằng CPU vì chưa có scene
	for i in range(g.vehicles.size()):
		var v: Vehicle = g.vehicles[i]
		var vb: Array = GameWorld.vehicle_bounds(v)
		var vn = g.vehicle_nodes[i]
		var vis_v: bool = g.cam.visible(vb[0], vb[1])
		if vn != null:
			vn.visible = vis_v
			if vis_v:
				vn.transform = v.transform()
		elif vis_v:
			var model: Models.Model = g.models.of(v.kind)
			if model.parts.is_empty():
				Render.push_box(verts, v.pos + Vector3(0.0, 1.0, 0.0), Vector3(2.2, 1.6, 4.2), Color(0.9, 0.2, 0.2))
			else:
				Render.push_model(verts, model.parts, v.transform())

	for c in g.cops:
		if g.cam.visible(c.pos, 3.0):
			c.draw(verts, g.models)

	if not g.riding and g.arrest == Police.Arrest.FREE:
		var ray := GamePolice.aim_ray(g)
		var aim: Vector3 = ray[1]
		var pitch := asin(clampf(aim.y, -1.0, 1.0))
		g.player.draw(verts, g.alpha, g.gun_equipped, pitch)

	for civ in g.civs:
		if g.cam.visible(civ.pos, 2.0):
			civ.draw(verts)

	for c in g.coins:
		if g.cam.visible(c, 2.0):
			Render.push_box(verts, c, Vector3(0.9, 0.9, 0.25), Color(1.0, 0.8, 0.2))

	for s in g.shells:
		Render.push_box(verts, s.pos, Vector3.ONE * 0.7, Color(1.0, 0.8, 0.2))
	for p in g.particles:
		Render.push_box(verts, p.pos, Vector3.ONE * 0.7, p.rgb)

	for s in GameShop.shops(g):
		if not g.cam.visible(s.pos, 6.0):
			continue
		# Tạp hoá nông thôn: đường nối từ đường lưới (x = 480) tới cửa hàng
		if s.kind == GameShop.ShopKind.AMMO:
			var x0 := 490.0
			var x1: float = s.pos.x - 1.5
			Render.push_box(verts, Vector3((x0 + x1) * 0.5, 0.12, s.pos.z), Vector3(x1 - x0, 0.04, 8.0), Color(0.25, 0.25, 0.28))
		var roof := Color(0.5, 0.35, 0.2) if s.kind == GameShop.ShopKind.AMMO else Color(0.7, 0.15, 0.1)
		Render.push_box(verts, s.pos + Vector3(0.0, 1.5, 0.0), Vector3(3.0, 3.0, 3.0), Color(0.9, 0.85, 0.7))
		Render.push_box(verts, s.pos + Vector3(0.0, 3.1, 0.0), Vector3(3.6, 0.4, 3.6), roof)
		Render.push_box(verts, s.pos + Vector3(-1.6, 3.6, 0.0), Vector3(0.2, 0.6, 3.0), roof)

	if g.job != null:
		Render.push_box(verts, g.job.target + Vector3(0.0, 20.0, 0.0), Vector3(2.0, 40.0, 2.0), Color(0.2, 0.9, 0.5))

	# Cánh quạt trực thăng quay
	var spin := Time.get_ticks_msec() / 1000.0 * 18.0
	for v in g.vehicles:
		if v.kind == Vehicle.Kind.HELI and g.cam.visible(v.pos, 8.0):
			var m: Transform3D = v.transform() * Transform3D(Basis(), Vector3(0.0, 3.25, 0.0)) * Transform3D(Basis(Vector3.UP, spin), Vector3.ZERO)
			_box_xf(verts, m, Vector3.ZERO, Vector3(9.0, 0.08, 0.35), Color(0.1, 0.1, 0.1))
			_box_xf(verts, m, Vector3.ZERO, Vector3(0.35, 0.08, 9.0), Color(0.1, 0.1, 0.1))

	if g.mission != null:
		var t: Vector3 = g.mission
		if g.cam.visible(t, 40.0):
			Render.push_box(verts, t + Vector3(0.0, 30.0, 0.0), Vector3(3.0, 60.0, 3.0), Color(1.0, 0.85, 0.2))

	var bp := GameWorld.board_pos()
	if g.cam.visible(bp, 6.0):
		Render.push_box(verts, bp + Vector3(0.0, 1.5, 0.0), Vector3(2.0, 3.0, 2.0), Color(0.5, 0.5, 0.55))
		Render.push_box(verts, bp + Vector3(0.0, 3.2, 0.0), Vector3(2.4, 0.6, 0.3), Color(1.0, 0.85, 0.2))

	# Nhà tù: tường bao và bốn tháp canh
	var pm := Game.PRISON_CENTER
	var ph := Game.PRISON_HALF
	if g.cam.visible(pm, ph * 2.5):
		var wall := Color(0.55, 0.55, 0.58)
		Render.push_box(verts, pm + Vector3(0.0, 2.5, ph), Vector3(2.0 * ph + 1.0, 5.0, 1.0), wall)
		Render.push_box(verts, pm + Vector3(0.0, 2.5, -ph), Vector3(2.0 * ph + 1.0, 5.0, 1.0), wall)
		Render.push_box(verts, pm + Vector3(ph, 2.5, 0.0), Vector3(1.0, 5.0, 2.0 * ph + 1.0), wall)
		Render.push_box(verts, pm + Vector3(-ph, 2.5, 0.0), Vector3(1.0, 5.0, 2.0 * ph + 1.0), wall)
		for corner_s in [[1.0, 1.0], [1.0, -1.0], [-1.0, 1.0], [-1.0, -1.0]]:
			var corner := pm + Vector3(corner_s[0] * (ph + 1.5), 0.0, corner_s[1] * (ph + 1.5))
			Render.push_box(verts, corner + Vector3(0.0, 5.0, 0.0), Vector3(3.0, 10.0, 3.0), Color(0.3, 0.3, 0.32))
			Render.push_box(verts, corner + Vector3(0.0, 10.5, 0.0), Vector3(3.8, 1.0, 3.8), Color(0.2, 0.2, 0.22))

	# Đường nhánh: mỗi nhà thường có một đoạn đường nối từ đường chính tới cửa
	for b in g.city.buildings:
		if b.hp >= 1.0e5:
			continue
		var cx: float = (b.min.x + b.max.x) * 0.5
		var cz: float = (b.min.y + b.max.y) * 0.5
		var block_row := floorf(cz / Config.BLOCK)
		var road_edge := block_row * Config.BLOCK + Config.ROAD * 0.5
		var len_b: float = b.min.y - road_edge
		if len_b < 0.5 or not g.cam.visible(Vector3(cx, 0.0, cz), 40.0):
			continue
		Render.push_box(verts, Vector3(cx, 0.12, road_edge + len_b * 0.5), Vector3(6.0, 0.04, len_b), Color(0.25, 0.25, 0.28))

	# Cửa vào các nhà thường (mặt hướng ra đường)
	for b in g.city.buildings:
		if b.hp >= 1.0e5:
			continue
		var dx: float = (b.min.x + b.max.x) * 0.5
		if g.cam.visible(Vector3(dx, 0.0, b.min.y), 40.0):
			Render.push_box(verts, Vector3(dx, 1.3, b.min.y - 0.16), Vector3(2.0 * City.DOOR_HALF, 2.6, 0.2), Color(0.12, 0.09, 0.07))

	if g.disasters.event != null:
		for bomb in g.disasters.event.bombs:
			var bp2: Vector3 = bomb[0]
			Render.push_box(verts, Vector3(bp2.x, 0.1, bp2.z), Vector3(6.0, 0.1, 6.0), Color(0.9, 0.1, 0.1))

	# Thang máy: hai cột và cabin di chuyển
	var info = GameWorld.lift_info(g)
	if info != null:
		var lcx: float = info[0]
		var lcz: float = info[1]
		var ltop: float = info[2]
		if g.cam.visible(Vector3(lcx, ltop * 0.5, lcz), ltop):
			for dz in [-1.6, 1.6]:
				Render.push_box(verts, Vector3(lcx, ltop * 0.5, lcz + dz), Vector3(0.3, ltop, 0.3), Color(0.5, 0.5, 0.55))
			Render.push_box(verts, Vector3(lcx, g.lift_y + 1.25, lcz), Vector3(2.5, 2.5, 2.5), Color(0.78, 0.8, 0.84))

	g.dynamic_node.mesh = Render.mesh_from(verts) if verts.size() > 0 else null


static func _draw_tracers(g: Game) -> void:
	g.tracer_mesh.clear_surfaces()
	if g.tracers.is_empty():
		return
	g.tracer_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for tr in g.tracers:
		g.tracer_mesh.surface_set_color(Color(1.0, 0.92, 0.5, 1.0))
		g.tracer_mesh.surface_add_vertex(tr[0])
		g.tracer_mesh.surface_set_color(Color(1.0, 0.92, 0.5, 1.0))
		g.tracer_mesh.surface_add_vertex(tr[1])
	g.tracer_mesh.surface_end()

# === End of file ===
