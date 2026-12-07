extends Node
## Playback and contact reporting are owned by this wipeout. The probe never
## writes to the solver: it only listens to Shitter's existing body contacts.

signal strike_played(kind: StringName, strength: float)

const RATE := 24000
const MIN_STRIKE := 0.23
const MERGE_DISTANCE := 0.46
static var _porcelain: AudioStreamWAV
static var _thumps: Array[AudioStreamWAV] = []
var _break_voice: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _queued: Array[Dictionary] = []
var _voice_cursor := 0

static func install(parent: Node) -> Node:
	var audio := new()
	audio.name = "WipeoutAudio"
	parent.add_child(audio)
	return audio

func _ready() -> void:
	_break_voice = _voice()
	for i in 10:
		_voices.append(_voice())

func _exit_tree() -> void:
	# Drop any running samples immediately on Retry or a scene change.
	if is_instance_valid(_break_voice):
		_break_voice.stop()
		_break_voice.stream = null
	for voice: AudioStreamPlayer in _voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
	_queued.clear()

func _voice() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	add_child(voice)
	return voice

func porcelain_break(impact_speed: float) -> void:
	# Build and cache audio before the first crash, if the scene prewarms.
	prewarm()
	var strength := clampf(impact_speed, 0.6, 24.0)
	_break_voice.stream = _porcelain
	_break_voice.pitch_scale = lerpf(1.05, 0.92, smoothstep(3.0, 22.0, strength))
	_break_voice.volume_db = lerpf(-11.0, -4.0, smoothstep(0.6, 18.0, strength))
	_break_voice.play()
	strike_played.emit(&"porcelain", strength)

func report_contact(at: Vector3, normal: Vector3, strength: float) -> void:
	if strength < MIN_STRIKE: return
	# A pair of nearby limbs striking the same surface in one physics frame
	# is one event. Separate wall/floor hits and subsequent bounces survive.
	for i in _queued.size():
		var old := _queued[i]
		if at.distance_squared_to(old.at) < MERGE_DISTANCE * MERGE_DISTANCE and normal.dot(old.normal) > 0.72:
			if strength > old.strength:
				_queued[i] = {"at": at, "normal": normal, "strength": strength}
			return
	_queued.append({"at": at, "normal": normal, "strength": strength})

func _physics_process(_dt: float) -> void:
	for hit: Dictionary in _queued:
		_body_hit(hit.strength)
	_queued.clear()

func _body_hit(strength: float) -> void:
	prewarm()
	var voice := _voices[_voice_cursor]
	_voice_cursor = (_voice_cursor + 1) % _voices.size()
	var force := smoothstep(MIN_STRIKE, 8.5, strength)
	var sample := 0 if strength < 1.5 else 1 if strength < 4.2 else 2
	voice.stop()
	voice.stream = _thumps[sample]
	voice.pitch_scale = lerpf(1.10, 0.89, force) * (1.0 + 0.03 * sin(_voice_cursor * 2.4))
	# Closely spaced real impacts still have their own voices. Leave
	# headroom when the whole ragdoll comes down at once.
	var overlaps := int(_break_voice.playing)
	for other: AudioStreamPlayer in _voices:
		if other != voice and other.playing: overlaps += 1
	var headroom := linear_to_db(1.0 / sqrt(1.0 + float(overlaps) * 0.65))
	voice.volume_db = lerpf(-23.0, -7.0, force) + (3.0 if sample == 0 else 0.0) + headroom
	voice.play()
	strike_played.emit(&"body", strength)

static func prewarm() -> void:
	if _porcelain != null: return
	_porcelain = _make_stream(true, 0)
	for i in 3:
		_thumps.append(_make_stream(false, i))

static func _make_stream(ceramic: bool, weight: int) -> AudioStreamWAV:
	var samples := roundi(RATE * (0.40 if ceramic else 0.12 + weight * 0.047))
	var pcm := PackedByteArray()
	pcm.resize(samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 70193 + weight * 8321
	var low_noise := 0.0
	for i in samples:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		low_noise = lerpf(low_noise, noise, 0.19)
		var value: float
		if ceramic:
			# Low body behind the snap, then a few inharmonic porcelain shards.
			value = 0.39 * sin(TAU * (189.0 * t - 105.0 * t * t)) * exp(-t * 29.0)
			value += 0.41 * (noise - low_noise * 0.55) * exp(-t * 155.0)
			for mode in [[1291.0,41.0,0.22],[2317.0,55.0,0.16],[3649.0,68.0,0.11],[5131.0,85.0,0.07]]:
				value += float(mode[2]) * sin(TAU * float(mode[0]) * t) * exp(-t * float(mode[1]))
			for chip in [[0.038,2083.0,0.16],[0.072,2909.0,0.13],[0.118,1877.0,0.10],[0.168,3307.0,0.072]]:
				var age: float = t - float(chip[0])
				if age >= 0.0:
					value += float(chip[2]) * smoothstep(0.0, 0.0009, age) * (0.66 * sin(TAU * float(chip[1]) * age) + 0.34 * noise) * exp(-age * 59.0)
		else:
			# A dry cloth/ground transient, with phone-speaker harmonics above the lows.
			var hz := 152.0 - 23.0 * weight
			var phase := TAU * (hz * t + 2.4 * (1.0 - exp(-23.0 * t)))
			value = 0.53 * sin(phase) * exp(-t * (38.0 - 6.2 * weight))
			value += 0.19 * sin(2.07 * phase) * exp(-t * 57.0)
			value += (0.32 * low_noise + 0.15 * noise) * exp(-t * (96.0 - 12.0 * weight))
		value *= smoothstep(0.0, 0.0012, t) * (1.0 - smoothstep((samples - 330.0) / RATE, float(samples) / RATE, t))
		pcm.encode_s16(i * 2, roundi(clampf(value, -0.91, 0.91) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream

class ImpactProbe extends RigidBody3D:
	var report: Callable
	var _seen := {}
	var _tick := 0
	var _last_linear := Vector3.ZERO
	var _last_angular := Vector3.ZERO
	var _before_linear := Vector3.ZERO
	func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
		if not report.is_valid(): return
		_tick += 1
		var contacts := {}
		for i in state.get_contact_count():
			var surface := state.get_contact_collider_id(i)
			var normal := state.transform.basis * state.get_contact_local_normal(i)
			var other_speed := state.get_contact_collider_velocity_at_position(i)
			var delta := state.get_contact_local_velocity_at_position(i) - other_speed
			var old: Vector2 = _seen.get(surface, Vector2(-4,0))
			var arm := state.get_contact_local_position(i) - state.transform.origin
			var approaching := -delta.dot(normal)
			# CCD can remove downward velocity a frame before exposing contacts.
			# Use recent incoming motion on first contact, not rebound velocity.
			if _tick - old.x > 1:
				approaching = maxf(approaching, -(_last_linear + _last_angular.cross(arm) - other_speed).dot(normal))
				approaching = maxf(approaching, -(_before_linear - other_speed).dot(normal) * 0.85)
			var impulse := absf(state.get_contact_impulse(i).dot(normal)) / mass
			var gravity_step := state.total_gravity.length() * state.step
			var force := maxf(approaching, impulse - gravity_step * 1.45)
			if not contacts.has(surface) or force > contacts[surface].strength:
				contacts[surface] = {"normal": normal, "strength": force}
		for surface: int in contacts:
			var hit: Dictionary = contacts[surface]
			var old: Vector2 = _seen.get(surface, Vector2(-4,0))
			# An already supported limb must genuinely reload, not just slide.
			var separated := _tick - old.x > 1
			var reload: bool = hit.strength > 2.3 and old.y < hit.strength * 0.28
			if separated or reload:
				report.call(state.transform.origin, hit.normal.normalized(), hit.strength)
			_seen[surface] = Vector2(_tick, hit.strength)
		_before_linear = _last_linear
		_last_linear = state.linear_velocity
		_last_angular = state.angular_velocity
