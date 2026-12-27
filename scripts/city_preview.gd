# Scene xem trước (không thuộc bản Rust): dựng thành phố và một ô tô điều khiển
# bằng W/A/S/D. Dùng để kiểm tra vehicle.gd, city.gd, road.gd, house.gd cùng nhau.
# Vòng lặp bước cố định 60 Hz giữ đúng STEP / MAX_FRAME / accumulator của main.rs.
extends Node3D

const STEP: float = 1.0 / 60.0
const MAX_FRAME: float = 0.25

var city: City
var car: Vehicle
var cam: ChaseCam
var car_model: Node3D
var acc: float = 0.0


func _ready() -> void:
	randomize()
	city = City.new()
	add_child(city)
	city.generate()

	car = Vehicle.default_fleet()[0]
	car_model = preload("res://scenes/models/car.tscn").instantiate()
	Render.unshade(car_model)
	add_child(car_model)

	cam = ChaseCam.new()
	add_child(cam)
	cam.make_current()
	cam.update(0.0, car)
	cam.apply_camera()


func _process(delta: float) -> void:
	acc += minf(delta, MAX_FRAME)
	while acc >= STEP:
		var c := Controls.read()
		car.update(STEP, c, city)
		cam.update(STEP, car)
		acc -= STEP
	car_model.transform = car.transform()
	cam.apply_camera()
