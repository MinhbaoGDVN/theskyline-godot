extends SceneTree
func _init() -> void:
	# Phiên bản cũ: push_box rồi biến đổi từng đỉnh
	var xf := Transform3D(Basis(Vector3.UP, 0.7), Vector3(3, 1, -2))
	var old := MeshBuilder.new()
	Render.push_box(old, Vector3(0.1, 0.5, 0.2), Vector3(0.5, 1.2, 0.3), Color.RED)
	var old_t := []
	for i in range(old.size()):
		old_t.append(xf * old.pos[i])
	var nw := MeshBuilder.new()
	Render.push_box_xf(nw, xf, Vector3(0.1, 0.5, 0.2), Vector3(0.5, 1.2, 0.3), Color.RED)
	var maxd := 0.0
	for i in range(old_t.size()):
		maxd = maxf(maxd, (old_t[i] - nw.pos[i]).length())
	print("vertex count old=%d new=%d  max position diff=%.8f" % [old.size(), nw.size(), maxd])
	# Phiên bản đơn vị: push_box_xf với identity phải giống push_box hệt
	var a := MeshBuilder.new(); Render.push_box(a, Vector3(1,2,3), Vector3(2,4,6), Color.BLUE)
	var b := MeshBuilder.new(); Render.push_box_xf(b, Transform3D(), Vector3(1,2,3), Vector3(2,4,6), Color.BLUE)
	var d2 := 0.0
	var dc := 0.0
	for i in range(a.size()):
		d2 = maxf(d2, (a.pos[i] - b.pos[i]).length())
		dc = maxf(dc, absf(a.col[i].r - b.col[i].r))
	print("identity equal: pos diff=%.8f color diff=%.8f" % [d2, dc])
	quit()
