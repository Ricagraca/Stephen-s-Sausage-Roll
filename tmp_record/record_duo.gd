extends Node
## Temporary: plays a two-player solution in the real 3D view. The partner is a blue block drawn
## here; the owner's moves use the grid with the partner as a wall, like Rules.play.

const OWNER: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
const PARTNER: Dictionary = {"0": "right", "1": "down", "2": "left", "3": "up"}

var _blob: MeshInstance3D
var _view: Node3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var keys: String = FileAccess.get_file_as_string("res://" + args[1]).strip_edges()
	var level: LevelLoader = LevelLoader.parse(FileAccess.get_file_as_string("res://levels/" + args[0]))
	_view = load("res://scenes/level_view_3d.tscn").instantiate()
	_view.set("level_path", "res://levels/" + args[0])
	add_child(_view)
	var cam: Camera3D = _view.find_children("*", "Camera3D", true, false)[0]
	cam.fov = 24.0
	await _wait(30)
	var base: Grid = _view.get("grid")
	_view.get("_state")["partner"] = level.partner
	_blob = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.6, 0.8, 0.6)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.3, 0.75)
	mesh.material = material
	_blob.mesh = mesh
	_view.add_child(_blob)
	_blob.position = _blob_pos(level.partner)
	var done: int = 0
	for key: String in keys:
		var state: Dictionary = _view.get("_state")
		if OWNER.has(key):
			_view.set("grid", Rules.grid_for_owner(base, state))
			_view.call("_apply", OWNER[key])
		else:
			var next: Variant = Rules.try_move_player(base, state, 1, PARTNER[key])
			if next != null:
				_view.set("_state", next)
				create_tween().tween_property(_blob, "position", _blob_pos(next["partner"]), 0.15)
		done += 1
		await _wait(1)
		while _view.get("_tween") != null and _view.get("_tween").is_running():
			await _wait(1)
		await _wait(1)
	var won: bool = Rules.is_won(_view.get("_state"))
	print("RECORD won=%s keys=%d" % [won, done])
	await _wait(60)
	get_tree().quit(0 if won else 1)


func _blob_pos(tile: Vector2i) -> Vector3:
	return _view.call("grid_to_world", tile) + Vector3(0, 0.4, 0)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
