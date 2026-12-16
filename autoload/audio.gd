extends Node
## Audio manager. Every sound goes through here so it always lands on the
## right bus, and volume can be changed per bus in one place.
## Game sounds are triggered by Events signals, so scenes never call this for them.

const MUSIC_BUS: StringName = &"Music"
const SFX_BUS: StringName = &"SFX"
# Several players so short sounds can overlap instead of cutting each other off.
const SFX_POOL_SIZE: int = 8
# Paths, not preload(): an autoload is compiled before a fresh clone has imported its audio.
const SCREAM_PATH: String = "res://assets/audio/stephen_scream.mp3"
const MUSIC_PATH: String = "res://assets/audio/calm.mp3"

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
	Events.stephen_screamed.connect(play_sfx.bind(load(SCREAM_PATH)))


func play_background_music() -> void:
	# The loop flag is set in calm.mp3.import.
	play_music(load(MUSIC_PATH))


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
