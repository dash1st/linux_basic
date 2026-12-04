class_name Sfx
extends Node
## Sound-effect player: a fixed pool of AudioStreamPlayers owned by Main and
## injected with the config (no autoload). Sounds are named; streams and volumes
## come from GameConfig.sfx_streams / sfx_volume_db. The same sound is played at
## most once per frame (a multi-ball shot makes one shot sound).
## On web, browsers keep audio locked until the first user gesture; play() before
## that is silently inaudible (the engine starts the audio context on the first
## input), never an error.
## Implements: design/game-brief.md (Hooks), story-007-juice (sound effects, mute).

## Emitted each time a sound actually starts (not when muted or unconfigured).
signal sound_played(sound: StringName)

## Group the player joins so enemy shots can play the wall-hit sound without a
## reference from Main (story-030-siege-zombies).
const GROUP := &"sfx"

const SHOT := &"shot"
const BOUNCE := &"bounce"
const HIT := &"hit"
const DEATH := &"death"
const WALL_DAMAGED := &"wall_damaged"
const WAVE_CLEAR := &"wave_clear"
const CARD_PICK := &"card_pick"
const GAME_OVER := &"game_over"

var _config: GameConfig
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _muted: bool = false
## Frame number each sound last started on.
var _last_played_frame: Dictionary[StringName, int] = {}


## Injects the config, builds the player pool and applies the saved mute state.
func setup(config: GameConfig, muted: bool) -> void:
	_config = config
	_muted = muted
	for i: int in maxi(config.sfx_player_count, 1):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func _enter_tree() -> void:
	add_to_group(GROUP)


## Plays [param sound] (one of the constants above) on a free pool player, or on
## the oldest one when all are busy. Does nothing when muted or not configured.
func play(sound: StringName) -> void:
	if _muted or _config == null or not _config.sfx_streams.has(sound):
		return
	var frame: int = Engine.get_process_frames()
	if _last_played_frame.get(sound, -1) == frame:
		return
	_last_played_frame[sound] = frame
	var player: AudioStreamPlayer = _players[_next_player]
	for candidate: AudioStreamPlayer in _players:
		if not candidate.playing:
			player = candidate
			break
	_next_player = (_players.find(player) + 1) % _players.size()
	player.stream = _config.sfx_streams[sound]
	player.volume_db = _config.sfx_volume_db.get(sound, 0.0)
	player.play()
	sound_played.emit(sound)


## Switches all sound effects off (stopping any that are playing) or back on.
func set_muted(muted: bool) -> void:
	_muted = muted
	if muted:
		for player: AudioStreamPlayer in _players:
			player.stop()


## True when sound effects are switched off.
func is_muted() -> bool:
	return _muted
