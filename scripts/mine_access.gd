extends RefCounted

## Fixed railings and the ladder pit live in tools/caves.py. The last
## column slides open across the tracks when the crew gets clearance.
# The fence at x=5 also seals the one-tile landing at x=4. Nothing
# should spawn or drop on the far side before the gate is opened.
const FENCE := Rect2i(4, 24, 2, 4)
const MOUTH := Rect2i(2, 23, 4, 6)
const LOCKED := preload("res://art/lunar/shaft_fence.png")
const OPEN := preload("res://art/lunar/shaft_mouth.png")
const LUNCH_SEAT := Vector2i(56, 29)
var picture: Sprite2D
var front: Sprite2D
var target: Dictionary
var _last_contact := ""
var _last_touch_ms := 0


# Sort the well and apron below the player, the near rail above their feet.
# Both use exactly the same crop seam in the two states of the fence.
func mount(world, sprite: Sprite2D) -> void:
	picture = sprite
	front = sprite.duplicate()
	front.region_enabled = true
	front.region_rect = Rect2(0, 124, 96, 44)
	front.offset.y = -44
	world.actors.add_child(front)
	world.area_sprites.append([front, "mine"])
	picture.region_enabled = true
	picture.region_rect = Rect2(0, 0, 96, 124)
	picture.position.y -= 5 * world.TILE
	picture.offset.y += 5 * 24
	refresh(world.caverns_open)


func refresh(open: bool) -> void:
	if is_instance_valid(picture):
		picture.texture = OPEN if open else LOCKED
		front.texture = picture.texture
	if not target.is_empty():
		target.hint = "Go down into the Caverns" if open else "Check the cavern gate"


# Old saves may be inside the old gallery or sitting on a locked pad.
# Only correct a spawn, never move a walking player on contact.
func arrival(world, tile: Vector2i) -> Vector2i:
	if MOUTH.has_point(tile) and (tile.x < 4 or tile.y in [23, 28] or not world.caverns_open):
		return Vector2i(7, 26)
	match restriction(world, tile):
		"tunnels":
			return tile + Vector2i.DOWN
		"lake":
			return tile + Vector2i.UP
	return tile


func restriction(world, tile: Vector2i) -> String:
	if FENCE.has_point(tile) and not world.caverns_open:
		return "shaft"
	var pad: Array = world.warps["mine"].get(tile, [])
	if not pad.is_empty():
		if pad[0] == "tunnels" and world.weapon == "":
			return "tunnels"
		if pad[0] == "lake" and not world._sea_open():
			return "lake"
	return ""


# Only report a live attempt to cross a boundary. Collision probes, projectiles
# and navigation queries must never play audio or open dialogue.
func touch(world, locked: String) -> void:
	if locked.is_empty():
		return
	var now := Time.get_ticks_msec()
	var held := locked == _last_contact and now - _last_touch_ms < 950
	_last_contact = locked
	_last_touch_ms = now
	if held:
		return
	match locked:
		"shaft":
			world._toast("Cavern gate locked. Check the gate for clearance.")
		"tunnels":
			world._toast("North tunnels closed. See Vzz'ket at the cavern gate for gear.")
		"lake":
			world._toast("Flooded stair sealed. The lower galleries are still underwater.")
	world.sfx("deny")


func at_post(world) -> bool:
	var guard = world._resident_named("Vzz'ket")
	return (
		world.current_area == "mine"
		and is_instance_valid(guard)
		and guard.area == "mine"
		and guard.visible
		and not guard.away
		and guard._act != "sleep"
		and guard._settled
		and guard.position.distance_to(world._feet(Vector2i(8, 27))) <= 2.5 * world.TILE
	)


func notice(world) -> void:
	var text := "Access closed until Job signs off on the north tunnels."
	if world.job_quest >= 5:
		if world.mail_days.has("vzzket_caverns"):
			text = "Clearance pending. Meet Vzz'ket here when he's back on duty."
		else:
			text = "Tunnel work signed off. Check the morning post for clearance."
			if not world.mail_due.has("vzzket_caverns"):
				world.send_mail("vzzket_caverns", 1)
	world._say("Cavern gate", [text])
