# Ported from: src/game.rs (phần thiên tai): update_disasters, random_building_spot
class_name GameDisasters
extends RefCounted


## Tìm một nhà thường còn đứng để làm chỗ cháy
static func random_building_spot(g: Game) -> Vector3:
	var n := g.city.buildings.size()
	for _k in range(30):
		if n == 0:
			break
		var b: Building = g.city.buildings[mini(int(floorf(Config.rnd(0.0, float(n)))), n - 1)]
		if b.hp < 1.0e5:
			var c := Vector2((b.min.x + b.max.x) * 0.5, (b.min.y + b.max.y) * 0.5)
			return Vector3(c.x, b.top, c.y)
	return Vector3.ZERO


## Chạy thiên tai đang diễn ra và kiểm tra thiên tai mới
static func update_disasters(g: Game, dt: float) -> void:
	var rolled = g.disasters.roll(dt)
	if rolled != null:
		var kind: Disasters.Kind = rolled
		var spot := random_building_spot(g) if kind == Disasters.Kind.FIRE else Vector3.ZERO
		g.disasters.start(kind, spot)
		g.notify("Cảnh báo: %s!" % Disasters.label(kind), 4.0)
		if kind == Disasters.Kind.STORM:
			g.weather.force_rain(true)

	var ev: Disasters.Event = g.disasters.event
	if ev == null:
		return
	ev.left -= dt
	ev.tick -= dt
	ev.dmg_t -= dt
	ev.flash = maxf(ev.flash - dt, 0.0)
	var p := g.player.pos
	var on_foot := not g.riding

	match ev.kind:
		Disasters.Kind.FIRE:
			if ev.tick <= 0.0:
				ev.tick = 0.15
				Combat.burst(g.particles, ev.spot, 4, 3.0)
			if ev.dmg_t <= 0.0:
				ev.dmg_t = 2.0
				for d in g.city.damage(Vector2(ev.spot.x, ev.spot.z)):
					Combat.burst(g.particles, d[0], 40, 14.0)
			var dfire := Vector2(ev.spot.x - p.x, ev.spot.z - p.z).length()
			if on_foot and dfire < 10.0:
				GameDriving.damage_player(g, 6.0 * dt)
		Disasters.Kind.STORM:
			if ev.tick <= 0.0:
				ev.tick = Config.rnd(4.0, 8.0)
				ev.flash = 0.25
				var sx := p.x + Config.rnd(-200.0, 200.0)
				var sz := p.z + Config.rnd(-200.0, 200.0)
				var s := Vector3(sx, 0.0, sz)
				Combat.burst(g.particles, s, 20, 10.0)
				for c in g.civs:
					if not c.dead and Vector2(c.pos.x - s.x, c.pos.z - s.z).length() < 3.0:
						c.dead = true
						c.dead_t = 0.0
				if on_foot and Vector2(s.x - p.x, s.z - p.z).length() < 4.0:
					GameDriving.damage_player(g, 40.0)
		Disasters.Kind.WAR:
			if ev.tick <= 0.0:
				ev.tick = 15.0
				var a := Config.rnd(0.0, TAU)
				var r := Config.rnd(40.0, 160.0)
				var target := Vector3(p.x + cos(a) * r, 0.0, p.z + sin(a) * r)
				ev.bombs.append([target, 2.5])
				g.notify("Máy bay ném bom!", 2.0)

	# Bom chiến tranh: hết thời gian cảnh báo thì nổ
	var blasts: Array = []
	var kept: Array = []
	for b in ev.bombs:
		b[1] -= dt
		if b[1] <= 0.0:
			blasts.append(b[0])
		else:
			kept.append(b)
	ev.bombs = kept

	var finished := ev.left <= 0.0
	var kind := ev.kind
	if finished:
		if kind == Disasters.Kind.STORM:
			g.weather.force_rain(false)
		g.notify("Đã kết thúc: %s" % Disasters.label(kind), 3.0)
		g.disasters.event = null
	for b in blasts:
		GameDriving.explode(g, b)

# === End of file ===
