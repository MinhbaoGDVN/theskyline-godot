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
	var x := 16.0
	var y := 16.0

	# Thẻ chính: tốc độ khi lái, tên khi đi bộ
	var card_w := 232.0
	Ui.card(ci, Rect2(x, y, card_w, 92.0), 18)
	if g.riding:
		var v: Vehicle = g.vehicles[g.active]
		var num := str(roundi(absf(v.kmh)))
		ci.draw_string(f, Vector2(x + 18.0, y + 56.0), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Ui.TEXT)
		var nw := Ui.text_w(f, num, 46)
		ci.draw_string(f, Vector2(x + 24.0 + nw, y + 56.0), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Ui.MUTED)
		ci.draw_string(f, Vector2(x + 18.0, y + 78.0), "%s  ·  %s" % [v.name, _gear_short(v)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.MUTED)
	else:
		ci.draw_string(f, Vector2(x + 18.0, y + 46.0), "Đi bộ", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Ui.TEXT)
		var gun := "Súng %d/%d" % [g.ammo, Game.MAG] if g.gun_equipped else "Tay không"
		ci.draw_string(f, Vector2(x + 18.0, y + 74.0), gun, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.MUTED)

	# Các chip trạng thái: tiền, sao truy nã, nợ, bị bắt/giam
	var cy := y + 92.0 + 10.0
	var cx := x
	var size := 15
	cx += Ui.chip(ci, f, Vector2(cx, cy), "%s $" % _money(g.player.money), size, Ui.GOOD).x + 8.0
	cx += Ui.chip(ci, f, Vector2(cx, cy), Weather.kind_name(g.weather.kind), size, Ui.MUTED).x + 8.0
	if g.stars > 0:
		cx += Ui.chip(ci, f, Vector2(cx, cy), "★ %d" % g.stars, size, Ui.WARN).x + 8.0
	if g.debt > 0:
		cx += Ui.chip(ci, f, Vector2(cx, cy), "Nợ %s $" % _money(g.debt), size, Ui.BAD).x + 8.0
	match g.arrest:
		Police.Arrest.CARRIED:
			cx += Ui.chip(ci, f, Vector2(cx, cy), "Bị đưa về đồn", size, Ui.BAD).x + 8.0
		Police.Arrest.JAILED:
			cx += Ui.chip(ci, f, Vector2(cx, cy), "Trong tù %ds" % roundi(g.jail_t), size, Ui.BAD).x + 8.0
	if g.job != null:
		Ui.chip(ci, f, Vector2(x, cy + 40.0), g.job.hint(), 14, Ui.TEXT)
	if g.mission != null:
		Ui.chip(ci, f, Vector2(x, cy + 80.0), "Nhiệm vụ: hạ cánh ở cột vàng", 14, Ui.WARN)
	if not g.riding and GameShop.near_shop(g) >= 0:
		Ui.chip(ci, f, Vector2(x, cy + 120.0), "E  mua hàng", 14, Ui.ACCENT)

	if g.dev:
		var dy := cy + 160.0
		Ui.card(ci, Rect2(x, dy, 232.0, 66.0), 12)
		ci.draw_string(f, Vector2(x + 12.0, dy + 22.0), "FPS %d · TPS %d" % [Engine.get_frames_per_second(), g.tps], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.TEXT)
		ci.draw_string(f, Vector2(x + 12.0, dy + 44.0), "Frame %.1f ms" % (ci.get_process_delta_time() * 1000.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.MUTED)
		ci.draw_string(f, Vector2(x + 12.0, dy + 62.0), "Chất lượng: %s" % Quality.name_of(Quality.level), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.MUTED)

	_draw_bars(ci, g, vp)

	if Hud.show_help():
		_draw_keys(ci, g, vp)
	if g.notice_t > 0.0:
		_draw_notice_pill(ci, g, vp)


static func _gear_short(v: Vehicle) -> String:
	match v.kind:
		Vehicle.Kind.PLANE, Vehicle.Kind.HELI:
			return "Bay"
		Vehicle.Kind.TANK:
			return "Xe tăng"
	return "Số %d%s" % [v.gear + 1, " · tự động" if v.auto_gear else ""]


static func _money(n: int) -> String:
	var s := str(n)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return out


static func _draw_bars(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var f := _f(g)
	var w := 240.0
	var h := 80.0
	var x := 16.0
	var y := vp.y - 16.0 - h
	Ui.card(ci, Rect2(x, y, w, h), 18)
	_bar_row(ci, f, Vector2(x + 16.0, y + 26.0), w - 32.0, "Máu", clampf(g.player.hp / Player.MAX_HP, 0.0, 1.0), Ui.BAD, roundi(maxf(g.player.hp, 0.0)))
	_bar_row(ci, f, Vector2(x + 16.0, y + 58.0), w - 32.0, "Thể lực", clampf(g.player.stamina / Player.MAX_STAMINA, 0.0, 1.0), Ui.GOOD, roundi(g.player.stamina))


static func _bar_row(ci: CanvasItem, f: Font, pos: Vector2, w: float, label: String, frac: float, color: Color, value: int) -> void:
	ci.draw_string(f, pos + Vector2(0.0, 0.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.MUTED)
	var val := str(value)
	ci.draw_string(f, pos + Vector2(w - Ui.text_w(f, val, 13), 0.0), val, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.TEXT)
	Ui.bar(ci, Rect2(pos.x, pos.y + 8.0, w, 10.0), frac, color)


static func _draw_keys(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var f := _f(g)
	var items: Array = ["E  lên / xuống", "P  điện thoại", "V  góc nhìn", "Esc  menu"]
	var total := 0.0
	for t in items:
		total += Ui.text_w(f, t, 13) + 44.0 + 8.0
	var x := (vp.x - total) * 0.5
	var y := vp.y - 16.0 - 30.0
	for t in items:
		x += Ui.chip(ci, f, Vector2(x, y), t, 13, Ui.TEXT, Color(0.03, 0.06, 0.09, 0.7)).x + 8.0


static func _draw_notice_pill(ci: CanvasItem, g: Game, vp: Vector2) -> void:
	var f := _f(g)
	var size := 18
	var tw := Ui.text_w(f, g.notice, size)
	var w := tw + 44.0
	var rect := Rect2((vp.x - w) * 0.5, 22.0, w, 42.0)
	Ui.card(ci, rect, 21, Color(0.03, 0.06, 0.09, 0.88), Ui.ACCENT)
	ci.draw_string(f, Vector2(rect.position.x + 22.0, rect.position.y + 27.0), g.notice, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Ui.TEXT)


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
