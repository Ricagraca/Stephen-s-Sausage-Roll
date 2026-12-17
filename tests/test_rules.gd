extends SceneTree
## Run: godot --headless --path . -s tests/test_rules.gd
## Checks Rules.turn. Exit code 1 on failure.

const _DEMO: String = (
	"~~~~~~\n~.##.~\n~.##.~\n~....~\n~....~\n~~~~~~\n\n"
	+ "000000\n000010\n000000\n000000\n011110\n000000"
)
const _LEDGE: String = "......\n......\n......\n......\n\n111111\n000010\n000000\n000000"

var _failed := false


func _init() -> void:
	_check(Rules.turn(Vector2i.RIGHT, 1) == Vector2i.DOWN, "right turn: RIGHT -> DOWN")
	_check(Rules.turn(Vector2i.RIGHT, -1) == Vector2i.UP, "left turn: RIGHT -> UP")
	var f := Vector2i.UP
	for i in 4:
		f = Rules.turn(f, 1)
	_check(f == Vector2i.UP, "four right turns return to start")
	_test_move()
	_test_elevation()
	_test_ladder()
	_test_carry_upstairs()
	_test_fork()
	_test_push()
	_test_turn_push()
	_test_corner_push()
	_test_cook()
	_test_roll_cooks_landing_side()
	_test_cook_initial()
	_test_game_over()
	_test_is_won()
	_test_stab_against_wall()
	_test_fork_never_in_wall()
	_test_turn_corner()
	_test_grill_touch()
	_test_two_players()
	_test_ride()
	_test_carry_stabbed()
	_test_undo_keeps_old_state()
	_test_sausage_below()
	_test_sunk_untouchable()
	_test_stack()
	_test_stack_more()
	_test_stack_demo()
	_test_sausage_on_block()
	_test_push_from_top()
	_test_block_holds_sausage()
	_test_no_climb_onto_stack()
	_test_ladder_ride()
	quit(1 if _failed else 0)


func _test_move() -> void:
	# Row 0: water, grass, grill, grass.  Row 1 is all grass.
	var g := Grid.from_text("~.#.\n....")
	_check(not Rules.can_move(g, Vector2i(1, 0), Vector2i.RIGHT, 1), "blocked by grill")
	_check(Rules.steps_onto_grill(g, Vector2i(1, 0), Vector2i.RIGHT, 1), "grill step detected")
	_check(not Rules.steps_onto_grill(g, Vector2i(1, 1), Vector2i.RIGHT, 1), "grass is no grill")
	_check(Rules.can_move(g, Vector2i(1, 1), Vector2i.RIGHT, 1), "forward on grass")
	_check(not Rules.can_move(g, Vector2i(1, 0), Vector2i.LEFT, 1), "blocked by water")
	_check(not Rules.can_move(g, Vector2i(0, 1), Vector2i.LEFT, 1), "blocked by map edge")
	_check(not Rules.can_move(g, Vector2i(3, 1), Vector2i.DOWN, 1), "blocked by bottom edge")
	_check(not Rules.can_move(g, Vector2i(1, 0), Vector2i.LEFT, -1), "backward onto grill")
	_check(not Rules.can_move(g, Vector2i(1, 0), Vector2i.RIGHT, -1), "backward into water")
	_check(Rules.step(Vector2i(2, 2), Vector2i.UP, -1) == Vector2i(2, 3), "backward = opposite")


func _test_ladder() -> void:
	# The ladder on (1,0) leads right, up to (2,0) and (3,0).
	var g := Grid.from_text(".R..\n....\n\n0011\n0000")
	var low := Vector2i(1, 0)
	var high := Vector2i(2, 0)
	_check(Rules.can_move(g, low, Vector2i.LEFT, -1), "climbs up backwards")
	_check(Rules.can_move(g, high, Vector2i.LEFT, 1), "climbs down forwards")
	_check(not Rules.can_move(g, high, Vector2i.RIGHT, -1), "fork blocks backing down")
	_check(not Rules.can_turn(g, low, Vector2i.UP, 1), "fork cannot enter higher ground")
	_check(not Rules.can_move(g, Vector2i(2, 1), Vector2i.DOWN, -1), "no ladder, no climb")
	var side := {"pos": low, "facing": Vector2i.UP, "sausages": []}
	var g2 := Grid.from_text("....\n.R..\n\n0011\n0011")
	side["pos"] = Vector2i(1, 1)
	var up: Variant = Rules.try_move(g2, side, "turn_right")
	_check(up != null and up["pos"] == Vector2i(2, 1), "climbs up with the fork sideways")
	_check(up != null and up["facing"] == Vector2i.UP, "sideways climb keeps the facing")
	var down: Variant = Rules.try_move(g2, up, "turn_left")
	_check(down != null and down["pos"] == Vector2i(1, 1), "climbs down with the fork sideways")
	var carry := {"pos": low, "facing": Vector2i.LEFT, "sausages": [_sau(0, 0, false)]}
	carry["sausages"][0]["stabbed"] = true
	_check(Rules.try_move(g, carry, "backward") != null, "carries a sausage up a ladder")
	var above := {"pos": high, "facing": Vector2i.DOWN, "sausages": [_sau(1, 1, true)]}
	_check(Rules.try_move(g, above, "turn_right") == null, "fork cannot push a lower sausage")


## Plays the demo level: stab against the low wall, climb, come off against the high wall.
func _test_carry_upstairs() -> void:
	var level := LevelLoader.parse(FileAccess.get_file_as_string("res://levels/level_04_carry.txt"))
	var state := {"pos": level.grid.stephen_start, "facing": level.facing}
	state["sausages"] = level.sausages.duplicate(true)
	var actions: Array = ["forward", "backward", "backward", "backward", "backward", "backward"]
	for i: int in actions.size():
		var next: Variant = Rules.try_move(level.grid, state, actions[i])
		_check(next != null, "carry upstairs step %d" % i)
		if next == null:
			return
		state = next
		var held: bool = state["sausages"][0].get("stabbed", false)
		_check(held == (i < actions.size() - 1), "on the fork until the high wall, step %d" % i)
	_check(state["sausages"][0]["pos"] == Vector2i(4, 3), "sausage is left upstairs")


func _test_elevation() -> void:
	# Row 0: three ground tiles then a raised one. Row 1 is all ground.
	var g := Grid.from_text("....\n....\n\n0001\n0000")
	_check(not Rules.can_move(g, Vector2i(2, 0), Vector2i.RIGHT, 1), "Stephen cannot climb")
	_check(Rules.can_move(g, Vector2i(0, 0), Vector2i.RIGHT, 1), "flat step still works")
	var flat := {"pos": Vector2i(0, 1), "facing": Vector2i.RIGHT, "sausages": [_sau(2, 1, false)]}
	_check(Rules.try_move(g, flat, "forward") != null, "sausage pushed on flat ground")
	var up := {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT, "sausages": [_sau(2, 0, false)]}
	# Rolled into higher ground it is held like by a wall: never pushed up, the fork stabs it.
	var pinned: Variant = Rules.try_move(g, up, "forward")
	var stays: bool = pinned != null and pinned["sausages"][0]["pos"] == Vector2i(2, 0)
	_check(stays and pinned["sausages"][0].get("stabbed", false), "sausage cannot be pushed up")


func _test_fork() -> void:
	# Row 0: water, grass x3.  Row 1 is all grass.
	var g := Grid.from_text("~...\n....")
	_check(Rules.fork_tile(Vector2i(1, 1), Vector2i.UP) == Vector2i(1, 0), "fork is in front")
	_check(Rules.can_move(g, Vector2i(2, 0), Vector2i.LEFT, 1), "fork may hang over water")
	_check(Rules.can_move(g, Vector2i(2, 1), Vector2i.RIGHT, 1), "fork may hang over the map edge")
	_check(Rules.can_turn(g, Vector2i(0, 1), Vector2i.RIGHT, -1), "turn swings fork over water")
	_check(Rules.can_turn(g, Vector2i(3, 1), Vector2i.UP, 1), "fork may swing over the map edge")


func _test_push() -> void:
	# Row 0: grass x4, water. Row 1 is grass.
	var g := Grid.from_text("....~\n.....")
	# The fork's tile (1 ahead of Stephen) pushes what is in the tile it moves into (2 ahead).
	var st := {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT, "sausages": [_sau(2, 0, true)]}
	var r: Variant = Rules.try_move(g, st, "forward")
	_check(r != null and r["sausages"][0]["pos"] == Vector2i(3, 0), "fork slides sausage 1")
	_check(r["pos"] == Vector2i(1, 0), "Stephen follows")
	_check(st["sausages"][0]["pos"] == Vector2i(2, 0), "input state unchanged")
	var under := {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT, "sausages": [_sau(1, 0, true)]}
	_check(Rules.try_move(g, under, "forward") == null, "sausage under fork blocks forward")
	var w: Variant = Rules.try_move(g, r, "forward")
	_check(w != null and w["sausages"][0]["pos"] == Vector2i(4, 0), "push into water allowed")
	var off := {"pos": Vector2i(1, 1), "facing": Vector2i.RIGHT, "sausages": [_sau(3, 1, true)]}
	_check(Rules.try_move(g, off, "forward") != null, "push off map allowed (sausage falls)")
	var two := {
		"pos": Vector2i(0, 1),
		"facing": Vector2i.RIGHT,
		"sausages": [_sau(2, 1, true), _sau(4, 1, false)]
	}
	var tw: Variant = Rules.try_move(g, two, "forward")
	_check(tw != null and tw["sausages"][1]["pos"] == Vector2i(5, 1), "slide pushes next sausage")
	var side := {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT, "sausages": [_sau(2, 0, false)]}
	var rolled: Variant = Rules.try_move(g, side, "forward")
	_check(rolled != null and rolled["sausages"][0]["pos"] == Vector2i(3, 0), "roll moves 1 tile")
	_check(rolled["sausages"][0]["up_side"] == 1, "roll flips up_side")
	_check(rolled["sausages"][0]["horizontal"] == false, "roll keeps orientation")
	var again: Variant = Rules.try_move(g, rolled, "forward")
	_check(again["sausages"][0]["up_side"] == 0, "second roll flips back")
	_check(r["sausages"][0].get("up_side", 0) == 0, "end-on push keeps up_side")
	var chain := {
		"pos": Vector2i(0, 0),
		"facing": Vector2i.RIGHT,
		"sausages": [_sau(2, 0, false), _sau(3, 0, false)]
	}
	var cr: Variant = Rules.try_move(g, chain, "forward")
	_check(cr != null and cr["sausages"][1]["pos"] == Vector2i(4, 0), "roll pushes next sausage")
	_check(cr["sausages"][1]["up_side"] == 1, "pushed sausage rolls too")
	var stuck := {
		"pos": Vector2i(0, 0),
		"facing": Vector2i.RIGHT,
		"sausages": [_sau(2, 0, false), _sau(3, 0, false), _sau(4, 0, false)]
	}
	_check(Rules.try_move(g, stuck, "forward") != null, "chain may push last sausage off map")
	var back: Variant = Rules.try_move(g, r, "backward")
	_check(back != null and back["pos"] == Vector2i(0, 0), "backward steps back")
	_check(Rules.try_move(g, st, "backward") == null, "backward off map blocked")
	# Stepping back pushes a sausage behind Stephen away from him.
	var behind := {"pos": Vector2i(2, 0), "facing": Vector2i.RIGHT, "sausages": [_sau(0, 0, true)]}
	var bk: Variant = Rules.try_move(g, behind, "backward")
	_check(
		bk != null and bk["pos"] == Vector2i(1, 0), "backward onto a sausage: Stephen steps back"
	)
	_check(bk["sausages"][0]["pos"] == Vector2i(-1, 0), "backward slides sausage behind him")
	var roll_back := {
		"pos": Vector2i(2, 0), "facing": Vector2i.RIGHT, "sausages": [_sau(1, 0, false)]
	}
	var rb: Variant = Rules.try_move(g, roll_back, "backward")
	_check(rb != null and rb["sausages"][0]["pos"] == Vector2i(0, 0), "backward rolls sausage 1")
	_check(rb["sausages"][0]["up_side"] == 1, "backward roll flips up_side")
	_check(Rules.try_move(g, st, "turn_right")["facing"] == Vector2i.DOWN, "turn via try_move")


func _test_turn_push() -> void:
	var g := Grid.from_text("...\n...\n...\n...")
	# Swinging the fork from RIGHT to DOWN moves it towards LEFT at the end of the swing.
	var flat := {"pos": Vector2i(1, 1), "facing": Vector2i.RIGHT, "sausages": [_sau(0, 2, true)]}
	var t1: Variant = Rules.try_move(g, flat, "turn_right")
	_check(t1 != null and t1["facing"] == Vector2i.DOWN, "turn onto sausage still turns")
	_check(t1["sausages"][0]["pos"] == Vector2i(-1, 2), "turn pushes sausage along the swing")
	_check(t1["sausages"][0].get("up_side", 0) == 0, "end-on swing push does not roll")
	var tall := {"pos": Vector2i(1, 1), "facing": Vector2i.RIGHT, "sausages": [_sau(1, 2, false)]}
	var t2: Variant = Rules.try_move(g, tall, "turn_right")
	_check(t2["sausages"][0]["up_side"] == 1, "sideways swing push rolls")
	var t3: Variant = Rules.try_move(g, flat, "turn_left")
	_check(t3["facing"] == Vector2i.UP and t3["sausages"][0]["pos"] == Vector2i(0, 2), "free tile")


func _test_corner_push() -> void:
	var g := Grid.from_text("...\n...\n...\n...")
	# S . / . SS: swinging the fork down sweeps the diagonal sausage and rolls it down.
	var diag := {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT, "sausages": [_sau(1, 1, true)]}
	var d1: Variant = Rules.try_move(g, diag, "turn_right")
	_check(d1 != null and d1["facing"] == Vector2i.DOWN, "swing with diagonal sausage turns")
	_check(d1["sausages"][0]["pos"] == Vector2i(1, 2), "diagonal sausage pushed down")
	_check(d1["sausages"][0]["up_side"] == 1, "diagonal sausage rolls")
	# Two sausages: the diagonal one goes down, the one in the fork's final tile goes left.
	var g2 := Grid.from_text(".....\n.....\n.....\n.....")
	var both := {
		"pos": Vector2i(1, 0),
		"facing": Vector2i.RIGHT,
		"sausages": [_sau(1, 1, false), _sau(2, 1, true)]
	}
	var d2: Variant = Rules.try_move(g2, both, "turn_right")
	_check(d2["sausages"][1]["pos"] == Vector2i(2, 2), "corner sausage pushed down")
	_check(d2["sausages"][0]["pos"] == Vector2i(0, 1), "final-tile sausage pushed left")


func _test_cook() -> void:
	# Row 0: grass, grass, grill, grill. Row 1: grass only.
	var g := Grid.from_text("..##\n....")
	var before: Array = [_sau(0, 0, true), _sau(0, 1, true)]
	var after: Array = [_sau(1, 0, true), _sau(1, 1, true)]
	SausageRules.cook(g, before, after)
	# Only the half on the grill cooks, on the down side (side 1 when up_side is 0).
	_check(after[0]["cooked"][1] == [0, 1], "only the half on the grill cooks")
	_check(after[1]["cooked"] == SausageRules.new_cooked(), "grass cooks nothing")
	# A second pass over the same half burns it.
	var again: Array = [after[0].duplicate(true)]
	var next: Array = [again[0].duplicate(true)]
	next[0]["pos"] = Vector2i(2, 0)
	SausageRules.cook(g, again, next)
	_check(next[0]["cooked"][1] == [1, 2], "second pass burns the same half, cooks the new one")
	var third: Array = [next[0].duplicate(true)]
	third[0]["pos"] = Vector2i(1, 0)
	SausageRules.cook(g, next, third)
	_check(third[0]["cooked"][1] == [1, 2], "burned stays burned (max level)")
	# A sausage that did not move is not cooked again.
	var still: Array = [third[0].duplicate(true)]
	SausageRules.cook(g, third, still)
	_check(still[0]["cooked"] == third[0]["cooked"], "unmoved sausage does not cook")


## Regression: a roll flips the sausage, so the side that was up lands on the grill.
func _test_roll_cooks_landing_side() -> void:
	# Stephen at (1,0) facing down; the sausage lies across (1,2)-(2,2); grills on row 3.
	var g := Grid.from_text("....\n....\n....\n.##.")
	var st := {"pos": Vector2i(1, 0), "facing": Vector2i.DOWN, "sausages": [_sau(1, 2, true)]}
	var r: Variant = Rules.try_move(g, st, "forward")
	var s: Dictionary = r["sausages"][0]
	_check(s["pos"] == Vector2i(1, 3), "sausage rolled onto the grill")
	_check(s["up_side"] == 1, "roll brings the other side up")
	_check(s["cooked"][0] == [1, 1], "the side that landed on the grill cooks")
	_check(s["cooked"][1] == [0, 0], "the side now facing up stays raw")
	# Rolling off the grill onto grass cooks nothing more.
	var g2 := Grid.from_text("....\n....\n.##.\n....\n....")
	var sit: Dictionary = s.duplicate(true)
	sit["pos"] = Vector2i(1, 2)
	var back := {"pos": Vector2i(1, 4), "facing": Vector2i.UP, "sausages": [sit]}
	var off: Variant = Rules.try_move(g2, back, "forward")
	_check(off["sausages"][0]["cooked"] == s["cooked"], "rolling onto grass cooks nothing")


func _test_cook_initial() -> void:
	var g := Grid.from_text("..#.\n....")
	var list: Array = [_sau(1, 0, true), _sau(0, 1, true)]
	SausageRules.cook_initial(g, list)
	_check(list[0]["cooked"][1] == [0, 1], "sausage starting on a grill cooks its down side")
	_check(list[1]["cooked"] == SausageRules.new_cooked(), "sausage on grass starts raw")


func _test_is_won() -> void:
	var done: Dictionary = _sau(0, 0, true)
	done["cooked"] = [[1, 1], [1, 1]]
	var half: Dictionary = _sau(1, 0, true)
	half["cooked"] = [[1, 1], [0, 0]]
	var burnt: Dictionary = _sau(2, 0, true)
	burnt["cooked"] = [[1, 1], [1, 2]]
	_check(Rules.is_won({"sausages": [done, done]}), "all sausages cooked wins")
	_check(not Rules.is_won({"sausages": [done, half]}), "a raw side does not win")
	_check(not Rules.is_won({"sausages": [burnt]}), "a burnt segment does not win")
	_check(not Rules.is_won({"sausages": [_sau(0, 0, true)]}), "raw sausage does not win")


func _test_game_over() -> void:
	# Row 0: water, water, grass.  Row 1: grass, water, water.
	var g := Grid.from_text("~~.\n.~~")
	var st := {"sausages": [_sau(0, 0, true)]}
	_check(Rules.is_game_over(g, st), "both tiles water (horizontal) is game over")
	st["sausages"] = [_sau(1, 0, true)]
	_check(not Rules.is_game_over(g, st), "one tile on land is safe")
	st["sausages"] = [_sau(1, 0, false)]
	_check(Rules.is_game_over(g, st), "both tiles water (vertical) is game over")
	st["sausages"] = [_sau(0, 0, false)]
	_check(not Rules.is_game_over(g, st), "vertical with one tile on land is safe")
	_check(Rules.is_sunk(g, _sau(0, 0, true)), "is_sunk: both water")
	_check(not Rules.is_sunk(g, _sau(1, 0, true)), "is_sunk: half over water stays up")
	var burned: Dictionary = _sau(2, 0, false)
	burned["cooked"] = [[0, 0], [0, 2], [0, 0], [0, 0]]
	st["sausages"] = [burned]
	_check(Rules.is_game_over(g, st), "a burned half is game over")
	burned["cooked"] = [[0, 0], [0, 1], [0, 0], [0, 0]]
	_check(not Rules.is_game_over(g, st), "a merely cooked half is fine")


func _test_stab_against_wall() -> void:
	# Stephen at x=1 faces right; the sausage lies across x=3 (fork tile after the step); wall at x=4.
	var g := Grid.from_text("......\n......")
	g.set_tile(Vector2i(4, 0), Grid.Tile.WALL)
	var sau: Dictionary = {"pos": Vector2i(3, 0), "horizontal": false}
	var st: Dictionary = {"pos": Vector2i(1, 0), "facing": Vector2i.RIGHT, "sausages": [sau]}
	var next: Variant = Rules.try_move(g, st, "forward")
	_check(next != null and next["pos"] == Vector2i(2, 0), "stab: Stephen still steps")
	_check(next["sausages"][0]["pos"] == Vector2i(3, 0), "stab: sausage does not move")
	_check(next["sausages"][0].get("stabbed", false), "stab: sausage is flagged stabbed")
	var free := Grid.from_text("......\n......")
	var pushed: Variant = Rules.try_move(free, st, "forward")
	_check(not pushed["sausages"][0].has("stabbed"), "no wall: plain push, not stabbed")
	_check(pushed["sausages"][0]["pos"] == Vector2i(4, 0), "no wall: sausage slides")
	_check(not Rules.can_move(g, Vector2i(3, 0), Vector2i.RIGHT, 1), "Stephen cannot enter a wall")


func _test_fork_never_in_wall() -> void:
	var g := Grid.from_text("....\n....")
	g.set_tile(Vector2i(3, 0), Grid.Tile.WALL)
	var st: Dictionary = {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT, "sausages": []}
	var at_wall: Variant = Rules.try_move(g, st, "forward")
	_check(at_wall != null, "fork: step is fine while the fork stays off the wall")
	_check(
		Rules.try_move(g, at_wall, "forward") == null, "fork: cannot step so the fork enters a wall"
	)
	var below: Dictionary = {"pos": Vector2i(3, 1), "facing": Vector2i.LEFT, "sausages": []}
	_check(Rules.try_move(g, below, "turn_right") == null, "fork: cannot turn the fork into a wall")


func _test_turn_corner() -> void:
	# Stephen faces up; a right turn swings the fork across (2, 0) on its way to (2, 1).
	var g := Grid.from_text("...\n...")
	g.set_tile(Vector2i(2, 0), Grid.Tile.WALL)
	var st: Dictionary = {"pos": Vector2i(1, 1), "facing": Vector2i.UP, "sausages": []}
	_check(Rules.try_move(g, st, "turn_right") == null, "corner: fork cannot swing through a wall")
	_check(Rules.try_move(g, st, "turn_left") != null, "corner: the open side still turns")
	var high := Grid.from_text("...\n...\n\n001\n000")
	_check(Rules.try_move(high, st, "turn_right") == null, "corner: nor through higher ground")


func _test_grill_touch() -> void:
	var g := Grid.from_text(".....\n..#..\n.....")
	var st: Dictionary = {"pos": Vector2i(1, 1), "facing": Vector2i.RIGHT, "sausages": []}
	var after: Variant = Rules.grill_touch(g, st, "forward")
	_check(after == st, "grill: touching it alone changes nothing")
	_check(Rules.try_move(g, st, "forward") == null, "grill: the step itself is still refused")
	_check(g.get_tile(Vector2i(2, 1)) == Grid.Tile.GRILL, "grill: the real grid is unchanged")
	var walled: Grid = g.with_tile(Vector2i(3, 1), Grid.Tile.WALL)
	_check(Rules.grill_touch(walled, st, "forward") == null, "grill: fork never enters a wall")
	var loose: Dictionary = st.duplicate()
	loose["sausages"] = [_sau(3, 0, false)]
	var hot: Grid = g.with_tile(Vector2i(4, 1), Grid.Tile.GRILL)
	var rolled: Variant = Rules.grill_touch(hot, loose, "forward")
	_check(rolled != null and rolled["pos"] == Vector2i(1, 1), "grill: he jumps back")
	_check(rolled["sausages"][0]["pos"] == Vector2i(4, 0), "grill: the fork still pushes")
	_check(rolled["sausages"][0]["up_side"] == 1, "grill: and the sausage rolls")
	_check(rolled["sausages"][0]["cooked"] != SausageRules.new_cooked(), "grill: it cooks")
	var pinned: Grid = g.with_tile(Vector2i(4, 1), Grid.Tile.WALL)
	_check(Rules.grill_touch(pinned, loose, "forward") == null, "grill: no stab")
	var back: Dictionary = {"pos": Vector2i(3, 1), "facing": Vector2i.RIGHT}
	back["sausages"] = [_sau(2, 0, false)]
	var behind: Variant = Rules.grill_touch(g, back, "backward")
	_check(behind["sausages"][0]["pos"] == Vector2i(1, 0), "grill: his back rolls one too")
	var held: Dictionary = st.duplicate()
	held["sausages"] = [{"pos": Vector2i(2, 1), "horizontal": false, "stabbed": true}]
	var carry: Variant = Rules.grill_touch(g, held, "forward")
	_check(carry["sausages"][0]["pos"] == Vector2i(2, 1), "grill: the fork load comes back")


func _test_ride() -> void:
	var g := Grid.from_text(_LEDGE)
	var st: Dictionary = {"pos": Vector2i(2, 0), "facing": Vector2i.DOWN}
	st["sausages"] = [_sau(2, 1, true)]
	_check(Rules.try_move(g, st, "forward") == null, "ride: off by default")
	st["ride"] = true
	var flat := Grid.from_text("......\n......\n......\n......")
	var level_with: Dictionary = {"pos": Vector2i(2, 0), "facing": Vector2i.DOWN, "ride": true}
	level_with["sausages"] = [_sau(2, 1, true)]
	_check(Rules.try_move(flat, level_with, "forward") == null, "ride: not on the same level")
	var lower := Grid.from_text("......\n......\n......\n......\n\n000000\n111111\n000000\n000000")
	var below_it: Dictionary = {"pos": Vector2i(2, 2), "facing": Vector2i.UP, "ride": true}
	below_it["sausages"] = [_sau(2, 1, true)]
	_check(Rules.try_move(lower, below_it, "forward") == null, "ride: not from below it")
	var high := Grid.from_text("......\n......\n......\n......\n\n222222\n000000\n000000\n000000")
	var drop: Variant = Rules.try_move(high, st, "forward")
	_check(drop != null and drop["on"] == 0, "ride: drops onto it from two levels above")
	var on: Variant = Rules.try_move(g, st, "forward")
	_check(on != null and on["pos"] == Vector2i(2, 1) and on["on"] == 0, "ride: steps down onto it")
	var turned: Variant = Rules.try_move(g, on, "turn_left")
	_check(turned != null and turned["facing"] == Vector2i.RIGHT, "ride: turns on it")
	_check(Rules.try_move(g, turned, "turn_right")["facing"] == Vector2i.DOWN, "ride: and back")
	_check(Rules.try_move(g, on, "forward") == null, "ride: cannot roll it up the ledge")
	var back: Variant = Rules.try_move(g, on, "backward")
	_check(back["sausages"][0]["pos"] == Vector2i(2, 2), "ride: backward rolls it away")
	_check(back["pos"] == Vector2i(2, 2) and back["on"] == 0, "ride: and carries him with it")
	_check(back["sausages"][0]["up_side"] == 1, "ride: rolling flips it")
	_check(on["sausages"][0]["pos"] == Vector2i(2, 1), "ride: input state not changed")
	var along: Dictionary = on.duplicate(true)
	along["facing"] = Vector2i.RIGHT
	var half: Variant = Rules.try_move(g, along, "forward")
	_check(half["pos"] == Vector2i(3, 1) and half["on"] == 0, "ride: walks to the other half")
	var off: Variant = Rules.try_move(g, half, "forward")
	_check(off["pos"] == Vector2i(4, 1) and not off.has("on"), "ride: steps up onto the ledge")
	_check(Rules.try_move(g, along, "backward") == null, "ride: never down to the floor")
	_test_ride_more(g, on)
	_test_ride_demo()


func _test_ride_more(g: Grid, on: Dictionary) -> void:
	var walled := Grid.from_text("......\n......\n..W...\n......\n\n111111\n000010\n000000\n000000")
	# It never rolls into the wall; he may walk across it instead.
	var blocked: Variant = Rules.try_move(walled, on, "backward")
	var held: bool = blocked == null or blocked["sausages"][0]["pos"] == on["sausages"][0]["pos"]
	_check(held, "ride: no rolling into a wall")
	var corner := Grid.from_text("......\n......\n...W..\n......\n\n111111\n000010\n000000\n000000")
	_check(Rules.try_move(corner, on, "turn_left") == null, "ride: no turning into a wall")
	var other: Dictionary = on.duplicate(true)
	other["sausages"] = [_sau(2, 1, true), _sau(3, 2, false)]
	_check(Rules.try_move(g, other, "turn_left") != null, "ride: fork turns over a lower sausage")
	var raised := Grid.from_text("......\n......\n......\n......\n\n111111\n000010\n000100\n000100")
	_check(Rules.try_move(raised, other, "turn_left") == null, "ride: no turning into a sausage")
	var water := Grid.from_text("......\n......\n..~~..\n......\n\n111111\n000010\n000000\n000000")
	var sunk: Variant = Rules.try_move(water, on, "backward")
	_check(sunk != null and Rules.is_game_over(water, sunk), "ride: rolling into water sinks it")
	var two: Dictionary = on.duplicate(true)
	two["sausages"] = [_sau(2, 1, true), _sau(2, 2, true)]
	var both: Variant = Rules.try_move(g, two, "backward")
	_check(both != null and both["sausages"][1]["pos"] == Vector2i(2, 3), "ride: rolls both")
	_check(both["pos"] == Vector2i(2, 2) and both["on"] == 0, "ride: and stays on his own")
	_test_ride_hop()
	_check(Rules.grill_touch(g, on, "forward") == null, "ride: no grill touch on it")
	var mixed: Dictionary = {"pos": Vector2i(2, 0), "facing": Vector2i.DOWN, "ride": true}
	mixed["sausages"] = [_sau(0, 3, true), _sau(2, 1, true)]
	var pick: Variant = Rules.try_move(g, mixed, "forward")
	_check(pick != null and pick["on"] == 1, "ride: steps onto the sausage that is ahead")
	var carrying: Dictionary = mixed.duplicate(true)
	carrying["sausages"][1]["stabbed"] = true
	_check(Rules.try_move(g, carrying, "forward") == null, "ride: not while carrying")


## US-269: walking off the end of one sausage onto the next one, at the same floor or lower.
func _test_ride_hop() -> void:
	var g := Grid.from_text("......\n......\n......\n\n111111\n000000\n000000")
	var st: Dictionary = {"pos": Vector2i(3, 1), "facing": Vector2i.RIGHT, "ride": true, "on": 0}
	st["sausages"] = [_sau(2, 1, true), _sau(4, 1, true)]
	var hop: Variant = Rules.try_move(g, st, "forward")
	_check(hop != null and hop["pos"] == Vector2i(4, 1) and hop["on"] == 1, "ride: hops to next")
	var up := Grid.from_text("......\n......\n......\n\n111111\n000011\n000000")
	# US-290: a sausage resting at his feet's height is pushed (he stays), never mounted.
	var higher: Variant = Rules.try_move(up, st, "forward")
	_check(higher == null or higher["on"] == 0, "ride: not onto a higher sausage")
	# The recorded GIF: drop two levels onto a sausage, roll two together, hop, walk off.
	var level := LevelLoader.parse(FileAccess.get_file_as_string("res://docs/ride_hop_demo.txt"))
	var demo: Variant = level.initial_state()
	demo["facing"] = Vector2i.DOWN  # The level text cannot put the fork (F) on a sausage.
	var keys: Array[String] = ["forward", "backward", "backward", "turn_left"]
	keys.append_array(["forward", "forward", "forward", "forward"])
	for action: String in keys:
		demo = Rules.try_move(level.grid, demo, action) if demo != null else null
	_check(demo != null and demo["pos"] == Vector2i(7, 4), "ride: hop demo walks off")


## The recorded demo: step down onto the sausage, roll it over two grill rows, turn, walk off.
func _test_ride_demo() -> void:
	var g := Grid.from_text(_DEMO)
	var start: Dictionary = {"pos": Vector2i(2, 4), "facing": Vector2i.UP, "ride": true}
	start["sausages"] = [_sau(2, 3, true)]
	SausageRules.cook_initial(g, start["sausages"])
	var st: Variant = start
	for action: String in ["forward", "backward", "backward", "turn_right", "forward", "forward"]:
		st = Rules.try_move(g, st, action)
	_check(st != null and Rules.is_won(st), "ride: demo cooks both sides")
	_check(st["pos"] == Vector2i(4, 1) and not st.has("on"), "ride: and walks off onto the ledge")


func _test_two_players() -> void:
	var g := Grid.from_text("....~\n..#..")
	var solo: Dictionary = {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT, "sausages": []}
	var duo: Dictionary = solo.duplicate(true)
	duo["partner"] = Vector2i(1, 1)
	for action: String in ["forward", "backward", "turn_left", "turn_right"]:
		var a: Variant = Rules.try_move(g, solo, action)
		_check(Rules.try_move_player(g, solo, 0, action) == a, "duo: no partner = solo")
	var ahead: Dictionary = duo.duplicate(true)
	ahead["partner"] = Vector2i(1, 0)
	_check(Rules.try_move_player(g, ahead, 0, "forward") == null, "duo: no walking onto him")
	_check(Rules.try_move_player(g, duo, 0, "turn_right") == null, "duo: no swinging into him")
	_check(Rules.try_move_player(g, duo, 0, "turn_left") != null, "duo: other side turns")
	_check(Rules.try_move_player(g, duo, 1, "forward") == null, "duo: partner has no fork")
	_check(Rules.try_move_player(g, duo, 2, "left") == null, "duo: only two players")
	var moved: Variant = Rules.try_move_player(g, duo, 1, "left")
	_check(moved != null and moved["partner"] == Vector2i(0, 1), "duo: partner walks a tile")
	_check(duo["partner"] == Vector2i(1, 1), "duo: input state not changed")
	_check(Rules.try_move_player(g, duo, 1, "down") == null, "duo: partner stays on map")
	_check(Rules.try_move_player(g, duo, 1, "right") == null, "duo: partner avoids grills")
	_check(Rules.try_move_player(g, duo, 1, "up") == null, "duo: not onto the fork")
	var beside: Dictionary = solo.duplicate(true)
	beside["partner"] = Vector2i(0, 1)
	_check(Rules.try_move_player(g, beside, 1, "up") == null, "duo: nor onto the owner")
	_test_partner_stab()
	_test_play()


func _test_partner_stab() -> void:
	var g := Grid.from_text(".....\n.....")
	var st: Dictionary = {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT}
	st["sausages"] = [_sau(2, 0, false)]
	var free: Variant = Rules.try_move_player(g, st, 0, "forward")
	_check(free["sausages"][0]["pos"] == Vector2i(3, 0), "stab: alone the sausage slides")
	st["partner"] = Vector2i(3, 0)
	var held: Variant = Rules.try_move_player(g, st, 0, "forward")
	_check(held != null and held["sausages"][0].get("stabbed", false), "stab: he holds it")
	_check(held["sausages"][0]["pos"] == Vector2i(2, 0), "stab: it stays where it was")
	st["partner"] = Vector2i(1, 1)
	_check(Rules.try_move_player(g, st, 1, "right") == null, "stab: not onto a sausage")


func _test_carry_stabbed() -> void:
	var g := Grid.from_text("........\n........")
	g.set_tile(Vector2i(5, 0), Grid.Tile.WALL)
	var sau: Dictionary = {"pos": Vector2i(3, 0), "horizontal": false, "stabbed": true}
	var st: Dictionary = {"pos": Vector2i(2, 0), "facing": Vector2i.RIGHT, "sausages": [sau]}
	var back: Variant = Rules.try_move(g, st, "backward")
	_check(back["pos"] == Vector2i(1, 0), "carry: Stephen steps back")
	_check(back["sausages"][0]["pos"] == Vector2i(2, 0), "carry: sausage follows the fork back")
	var wall_g := Grid.from_text("........\n........")
	wall_g.set_tile(Vector2i(2, 1), Grid.Tile.WALL)
	var free: Variant = Rules.try_move(wall_g, st, "backward")
	_check(free["pos"] == Vector2i(1, 0), "release: Stephen still steps back")
	_check(free["sausages"][0]["pos"] == Vector2i(3, 0), "release: sausage stays at the wall")
	_check(not free["sausages"][0].has("stabbed"), "release: sausage comes off the fork")
	var fwd: Variant = Rules.try_move(g, st, "forward")
	_check(fwd["sausages"][0]["pos"] == Vector2i(4, 0), "carry: sausage follows the fork forward")
	_check(fwd["sausages"][0]["stabbed"], "carry: stays stabbed")
	_check(
		not fwd["sausages"][0].has("up_side") or fwd["sausages"][0]["up_side"] == 0,
		"carry: never rolls"
	)
	_check(Rules.try_move(g, fwd, "forward") == null, "carry: wall blocks the carried sausage")
	var big := Grid.from_text("........\n........\n........\n........\n........")
	big.set_tile(Vector2i(3, 4), Grid.Tile.WALL)
	var mid: Dictionary = {
		"pos": Vector2i(2, 1), "facing": Vector2i.RIGHT, "sausages": [sau.duplicate()]
	}
	mid["sausages"][0]["pos"] = Vector2i(3, 1)
	var down: Variant = Rules.try_move(big, mid, "turn_right")
	_check(down["pos"] == Vector2i(2, 2), "strafe: Stephen steps sideways")
	_check(down["facing"] == Vector2i.RIGHT, "strafe: he still faces the sausage")
	_check(down["sausages"][0]["pos"] == Vector2i(3, 2), "strafe: sausage slides with the fork")
	_check(not down["sausages"][0]["horizontal"], "strafe: sausage keeps its direction")
	_check(down["sausages"][0]["stabbed"], "strafe: still stabbed")
	_check(Rules.try_move(big, down, "turn_right") == null, "strafe: wall stops the sausage")
	var up: Variant = Rules.try_move(big, mid, "turn_left")
	_check(
		up["pos"] == Vector2i(2, 0) and up["sausages"][0]["pos"] == Vector2i(3, 0),
		"strafe: other side"
	)


func _test_undo_keeps_old_state() -> void:
	# Undo works because a move returns a NEW state and leaves the old one untouched.
	var g := Grid.from_text("....\n....")
	var before: Dictionary = {"pos": Vector2i(1, 1), "facing": Vector2i.RIGHT, "sausages": []}
	var snapshot: Dictionary = before.duplicate(true)
	var after: Variant = Rules.try_move(g, before, "forward")
	_check(after != null and after["pos"] == Vector2i(2, 1), "move returns the new state")
	_check(before == snapshot, "old state is unchanged after a move")


## Issue #139: Stephen is on high ground (x 0..2), the sausages lie one level down.
func _test_sausage_below() -> void:
	var g := Grid.from_text(".....\n.....\n.....\n\n11100\n11100\n11100")
	for case: Array in [
		[Vector2i(1, 1), Vector2i.RIGHT, Vector2i(3, 1), "forward"],
		[Vector2i(2, 1), Vector2i.UP, Vector2i(3, 1), "turn_right"],
		[Vector2i(2, 1), Vector2i.UP, Vector2i(3, 0), "turn_right"],
	]:
		var sau: Dictionary = _sau(case[2].x, case[2].y, false)
		var st: Dictionary = {"pos": case[0], "facing": case[1], "sausages": [sau]}
		var next: Variant = Rules.try_move(g, st, case[3])
		var label: String = "below: %s ignores sausage at %s" % [case[3], case[2]]
		_check(next != null and next["sausages"] == [sau], label)
	# Climbing down onto a sausage is still refused.
	var ladder := Grid.from_text("..L..\n\n11000")
	var top: Dictionary = {
		"pos": Vector2i(1, 0), "facing": Vector2i.RIGHT, "sausages": [_sau(3, 0, true)]
	}
	_check(Rules.try_move(ladder, top, "forward") == null, "below: no climbing down onto it")


## Issue #139: a sausage that sank is under the water, so the fork passes over it.
func _test_sunk_untouchable() -> void:
	var g := Grid.from_text(".....~~~")
	var sau: Dictionary = _sau(5, 0, true)
	var st: Dictionary = {"pos": Vector2i(3, 0), "facing": Vector2i.RIGHT, "sausages": [sau]}
	var next: Variant = Rules.try_move(g, st, "forward")
	_check(next != null and next["pos"] == Vector2i(4, 0), "sunk: Stephen still steps")
	_check(next != null and next["sausages"] == [sau], "sunk: the fork does not touch it")


## US-270: a sausage pushed off a ledge lands on a lower sausage; a stack moves together.
func _test_stack() -> void:
	var ledge := Grid.from_text("......\n......\n\n111000\n111000")
	var st: Dictionary = {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT}
	st["sausages"] = [_sau(2, 0, false), _sau(3, 0, false)]
	var landed: Variant = Rules.try_move(ledge, st, "forward")
	_check(landed != null and landed["sausages"][0]["pos"] == Vector2i(3, 0), "stack: lands on top")
	_check(landed["sausages"][0].get("z", 0) == 1, "stack: one level above its ground")
	_check(landed["sausages"][1]["pos"] == Vector2i(3, 0), "stack: the one below stays")
	var bare: Dictionary = st.duplicate(true)
	bare["sausages"] = [_sau(2, 0, false)]
	_check(Rules.try_move(ledge, bare, "forward") == null, "stack: never drops onto bare ground")
	var flat := Grid.from_text("......\n......\n......")
	var pile: Dictionary = {"pos": Vector2i(0, 0), "facing": Vector2i.RIGHT}
	var top: Dictionary = _sau(2, 0, false)
	top["z"] = 1
	pile["sausages"] = [_sau(2, 0, false), top]
	var moved: Variant = Rules.try_move(flat, pile, "forward")
	_check(moved != null and moved["sausages"][0]["pos"] == Vector2i(3, 0), "stack: bottom pushed")
	_check(moved["sausages"][1]["pos"] == Vector2i(3, 0), "stack: the top goes along")
	_check(moved["sausages"][1].get("z", 0) == 1, "stack: and stays on top")


## US-270: higher ground keeps the top one in place; with nothing under it, it falls.
func _test_stack_more() -> void:
	var g := Grid.from_text("......\n......\n......\n\n000020\n000000\n000000")
	var st: Dictionary = {"pos": Vector2i(0, 1), "facing": Vector2i.RIGHT}
	var top: Dictionary = _sau(2, 0, true)
	top["z"] = 1
	st["sausages"] = [_sau(2, 0, false), top]
	var kept: Variant = Rules.try_move(g, st, "forward")
	_check(kept != null and kept["sausages"][0]["pos"] == Vector2i(3, 0), "stack: bottom rolls")
	_check(kept["sausages"][1]["pos"] == Vector2i(2, 0), "stack: top held by the pillar")
	_check(kept["sausages"][1].get("z", 0) == 1, "stack: still on the bottom one")
	var rows := "......\n......\n......\n......\n......\n\n"
	var fall := Grid.from_text(rows + "000000\n000000\n000000\n000200\n000000")
	var drop: Dictionary = {"pos": Vector2i(2, 0), "facing": Vector2i.DOWN}
	var over: Dictionary = _sau(2, 2, true)
	over["z"] = 1
	drop["sausages"] = [_sau(2, 2, false), over]
	var fell: Variant = Rules.try_move(fall, drop, "forward")
	var out: bool = fell != null and fell["sausages"][0]["pos"] == Vector2i(2, 3)
	_check(out, "stack: bottom slides out")
	_check(fell["sausages"][1]["pos"] == Vector2i(2, 2), "stack: top held by the pillar")
	_check(not fell["sausages"][1].has("z"), "stack: and falls to the ground")
	var high := Grid.from_text("......\n......\n......\n\n222222\n000000\n000000")
	var ride: Dictionary = {"pos": Vector2i(2, 0), "facing": Vector2i.DOWN, "ride": true}
	var upper: Dictionary = _sau(2, 1, true)
	upper["z"] = 1
	ride["sausages"] = [_sau(2, 1, true), upper]
	var on: Variant = Rules.try_move(high, ride, "forward")
	_check(on != null and on["on"] == 1, "stack: steps onto the top of a stack")


## The recorded GIF: push a sausage off the ledge onto another, climb down, push the stack.
func _test_stack_demo() -> void:
	var level := LevelLoader.parse(FileAccess.get_file_as_string("res://docs/stack_demo.txt"))
	var st: Variant = level.initial_state()
	for key: String in "wewwqwwqww":
		var action: String = {"w": "forward", "e": "turn_right", "q": "turn_left"}[key]
		st = Rules.try_move(level.grid, st, action) if st != null else null
	_check(st != null and st["sausages"][1]["pos"] == Vector2i(5, 4), "stack: demo pushes T")
	_check(st["sausages"][0]["pos"] == Vector2i(5, 4), "stack: demo carries the top one")
	_check(st["sausages"][0].get("z", 0) == 1, "stack: demo top stays on top")


## US-287: a sausage may rest with one half on a raised block, and drops when pushed off it.
func _test_sausage_on_block() -> void:
	var g := Grid.from_text("......\n......\n......\n\n001110\n000000\n000000")
	var sausage: Dictionary = {"pos": Vector2i(1, 0), "horizontal": true}
	var st: Dictionary = {
		"pos": Vector2i(4, 0), "facing": Vector2i.LEFT, "sausages": [sausage.duplicate()]
	}
	_check(SausageRules.base(g, st["sausages"][0]) == 1, "block: one half on the block holds it")
	var pushed: Variant = Rules.try_move(g, st, "forward")
	_check(pushed != null, "block: Stephen on the block pushes it")
	_check(pushed["sausages"][0]["pos"] == Vector2i(0, 0), "block: it slides off the block")
	_check(SausageRules.base(g, pushed["sausages"][0]) == 0, "block: it dropped to the floor")
	_check(not pushed["sausages"][0].has("z"), "block: no z is kept after the drop")
	# From the floor it is pushed along as usual, but never up onto a block.
	var low: Dictionary = {
		"pos": Vector2i(0, 1), "facing": Vector2i.RIGHT, "sausages": [sausage.duplicate()]
	}
	low["sausages"][0]["pos"] = Vector2i(2, 1)
	var along: Variant = Rules.try_move(g, low, "forward")
	_check(along != null and along["sausages"][0]["pos"] == Vector2i(3, 1), "block: floor push")
	var g2 := Grid.from_text("......\n......\n......\n\n000000\n000010\n000000")
	var refused: Variant = Rules.try_move(g2, low, "forward")
	_check(refused == null, "block: a sausage is not pushed up onto a block")
	_test_climb_into_overhang()


## The overhanging half of a sausage on a block has no ground under it, but the fork still
## cannot climb a ladder into it, whichever of its two tiles is the raised one.
func _test_climb_into_overhang() -> void:
	var g := Grid.from_text("....\n....\n..U.\n\n0000\n0110\n0000")
	var st: Dictionary = {
		"pos": Vector2i(2, 2),
		"facing": Vector2i.LEFT,
		"sausages": [{"pos": Vector2i(0, 1), "horizontal": true}],
	}
	_check(Rules.try_move(g, st, "turn_right") == null, "block: fork cannot climb into overhang")


## US-290: standing on a sausage, Stephen pushes one that lies at his feet's height.
func _test_push_from_top() -> void:
	var ridden: Dictionary = {"pos": Vector2i(0, 0), "horizontal": true}
	var third: Dictionary = {"pos": Vector2i(2, 0), "horizontal": true}
	var st: Dictionary = {
		"pos": Vector2i(1, 0),
		"facing": Vector2i.RIGHT,
		"sausages": [ridden, third],
		"ride": true,
		"on": 0,
	}
	var g := Grid.from_text("......\n\n001000")
	var pushed: Variant = Rules.try_move(g, st, "forward")
	_check(pushed != null, "push from top: pushes a sausage resting on a block")
	_check(pushed != null and pushed.get("on", -1) == 0, "push from top: he stays on his sausage")
	_check(pushed != null and pushed["pos"] == Vector2i(1, 0), "push from top: he does not move")
	_check(
		pushed != null and pushed["sausages"][1]["pos"] == Vector2i(3, 0),
		"push from top: the sausage slides one tile"
	)
	_check(
		pushed != null and SausageRules.base(g, pushed["sausages"][1]) == 0,
		"push from top: it drops to the floor"
	)
	# A sausage lying on the floor is not pushed: its top is within reach, he mounts it.
	var flat := Grid.from_text("......\n\n000000")
	var mounted: Variant = Rules.try_move(flat, st, "forward")
	_check(
		mounted != null and mounted["sausages"][1]["pos"] == Vector2i(2, 0),
		"push from top: a floor sausage stays where it is"
	)
	# A wall behind it refuses the push.
	var walled := Grid.from_text("....W\n\n00100")
	_check(Rules.try_move(walled, st, "forward") == null, "push from top: not into a wall")


## US-292: a sausage held by a block is not moved by one rolling under its overhanging half.
func _test_block_holds_sausage() -> void:
	var g := Grid.from_text("......\n......\n......\n\n000000\n001000\n000000")
	var low: Dictionary = {"pos": Vector2i(1, 0), "horizontal": true}
	var held: Dictionary = {"pos": Vector2i(2, 0), "horizontal": false}
	var st: Dictionary = {"pos": Vector2i(4, 0), "facing": Vector2i.LEFT, "sausages": [low, held]}
	_check(SausageRules.base(g, held) == 1, "held: the block holds it")
	var moved: Variant = Rules.try_move(g, st, "forward")
	_check(moved != null, "held: the lower sausage can be pushed")
	_check(
		moved != null and moved["sausages"][0]["pos"] == Vector2i(0, 0),
		"held: the lower sausage slid"
	)
	_check(
		moved != null and moved["sausages"][1]["pos"] == Vector2i(2, 0),
		"held: the sausage on the block does not move"
	)
	# A sausage lying on another sausage is still carried along (US-260).
	var flat := Grid.from_text("......\n......\n......")
	var under: Dictionary = {"pos": Vector2i(1, 1), "horizontal": true}
	var rider: Dictionary = {"pos": Vector2i(1, 1), "horizontal": true, "z": 1}
	var st2: Dictionary = {
		"pos": Vector2i(4, 1), "facing": Vector2i.LEFT, "sausages": [under, rider]
	}
	var pushed: Variant = Rules.try_move(flat, st2, "forward")
	_check(
		pushed != null and pushed["sausages"][1]["pos"] == Vector2i(0, 1),
		"held: a sausage lying on another is still carried"
	)


## US-260: play() is try_move_player, except that the owner's step onto a grill is a grill touch.
func _test_play() -> void:
	var g := Grid.from_text("....\n.#..")
	var st: Dictionary = {"pos": Vector2i(0, 1), "facing": Vector2i.RIGHT, "sausages": []}
	st["partner"] = Vector2i(3, 0)
	var touch: Variant = Rules.play(g, st, 0, "forward")
	_check(touch != null and touch["pos"] == Vector2i(0, 1), "play: grill step is a touch")
	_check(Rules.try_move_player(g, st, 0, "forward") == null, "play: a plain step is refused")
	var moved: Variant = Rules.play(g, st, 1, "left")
	_check(moved != null and moved["partner"] == Vector2i(2, 0), "play: the partner walks")
	_check(Rules.play(g, st, 1, "forward") == null, "play: the partner has no fork actions")


## US-271 and the recorded GIF: drop onto the sausage, roll it onto the ladder's tile, climb
## the two-level wall, walk, come back down onto the sausage and roll it away.
func _test_ladder_ride() -> void:
	var text := FileAccess.get_file_as_string("res://docs/ladder_ride_demo.txt")
	var level := LevelLoader.parse(text)
	var st: Variant = level.initial_state()
	st["facing"] = Vector2i.DOWN  # The level text cannot put the fork (F) on a sausage.
	var keys: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
	var states: Array = []
	for key: String in "wssqwsew":
		st = Rules.try_move(level.grid, st, keys[key]) if st != null else null
		states.append(st)
	var up: Variant = states[3]
	_check(up != null and up["pos"] == Vector2i(4, 3), "ladder ride: climbs to two levels up")
	_check(up != null and not up.has("on") and up["facing"] == Vector2i.DOWN, "ladder ride: off it")
	var down: Variant = states[6]
	_check(down != null and down["pos"] == Vector2i(3, 3), "ladder ride: climbs back down")
	_check(down != null and down.get("on", -1) == 0, "ladder ride: onto the sausage")
	_check(st != null and st["pos"] == Vector2i(3, 2), "ladder ride: and rolls it away")
	var low := LevelLoader.parse(text.replace("222", "111"))
	var low_st: Variant = states[2].duplicate(true)
	var turned: Variant = Rules.try_move(low.grid, low_st, "turn_left")
	_check(turned != null and turned.has("on"), "ladder ride: not onto a one-level wall")


## Stephen cannot walk along a sausage onto a half that another sausage lies on: that would be
## climbing it. Only a ladder changes his floor.
func _test_no_climb_onto_stack() -> void:
	var g := Grid.from_text(".....\n.....\n.....")
	var under: Dictionary = {"pos": Vector2i(1, 1), "horizontal": true}
	var over: Dictionary = {"pos": Vector2i(2, 1), "horizontal": true, "z": 1}
	var st: Dictionary = {"pos": Vector2i(1, 1), "facing": Vector2i.RIGHT, "on": 0, "ride": true}
	st["sausages"] = [under, over]
	_check(Rules.try_move(g, st, "forward") == null, "stack: no walking onto a covered half")
	st["sausages"] = [under]
	var free: Variant = Rules.try_move(g, st, "forward")
	_check(free != null and free["pos"] == Vector2i(2, 1), "stack: walks along a free sausage")


func _sau(x: int, y: int, horizontal: bool) -> Dictionary:
	return {"pos": Vector2i(x, y), "horizontal": horizontal}


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failed = true
