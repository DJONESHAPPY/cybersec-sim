extends Node3D
class_name OfficeBuilder

const FLOOR_W := 32.0
const FLOOR_D := 24.0

func _ready() -> void:
	_build()


func _build() -> void:
	_add_floor()
	_add_walls()
	_add_furniture()
	_add_lights()


func _add_floor() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(FLOOR_W, FLOOR_D)
	mesh.subdivide_width = 8
	mesh.subdivide_depth = 8

	var shader := load("res://shaders/floor_grid.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("meters_x", FLOOR_W)
	mat.set_shader_parameter("meters_z", FLOOR_D)
	mesh.material = mat

	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = mesh
	floor_mesh.position = Vector3(0.0, 0.0, 0.0)
	add_child(floor_mesh)

	_box(Vector3(0.0, -0.05, 0.0), Vector3(FLOOR_W, 0.1, FLOOR_D), Color(0.08, 0.09, 0.1), true, false)


func _add_walls() -> void:
	var wall := Color(0.18, 0.22, 0.26)
	var trim := Color(0.12, 0.14, 0.16)

	var t := 0.35
	var h := 3.2
	var hw := FLOOR_W * 0.5
	var hd := FLOOR_D * 0.5

	# Outer shell with a south doorway.
	_box(Vector3(0.0, h * 0.5, -hd), Vector3(FLOOR_W, h, t), wall)
	_box(Vector3(-8.8, h * 0.5, hd), Vector3(14.4, h, t), wall)
	_box(Vector3(8.8, h * 0.5, hd), Vector3(14.4, h, t), wall)
	_box(Vector3(-hw, h * 0.5, 0.0), Vector3(t, h, FLOOR_D), wall)
	_box(Vector3(hw, h * 0.5, 0.0), Vector3(t, h, FLOOR_D), wall)
	_box(Vector3(0.0, 0.08, hd), Vector3(FLOOR_W, 0.16, t + 0.1), trim)

	# Server room (west) with a doorway on the east wall.
	_box(Vector3(-10.5, 1.6, -7.6), Vector3(t, 3.2, 8.2), wall)
	_box(Vector3(-10.5, 1.6, -0.85), Vector3(t, 3.2, 1.4), wall)
	_box(Vector3(-13.6, 1.6, -0.25), Vector3(6.4, 3.2, t), wall)

	# Meeting room (east) with a doorway on the west wall.
	_box(Vector3(9.5, 1.6, 6.6), Vector3(t, 3.2, 2.8), wall)
	_box(Vector3(9.5, 1.6, 1.5), Vector3(t, 3.2, 3.0), wall)
	_box(Vector3(12.7, 1.6, 0.0), Vector3(6.4, 3.2, t), wall)

	# Cubicle half-walls.
	var cubicle := Color(0.28, 0.32, 0.34)
	_box(Vector3(-3.0, 0.6, 2.5), Vector3(8.0, 1.2, 0.12), cubicle)
	_box(Vector3(-3.0, 0.6, 6.5), Vector3(8.0, 1.2, 0.12), cubicle)
	_box(Vector3(-7.0, 0.6, 4.5), Vector3(0.12, 1.2, 4.0), cubicle)
	_box(Vector3(1.0, 0.6, 4.5), Vector3(0.12, 1.2, 4.0), cubicle)
	_box(Vector3(-3.0, 0.6, 4.5), Vector3(0.12, 1.2, 4.0), cubicle)

	_box(Vector3(-3.0, 0.6, -3.5), Vector3(8.0, 1.2, 0.12), cubicle)
	_box(Vector3(-7.0, 0.6, -5.5), Vector3(0.12, 1.2, 4.0), cubicle)
	_box(Vector3(1.0, 0.6, -5.5), Vector3(0.12, 1.2, 4.0), cubicle)
	_box(Vector3(-3.0, 0.6, -5.5), Vector3(0.12, 1.2, 4.0), cubicle)


func _add_furniture() -> void:
	var desk := Color(0.23, 0.17, 0.13)
	var screen := Color(0.08, 0.12, 0.14)
	var glow := Color(0.2, 0.85, 0.55)
	var rack := Color(0.12, 0.13, 0.15)

	var desks := [
		Vector3(-5.0, 0.4, 3.5),
		Vector3(-1.0, 0.4, 3.5),
		Vector3(-5.0, 0.4, 5.5),
		Vector3(-1.0, 0.4, 5.5),
		Vector3(-5.0, 0.4, -4.5),
		Vector3(-1.0, 0.4, -4.5),
		Vector3(-5.0, 0.4, -6.5),
		Vector3(-1.0, 0.4, -6.5),
		Vector3(12.2, 0.4, 4.5),
	]
	for pos in desks:
		_box(pos, Vector3(1.6, 0.08, 0.8), desk)
		_box(pos + Vector3(0.0, 0.28, -0.28), Vector3(0.7, 0.42, 0.06), screen)
		_box(pos + Vector3(0.0, -0.22, 0.0), Vector3(1.5, 0.36, 0.7), Color(0.16, 0.12, 0.1))

	var racks := [
		Vector3(-13.5, 0.95, -8.5),
		Vector3(-12.0, 0.95, -8.5),
		Vector3(-13.5, 0.95, -6.4),
		Vector3(-12.0, 0.95, -6.4),
	]
	for pos in racks:
		_box(pos, Vector3(0.7, 1.9, 0.9), rack)
		_emissive_box(pos + Vector3(0.32, 0.2, 0.0), Vector3(0.04, 1.2, 0.55), glow)


func _add_lights() -> void:
	var points := [
		Vector3(-3.0, 3.4, 4.5),
		Vector3(-3.0, 3.4, -5.0),
		Vector3(-12.8, 3.2, -6.5),
		Vector3(12.0, 3.2, 4.0),
		Vector3(4.0, 3.6, 0.0),
	]
	for pos in points:
		var light := OmniLight3D.new()
		light.position = pos
		light.light_color = Color(0.72, 0.88, 0.95)
		light.light_energy = 1.15
		light.omni_range = 9.0
		light.shadow_enabled = false
		add_child(light)


func _box(center: Vector3, size: Vector3, color: Color, collision: bool = true, visible: bool = true) -> void:
	if visible:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.72
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.metallic = 0.15
		mesh.material = mat
		mi.mesh = mesh
		mi.position = center
		add_child(mi)

	if collision:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = center
		body.add_child(col)
		add_child(body)


func _emissive_box(center: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	mesh.material = mat
	mi.mesh = mesh
	mi.position = center
	add_child(mi)
