# Ported from: src/game.rs (phần thế giới): station, prison_center, station_door, building_bounds,
# vehicle_bounds, random_coin, lift_info, update_lift, try_lift, board_pos, near_help, help_civilian,
# near_board, take_mission, check_mission, minimap_click_world, try_teleport, update_on_foot,
# try_enter, try_exit, respawn, update_coins
class_name GameWorld
extends RefCounted


static func station() -> Vector3:
	var c := Map.block(2, -3)
	return Vector3(c.x, 0.0, c.y)


## Cửa đồn: điểm trên đường lưới gần đồn nhất (xe dừng ở đây, không lao vào nhà)
static func station_door() -> Vector3:
	var s := station()
	return Vector3(roundf(s.x / Config.BLOCK) * Config.BLOCK, 0.0, s.z)


## Tâm và bán kính bao của một tòa nhà
static func building_bounds(b: Building) -> Array:
	var c := Vector3((b.min.x + b.max.x) * 0.5, b.top * 0.5, (b.min.y + b.max.y) * 0.5)
	var r := Vector3(b.max.x - b.min.x, b.top, b.max.y - b.min.y).length() * 0.5
	return [c, r]


## Tâm và bán kính bao của một phương tiện
static func vehicle_bounds(v: Vehicle) -> Array:
	var r := 7.0 if v.kind == Vehicle.Kind.PLANE else 3.5
	return [v.pos + Vector3(0.0, 1.5, 0.0), r]


## Một đồng tiền ngẫu nhiên nằm trên một đường lưới
static func random_coin() -> Vector3:
	var k: float = (floorf(Config.rnd(0.0, float(2 * Config.GRID_N + 1))) - float(Config.GRID_N)) * Config.BLOCK
	var t := Config.rnd(-Config.EXT, Config.EXT)
	if Config.rnd(0.0, 1.0) < 0.5:
		return Vector3(k, 0.8, t)
	return Vector3(t, 0.8, k)


## Thang máy ở sát cạnh nhà cao nhất: [x cabin, z, độ cao nóc, mép nóc], hoặc null
static func lift_info(g: Game):
	if g.city.buildings.is_empty():
		return null
	var best: Building = null
	for b in g.city.buildings:
		if best == null or b.top >= best.top:
			best = b
	var cz := (best.min.y + best.max.y) * 0.5
	return [best.max.x + 1.5, cz, best.top, best.max.x]


## Thang máy chạy 6 m/s; người đang trong thang máy đi theo
static func update_lift(g: Game, dt: float) -> void:
	var info = lift_info(g)
	if info == null:
		return
	var step := 6.0 * dt
	var diff := g.lift_target - g.lift_y
	if absf(diff) <= step:
		g.lift_y = g.lift_target
	else:
		g.lift_y += signf(diff) * step
	if g.lift_aboard:
		g.player.teleport(Vector3(info[0], g.lift_y, info[1]))


## E gần thang máy: lên xe thang, hoặc ra khỏi thang khi đã dừng. Trả về true nếu đã xử lý.
static func try_lift(g: Game) -> bool:
	var info = lift_info(g)
	if info == null:
		return false
	var cx: float = info[0]
	var cz: float = info[1]
	var top: float = info[2]
	var edge: float = info[3]
	var stopped := absf(g.lift_y - g.lift_target) < 0.01
	if g.lift_aboard:
		if not stopped:
			g.notify("Thang máy đang chạy", 1.5)
			return true
		g.lift_aboard = false
		var landing: Vector3
		if g.lift_y > top * 0.5:
			landing = Vector3(edge - 0.5, top, cz)
		else:
			landing = Vector3(edge + 3.5, 0.0, cz)
		g.player.teleport(landing)
		g.notify("Đã ra khỏi thang máy", 1.5)
		return true
	var p := g.player.pos
	var near := Vector2(p.x - cx, p.z - cz).length() < 3.5 and absf(p.y - g.lift_y) < 2.0
	if not near:
		return false
	if not stopped:
		g.notify("Thang máy đang chạy", 1.5)
		return true
	g.lift_aboard = true
	g.lift_target = top if g.lift_y < top * 0.5 else 0.0
	var msg := "Thang máy lên nóc..." if g.lift_target > 0.0 else "Thang máy xuống đất..."
	g.notify(msg, 1.5)
	return true


static func board_pos() -> Vector3:
	return Vector3(-650.0, 0.0, 40.0)


## Dân đang cần giúp, trong 3 m. Trả về chỉ số hoặc -1.
static func near_help(g: Game) -> int:
	var p := g.player.pos
	for i in range(g.civs.size()):
		var c = g.civs[i]
		if c.help and not c.dead and Vector2(c.pos.x - p.x, c.pos.z - p.z).length() < 3.0:
			return i
	return -1


static func help_civilian(g: Game, i: int) -> void:
	var reward := int(Config.rnd(1000.0, 3000.0))
	g.civs[i].help = false
	g.player.money += reward
	g.notify("Đã giúp dân: +%d $" % reward, 2.5)


static func near_board(g: Game) -> bool:
	var p := g.player.pos
	var b := board_pos()
	return Vector2(b.x - p.x, b.z - p.z).length() < 5.0


## Nhận nhiệm vụ: chọn một điểm trong thành phố, cách bảng ít nhất 250 m
static func take_mission(g: Game) -> void:
	if g.mission != null:
		g.notify("Đang có nhiệm vụ rồi", 2.0)
		return
	var b := board_pos()
	for _k in range(20):
		var t := Vector3(Config.rnd(-350.0, 350.0), 0.0, Config.rnd(-350.0, 350.0))
		if Vector2(t.x - b.x, t.z - b.z).length() > 250.0 and not g.city.hit(Vector2(t.x, t.z), 4.0, 1.0):
			g.mission = t
			g.notify("Nhiệm vụ: bay tới cột vàng và hạ cánh (+50 000 $)", 4.0)
			return
	g.notify("Thử lại nhận nhiệm vụ", 2.0)


## Máy bay hạ cánh gần cột vàng thì hoàn thành nhiệm vụ
static func check_mission(g: Game) -> void:
	if g.mission == null:
		return
	var t: Vector3 = g.mission
	var v: Vehicle = g.vehicles[g.active]
	var near := Vector2(v.pos.x - t.x, v.pos.z - t.z).length() < 40.0
	if v.kind == Vehicle.Kind.PLANE and v.pos.y < 1.5 and absf(v.speed) < 2.0 and near:
		g.player.money += 50000
		g.mission = null
		g.notify("Hoàn thành nhiệm vụ: +50 000 $", 3.0)


## Đổi vị trí chuột trên minimap thành toạ độ thế giới, hoặc null nếu chuột ngoài minimap
static func minimap_click_world(g: Game):
	var ms := Minimap.SIZE
	var mm := Minimap.MARGIN
	var vp := g.get_viewport().get_visible_rect().size
	var x0 := vp.x - ms - mm
	var y0 := mm
	var m := g.get_viewport().get_mouse_position()
	if m.x < x0 or m.x > x0 + ms or m.y < y0 or m.y > y0 + ms:
		return null
	var sc := ms / (2.0 * Minimap.HALF)
	var x := (m.x - x0) / sc - Minimap.HALF
	var z := (m.y - y0) / sc - Minimap.HALF
	return Vector3(x, 0.0, z)


## Dịch chuyển người chơi tới điểm đã nhấn trên minimap (tốn tiền, không vào nhà)
static func try_teleport(g: Game) -> void:
	if g.lift_aboard:
		g.notify("Ra khỏi thang máy trước", 1.5)
		return
	var dest = minimap_click_world(g)
	if dest == null:
		return
	if g.city.hit(Vector2(dest.x, dest.z), 0.6, 1.0):
		g.notify("Không thể dịch chuyển vào trong nhà", 2.0)
		return
	if g.player.money < Game.TELEPORT_COST:
		g.notify("Không đủ tiền dịch chuyển (10 triệu $)", 2.0)
		return
	g.player.money -= Game.TELEPORT_COST
	g.player.teleport(dest)
	g.notify("Đã dịch chuyển (-10 triệu $)", 2.0)


static func update_on_foot(g: Game, dt: float, e: Edges) -> void:
	if g.shop_open >= 0:
		GameShop.update_shop(g, e)
		return
	if e.enter:
		try_enter(g)
	if e.inv:
		g.inv_open = not g.inv_open
	if e.equip:
		g.gun_equipped = not g.gun_equipped
		var msg := "Đã trang bị súng lục" if g.gun_equipped else "Đã cất súng lục"
		g.notify(msg, 1.5)
	if e.reset and g.gun_equipped and g.ammo < Game.MAG and g.reload_t <= 0.0:
		g.reload_t = 1.5
	if e.fire and minimap_click_world(g) != null:
		try_teleport(g)
	elif g.gun_equipped and e.fire:
		GamePolice.player_shoot(g)


## Lên xe gần nhất trong bán kính 6 m (máy bay phải đang nằm trên đất)
static func try_enter(g: Game) -> void:
	var si := GameShop.near_shop(g)
	if si >= 0:
		g.shop_open = si
		return
	var hi := near_help(g)
	if hi >= 0:
		help_civilian(g, hi)
		return
	if near_board(g):
		take_mission(g)
		return
	if try_lift(g):
		return
	var p := g.player.pos
	var best_i := -1
	var best_d := 0.0
	for i in range(g.vehicles.size()):
		var v: Vehicle = g.vehicles[i]
		if v.pos.y > 1.5:
			continue
		var d := Vector2(v.pos.x - p.x, v.pos.z - p.z).length()
		if d < 6.0 and (best_i < 0 or d < best_d):
			best_i = i
			best_d = d
	if best_i >= 0:
		g.active = best_i
		g.riding = true
		g.win_start = g.vehicles[best_i].pos
		g.win_t = 0.0
		g.path_m = 0.0
		g.bumps = 0
		g.bumps_last = 0
		g.notify("Đã lên: %s (E để xuống)" % g.vehicles[best_i].name, 2.0)
	else:
		g.notify("Lại gần xe để lên", 1.5)


## Xuống xe: phải dừng hẳn và đang ở trên đất
static func try_exit(g: Game) -> void:
	var i := g.active
	var v: Vehicle = g.vehicles[i]
	if v.pos.y > 1.5:
		g.notify("Hạ cánh trước khi xuống", 1.5)
		return
	if absf(v.speed) > 2.0:
		g.notify("Dừng xe trước khi xuống", 1.5)
		return
	v.kmh = 0.0
	v.speed = 0.0
	var right := Vector3(cos(v.heading), 0.0, -sin(v.heading))
	g.player.pos = v.pos + right * 2.5
	g.player.heading = v.heading
	g.riding = false
	g.notify("Đã xuống xe", 1.5)


## Hồi sinh ở trạm xá gần nhất (tìm chỗ trống quanh trạm)
static func respawn(g: Game) -> void:
	var c := Map.block(-3, -2)
	var candidates := [Vector2(0.0, 22.0), Vector2(0.0, -22.0), Vector2(22.0, 0.0), Vector2(-22.0, 0.0), Vector2(0.0, 40.0)]
	var spot := c
	for o in candidates:
		var q: Vector2 = c + o
		if not g.city.hit(q, 1.0, 1.0):
			spot = q
			break
	# Máy bay về lại sân bay (tránh bị kẹt sau khi người chơi hẹo)
	for v in g.vehicles:
		if v.kind == Vehicle.Kind.PLANE:
			v.pos = Vector3(-700.0, 0.0, 0.0)
			v.heading = PI / 2.0
			v.speed = 0.0
			v.kmh = 0.0
			v.pitch = 0.0
			v.roll = 0.0
			v.throttle = 0.0
			v.broken = false
	g.player.pos = Vector3(spot.x, 0.0, spot.y)
	g.player.money = maxi(g.player.money - Game.HOSPITAL_COST, 0)
	g.player.hp = Player.MAX_HP
	g.player.stamina = Player.MAX_STAMINA
	g.player.hurt_cd = 0.0
	g.riding = false
	g.notify("Vào viện: -100 $", 3.0)


## Đồng tiền: tự xuất hiện trên đường, nhặt khi đi bộ đến gần
static func update_coins(g: Game, dt: float) -> void:
	g.coin_timer -= dt
	if g.coin_timer <= 0.0:
		g.coin_timer = 2.0
		if g.coins.size() < Game.COIN_TARGET:
			g.coins.append(random_coin())
	if g.riding:
		return
	var p := g.player.pos
	var got := 0
	var kept: Array = []
	for c in g.coins:
		if Vector2(c.x - p.x, c.z - p.z).length() < 2.2:
			got += 1
		else:
			kept.append(c)
	g.coins = kept
	if got > 0:
		var gain := got * Game.COIN_VALUE
		g.player.money += gain
		if g.debt > 0:
			var pay := mini(g.debt, g.player.money)
			g.player.money -= pay
			g.debt -= pay
			if g.debt == 0:
				g.debt_t = 0.0
				g.notify("Đã trả hết nợ phạt", 2.5)
		g.notify("+%d $" % gain, 1.0)

# === End of file ===
