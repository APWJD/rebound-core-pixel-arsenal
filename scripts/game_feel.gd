extends Node

const MIX_RATE: float = 22050.0
const BUFFER_LENGTH: float = 0.12
const MAX_VOICES: int = 16
const MAX_DECALS: int = 85

enum WaveType {
	SINE = 0,
	TRIANGLE = 1,
	SQUARE = 2,
	PULSE_25 = 3,
	PULSE_12 = 4,
	RETRO_NOISE = 5,
	BELL = 6
}

class SynthVoice extends RefCounted:
	var wave: int = WaveType.SQUARE
	var freq_start: float = 440.0
	var freq_end: float = 440.0
	var duration: float = 0.15
	var elapsed: float = 0.0
	var volume: float = 0.24
	var phase: float = 0.0
	var phase_secondary: float = 0.0
	var noise_hold: int = 0
	var noise_val: float = 0.0

class ShockwaveRing extends Node2D:
	var max_radius: float = 64.0
	var ring_color: Color = Color(0.2, 0.9, 1.0, 1.0)
	var duration: float = 0.28
	var base_width: float = 4.0
	var _elapsed: float = 0.0

	func _ready() -> void:
		var mat: CanvasItemMaterial = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_elapsed / maxf(duration, 0.001), 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - t, 3.0)
		var radius: float = roundf(lerpf(6.0, max_radius, eased) / 2.0) * 2.0
		var alpha: float = (1.0 - t) * ring_color.a
		var width: float = maxf(2.0, roundf(base_width * (1.0 - t * 0.70)))
		var draw_col: Color = Color(ring_color.r, ring_color.g, ring_color.b, alpha)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, draw_col, width, false)

# 7 Distinct 32-step Level Melodies (0..5 Sectors + 6 Infinite Singularity Rift) + Boss Melody
const LEVEL_MELODIES: Array = [
	# 0: Neon Lab — Cyberpunk Synthwave (D minor)
	[
		587.33, 0.0, 698.46, 783.99, 880.00, 0.0, 783.99, 698.46,
		659.25, 0.0, 698.46, 659.25, 587.33, 440.00, 523.25, 587.33,
		587.33, 0.0, 880.00, 783.99, 1046.50, 0.0, 880.00, 783.99,
		698.46, 783.99, 880.00, 698.46, 659.25, 0.0, 554.37, 0.0
	],
	# 1: Molten Foundry — Heavy Industrial Phrygian Riff (E Phrygian)
	[
		329.63, 329.63, 349.23, 0.0, 329.63, 392.00, 349.23, 329.63,
		293.66, 0.0, 329.63, 349.23, 440.00, 392.00, 349.23, 0.0,
		329.63, 329.63, 493.88, 0.0, 440.00, 392.00, 349.23, 329.63,
		349.23, 392.00, 349.23, 329.63, 293.66, 246.94, 329.63, 0.0
	],
	# 2: Cryo Vault — Shimmering Crystalline Bell Waltz/Techno (A Dorian)
	[
		880.00, 0.0, 1046.50, 987.77, 880.00, 659.25, 739.99, 0.0,
		783.99, 0.0, 880.00, 1046.50, 1174.66, 0.0, 987.77, 783.99,
		1318.51, 0.0, 1174.66, 1046.50, 987.77, 880.00, 739.99, 659.25,
		880.00, 987.77, 1046.50, 880.00, 659.25, 0.0, 880.00, 0.0
	],
	# 3: Abyssal Citadel — Dark Gothic Baroque (C Harmonic Minor)
	[
		523.25, 622.25, 783.99, 622.25, 830.61, 783.99, 698.46, 622.25,
		493.88, 587.33, 783.99, 587.33, 622.25, 523.25, 392.00, 0.0,
		523.25, 783.99, 1046.50, 987.77, 830.61, 783.99, 698.46, 622.25,
		587.33, 698.46, 622.25, 587.33, 493.88, 392.00, 523.25, 0.0
	],
	# 4: Volt Reactor — High-Voltage Acid Electro (F# Minor)
	[
		739.99, 0.0, 739.99, 880.00, 987.77, 739.99, 1108.73, 0.0,
		659.25, 739.99, 0.0, 880.00, 659.25, 554.37, 739.99, 0.0,
		739.99, 1108.73, 987.77, 880.00, 1479.98, 0.0, 1108.73, 987.77,
		880.00, 987.77, 1108.73, 880.00, 739.99, 659.25, 554.37, 659.25
	],
	# 5: Omega Sanctum — Grand Celestial Anthem (G Minor / Heroic)
	[
		783.99, 0.0, 932.33, 1046.50, 1174.66, 0.0, 1396.91, 1174.66,
		1046.50, 932.33, 880.00, 932.33, 783.99, 0.0, 587.33, 698.46,
		783.99, 932.33, 1174.66, 1396.91, 1567.98, 0.0, 1396.91, 1174.66,
		1244.51, 1174.66, 1046.50, 932.33, 1174.66, 0.0, 783.99, 0.0
	],
	# 6: Infinite Singularity Rift — Relentless Darksynth Overdrive (B Minor)
	[
		493.88, 587.33, 739.99, 987.77, 880.00, 739.99, 659.25, 587.33,
		493.88, 587.33, 783.99, 987.77, 1174.66, 987.77, 783.99, 659.25,
		554.37, 659.25, 880.00, 1108.73, 987.77, 880.00, 739.99, 659.25,
		466.16, 587.33, 739.99, 932.33, 987.77, 739.99, 493.88, 0.0
	]
]

const BOSS_MELODY: Array[float] = [
	587.33, 622.25, 587.33, 0.0, 830.61, 783.99, 622.25, 587.33,
	554.37, 587.33, 698.46, 622.25, 587.33, 440.00, 466.16, 554.37,
	880.00, 932.33, 880.00, 783.99, 1174.66, 1108.73, 932.33, 880.00,
	830.61, 783.99, 698.46, 622.25, 587.33, 830.61, 587.33, 0.0
]

const LEVEL_BASSLINES: Array = [
	# 0: Neon Lab
	[
		146.83, 293.66, 146.83, 293.66, 146.83, 293.66, 130.81, 146.83,
		116.54, 233.08, 116.54, 233.08, 130.81, 261.63, 130.81, 261.63,
		146.83, 293.66, 146.83, 293.66, 174.61, 349.23, 174.61, 349.23,
		116.54, 233.08, 130.81, 261.63, 110.00, 220.00, 110.00, 138.59
	],
	# 1: Molten Foundry
	[
		82.41, 82.41, 164.81, 82.41, 87.31, 87.31, 98.00, 87.31,
		73.42, 73.42, 146.83, 73.42, 87.31, 82.41, 73.42, 82.41,
		82.41, 82.41, 123.47, 82.41, 110.00, 98.00, 87.31, 82.41,
		87.31, 98.00, 87.31, 82.41, 73.42, 61.74, 82.41, 82.41
	],
	# 2: Cryo Vault
	[
		110.00, 0.0, 220.00, 164.81, 146.83, 0.0, 293.66, 220.00,
		98.00, 0.0, 196.00, 146.83, 130.81, 0.0, 261.63, 196.00,
		110.00, 0.0, 220.00, 185.00, 146.83, 0.0, 293.66, 220.00,
		164.81, 146.83, 130.81, 110.00, 98.00, 110.00, 164.81, 0.0
	],
	# 3: Abyssal Citadel
	[
		130.81, 196.00, 155.56, 196.00, 103.83, 155.56, 130.81, 155.56,
		123.47, 196.00, 146.83, 196.00, 130.81, 98.00, 130.81, 0.0,
		130.81, 261.63, 207.65, 196.00, 174.61, 155.56, 146.83, 130.81,
		98.00, 146.83, 123.47, 146.83, 98.00, 123.47, 130.81, 98.00
	],
	# 4: Volt Reactor
	[
		92.50, 185.00, 92.50, 220.00, 92.50, 185.00, 246.94, 185.00,
		82.41, 164.81, 82.41, 196.00, 73.42, 146.83, 164.81, 185.00,
		92.50, 185.00, 277.18, 185.00, 110.00, 220.00, 246.94, 220.00,
		82.41, 164.81, 110.00, 220.00, 92.50, 164.81, 138.59, 164.81
	],
	# 5: Omega Sanctum
	[
		98.00, 196.00, 146.83, 196.00, 116.54, 233.08, 174.61, 233.08,
		130.81, 261.63, 146.83, 293.66, 98.00, 196.00, 146.83, 174.61,
		98.00, 196.00, 233.08, 293.66, 155.56, 311.13, 233.08, 196.00,
		130.81, 261.63, 146.83, 293.66, 98.00, 146.83, 196.00, 98.00
	],
	# 6: Infinite Singularity Rift
	[
		123.47, 246.94, 123.47, 246.94, 123.47, 246.94, 146.83, 185.00,
		98.00, 196.00, 98.00, 196.00, 110.00, 220.00, 110.00, 220.00,
		138.59, 277.18, 138.59, 277.18, 123.47, 246.94, 110.00, 220.00,
		116.54, 233.08, 116.54, 233.08, 123.47, 246.94, 185.00, 123.47
	]
]

const BOSS_BASSLINE: Array[float] = [
	146.83, 146.83, 155.56, 146.83, 207.65, 196.00, 155.56, 146.83,
	138.59, 146.83, 174.61, 155.56, 146.83, 110.00, 116.54, 138.59,
	146.83, 293.66, 155.56, 293.66, 207.65, 196.00, 155.56, 146.83,
	207.65, 196.00, 174.61, 155.56, 146.83, 207.65, 146.83, 110.00
]

const LEVEL_DRUMS: Array = [
	# 0: Synthwave 4-on-the-floor
	[1, 3, 2, 3, 1, 3, 2, 3, 1, 3, 2, 3, 1, 1, 2, 3, 1, 3, 2, 3, 1, 3, 2, 3, 1, 2, 1, 2, 1, 3, 2, 2],
	# 1: Industrial Double-Kick Forge
	[1, 1, 2, 1, 1, 3, 2, 1, 1, 1, 2, 3, 1, 2, 1, 2, 1, 1, 2, 1, 1, 3, 2, 1, 1, 2, 1, 2, 2, 1, 2, 2],
	# 2: Cryo Shimmer Minimalist Pulse
	[1, 0, 3, 3, 2, 0, 3, 1, 1, 0, 3, 3, 2, 3, 0, 3, 1, 0, 3, 3, 2, 0, 3, 1, 1, 3, 2, 0, 3, 3, 2, 0],
	# 3: Gothic March
	[1, 0, 2, 2, 1, 3, 2, 0, 1, 1, 2, 3, 1, 0, 2, 2, 1, 0, 2, 2, 1, 3, 2, 0, 1, 2, 1, 2, 2, 2, 1, 2],
	# 4: Volt Breakbeat
	[1, 3, 0, 1, 2, 3, 1, 3, 0, 1, 2, 3, 1, 0, 2, 2, 1, 3, 0, 1, 2, 3, 1, 0, 2, 1, 3, 2, 1, 2, 2, 3],
	# 5: Omega Cathedral Anthem
	[1, 3, 1, 3, 2, 3, 1, 3, 1, 3, 2, 1, 2, 3, 2, 2, 1, 3, 1, 3, 2, 3, 1, 3, 1, 2, 1, 2, 1, 2, 2, 2],
	# 6: Infinite Darksynth Overdrive
	[1, 3, 2, 1, 1, 3, 2, 3, 1, 1, 2, 3, 1, 2, 1, 2, 1, 3, 2, 1, 1, 3, 2, 3, 1, 2, 2, 1, 2, 2, 1, 2]
]

var music_enabled: bool = true
var boss_music_mode: bool = false
var current_biome: int = 0
var current_boss_id: int = 6
var infinite_wave_tempo_boost: float = 0.0

var _audio_player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _voices: Array[SynthVoice] = []
var _noise_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _music_step: int = 0
var _music_step_elapsed: float = 0.0
var _lead_phase: float = 0.0
var _lead_mod_phase: float = 0.0
var _bass_phase: float = 0.0
var _arp_phase: float = 0.0
var _drum_hold: int = 0
var _drum_val: float = 0.0

var _camera: Camera2D = null
var _effects_root: Node2D = null
var _decal_root: Node2D = null
var _world_modulate: CanvasModulate = null

var _trauma: float = 0.0
var _shake_time: float = 0.0
var _zoom_kick: float = 0.0
var _base_tint: Color = Color(0.95, 0.97, 1.0, 1.0)
var _flash_tint: Color = Color(0.95, 0.97, 1.0, 1.0)
var _flash_weight: float = 0.0

var _hitstop_active: bool = false
var _hitstop_end_sec: float = 0.0
var _last_real_sec: float = 0.0
var _footstep_cooldown: float = 0.0

var _additive_material: CanvasItemMaterial = null
var _particle_ramp: GradientTexture1D = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_noise_rng.randomize()
	_last_real_sec = Time.get_ticks_usec() / 1000000.0
	_ensure_input_map()
	_setup_shared_fx_resources()
	_setup_audio_generator()

func _setup_shared_fx_resources() -> void:
	_additive_material = CanvasItemMaterial.new()
	_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	_particle_ramp = GradientTexture1D.new()
	_particle_ramp.gradient = grad

func _setup_audio_generator() -> void:
	_audio_player = AudioStreamPlayer.new()
	_audio_player.name = "ProceduralSynthPlayer"
	_audio_player.volume_db = -3.5
	var generator: AudioStreamGenerator = AudioStreamGenerator.new()
	generator.mix_rate = MIX_RATE
	generator.buffer_length = BUFFER_LENGTH
	_audio_player.stream = generator
	add_child(_audio_player)
	_audio_player.play()
	_playback = _audio_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _ensure_input_map() -> void:
	_bind_keys_if_missing("move_left", [KEY_A, KEY_LEFT])
	_bind_keys_if_missing("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys_if_missing("move_up", [KEY_W, KEY_UP])
	_bind_keys_if_missing("move_down", [KEY_S, KEY_DOWN])
	_bind_keys_if_missing("repulse", [KEY_J, KEY_Z], [MOUSE_BUTTON_LEFT])
	_bind_keys_if_missing("dash", [KEY_SPACE, KEY_K, KEY_X], [MOUSE_BUTTON_RIGHT])
	_bind_keys_if_missing("recall", [KEY_SHIFT, KEY_E, KEY_L, KEY_C])
	_bind_keys_if_missing("nova", [KEY_Q, KEY_F])
	_bind_keys_if_missing("toggle_music", [KEY_M])
	_bind_keys_if_missing("toggle_crt", [KEY_F1])
	_bind_keys_if_missing("restart", [KEY_R])
	_bind_keys_if_missing("pause_game", [KEY_ESCAPE, KEY_P])

func _bind_keys_if_missing(action_name: String, keys: Array[Key], mouse_buttons: Array[MouseButton] = []) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var existing_events: Array[InputEvent] = InputMap.action_get_events(action_name)
	if existing_events.size() > 0:
		return
	for key_code: Key in keys:
		var ev_key: InputEventKey = InputEventKey.new()
		ev_key.physical_keycode = key_code
		InputMap.action_add_event(action_name, ev_key)
	for btn: MouseButton in mouse_buttons:
		var ev_mouse: InputEventMouseButton = InputEventMouseButton.new()
		ev_mouse.button_index = btn
		InputMap.action_add_event(action_name, ev_mouse)

func register_arena(camera: Camera2D, effects_root: Node2D, decal_root: Node2D, canvas_modulate: CanvasModulate) -> void:
	_camera = camera
	_effects_root = effects_root
	_decal_root = decal_root
	_world_modulate = canvas_modulate
	reset_effects()

func reset_effects() -> void:
	_hitstop_active = false
	Engine.time_scale = 1.0
	_trauma = 0.0
	_zoom_kick = 0.0
	_flash_weight = 0.0
	boss_music_mode = false
	_base_tint = Color(0.95, 0.97, 1.0, 1.0)
	if is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO
		_camera.zoom = Vector2.ONE
	if is_instance_valid(_world_modulate):
		_world_modulate.color = _base_tint

func set_base_tint(tint: Color) -> void:
	_base_tint = tint

func hit_stop(duration: float, scale_factor: float = 0.05) -> void:
	if get_tree().paused:
		return
	var now_sec: float = Time.get_ticks_usec() / 1000000.0
	var target_end: float = now_sec + duration
	if not _hitstop_active or target_end > _hitstop_end_sec:
		_hitstop_end_sec = target_end
	_hitstop_active = true
	Engine.time_scale = clampf(scale_factor, 0.02, 1.0)

func add_shake(trauma_amount: float, zoom_kick: float = 0.0, flash_color: Color = Color(1.0, 1.0, 1.0, 0.0)) -> void:
	_trauma = clampf(_trauma + trauma_amount, 0.0, 1.0)
	_zoom_kick = clampf(_zoom_kick + zoom_kick, 0.0, 0.09)
	if flash_color.a > 0.01:
		_flash_tint = Color(flash_color.r, flash_color.g, flash_color.b, 1.0)
		_flash_weight = clampf(maxf(_flash_weight, flash_color.a), 0.0, 0.65)

func _process(_delta: float) -> void:
	var now_sec: float = Time.get_ticks_usec() / 1000000.0
	var real_dt: float = clampf(now_sec - _last_real_sec, 0.0, 0.05)
	_last_real_sec = now_sec
	_footstep_cooldown = maxf(0.0, _footstep_cooldown - real_dt)

	if _hitstop_active and now_sec >= _hitstop_end_sec:
		_hitstop_active = false
		if not get_tree().paused:
			Engine.time_scale = 1.0

	_update_camera_and_tint(real_dt)
	_fill_audio_buffer()

func _update_camera_and_tint(real_dt: float) -> void:
	_shake_time += real_dt * 44.0
	_trauma = move_toward(_trauma, 0.0, 1.85 * real_dt)
	_zoom_kick = move_toward(_zoom_kick, 0.0, 0.28 * real_dt)
	_flash_weight = move_toward(_flash_weight, 0.0, 3.2 * real_dt)

	if is_instance_valid(_camera):
		if _trauma > 0.001:
			var intensity: float = _trauma * _trauma * 20.0
			var ox: float = roundf(sin(_shake_time * 1.7) * cos(_shake_time * 0.9) * intensity)
			var oy: float = roundf(cos(_shake_time * 2.1) * sin(_shake_time * 1.3) * intensity)
			_camera.offset = Vector2(ox, oy)
		else:
			_camera.offset = Vector2.ZERO
		var z: float = 1.0 + _zoom_kick
		_camera.zoom = Vector2(z, z)

	if is_instance_valid(_world_modulate):
		_world_modulate.color = _base_tint.lerp(_flash_tint, _flash_weight)

func _sample_music(inv_rate: float) -> float:
	if not music_enabled:
		return 0.0

	var biome_bpms: Array[float] = [136.0, 144.0, 128.0, 146.0, 154.0, 150.0, 152.0]
	var b_idx: int = clampi(current_biome, 0, 6)
	var bpm: float = biome_bpms[b_idx] + clampf(infinite_wave_tempo_boost, 0.0, 22.0)
	if boss_music_mode:
		bpm = 160.0 + clampf(infinite_wave_tempo_boost * 0.5, 0.0, 16.0)

	var step_len: float = 60.0 / bpm / 4.0
	_music_step_elapsed += inv_rate
	if _music_step_elapsed >= step_len:
		_music_step_elapsed -= step_len
		_music_step = (_music_step + 1) % 32

	var step_t: float = _music_step_elapsed / step_len
	var boss_transpose: float = 1.0
	if boss_music_mode:
		match current_boss_id:
			16:
				boss_transpose = 0.8909
			18:
				boss_transpose = 1.1225
			19:
				boss_transpose = 1.1892
			17:
				boss_transpose = 1.2599
			20:
				boss_transpose = 0.9439
			21:
				boss_transpose = 1.3348
			_:
				boss_transpose = 1.0595

	var mix: float = 0.0
	var melody_arr: Array = BOSS_MELODY if boss_music_mode else LEVEL_MELODIES[b_idx]
	var bass_arr: Array = BOSS_BASSLINE if boss_music_mode else LEVEL_BASSLINES[b_idx]
	var drum_arr: Array = LEVEL_DRUMS[6] if boss_music_mode else LEVEL_DRUMS[b_idx]

	var lead_f: float = float(melody_arr[_music_step]) * boss_transpose
	if lead_f > 1.0:
		_lead_phase = fmod(_lead_phase + lead_f * inv_rate, 1.0)
		var lead_env: float = (1.0 - step_t * 0.68) * 0.29
		var lead_wave: float = 0.0
		if boss_music_mode:
			lead_wave = 1.0 if _lead_phase < 0.18 else -1.0
		elif b_idx == 1 or b_idx == 4:
			lead_wave = 1.0 if _lead_phase < 0.5 else -1.0
		elif b_idx == 2 or b_idx == 5:
			_lead_mod_phase = fmod(_lead_mod_phase + (lead_f * 2.0) * inv_rate, 1.0)
			lead_wave = sin(_lead_phase * TAU) * 0.68 + sin(_lead_mod_phase * TAU) * 0.32
		elif b_idx == 3 or b_idx == 6:
			lead_wave = 1.0 if _lead_phase < 0.125 else -1.0
		else:
			lead_wave = 1.0 if _lead_phase < 0.25 else -1.0
		mix += lead_wave * lead_env

	var bass_f: float = float(bass_arr[_music_step]) * boss_transpose
	if bass_f > 1.0:
		_bass_phase = fmod(_bass_phase + bass_f * inv_rate, 1.0)
		var bass_env: float = (1.0 - step_t * 0.52) * 0.40
		var bass_wave: float = 0.0
		if b_idx == 1 or b_idx == 6 or boss_music_mode:
			bass_wave = (1.0 if _bass_phase < 0.5 else -1.0) * 0.55 + (1.0 - 4.0 * absf(_bass_phase - 0.5)) * 0.45
		elif b_idx == 2:
			bass_wave = sin(_bass_phase * TAU)
		else:
			bass_wave = 1.0 - 4.0 * absf(_bass_phase - 0.5)
		mix += bass_wave * bass_env

	var arp_root: float = maxf(bass_f * 2.0, 196.0)
	var arp_sub: int = int(step_t * 3.0)
	var third_ratio: float = 1.1892 if (b_idx in [1, 3, 6] or boss_music_mode) else 1.2599
	var fifth_ratio: float = 1.4142 if boss_music_mode else 1.4983
	var arp_mult: float = 1.0 if arp_sub == 0 else (third_ratio if arp_sub == 1 else fifth_ratio)
	var arp_f: float = arp_root * arp_mult
	_arp_phase = fmod(_arp_phase + arp_f * inv_rate, 1.0)
	var arp_wave: float = sin(_arp_phase * TAU) if b_idx == 2 else (1.0 if _arp_phase < 0.125 else -1.0)
	mix += arp_wave * 0.13 * (1.0 - step_t * 0.48)

	var drum_id: int = int(drum_arr[_music_step])
	if drum_id == 1 and step_t < 0.45:
		var kick_f: float = lerpf(142.0, 40.0, step_t / 0.45)
		var kick_sample: float = sin(step_t * kick_f * TAU * 0.15)
		mix += kick_sample * (1.0 - step_t / 0.45) * 0.42
	elif drum_id == 2 and step_t < 0.55:
		_drum_hold -= 1
		if _drum_hold <= 0:
			_drum_hold = 5
			_drum_val = _noise_rng.randf_range(-1.0, 1.0)
		mix += _drum_val * (1.0 - step_t / 0.55) * 0.27
	elif drum_id == 3 and step_t < 0.18:
		_drum_hold -= 1
		if _drum_hold <= 0:
			_drum_hold = 2
			_drum_val = _noise_rng.randf_range(-1.0, 1.0)
		mix += _drum_val * (1.0 - step_t / 0.18) * 0.12

	var duck: float = 0.38 if get_tree().paused else 1.0
	return mix * 0.15 * duck

func _fill_audio_buffer() -> void:
	if _audio_player == null:
		return
	if not _audio_player.playing:
		_audio_player.play()
		_playback = _audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _playback == null:
		return

	var frames_available: int = _playback.get_frames_available()
	if frames_available <= 0:
		return

	var buffer: PackedVector2Array = PackedVector2Array()
	buffer.resize(frames_available)

	if _voices.is_empty() and not music_enabled:
		for i: int in range(frames_available):
			buffer[i] = Vector2.ZERO
		_playback.push_buffer(buffer)
		return

	var inv_rate: float = 1.0 / MIX_RATE
	for i: int in range(frames_available):
		var mix_sample: float = _sample_music(inv_rate)
		var v_idx: int = _voices.size() - 1
		while v_idx >= 0:
			var voice: SynthVoice = _voices[v_idx]
			voice.elapsed += inv_rate
			if voice.elapsed >= voice.duration:
				_voices.remove_at(v_idx)
				v_idx -= 1
				continue

			var progress: float = voice.elapsed / maxf(voice.duration, 0.001)
			var attack: float = clampf(voice.elapsed / 0.003, 0.0, 1.0)
			var decay: float = pow(1.0 - progress, 1.55)
			var env: float = attack * decay * voice.volume
			var freq: float = lerpf(voice.freq_start, voice.freq_end, progress)
			voice.phase = fmod(voice.phase + freq * inv_rate, 1.0)

			var raw: float = 0.0
			match voice.wave:
				WaveType.SINE:
					raw = sin(voice.phase * TAU)
				WaveType.TRIANGLE:
					raw = 1.0 - 4.0 * absf(voice.phase - 0.5)
				WaveType.SQUARE:
					raw = 1.0 if voice.phase < 0.5 else -1.0
				WaveType.PULSE_25:
					raw = 1.0 if voice.phase < 0.25 else -1.0
				WaveType.PULSE_12:
					raw = 1.0 if voice.phase < 0.125 else -1.0
				WaveType.RETRO_NOISE:
					voice.noise_hold -= 1
					if voice.noise_hold <= 0:
						voice.noise_hold = maxi(1, int(MIX_RATE / maxf(freq, 90.0)))
						voice.noise_val = _noise_rng.randf_range(-1.0, 1.0)
					raw = voice.noise_val
				WaveType.BELL:
					voice.phase_secondary = fmod(voice.phase_secondary + (freq * 2.41) * inv_rate, 1.0)
					raw = sin(voice.phase * TAU) * 0.68 + sin(voice.phase_secondary * TAU) * 0.32

			mix_sample += raw * env
			v_idx -= 1

		var clamped: float = clampf(mix_sample, -0.94, 0.94)
		buffer[i] = Vector2(clamped, clamped)

	_playback.push_buffer(buffer)

func _add_voice(wave: int, freq_start: float, freq_end: float, duration: float, volume: float) -> void:
	if _voices.size() >= MAX_VOICES:
		_voices.remove_at(0)
	var v: SynthVoice = SynthVoice.new()
	v.wave = wave
	v.freq_start = freq_start
	v.freq_end = freq_end
	v.duration = duration
	v.volume = volume
	_voices.append(v)

func play_bounce(tier: int, is_bumper: bool = false) -> void:
	var scale_notes: Array[float] = [523.25, 587.33, 659.25, 783.99, 987.77, 1174.66, 1318.51, 1567.98]
	var idx: int = clampi(tier - 1, 0, scale_notes.size() - 1)
	var base_freq: float = scale_notes[idx]
	_add_voice(WaveType.PULSE_25, base_freq * 0.85, base_freq * 1.28, 0.10, 0.24)
	if is_bumper:
		_add_voice(WaveType.BELL, base_freq * 1.5, base_freq * 1.54, 0.22, 0.24)
		_add_voice(WaveType.TRIANGLE, 165.0, 68.0, 0.14, 0.28)

func play_repulse() -> void:
	_add_voice(WaveType.PULSE_25, 480.0, 145.0, 0.09, 0.24)
	_add_voice(WaveType.RETRO_NOISE, 2200.0, 650.0, 0.055, 0.14)

func play_parry(combo: int = 1) -> void:
	var pitch_boost: float = 1.0 + minf(float(combo - 1) * 0.08, 0.50)
	_add_voice(WaveType.BELL, 880.0 * pitch_boost, 1320.0 * pitch_boost, 0.25, 0.30)
	_add_voice(WaveType.PULSE_12, 1174.66 * pitch_boost, 1760.0 * pitch_boost, 0.16, 0.18)
	_add_voice(WaveType.SINE, 140.0, 50.0, 0.15, 0.30)

func play_dash(is_wall_rebound: bool = false) -> void:
	if is_wall_rebound:
		_add_voice(WaveType.PULSE_25, 195.0, 620.0, 0.17, 0.26)
		_add_voice(WaveType.SINE, 130.0, 52.0, 0.14, 0.28)
	else:
		_add_voice(WaveType.RETRO_NOISE, 1800.0, 420.0, 0.085, 0.15)
		_add_voice(WaveType.TRIANGLE, 320.0, 160.0, 0.09, 0.20)

func play_kinetic_nova() -> void:
	_add_voice(WaveType.SINE, 180.0, 36.0, 0.38, 0.34)
	_add_voice(WaveType.PULSE_25, 293.66, 1174.66, 0.34, 0.26)
	_add_voice(WaveType.BELL, 880.0, 1760.0, 0.36, 0.24)
	_add_voice(WaveType.RETRO_NOISE, 1600.0, 220.0, 0.28, 0.20)

# Distinct signature attack SFX for every enemy & boss archetype (0..21)
func play_enemy_attack_sfx(archetype_id: int) -> void:
	match archetype_id:
		0: # Drone — crisp plasma pew
			_add_voice(WaveType.PULSE_25, 720.0, 220.0, 0.08, 0.16)
		1: # Rusher — turbo thruster rev
			_add_voice(WaveType.SQUARE, 180.0, 540.0, 0.13, 0.19)
			_add_voice(WaveType.RETRO_NOISE, 1400.0, 480.0, 0.08, 0.12)
		2: # Bastion — heavy triple cannon thump
			_add_voice(WaveType.SQUARE, 165.0, 62.0, 0.15, 0.24)
			_add_voice(WaveType.BELL, 420.0, 260.0, 0.10, 0.16)
		3: # Splitter — bubbling bio-chirp
			_add_voice(WaveType.TRIANGLE, 360.0, 790.0, 0.10, 0.18)
		4: # Weaver — rail sniper crack
			_add_voice(WaveType.PULSE_12, 1380.0, 260.0, 0.12, 0.20)
			_add_voice(WaveType.RETRO_NOISE, 3400.0, 920.0, 0.06, 0.13)
		5: # Mite — high insectoid skitter
			_add_voice(WaveType.PULSE_12, 980.0, 1460.0, 0.065, 0.14)
		7: # Cinder Bomber — fiery mortar whoomp
			_add_voice(WaveType.SINE, 220.0, 56.0, 0.18, 0.24)
			_add_voice(WaveType.RETRO_NOISE, 1600.0, 380.0, 0.12, 0.15)
		8: # Sawblade — metallic buzzsaw grind
			_add_voice(WaveType.SQUARE, 880.0, 620.0, 0.11, 0.18)
			_add_voice(WaveType.PULSE_12, 1320.0, 880.0, 0.08, 0.14)
		9: # Frost Lich — crystalline ice chime
			_add_voice(WaveType.BELL, 1174.66, 1760.0, 0.16, 0.20)
			_add_voice(WaveType.RETRO_NOISE, 2800.0, 1200.0, 0.07, 0.09)
		10: # Prism Turret — rotary harmonic chord
			_add_voice(WaveType.BELL, 659.25, 987.77, 0.13, 0.19)
			_add_voice(WaveType.PULSE_25, 440.0, 880.0, 0.11, 0.15)
		11: # Void Stalker — phantom phase slash
			_add_voice(WaveType.SINE, 540.0, 130.0, 0.15, 0.20)
			_add_voice(WaveType.PULSE_12, 280.0, 1120.0, 0.12, 0.17)
		12: # Storm Caller — electric Tesla zap
			_add_voice(WaveType.PULSE_12, 1620.0, 390.0, 0.11, 0.20)
			_add_voice(WaveType.RETRO_NOISE, 3600.0, 820.0, 0.065, 0.14)
		13: # Mana Leech — eerie siphon hum
			_add_voice(WaveType.BELL, 510.0, 290.0, 0.16, 0.19)
			_add_voice(WaveType.SINE, 340.0, 195.0, 0.16, 0.18)
		14: # Mirror Knight — resonant shield lance
			_add_voice(WaveType.BELL, 784.0, 1174.66, 0.14, 0.21)
			_add_voice(WaveType.SQUARE, 260.0, 110.0, 0.11, 0.17)
		15: # Grav Weaver — deep sub-gravity pulse
			_add_voice(WaveType.SINE, 125.0, 42.0, 0.20, 0.26)
			_add_voice(WaveType.TRIANGLE, 240.0, 480.0, 0.14, 0.16)
		16: # Vulcan Boss — volcanic forge roar
			_add_voice(WaveType.SQUARE, 130.0, 48.0, 0.26, 0.28)
			_add_voice(WaveType.RETRO_NOISE, 1200.0, 180.0, 0.22, 0.22)
		18: # Cryo Boss — glacial blizzard toll
			_add_voice(WaveType.BELL, 880.0, 1567.98, 0.26, 0.26)
			_add_voice(WaveType.TRIANGLE, 220.0, 110.0, 0.22, 0.22)
		19: # Volt Boss — reactor arc discharge
			_add_voice(WaveType.PULSE_12, 1760.0, 220.0, 0.22, 0.25)
			_add_voice(WaveType.RETRO_NOISE, 3800.0, 440.0, 0.16, 0.20)
		17: # Seraph Omega — celestial choir blast
			_add_voice(WaveType.BELL, 587.33, 1174.66, 0.26, 0.26)
			_add_voice(WaveType.PULSE_25, 880.0, 440.0, 0.24, 0.22)
		20: # Chrono Reaper (NEW Infinite Boss) — screaming crimson scythe rip
			_add_voice(WaveType.PULSE_12, 1240.0, 185.0, 0.24, 0.26)
			_add_voice(WaveType.BELL, 932.33, 466.16, 0.22, 0.24)
			_add_voice(WaveType.RETRO_NOISE, 2900.0, 420.0, 0.14, 0.18)
		21: # Archon Eclipse (NEW Infinite Sovereign) — cosmic singularity resonance
			_add_voice(WaveType.SINE, 160.0, 36.0, 0.30, 0.30)
			_add_voice(WaveType.BELL, 739.99, 1479.98, 0.28, 0.25)
			_add_voice(WaveType.PULSE_12, 554.37, 1108.73, 0.22, 0.20)
		_: # Overlord Aegis Boss
			_add_voice(WaveType.SQUARE, 196.0, 82.41, 0.22, 0.25)
			_add_voice(WaveType.PULSE_25, 587.33, 293.66, 0.18, 0.20)

# Distinct death SFX accent per enemy family / boss
func play_enemy_death_sfx(archetype_id: int) -> void:
	match archetype_id:
		3, 5:
			_add_voice(WaveType.TRIANGLE, 520.0, 180.0, 0.15, 0.22)
		7, 16:
			_add_voice(WaveType.RETRO_NOISE, 980.0, 95.0, 0.30, 0.28)
			_add_voice(WaveType.SINE, 140.0, 38.0, 0.26, 0.28)
		9, 18:
			_add_voice(WaveType.BELL, 1567.98, 523.25, 0.24, 0.25)
			_add_voice(WaveType.RETRO_NOISE, 3200.0, 700.0, 0.14, 0.16)
		12, 19:
			_add_voice(WaveType.PULSE_12, 1320.0, 165.0, 0.22, 0.24)
		13, 15:
			_add_voice(WaveType.SINE, 420.0, 75.0, 0.22, 0.24)
		6, 17, 20, 21:
			_add_voice(WaveType.SINE, 190.0, 32.0, 0.48, 0.34)
			_add_voice(WaveType.RETRO_NOISE, 1100.0, 90.0, 0.42, 0.30)
			_add_voice(WaveType.BELL, 880.0, 220.0, 0.40, 0.26)
		_:
			_add_voice(WaveType.SQUARE, 310.0, 92.0, 0.14, 0.20)

func play_enemy_shoot(is_sniper: bool = false) -> void:
	if is_sniper:
		_add_voice(WaveType.PULSE_12, 1120.0, 260.0, 0.12, 0.20)
		_add_voice(WaveType.RETRO_NOISE, 3200.0, 900.0, 0.06, 0.12)
	else:
		_add_voice(WaveType.PULSE_25, 680.0, 210.0, 0.08, 0.15)

func play_boomerang_scythe() -> void:
	_add_voice(WaveType.PULSE_12, 920.0, 460.0, 0.15, 0.22)
	_add_voice(WaveType.BELL, 1108.73, 739.99, 0.14, 0.18)

func play_prism_shatter() -> void:
	_add_voice(WaveType.BELL, 1046.50, 1760.0, 0.18, 0.24)
	_add_voice(WaveType.PULSE_12, 783.99, 1567.98, 0.14, 0.18)
	_add_voice(WaveType.RETRO_NOISE, 2800.0, 820.0, 0.08, 0.14)

func play_singularity_pulse() -> void:
	_add_voice(WaveType.SINE, 135.0, 38.0, 0.28, 0.28)
	_add_voice(WaveType.TRIANGLE, 260.0, 95.0, 0.24, 0.20)

func play_orb_hijack() -> void:
	_add_voice(WaveType.PULSE_25, 220.0, 880.0, 0.24, 0.26)
	_add_voice(WaveType.BELL, 659.25, 1318.51, 0.22, 0.22)

func play_rare_upgrade() -> void:
	_add_voice(WaveType.BELL, 587.33, 1174.66, 0.34, 0.26)
	_add_voice(WaveType.PULSE_25, 880.0, 1760.0, 0.36, 0.22)
	_add_voice(WaveType.TRIANGLE, 440.0, 880.0, 0.30, 0.20)

func play_phoenix_revive() -> void:
	_add_voice(WaveType.BELL, 523.25, 1567.98, 0.46, 0.30)
	_add_voice(WaveType.PULSE_25, 392.0, 1174.66, 0.42, 0.28)
	_add_voice(WaveType.SINE, 160.0, 48.0, 0.36, 0.30)

func play_enemy_teleport() -> void:
	_add_voice(WaveType.PULSE_12, 320.0, 960.0, 0.14, 0.18)
	_add_voice(WaveType.SINE, 640.0, 240.0, 0.14, 0.14)

func play_enemy_split() -> void:
	_add_voice(WaveType.TRIANGLE, 280.0, 620.0, 0.12, 0.22)
	_add_voice(WaveType.PULSE_25, 420.0, 840.0, 0.10, 0.16)

func play_explosion() -> void:
	_add_voice(WaveType.RETRO_NOISE, 950.0, 110.0, 0.30, 0.30)
	_add_voice(WaveType.SINE, 130.0, 38.0, 0.26, 0.32)

func play_enemy_hit(tier: int = 1, killed: bool = false) -> void:
	var boost: float = 1.0 + float(clampi(tier - 1, 0, 6)) * 0.09
	_add_voice(WaveType.SQUARE, 270.0 * boost, 105.0, 0.085, 0.21)
	_add_voice(WaveType.RETRO_NOISE, 1400.0, 260.0, 0.065, 0.17)
	if killed:
		_add_voice(WaveType.RETRO_NOISE, 920.0, 110.0, 0.22, 0.25)
		_add_voice(WaveType.BELL, 659.25 * boost, 987.77 * boost, 0.19, 0.22)

func play_wall_slam() -> void:
	_add_voice(WaveType.SINE, 170.0, 46.0, 0.19, 0.32)
	_add_voice(WaveType.RETRO_NOISE, 850.0, 180.0, 0.11, 0.20)

func play_rally_heal() -> void:
	_add_voice(WaveType.PULSE_25, 523.25, 659.25, 0.13, 0.16)
	_add_voice(WaveType.TRIANGLE, 783.99, 1046.50, 0.15, 0.16)

func play_pickup(kind: int) -> void:
	match kind:
		0:
			_add_voice(WaveType.PULSE_25, 587.33, 880.0, 0.14, 0.20)
			_add_voice(WaveType.TRIANGLE, 880.0, 1174.66, 0.16, 0.18)
		1:
			_add_voice(WaveType.PULSE_12, 440.0, 1320.0, 0.18, 0.20)
		3:
			_add_voice(WaveType.BELL, 659.25, 1318.51, 0.19, 0.22)
			_add_voice(WaveType.PULSE_25, 523.25, 1046.50, 0.15, 0.18)
		_:
			_add_voice(WaveType.BELL, 987.77, 1318.51, 0.16, 0.20)

func play_low_mp() -> void:
	_add_voice(WaveType.SQUARE, 210.0, 125.0, 0.08, 0.16)

func play_orb_pellet_player() -> void:
	_add_voice(WaveType.BELL, 440.0, 220.0, 0.18, 0.28)
	_add_voice(WaveType.SQUARE, 185.0, 62.0, 0.20, 0.26)
	_add_voice(WaveType.RETRO_NOISE, 980.0, 210.0, 0.12, 0.20)

func play_wave_blade() -> void:
	_add_voice(WaveType.PULSE_25, 620.0, 310.0, 0.11, 0.22)
	_add_voice(WaveType.BELL, 920.0, 1240.0, 0.10, 0.16)

func play_upgrade_open() -> void:
	_add_voice(WaveType.PULSE_25, 440.0, 659.25, 0.18, 0.18)
	_add_voice(WaveType.BELL, 659.25, 880.0, 0.24, 0.18)

func play_upgrade_pick() -> void:
	_add_voice(WaveType.PULSE_25, 587.33, 1174.66, 0.24, 0.24)
	_add_voice(WaveType.BELL, 880.0, 1760.0, 0.28, 0.22)

func play_boss_warning() -> void:
	_add_voice(WaveType.PULSE_25, 196.0, 146.83, 0.42, 0.28)
	_add_voice(WaveType.SQUARE, 98.0, 73.42, 0.45, 0.28)

func play_player_hurt() -> void:
	_add_voice(WaveType.SQUARE, 190.0, 58.0, 0.24, 0.28)
	_add_voice(WaveType.RETRO_NOISE, 780.0, 140.0, 0.19, 0.24)

func play_footstep() -> void:
	if _footstep_cooldown > 0.0:
		return
	_footstep_cooldown = 0.20
	_add_voice(WaveType.RETRO_NOISE, 700.0, 260.0, 0.025, 0.06)

func play_wave_banner(is_victory: bool = false) -> void:
	if is_victory:
		_add_voice(WaveType.BELL, 587.33, 1174.66, 0.44, 0.28)
		_add_voice(WaveType.PULSE_25, 783.99, 1567.98, 0.48, 0.22)
	else:
		_add_voice(WaveType.PULSE_25, 349.23, 698.46, 0.22, 0.20)
		_add_voice(WaveType.TRIANGLE, 440.0, 880.0, 0.25, 0.18)

func play_game_over() -> void:
	_add_voice(WaveType.SQUARE, 293.66, 130.81, 0.45, 0.26)
	_add_voice(WaveType.TRIANGLE, 196.0, 87.31, 0.50, 0.26)

func play_gun_shot(bounce_num: int = 0) -> void:
	if bounce_num <= 0:
		_add_voice(WaveType.SQUARE, 620.0, 185.0, 0.065, 0.20)
		_add_voice(WaveType.RETRO_NOISE, 2600.0, 520.0, 0.045, 0.14)
	else:
		var boost: float = 1.0 + float(mini(bounce_num, 4)) * 0.18
		_add_voice(WaveType.PULSE_12, 740.0 * boost, 1180.0 * boost, 0.075, 0.18)

func play_laser_beam(reflections: int = 1) -> void:
	var hi: float = 1320.0 + float(mini(reflections, 4)) * 180.0
	_add_voice(WaveType.PULSE_12, hi, 310.0, 0.14, 0.24)
	_add_voice(WaveType.BELL, 880.0, hi, 0.12, 0.18)

func play_hook_launch() -> void:
	_add_voice(WaveType.SQUARE, 260.0, 780.0, 0.11, 0.22)
	_add_voice(WaveType.RETRO_NOISE, 2400.0, 920.0, 0.07, 0.14)

func play_hook_latch() -> void:
	_add_voice(WaveType.BELL, 540.0, 820.0, 0.14, 0.26)
	_add_voice(WaveType.SINE, 160.0, 62.0, 0.12, 0.26)

func play_molotov_throw() -> void:
	_add_voice(WaveType.TRIANGLE, 280.0, 560.0, 0.11, 0.20)
	_add_voice(WaveType.RETRO_NOISE, 1500.0, 600.0, 0.06, 0.10)

func play_molotov_shatter() -> void:
	_add_voice(WaveType.RETRO_NOISE, 3400.0, 380.0, 0.22, 0.26)
	_add_voice(WaveType.BELL, 1240.0, 620.0, 0.12, 0.20)
	_add_voice(WaveType.SINE, 145.0, 44.0, 0.20, 0.26)

func play_fire_sizzle() -> void:
	_add_voice(WaveType.RETRO_NOISE, 1900.0, 740.0, 0.07, 0.09)

func play_menu_move() -> void:
	_add_voice(WaveType.PULSE_25, 523.25, 659.25, 0.055, 0.16)

func play_menu_confirm() -> void:
	_add_voice(WaveType.PULSE_25, 587.33, 1174.66, 0.20, 0.24)
	_add_voice(WaveType.BELL, 880.0, 1318.51, 0.22, 0.20)

func spawn_decal(world_pos: Vector2, scorch: bool = true, tint: Color = Color.WHITE) -> void:
	if not is_instance_valid(_decal_root):
		return
	while _decal_root.get_child_count() >= MAX_DECALS:
		var oldest: Node = _decal_root.get_child(0)
		_decal_root.remove_child(oldest)
		oldest.queue_free()

	var spr: Sprite2D = Sprite2D.new()
	spr.texture = PixelArt.get_decal_tex(scorch)
	spr.global_position = world_pos.round()
	spr.modulate = tint
	spr.rotation = float(randi_range(0, 3)) * (PI * 0.5)
	_decal_root.add_child(spr)

func spawn_burst(world_pos: Vector2, color: Color, amount: int = 16, speed_mult: float = 1.0, tex_kind: String = "chunk") -> void:
	if not is_instance_valid(_effects_root):
		return
	var particles: GPUParticles2D = GPUParticles2D.new()
	particles.global_position = world_pos.round()
	particles.amount = maxi(4, amount)
	particles.lifetime = 0.40
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.texture = PixelArt.get_particle_tex(tex_kind)
	particles.material = _additive_material

	var mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 6.0
	mat.direction = Vector3.ZERO
	mat.spread = 180.0
	mat.initial_velocity_min = 95.0 * speed_mult
	mat.initial_velocity_max = 285.0 * speed_mult
	mat.gravity = Vector3.ZERO
	mat.damping_min = 200.0
	mat.damping_max = 320.0
	mat.scale_min = 0.65
	mat.scale_max = 1.25
	mat.color = color
	mat.color_ramp = _particle_ramp
	particles.process_material = mat

	_effects_root.add_child(particles)
	particles.emitting = true
	get_tree().create_timer(0.62, true, false, true).timeout.connect(
		func() -> void:
			if is_instance_valid(particles):
				particles.queue_free()
	)

func spawn_shockwave(world_pos: Vector2, max_radius: float, color: Color, duration: float = 0.28, width: float = 4.0) -> void:
	if not is_instance_valid(_effects_root):
		return
	var ring: ShockwaveRing = ShockwaveRing.new()
	ring.global_position = world_pos.round()
	ring.max_radius = max_radius
	ring.ring_color = color
	ring.duration = duration
	ring.base_width = width
	_effects_root.add_child(ring)

func spawn_floating_text(world_pos: Vector2, message: String, color: Color, font_size: int = 16) -> void:
	if not is_instance_valid(_effects_root):
		return
	var label: Label = Label.new()
	label.text = message
	label.custom_minimum_size = Vector2(240.0, 32.0)
	label.position = (world_pos - Vector2(120.0, 22.0)).round()
	label.pivot_offset = Vector2(120.0, 16.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.z_index = 30
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.07, 0.98))
	label.add_theme_constant_override("outline_size", 5)
	_effects_root.add_child(label)

	label.scale = Vector2(0.55, 0.55)
	var tw: Tween = label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "position:y", label.position.y - 38.0, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.58).set_delay(0.18)
	tw.chain().tween_callback(label.queue_free)
