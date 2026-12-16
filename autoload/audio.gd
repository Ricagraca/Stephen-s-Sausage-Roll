extends Node
## Audio manager. Every sound goes through here so it always lands on the
## right bus, and volume can be changed per bus in one place.

const MUSIC_BUS: StringName = &"Music"
const SFX_BUS: StringName = &"SFX"
# Several players so short sounds can overlap instead of cutting each other off.
const SFX_POOL_SIZE: int = 8
## How much one key press changes a volume (1.0 is full volume).
const VOLUME_STEP: float = 0.1

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = MUSIC_BUS
	add_child(_music_player)
	for _i: int in range(SFX_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_sfx_players.append(player)


# Unhandled: a text field such as the lobby's IP box gets the key first.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute_music"):
		toggle_mute(MUSIC_BUS)
	elif event.is_action_pressed("mute_sfx"):
		toggle_mute(SFX_BUS)
	elif event.is_action_pressed("music_volume_down"):
		change_volume(MUSIC_BUS, -VOLUME_STEP)
	elif event.is_action_pressed("music_volume_up"):
		change_volume(MUSIC_BUS, VOLUME_STEP)
	elif event.is_action_pressed("sfx_volume_down"):
		change_volume(SFX_BUS, -VOLUME_STEP)
	elif event.is_action_pressed("sfx_volume_up"):
		change_volume(SFX_BUS, VOLUME_STEP)


func toggle_mute(bus: StringName) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, not AudioServer.is_bus_mute(index))


## Adds `step` to the bus volume, kept between silent (0.0) and full (1.0).
func change_volume(bus: StringName, step: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	var volume: float = AudioServer.get_bus_volume_linear(index) + step
	# Snapped so repeated presses do not drift away from whole steps.
	AudioServer.set_bus_volume_linear(index, clampf(snappedf(volume, VOLUME_STEP), 0.0, 1.0))


func play_music(stream: AudioStream) -> void:
	# Restarting the same track on every call would make it stutter.
	if _music_player.stream == stream and _music_player.playing:
		return
	_music_player.stream = stream
	_music_player.play()


func play_sfx(stream: AudioStream) -> void:
	for player: AudioStreamPlayer in _sfx_players:
		if not player.playing:
			player.stream = stream
			player.play()
			return
	# All busy: reuse the first player so the newest sound is never dropped.
	_sfx_players[0].stream = stream
	_sfx_players[0].play()
