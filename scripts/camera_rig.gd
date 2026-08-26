extends Node3D
class_name CameraRig

@export var target_path: NodePath
@export var follow_speed: float = 10.0
@export var look_ahead: float = 0.35
@export var min_distance: float = 8.0
@export var max_distance: float = 28.0
@export var zoom_step: float = 1.6
@export var zoom_smooth: float = 10.0
@export var yaw_speed: float = 1.6
@export var drag_sensitivity: float = 0.006
@export var pitch_degrees: float = -56.0
@export var height_ratio: float = 0.92
@export var back_ratio: float = 0.58
@export var focus_height: float = 1.1
@export var orthogonal: bool = false
@export var fov: float = 40.0
@export var editor_distance: float = 34.0
@export var editor_max_distance: float = 52.0
@export var editor_pan_speed: float = 16.0

var _target: Node3D
var _yaw: float = deg_to_rad(-45.0)
var _distance: float = 16.0
var _desired_distance: float = 16.0
var _play_distance: float = 16.0
var _play_max_distance: float = 28.0
var _dragging: bool = false
var _editor_mode: bool = false

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	add_to_group("camera_rig")
	_play_max_distance = max_distance
	if not target_path.is_empty():
		_target = get_node_or_null(target_path)
	_desired_distance = _distance
	_place_camera()


func set_editor_mode(enabled: bool) -> void:
	_editor_mode = enabled
	if enabled:
		_play_distance = _desired_distance
		max_distance = editor_max_distance
		_desired_distance = clampf(editor_distance, min_distance, max_distance)
	else:
		max_distance = _play_max_distance
		_desired_distance = clampf(_play_distance, min_distance, max_distance)


func is_editor_mode() -> bool:
	return _editor_mode


func get_planar_basis() -> Basis:
	var right := global_transform.basis.x
	right.y = 0.0
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var toward_camera := global_transform.basis.z
	toward_camera.y = 0.0
	if toward_camera.length_squared() < 0.0001:
		toward_camera = Vector3.BACK
	var forward := -toward_camera.normalized()
	return Basis(right, Vector3.UP, forward)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_WHEEL_UP and mouse.pressed:
			_desired_distance = clampf(_desired_distance - zoom_step, min_distance, max_distance)
			get_viewport().set_input_as_handled()
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse.pressed:
			_desired_distance = clampf(_desired_distance + zoom_step, min_distance, max_distance)
			get_viewport().set_input_as_handled()
		elif mouse.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mouse.pressed
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		_yaw -= motion.relative.x * drag_sensitivity
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _target == null:
		_target = get_tree().get_first_node_in_group("player") as Node3D
		if _target == null:
			return

	var rotate_input := Input.get_axis("camera_left", "camera_right")
	_yaw -= rotate_input * yaw_speed * delta
	_distance = lerpf(_distance, _desired_distance, 1.0 - exp(-zoom_smooth * delta))

	if _editor_mode:
		var pan := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if pan != Vector2.ZERO:
			var basis := get_planar_basis()
			var move := (basis.z * -pan.y) + (basis.x * pan.x)
			global_position += move * editor_pan_speed * delta
	else:
		var focus := _target.global_position
		if _target is CharacterBody3D:
			var velocity := (_target as CharacterBody3D).velocity
			velocity.y = 0.0
			focus += velocity * look_ahead
		global_position = global_position.lerp(focus, 1.0 - exp(-follow_speed * delta))

	rotation.y = _yaw
	_place_camera()


func _place_camera() -> void:
	_camera.position = Vector3(0.0, _distance * height_ratio, _distance * back_ratio)
	_camera.rotation.x = deg_to_rad(pitch_degrees)
	_camera.rotation.y = 0.0
	_camera.rotation.z = 0.0
	_camera.look_at(global_position + Vector3.UP * focus_height)
	if orthogonal:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = _distance * 1.2
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = fov
