extends "res://tools/shot.gd"

const CraftPanel := preload("res://src/client/ui/craft_panel.gd")
const Workshop := preload("res://src/shared/game/workshop.gd")
var only: PackedStringArray = []


func _frames(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await process_frame
	RenderingServer.render_loop_enabled = true


func _snap(name: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("SNAP ", name, " at ", Time.get_ticks_msec())


func _thing(item: String) -> Dictionary:
	for e: Dictionary in main.session.placed.things:
		if e.item == item:
			return e
	return {}


func _own(item: String) -> Dictionary:
	for e: Dictionary in main.placed.things:
		if e.item == item:
			return e
	return {}


func _open(item: String, recipe: String) -> void:
	main.hud.open_prop(_own(item))
	main.hud.bag.craft.choose_recipe(recipe)
	await _frames(12)
	main.hud.bag.craft.refresh_now()


func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	if shot_name != "oven":
		await super(shot_name, shot)
		return
	var craft = main.hud.bag.craft
	var shop = main.host.workshop
	var inv = main.host.player.inventory
	inv.take_all()
	main.session.clock.time_speed = 0.1
	# The materials lie in the chest by the furnaces (Stock).
	var box := {}
	for e: Dictionary in main.session.placed.things:
		if e.item == "tools:chest" and main.session.placed.center(e).distance_to(main.host.player.position) < 6.0:
			box = e
	print("chest: ", box.get("cell"), " slots ", box.items.slots.size() if not box.is_empty() else -1)
	for st in [["resources:clay", 90], ["materials:charcoal", 12], ["materials:copper_ore", 30], ["resources:log", 8], ["resources:branch", 6], ["tools:raw_pot", 3]]:
		box.items.add(st[0], st[1])
	for st in [["resources:branch", 4], ["resources:log", 2], ["materials:charcoal", 3]]:
		inv.add(st[0], st[1])
	for r in Crafting.RECIPES:
		if r.at in ["tools:kiln", "tools:forge", "tools:bloomery", "tools:workbench", ""] and r.level <= 4:
			shop.knowledge._known[r.id] = true
			main.workshop.knowledge._known[r.id] = true
	print("things: ", main.session.placed.things.map(func(e: Dictionary) -> Array: return [e.item, e.cell, e.lit]))
	print("stations: ", shop.stations().keys())
	var kiln := _thing("tools:kiln")
	var forge := _thing("tools:forge")
	var brick := Crafting.get_recipe("tools:brick")
	CraftPanel.look = "a"
	await _open("tools:kiln", "tools:brick")
	await _frames(200)
	craft.choose_recipe("tools:brick")
	await _snap("a1-empty")
	# Two slots of bricks half way, one of pots, one slot of bricks ready.
	kiln.items.add("materials:brick", 20)
	shop.start(brick, 20, "", Workshop.AS_BATCH)
	kiln.items.work(shop.alone_days(brick) * 0.6)
	shop.start(brick, 20, "", Workshop.AS_BATCH)
	kiln.items.work(shop.alone_days(brick) * 0.1)
	await _frames(12)
	craft.refresh_now()
	await _snap("a2-working")
	CraftPanel.look = "b"
	craft._as_batch = false
	craft.refresh_now()
	await _snap("b1-standing")
	craft._as_batch = true
	craft.refresh_now()
	await _snap("b2-batch")
	CraftPanel.look = "c"
	shop.start(brick, 30)
	shop.paused = false
	await _frames(12)
	craft.refresh_now()
	await _snap("c1-queue")
	shop.cancel_all()
	CraftPanel.look = "a"
	await _open("tools:forge", "tools:copper_bar")
	shop.start(Crafting.get_recipe("tools:copper_bar"), 10, "", Workshop.AS_BATCH)
	forge.items.work(shop.left_days(Crafting.get_recipe("tools:copper_bar")) * 0.3)
	await _frames(12)
	craft.refresh_now()
	await _snap("a3-forge")
	# The bloomery with little fire left, a bloom waiting longer than it burns; the kiln gone out.
	var bloomery := _thing("tools:bloomery")
	for st in [["materials:iron_ore", 30], ["materials:charcoal", 20]]:
		inv.add(st[0], st[1])
	await _open("tools:kiln", "tools:brick")
	main.session.placed.put_out(kiln)
	await _frames(12)
	craft.refresh_now()
	await _snap("a4-cold")
	main.session.placed.light(main.host.player, kiln)
	kiln.fuel = 120.0
	main.session.placed.fuel_changed.emit(kiln)
	await _frames(12)
	craft.refresh_now()
	await _snap("a5-short")
	main.hud.bag.show_chest(_own("tools:kiln"))
	await _frames(40)
	await _snap("d1-bag")
	main.hud.toggle_bag()
	await _frames(6)
	await _snap("e1-world")
