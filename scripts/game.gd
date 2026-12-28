# Ported from: src/game.rs (phần lõi: trạng thái, vòng cập nhật, lưu/nạp, bắt đầu frame)
# game.rs được tách thành nhiều file cùng thư mục, mỗi file là các hàm tĩnh nhận Game làm tham số:
#   game_driving.gd   : lái xe, bắn xe tăng, va chạm NPC, hồi sinh, bom, đồng tiền
#   game_police.gd    : công an, bắt giữ, nhà tù, dân thường, bắn súng
#   game_world.gd     : thang máy, nhiệm vụ, lên/xuống xe, dịch chuyển, bảng việc làm
#   game_shop.gd      : cửa hàng
#   game_disasters.gd : thiên tai
#   game_draw.gd      : dựng hình 3D mỗi frame (thay cho phần draw của game.rs)
#   game_hud.gd       : vẽ HUD, chat, minimap, điện thoại, kho đồ
# Ghi chú khác biệt:
#   - Option<T> -> null hoặc giá trị -1 cho chỉ số (shop_open, switch).
#   - Vec<T>.retain -> lọc vào mảng mới rồi gán lại.
#   - swap_remove -> hoán đổi với phần tử cuối rồi remove_at.
#   - saturating_add / saturating_sub -> cộng/trừ rồi giới hạn bằng max(0).
#   - Phím dùng Keys.pressed (cạnh lên, cache theo frame). Chữ gõ vào chat lấy từ pending_chars.
class_name Game
extends Node3D

const SHADOW_MARGIN: float = 120.0
const MAG: int = 20
const FINE: int = 500
const TELEPORT_COST: int = 10000000
const HOSPITAL_COST: int = 100
const DEBT_TIME: float = 900.0
const JAIL_TIME: float = 300.0
const AUTOSAVE_EVERY: float = 5.0
const COIN_TARGET: int = 40
const COIN_VALUE: int = 10
const PRISON_CENTER := Vector3(-520.0, 0.0, -300.0)
const PRISON_HALF: float = 30.0

var models: Models
var city: City
var vehicles: Array = []
var active: int = 0
var riding: bool = false
var player: Player
var coins: Array = []
var coin_timer: float = 0.0
var traffic: Array = []
var traffic_timer: float = 0.0
var shells: Array = []
var particles: Array = []
var cam: ChaseCam
var notice: String = ""
var notice_t: float = 0.0
var font: Font
var edges: Edges
var dev: bool = false
var tick_count: int = 0
var tick_timer: float = 0.0
var tps: int = 0
var win_t: float = 0.0
var win_start: Vector3 = Vector3.ZERO
var path_m: float = 0.0
var bumps: int = 0
var straight_kmh: float = 0.0
var path_kmh: float = 0.0
var bumps_last: int = 0
var weather: Weather
var alpha: float = 1.0
var civs: Array = []
var civ_timer: float = 0.0
var ammo: int = MAG
var reload_t: float = 0.0
var fire_cd: float = 0.0
var stars: int = 0
var star_t: float = 0.0
var gun_equipped: bool = false
var inv_open: bool = false
## Đạn vệt: [điểm đầu, điểm cuối, thời gian còn lại]
var tracers: Array = []
var cops: Array = []
var cop_timer: float = 0.0
var arrest: int = Police.Arrest.FREE
var debt: int = 0
var debt_t: float = 0.0
var jail_t: float = 0.0
## Chỉ số cửa hàng đang mở, -1 nếu không mở
var shop_open: int = -1
## Vị trí nhiệm vụ, null nếu không có
var mission = null
var chat_open: bool = false
var chat_buf: String = ""
## Tin nhắn chat: [nội dung, thời gian còn lại]
var chat_log: Array = []
## Ký tự gõ trong frame (do main.gd đẩy vào)
var pending_chars: String = ""
var disasters: Disasters
var lift_y: float = 0.0
var lift_target: float = 0.0
var lift_aboard: bool = false
var save_t: float = 0.0
var phone: Phone
var job: Job = null

## Node phụ trợ (tạo trong _setup_nodes)
var shadow_node: MeshInstance3D
var dynamic_node: MeshInstance3D
var tracer_node: MeshInstance3D
var tracer_mesh: ImmediateMesh
## Node xe dùng scene OBJ có sẵn (GPU vẽ, CPU chỉ đặt transform). Trực thăng không có scene nên vẫn vẽ bằng CPU.
var vehicle_nodes: Array = []
var traffic_mm: MultiMeshInstance3D = null
const VEHICLE_SCENES := {
	Vehicle.Kind.CAR: "res://scenes/models/car.tscn",
	Vehicle.Kind.BIKE: "res://scenes/models/bike.tscn",
	Vehicle.Kind.PLANE: "res://scenes/models/plane.tscn",
	Vehicle.Kind.TANK: "res://scenes/models/tank.tscn",
}
const TRAFFIC_POOL: int = 32


func _ready() -> void:
	font = load("res://assets/fonts/ui.ttf") as Font
	models = Models.load_all()
	vehicles = Vehicle.default_fleet()
	win_start = vehicles[0].pos
	player = Player.new(vehicles[0].pos + Vector3(3.0, 0.0, 0.0))

	city = City.new()
	add_child(city)
	city.generate()
	Zones.add_zones(city)
	Map.specials(city)

	coins = []
	for i in range(COIN_TARGET):
		coins.append(GameWorld.random_coin())
	traffic = []
	for i in range(Quality.traffic_count()):
		traffic.append(NpcCar.random())
	weather = Weather.new()
	civs = []
	for i in range(Quality.civ_target()):
		civs.append(Civilian.random_spawn())
	disasters = Disasters.new()
	phone = Phone.new()
	edges = Edges.new()

	cam = ChaseCam.new()
	add_child(cam)
	cam.make_current()

	notify("Chào mừng đến The Skyline!", 3.0)
	_setup_nodes()
	load_game()


func _process(_delta: float) -> void:
	if Quality.dirty:
		Quality.dirty = false
		city.refresh_quality()
		while civs.size() > Quality.civ_target():
			civs.pop_back()
		while traffic.size() > Quality.traffic_count():
			traffic.pop_back()


func _setup_nodes() -> void:
	# Xe: mỗi loại là một mesh đã gộp (một draw call), không phải scene có nhiều surface
	for v in vehicles:
		if VEHICLE_SCENES.has(v.kind):
			var mi := MeshInstance3D.new()
			if v.kind == Vehicle.Kind.CAR:
				mi.mesh = CarModel.mesh()
			else:
				mi.mesh = Render.merge_model(_first_mesh(load(VEHICLE_SCENES[v.kind]) as PackedScene))
			mi.material_override = Render.model_material()
			add_child(mi)
			vehicle_nodes.append(mi)
		else:
			vehicle_nodes.append(null)
	# NPC: MultiMesh dùng chung một mesh xe, vẽ cả đàn trong một draw call
	var car_mesh := CarModel.mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = car_mesh
	mm.instance_count = TRAFFIC_POOL
	mm.visible_instance_count = 0
	traffic_mm = MultiMeshInstance3D.new()
	traffic_mm.multimesh = mm
	traffic_mm.material_override = Render.model_material()
	add_child(traffic_mm)

	## Node bóng, mesh động và vệt đạn (dựng mỗi frame trong game_draw.gd)
	shadow_node = MeshInstance3D.new()
	shadow_node.material_override = Shadow.get_material()
	city.refresh_quality()
	add_child(shadow_node)

	dynamic_node = MeshInstance3D.new()
	dynamic_node.material_override = Render.vertex_material()
	add_child(dynamic_node)

	tracer_mesh = ImmediateMesh.new()
	tracer_node = MeshInstance3D.new()
	tracer_node.mesh = tracer_mesh
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.vertex_color_use_as_albedo = true
	tracer_node.material_override = tm
	add_child(tracer_node)



static func _first_mesh(scene: PackedScene) -> Mesh:
	var root_node := scene.instantiate()
	var mi := root_node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var m := mi.mesh
	root_node.free()
	return m


## Nạp tiến trình đã lưu (nếu có)
func load_game() -> void:
	var r = Save.read()
	if r == null:
		return
	var d: Save.Data = r[0]
	var from_backup: bool = r[1]
	player.money = d.money
	player.hp = clampf(d.hp, 1.0, Player.MAX_HP)
	ammo = mini(d.ammo, MAG)
	debt = d.debt
	debt_t = d.debt_t
	if d.jail_t > 0.0:
		# Thoát game không giúp ra tù sớm
		GamePolice.jail(self)
		jail_t = minf(d.jail_t, JAIL_TIME)
	var msg := "File lưu hỏng, đã khôi phục từ bản sao lưu" if from_backup else "Đã nạp game đã lưu"
	notify(msg, 3.0)


## Ghi tiến trình hiện tại ra file
func save_game() -> void:
	var d := Save.Data.new(player.money, player.hp, ammo, debt, debt_t, jail_t if arrest == Police.Arrest.JAILED else 0.0)
	# Đang bị chở về đồn: tính như đã nộp phạt, để thoát game không né được
	if arrest == Police.Arrest.CARRIED:
		var pay := mini(d.money, FINE)
		d.money -= pay
		d.debt = FINE - pay
		d.debt_t = DEBT_TIME if d.debt > 0 else 0.0
	var err := Save.write(d)
	if err != OK:
		push_error("Không lưu được game: %d" % err)
		notify("Không lưu được game", 3.0)


func notify(text: String, secs: float) -> void:
	notice = text
	notice_t = secs


## Gọi một lần mỗi frame, trước các bước logic
func begin_frame() -> void:
	edges.merge(Edges.read_edges())
	if chat_open:
		for i in range(pending_chars.length()):
			var code := pending_chars.unicode_at(i)
			if code >= 32 and chat_buf.length() < 120:
				chat_buf += pending_chars.substr(i, 1)
		pending_chars = ""
		if Keys.pressed(KEY_BACKSPACE) and chat_buf.length() > 0:
			chat_buf = chat_buf.substr(0, chat_buf.length() - 1)
		if Keys.pressed(KEY_ENTER):
			send_chat()
	elif Keys.pressed(KEY_T):
		# Mở chat: T không được kích hoạt số tự động của xe
		chat_open = true
		chat_buf = ""
		edges.auto_toggle = false
		pending_chars = ""

	if not chat_open:
		if Keys.pressed(KEY_V):
			cam.view = (cam.view + 1) % 3
		phone.keys()
	if phone.open:
		# Số 1 dùng để chọn việc, không rút súng
		edges.equip = false
		edges.fire = false
		var picks := [[KEY_1, Job.Career.TAXI], [KEY_2, Job.Career.SHIPPER], [KEY_3, Job.Career.RESCUE]]
		for p in picks:
			if Keys.pressed(p[0]):
				job = Job.create(p[1], city)
				notify("Nhận việc: %s" % Job.career_name(p[1]), 3.0)
				break
		if Keys.pressed(KEY_0):
			job = null


## Một bước logic cố định (dt luôn là 1/60 giây)
func update(dt: float) -> void:
	weather.update(dt)
	save_t += dt
	if save_t >= AUTOSAVE_EVERY:
		save_t = 0.0
		save_game()
	tick_count += 1
	tick_timer += dt
	if tick_timer >= 1.0:
		tps = tick_count
		tick_count = 0
		tick_timer -= 1.0

	# Phím bấm chỉ dùng cho bước đầu tiên của frame
	var e: Edges = edges
	edges = Edges.new()
	if chat_open:
		e.enter = false
		e.fire = false
		e.equip = false
		e.inv = false
		e.reset = false
		e.auto_toggle = false
		e.gear_up = false
		e.gear_down = false
	if e.dev_toggle:
		dev = not dev
		notify("Dev mode: %s" % ("BẬT" if dev else "TẮT"), 2.0)
	var c := Controls.read()
	if chat_open:
		c.up = false
		c.down = false
		c.left = false
		c.right = false
		c.run = false
		c.thr_up = false
		c.thr_dn = false
		c.arrow_up = false
		c.arrow_down = false
	c.gear_up = e.gear_up
	c.gear_down = e.gear_down
	c.auto_toggle = e.auto_toggle

	var blasts: Array = []
	if arrest != Police.Arrest.FREE:
		GamePolice.update_arrest(self, dt, c)
	elif riding:
		blasts = GameDriving.update_riding(self, dt, e, c)
	else:
		GameWorld.update_on_foot(self, dt, e)
		if not lift_aboard:
			player.update(dt, c.up, c.down, c.left, c.right, c.run, city)
		GameDriving.check_npc_hit_player(self)

	GamePolice.update_civilians(self, dt)
	GamePolice.update_police(self, dt)
	GameDisasters.update_disasters(self, dt)
	GameWorld.update_lift(self, dt)
	blasts.append_array(Combat.step_shells(shells, dt, city))
	for n in traffic:
		n.update(dt)
	GameDriving.refill_traffic(self, dt)
	Combat.step_particles(particles, dt)
	for p in blasts:
		GameDriving.explode(self, p)

	GameWorld.update_coins(self, dt)
	if player.hp <= 0.0:
		GameWorld.respawn(self)

	if riding:
		cam.update(dt, vehicles[active])
	notice_t -= dt
	GamePolice.update_gun_timers(self, dt)
	for m in chat_log:
		m[1] -= dt
	chat_log = chat_log.filter(func(m): return m[1] > 0.0)
	for tr in tracers:
		tr[2] -= dt
	tracers = tracers.filter(func(t): return t[2] > 0.0)


func send_chat() -> void:
	var text := chat_buf.strip_edges()
	chat_open = false
	chat_buf = ""
	if text == "":
		return
	chat_log.append(["Bạn: %s" % text, 12.0])
	while chat_log.size() > 8:
		chat_log.remove_at(0)


func active_can_honk() -> bool:
	return riding and (vehicles[active].kind == Vehicle.Kind.CAR or vehicles[active].kind == Vehicle.Kind.BIKE)


func active_is_plane() -> bool:
	return riding and (vehicles[active].kind == Vehicle.Kind.PLANE or vehicles[active].kind == Vehicle.Kind.HELI)


## Tiêu đề và dòng phụ (dùng cho trạng thái rich presence). Trả về [title, subtitle].
func status() -> Array:
	if riding:
		var v: Vehicle = vehicles[active]
		return ["Đang lái %s" % v.name, "Tốc độ %d km/h" % roundi(absf(v.kmh))]
	return ["Đang đi bộ", "Tiền: %d $" % player.money]


## Alpha nội suy của frame hiện tại (0..1)
func set_alpha(a: float) -> void:
	alpha = a


## Báo nhân vật vừa bước một bước (để phát tiếng bước chân)
func take_step() -> bool:
	return player.take_step()

# === End of file ===
