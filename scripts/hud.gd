extends CanvasLayer

@onready var _status: Label = $Root/Status
@onready var _help: Label = $Root/Help
@onready var _toggle: Button = $Root/EditorToggle
@onready var _palette: HBoxContainer = $Root/Palette
@onready var _wall: Button = $Root/Palette/Wall
@onready var _door: Button = $Root/Palette/Door
@onready var _window: Button = $Root/Palette/Window


func _ready() -> void:
	var group := ButtonGroup.new()
	_wall.button_group = group
	_door.button_group = group
	_window.button_group = group
	_toggle.toggled.connect(_on_editor_toggled)
	_wall.pressed.connect(func() -> void: _select_kind(BuildEditor.Kind.WALL))
	_door.pressed.connect(func() -> void: _select_kind(BuildEditor.Kind.DOOR))
	_window.pressed.connect(func() -> void: _select_kind(BuildEditor.Kind.WINDOW))
	_palette.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_editor"):
		_toggle.button_pressed = not _toggle.button_pressed
		get_viewport().set_input_as_handled()


func _on_editor_toggled(enabled: bool) -> void:
	var editor := _editor()
	if editor:
		editor.set_active(enabled)
	_palette.visible = enabled
	if enabled:
		_wall.button_pressed = true
		_select_kind(BuildEditor.Kind.WALL)
		_help.text = "WASD pan camera   R rotate   LMB place   RMB delete\nQ/E orbit   Scroll zoom   Tab or button to exit"
	else:
		_help.text = "WASD move   Shift sprint   Mouse aim\nQ/E or middle-mouse rotate camera   Scroll zoom"


func _select_kind(kind: BuildEditor.Kind) -> void:
	var editor := _editor()
	if editor:
		editor.set_kind(kind)


func _editor() -> BuildEditor:
	return get_tree().get_first_node_in_group("build_editor") as BuildEditor


func _process(_delta: float) -> void:
	var editor := _editor()
	if editor and editor.is_active():
		var names := {
			BuildEditor.Kind.WALL: "WALL",
			BuildEditor.Kind.DOOR: "DOOR",
			BuildEditor.Kind.WINDOW: "WINDOW",
		}
		_status.text = "EDITOR  ·  %s" % names[editor.get_kind()]
		_toggle.text = "EXIT EDITOR"
		return

	_toggle.text = "EDITOR MODE"
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var speed := Vector3(player.velocity.x, 0.0, player.velocity.z).length()
	_status.text = "SOC FLOOR  ·  %.1f m/s" % speed
