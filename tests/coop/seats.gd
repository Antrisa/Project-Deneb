extends "res://tests/coop/session.gd"
## Both players meet at every pair of stools, then swap sides.
## Exercise real proximity selection and the networked seat pose.

func table(area: String, centre: Vector2i, left: bool):
	var side := Vector2i.LEFT if left else Vector2i.RIGHT
	var at := centre + side
	var approach := at + Vector2i.UP
	var partner := centre - side
	var label := "%s %s %s" % [area, centre, left]
	var other = world.players[other_id]
	var avatar = other.avatar
	world._go_to(area, approach, false)
	world.player.face(world._feet(at))
	var stood: Vector2 = world.player.position
	var near: Vector2 = world._feet(partner + Vector2i.UP)
	await until(func(): return other.area == area and other.pos == near, "arrived " + label)
	world._place_others(0.1)
	check(not world.player._blocked(stood), "open approach " + label)
	var facing := 3 if left else 2
	var seat: Dictionary = world.seat_for(area, at)
	var remote: Dictionary = world.seat_for(area, partner)
	check(seat.get("dir") == facing and remote.get("dir") == 5 - facing, "NPCs face each other " + label)
	var target = world._nearest_thing()
	var ready: bool = target != null and target.kind == "seat" and target.name.begins_with("Bar stool")
	check(ready, "can select stool " + label)
	var sync := "%s_%d_%d_%s" % [area, centre.x, centre.y, left == host]
	await barrier("Stand" + sync)
	if not ready:
		quit(1)
		return
	world._interact(target)
	check(world.seated and world.player.sitting and world.player._dir == facing, "sitting " + label)
	check(world.player.position.x == roundf(seat.hip.x), "hips on local stool " + label)
	await until(func(): return avatar.sitting, "partner sitting " + label, 5)
	world._place_others(0.1)
	check(avatar._dir == 5 - facing and avatar._sit_sprite.visible, "face partner " + label)
	check(avatar.position.x == roundf(remote.hip.x), "hips on partner stool " + label)
	await barrier("Sit" + sync)
	world._stand_from_seat()
	check(world.player.position == stood and not world.player.frozen, "stand up " + label)
	await until(func(): return not avatar.sitting, "partner up " + label, 5)
	await barrier("Done" + sync)


func run():
	await connect_both()
	world.minutes = 720
	var total := 0
	for area in ["main", "hotel", "bar"]:
		var map = world.MapData
		var fixtures: Array = map.CONCOURSE_PROPS if area == "main" else map.AREA_PROPS[area]
		for p in fixtures:
			if p[0] != "bar_table":
				continue
			var at := Vector2i(p[1] + int(p[3] / 2), p[2] + p[4] - 1)
			await table(area, at, host)
			await table(area, at, not host)
			total += 1
	check(total == 13, "all thirteen tables")
	await finish()
