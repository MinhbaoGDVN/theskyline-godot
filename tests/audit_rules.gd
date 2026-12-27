extends SceneTree
# Kiểm tra quy tắc gameplay lấy từ code Rust gốc.
# Chạy: Godot --headless --path . --script res://tests/audit_rules.gd
var fails: Array = []
var passes := 0
var g: Game = null
var step := 0

func check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passes += 1
	else:
		fails.append("%s %s" % [name, detail])

func _process(_d: float) -> bool:
	step += 1
	if step == 1:
		seed(7)
		g = Game.new()
		root.add_child(g)
		return false
	if step == 2:
		run_all()
		print("PASS %d  FAIL %d" % [passes, fails.size()])
		for f in fails:
			print("FAIL: " + f)
		quit()
	return false

func run_all() -> void:
	# --- hằng số (src/.config, game.rs) ---
	check("BLOCK", Config.BLOCK == 80.0)
	check("ROAD", Config.ROAD == 20.0)
	check("GRID_N", Config.GRID_N == 6)
	check("WORLD_LIMIT", Config.WORLD_LIMIT == 1900.0)
	check("BUILDING_HP", Config.BUILDING_HP == 150.0)
	check("MAG", Game.MAG == 20)
	check("FINE", Game.FINE == 500)
	check("DEBT_TIME", Game.DEBT_TIME == 900.0)
	check("JAIL_TIME", Game.JAIL_TIME == 300.0)
	check("COIN_TARGET", Game.COIN_TARGET == 40)
	check("TELEPORT_COST", Game.TELEPORT_COST == 10000000)
	check("HOSPITAL_COST", Game.HOSPITAL_COST == 100)
	check("CIV_TARGET", Civilian.CIV_TARGET == 30)
	check("CORPSE_TIME", Civilian.CORPSE_TIME == 20.0)
	check("TRAFFIC_COUNT", Config.TRAFFIC_COUNT == 16)
	check("DRAW_DIST", Config.DRAW_DIST == 1500.0)

	# --- xe: hộp số và giới hạn tốc độ (vehicle.rs) ---
	var car := Vehicle.new(Vehicle.Kind.CAR, Vector3.ZERO, 0.0)
	var c := Controls.new()
	c.up = true
	var ok_up := true
	for i in range(60):
		car.update(1.0 / 60.0, c, g.city)
	check("car gear shifts up while accelerating", car.gear >= 1, "gear=%d" % car.gear)
	check("car kmh grows", car.kmh > 0.0)
	var tops := Vehicle.gear_tops(Vehicle.Kind.CAR)
	check("car top gear 120 m/s", tops[3] == 120.0)
	c.up = false
	c.down = false
	c.brake = true
	for i in range(600):
		car.update(1.0 / 60.0, c, g.city)
	check("brake stops car", absf(car.kmh) < 0.5, "kmh=%f" % car.kmh)
	check("car stays on ground", car.pos.y == 0.0)

	# --- lên/xuống xe (game_world.try_enter) ---
	var p0: Vector3 = g.vehicles[0].pos
	g.player.pos = p0 + Vector3(2.0, 0.0, 0.0)
	g.riding = false
	GameWorld.try_enter(g)
	check("E gần xe thì lên xe", g.riding, "riding=%s" % g.riding)
	g.vehicles[g.active].speed = 0.0
	g.vehicles[g.active].kmh = 0.0
	GameWorld.try_exit(g)
	check("xuống xe khi đứng yên", not g.riding)

	# --- tiền xu (game_world.update_coins) ---
	g.riding = false
	g.debt = 0
	g.player.money = 0
	g.player.pos = Vector3(500, 0, 500)
	g.coin_timer = 10.0
	g.coins = [Vector3(500.5, 0.8, 500.0), Vector3(500.0, 0.8, 500.5), Vector3(900, 0.8, 900)]
	GameWorld.update_coins(g, 0.0)
	check("nhặt 2 xu gần thì +20", g.player.money == 20, "money=%d" % g.player.money)
	check("xu xa không bị nhặt", g.coins.size() == 1)

	# --- trả nợ bằng xu ---
	g.debt = 15
	g.player.money = 0
	g.coins = [Vector3(500.0, 0.8, 500.0)]
	GameWorld.update_coins(g, 0.0)
	check("xu trả nợ trước", g.debt == 5, "debt=%d money=%d" % [g.debt, g.player.money])

	# --- bị bắt -> đưa về đồn -> nộp phạt (game_police) ---
	g.debt = 0
	g.player.money = 300
	g.stars = 2
	GamePolice.start_arrest(g)
	check("bị bắt -> CARRIED", g.arrest == Police.Arrest.CARRIED)
	GamePolice.release_at_station(g)
	check("phạt 500, còn 300 -> nợ 200", g.debt == 200 and g.player.money == 0, "debt=%d money=%d" % [g.debt, g.player.money])
	check("về đồn xoá sao", g.stars == 0)
	check("về đồn được thả", g.arrest == Police.Arrest.FREE)

	# --- nhà tù (game_police.jail / update_arrest) ---
	GamePolice.jail(g)
	check("giam -> JAILED", g.arrest == Police.Arrest.JAILED)
	check("giam 300 giây", absf(g.jail_t - 300.0) < 1e-6)
	var c2 := Controls.new()
	for i in range(60 * 301):
		GamePolice.update_arrest(g, 1.0 / 60.0, c2)
	check("hết giam thì ra tù", g.arrest == Police.Arrest.FREE and g.debt == 0, "arrest=%d" % g.arrest)

	# --- cửa hàng (game_shop.buy) ---
	g.player.money = 1000
	g.ammo = 5
	var sh := GameShop.shops(g)
	GameShop.buy(g, sh[0])
	check("mua đạn 5000 không đủ tiền", g.ammo == 5 and g.player.money == 1000)
	g.player.money = 10000
	GameShop.buy(g, sh[0])
	check("mua đạn đầy", g.ammo == Game.MAG and g.player.money == 5000, "ammo=%d money=%d" % [g.ammo, g.player.money])

	# --- hồi sinh (game_world.respawn) ---
	g.player.money = 50
	g.player.hp = 0.0
	GameWorld.respawn(g)
	check("hồi sinh trừ 100 nhưng không âm", g.player.money == 0)
	check("hồi sinh đầy máu", g.player.hp == Player.MAX_HP)

	# --- nhiệm vụ (game_world.check_mission) ---
	g.mission = Vector3(0, 0, 0)
	var pl := Vehicle.new(Vehicle.Kind.PLANE, Vector3(500, 0, 500), 0.0)
	g.vehicles[2] = pl
	g.active = 2
	g.player.money = 0
	GameWorld.check_mission(g)
	check("nhiệm vụ không hoàn thành khi xa", g.mission != null and g.player.money == 0)

	# --- thiên tai xác suất (disasters.rs: CHANCE 1% mỗi phút) ---
	var ds := Disasters.new()
	var rolled := 0
	for i in range(200000):
		if ds.roll(1.0) != null:
			rolled += 1
	var rate := float(rolled) / (200000.0 / 60.0)
	check("tỉ lệ thiên tai khoảng 1%", absf(rate - 0.01) < 0.004, "rate=%f" % rate)

	# --- chu kỳ ngày (weather.rs) ---
	var w := Weather.new()
	w.time = 239.9
	w.update(0.5)
	check("ngày quay vòng", w.time < 1.0, "time=%f" % w.time)

	# --- lối vào nhà (City.hit DOOR_HALF) ---
	var b: Building = g.city.buildings[0]
	var cx := (b.min.x + b.max.x) * 0.5
	var cz := (b.min.y + b.max.y) * 0.5
	check("trung tâm nhà có lối vào (không chặn)", not g.city.hit(Vector2(cx, cz), 0.6, 0.0))

	# --- ray dân thường ---
	var civ := Civilian.new()
	civ.pos = Vector3(0, 0, 0)
	var hit = civ.ray_hit(Vector3(0, 0.95, -20), Vector3(0, 0, 1), 100.0)
	check("tia trúng dân thường", hit != null and absf(hit - 20.0) < 0.01, "t=%s" % str(hit))
	var miss = civ.ray_hit(Vector3(5, 0.95, -20), Vector3(0, 0, 1), 100.0)
	check("tia lệch không trúng", miss == null)

	# --- NPC traffic (traffic.rs) ---
	var n := NpcCar.new()
	n.along_z = true
	n.dir = 1.0
	n.road = 80.0
	n.t = 0.0
	check("NPC along_z dir+ lane x=road-5", absf(n.position().x - 75.0) < 1e-4)
	n.dir = -1.0
	check("NPC along_z dir- lane x=road+5", absf(n.position().x - 85.0) < 1e-4)
	n.dir = 1.0
	check("NPC angle along_z dir+ = 0", absf(n._angle()) < 1e-4)
	n.dir = -1.0
	check("NPC angle along_z dir- = PI", absf(absf(n._angle()) - PI) < 1e-4)

	# --- phím: edges ---
	var e := Edges.new()
	e.fire = true
	var agg := Edges.new()
	agg.merge(e)
	check("edges merge giữ fire", agg.fire)
