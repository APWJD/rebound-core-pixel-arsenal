extends Node

const MIX_RATE: float = 16000.0
const BUFFER_LENGTH: float = 0.075
const WEB_BUFFER_LENGTH: float = 0.105
const MAX_VOICES: int = 10
const MAX_DECALS: int = 48
const MAX_ACTIVE_EFFECT_NODES: int = 28
const BURST_POOL_SIZE: int = 20
const DEFAULT_CAMERA_ZOOM: float = 1.50
const BASE_TIME_SCALE: float = 0.90
const SHAKE_SCALE: float = 0.35
const MAX_SHAKE_PX: float = 4.5
const BIOME_BPMS: Array[float] = [136.0, 144.0, 128.0, 146.0, 154.0, 150.0, 152.0, 140.0, 156.0, 148.0, 134.0, 142.0, 158.0]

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
	var active: bool = false
	var wave: int = WaveType.SQUARE
	var freq_start: float = 440.0
	var freq_end: float = 440.0
	var duration: float = 0.15
	var inv_duration: float = 6.6667
	var elapsed: float = 0.0
	var volume: float = 0.24
	var phase: float = 0.0
	var phase_secondary: float = 0.0
	var noise_hold: int = 0
	var noise_val: float = 0.0

class ShockwaveRing extends Node2D:
	static var _shared_mat: CanvasItemMaterial = null
	var max_radius: float = 64.0
	var ring_color: Color = Color(0.2, 0.9, 1.0, 1.0)
	var duration: float = 0.28
	var base_width: float = 4.0
	var _elapsed: float = 0.0

	func _ready() -> void:
		if _shared_mat == null:
			_shared_mat = CanvasItemMaterial.new()
			_shared_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = _shared_mat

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
	],
	# 7: Venom Bio-Lab — Bubbling Mutant Acid Funk (F Minor)
	[
		349.23, 0.0, 415.30, 466.16, 523.25, 466.16, 415.30, 0.0,
		349.23, 523.25, 0.0, 554.37, 523.25, 466.16, 415.30, 392.00,
		349.23, 0.0, 698.46, 622.25, 523.25, 0.0, 466.16, 415.30,
		554.37, 523.25, 466.16, 415.30, 392.00, 0.0, 349.23, 0.0
	],
	# 8: Chrono Clockwork — Ticking Crimson Toccata (D Harmonic Minor)
	[
		587.33, 880.00, 698.46, 880.00, 659.25, 880.00, 554.37, 880.00,
		587.33, 932.33, 880.00, 698.46, 659.25, 554.37, 587.33, 0.0,
		1174.66, 880.00, 932.33, 698.46, 880.00, 659.25, 698.46, 554.37,
		587.33, 698.46, 880.00, 1108.73, 1174.66, 0.0, 880.00, 0.0
	],
	# 9: Solar Citadel — Blazing Desert Phrygian Dominant (A Phrygian Dominant)
	[
		440.00, 466.16, 554.37, 587.33, 659.25, 0.0, 587.33, 554.37,
		466.16, 554.37, 587.33, 466.16, 440.00, 0.0, 392.00, 440.00,
		659.25, 0.0, 698.46, 659.25, 880.00, 783.99, 698.46, 659.25,
		587.33, 554.37, 466.16, 554.37, 440.00, 0.0, 440.00, 0.0
	],
	# 10: Mirror Labyrinth — Prismatic Arpeggio Fugue (E Minor)
	[
		659.25, 783.99, 987.77, 1318.51, 1174.66, 987.77, 783.99, 659.25,
		587.33, 739.99, 987.77, 1174.66, 987.77, 783.99, 659.25, 0.0,
		659.25, 987.77, 1318.51, 1479.98, 1318.51, 1174.66, 987.77, 783.99,
		739.99, 880.00, 987.77, 739.99, 659.25, 0.0, 659.25, 0.0
	],
	# 11: Abyssal Trench — DeepSonar Bioluminescent Wave (C Dorian)
	[
		523.25, 0.0, 622.25, 783.99, 880.00, 783.99, 622.25, 0.0,
		466.16, 0.0, 587.33, 698.46, 783.99, 0.0, 622.25, 523.25,
		1046.50, 0.0, 932.33, 880.00, 783.99, 698.46, 622.25, 587.33,
		523.25, 622.25, 783.99, 622.25, 523.25, 0.0, 392.00, 0.0
	],
	# 12: Astral Nexus — Cosmic Finale Overdrive (C# Minor)
	[
		554.37, 659.25, 830.61, 1108.73, 1046.50, 830.61, 739.99, 659.25,
		554.37, 739.99, 830.61, 1108.73, 1318.51, 1108.73, 987.77, 830.61,
		659.25, 830.61, 1108.73, 1479.98, 1318.51, 1108.73, 987.77, 830.61,
		739.99, 830.61, 987.77, 1046.50, 1108.73, 830.61, 554.37, 0.0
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
	],
	# 7: Venom Bio-Lab
	[
		87.31, 174.61, 87.31, 0.0, 103.83, 87.31, 116.54, 130.81,
		87.31, 174.61, 138.59, 130.81, 116.54, 103.83, 98.00, 87.31,
		87.31, 174.61, 87.31, 0.0, 130.81, 116.54, 103.83, 87.31,
		138.59, 130.81, 116.54, 103.83, 98.00, 130.81, 87.31, 0.0
	],
	# 8: Chrono Clockwork
	[
		146.83, 293.66, 146.83, 293.66, 138.59, 277.18, 138.59, 277.18,
		116.54, 233.08, 110.00, 220.00, 146.83, 220.00, 146.83, 110.00,
		146.83, 293.66, 174.61, 349.23, 164.81, 329.63, 138.59, 277.18,
		116.54, 233.08, 138.59, 277.18, 146.83, 293.66, 146.83, 0.0
	],
	# 9: Solar Citadel
	[
		110.00, 110.00, 220.00, 110.00, 116.54, 116.54, 233.08, 116.54,
		110.00, 110.00, 146.83, 138.59, 110.00, 98.00, 110.00, 110.00,
		110.00, 220.00, 174.61, 164.81, 146.81, 138.59, 116.54, 110.00,
		116.54, 138.59, 146.83, 116.54, 110.00, 82.41, 110.00, 110.00
	],
	# 10: Mirror Labyrinth
	[
		164.81, 0.0, 329.63, 246.94, 196.00, 0.0, 293.66, 246.94,
		146.83, 0.0, 293.66, 220.00, 185.00, 0.0, 246.94, 196.00,
		164.81, 0.0, 329.63, 293.66, 246.94, 0.0, 293.66, 246.94,
		196.00, 185.00, 164.81, 146.83, 123.47, 146.83, 164.81, 0.0
	],
	# 11: Abyssal Trench
	[
		130.81, 130.81, 196.00, 155.56, 130.81, 0.0, 220.00, 196.00,
		116.54, 116.54, 174.61, 146.83, 130.81, 98.00, 130.81, 0.0,
		130.81, 261.63, 233.08, 220.00, 196.00, 174.61, 155.56, 146.83,
		130.81, 155.56, 196.00, 155.56, 130.81, 98.00, 130.81, 98.00
	],
	# 12: Astral Nexus
	[
		138.59, 277.18, 138.59, 277.18, 130.81, 261.63, 123.47, 246.94,
		110.00, 220.00, 110.00, 220.00, 123.47, 246.94, 138.59, 277.18,
		164.81, 329.63, 164.81, 329.63, 146.83, 293.66, 138.59, 277.18,
		123.47, 246.94, 130.81, 261.63, 138.59, 277.18, 207.65, 138.59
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
	[1, 3, 2, 1, 1, 3, 2, 3, 1, 1, 2, 3, 1, 2, 1, 2, 1, 3, 2, 1, 1, 3, 2, 3, 1, 2, 2, 1, 2, 2, 1, 2],
	# 7: Bio-Acid Syncopated Groove
	[1, 3, 0, 2, 1, 0, 2, 3, 1, 3, 2, 0, 1, 2, 3, 2, 1, 3, 0, 2, 1, 0, 2, 3, 1, 2, 1, 3, 2, 1, 2, 2],
	# 8: Clockwork Ticking Double-Time
	[1, 3, 3, 3, 2, 3, 3, 3, 1, 3, 1, 3, 2, 3, 3, 2, 1, 3, 3, 3, 2, 3, 3, 3, 1, 2, 3, 1, 2, 3, 2, 2],
	# 9: Solar Tribal Driving Pulse
	[1, 1, 3, 2, 1, 3, 2, 1, 1, 1, 3, 2, 1, 2, 1, 2, 1, 1, 3, 2, 1, 3, 2, 1, 1, 2, 2, 1, 2, 1, 2, 2],
	# 10: Crystal Hall Shimmer Beat
	[1, 0, 3, 2, 0, 3, 1, 3, 1, 0, 3, 2, 3, 0, 2, 3, 1, 0, 3, 2, 0, 3, 1, 3, 1, 3, 2, 0, 1, 3, 2, 2],
	# 11: Deep Trench Rolling Sub-Beat
	[1, 0, 1, 3, 2, 0, 3, 1, 1, 0, 1, 3, 2, 3, 1, 2, 1, 0, 1, 3, 2, 0, 3, 1, 1, 2, 0, 1, 2, 2, 1, 2],
	# 12: Astral Nexus Finale Overdrive
	[1, 3, 2, 3, 1, 1, 2, 3, 1, 3, 2, 1, 1, 2, 2, 3, 1, 3, 2, 3, 1, 1, 2, 3, 1, 2, 1, 2, 2, 2, 1, 2]
]

var music_enabled: bool = true
var boss_music_mode: bool = false
var current_biome: int = 0
var current_boss_id: int = 6
var infinite_wave_tempo_boost: float = 0.0
var base_camera_zoom: float = DEFAULT_CAMERA_ZOOM

var _audio_player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _voice_pool: Array[SynthVoice] = []
var _active_voice_count: int = 0
var _voice_steal_cursor: int = 0
var _mix_buffer: PackedVector2Array = PackedVector2Array()
var _sfx_next_sec: Dictionary = {}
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
var _burst_pool_root: Node2D = null
var _burst_pool: Array[CPUParticles2D] = []
var _burst_timers: PackedFloat32Array = PackedFloat32Array()
var _burst_cursor: int = 0
var _bursts_this_frame: int = 0
var _shockwaves_this_frame: int = 0
var _labels_this_frame: int = 0
var _active_floating_labels: int = 0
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
var _hitstop_cooldown_until: float = 0.0
var _last_real_sec: float = 0.0
var _footstep_cooldown: float = 0.0

var _additive_material: CanvasItemMaterial = null
var _particle_gradient: Gradient = null
var _is_web: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = BASE_TIME_SCALE
	_is_web = OS.has_feature("web")
	_noise_rng.randomize()
	_last_real_sec = Time.get_ticks_usec() / 1000000.0
	_voice_pool.resize(MAX_VOICES)
	for i: int in range(MAX_VOICES):
		_voice_pool[i] = SynthVoice.new()
	_burst_timers.resize(BURST_POOL_SIZE)
	_burst_timers.fill(0.0)
	_ensure_input_map()
	_setup_shared_fx_resources()
	_setup_audio_generator()

func _exit_tree() -> void:
	_playback = null
	if is_instance_valid(_audio_player):
		_audio_player.stop()

func _input(event: InputEvent) -> void:
	if not _is_web or _audio_player == null:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo):
		if not _audio_player.playing or _playback == null:
			_audio_player.play()
			_playback = _audio_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _setup_shared_fx_resources() -> void:
	_additive_material = CanvasItemMaterial.new()
	_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_particle_gradient = Gradient.new()
	_particle_gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	_particle_gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))

func _setup_audio_generator() -> void:
	_audio_player = AudioStreamPlayer.new()
	_audio_player.name = "ProceduralSynthPlayer"
	_audio_player.volume_db = -3.5
	_audio_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	var generator: AudioStreamGenerator = AudioStreamGenerator.new()
	generator.mix_rate = MIX_RATE
	generator.buffer_length = WEB_BUFFER_LENGTH if _is_web else BUFFER_LENGTH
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
	_bind_keys_if_missing("supplement_core", [KEY_R, KEY_H, KEY_V])
	_bind_keys_if_missing("toggle_music", [KEY_M])
	_bind_keys_if_missing("toggle_crt", [KEY_F1])
	_bind_keys_if_missing("restart", [KEY_T])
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
	_ensure_burst_pool()
	reset_effects()

func _ensure_burst_pool() -> void:
	if not is_instance_valid(_effects_root):
		return
	var arena_parent: Node = _effects_root.get_parent()
	if arena_parent == null:
		return
	if not is_instance_valid(_burst_pool_root) or _burst_pool_root.get_parent() != arena_parent:
		_burst_pool_root = Node2D.new()
		_burst_pool_root.name = "PooledBurstContainer"
		_burst_pool_root.z_index = 14
		_burst_pool_root.process_mode = Node.PROCESS_MODE_PAUSABLE
		arena_parent.add_child(_burst_pool_root)
		_burst_pool.clear()
		for i: int in range(BURST_POOL_SIZE):
			var p: CPUParticles2D = CPUParticles2D.new()
			p.one_shot = true
			p.explosiveness = 0.94
			p.lifetime = 0.36
			p.material = _additive_material
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 6.0
			p.direction = Vector2.ZERO
			p.spread = 180.0
			p.gravity = Vector2.ZERO
			p.damping_min = 210.0
			p.damping_max = 320.0
			p.scale_amount_min = 0.65
			p.scale_amount_max = 1.22
			p.color_ramp = _particle_gradient
			p.emitting = false
			p.visible = false
			_burst_pool_root.add_child(p)
			_burst_pool.append(p)
			_burst_timers[i] = 0.0

func reset_effects() -> void:
	_hitstop_active = false
	_hitstop_cooldown_until = 0.0
	Engine.time_scale = BASE_TIME_SCALE
	_trauma = 0.0
	_zoom_kick = 0.0
	_flash_weight = 0.0
	_active_floating_labels = 0
	boss_music_mode = false
	_base_tint = Color(0.95, 0.97, 1.0, 1.0)
	for i: int in range(_burst_pool.size()):
		var p: CPUParticles2D = _burst_pool[i]
		if is_instance_valid(p):
			p.emitting = false
			p.visible = false
		_burst_timers[i] = 0.0
	if is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO
		_camera.zoom = Vector2(base_camera_zoom, base_camera_zoom)
	if is_instance_valid(_world_modulate):
		_world_modulate.color = _base_tint

func set_base_tint(tint: Color) -> void:
	_base_tint = tint

func hit_stop(duration: float, scale_factor: float = 0.18) -> void:
	if get_tree().paused:
		return
	var now_sec: float = Time.get_ticks_usec() / 1000000.0
	var is_major: bool = duration >= 0.06
	if not is_major and now_sec < _hitstop_cooldown_until:
		return
	var capped_dur: float = minf(duration, 0.055 if is_major else 0.024)
	_hitstop_cooldown_until = now_sec + (0.22 if is_major else 0.32)
	var target_end: float = now_sec + capped_dur
	if not _hitstop_active or target_end > _hitstop_end_sec:
		_hitstop_end_sec = target_end
	_hitstop_active = true
	Engine.time_scale = clampf(maxf(scale_factor, 0.18), 0.12, BASE_TIME_SCALE)

func add_shake(trauma_amount: float, zoom_kick: float = 0.0, flash_color: Color = Color(1.0, 1.0, 1.0, 0.0)) -> void:
	var scaled_trauma: float = trauma_amount * SHAKE_SCALE
	_trauma = clampf(maxf(_trauma, scaled_trauma) + scaled_trauma * 0.20, 0.0, 0.65)
	if zoom_kick > 0.0:
		_zoom_kick = clampf(maxf(_zoom_kick, zoom_kick * 0.32), 0.0, 0.022)
	if flash_color.a > 0.01:
		_flash_tint = Color(flash_color.r, flash_color.g, flash_color.b, 1.0)
		_flash_weight = clampf(maxf(_flash_weight, flash_color.a * 0.55), 0.0, 0.30)

func _process(_delta: float) -> void:
	var now_sec: float = Time.get_ticks_usec() / 1000000.0
	var real_dt: float = clampf(now_sec - _last_real_sec, 0.0, 0.05)
	_last_real_sec = now_sec
	_footstep_cooldown = maxf(0.0, _footstep_cooldown - real_dt)
	_bursts_this_frame = 0
	_shockwaves_this_frame = 0
	_labels_this_frame = 0

	if _hitstop_active and now_sec >= _hitstop_end_sec:
		_hitstop_active = false
		if not get_tree().paused:
			Engine.time_scale = BASE_TIME_SCALE

	if not get_tree().paused and _burst_pool.size() == BURST_POOL_SIZE:
		for b_i: int in range(BURST_POOL_SIZE):
			var rem: float = _burst_timers[b_i]
			if rem > 0.0:
				rem -= real_dt
				if rem <= 0.0:
					_burst_timers[b_i] = 0.0
					var bp: CPUParticles2D = _burst_pool[b_i]
					if is_instance_valid(bp):
						bp.emitting = false
						bp.visible = false
				else:
					_burst_timers[b_i] = rem

	_update_camera_and_tint(real_dt)
	_fill_audio_buffer()

func _update_camera_and_tint(real_dt: float) -> void:
	_shake_time += real_dt * 32.0
	_trauma = move_toward(_trauma, 0.0, 2.75 * real_dt)
	_zoom_kick = move_toward(_zoom_kick, 0.0, 0.38 * real_dt)
	_flash_weight = move_toward(_flash_weight, 0.0, 4.2 * real_dt)

	if is_instance_valid(_camera):
		if _trauma > 0.002:
			var intensity: float = _trauma * _trauma * MAX_SHAKE_PX
			var ox: float = sin(_shake_time * 1.7) * cos(_shake_time * 0.9) * intensity
			var oy: float = cos(_shake_time * 2.1) * sin(_shake_time * 1.3) * intensity
			_camera.offset = Vector2(ox, oy)
		else:
			_camera.offset = Vector2.ZERO
		var z: float = base_camera_zoom + _zoom_kick
		_camera.zoom = Vector2(z, z)

	if is_instance_valid(_world_modulate):
		_world_modulate.color = _base_tint.lerp(_flash_tint, _flash_weight)

func _get_boss_transpose() -> float:
	if not boss_music_mode:
		return 1.0
	match current_boss_id:
		22:
			return 1.0000
		16:
			return 0.8909
		18:
			return 1.1225
		19:
			return 1.1892
		17:
			return 1.2599
		20:
			return 0.9439
		21:
			return 1.3348
		23:
			return 1.4983
		24:
			return 0.8409
		25:
			return 1.4142
		26:
			return 1.0595
		_:
			return 1.0595

func _fill_audio_buffer() -> void:
	if _audio_player == null:
		return
	if not _audio_player.playing:
		_audio_player.play()
		_playback = _audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _playback == null:
		return

	var max_push: int = 960 if _is_web else 640
	var frames_available: int = mini(_playback.get_frames_available(), max_push)
	if frames_available <= 0:
		return

	if _mix_buffer.size() != frames_available:
		_mix_buffer.resize(frames_available)

	if _active_voice_count <= 0 and not music_enabled:
		_mix_buffer.fill(Vector2.ZERO)
		_playback.push_buffer(_mix_buffer)
		return

	var inv_rate: float = 1.0 / MIX_RATE
	var is_paused: bool = get_tree().paused
	var music_gain: float = 0.15 * (0.38 if is_paused else 1.0)
	var b_idx: int = clampi(current_biome, 0, 12)
	var bpm: float = BIOME_BPMS[b_idx] + clampf(infinite_wave_tempo_boost, 0.0, 22.0)
	if boss_music_mode:
		bpm = (168.0 if current_boss_id == 23 else 160.0) + clampf(infinite_wave_tempo_boost * 0.5, 0.0, 16.0)
	bpm *= BASE_TIME_SCALE
	var step_len: float = 15.0 / bpm
	var inv_step_len: float = 1.0 / step_len
	var boss_transpose: float = _get_boss_transpose()

	var melody_arr: Array = BOSS_MELODY if boss_music_mode else LEVEL_MELODIES[b_idx]
	var bass_arr: Array = BOSS_BASSLINE if boss_music_mode else LEVEL_BASSLINES[b_idx]
	var drum_arr: Array = LEVEL_DRUMS[6] if boss_music_mode else LEVEL_DRUMS[b_idx]

	var lead_fm: bool = (not boss_music_mode) and (b_idx == 2 or b_idx == 5 or b_idx == 10 or b_idx == 11)
	var lead_duty: float = 0.18 if boss_music_mode else (0.5 if (b_idx == 1 or b_idx == 4 or b_idx == 7 or b_idx == 9) else (0.125 if (b_idx == 3 or b_idx == 6 or b_idx == 8 or b_idx == 12) else 0.25))
	var bass_hybrid: bool = boss_music_mode or b_idx == 1 or b_idx == 6 or b_idx == 9 or b_idx == 12
	var bass_sine: bool = (not boss_music_mode) and (b_idx == 2 or b_idx == 11)
	var arp_sine: bool = b_idx == 2 or b_idx == 10 or b_idx == 11
	var third_ratio: float = 1.1892 if (boss_music_mode or b_idx in [1, 3, 6, 7, 8, 10, 11, 12]) else 1.2599
	var fifth_ratio: float = 1.4142 if boss_music_mode else 1.4983

	var lead_f: float = float(melody_arr[_music_step]) * boss_transpose
	var lead_inc: float = lead_f * inv_rate
	var bass_f: float = float(bass_arr[_music_step]) * boss_transpose
	var bass_inc: float = bass_f * inv_rate
	var arp_root_inc: float = maxf(bass_f * 2.0, 196.0) * inv_rate
	var drum_id: int = int(drum_arr[_music_step])

	for i: int in range(frames_available):
		var mix_sample: float = 0.0
		if music_enabled:
			_music_step_elapsed += inv_rate
			if _music_step_elapsed >= step_len:
				_music_step_elapsed -= step_len
				_music_step = (_music_step + 1) & 31
				lead_f = float(melody_arr[_music_step]) * boss_transpose
				lead_inc = lead_f * inv_rate
				bass_f = float(bass_arr[_music_step]) * boss_transpose
				bass_inc = bass_f * inv_rate
				arp_root_inc = maxf(bass_f * 2.0, 196.0) * inv_rate
				drum_id = int(drum_arr[_music_step])

			var step_t: float = _music_step_elapsed * inv_step_len
			var mus_mix: float = 0.0

			if lead_f > 1.0:
				_lead_phase += lead_inc
				if _lead_phase >= 1.0:
					_lead_phase -= float(int(_lead_phase))
				var lead_wave: float = 0.0
				if lead_fm:
					_lead_mod_phase += lead_inc * 2.0
					if _lead_mod_phase >= 1.0:
						_lead_mod_phase -= float(int(_lead_mod_phase))
					lead_wave = sin(_lead_phase * TAU) * 0.68 + sin(_lead_mod_phase * TAU) * 0.32
				else:
					lead_wave = 1.0 if _lead_phase < lead_duty else -1.0
				mus_mix += lead_wave * ((1.0 - step_t * 0.68) * 0.29)

			if bass_f > 1.0:
				_bass_phase += bass_inc
				if _bass_phase >= 1.0:
					_bass_phase -= float(int(_bass_phase))
				var bass_wave: float = 0.0
				if bass_hybrid:
					bass_wave = (0.55 if _bass_phase < 0.5 else -0.55) + (1.0 - 4.0 * absf(_bass_phase - 0.5)) * 0.45
				elif bass_sine:
					bass_wave = sin(_bass_phase * TAU)
				else:
					bass_wave = 1.0 - 4.0 * absf(_bass_phase - 0.5)
				mus_mix += bass_wave * ((1.0 - step_t * 0.52) * 0.40)

			var arp_sub: int = int(step_t * 3.0)
			var arp_mult: float = 1.0 if arp_sub == 0 else (third_ratio if arp_sub == 1 else fifth_ratio)
			_arp_phase += arp_root_inc * arp_mult
			if _arp_phase >= 1.0:
				_arp_phase -= float(int(_arp_phase))
			var arp_wave: float = sin(_arp_phase * TAU) if arp_sine else (1.0 if _arp_phase < 0.125 else -1.0)
			mus_mix += arp_wave * 0.13 * (1.0 - step_t * 0.48)

			if drum_id == 1 and step_t < 0.45:
				var kt: float = step_t * 2.2222
				var kick_f: float = 142.0 - 102.0 * kt
				mus_mix += sin(step_t * kick_f * (TAU * 0.15)) * (1.0 - kt) * 0.42
			elif drum_id == 2 and step_t < 0.55:
				_drum_hold -= 1
				if _drum_hold <= 0:
					_drum_hold = 4
					_drum_val = _noise_rng.randf_range(-1.0, 1.0)
				mus_mix += _drum_val * (1.0 - step_t * 1.8182) * 0.27
			elif drum_id == 3 and step_t < 0.18:
				_drum_hold -= 1
				if _drum_hold <= 0:
					_drum_hold = 2
					_drum_val = _noise_rng.randf_range(-1.0, 1.0)
				mus_mix += _drum_val * (1.0 - step_t * 5.5556) * 0.12

			mix_sample = mus_mix * music_gain

		if _active_voice_count > 0:
			var active_now: int = 0
			for v_idx: int in range(MAX_VOICES):
				var voice: SynthVoice = _voice_pool[v_idx]
				if not voice.active:
					continue
				voice.elapsed += inv_rate
				if voice.elapsed >= voice.duration:
					voice.active = false
					continue
				active_now += 1
				var progress: float = voice.elapsed * voice.inv_duration
				var attack: float = minf(voice.elapsed * 333.33, 1.0)
				var omt: float = 1.0 - progress
				var env: float = attack * omt * omt * voice.volume
				var freq: float = voice.freq_start + (voice.freq_end - voice.freq_start) * progress
				voice.phase += freq * inv_rate
				if voice.phase >= 1.0:
					voice.phase -= float(int(voice.phase))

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
						voice.phase_secondary += (freq * 2.41) * inv_rate
						if voice.phase_secondary >= 1.0:
							voice.phase_secondary -= float(int(voice.phase_secondary))
						raw = sin(voice.phase * TAU) * 0.68 + sin(voice.phase_secondary * TAU) * 0.32

				mix_sample += raw * env
			_active_voice_count = active_now

		var clamped: float = clampf(mix_sample, -0.94, 0.94)
		_mix_buffer[i] = Vector2(clamped, clamped)

	_playback.push_buffer(_mix_buffer)

func _can_play_sfx(key: StringName, min_interval: float) -> bool:
	var now_s: float = Time.get_ticks_usec() / 1000000.0
	var next_ok: float = float(_sfx_next_sec.get(key, 0.0))
	if now_s < next_ok:
		return false
	_sfx_next_sec[key] = now_s + min_interval
	return true

func _add_voice(wave: int, freq_start: float, freq_end: float, duration: float, volume: float) -> void:
	if _voice_pool.is_empty():
		return
	var chosen: SynthVoice = null
	for i: int in range(MAX_VOICES):
		var cand: SynthVoice = _voice_pool[i]
		if not cand.active:
			chosen = cand
			_active_voice_count += 1
			break
	if chosen == null:
		chosen = _voice_pool[_voice_steal_cursor]
		_voice_steal_cursor = (_voice_steal_cursor + 1) % MAX_VOICES
	chosen.active = true
	chosen.wave = wave
	chosen.freq_start = freq_start
	chosen.freq_end = freq_end
	chosen.duration = maxf(duration, 0.005)
	chosen.inv_duration = 1.0 / chosen.duration
	chosen.elapsed = 0.0
	chosen.volume = volume
	chosen.phase = 0.0
	chosen.phase_secondary = 0.0
	chosen.noise_hold = 0
	chosen.noise_val = 0.0

const BOUNCE_SCALE_NOTES: Array[float] = [523.25, 587.33, 659.25, 783.99, 987.77, 1174.66, 1318.51, 1567.98]

func play_bounce(tier: int, is_bumper: bool = false) -> void:
	if is_bumper:
		if not _can_play_sfx(&"bumper", 0.045):
			return
	else:
		if not _can_play_sfx(&"bounce", 0.038):
			return
	var idx: int = clampi(tier - 1, 0, BOUNCE_SCALE_NOTES.size() - 1)
	var base_freq: float = BOUNCE_SCALE_NOTES[idx]
	_add_voice(WaveType.PULSE_25, base_freq * 0.85, base_freq * 1.28, 0.09, 0.23)
	if is_bumper:
		_add_voice(WaveType.BELL, base_freq * 1.5, base_freq * 1.54, 0.20, 0.23)

func play_repulse() -> void:
	if not _can_play_sfx(&"repulse", 0.040):
		return
	_add_voice(WaveType.PULSE_25, 480.0, 145.0, 0.085, 0.23)
	_add_voice(WaveType.RETRO_NOISE, 2200.0, 650.0, 0.050, 0.13)

func play_parry(combo: int = 1) -> void:
	if not _can_play_sfx(&"parry", 0.034):
		return
	var pitch_boost: float = 1.0 + minf(float(combo - 1) * 0.08, 0.50)
	_add_voice(WaveType.BELL, 880.0 * pitch_boost, 1320.0 * pitch_boost, 0.22, 0.28)
	_add_voice(WaveType.PULSE_12, 1174.66 * pitch_boost, 1760.0 * pitch_boost, 0.14, 0.17)

func play_dash(is_wall_rebound: bool = false) -> void:
	if not _can_play_sfx(&"dash", 0.040):
		return
	if is_wall_rebound:
		_add_voice(WaveType.PULSE_25, 195.0, 620.0, 0.16, 0.25)
		_add_voice(WaveType.SINE, 130.0, 52.0, 0.13, 0.26)
	else:
		_add_voice(WaveType.RETRO_NOISE, 1800.0, 420.0, 0.08, 0.14)
		_add_voice(WaveType.TRIANGLE, 320.0, 160.0, 0.085, 0.19)

func play_kinetic_nova() -> void:
	_add_voice(WaveType.SINE, 180.0, 36.0, 0.36, 0.32)
	_add_voice(WaveType.PULSE_25, 293.66, 1174.66, 0.32, 0.24)
	_add_voice(WaveType.BELL, 880.0, 1760.0, 0.34, 0.22)

# Distinct signature attack SFX for every enemy & boss archetype (0..23)
func play_enemy_attack_sfx(archetype_id: int) -> void:
	var is_boss_sfx: bool = archetype_id in [6, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26]
	if not _can_play_sfx(&"boss_atk" if is_boss_sfx else &"enemy_atk", 0.055 if is_boss_sfx else 0.065):
		return
	match archetype_id:
		0: # Drone — crisp plasma pew
			_add_voice(WaveType.PULSE_25, 720.0, 220.0, 0.08, 0.16)
		1: # Rusher — turbo thruster rev
			_add_voice(WaveType.SQUARE, 180.0, 540.0, 0.12, 0.18)
		2: # Bastion — heavy triple cannon thump
			_add_voice(WaveType.SQUARE, 165.0, 62.0, 0.14, 0.22)
		3: # Splitter — bubbling bio-chirp
			_add_voice(WaveType.TRIANGLE, 360.0, 790.0, 0.10, 0.18)
		4: # Weaver — rail sniper crack
			_add_voice(WaveType.PULSE_12, 1380.0, 260.0, 0.11, 0.19)
		5: # Mite — high insectoid skitter
			_add_voice(WaveType.PULSE_12, 980.0, 1460.0, 0.06, 0.13)
		7: # Cinder Bomber — fiery mortar whoomp
			_add_voice(WaveType.SINE, 220.0, 56.0, 0.16, 0.22)
		8: # Sawblade — metallic buzzsaw grind
			_add_voice(WaveType.SQUARE, 880.0, 620.0, 0.10, 0.17)
		9: # Frost Lich — crystalline ice chime
			_add_voice(WaveType.BELL, 1174.66, 1760.0, 0.14, 0.19)
		10: # Prism Turret — rotary harmonic chord
			_add_voice(WaveType.BELL, 659.25, 987.77, 0.12, 0.18)
		11: # Void Stalker — phantom phase slash
			_add_voice(WaveType.SINE, 540.0, 130.0, 0.14, 0.19)
		12: # Storm Caller — electric Tesla zap
			_add_voice(WaveType.PULSE_12, 1620.0, 390.0, 0.10, 0.19)
		13: # Mana Leech — eerie siphon hum
			_add_voice(WaveType.BELL, 510.0, 290.0, 0.14, 0.18)
		14: # Mirror Knight — resonant shield lance
			_add_voice(WaveType.BELL, 784.0, 1174.66, 0.13, 0.20)
		15: # Grav Weaver — deep sub-gravity pulse
			_add_voice(WaveType.SINE, 125.0, 42.0, 0.18, 0.24)
		16: # Vulcan Boss — volcanic forge roar
			_add_voice(WaveType.SQUARE, 130.0, 48.0, 0.24, 0.26)
			_add_voice(WaveType.RETRO_NOISE, 1200.0, 180.0, 0.18, 0.20)
		18: # Cryo Boss — glacial blizzard toll
			_add_voice(WaveType.BELL, 880.0, 1567.98, 0.24, 0.25)
			_add_voice(WaveType.TRIANGLE, 220.0, 110.0, 0.20, 0.20)
		19: # Volt Boss — reactor arc discharge
			_add_voice(WaveType.PULSE_12, 1760.0, 220.0, 0.20, 0.24)
			_add_voice(WaveType.RETRO_NOISE, 3800.0, 440.0, 0.14, 0.18)
		17: # Seraph Omega — celestial choir blast
			_add_voice(WaveType.BELL, 587.33, 1174.66, 0.24, 0.25)
			_add_voice(WaveType.PULSE_25, 880.0, 440.0, 0.20, 0.20)
		20: # Chrono Reaper — screaming crimson scythe rip
			_add_voice(WaveType.PULSE_12, 1240.0, 185.0, 0.22, 0.25)
			_add_voice(WaveType.BELL, 932.33, 466.16, 0.20, 0.22)
		21: # Archon Eclipse — cosmic singularity resonance
			_add_voice(WaveType.SINE, 160.0, 36.0, 0.26, 0.28)
			_add_voice(WaveType.BELL, 739.99, 1479.98, 0.24, 0.23)
		22: # Cyber Sentinel — neon pinball synth chord
			_add_voice(WaveType.PULSE_12, 880.0, 1760.0, 0.18, 0.23)
			_add_voice(WaveType.SQUARE, 293.66, 146.83, 0.18, 0.22)
		23: # Oblivion Sovereign — cosmic seraphic omniscient chord
			_add_voice(WaveType.BELL, 1174.66, 2349.32, 0.30, 0.26)
			_add_voice(WaveType.SINE, 196.0, 32.0, 0.30, 0.30)
		24: # Plague Hydra — toxic bio-hiss roar
			_add_voice(WaveType.SQUARE, 155.0, 310.0, 0.22, 0.25)
			_add_voice(WaveType.RETRO_NOISE, 1900.0, 340.0, 0.18, 0.19)
		25: # Helios Phoenix — solar cry & flare
			_add_voice(WaveType.BELL, 1046.50, 2093.0, 0.24, 0.25)
			_add_voice(WaveType.PULSE_12, 659.25, 1318.51, 0.20, 0.22)
		26: # Abyssal Kraken — deep sonar sub-bellow
			_add_voice(WaveType.SINE, 145.0, 36.0, 0.28, 0.29)
			_add_voice(WaveType.TRIANGLE, 523.25, 261.63, 0.22, 0.21)
		_: # Overlord Aegis Boss
			_add_voice(WaveType.SQUARE, 196.0, 82.41, 0.20, 0.24)
			_add_voice(WaveType.PULSE_25, 587.33, 293.66, 0.16, 0.19)

# Distinct death SFX accent per enemy family / boss
func play_enemy_death_sfx(archetype_id: int) -> void:
	var is_boss_d: bool = archetype_id in [6, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26]
	if not is_boss_d and not _can_play_sfx(&"enemy_death", 0.042):
		return
	match archetype_id:
		3, 5:
			_add_voice(WaveType.TRIANGLE, 520.0, 180.0, 0.14, 0.21)
		7, 16:
			_add_voice(WaveType.RETRO_NOISE, 980.0, 95.0, 0.26, 0.26)
			_add_voice(WaveType.SINE, 140.0, 38.0, 0.24, 0.26)
		9, 18:
			_add_voice(WaveType.BELL, 1567.98, 523.25, 0.22, 0.24)
		12, 19:
			_add_voice(WaveType.PULSE_12, 1320.0, 165.0, 0.20, 0.23)
		13, 15:
			_add_voice(WaveType.SINE, 420.0, 75.0, 0.20, 0.23)
		6, 17, 20, 21, 22, 23, 24, 25, 26:
			_add_voice(WaveType.SINE, 190.0, 32.0, 0.44, 0.32)
			_add_voice(WaveType.RETRO_NOISE, 1100.0, 90.0, 0.38, 0.28)
			_add_voice(WaveType.BELL, 880.0, 220.0, 0.36, 0.24)
		_:
			_add_voice(WaveType.SQUARE, 310.0, 92.0, 0.13, 0.19)

func play_enemy_shoot(is_sniper: bool = false) -> void:
	if not _can_play_sfx(&"enemy_shoot", 0.055):
		return
	if is_sniper:
		_add_voice(WaveType.PULSE_12, 1120.0, 260.0, 0.11, 0.19)
	else:
		_add_voice(WaveType.PULSE_25, 680.0, 210.0, 0.075, 0.15)

func play_boomerang_scythe() -> void:
	if not _can_play_sfx(&"boomerang", 0.055):
		return
	_add_voice(WaveType.PULSE_12, 920.0, 460.0, 0.14, 0.21)
	_add_voice(WaveType.BELL, 1108.73, 739.99, 0.13, 0.17)

func play_prism_shatter() -> void:
	if not _can_play_sfx(&"prism_shatter", 0.055):
		return
	_add_voice(WaveType.BELL, 1046.50, 1760.0, 0.16, 0.22)
	_add_voice(WaveType.PULSE_12, 783.99, 1567.98, 0.13, 0.17)

func play_singularity_pulse() -> void:
	if not _can_play_sfx(&"singularity", 0.065):
		return
	_add_voice(WaveType.SINE, 135.0, 38.0, 0.25, 0.26)
	_add_voice(WaveType.TRIANGLE, 260.0, 95.0, 0.22, 0.19)

func play_orb_hijack() -> void:
	if not _can_play_sfx(&"orb_hijack", 0.065):
		return
	_add_voice(WaveType.PULSE_25, 220.0, 880.0, 0.22, 0.25)
	_add_voice(WaveType.BELL, 659.25, 1318.51, 0.20, 0.21)

func play_rare_upgrade() -> void:
	_add_voice(WaveType.BELL, 587.33, 1174.66, 0.32, 0.26)
	_add_voice(WaveType.PULSE_25, 880.0, 1760.0, 0.34, 0.22)

func play_phoenix_revive() -> void:
	_add_voice(WaveType.BELL, 523.25, 1567.98, 0.44, 0.30)
	_add_voice(WaveType.PULSE_25, 392.0, 1174.66, 0.40, 0.26)
	_add_voice(WaveType.SINE, 160.0, 48.0, 0.34, 0.28)

func play_enemy_teleport() -> void:
	if not _can_play_sfx(&"teleport", 0.055):
		return
	_add_voice(WaveType.PULSE_12, 320.0, 960.0, 0.13, 0.18)

func play_enemy_split() -> void:
	if not _can_play_sfx(&"enemy_split", 0.055):
		return
	_add_voice(WaveType.TRIANGLE, 280.0, 620.0, 0.11, 0.21)

func play_explosion() -> void:
	if not _can_play_sfx(&"explosion", 0.055):
		return
	_add_voice(WaveType.RETRO_NOISE, 950.0, 110.0, 0.26, 0.28)
	_add_voice(WaveType.SINE, 130.0, 38.0, 0.22, 0.30)

func play_enemy_hit(tier: int = 1, killed: bool = false) -> void:
	var boost: float = 1.0 + float(clampi(tier - 1, 0, 6)) * 0.09
	if killed:
		if _can_play_sfx(&"enemy_kill", 0.038):
			_add_voice(WaveType.RETRO_NOISE, 920.0, 110.0, 0.20, 0.24)
			_add_voice(WaveType.BELL, 659.25 * boost, 987.77 * boost, 0.17, 0.21)
		return
	if not _can_play_sfx(&"enemy_hit", 0.036):
		return
	_add_voice(WaveType.SQUARE, 270.0 * boost, 105.0, 0.075, 0.20)

func play_wall_slam() -> void:
	if not _can_play_sfx(&"wall_slam", 0.048):
		return
	_add_voice(WaveType.SINE, 170.0, 46.0, 0.17, 0.30)
	_add_voice(WaveType.RETRO_NOISE, 850.0, 180.0, 0.095, 0.18)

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
	if not _can_play_sfx(&"low_mp", 0.14):
		return
	_add_voice(WaveType.SQUARE, 210.0, 125.0, 0.08, 0.16)

func play_orb_pellet_player() -> void:
	if not _can_play_sfx(&"orb_pellet", 0.045):
		return
	_add_voice(WaveType.BELL, 440.0, 220.0, 0.16, 0.25)
	_add_voice(WaveType.SQUARE, 185.0, 62.0, 0.17, 0.23)

func play_wave_blade() -> void:
	if not _can_play_sfx(&"wave_blade", 0.045):
		return
	_add_voice(WaveType.PULSE_25, 620.0, 310.0, 0.10, 0.21)
	_add_voice(WaveType.BELL, 920.0, 1240.0, 0.09, 0.15)

func play_upgrade_open() -> void:
	_add_voice(WaveType.PULSE_25, 440.0, 659.25, 0.18, 0.18)
	_add_voice(WaveType.BELL, 659.25, 880.0, 0.24, 0.18)

func play_upgrade_pick() -> void:
	_add_voice(WaveType.PULSE_25, 587.33, 1174.66, 0.24, 0.24)
	_add_voice(WaveType.BELL, 880.0, 1760.0, 0.28, 0.22)

func play_boss_warning() -> void:
	if not _can_play_sfx(&"boss_warn", 0.12):
		return
	_add_voice(WaveType.PULSE_25, 196.0, 146.83, 0.40, 0.27)
	_add_voice(WaveType.SQUARE, 98.0, 73.42, 0.42, 0.27)

func play_player_hurt() -> void:
	_add_voice(WaveType.SQUARE, 190.0, 58.0, 0.24, 0.28)
	_add_voice(WaveType.RETRO_NOISE, 780.0, 140.0, 0.19, 0.24)

func play_footstep() -> void:
	if _footstep_cooldown > 0.0:
		return
	_footstep_cooldown = 0.22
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
		if not _can_play_sfx(&"gun_shot", 0.044):
			return
		_add_voice(WaveType.SQUARE, 620.0, 185.0, 0.060, 0.19)
		_add_voice(WaveType.RETRO_NOISE, 2600.0, 520.0, 0.040, 0.12)
	else:
		if not _can_play_sfx(&"gun_bounce", 0.040):
			return
		var boost: float = 1.0 + float(mini(bounce_num, 4)) * 0.18
		_add_voice(WaveType.PULSE_12, 740.0 * boost, 1180.0 * boost, 0.065, 0.16)

func play_laser_beam(reflections: int = 1) -> void:
	if not _can_play_sfx(&"laser_beam", 0.048):
		return
	var hi: float = 1320.0 + float(mini(reflections, 4)) * 180.0
	_add_voice(WaveType.PULSE_12, hi, 310.0, 0.13, 0.23)
	_add_voice(WaveType.BELL, 880.0, hi, 0.11, 0.17)

func play_hook_launch() -> void:
	if not _can_play_sfx(&"hook_launch", 0.048):
		return
	_add_voice(WaveType.SQUARE, 260.0, 780.0, 0.10, 0.21)
	_add_voice(WaveType.RETRO_NOISE, 2400.0, 920.0, 0.06, 0.13)

func play_hook_latch() -> void:
	if not _can_play_sfx(&"hook_latch", 0.048):
		return
	_add_voice(WaveType.BELL, 540.0, 820.0, 0.13, 0.24)
	_add_voice(WaveType.SINE, 160.0, 62.0, 0.11, 0.24)

func play_molotov_throw() -> void:
	if not _can_play_sfx(&"molotov_throw", 0.048):
		return
	_add_voice(WaveType.TRIANGLE, 280.0, 560.0, 0.10, 0.19)
	_add_voice(WaveType.RETRO_NOISE, 1500.0, 600.0, 0.055, 0.09)

func play_molotov_shatter() -> void:
	if not _can_play_sfx(&"molotov_shatter", 0.055):
		return
	_add_voice(WaveType.RETRO_NOISE, 3400.0, 380.0, 0.19, 0.24)
	_add_voice(WaveType.BELL, 1240.0, 620.0, 0.11, 0.19)
	_add_voice(WaveType.SINE, 145.0, 44.0, 0.18, 0.24)

func play_fire_sizzle() -> void:
	if not _can_play_sfx(&"sizzle", 0.095):
		return
	_add_voice(WaveType.RETRO_NOISE, 1900.0, 740.0, 0.065, 0.085)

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

func _trim_effects_budget() -> void:
	if not is_instance_valid(_effects_root):
		return
	while _effects_root.get_child_count() >= MAX_ACTIVE_EFFECT_NODES:
		var oldest_fx: Node = _effects_root.get_child(0)
		_effects_root.remove_child(oldest_fx)
		oldest_fx.queue_free()

func spawn_burst(world_pos: Vector2, color: Color, amount: int = 16, speed_mult: float = 1.0, tex_kind: String = "chunk") -> void:
	if not is_instance_valid(_effects_root) or _bursts_this_frame >= 4:
		return
	_ensure_burst_pool()
	if _burst_pool.size() < BURST_POOL_SIZE:
		return

	var chosen_idx: int = -1
	for attempt: int in range(BURST_POOL_SIZE):
		var idx: int = (_burst_cursor + attempt) % BURST_POOL_SIZE
		if _burst_timers[idx] <= 0.0:
			chosen_idx = idx
			break

	if chosen_idx == -1:
		if amount <= 12:
			return
		chosen_idx = _burst_cursor

	_burst_cursor = (chosen_idx + 1) % BURST_POOL_SIZE
	_bursts_this_frame += 1

	var particles: CPUParticles2D = _burst_pool[chosen_idx]
	if not is_instance_valid(particles):
		return
	var target_amt: int = clampi(int(roundf(float(amount) * 0.75)), 4, 16)
	if particles.amount != target_amt:
		particles.amount = target_amt
	particles.global_position = world_pos.round()
	particles.texture = PixelArt.get_particle_tex(tex_kind)
	particles.initial_velocity_min = 95.0 * speed_mult
	particles.initial_velocity_max = 275.0 * speed_mult
	particles.color = color
	particles.visible = true
	particles.restart()
	_burst_timers[chosen_idx] = 0.44

func spawn_shockwave(world_pos: Vector2, max_radius: float, color: Color, duration: float = 0.28, width: float = 4.0) -> void:
	if not is_instance_valid(_effects_root) or _shockwaves_this_frame >= 3:
		return
	_shockwaves_this_frame += 1
	_trim_effects_budget()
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
	var is_important: bool = font_size >= 17
	if not is_important and (_labels_this_frame >= 2 or _active_floating_labels >= 8):
		return
	_labels_this_frame += 1
	_active_floating_labels += 1
	_trim_effects_budget()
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

	label.tree_exiting.connect(func() -> void: _active_floating_labels = maxi(0, _active_floating_labels - 1))
	label.scale = Vector2(0.55, 0.55)
	var tw: Tween = label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "position:y", label.position.y - 38.0, 0.54).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.54).set_delay(0.16)
	tw.chain().tween_callback(label.queue_free)
