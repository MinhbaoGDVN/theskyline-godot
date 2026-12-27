# Ported from: src/combat.rs
# Ghi chú khác biệt:
#   - Rust retain_mut -> duyệt và gom phần tử còn sống vào mảng mới, rồi ghi đè mảng gốc.
#     Thứ tự phần tử và thứ tự điểm nổ giữ đúng như bản Rust.
#   - vec3(...).normalize_or_zero() -> kiểm tra độ dài thủ công.
#   - rgb: [f32; 3] -> Color.
#   - Đạn và hạt bụi chỉ có logic ở đây. Phần vẽ (MeshInstance3D / GPUParticles3D) thuộc scene game.
class_name Combat
extends RefCounted

const PALETTE: Array = [
	Color(1.0, 0.55, 0.1),
	Color(1.0, 0.85, 0.3),
	Color(0.35, 0.35, 0.35),
]


class Shell:
	var pos: Vector3 = Vector3.ZERO
	var vel: Vector3 = Vector3.ZERO
	var life: float = 0.0

	func _init(p_pos: Vector3 = Vector3.ZERO, p_vel: Vector3 = Vector3.ZERO) -> void:
		pos = p_pos
		vel = p_vel
		life = 6.0


class Particle:
	var pos: Vector3 = Vector3.ZERO
	var vel: Vector3 = Vector3.ZERO
	var life: float = 0.0
	var rgb: Color = Color.WHITE


## Cập nhật đạn. Trả về các điểm nổ khi đạn trúng đất hoặc tòa nhà.
static func step_shells(shells: Array, dt: float, city: City) -> Array:
	var blasts: Array = []
	var kept: Array = []
	for s in shells:
		s.vel.y -= 25.0 * dt
		s.pos += s.vel * dt
		s.life -= dt
		var dead: bool = s.pos.y <= 0.3 or city.hit(Vector2(s.pos.x, s.pos.z), 0.4, s.pos.y) or s.life <= 0.0
		if dead and s.life > 0.0:
			blasts.append(Vector3(s.pos.x, maxf(s.pos.y, 0.5), s.pos.z))
		if not dead:
			kept.append(s)
	shells.clear()
	shells.append_array(kept)
	return blasts


static func burst(out: Array, pos: Vector3, n: int, speed: float) -> void:
	for i in range(n):
		var raw := Vector3(Config.rnd(-0.5, 0.5), Config.rnd(0.2, 0.8), Config.rnd(-0.5, 0.5))
		var dir := raw.normalized() if raw.length_squared() > 0.0 else Vector3.ZERO
		var p := Particle.new()
		p.pos = pos
		p.vel = dir * speed * Config.rnd(0.5, 1.0)
		p.life = Config.rnd(0.6, 1.2)
		p.rgb = PALETTE[i % PALETTE.size()]
		out.append(p)


static func step_particles(particles: Array, dt: float) -> void:
	var kept: Array = []
	for p in particles:
		p.vel.y -= 25.0 * dt
		p.pos += p.vel * dt
		p.life -= dt
		if p.life > 0.0 and p.pos.y >= 0.0:
			kept.append(p)
	particles.clear()
	particles.append_array(kept)

# === End of file ===
