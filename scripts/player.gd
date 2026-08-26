extends CharacterBody3D
class_name Player

@export var walk_speed: float = 4.4
@export var sprint_speed: float = 7.2
@export var acceleration: float = 22.0
@export var deceleration: float = 18.0
@export var turn_speed: float = 14.0
@export var mouse_deadzone: float = 0.35

var _aim_point: Vector3 = Vector3.ZERO
var _controlled: bool = true

@onready var _visual: Node3D = $Visual
@onready var _aim_cursor: MeshInstance3D = $AimCursor


func _ready() -> void:
	add_to_group("player")
	_aim_cursor.top_level = true


func set_controlled(enabled: bool) -> void:
	_controlled = enabled
	_aim_cursor.visible = enabled
	if not enabled:
		velocity.x = 0.0
		velocity.z = 0.0


func is_controlled() -> bool:
	return _controlled


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	if _controlled:
		var move_dir := _camera_relative_move_dir()
		_apply_move(move_dir, delta)
		_update_aim()
		_face_aim(delta)
	else:
		_apply_move(Vector3.ZERO, delta)
	move_and_slide()
	if _aim_cursor.visible:
		_aim_cursor.global_position = _aim_point + Vector3.UP * 0.03


func get_aim_point() -> Vector3:
	return _aim_point


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
	else:
		velocity.y = 0.0


func _camera_relative_move_dir() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input == Vector2.ZERO:
		return Vector3.ZERO

	var rig := get_tree().get_first_node_in_group("camera_rig") as CameraRig
	var basis: Basis
	if rig:
		basis = rig.get_planar_basis()
	else:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return Vector3.ZERO
		var forward := -cam.global_basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := cam.global_basis.x
		right.y = 0.0
		right = right.normalized()
		basis = Basis(right, Vector3.UP, forward)

	var direction := (basis.z * -input.y) + (basis.x * input.x)
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return Vector3.ZERO
	return direction.normalized()


func _apply_move(move_dir: Vector3, delta: float) -> void:
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var target := move_dir * speed
	var rate := acceleration if move_dir != Vector3.ZERO else deceleration
	horizontal = horizontal.move_toward(target, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _update_aim() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_aim_point = global_position - _visual.global_basis.z
		return

	var mouse := get_viewport().get_mouse_position()
	var origin := cam.project_ray_origin(mouse)
	var ray_dir := cam.project_ray_normal(mouse)
	var plane := Plane(Vector3.UP, global_position.y)
	var hit = plane.intersects_ray(origin, ray_dir)
	if hit == null:
		_aim_point = global_position - _visual.global_basis.z
		return
	_aim_point = hit


func _face_aim(delta: float) -> void:
	var offset := _aim_point - global_position
	offset.y = 0.0
	if offset.length() < mouse_deadzone:
		var move := Vector3(velocity.x, 0.0, velocity.z)
		if move.length() > 0.15:
			offset = move
		else:
			return
	var target_basis := Basis.looking_at(offset.normalized(), Vector3.UP)
	_visual.basis = _visual.basis.slerp(target_basis, 1.0 - exp(-turn_speed * delta)).orthonormalized()
