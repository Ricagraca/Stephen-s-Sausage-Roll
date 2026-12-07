class_name OrbitCamera
extends Camera3D
## A free camera that circles a target point. Drag with the right mouse button to rotate
## and tilt, use the wheel to zoom, middle-click to go back to the starting view.

## Radians turned per pixel dragged.
const DRAG_SPEED: float = 0.008
## One wheel notch keeps this share of the distance, so zoom feels even near and far.
const ZOOM_STEP: float = 0.9
const MIN_DISTANCE: float = 3.0
const MAX_DISTANCE: float = 60.0
## Tilt limits in radians: above the ground, and short of straight down where it would flip.
const MIN_PITCH: float = 0.15
const MAX_PITCH: float = 1.5

var _target := Vector3.ZERO
var _start_offset := Vector3(3, 12, 5)
var _yaw: float
var _pitch: float
var _distance: float


func _ready() -> void:
	reset()


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		drag(motion.relative)
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom(ZOOM_STEP)
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom(1.0 / ZOOM_STEP)
	elif button.button_index == MOUSE_BUTTON_MIDDLE:
		reset()


## Sets what to circle and where to start, as an offset from that point.
func look_from(target: Vector3, offset: Vector3) -> void:
	_target = target
	_start_offset = offset
	reset()


func reset() -> void:
	_distance = _start_offset.length()
	_yaw = atan2(_start_offset.x, _start_offset.z)
	_pitch = asin(_start_offset.y / _distance)
	_update()


## Rotates and tilts by a mouse movement in pixels.
func drag(pixels: Vector2) -> void:
	_yaw -= pixels.x * DRAG_SPEED
	_pitch = clampf(_pitch + pixels.y * DRAG_SPEED, MIN_PITCH, MAX_PITCH)
	_update()


## Multiplies the distance to the target: below 1 zooms in, above 1 zooms out.
func zoom(factor: float) -> void:
	_distance = clampf(_distance * factor, MIN_DISTANCE, MAX_DISTANCE)
	_update()


## Turns yaw, pitch and distance (spherical coordinates) into a position facing the target.
func _update() -> void:
	var flat: float = cos(_pitch)
	var direction := Vector3(sin(_yaw) * flat, sin(_pitch), cos(_yaw) * flat)
	position = _target + direction * _distance
	basis = Basis.looking_at(-direction)
