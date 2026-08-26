extends Node3D
class_name BuildEditor

enum Kind { WALL, DOOR, WINDOW }

const CELL := 2.0
const WALL_LENGTH := 2.0
const WALL_THICK := 0.22
const WALL_HEIGHT := 3.0
const FLOOR_HALF_W := 16.0
const FLOOR_HALF_D := 12.0

const COLOR_WALL := Color(0.22, 0.27, 0.32)
const COLOR_FRAME := Color(0.16, 0.18, 0.2)
const COLOR_GLASS := Color(0.35, 0.72, 0.82, 0.38)
const COLOR_GHOST_OK := Color(0.3, 0.85, 0.75, 0.38)
const COLOR_GHOST_BAD := Color(0.9, 0.28, 0.28, 0.42)

var _active: bool = false
var _kind: Kind = Kind.WALL
var _rot_index: int = 0
var _ghost: Node3D
var _occupancy: Dictionary = {}

@onready var _placed_root: Node3D = $Placed


func _ready() -> void:
	add_to_group("build_editor")
	_ghost = Node3D.new()
	_ghost.visible = false
	add_child(_ghost)
	_rebuild_ghost()


func is_active() -> bool:
	return _active


func get_kind() -> Kind:
	return _kind


func set_active(enabled: bool) -> void:
	_active = enabled
	_ghost.visible = enabled
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.set_controlled(not enabled)
	var rig := get_tree().get_first_node_in_group("camera_rig") as CameraRig
	if rig:
		rig.set_editor_mode(enabled)


func set_kind(kind: Kind) -> void:
	_kind = kind
	_rebuild_ghost()


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("rotate_placeable"):
		_rot_index = (_rot_index + 1) % 2
		_rebuild_ghost()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			_try_place()
			get_viewport().set_input_as_handled()
		elif mouse.button_index == MOUSE_BUTTON_RIGHT:
			_try_delete()
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _active:
		return
	var point = _mouse_on_floor()
	if point == null:
		_ghost.visible = false
		return
	_ghost.visible = true
	var snapped := _snap(point)
	_ghost.global_position = snapped
	_ghost.rotation.y = _yaw()
	_tint_ghost(_can_place(snapped))


func _try_place() -> void:
	var point = _mouse_on_floor()
	if point == null:
		return
	var snapped := _snap(point)
	if not _can_place(snapped):
		return
	var piece := _make_piece(_kind, false)
	piece.position = snapped
	piece.rotation.y = _yaw()
	var key := _occupancy_key(snapped)
	piece.set_meta("occupancy_key", key)
	piece.add_to_group("player_placed")
	_placed_root.add_child(piece)
	_occupancy[key] = piece


func _try_delete() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(mouse)
	var to := from + cam.project_ray_normal(mouse) * 200.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var node := hit.collider as Node
	var piece := _find_placed(node)
	if piece == null:
		return
	if piece.has_meta("occupancy_key"):
		_occupancy.erase(piece.get_meta("occupancy_key"))
	piece.queue_free()


func _find_placed(node: Node) -> Node3D:
	var current := node
	while current:
		if current.is_in_group("player_placed"):
			return current as Node3D
		current = current.get_parent()
	return null


func _can_place(snapped: Vector3) -> bool:
	if absf(snapped.x) > FLOOR_HALF_W - 1.0 or absf(snapped.z) > FLOOR_HALF_D - 1.0:
		return false
	return not _occupancy.has(_occupancy_key(snapped))


func _occupancy_key(snapped: Vector3) -> String:
	return "%d:%d" % [roundi(snapped.x / CELL), roundi(snapped.z / CELL)]


func _snap(point: Vector3) -> Vector3:
	return Vector3(snappedf(point.x, CELL), 0.0, snappedf(point.z, CELL))


func _yaw() -> float:
	return _rot_index * TAU * 0.25


func _mouse_on_floor() -> Variant:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var origin := cam.project_ray_origin(get_viewport().get_mouse_position())
	var ray_dir := cam.project_ray_normal(get_viewport().get_mouse_position())
	return Plane(Vector3.UP, 0.0).intersects_ray(origin, ray_dir)


func _rebuild_ghost() -> void:
	for child in _ghost.get_children():
		_ghost.remove_child(child)
		child.free()
	_ghost.add_child(_make_piece(_kind, true))


func _tint_ghost(ok: bool) -> void:
	var color := COLOR_GHOST_OK if ok else COLOR_GHOST_BAD
	_apply_tint(_ghost, color)


func _apply_tint(node: Node, color: Color) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var mat := mesh_instance.get_active_material(0)
		if mat is StandardMaterial3D:
			var smat := mat as StandardMaterial3D
			smat.albedo_color = color
			if color.a < 1.0:
				smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			else:
				smat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	for child in node.get_children():
		_apply_tint(child, color)


func _make_piece(kind: Kind, ghost: bool) -> Node3D:
	var root := Node3D.new()
	match kind:
		Kind.WALL:
			_add_box(root, Vector3(0.0, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_LENGTH, WALL_HEIGHT, WALL_THICK), COLOR_WALL, not ghost)
		Kind.DOOR:
			_add_box(root, Vector3(-0.85, WALL_HEIGHT * 0.5, 0.0), Vector3(0.3, WALL_HEIGHT, WALL_THICK), COLOR_FRAME, not ghost)
			_add_box(root, Vector3(0.85, WALL_HEIGHT * 0.5, 0.0), Vector3(0.3, WALL_HEIGHT, WALL_THICK), COLOR_FRAME, not ghost)
			_add_box(root, Vector3(0.0, 2.75, 0.0), Vector3(1.4, 0.5, WALL_THICK), COLOR_FRAME, not ghost)
		Kind.WINDOW:
			_add_box(root, Vector3(0.0, 0.45, 0.0), Vector3(WALL_LENGTH, 0.9, WALL_THICK), COLOR_WALL, not ghost)
			_add_box(root, Vector3(-0.9, 1.7, 0.0), Vector3(0.2, 1.6, WALL_THICK), COLOR_WALL, not ghost)
			_add_box(root, Vector3(0.9, 1.7, 0.0), Vector3(0.2, 1.6, WALL_THICK), COLOR_WALL, not ghost)
			_add_box(root, Vector3(0.0, 2.65, 0.0), Vector3(WALL_LENGTH, 0.7, WALL_THICK), COLOR_WALL, not ghost)
			_add_box(root, Vector3(0.0, 1.7, 0.0), Vector3(1.6, 1.4, 0.06), COLOR_GLASS, not ghost)
	if ghost:
		_make_materials_unique(root)
	return root


func _make_materials_unique(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var mat := mesh_instance.get_active_material(0)
		if mat:
			mesh_instance.material_override = mat.duplicate()
	for child in node.get_children():
		_make_materials_unique(child)


func _add_box(parent: Node3D, center: Vector3, size: Vector3, color: Color, collision: bool) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	mi.mesh = mesh
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if not collision else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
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
		parent.add_child(body)
