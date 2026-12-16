class_name LevelView
extends Node2D
## Draws a Grid as coloured squares. Only renders; never changes the grid.

## Pixels per grid tile. World position = grid position * TILE_SIZE.
const TILE_SIZE: int = 64

const STEPHEN_SCENE: PackedScene = preload("res://scenes/stephen.tscn")
const SAUSAGE_SCENE: PackedScene = preload("res://scenes/sausage.tscn")

## The second player has no fork, so the same four keys walk him in the four directions.
const PARTNER_KEYS: Dictionary = {
	"forward": "up", "backward": "down", "turn_left": "left", "turn_right": "right"
}

## Level file to load. Set by the parent (e.g. the level picker) before entering the tree.
@export var level_path: String = "res://levels/level_01.txt"

var grid: Grid

var _level: LevelLoader

var _stephen: Stephen
# The second player; only exists online, on a level with a P.
var _partner: Stephen
# The Stephen the player at this screen controls; the camera follows him.
var _mine: Stephen
# The game state the rules work on; nodes below only mirror it (see Rules.try_move).
var _state: Dictionary = {}
var _sausage_nodes: Array[Sausage] = []
var _is_over: bool = false
# Earlier states, newest last. States are plain data, so undo is just popping one.
var _history: Array[Dictionary] = []
var _initial_state: Dictionary = {}
var _message_layer: CanvasLayer

@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	_level = LevelLoader.parse(FileAccess.get_file_as_string(level_path))
	if _level == null:
		push_error("LevelView: %s is malformed" % level_path)
		return
	grid = _level.grid
	# Anything outside the grid looks like open water, since the camera follows Stephen.
	RenderingServer.set_default_clear_color(Palette.TILE_COLORS[Grid.Tile.WATER])
	_spawn_stephen()
	for s: Dictionary in _level.sausages:
		_spawn_sausage(s["pos"], s["horizontal"])
	SausageRules.cook_initial(grid, _state["sausages"])
	for i in _sausage_nodes.size():
		_sausage_nodes[i].cooked = _state["sausages"][i]["cooked"]
	_state["pos"] = _stephen.grid_pos
	_state["facing"] = _stephen.facing
	if Network.is_online():
		_connect_network()
	_initial_state = _state.duplicate(true)
	queue_redraw()


## Top-left corner, in world pixels, of the tile at a grid position.
func grid_to_world(pos: Vector2i) -> Vector2:
	return Vector2(pos * TILE_SIZE)


func _spawn_stephen() -> void:
	if grid.stephen_start == Vector2i(-1, -1):
		return
	_stephen = STEPHEN_SCENE.instantiate()
	# Set before add_child so Stephen's _ready draws the fork the right way.
	_stephen.facing = _level.facing
	add_child(_stephen)
	_mine = _stephen
	_stephen.grid_pos = grid.stephen_start
	_stephen.position = grid_to_world(grid.stephen_start)


func _spawn_sausage(pos: Vector2i, horizontal: bool) -> void:
	# A sausage fully in water is a lost game (see the lose issue); never start in that state.
	var second: Vector2i = pos + (Vector2i.RIGHT if horizontal else Vector2i.DOWN)
	if grid.get_tile(pos) == Grid.Tile.WATER and grid.get_tile(second) == Grid.Tile.WATER:
		push_error("LevelView: sausage at %s would be fully in water" % pos)
		return
	var sausage: Sausage = SAUSAGE_SCENE.instantiate()
	add_child(sausage)
	sausage.grid_pos = pos
	sausage.horizontal = horizontal
	sausage.position = grid_to_world(pos)
	_sausage_nodes.append(sausage)
	var list: Array = _state.get_or_add("sausages", [])
	list.append({"pos": pos, "horizontal": horizontal})


func _unhandled_input(event: InputEvent) -> void:
	if _stephen == null:
		return
	# Allowed even when the game is over, so a lost level can be undone. Not online (US-126):
	# one player rewinding alone would leave the two screens different.
	if not Network.is_online():
		if event.is_action_pressed("undo"):
			_undo()
		elif event.is_action_pressed("restart"):
			_restore(_initial_state)
			_history.clear()
	if _is_over:
		return
	if event.is_action_pressed("turn_left"):
		_apply("turn_left")
	elif event.is_action_pressed("turn_right"):
		_apply("turn_right")


func _connect_network() -> void:
	if _level.partner != Vector2i(-1, -1):
		_state["partner"] = _level.partner
		_spawn_partner()
	if _level.ride:
		_state["ride"] = true
	Network.action_requested.connect(_on_action_requested)
	Network.action_confirmed.connect(_perform)


## The same scene as Stephen, in another colour and without the fork.
func _spawn_partner() -> void:
	_partner = STEPHEN_SCENE.instantiate()
	_partner.body_color = Palette.PARTNER_COLOR
	_partner.has_fork = false
	add_child(_partner)
	_partner.grid_pos = _level.partner
	_partner.position = grid_to_world(_level.partner)
	if not multiplayer.is_server():
		_mine = _partner


## A key press. Online it only asks the host; the move happens when the host confirms it.
func _apply(action: String) -> void:
	if _is_over:
		return
	if Network.is_online():
		Network.request_action(action)
	# Ignore input mid-animation so the nodes never lag a state behind.
	elif not _stephen.is_busy():
		_perform(0, action)


## Host only: passes on what the rules allow. A request from a player who is still animating is
## dropped, which keeps the same walking speed as single player for both of them.
func _on_action_requested(player: int, action: String) -> void:
	if player == 1:
		action = PARTNER_KEYS.get(action, "")
	var actor: Stephen = _partner if player == 1 and _partner != null else _stephen
	if _is_over or actor.is_busy():
		return
	# A grill step the rules refuse still makes Stephen scream, so it is passed on too.
	var dir: int = {"forward": 1, "backward": -1}.get(action, 0)
	var screams: bool = player == 0 and dir != 0 and _faces_grill(dir)
	if screams or Rules.play(grid, _state, player, action) != null:
		Network.confirm_action(player, action)


func _faces_grill(dir: int) -> bool:
	var owner_grid: Grid = Rules.grid_for_owner(grid, _state)
	return Rules.steps_onto_grill(owner_grid, _state["pos"], _state["facing"], dir)


## Does one action of one player and animates to the new state. Both peers run this with the
## same actions in the same order, so their states stay equal (see Rules.play). It never skips
## an action because of an animation: a skipped one would desync the screens.
func _perform(player: int, action: String) -> void:
	var dir: int = {"forward": 1, "backward": -1}.get(action, 0)
	if player == 0 and dir != 0 and _faces_grill(dir):
		Events.stephen_screamed.emit()
		_touch_grill(action)
		return
	var next: Variant = Rules.play(grid, _state, player, action)
	if next == null:
		return
	_history.append(_state)
	_state = next
	_mirror_state()
	_check_end()


## Onto the grill and back. Sausages pushed on the way stay rolled, which then counts as a turn
## (undo, win, lose). If he cannot even touch it, he only screams.
func _touch_grill(action: String) -> void:
	var after: Variant = Rules.play(grid, _state, 0, action)
	if after == null:
		_stephen.scream()
		return
	var dir: int = 1 if action == "forward" else -1
	var target: Vector2i = Rules.step(_state["pos"], _state["facing"], dir)
	_stephen.touch(target)
	var carried: int = SausageRules.stabbed_index(_state["sausages"])
	if carried >= 0:
		_bounce_sausage(_sausage_nodes[carried], grid_to_world(target - _state["pos"]))
	if after == _state:
		return
	_history.append(_state)
	_state = after
	_mirror_sausages()
	_check_end()


## The sausage on the fork goes with Stephen and comes back, in step with Stephen.touch().
func _bounce_sausage(node: Sausage, offset: Vector2) -> void:
	var bounce: Tween = node.create_tween()
	bounce.tween_property(node, "position", node.position + offset, 0.08)
	bounce.tween_interval(0.2)
	bounce.tween_property(node, "position", node.position, 0.08)


func _check_end() -> void:
	if Rules.is_game_over(grid, _state):
		_end_game()
	elif Rules.is_won(_state):
		_win()


func _undo() -> void:
	if _history.is_empty() or _stephen.is_busy():
		return
	_restore(_history.pop_back())


## Adopts a saved state and clears any end-of-game message.
func _restore(state: Dictionary) -> void:
	if _stephen.is_busy():
		return
	_state = state.duplicate(true)
	_is_over = false
	if _message_layer != null:
		_message_layer.queue_free()
		_message_layer = null
	_mirror_state()


## Makes the nodes show _state (the nodes never decide anything themselves).
func _mirror_state() -> void:
	# Only a Stephen who changed: a new tween would cut off the other one's running step.
	if _state["pos"] != _stephen.grid_pos or _state["facing"] != _stephen.facing:
		_stephen.show_state(_state["pos"], _state["facing"])
	if _partner != null and _state["partner"] != _partner.grid_pos:
		# The rules give the partner no facing; he looks the way he last stepped.
		_partner.show_state(_state["partner"], _state["partner"] - _partner.grid_pos)
	_mirror_sausages()


func _mirror_sausages() -> void:
	for i in _sausage_nodes.size():
		var s: Dictionary = _state["sausages"][i]
		_sausage_nodes[i].cooked = s.get("cooked", SausageRules.new_cooked())
		_sausage_nodes[i].queue_redraw()
		if (
			s["pos"] != _sausage_nodes[i].grid_pos
			or s.get("up_side", 0) != _sausage_nodes[i].up_side
		):
			_sausage_nodes[i].show_state(s["pos"], s.get("up_side", 0))


## Stops input and tells the rest of the game; the label sits on a CanvasLayer so the camera
## does not move it.
func _end_game() -> void:
	_is_over = true
	Events.game_over.emit()
	_show_message("Game over")


## Same as _end_game, but for a solved level.
func _win() -> void:
	_is_over = true
	Events.level_completed.emit()
	_show_message("Level complete!")


## A large label centred on the screen until the next undo or restart (see _restore).
func _show_message(text: String) -> void:
	var layer := CanvasLayer.new()
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 64)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(label)
	add_child(layer)
	_message_layer = layer


## Polled every frame (not via key events) so holding W/S keeps walking: _apply
## ignores calls while a step animates, so he moves again the moment he lands.
func _process(_delta: float) -> void:
	if _stephen == null:
		return
	# His position is tweened, so the camera glides with him and he stays centred.
	_camera.position = _mine.position + Vector2(TILE_SIZE, TILE_SIZE) / 2.0
	if Input.is_action_pressed("move_forward"):
		_apply("forward")
	elif Input.is_action_pressed("move_backward"):
		_apply("backward")


func _draw() -> void:
	if grid == null:
		return
	var size := Vector2(TILE_SIZE, TILE_SIZE)
	for y in grid.height:
		for x in grid.width:
			var pos := Vector2i(x, y)
			draw_rect(Rect2(grid_to_world(pos), size), Palette.TILE_COLORS[grid.get_tile(pos)])
			if grid.get_ladder(pos) != Vector2i.ZERO:
				_draw_ladder(pos)


## Three rungs near the edge that leads up.
func _draw_ladder(pos: Vector2i) -> void:
	var up := Vector2(grid.get_ladder(pos))
	var side: Vector2 = up.orthogonal() * TILE_SIZE * 0.25
	var centre: Vector2 = grid_to_world(pos) + Vector2(TILE_SIZE, TILE_SIZE) / 2.0
	for i: int in 3:
		var rung: Vector2 = centre + up * TILE_SIZE * (0.15 + i * 0.12)
		draw_line(rung - side, rung + side, Color(0.35, 0.2, 0.1), TILE_SIZE * 0.05)
