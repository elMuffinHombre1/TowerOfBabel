class_name CameraRig
extends Node3D

# Hybrid camera.
#  - OVERVIEW: high, angled TFT-style view of the whole board (default, for planning)
#  - ACTION SHOT: when anyone attacks, swoops behind the attacker's shoulder facing
#    the target (Expedition 33 style), holds, then returns to the overview
#  - Tab: toggle a shoulder view of whoever's turn it is
#  - Mouse wheel: zoom the overview. Q / E: rotate the overview around the board
# Needs a Camera3D child called "Camera3D".

enum Mode { OVERVIEW, SHOULDER }

@export var overview_pitch_deg: float = 55.0      # 90 = straight down
@export var zoom_min: float = 6.0
@export var zoom_max: float = 26.0
@export var smoothing: float = 5.0                # higher = snappier
@export var action_shot_time: float = 1.3          # seconds the attack shot holds

@export_group("Shoulder shot")
@export var shoulder_back: float = 3.6
@export var shoulder_up: float = 2.5
@export var shoulder_side: float = 1.1

@onready var camera: Camera3D = $Camera3D

var mode: Mode = Mode.OVERVIEW
var focus: Vector3 = Vector3.ZERO
var distance: float = 14.0
var yaw_deg: float = 0.0

var active_unit: BaseCharacter = null    # whose turn it is
var look_point: Vector3 = Vector3.ZERO   # what the shoulder view looks toward

var _shot_transform: Transform3D
var _shot_until: float = 0.0


# Call once the board is built
func frame_board(grid: HexGrid) -> void:
	focus = grid.get_center()
	distance = clampf(grid.get_radius() * 2.1, zoom_min, zoom_max)
	camera.global_transform = _overview_transform()


func set_active(unit: BaseCharacter, look_at_point: Vector3) -> void:
	active_unit = unit
	look_point = look_at_point


func play_action_shot(attacker: BaseCharacter, target: BaseCharacter) -> void:
	_shot_transform = _shoulder_transform(attacker.global_position, target.global_position)
	_shot_until = _now() + action_shot_time


func _process(delta: float) -> void:
	var desired: Transform3D
	if _now() < _shot_until:
		desired = _shot_transform
	elif mode == Mode.SHOULDER and is_instance_valid(active_unit) and active_unit.is_alive:
		desired = _shoulder_transform(active_unit.global_position, look_point)
	else:
		desired = _overview_transform()

	var t := 1.0 - exp(-smoothing * delta)
	camera.global_transform = camera.global_transform.interpolate_with(desired, t)


func _overview_transform() -> Transform3D:
	var pitch := deg_to_rad(overview_pitch_deg)
	var yaw := deg_to_rad(yaw_deg)
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	return Transform3D(Basis(), focus + offset).looking_at(focus, Vector3.UP)


# Behind and to the right of `from`, looking past it toward `toward`
func _shoulder_transform(from: Vector3, toward: Vector3) -> Transform3D:
	var dir := toward - from
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var right := dir.cross(Vector3.UP).normalized()
	var pos := from - dir * shoulder_back + Vector3.UP * shoulder_up + right * shoulder_side
	var target := from.lerp(toward, 0.6) + Vector3.UP * 0.8
	return Transform3D(Basis(), pos).looking_at(target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		match key.keycode:
			KEY_TAB:
				mode = Mode.OVERVIEW if mode == Mode.SHOULDER else Mode.SHOULDER
			KEY_Q:
				yaw_deg -= 60.0
			KEY_E:
				yaw_deg += 60.0

	var wheel := event as InputEventMouseButton
	if wheel and wheel.pressed:
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance - 1.0, zoom_min, zoom_max)
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance + 1.0, zoom_min, zoom_max)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
