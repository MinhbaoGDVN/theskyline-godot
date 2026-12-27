# Ported from: src/game.rs (phần HUD): draw (phần 2D), draw_hud, draw_chat, draw_bars, draw_bar,
# draw_inventory, draw_shop, vehicle_lines, gear_text
# Ghi chú khác biệt:
#   - Hàm được gọi từ Overlay._draw() (một Control phủ toàn màn hình), dùng CanvasItem.
#   - Thứ tự vẽ giữ như bản Rust: chat, HUD, thông báo thời tiết, minimap, nhiệm vụ, điện thoại, kho đồ, cửa hàng.
#   - Bầu trời được vẽ ở đây (sau 3D) vì Godot không có clear_background theo frame; màu nền đặt bằng RenderingServer.
class_name GameHud
extends RefCounted


static func _f(g: Game) -> Font:
	return g.font if g.font != null else ThemeDB.fallback_font


static func draw(ci: CanvasItem, g: Game) -> void:
	var vp := ci.get_viewport_rect().size
	g.weather.draw_sky(ci, g.cam, g.cam.look)
	g.weather.draw_overlay(ci)
	_draw_chat(ci, g, vp)
	_draw_hud(ci, g, vp)
	g.weather.draw_notice(ci, g.font)
	Minimap.draw(ci, g.city, g.vehicles, g.active, g.traffic)

	var ms := Minimap.SIZE
	var half := Minimap.HALF
	var sc := ms / (2.0 * half)
	var mx0 := vp.x - ms - Minimap.MARGIN
	var my0 := Minimap.MARGIN
	if g.job != null:
		var jt: Vector3 = g.job.target
		ci.draw_circle(Vector2(mx0 + (jt.x + half) * sc, my0 + (jt.z + half) * sc), 4.0, Color(0.5, 1.0, 0.2))
	if not g.riding:
		var p := g.player.pos
		var px := mx0 + (clampf(p.x, -half, half) + half) * sc
		var py := my0 + (clampf(p.z, -half, half) + half) * sc
		ci.draw_circle(Vector2(px, py), 4.0, Color(0.2, 0.9, 0.3))
		ci.draw_arc(Vector2(px, py), 6.0, 0.0, TAU, 24, Color.WHITE, 1.5)
	if g.mission != null:
		var mt: Vector3 = g.mission
		var tx := mx0 + (clampf(mt.x, -half, half) + half) * sc
		var ty := my0 + (clampf(mt.z, -half, half) + half) * sc
		ci.draw_circle(Vector2(tx, ty), 5.0, Color.YELLOW)

	_draw_phone(ci, g, vp)
	if g.inv_open and not g.riding:
		_draw_inventory(ci, g, vp)
	if g.shop_open >= 0:
		_draw_shop(ci, g, vp)


static func _draw_chat(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var f := _f(g)
	if g.disasters.event != null:
		var ev: Disasters.Event = g.disasters.event
		var t := int(maxf(ev.left, 0.0))
		var text := "%s: còn %d:%02d" % [Disasters.label(ev.kind), t / 60, t % 60]
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		ci.draw_rect(Rect2(vp.x / 2.0 - tw / 2.0 - 12.0, 40.0, tw + 24.0, 34.0), Color(0.0, 0.0, 0.0, 0.55))
		ci.draw_string(f, Vector2(vp.x / 2.0 - tw / 2.0, 64.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.6, 0.2, 1.0))
		if ev.flash > 0.0:
			ci.draw_rect(Rect2(0.0, 0.0, vp.x, vp.y), Color(1.0, 1.0, 1.0, ev.flash * 2.0))

	var x := 12.0
	var y := vp.y - 26.0 - 74.0 - 36.0
	if g.chat_open:
		ci.draw_rect(Rect2(x - 6.0, y - 22.0, 520.0, 30.0), Color(0.0, 0.0, 0.0, 0.6))
		var cursor := "_" if (int(Time.get_ticks_msec() / 1000.0 * 2.0) % 2) == 0 else ""
		ci.draw_string(f, Vector2(x, y), "> %s%s" % [g.chat_buf, cursor], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		y -= 34.0
	var log_list: Array = g.chat_log.duplicate()
	log_list.reverse()
	for entry in log_list:
		var a := clampf(float(entry[1]) / 2.0, 0.0, 1.0)
		ci.draw_string(f, Vector2(x, y), entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 1.0, 1.0, a))
		y -= 22.0


static func _vehicle_lines(v: Vehicle) -> Array:
	var lines: Array = [v.name, "Tốc độ: %d km/h" % roundi(absf(v.kmh))]
	match v.kind:
		Vehicle.Kind.PLANE:
			lines.append("Độ cao: %d m" % roundi(v.pos.y))
			lines.append("Ga: %d%%" % roundi(v.throttle * 100.0))
		Vehicle.Kind.TANK:
			lines.append("Súng: nạp đạn..." if v.cool > 0.0 else "Súng: sẵn sàng")
			lines.append(_gear_text(v))
		_:
			lines.append(_gear_text(v))
	return lines


static func _gear_text(v: Vehicle) -> String:
	var mode := "tự động" if v.auto_gear else "thủ công"
	return "Số: %d (%s)" % [v.gear + 1, mode]


static func _draw_hud(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var f := _f(g)
	var lines: Array = []
	if g.dev:
		lines.append("[DEV MODE]")
		lines.append("The Skyline v0.3.0")
		lines.append("FPS: %d   TPS: %d   Frame: %.1f ms" % [Engine.get_frames_per_second(), g.tps, ci.get_process_delta_time() * 1000.0])
		lines.append("")
	if g.riding:
		var v: Vehicle = g.vehicles[g.active]
		lines.append_array(_vehicle_lines(v))
		if g.dev:
			lines.append("Đường đi thực: %d km/h" % roundi(g.path_kmh))
			lines.append("Đo thẳng: %d km/h" % roundi(g.straight_kmh))
			lines.append("Va chạm/giây: %d" % g.bumps_last)
	else:
		lines.append("Đi bộ")
		var gun := "Đang nạp..." if g.reload_t > 0.0 else "%d/%d" % [g.ammo, Game.MAG]
		if g.gun_equipped:
			lines.append("Súng: %s" % gun)
	lines.append("Tiền: %d $" % g.player.money)
	if g.mission != null:
		lines.append("Nhiệm vụ: bay tới cột vàng và hạ cánh")
	if g.job != null:
		lines.append(g.job.hint())
	lines.append("V: góc nhìn   P: điện thoại")
	if not g.riding and GameShop.near_shop(g) >= 0:
		lines.append("Nhấn E để mua hàng")
	match g.arrest:
		Police.Arrest.CARRIED:
			lines.append("Đang bị đưa về đồn")
		Police.Arrest.JAILED:
			lines.append("Đang bị giam: %d s" % roundi(g.jail_t))
	if g.debt > 0:
		lines.append("Nợ phạt: %d $ (%d s)" % [g.debt, roundi(g.debt_t)])
	if g.stars > 0:
		lines.append("Truy nã: %d/5 sao" % g.stars)

	Hud.draw_panel(ci, g.font, 12.0, 12.0, lines, 18)
	Hud.draw_help(ci, g.font)
	_draw_bars(ci, g, vp)
	if g.notice_t > 0.0:
		Hud.draw_notice(ci, g.font, g.notice)


static func _draw_bars(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var w := 260.0
	var h := 22.0
	var x := 12.0
	var y := vp.y - 26.0 - 74.0
	ci.draw_rect(Rect2(x - 8.0, y - 8.0, w + 16.0, 2.0 * h + 30.0 + 8.0), Color(0.0, 0.0, 0.0, 0.45))
	ci.draw_rect(Rect2(x - 8.0, y - 8.0, w + 16.0, 3.0), Color(0.97, 0.72, 0.16, 1.0))
	_draw_bar(ci, g.font, x, y, w, h, g.player.hp / Player.MAX_HP, Color(0.85, 0.2, 0.2, 1.0), "Máu", "%d/%d" % [roundi(maxf(g.player.hp, 0.0)), roundi(Player.MAX_HP)])
	_draw_bar(ci, g.font, x, y + h + 14.0, w, h, g.player.stamina / Player.MAX_STAMINA, Color(0.25, 0.8, 0.35, 1.0), "Thể lực", "%d/%d" % [roundi(g.player.stamina), roundi(Player.MAX_STAMINA)])


static func _draw_bar(ci: CanvasItem, font: Font, x: float, y: float, w: float, h: float, frac: float, color: Color, label: String, value: String) -> void:
	var f := font if font != null else ThemeDB.fallback_font
	ci.draw_string(f, Vector2(x, y + h * 0.5 + 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	var bx := x + 84.0
	var bw := w - 84.0
	var fr := clampf(frac, 0.0, 1.0)
	ci.draw_rect(Rect2(bx, y, bw, h), Color(0.0, 0.0, 0.0, 0.6))
	ci.draw_rect(Rect2(bx, y, bw * fr, h), color)
	ci.draw_rect(Rect2(bx, y, bw * fr, h * 0.45), Color(1.0, 1.0, 1.0, 0.18))
	ci.draw_rect(Rect2(bx, y, bw, h), Color(0.6, 0.65, 0.75, 1.0), false, 2.0)
	var vw := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	ci.draw_string(f, Vector2(bx + (bw - vw) / 2.0, y + h * 0.5 + 5.0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


static func _draw_inventory(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var f := _f(g)
	var w := 440.0
	var h := 200.0
	var x := (vp.x - w) / 2.0
	var y := (vp.y - h) / 2.0
	ci.draw_rect(Rect2(x, y, w, h), Color(0.0, 0.0, 0.0, 0.7))
	ci.draw_rect(Rect2(x, y, w, 3.0), Color(0.97, 0.72, 0.16, 1.0))
	ci.draw_string(f, Vector2(x + 16.0, y + 34.0), "KHO ĐỒ (I để đóng)", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	var status := "ĐANG TRANG BỊ" if g.gun_equipped else "đang cất"
	ci.draw_string(f, Vector2(x + 16.0, y + 84.0), "Súng lục: %d/%d viên  [%s]" % [g.ammo, Game.MAG, status], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	ci.draw_string(f, Vector2(x + 16.0, y + 124.0), "Nhấn 1 để trang bị / cất súng", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.85, 0.9, 1.0))
	ci.draw_string(f, Vector2(x + 16.0, y + 164.0), "Tiền: %d $" % g.player.money, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.85, 0.3, 1.0))


static func _draw_shop(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var f := _f(g)
	var list := GameShop.shops(g)
	var s: GameShop.Shop = list[g.shop_open]
	var w := 460.0
	var h := 170.0
	var x := (vp.x - w) / 2.0
	var y := (vp.y - h) / 2.0
	ci.draw_rect(Rect2(x, y, w, h), Color(0.0, 0.0, 0.0, 0.7))
	ci.draw_rect(Rect2(x, y, w, 3.0), Color(0.97, 0.72, 0.16, 1.0))
	ci.draw_string(f, Vector2(x + 16.0, y + 36.0), s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	var item := "[1] Mua băng đạn đầy: 5 000 $" if s.kind == GameShop.ShopKind.AMMO else "[1] Ăn phở: 900 000 $ (đầy máu, thể lực)"
	ci.draw_string(f, Vector2(x + 16.0, y + 84.0), item, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	ci.draw_string(f, Vector2(x + 16.0, y + 124.0), "Tiền của bạn: %d $" % g.player.money, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.85, 0.3, 1.0))
	ci.draw_string(f, Vector2(x + 16.0, y + 158.0), "[E] đóng", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.8, 0.85, 0.9, 1.0))


static func _draw_phone(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var job_text := Job.career_name(g.job.career) if g.job != null else "Chưa có việc"
	var lay: Dictionary = g.phone.layout(vp, g.player.money, job_text)
	if lay.is_empty():
		return
	var r: Rect2 = lay["rect"]
	var f := _f(g)
	ci.draw_rect(r, Color(0.75, 0.76, 0.80, 1.0))
	ci.draw_rect(Rect2(r.position + Vector2(8, 8), r.size - Vector2(16, 16)), Color(0.07, 0.08, 0.16, 1.0))
	ci.draw_rect(Rect2(r.position.x + r.size.x * 0.5 - 35.0, r.position.y + 16.0, 70.0, 16.0), Color.BLACK)
	if lay["wide"]:
		ci.draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 8.0), Vector2(r.position.x + r.size.x * 0.5, r.end.y - 8.0), Color.DARK_GRAY, 2.0)
	for t in lay["texts"]:
		ci.draw_string(f, t["pos"], t["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, int(t["size"]), Color.WHITE)

# === End of file ===
