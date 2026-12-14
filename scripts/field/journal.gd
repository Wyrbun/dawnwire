class_name Journal
extends RefCounted
## The Journal (Thiago, 9 Dec): Albert's notebook, given to Wyr at the
## goodbye at the Academy's door. A page in the field menu with three tabs:
## what to do now, the reports for the Queen (one per ruin, in Wyr's plain
## words, added as each ruin's done), and the story so far (Albert's notes,
## a little dry, one per chapter, added as each is reached).
##
## Drafts for Thiago's review: docs/lines-to-review-geldast.md.

const FLAG := "journal"
const TABS := ["Goals", "Reports", "Story so far"]


## Whether Wyr has it yet.
static func owned() -> bool:
	return FieldState.flag(FLAG)


## What to do now: [title, words], from the story flags.
static func goals() -> Array:
	if not FieldState.flag("geldast_audience"):
		return [["To the Castle", "Their Majesties are waiting. Up the main street, through the north gate."]]
	if FieldState.flag("hallingbough_bandit_quest") and not FieldState.flag("bandit_scholars_rescued"):
		return [
			["Rescue the Scholars", "Bandits ambushed a Geldast Academy convoy and dragged the scholars into the Hollow Stockade off the upper-west trail of Hallingbough Field."],
			["Hallingbough Village", "Rest and save at Oona's Hearth & Grain Inn, or stock up on Potions and Ethers at Doran's stall before raiding the camp."],
		]
	if FieldState.flag("bandit_scholars_rescued") and not FieldState.flag("hallingbough_inn_recap"):
		return [
			["Rest at the Hearth & Grain", "The scholars are safe in Hallingbough and Oona offered a free room for the night. Turn in at the Inn and bring Estar up to speed."],
		]
	if FieldState.flag("won_forest_tahba"):
		return [
			["Beyond the Northern Border", "Tahba yielded at the High Overlook Plaza and cleared the northern road. The Geldast Transport can now reach Eremerth Overlook whenever you want to resupply."],
		]
	if FieldState.flag("hallingbough_north_objective"):
		return [
			["North Through the Forest", "Alidurai Road will take weeks to clear. Head north through the forest toward the rumored Architect ruin near the border of the neighboring kingdom."],
			["Geldast Transport", "A Geldast Transport now runs between cleared towns. Talk to the Transport Driver by the bus in Hallingbough or Geldast to fast-travel."],
		]
	if FieldState.flag("hallingbough_inn_recap"):
		return [
			["Check on the Southern Road", "Morning in Hallingbough. Ask Elder Rowan in the village square about the rockslide on Alidurai Road and the way forward."],
			["Hallingbough Village", "Rest and save at Oona's Hearth & Grain Inn, or stock up at Doran's stall."],
		]
	return [
		["South, to the Fields", "Find the ruins and what Aurora has lost. The road starts at the south gate: the Southern Geldast Fields."],
		["Before you go", "Hedda, Tobin and Mirelle sell weapons, armour and charms for Marks. Pell's inn, The Sleeping Engine, heals and refills your Potions; sign her book to save."],
		["The Harbor", "Closed by the Royal Guard. A boat came back with nobody aboard."],
	]


## The reports for the Queen: [flag, title, words], one per ruin, in Wyr's
## words ("Every ruin. Every word she says.").
const REPORTS := [
	["geldast_audience", "The Coal Mines of Geldast",
			"Treasure hunters in the mine, as reported. Under the second floor, a door that should not have been there. Behind it, an Architects' compound, whole. Sentries still working. A large machine guarded the lowest hall. It is broken now. Behind it was Aurora. Her memory is broken too. She thinks the pieces are in other ruins like this one. - Wyr"],
	["hallingbough_inn_recap", "The Hollow Stockade",
			"Bandits ambushed an Academy convoy near Hallingbough and held the scholars in a buried concrete bunker. Apprentice Estar broke out of her cell and helped clear the camp. Bandit Chief Varnak was driven off. The scholars are safe. Estar is travelling with us for her thesis. - Wyr"],
	["won_forest_tahba", "Eremerth Stone Forest",
			"Collapsed residential towers, storm drains, and high walkways. Salvaged an elevator Winch-Hook and restored three old highway relays. Aurora remembered what the buildings were for. On the High Overlook Plaza, a tortoise martial artist named Tahba, leader of a northern kingdom, tested me in a rooftop duel. He yielded after going over the ring and opened the northern road. - Wyr"],
]

## The story so far, in Albert's notes: [flag, title, words].
const NOTES := [
	["camp_arrival", "The coal mines",
			"Sent with one escort, Wyr, to look into treasure hunters in Geldast's coal mines. Wyr is quiet. Merlowe says I talk enough for the both of us. She is not wrong."],
	["hunters_left", "The treasure hunters",
			"Found them on the second floor: a Ratkin, a Kobold and a girl knocked out cold. Wyr dealt with them fairly. Behind them, a door that should not be there."],
	["compound_stairs_seen", "The Ruins under the mine",
			"Under the mine, an Architects' compound, whole. Sentries still walking their rounds after who knows how many centuries. I have filled half a notebook already."],
	["compound_fell", "Separated",
			"A giant machine broke through the assembly hall wall and cornered us. Wyr drew it off and ordered us back to camp. Merlowe did not want to leave them. Nor did I. We ran for help anyway."],
	["aurora", "Aurora",
			"What Wyr found below, Wyr told us afterwards: a machine guarding the deepest room, and behind it, her. Aurora. A Pense, awake. I have waited my whole life to write that sentence."],
	["reunion", "The way out",
			"Wyr came back up through an old service way, with a bracer on their arm and a voice only they can hear. I did not cry. Merlowe will tell you otherwise."],
	["prologue_morning", "The debriefing",
			"The Captain heard it all in the old plane by the camp. He did not shout. Then the transport, and the road to Geldast."],
	["geldast_audience", "Geldast",
			"The audience. Our machine worked, mostly. Off the bracer, she goes quiet; she cannot be kept in a vault. The King made Wyr her keeper; the Queen will read every report. Merlowe and I are back at the Academy. This notebook is Wyr's now. - A."],
	["bandit_scholars_rescued", "The Hollow Stockade",
			"Rockslide south of Hallingbough. Bandits took an Academy caravan into an old bunker west of the fields. Met Estar inside. Drove Varnak off and brought the scholars back. Estar wants to come with us. - Wyr"],
	["hallingbough_inn_recap", "A Night at the Hearth & Grain",
			"Told Estar about Geldast and Aurora. Warned her it will get worse. She is staying anyway. Aurora remembers bright cities and helping the Architects build a better future. Estar says I leave too much out and wants to build a way to hear Aurora herself. - Wyr"],
	["hallingbough_north_objective", "The Northern Road & Transport",
			"Elder Rowan says the rockslide south will take weeks to clear. Our only road forward goes through the forest north, where trappers spotted an old ruin near the border. A Geldast Transport pulled in right after. We can ride back to any cleared town whenever we need. - Wyr"],
]


## A tab's entries now: [title, words] each, newest last.
static func entries(tab: int) -> Array:
	match tab:
		0:
			return goals()
		1:
			return _unlocked(REPORTS)
		2:
			return _unlocked(NOTES)
	return []


static func _unlocked(list: Array) -> Array:
	var out: Array = []
	for e in list:
		if FieldState.flag(String(e[0])):
			out.append([e[1], e[2]])
	return out
