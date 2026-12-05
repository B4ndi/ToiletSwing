extends AudioStreamPlayer
## Quiet one-shot feedback for deliberate optional course interactions.
## No randomness, external samples, recurring callbacks, or impact on controls.
const RATE := 16000

static func install(host: Node, kind: StringName) -> Node:
	var cue := new()
	cue.name = "SignatureCue_" + String(kind)
	cue.volume_db = -6.0
	if DisplayServer.get_name() != "headless":
		cue.stream = make_stream(kind)
	host.add_child(cue)
	return cue

func fire() -> void:
	if stream != null:
		play()

static func make_stream(kind: StringName) -> AudioStreamWAV:
	var length: float
	match kind:
		&"bell": length = 0.80
		&"wormhole": length = 0.46
		&"washer": length = 0.42
		&"ski": length = 0.27
		_: length = 0.32
	var data := PackedByteArray()
	data.resize(roundi(length * RATE) * 2)
	for i in data.size() / 2:
		var t := float(i) / RATE
		var envelope := smoothstep(0.0, 0.008, t) * (1.0 - smoothstep(length * 0.8, length, t))
		var sample: float
		match kind:
			&"bell":
				sample = 0.42 * sin(TAU * 674.0 * t) * exp(-t * 7.0)
				sample += 0.22 * sin(TAU * 1002.0 * t) * exp(-t * 10.0)
				sample += 0.14 * sin(TAU * 1663.0 * t) * exp(-t * 23.0)
				sample += 0.10 * sin(TAU * 335.0 * t) * exp(-t * 4.0)
			&"wormhole":
				sample = 0.39 * sin(TAU * (725.0 * t - 560.0 * t * t) + 1.2 * sin(TAU * 21.0 * t))
				sample += 0.13 * sin(TAU * (195.0 * t + 640.0 * t * t))
				sample *= exp(-t * 2.8)
			&"washer":
				sample = 0.34 * sin(TAU * (110.0 * t + 32.0 * t * t)) * (0.78 + 0.22 * cos(TAU * 14.0 * t))
				sample += 0.14 * sin(TAU * 226.0 * t) * sin(TAU * 26.0 * t)
				sample *= exp(-t * 2.7)
			&"ski":
				# A brief hiss using fixed inharmonic components, without a random RNG.
				sample = 0.27 * sin(TAU * (1409.0 * t + 535.0 * t * t)) * sin(TAU * 3271.0 * t)
				sample += 0.22 * sin(TAU * (410.0 * t + 980.0 * t * t)) * exp(-t * 11.0)
			_:
				var gap := maxf(0.0, t - 0.093)
				sample = 0.30 * sin(TAU * 528.0 * t) * exp(-t * 28.0)
				sample += 0.29 * smoothstep(0.0, 0.005, gap) * sin(TAU * 792.0 * gap) * exp(-gap * 17.0)
		data.encode_s16(i * 2, roundi(clampf(sample * envelope, -0.85, 0.85) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.data = data
	return wav
