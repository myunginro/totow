## Short-lived signs on the map that something happened: a spreading ring, or icons that rise and fade.
extends RefCounted


static func _ink(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = colour
	mat.no_depth_test = true
	return mat


## Drawn once, unseen, when the map opens, and kept: the shader of these rings is dropped with the last material that
## uses it, and building it again holds up the game for some 60 ms.
static func warm(parent: Node3D, at: Vector3) -> void:
	var ring := MeshInstance3D.new()
	ring.name = "RingShader"
	ring.mesh = TorusMesh.new()
	ring.material_override = _ink(Color(1, 1, 1, 0))
	ring.position = at
	ring.scale = Vector3.ONE * 0.05
	parent.add_child(ring)
	var t := ring.create_tween()
	t.tween_interval(1.0)
	t.tween_callback(ring.hide)


static func ping(parent: Node3D, at: Vector3, colour: Color, radius := 0.55) -> void:
	for n in 2:
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.9
		mesh.outer_radius = 1.0
		mesh.ring_segments = 4
		ring.mesh = mesh
		var mat := _ink(colour)
		ring.material_override = mat
		ring.position = at + Vector3(0, 0.03, 0)
		ring.scale = Vector3(0.05, 0.05, 0.05)
		parent.add_child(ring)
		var t := ring.create_tween()
		t.tween_interval(n * 0.35)
		t.tween_property(ring, "scale", Vector3(radius, 0.05, radius), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.9)
		t.tween_callback(ring.queue_free)
