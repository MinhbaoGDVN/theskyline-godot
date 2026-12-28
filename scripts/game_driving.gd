# Ported from: src/game.rs (phần lái xe): update_riding, try_fire, npc_collide, check_npc_hit_player,
# damage_player, refill_traffic, explode, update_coins (đã chuyển sang game_world.gd)
# Hàm tĩnh nhận Game làm tham số g. Tên hàm giữ như bản Rust.
class_name GameDriving
extends RefCounted


## Logic khi đang lái: phương tiện, bắn, va chạm. Trả về mảng điểm nổ cần xử lý (luôn rỗng như bản Rust).
static func update_riding(g: Game, dt: float, e: Edges, c: Controls) -> Array:
	if e.enter:
		GameWorld.try_exit(g)
	if e.reset:
		var i := g.active
		g.vehicles[i].reset(g.city)
		var vname: String = g.vehicles[i].name
		g.notify("Đã hồi phục %s" % vname, 2.0)

	for v in g.vehicles:
		v.cool = maxf(v.cool - dt, 0.0)

	var active := g.active
	var before: Vector3 = g.vehicles[active].pos
	var crashed: bool = g.vehicles[active].update(dt, c, g.city)
	if crashed:
		var crash_pos: Vector3 = g.vehicles[active].pos + Vector3(0.0, 1.0, 0.0)
		Combat.burst(g.particles, crash_pos, 30, 18.0)
		damage_player(g, 30.0)
		g.notify("Máy bay rơi! Nhấn R để hồi phục", 3.0)

	# Đo quãng đường đi thực tế và phát hiện va chạm (cho dev mode)
	var v: Vehicle = g.vehicles[active]
	var step_d := (v.pos - before).length()
	g.path_m += step_d
	if v.kind != Vehicle.Kind.PLANE and absf(v.speed) > 5.0 and step_d < 1e-4:
		g.bumps += 1

	g.win_t += dt
	if g.win_t >= 1.0:
		var straight: float = (g.vehicles[active].pos - g.win_start).length()
		g.straight_kmh = straight / g.win_t * 3.6
		g.path_kmh = g.path_m / g.win_t * 3.6
		g.bumps_last = g.bumps
		g.win_start = g.vehicles[active].pos
		g.win_t = 0.0
		g.path_m = 0.0
		g.bumps = 0

	try_fire(g, c)
	npc_collide(g)
	GameWorld.check_mission(g)
	if g.job != null:
		var vv: Vehicle = g.vehicles[g.active]
		var pay = g.job.update(vv.kind, vv.pos, vv.speed, g.city)
		if pay != null:
			g.player.money += int(pay)
			g.notify("Xong chuyến: +%d $" % int(pay), 3.0)
	return []


static func try_fire(g: Game, c: Controls) -> void:
	var v: Vehicle = g.vehicles[g.active]
	if v.kind != Vehicle.Kind.TANK or not c.fire or v.cool > 0.0:
		return
	v.cool = 0.8
	var dir := Vector3(sin(v.heading), 0.0, cos(v.heading))
	var muzzle := v.pos + dir * 3.6 + Vector3(0.0, 1.5, 0.0)
	g.shells.append(Combat.Shell.new(muzzle, dir * 90.0 + Vector3(0.0, 6.0, 0.0)))
	Combat.burst(g.particles, muzzle, 6, 4.0)


## Va chạm xe mặt đất với NPC: xe bật lại, NPC bị hất văng kèm hiệu ứng
static func npc_collide(g: Game) -> void:
	var active := g.active
	if g.vehicles[active].kind == Vehicle.Kind.PLANE:
		return
	var vpos: Vector3 = g.vehicles[active].pos
	const HIT_DIST: float = 3.6
	var hit_i := -1
	var hit_np := Vector3.ZERO
	var hit_dist := 0.0
	for i in range(g.traffic.size()):
		var np: Vector3 = g.traffic[i].position()
		var d := Vector2(np.x - vpos.x, np.z - vpos.z)
		var dist := d.length()
		if dist < HIT_DIST:
			hit_i = i
			hit_np = np
			hit_dist = dist
			break
	if hit_i >= 0:
		var d2 := Vector2(hit_np.x - vpos.x, hit_np.z - vpos.z)
		var dir := d2 / hit_dist if hit_dist > 1e-3 else Vector2(1.0, 0.0)
		var v: Vehicle = g.vehicles[active]
		# Đẩy xe ra khỏi NPC và bật ngược lại
		v.pos.x -= dir.x * (HIT_DIST - hit_dist)
		v.pos.z -= dir.y * (HIT_DIST - hit_dist)
		v.kmh *= -0.25
		_swap_remove(g.traffic, hit_i)
		Combat.burst(g.particles, hit_np + Vector3(0.0, 1.0, 0.0), 20, 10.0)
		damage_player(g, 15.0)
		g.notify("Tông xe!", 1.0)


## Xe NPC đâm người đi bộ
static func check_npc_hit_player(g: Game) -> void:
	if g.player.hurt_cd > 0.0:
		return
	var p := g.player.pos
	var hit := false
	for n in g.traffic:
		var q: Vector3 = n.position()
		if Vector2(q.x - p.x, q.z - p.z).length() < 2.5:
			hit = true
			break
	if hit:
		damage_player(g, 20.0)
		g.player.hurt_cd = 1.0
		g.notify("Bị xe đâm!", 1.2)


static func damage_player(g: Game, amount: float) -> void:
	g.player.hp -= amount


static func refill_traffic(g: Game, dt: float) -> void:
	g.traffic_timer -= dt
	if g.traffic_timer > 0.0:
		return
	g.traffic_timer = 1.5
	if g.traffic.size() < Quality.traffic_count():
		g.traffic.append(NpcCar.random())


## Nổ tại p: hiệu ứng, phá nhà quanh đó, xóa xe NPC trong bán kính
static func explode(g: Game, p: Vector3) -> void:
	Combat.burst(g.particles, p, 30, 18.0)
	for d in g.city.damage(Vector2(p.x, p.z)):
		Combat.burst(g.particles, d[0], 40, 14.0)
	var kept: Array = []
	for n in g.traffic:
		if n.position().distance_to(p) >= Config.BLAST_RADIUS:
			kept.append(n)
	g.traffic = kept


## Hoán đổi phần tử i với phần tử cuối rồi xóa (giống swap_remove của Rust)
static func _swap_remove(arr: Array, i: int) -> void:
	var last := arr.size() - 1
	arr[i] = arr[last]
	arr.remove_at(last)

# === End of file ===
