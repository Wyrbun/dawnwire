class_name EstarRecapPanels
extends RefCounted
## Live 3D comic-style memory panels for Wyr catching Estar up at the
## Hallingbough Inn (same MemoryPanel style as the Captain's debriefing):
##   geldast      Wyr arriving back in Geldast with Aurora's bracer
##   audience     The royal audience with the King & Queen and the Academy rig
##   bandit_camp  The road south through the Fields to the Bandit Camp

const KNIGHT := "res://scenes/characters/knight.tscn"
const ROOMS := "res://scenes/field/rooms/"


static func make(parent: Node, which: String, width: float) -> MemoryPanel:
	match which:
		"geldast":
			return _geldast(parent, width)
		"audience":
			return _audience(parent, width)
		"bandit_camp":
			return _bandit_camp(parent, width)
	push_error("EstarRecapPanels: no panel '%s'" % which)
	return null


static func _geldast(parent: Node, width: float) -> MemoryPanel:
	var p := MemoryPanel.make(parent, ROOMS + "geldast_town.tscn", width)
	var wyr := Actor.make(p.stage, KNIGHT, Vector3(0.0, 0.0, 19.6), PI)
	FieldScene.wyr_gear(wyr)
	Actor.sheathe(wyr, true)
	var al := Npc.make(p.stage, Cast.ALBERT, Vector3(-1.3, 0.0, 20.4), PI)
	var me := Npc.make(p.stage, Cast.MERLOWE, Vector3(1.3, 0.0, 20.6), PI)
	var cap := Npc.make(p.stage, Cast.CAPTAIN, Vector3(-0.3, 0.0, 17.6), PI)
	for c: Combatant in [wyr, al, me, cap]:
		c.remove_from_group("combatants")
	p.frame(Vector3(-4.2, 2.3, 24.4), Vector3(0.0, 1.3, 14.5), Vector3(0.6, -0.1, -0.8))
	return p


static func _audience(parent: Node, width: float) -> MemoryPanel:
	var p := MemoryPanel.make(parent, ROOMS + "geldast_castle.tscn", width)
	var wyr := Actor.make(p.stage, KNIGHT, Vector3(0.0, 0.0, -3.4), PI)
	FieldScene.wyr_gear(wyr)
	Actor.sheathe(wyr, true)
	var al := Npc.make(p.stage, Cast.ALBERT, Vector3(-1.9, 0.0, -4.4), deg_to_rad(-155.0))
	var me := Npc.make(p.stage, Cast.MERLOWE, Vector3(1.9, 0.0, -4.4), deg_to_rad(155.0))
	for c: Combatant in [wyr, al, me]:
		c.remove_from_group("combatants")
	p.frame(Vector3(3.4, 2.4, -1.2), Vector3(0.0, 1.4, -7.8), Vector3(-0.8, 0.0, -0.4))
	return p


static func _bandit_camp(parent: Node, width: float) -> MemoryPanel:
	var p := MemoryPanel.make(parent, ROOMS + "fields_bandit_camp.tscn", width, ["bandit_scholars_rescued", "won_bandit_camp_boss"])
	var wyr := Actor.make(p.stage, KNIGHT, Vector3(18.0, 0.0, 2.0), deg_to_rad(90.0))
	FieldScene.wyr_gear(wyr)
	Actor.sheathe(wyr, false)
	wyr.remove_from_group("combatants")
	p.frame(Vector3(23.5, 3.0, 6.2), Vector3(12.5, 1.2, 1.2), Vector3(-0.9, -0.15, -0.4))
	return p
