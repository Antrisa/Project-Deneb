extends "res://tests/coop/session.gd"
## Rebuild the guest scene slowly on both arrival and the next morning.
## Only the loading client stops polling. The host keeps running as usual.
var loads := 0


func game():
	super.game()
	if not host:
		world.tree_exiting.connect(_slow_load, CONNECT_ONE_SHOT)


func _slow_load():
	if not Net.pending.is_empty():
		loads += 1
		OS.delay_msec(8000)


func run():
	await connect_both()
	var today: int = world.day
	var guest: int = other_id if host else world.me.id
	check(world.players.has(guest) and world.link.together(), "guest joined after loading")
	if not host:
		check(loads == 1, "arrival was delayed")
		world._give("stone", 13 - world._own("stone"))
	await barrier("Bedtime")
	world.link.going_to_bed()
	if host:
		await until(func(): return world.day == today + 1, "both slept")
	else:
		await scene_changed
		game()
		check(loads == 2, "morning was delayed")
	await until(func(): return world.link.together() and world.datapad.pad.page == "Recap", "both back")
	check(world.day == today + 1, "one day elapsed")
	check(world.players.has(guest) and world.players[guest].items.get("stone") == 13, "same guest and inventory")
	await barrier("Awake")
	if not host:
		world.shipping["moon_wheat"] = 4
		world.link._send_changes()
	await until(func(): return world.shipping.get("moon_wheat") == 4, "shipping still shared")
	await finish()
