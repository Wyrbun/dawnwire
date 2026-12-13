class_name Footsteps
extends RefCounted
## Footstep sounds for everyone, made in code: a short tactile heel-to-toe thud
## with surface-matched grit, played from the walker's 3D position.
## Larger characters (golems, ogres, heavy armor, automatons) get heavier,
## louder, deeper footsteps; normal characters stay subtle and gentle.
##
## The ground decides the sound: set Footsteps.ground when a room or set
## loads ("grass", "dirt", "stone", "wood", "metal").

const RATE := 22050
const VARIANTS := 4
## Base level before 3D distance falloff and Sound volume: gentle under BGM
## for normal characters, scaling up cleanly for large/heavy characters.
const VOLUME_DB := -9

static var ground := "dirt"
static var _sounds := {}        # ground -> [AudioStreamWAV]
static var _heavy_sounds := {}  # ground -> [AudioStreamWAV] (size >= 1.35)


## A foot comes down (`strength` 0..1.25: how fast they're going; `size`:
## how big/heavy the walker is, 1 = a person: bigger steps sound deeper,
## heavier, and carry slightly further).
static func step(walker: Node3D, strength := 1.0, size := 1.0, ground_override := "") -> void:
	if walker == null or not walker.is_inside_tree():
		return
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	if percent <= 0.0:
		return
	size = clampf(size, 0.45, 3.0)
	var player := walker.get_node_or_null("Footsteps") as AudioStreamPlayer3D
	if player == null:
		player = AudioStreamPlayer3D.new()
		player.name = "Footsteps"
		player.max_distance = 20.0
		player.max_polyphony = 2
		walker.add_child(player)
	# Larger characters project slightly further without exceeding the 20 m cutoff.
	player.unit_size = clampf(7.0 + maxf(size - 1.0, 0.0) * 3.2, 7.0, 11.5)
	var surf := ground_override if ground_override != "" else ground
	var bank: Array = _heavy(surf) if size >= 1.35 else sounds(surf)
	player.stream = bank[randi() % bank.size()]
	var size_db := clampf(8.2 * log(size) / log(2.0), -4.0, 9.5)
	var pace_db := linear_to_db(clampf(0.45 + strength * 0.55, 0.15, 1.15))
	player.volume_db = VOLUME_DB + pace_db + linear_to_db(percent / 100.0) + size_db
	player.pitch_scale = randf_range(0.93, 1.07) / pow(size, 0.65)
	player.play()


## The step sounds for a ground (made once).
static func sounds(kind: String) -> Array:
	if _sounds.has(kind):
		return _sounds[kind]
	var out: Array = []
	for v in VARIANTS:
		out.append(_make(kind, v, false))
	_sounds[kind] = out
	return out


static func _heavy(kind: String) -> Array:
	if _heavy_sounds.has(kind):
		return _heavy_sounds[kind]
	var out: Array = []
	for v in VARIANTS:
		out.append(_make(kind, v, true))
	_heavy_sounds[kind] = out
	return out


## [length s, thud pitch Hz, thud amount, grit amount, grit smoothing 0..1
## (higher: duller), ring pitch Hz (0: none), heel-tap crispness]
const GROUNDS := {
	"grass": [0.115, 88.0, 0.36, 0.58, 0.50, 0.0, 0.14],
	"dirt":  [0.088, 108.0, 0.58, 0.42, 0.64, 0.0, 0.24],
	"stone": [0.068, 155.0, 0.56, 0.46, 0.28, 0.0, 0.42],
	"wood":  [0.086, 165.0, 0.72, 0.26, 0.54, 0.0, 0.32],
	"metal": [0.100, 145.0, 0.48, 0.32, 0.34, 580.0, 0.36],
}


static func _make(kind: String, variant: int, heavy := false) -> AudioStreamWAV:
	var g: Array = GROUNDS.get(kind, GROUNDS["dirt"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + variant * 101 + (7919 if heavy else 0)
	var length := float(g[0]) * rng.randf_range(0.88, 1.12) * (1.35 if heavy else 1.0)
	var n := int(RATE * length)
	var data := PackedByteArray()
	data.resize(n * 2)
	var smooth := clampf(float(g[4]) + (0.14 if heavy else 0.0), 0.1, 0.92)
	var low := 0.0
	var pitch := float(g[1]) * rng.randf_range(0.92, 1.08) * (0.78 if heavy else 1.0)
	var thud_amt := float(g[2]) * (1.28 if heavy else 1.0)
	var grit_amt := float(g[3]) * (0.85 if heavy else 1.0)
	var ring_hz := float(g[5]) * (0.72 if heavy else 1.0)
	var tap_amt := float(g[6]) * (0.75 if heavy else 1.0)
	var phase := 0.0
	var sub_phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := minf(t / (0.004 if heavy else 0.0025), 1.0) * exp(-t / (length * (0.34 if heavy else 0.28)))
		# Pitch drops subtly as the foot settles into the surface.
		var freq := pitch * (1.0 + 0.55 * exp(-t / 0.014))
		phase += TAU * freq / RATE
		var noise := rng.randf() * 2.0 - 1.0
		low = lerpf(noise, low, smooth)
		var v := thud_amt * sin(phase) * exp(-t / (length * 0.24)) + grit_amt * low
		# Crisp brief heel-strike transient (first ~12 ms).
		if tap_amt > 0.0:
			v += tap_amt * noise * exp(-t / 0.008)
		# Heavy walkers add a grounded sub-thud rumble.
		if heavy:
			var sub_f := 58.0 * (1.0 + 0.45 * exp(-t / 0.025))
			sub_phase += TAU * sub_f / RATE
			v += 0.48 * sin(sub_phase) * exp(-t / (length * 0.42))
		if ring_hz > 0.0:
			v += 0.16 * sin(TAU * ring_hz * t) * exp(-t / (length * 0.48))
		data.encode_s16(i * 2, int(clampf(v * env, -1.0, 1.0) * 28000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
