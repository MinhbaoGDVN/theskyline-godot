# Ported from: src/game.rs (phần công an, bắt giữ, nhà tù, dân thường, bắn súng):
# update_police, start_arrest, update_arrest, release_at_station, jail, free_from_jail,
# update_civilians, update_gun_timers, add_wanted, ray_wall, aim_ray, player_shoot
class_name GamePolice
extends RefCounted


## Công an: xuất hiện theo số sao, đuổi theo người chơi; bắt được thì chở về đồn
static func update_police(g: Game, dt: float) -> void:
	if g.stars == 0:
		g.cops.clear()
	else:
		g.cop_timer -= dt
		if g.cop_timer <= 0.0:
			g.cop_timer = 2.0
			var foot := 0
			var car := 0
			for c in g.cops:
				if c.kind == Cop.Kind.FOOT:
					foot += 1
				else:
					car += 1
			var p := g.player.pos
			if foot < g.stars * 2:
				g.cops.append(Cop.spawn(p, Cop.Kind.FOOT))
			elif car < g.stars:
				g.cops.append(Cop.spawn(p, Cop.Kind.CAR))
		var pp := g.player.pos
		for c in g.cops:
			var speed := 14.0 if c.kind == Cop.Kind.CAR else 6.0
			c.drive(dt, pp, speed, g.city)
		if not g.riding and g.arrest == Police.Arrest.FREE:
			var caught := false
			for c in g.cops:
				if Vector2(c.pos.x - pp.x, c.pos.z - pp.z).length() < 3.0:
					caught = true
					break
			if caught:
				start_arrest(g)
	if g.debt > 0 and g.arrest == Police.Arrest.FREE:
		g.debt_t -= dt
		if g.debt_t <= 0.0:
			jail(g)


## Bị bắt: xe cảnh sát đưa về đồn, người chơi nằm trong xe (không dịch chuyển)
static func start_arrest(g: Game) -> void:
	g.arrest = Police.Arrest.CARRIED
	g.cops.clear()
	var p := g.player.pos
	var car := Cop.spawn(p, Cop.Kind.CAR)
	car.pos = p + Vector3(3.0, 0.0, 0.0)
	car.carrying = true
	g.cops.append(car)
	g.notify("Bị bắt! Đang chở về đồn", 3.0)


static func update_arrest(g: Game, dt: float, c: Controls) -> void:
	match g.arrest:
		Police.Arrest.CARRIED:
			var door := GameWorld.station_door()
			var arrived := false
			var at: Vector3 = g.player.pos
			var found: Cop = null
			for cop in g.cops:
				if cop.carrying:
					found = cop
					break
			if found != null:
				found.drive(dt, door, 14.0, g.city)
				at = found.pos
				arrived = Vector2(found.pos.x - door.x, found.pos.z - door.z).length() < 6.0
			else:
				arrived = true
			g.player.teleport(at)
			if arrived:
				release_at_station(g)
		Police.Arrest.JAILED:
			# Trong tù vẫn đi lại được, nhưng không ra khỏi tường
			g.player.update(dt, c.up, c.down, c.left, c.right, c.run, g.city)
			var m := Game.PRISON_CENTER
			var lim := Game.PRISON_HALF - 1.5
			var p: Vector3 = g.player.pos
			var inside := Vector3(clampf(p.x, m.x - lim, m.x + lim), 0.0, clampf(p.z, m.z - lim, m.z + lim))
			g.player.teleport(inside)
			g.jail_t -= dt
			if g.jail_t <= 0.0:
				free_from_jail(g)


## Đến đồn: trừ phạt (không âm), phần còn thiếu thành nợ có thời hạn
static func release_at_station(g: Game) -> void:
	var pay := mini(g.player.money, Game.FINE)
	g.player.money -= pay
	g.debt = Game.FINE - pay
	g.cops.clear()
	g.stars = 0
	g.star_t = 0.0
	g.arrest = Police.Arrest.FREE
	g.riding = false
	g.player.teleport(GameWorld.station_door())
	if g.debt > 0:
		g.debt_t = Game.DEBT_TIME
		g.notify("Nợ phạt %d $: nhặt tiền trong 15 phút" % g.debt, 4.0)
	else:
		g.notify("Đã nộp phạt, được thả", 3.0)


## Hết thời hạn trả nợ: bị giam 5 phút
static func jail(g: Game) -> void:
	g.arrest = Police.Arrest.JAILED
	g.jail_t = Game.JAIL_TIME
	g.cops.clear()
	g.stars = 0
	g.star_t = 0.0
	var m := Game.PRISON_CENTER
	g.player.teleport(Vector3(m.x, 0.0, m.z))
	g.notify("Hết hạn trả nợ, bị giam 5 phút", 4.0)


static func free_from_jail(g: Game) -> void:
	g.arrest = Police.Arrest.FREE
	g.debt = 0
	g.debt_t = 0.0
	var m := Game.PRISON_CENTER
	g.player.teleport(Vector3(m.x, 0.0, m.z - Game.PRISON_HALF - 4.0))
	g.notify("Đã ra tù", 3.0)


## Dân thường đi lại quanh người chơi; xác nằm lại rồi biến mất; xa quá thì bỏ
static func update_civilians(g: Game, dt: float) -> void:
	for c in g.civs:
		c.update(dt, g.city)
	var p := g.player.pos
	var kept: Array = []
	for c in g.civs:
		if c.dead:
			if c.dead_t < Civilian.CORPSE_TIME:
				kept.append(c)
		elif (c.pos - p).length() < 230.0:
			kept.append(c)
	g.civs = kept

	g.civ_timer -= dt
	if g.civ_timer <= 0.0:
		g.civ_timer = 0.5
		var alive := 0
		for c in g.civs:
			if not c.dead:
				alive += 1
		if alive < Quality.civ_target():
			for _k in range(5):
				var nc := Civilian.spawn_near(p)
				var d := (nc.pos - p).length()
				if d > 25.0 and d < 160.0 and not g.city.hit(Vector2(nc.pos.x, nc.pos.z), 0.5, 1.0):
					g.civs.append(nc)
					break


static func update_gun_timers(g: Game, dt: float) -> void:
	g.fire_cd = maxf(g.fire_cd - dt, 0.0)
	if g.reload_t > 0.0:
		g.reload_t -= dt
		if g.reload_t <= 0.0:
			g.reload_t = 0.0
			g.ammo = Game.MAG
	if g.star_t > 0.0:
		g.star_t -= dt
		if g.star_t <= 0.0 and g.stars > 0:
			g.stars -= 1
			g.star_t = 40.0 if g.stars > 0 else 0.0


## Tăng sao truy nã (tối đa 5), mỗi lần đều làm mới thời gian giảm sao
static func add_wanted(g: Game, n: int) -> void:
	g.stars = mini(g.stars + n, 5)
	g.star_t = 40.0


## Khoảng cách tới tường đầu tiên dọc tia bắn (nếu có). Trả về float hoặc null.
static func ray_wall(g: Game, o: Vector3, d: Vector3, rng: float):
	var t := 0.5
	while t < rng:
		var p := o + d * t
		if g.city.hit(Vector2(p.x, p.z), 0.05, p.y):
			return t
		t += 0.5
	return null


## Tia bắn từ camera qua con trỏ chuột: [điểm gốc, hướng chuẩn hoá]
static func aim_ray(g: Game) -> Array:
	var mouse := g.get_viewport().get_mouse_position()
	var origin := g.cam.global_position
	var dir := g.cam.project_ray_normal(mouse)
	return [origin, dir]


## Bắn một viên về phía con trỏ chuột: trúng dân thường đầu tiên trên tia (nếu không bị tường chắn)
static func player_shoot(g: Game) -> void:
	if not g.gun_equipped or g.ammo == 0 or g.reload_t > 0.0 or g.fire_cd > 0.0:
		return
	g.ammo -= 1
	g.fire_cd = 0.25
	var h := g.player.heading
	var f := Vector3(sin(h), 0.0, cos(h))
	var r := Vector3(cos(h), 0.0, -sin(h))
	var muzzle := g.player.pos + Vector3(0.0, 1.25, 0.0) + f * 0.5 + r * 0.36
	var ray := aim_ray(g)
	var d: Vector3 = ray[1]
	var rng := 400.0
	var wall = ray_wall(g, muzzle, d, rng)
	var best_i := -1
	var best_t := 0.0
	for i in range(g.civs.size()):
		var t = g.civs[i].ray_hit(muzzle, d, rng)
		if t != null and (best_i < 0 or t < best_t):
			best_i = i
			best_t = t
	var end: Vector3 = muzzle + d * float(wall if wall != null else rng)
	if best_i >= 0 and (wall == null or best_t < wall):
		end = muzzle + d * best_t
		g.civs[best_i].dead = true
		g.civs[best_i].dead_t = 0.0
		Combat.burst(g.particles, end, 15, 8.0)
		add_wanted(g, 1)
		g.notify("Bạn vừa bắn dân thường! Bị truy nã", 2.5)
	g.tracers.append([muzzle, end, 0.08])
	Combat.burst(g.particles, muzzle, 4, 3.0)

# === End of file ===
