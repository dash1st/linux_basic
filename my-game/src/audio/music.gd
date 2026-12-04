class_name Music
extends Node
## Background music: one looping stream per stage theme (GameConfig.music_streams, made by
## tools/audio/make_music.py), cross-faded over GameConfig.music_fade_time when the theme
## changes. Owned by Main and injected with the config (no autoload). Keeps playing while
## the tree is paused (pause menu, guide). Muting stops it; unmuting resumes the current theme.
## Implements: design/combat-v3.md §9, story-026-feel-fx-music (theme music, mute covers music).

## Volume (dB) a fading player starts from / ends at.
const SILENT_DB := -60.0

var _config: GameConfig
var _muted: bool = false
## Theme whose music should be heard (kept while muted).
var _theme_id: StringName = &""
var _players: Array[AudioStreamPlayer] = []
## Index in _players of the one carrying the current theme.
var _current: int = 0
## Running fade per player (killed when a new fade starts on it).
var _tweens: Array[Tween] = [null, null]


## Injects the config, builds the two cross-fade players and applies the saved mute state.
func setup(config: GameConfig, muted: bool) -> void:
	_config = config
	_muted = muted
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
		# Fallback loop in case a stream was imported without loop points.
		player.finished.connect(_on_player_finished.bind(player))


## Switches to [param theme_id]'s music (cross-fading from the current one). An unknown
## theme or an empty id fades the music out. Does nothing for the theme already playing.
func play_theme(theme_id: StringName) -> void:
	if theme_id == _theme_id and (_muted or _players[_current].playing):
		return
	_theme_id = theme_id
	if _muted:
		return
	_fade_out(_players[_current])
	if _config == null or not _config.music_streams.has(theme_id):
		return
	_current = 1 - _current
	var player: AudioStreamPlayer = _players[_current]
	player.stream = _config.music_streams[theme_id]
	player.volume_db = SILENT_DB
	player.play()
	_fade(player, _config.music_volume_db, false)


## Fades the music out (the run ended); play_theme starts it again.
func stop() -> void:
	_theme_id = &""
	_fade_out(_players[_current])


## Switches the music off (stopping it at once) or back on (the current theme fades in).
func set_muted(muted: bool) -> void:
	if muted == _muted:
		return
	_muted = muted
	if muted:
		for i: int in _players.size():
			if _tweens[i] != null:
				_tweens[i].kill()
			_players[i].stop()
		return
	var theme_id: StringName = _theme_id
	_theme_id = &""
	play_theme(theme_id)


## The theme whose music is (or would be, when muted) playing; empty when stopped.
func get_theme_id() -> StringName:
	return _theme_id


func _fade_out(player: AudioStreamPlayer) -> void:
	if player.playing:
		_fade(player, SILENT_DB, true)


func _fade(player: AudioStreamPlayer, to_db: float, stop_after: bool) -> void:
	var index: int = _players.find(player)
	if _tweens[index] != null:
		_tweens[index].kill()
	var tween: Tween = player.create_tween()
	_tweens[index] = tween
	tween.tween_property(player, ^"volume_db", to_db, maxf(_config.music_fade_time, 0.01))
	if stop_after:
		tween.tween_callback(player.stop)


func _on_player_finished(player: AudioStreamPlayer) -> void:
	if not _muted and player == _players[_current] and _theme_id != &"":
		player.play()
