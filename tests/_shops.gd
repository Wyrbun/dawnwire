extends SceneTree
## Geldast's shops and the Inn (part 4, Thiago 9 Dec): each keeper's line
## opens their shop; buying costs Marks (not twice, not without the Marks),
## bought gear can go straight on; each shop buys back only its own kind,
## at half price, never what's worn or the Guard's issue. Pell's inn: a
## night costs 30 Marks, heals HP and refills the pouch (AP untouched), and
## the book saves.

var fails := 0
var f: FieldScene = null


func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1


func _initialize():
	PrologueSave.folder = "user://test_shops_"
	_run.call_deferred()


func _run() -> void:
	# The stock, priced as drafted (claude/geldast-design.md).
	var prices := {"rebar_blade": 280, "springsteel_sword": 520, "signplate_mail": 240, "door_panel_plate": 480,
		"bottle_cap_charm": 120, "glass_bead_bracelet": 200, "watch_face_pendant": 220, "somebodys_key": 260}
	for id in prices:
		check(Equipment.price(id) == prices[id] and Equipment.sell_price(id) == prices[id] / 2, "%s: %d Marks, sells for half" % [Equipment.item_name(id), prices[id]])
	check(Equipment.price("imperial_sword") == 0 and Equipment.price("imperial_plate") == 0, "the Guard's issue isn't for sale")
	PrologueChapters.start(self, PrologueChapters.names().find("Geldast: the Castle Town"))
	for fl in ["geldast_arrival", "geldast_audience", "geldast_goodbye", "journal"]:
		FieldState.set_flag(fl)
	for k in 120:
		await process_frame
	for c in root.get_children():
		if c is FieldScene:
			f = c
	var d: GeldastDecor = f.room.get_node("Decor")
	for k in ["hedda", "tobin", "mirelle"]:
		check(d.people[k].is_in_group("talkable") and d.people[k].has_meta("on_talk"), "%s keeps a shop" % k)
	# Talking to Hedda: her line, then the shop.
	FieldState.marks = 500
	var talk_done := [false]
	(func():
		await f._talk_to(d.people["hedda"])
		talk_done[0] = true).call()
	var saw_line := false
	for k in 600:
		await process_frame
		if f.talk_ui.text.contains("Guard-taught"):
			saw_line = true
		if f.talk_ui.waiting:
			f.talk_ui.advance()
		if d.shop_window and d.shop_window.visible:
			break
	check(saw_line, "Hedda's line first")
	var w := d.shop_window
	check(w != null and w.visible and String(w.shop["keeper"]) == "Hedda", "then her shop opens")
	check(w.stock() == ["rebar_blade", "springsteel_sword"], "Hedda's stock")
	w.pick_tab(0)
	check(not w.buy(1) and FieldState.marks == 500 and not FieldState.owned.has("springsteel_sword"), "520 with 500 Marks: refused")
	check(w.buy(0) and FieldState.marks == 220 and FieldState.owned.has("rebar_blade"), "the Rebar Blade bought: 280 Marks")
	check(w.mode == "equip", "asked: put it on now?")
	var str_before := int(FieldState.stats_of(0, "knight")["str"])
	w.answer_equip(true)
	check(FieldState.equipped["weapon"] == "rebar_blade" and int(FieldState.stats_of(0, "knight")["str"]) == str_before + 3, "on: Strength +3")
	check(not w.buy(0) and FieldState.marks == 220, "not twice")
	# Selling at Hedda's: the Guard's Sword (no price) never; the worn blade
	# not while worn.
	check(w.sellable().is_empty(), "nothing to sell: the blade's worn, the Guard's Sword isn't for sale")
	FieldState.equip("imperial_sword")
	check(w.sellable() == ["rebar_blade"], "off: the blade can be sold")
	check(w.sell(0) and FieldState.marks == 360 and not FieldState.owned.has("rebar_blade"), "sold for 140")
	w.close()
	for k in 30:
		await process_frame
		if f.talk_ui.waiting:
			f.talk_ui.advance()
	check(talk_done[0] and not f.in_scene, "leaving: back to the town")
	# Tobin buys only armour; Mirelle sells charms that go in a free slot.
	FieldState.gain_item("salvaged_plating")
	d.open_shop(f, GeldastDecor.SHOPS["tobin"])
	check(w.sellable() == ["salvaged_plating"] and Equipment.sell_price("salvaged_plating") == 180, "Tobin buys the Salvaged Plating (180)")
	w.close()
	d.open_shop(f, GeldastDecor.SHOPS["mirelle"])
	check(w.sellable().is_empty(), "Mirelle won't take armour")
	check(w.buy(0) and FieldState.marks == 240, "the Bottle-Cap Charm: 120")
	w.answer_equip(true)
	check((FieldState.equipped["accessory"] as Array).has("bottle_cap_charm"), "on, in the accessory slot")
	w.close()
	# The Inn.
	var pell: Combatant = d.people["pell"]
	check(pell.has_meta("save_terminal"), "Pell's the save point (the menu's Save works there)")
	FieldState.hp[0] = 5
	FieldState.pouch[Items.POTION] = 0
	FieldState.pouch[Items.ETHER] = 0
	FieldState.ap = [7]
	await d.stay_the_night(f)
	check(FieldState.marks == 240 and d.stayed, "a night: free (no Marks spent)")
	check(int(FieldState.hp[0]) == -1, "HP healed")
	check(int(FieldState.pouch[Items.POTION]) >= 1 and int(FieldState.pouch[Items.ETHER]) >= 1, "the pouch refilled")
	check(FieldState.ap == [7], "AP untouched")
	check(FieldState.respawn_entry == GeldastDecor.INN_ENTRY and FieldState.respawn_room.ends_with("geldast_town.tscn"), "a lost fight comes back to the inn")
	check(f.room.get_node_or_null("Entries/" + GeldastDecor.INN_ENTRY) != null, "the inn's entry exists")
	# Even with 10 Marks, resting at Pell's inn is free.
	FieldState.marks = 10
	d.stayed = false
	var lines: Array = []
	var asked := [0]
	var inn_done := [false]
	(func():
		await d.at_the_inn(f, pell)
		inn_done[0] = true).call()
	for k in 900:
		await process_frame
		if f.talk_ui.text != "" and (lines.is_empty() or lines.back() != f.talk_ui.text):
			lines.append(f.talk_ui.text)
		if not f.talk_ui.options.is_empty():
			asked[0] += 1
			f.talk_ui.pick(0)
		elif f.talk_ui.waiting:
			f.talk_ui.advance()
		if inn_done[0]:
			break
	check(lines.any(func(l): return l.contains("Name in the book")), "Pell's line")
	check(d.stayed and asked[0] == 1 and FieldState.marks == 10, "free stay with 10 Marks: rested, nothing paid")
	# Signing the book: slot 1.
	PrologueSave.delete("1")
	var signed := [false]
	(func():
		await d.sign_the_book(f)
		signed[0] = true).call()
	for k in 300:
		await process_frame
		if not f.talk_ui.options.is_empty():
			f.talk_ui.pick(0 if String(f.talk_ui.options[0]).begins_with("Slot") else 0)
		if signed[0]:
			break
	check(signed[0] and PrologueSave.exists("1"), "the book: saved in slot 1")
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
