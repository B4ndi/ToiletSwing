extends SceneTree
const Cue := preload("res://prototypes/SignatureCue.gd")

func _initialize() -> void:
	var checked := {}
	for kind: StringName in [&"bell", &"wormhole", &"washer", &"ski", &"wheel"]:
		var sample := Cue.make_stream(kind)
		var data := sample.data
		var key := hash(data)
		var peak := 0
		for i in data.size() / 2:
			peak = maxi(peak, absi(data.decode_s16(i * 2)))
		if checked.has(key) or sample.get_length() > 0.85 or sample.get_length() < 0.15 \
			or data.decode_s16(0) != 0 or data.decode_s16(data.size() - 2) != 0 or peak < 4000 or peak > 27900:
			push_error("Invalid signature cue: " + String(kind))
			quit(1)
			return
		checked[key] = kind
	print("Five distinct, bounded, click-free signature cues")
	quit()
