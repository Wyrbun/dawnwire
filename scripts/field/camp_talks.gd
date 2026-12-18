class_name CampTalks
extends RefCounted

## Act 1 Camp & Save Terminal Talk Queue.
## Each entry:
##   id:          unique key (saved as FieldState flag "talk_" + id)
##   need:        story milestone flag required to unlock
##   aurora_only: true = private Wyr/Aurora beat (shows teal dot on Save Terminals)
##   venue:       "inn" (night/bedtime scenes, Inn only) | "terminal" | "any"
##   staging:     "private_bracer" | "private_warm_bracer" | "group_camp"
##   lines:       Array of [speaker, text, voice, expression]
const SCENES := [
	{
		"id": "hallingbough_night",
		"need": "hallingbough_inn_recap",
		"aurora_only": true,
		"venue": "inn",
		"staging": "private_bracer",
		"lines": [
			["Aurora", "Your pulse barely went up in that bunker.", "aurora", "default"],
			["Wyr", "Good. Means I wasn't sloppy.", "wyr", "default"],
			["Aurora", "Even when Varnak rushed you. Most people spike right before a heavy swing. You just... dropped a half-beat and waited.", "aurora", "default"],
			["Wyr", "Guard drills. Panic makes you parry early.", "wyr", "default"],
			["Aurora", "Is that what it is? Or are you just stubborn?", "aurora", "default"],
			["Wyr", "You're talking a lot tonight.", "wyr", "default"],
			["Aurora", "You barely spoke to Estar all evening. Someone has to keep the channel open, or I'll think my receiver broke.", "aurora", "default"],
			["Aurora", "Thank you. For not leaving me in the mines.", "aurora", "soft"],
			["Wyr", "Wasn't going to leave a live Pensé to treasure hunters.", "wyr", "default"],
			["Aurora", "Right. Guard drills. Go to sleep, Wyr.", "aurora", "default"],
		],
	},
	{
		"id": "forest_relay_talk",
		"need": "forest_relay_1",
		"aurora_only": false,
		"venue": "any",
		"staging": "group_camp",
		"lines": [
			["Estar", "Wait—when Aurora talks to you, does it sound like someone standing next to you, or is it just inside your head?", "estar", "default"],
			["Wyr", "Like a voice through a closed door. Clear enough.", "wyr", "default"],
			["Estar", "Fascinating. Ask her if the copper coils in that relay were rated for direct current or alternating load.", "estar", "excited"],
			["Wyr", "...She says it doesn't matter because half the housing is rusted through.", "wyr", "default"],
			["Estar", "That can't be all she said! You're {em}editing{/em} her again!", "estar", "worried"],
			["Wyr", "She used longer words. Same answer.", "wyr", "default"],
			["Estar", "I am building a speaker for that bracer the second we get back to Geldast. I swear it.", "estar", "default"],
		],
	},
	{
		"id": "overlook_post_tahba",
		"need": "won_forest_tahba",
		"aurora_only": true,
		"venue": "any",
		"staging": "private_bracer",
		"lines": [
			["Aurora", "He didn't even look angry when he went over the edge.", "aurora", "default"],
			["Wyr", "Tahba? No. He got what he wanted.", "wyr", "default"],
			["Aurora", "Which was?", "aurora", "default"],
			["Wyr", "To see if I'd keep swinging after he yielded.", "wyr", "default"],
			["Aurora", "You fight like someone who hates fighting. Every parry, every step—you're just trying to end it before anyone actually gets hurt.", "aurora", "soft"],
			["Wyr", "Fewer bandages that way.", "wyr", "default"],
			["Aurora", "Is everyone in Geldast's Guard like you?", "aurora", "default"],
			["Wyr", "No. Most of them talk more.", "wyr", "default"],
			["Aurora", "Good. I think I'd have a headache by now if you did.", "aurora", "default"],
		],
	},
	{
		"id": "cairnwell_group",
		"need": "cairnwell_ruins_done",
		"aurora_only": false,
		"venue": "any",
		"staging": "group_camp",
		"lines": [
			["Leno", "You really stopped to sketch a wall panel while that security frame was charging its baton.", "leno", "default"],
			["Estar", "It had an intact pre-collapse serial stamp! You don't see those outside the Academy vault.", "estar", "default"],
			["Leno", "Yeah, well, you don't see much of anything with a cracked skull, either.", "leno", "default"],
			["Aurora", "He has a point, Estar. Your heart rate did not even drop when the turret locked on.", "aurora", "default"],
			["Estar", "Wait—whose side are you on?", "estar", "worried"],
			["Leno", "Hey, I like her. Keep the screen on, Guard.", "leno", "default"],
			["Wyr", "Don't encourage her.", "wyr", "default"],
		],
	},
	{
		"id": "cairnwell_night",
		"need": "cairnwell_ruins_done",
		"aurora_only": true,
		"venue": "inn",
		"staging": "private_bracer",
		"lines": [
			["Aurora", "Wyr.", "aurora", "soft"],
			["Wyr", "Yeah.", "wyr", "default"],
			["Aurora", "Those dorm rooms in the lab. The mugs were still on the tables. Half-full, dried out to rings at the bottom.", "aurora", "soft"],
			["Wyr", "Saw them.", "wyr", "default"],
			["Aurora", "I can't remember a single face. Not one name. I don't even know what they sounded like when they laughed.", "aurora", "soft"],
			["Aurora", "So why does it feel like I left a room full of people I liked and forgot to say goodbye?", "aurora", "soft"],
			["Wyr", "You're the part of the system that was supposed to care, right?", "wyr", "default"],
			["Aurora", "I think so.", "aurora", "soft"],
			["Wyr", "Then it means that part still works.", "wyr", "default"],
			["Aurora", "...That's not very comforting.", "aurora", "soft"],
			["Wyr", "Wasn't trying to be. Just telling you you're not broken. I'm not sleeping anyway. You can keep talking if you want.", "wyr", "default"],
		],
	},
	{
		"id": "tahba_group",
		"need": "tahba_conduit_done",
		"aurora_only": false,
		"venue": "any",
		"staging": "group_camp",
		"lines": [
			["Kirst", "Hold still. If you keep twisting like that, I'm tightening the wrap twice as hard.", "kirst", "default"],
			["Leno", "It's just a bruised rib, doc. You're acting like I lost a leg.", "leno", "worried"],
			["Kirst", "A bruised rib turns into a punctured lung when salvage scouts think they're invincible. Drink the tea.", "kirst", "default"],
			["Estar", "That's wild pine-bark infusion, isn't it? We only have two dried samples of that at the Academy.", "estar", "default"],
			["Kirst", "Grows on every ridge up here. Keeps fever down when the reservoir goes foul.", "kirst", "default"],
			["Estar", "You're keeping this whole town running without an Academy, without a Guild... just spare valves and ridge herbs.", "estar", "soft"],
			["Kirst", "People manage, kid. Right up until the old pipes run out of patches.", "kirst", "default"],
		],
	},
	{
		"id": "tahba_cold_night",
		"need": "tahba_conduit_done",
		"aurora_only": true,
		"venue": "inn",
		"staging": "private_warm_bracer",
		"lines": [
			["Aurora", "Your grip's stiff.", "aurora", "default"],
			["Wyr", "Mountain air. Old bruise from the boiler room.", "wyr", "default"],
			["Aurora", "Rerouted a tiny bit of idle current through the inner band. Doesn't drain the battery. Better?", "aurora", "soft"],
			["Wyr", "...Yeah. Actually, yeah.", "wyr", "default"],
			["Aurora", "Don't tell Estar. She'll want to take it apart with a screwdriver to figure out how I did it.", "aurora", "default"],
			["Wyr", "Wouldn't dream of it.", "wyr", "default"],
		],
	},
	{
		"id": "alidurai_group",
		"need": "alidurai_cleared",
		"aurora_only": false,
		"venue": "any",
		"staging": "group_camp",
		"lines": [
			["Leno", "Three weeks to clear one rockslide. Geldast taxes every cart on the highway and can't even keep a shovel crew south of Hallingbough.", "leno", "default"],
			["Estar", "{em}That's not fair!{/em} Half the capital's engineers are stuck keeping the eastern grid from collapsing before winter.", "estar", "worried"],
			["Herka", "Doesn't matter whose fault it is.", "herka", "default"],
			["Leno", "Oh, come on—you were the one stuck behind those boulders.", "leno", "default"],
			["Herka", "And before that it was the east bridge. Before that, the dry-post cistern. Nobody's roads are holding up, wolf. Capital or frontier.", "herka", "default"],
			["Wyr", "She's right. Keep moving while the pass is open.", "wyr", "default"],
		],
	},
	{
		"id": "pre_geldast_oath",
		"need": "southern_archive_done",
		"aurora_only": true,
		"venue": "inn",
		"staging": "private_bracer",
		"lines": [
			["Aurora", "Wyr. You haven't slept.", "aurora", "soft"],
			["Wyr", "Neither have you.", "wyr", "default"],
			["Aurora", "I don't need to.", "aurora", "default"],
			["Aurora", "When we get back to Geldast... if the Queen asks for the bracer back, you should give it to her.", "aurora", "soft"],
			["Wyr", "You said waking that third core would end everything.", "wyr", "default"],
			["Aurora", "I said I'm {fear}afraid{/fear} it will. My logs are half-corrupted. You swore an oath to that Crown before you ever pulled me out of the dirt.", "aurora", "soft"],
			["Wyr", "She ordered me to keep you safe.", "wyr", "default"],
			["Aurora", "She meant safe for Geldast. Those might not be the same thing anymore.", "aurora", "soft"],
			["Wyr", "Let me worry about my oath.", "wyr", "default"],
		],
	},
]

## Non-blocking bracer remarks (call via FieldScene.remark() on leader.figure).
const FIELD_REMARKS := {
	"inspect_dead_tech": "Still has a faint charge. Just enough to remember it used to run.",
	"parry_chain": "Clean. Don't let it go to your head.",
	"harsh_room": "Your heart rate just jumped. Take it slow.",
	"post_screen_idle": "Strange, having everyone hear me now. I almost miss the quiet.",
}


static func next_ready(venue: String = "any") -> Dictionary:
	var aurora_lost := FieldState.flag("act2_aurora_lost")
	for s in SCENES:
		if bool(s["aurora_only"]) and aurora_lost:
			continue
		var s_venue: String = String(s.get("venue", "any"))
		if venue == "terminal" and s_venue == "inn":
			continue
		if venue == "inn" and s_venue == "terminal":
			continue
		var seen_flag := "talk_" + String(s["id"])
		if FieldState.flag(String(s["need"])) and not FieldState.flag(seen_flag):
			return s
	return {}


static func mark_seen(scene: Dictionary) -> void:
	if not scene.is_empty():
		FieldState.set_flag("talk_" + String(scene["id"]))
