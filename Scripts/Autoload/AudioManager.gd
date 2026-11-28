extends Node
## Gerencia música e efeitos sonoros usando os barramentos Music e SFX.

const SFX_PATHS := {
	"hit": "res://Audio/SFX/hit.wav",
	"slash": "res://Audio/SFX/slash.wav",
	"fireball": "res://Audio/SFX/fireball.wav",
	"dash": "res://Audio/SFX/dash.wav",
	"magic": "res://Audio/SFX/magic.wav",
	"laser": "res://Audio/SFX/laser.wav",
	"explosion": "res://Audio/SFX/explosion.wav",
	"level_up": "res://Audio/SFX/level_up.wav",
	"coin": "res://Audio/SFX/coin.wav",
	"heal": "res://Audio/SFX/heal.wav",
	"ui_click": "res://Audio/SFX/ui_click.wav",
	"wave_start": "res://Audio/SFX/wave_start.wav",
	"boss_warning": "res://Audio/SFX/boss_warning.wav",
	"player_hurt": "res://Audio/SFX/player_hurt.wav",
	"victory": "res://Audio/SFX/victory.wav",
	"game_over": "res://Audio/SFX/game_over.wav",
}

const MUSIC_PATHS := {
	"menu": "res://Audio/Music/bgm_menu.wav",
	"battle": "res://Audio/Music/bgm_battle.wav",
	"boss": "res://Audio/Music/bgm_boss.wav",
}

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _current_music_id: String = ""
var _sfx_index: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)

	apply_saved_volumes()


func _exit_tree() -> void:
	stop_music()
	if _music_player != null:
		_music_player.stream = null
	for p in _sfx_pool:
		if p != null:
			p.stop()
			p.stream = null
	_music_cache.clear()
	_sfx_cache.clear()


func apply_saved_volumes() -> void:
	set_bus_linear("Music", float(SaveManager.get_option("music_vol", 0.30)))
	set_bus_linear("SFX", float(SaveManager.get_option("sfx_vol", 0.42)))


func set_bus_linear(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.005)
	var trim_db := -6.0 if bus_name == "Music" else -4.0
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)) + trim_db)


func play_music(track_id: String) -> void:
	if _current_music_id == track_id and _music_player.playing:
		return
	var path: String = MUSIC_PATHS.get(track_id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if not _music_cache.has(track_id):
		_music_cache[track_id] = load(path)
	var stream: AudioStream = _music_cache[track_id]
	if stream == null:
		return
	_current_music_id = track_id
	_music_player.stream = stream
	_music_player.play()


func stop_music() -> void:
	_current_music_id = ""
	_music_player.stop()


func _on_music_finished() -> void:
	if not _current_music_id.is_empty() and _music_player.stream != null:
		_music_player.play()


func play_sfx(sfx_id: String, pitch_jitter: float = 0.06, volume_db: float = 0.0) -> void:
	var path: String = SFX_PATHS.get(sfx_id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if not _sfx_cache.has(sfx_id):
		_sfx_cache[sfx_id] = load(path)
	var stream: AudioStream = _sfx_cache[sfx_id]
	if stream == null:
		return
	var p := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()
