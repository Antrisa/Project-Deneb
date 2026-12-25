extends "res://tests/coop/session.gd"
# The turn of the season reaches both farms the same: withered in the open, growing in the bed, and both are told.

const AT := Vector2i(58, 32)


func run():
	await connect_both()
	world.day = 28                       # both of them: bedtime checks you agree what night it is
	if host:
		world.farm_season = "Spring"
		world.farm[AT] = {"crop": "crater_potato", "age": 1, "watered": 28}
		world.farm[AT + Vector2i.RIGHT] = {"crop": "crater_potato", "age": 1, "watered": 28, "bed": true}
	await until(func(): return world.farm.has(AT + Vector2i.RIGHT), "spring's crops on both farms")
	await barrier("sown")
	var today := 28
	world.link.going_to_bed()
	if host:
		await until(func(): return world.day == today + 1, "daybreak")
	else:
		await scene_changed
		game()
	await until(func(): return world.link.together(), "back together")
	check(world.day == 29 and world.farm_season == "Summer", "summer for both")
	check(world.farm[AT].get("dead", false) and not world.farm[AT + Vector2i.RIGHT].has("dead"), "same plots withered")
	check(world.season_news.contains("1 crop withered"), "both told: " + world.season_news)
	await barrier("morning")
	if not host:
		world._go_to("agri", AT + Vector2i.DOWN, false)
		world.player.scene_face(1)
		check(world.farm_target() == AT and world._try_harvest(), "guest clears it")
	await until(func(): return world.farm[AT].crop == "" and not world.farm[AT].has("dead"), "cleared on both")
	await finish()
