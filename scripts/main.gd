# Ported from: src/main.rs
# Ghi chú khác biệt:
#   - macroquad::main + next_frame().await -> Node._process(delta).
#   - Vòng lặp bước cố định STEP = 1/60 và MAX_FRAME = 0.25 giữ nguyên.
#   - is_quit_requested + prevent_quit -> NOTIFICATION_WM_CLOSE_REQUEST.
#   - play_sound / stop_sound -> AudioStreamPlayer. Âm lượng đổi sang dB bằng linear_to_db.
#   - Vẽ 2D: Overlay (Control) gọi draw_overlay() từ _draw().
#   - Icon cửa sổ được đặt trong _ready (WindowIcon.apply).
extends Node

const STEP: float = 1.0 / 60.0
const MAX_FRAME: float = 0.25

var game: Game
var menu: Menu
var fade: Fade
var rpc: Discord
var overlay: Overlay
var logo: Texture2D

var music: AudioStreamPlayer
var ambient: AudioStreamPlayer
var honk_player: AudioStreamPlayer
var step_player: AudioStreamPlayer
var ambient_on: bool = false
var acc: float = 0.0
var world_env: Environment = null


func _ready() -> void:
	randomize()
	WindowIcon.apply()
	get_tree().auto_accept_quit = false

	var layer := CanvasLayer.new()
	add_child(layer)
	overlay = Overlay.new()
	overlay.main = self
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay)

	Quality.load_settings()
	world_env = Environment.new()
	world_env.background_mode = Environment.BG_COLOR
	world_env.fog_enabled = true
	world_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	world_env.fog_density = 0.0006
	var we := WorldEnvironment.new()
	we.environment = world_env
	add_child(we)
	game = Game.new()
	add_child(game)
	menu = Menu.new()
	fade = Fade.new()
	rpc = Discord.start()
	logo = load("res://assets/icons/icon.png") as Texture2D

	var music_stream := load("res://assets/sounds/music.ogg") as AudioStreamOggVorbis
	music_stream.loop = true
	music = _make_player(music_stream, 0.5)
	music.play()

	var ambient_stream := load("res://assets/sounds/ambient.ogg") as AudioStreamOggVorbis
	ambient_stream.loop = true
	ambient = _make_player(ambient_stream, 0.5)

	honk_player = _make_player(load("res://assets/sounds/honk.ogg"), 1.0)
	step_player = _make_player(load("res://assets/sounds/step.ogg"), 0.35)


func _make_player(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = linear_to_db(volume)
	add_child(p)
	return p


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func quit_game() -> void:
	if game != null:
		game.save_game()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	# Ký tự gõ vào, dùng cho khung chat (giống get_char_pressed của macroquad)
	if game == null or not game.chat_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.unicode >= 32:
		game.pending_chars += String.chr(event.unicode)


func _process(delta: float) -> void:
	Keys.new_frame()
	if menu.screen == Menu.Screen.PLAYING:
		Quality.tick(delta * 1000.0, delta)
		get_viewport().scaling_3d_scale = Quality.render_scale()
		if Keys.pressed(KEY_H) and game.active_can_honk():
			honk_player.play()
		var want := game.active_is_plane()
		if want != ambient_on:
			if want:
				ambient.play()
			else:
				ambient.stop()
			ambient_on = want

		acc += minf(delta, MAX_FRAME)
		game.begin_frame()
		while acc >= STEP:
			game.update(STEP)
			acc -= STEP
		if Keys.pressed(KEY_ESCAPE):
			game.save_game()
			fade.request(Menu.Screen.MENU)
			acc = 0.0
		if game.take_step():
			step_player.volume_db = linear_to_db(0.35 * Menu.master_volume() * Menu.sfx_volume())
			step_player.play()
		game.set_alpha(acc / STEP)
		var sky := game.weather.sky_color()
		world_env.background_color = sky
		world_env.fog_light_color = sky
		GameDraw.draw(game, delta)
		var st := game.status()
		rpc.tick(st[0], st[1])
	else:
		if ambient_on:
			ambient.stop()
			ambient_on = false
		acc = 0.0

	music.volume_db = linear_to_db(Menu.music_volume() * Menu.master_volume())
	fade.update(delta, menu)
	overlay.queue_redraw()


## Được Overlay gọi mỗi lần vẽ
func draw_overlay(ci: CanvasItem) -> void:
	if menu.screen == Menu.Screen.PLAYING:
		GameHud.draw(ci, game)
	else:
		var r := menu.frame(ci, game.font)
		if r == Menu.MenuResult.PLAY:
			fade.request(Menu.Screen.PLAYING)
		elif r == Menu.MenuResult.QUIT:
			quit_game()
	fade.draw(ci, logo, game.font)

# === End of file ===
