class_name Voice
extends RefCounted
## Dialogue "blips": the short tone each character's text makes as it
## types out, PS1-style. Every voice is made in code (no sound files): a
## soft wave at the voice's pitch with a quick fade, played a little higher
## or lower each time so a line has a lilt.
##
## A voice: [pitch in Hz, wave ("sine", "triangle", "square", "saw"),
## blip length in seconds, how much the pitch wanders (0-1), loudness dB].

const VOICES := {
	# The narrator of the opening: Wyr, years later. Low and warm.
	"older_wyr": [150.0, "triangle", 0.055, 0.06, -9.0],
	"wyr": [230.0, "triangle", 0.045, 0.1, -9.0],
	"mage_soldier": [190.0, "square", 0.04, 0.12, -16.0],
	"cleric_soldier": [330.0, "sine", 0.045, 0.12, -8.0],
	"aurora": [520.0, "sine", 0.06, 0.04, -10.0],
	# Albert (fox, the Arcanist): quick and bright.
	"albert": [245.0, "saw", 0.035, 0.14, -18.0],
	# Merlowe (cat, the Physician): even and clear.
	"merlowe": [360.0, "triangle", 0.04, 0.07, -9.0],
	# The Captain (golden retriever): deep and steady.
	"captain": [120.0, "square", 0.05, 0.04, -17.0],
	# The camp's soldiers: a few different voices to go round.
	"soldier": [175.0, "square", 0.045, 0.06, -17.0],
	"soldier2": [215.0, "triangle", 0.045, 0.08, -10.0],
	"quartermaster": [150.0, "saw", 0.04, 0.1, -19.0],
	"wounded": [195.0, "triangle", 0.06, 0.05, -12.0],
	# The treasure hunters: Gritt (Ratkin) quick and jumpy, Vessa (Kobold)
	# low and calm.
	"gritt": [300.0, "saw", 0.03, 0.18, -19.0],
	"vessa": [205.0, "sine", 0.05, 0.05, -8.0],
	# Tamsin (mole), awake again by the end: soft and a little slow.
	"tamsin": [265.0, "triangle", 0.055, 0.06, -10.0],
	# Geldast (9 Dec): Hedda (badger) low and clipped, Mirelle (fennec)
	# high and quick, Pell (old bear) low and warm, Warden Osk (otter) tired
	# and even.
	"hedda": [150.0, "square", 0.04, 0.05, -18.0],
	# Tobin (young armadillo): a little nervous, mid and quick.
	"tobin": [255.0, "triangle", 0.035, 0.12, -10.0],
	"mirelle": [420.0, "triangle", 0.035, 0.14, -10.0],
	"pell": [140.0, "triangle", 0.06, 0.05, -9.0],
	"osk": [200.0, "sine", 0.055, 0.04, -9.0],
	# King Aldric (old lion): low and soft. Queen Isolde (snow leopard):
	# clear and quick. The Academy machine's screen: a dry little tick.
	# Sergeant Brask (boar): loud and gravelly.
	"brask": [130.0, "saw", 0.045, 0.06, -19.0],
	"aldric": [115.0, "triangle", 0.065, 0.04, -9.0],
	"isolde": [300.0, "sine", 0.04, 0.08, -9.0],
	# Estar (goat, Academy apprentice Mage): bright, inquisitive, lively.
	"estar": [390.0, "triangle", 0.038, 0.13, -9.0],
	# Bandit Boss Varnak (Ogre Warrior): low, booming, gravelly.
	"bandit_boss": [108.0, "saw", 0.055, 0.05, -18.0],
	"screen": [1400.0, "square", 0.012, 0.0, -26.0],
	"default": [260.0, "triangle", 0.045, 0.1, -9.0],
}
## Sample-backed voices (imported AudioStreamWAV): [res:// path, pitch wander (0-1), loudness dB].
const SAMPLE_VOICES := {
	"atropos": ["res://audio/sfx/voice_atropos.wav", 0.05, -7.0],
}
const RATE := 22050

static var _cache := {}


## The blip for a voice (made once). Optional `mood`:
##   ""      : standard blip
##   "fear"  : ~1.85x longer, with a nervous pitch vibrato & tremolo
##   "shout" : punchier attack & fuller sustain
static func blip(voice: String, mood := "") -> AudioStreamWAV:
	var cache_key := voice if mood == "" else (voice + ":" + mood)
	if _cache.has(cache_key):
		return _cache[cache_key]
	if SAMPLE_VOICES.has(voice):
		var sv: Array = SAMPLE_VOICES[voice]
		var wav_s := _sample_blip(String(sv[0]), mood)
		if wav_s != null:
			_cache[cache_key] = wav_s
			return wav_s
	var v: Array = VOICES.get(voice, VOICES["default"])
	var freq := float(v[0])
	var seconds := float(v[2])
	if mood == "fear":
		seconds *= 1.85
	elif mood == "shout":
		seconds *= 1.12
	var count := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var acc_phase := 0.0
	for i in count:
		var t := float(i) / RATE
		var f_now := freq
		if mood == "fear":
			f_now = freq * (1.0 + sin(t * TAU * 18.0) * 0.055)
		acc_phase = fmod(acc_phase + f_now / RATE, 1.0)
		var phase := acc_phase
		var s := 0.0
		match String(v[1]):
			"sine":
				s = sin(phase * TAU)
			"square":
				s = 0.6 if phase < 0.5 else -0.6
			"saw":
				s = phase * 2.0 - 1.0
			_:
				s = 1.0 - 4.0 * absf(phase - 0.5)
		# A quick rise and a softer fall, so it doesn't click.
		var rise := 0.002 if mood == "shout" else 0.004
		var decay_pow := 1.15 if mood == "shout" else (1.25 if mood == "fear" else 1.6)
		var env := minf(float(i) / (RATE * rise), 1.0) * pow(1.0 - float(i) / count, decay_pow)
		if mood == "fear":
			env *= 0.85 + 0.15 * sin(t * TAU * 14.0)
		var gain := 0.65 if mood == "shout" else 0.55
		var sample := int(clampf(s * env * gain, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	_cache[cache_key] = wav
	return wav


## Loads a sample-backed WAV voice, optionally shaping a slower/wavering copy for "fear"
## or a slightly punchier copy for "shout".
static func _sample_blip(path: String, mood: String) -> AudioStreamWAV:
	var base_wav := load(path) as AudioStreamWAV
	if base_wav == null:
		return null
	if mood == "" or base_wav.format != AudioStreamWAV.FORMAT_16_BITS or base_wav.stereo or base_wav.data.size() < 4:
		return base_wav
	var src := base_wav.data
	var src_n := src.size() / 2
	var sr := float(base_wav.mix_rate)
	var out_n := int(round(float(src_n) * (1.35 if mood == "fear" else 1.0)))
	if out_n < 2:
		return base_wav
	var out_data := PackedByteArray()
	out_data.resize(out_n * 2)
	var rate_scale := float(src_n - 1) / float(out_n - 1)
	for i in out_n:
		var t := float(i) / maxf(sr, 1.0)
		var f_idx := float(i) * rate_scale
		if mood == "fear":
			f_idx = clampf(f_idx + sin(t * TAU * 16.0) * 1.6, 0.0, float(src_n - 1))
		var i0 := int(floor(f_idx))
		var i1 := mini(i0 + 1, src_n - 1)
		var frac := f_idx - float(i0)
		var s0 := float(src.decode_s16(i0 * 2))
		var s1 := float(src.decode_s16(i1 * 2))
		var sample_f := lerpf(s0, s1, frac)
		if mood == "fear":
			sample_f *= 0.86 + 0.14 * sin(t * TAU * 13.0)
		elif mood == "shout":
			sample_f *= 1.12
		out_data.encode_s16(i * 2, int(clampf(sample_f, -32768.0, 32767.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = base_wav.mix_rate
	wav.stereo = false
	wav.data = out_data
	return wav


## How loud (dB) and how much the pitch wanders, for a voice.
static func volume_db(voice: String) -> float:
	if SAMPLE_VOICES.has(voice):
		return float(SAMPLE_VOICES[voice][2])
	return float(VOICES.get(voice, VOICES["default"])[4])


static func wander(voice: String) -> float:
	if SAMPLE_VOICES.has(voice):
		return float(SAMPLE_VOICES[voice][1])
	return float(VOICES.get(voice, VOICES["default"])[3])
