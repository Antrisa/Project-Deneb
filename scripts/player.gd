extends Node2D
# The player. Position is the point between the feet.

const Poses = preload("res://scripts/player_poses.gd")
const PilotArt = preload("res://scripts/pilot_art.gd")
const PilotMotion = preload("res://scripts/pilot_motion.gd")
const WalkCycle = preload("res://scripts/walk_cycle.gd")
const MapData = preload("res://scripts/map_data.gd")

const SPEED := 70.0
const CARRY_SPEED := 50.0
# The slow walk, as in Stardew (24 Nov): the residents' own pace (resident.gd SPEED). Holding Shift walks at it,
# and heart-event scenes always walk you at it, so you keep step with whoever you're walking beside.
const WALK_SPEED := 48.0
var speed_mult := 1.0               # drinks: Spacer fizz is faster, Anchor tonic slower (scripts/shops.gd)
var trail_mult := 1.0               # Wren's Trailblazer perk: quicker on Everlight's paths (main.gd sets it)
var gear_mult := 1.0                # what you wear: the survey boots' sprung soles (main.gd sets it, 2 Dec)

var world            # set by main.gd before entering the tree
var frozen := false
var remote := false    # another player's figure on this screen (co-op): no camera, and the keys don't move it
var _quiet := 0        # > 0 while one action runs inside another, so only the outer one is told to your partner
var _laser_told := 0.0             # seconds until the held laser is told to your partner again
var _remote_laser: Array = []      # a remote figure's laser: [target, icon, tool id], fired again each frame
var _remote_laser_time := 0.0      # for this long after their game last said so
var carrying := false
# Holding the selected hotbar item up over your head, as in Stardew (30 Nov; Zachary: "most things except
# furniture should follow the above head", seeds and food too; co-op players see what each other holds).
# main.gd _update_overhead picks the item; tools, weapons and anything you place are never held up.
var overhead_item := ""
var _overhead: Sprite2D

var _sprite: Sprite2D
var _action_body: Sprite2D
var _aim_walk: Sprite2D
var _water_arm: Sprite2D
@onready var _pilot := PilotMotion.new()
@onready var _pilot_tools := PilotMotion.new()
@onready var _pilot_aim := PilotMotion.new()
@onready var _pilot_sleeve := PilotMotion.new()
var _pilot_seat: PilotMotion
var _idle_seconds := 0.0
var _crate: Sprite2D
var _cam: Camera2D
var _walk_distance := 0.0
var _running := false
var _follow_goal := Vector2.INF
var _follow_speed := 0.0
var _follow_pause := 0.0
var _dir := 0            # column in the sprite sheet
var _last_phase := -1
var _slash: Sprite2D
var _beam: Line2D
var _beam_time := 0.0
var _tool: Sprite2D
var _tool_time := 0.0
# Tool textures have their grip at the centre. Each pose supplies a native hand position.
var _held: Sprite2D
var _held_kind := ""
var _gather_only := false
var _held_time := 0.0
var _held_facing := 0
var _held_length := 0.42
signal axe_contact
const CHOP_LENGTH := 0.45
# Four deliberate drawings, using the existing axe strip. The tree still
# receives its hit 238ms into the swing.
const CHOP_CONTACT := 0.238
const CHOP_ENDS := [0.085, CHOP_CONTACT, 0.365]
const CHOP_POSES := [Poses.GRIP, Poses.LIFT, Poses.STRIKE, Poses.RECOVER]
const CHOP_FRAMES := [0, 3, 5, 8]
# Grasp points within the four selected 80px woodcutting cells.
const CHOP_GRIPS := [
	[Vector2(40, 50), Vector2(37, 36), Vector2(43, 51), Vector2(38, 49)],
	[Vector2(40, 47), Vector2(42, 34), Vector2(38, 44), Vector2(38, 47)],
	[Vector2(36, 49), Vector2(44, 34), Vector2(31, 49), Vector2(37, 50)],
	[Vector2(43, 49), Vector2(35, 34), Vector2(48, 49), Vector2(42, 50)],
]
const AXE_SHEETS := {
	"axe": preload("res://art/woodcutting/axe_swing.png"),
	"steel_axe": preload("res://art/woodcutting/steel_axe_swing.png"),
}
const HELD_LEN := 0.42
const HELD_VIEWS := ["south", "north", "west", "east"]                 # by _dir
const HELD_GRIP := [Vector2(1, -9), Vector2(0, -12), Vector2(-4, -11), Vector2(4, -11)]   # hand on legacy 8-row sheets, by _dir
# Where the beam leaves the laser, from grips.csv, relative to the grip in art pixels (same for every tier).
const LASER_EMITTER := [Vector2(0, 12), Vector2(0, -13), Vector2(-17, -6), Vector2(17, -6)]
var _flash_time := 0.0
var _weapon: Sprite2D        # the spear or sword while it is being swung
var _spear_tex: Texture2D
var _sword_tex: Texture2D
var _weapon_tex := {}          # the Glare's Precursor sword and spear (9 Dec): kind -> texture
var _attack_time := 0.0
var _attack_kind := ""
var _attack_dir := Vector2.DOWN
var _attack_facing := 0

const ATTACK_LEN := 0.26
const HAND := Vector2(0, -11)

# Eating, as in Stardew: facing the screen, the food is held up over the head (the carry pose), dropped
# into the open mouth, and swallowed. The food and mouth sprites are made the first time they are needed.
const EAT_FOOD := "res://player_eating/ration_6.png"   # the ration has no inventory picture of its own
const EAT_HOLD := 0.45       # held up
const EAT_DROP := 0.15       # falling into the mouth
const EAT_CHEW := 0.12       # mouth still open
const EAT_GULP := 0.30       # mouth shut, a small nod as it goes down
const PALM_Y := (Poses.CARRY_Y - Poses.FOOT.y) * Poses.ART_SCALE
const EAT_MOUTH := Vector2i(11, 19)
var eating := false
var _eat_time := 0.0
var _eat_food: Sprite2D
var _eat_mouth: Sprite2D
var _eat_size := 1.0


func _ready() -> void:
	# A soft ground shadow at the feet (cozy art pass), added first so everything else draws over it.
	add_child(preload("res://scripts/prop_fx.gd").make_shadow(18, Vector2(0, 1), Vector2.ONE * (2.0 / 3.0)))
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://art/player.png")
	_sprite.hframes = 4      # columns: down, up, left, right
	_sprite.centered = false
	_sprite.position = Vector2(-8, -30)     # sprite frames are 16x32
	add_child(_sprite)
	_action_body = Sprite2D.new()
	_action_body.centered = false
	_action_body.hframes = 4
	_action_body.vframes = Poses.LEGACY_COUNT
	add_child(_action_body)
	_aim_walk = Sprite2D.new()
	_aim_walk.centered = false
	_aim_walk.hframes = 4
	_aim_walk.vframes = 4
	_aim_walk.visible = false
	add_child(_aim_walk)
	_water_arm = Sprite2D.new()
	_water_arm.centered = false
	_water_arm.hframes = 4
	_water_arm.vframes = Poses.WATER_ROWS.size()
	_water_arm.visible = false
	add_child(_water_arm)
	_pilot.setup(_sprite)
	_pilot_tools.setup(_action_body)
	_pilot_aim.setup(_aim_walk)
	_pilot_sleeve.setup(_water_arm)
	var fallback_actions: Texture2D = null
	if ResourceLoader.exists("res://art/player_actions.png"):
		fallback_actions = load("res://art/player_actions.png")
	set_sheet(_sprite.texture, fallback_actions)

	# The crate shown over the head while carrying (crate tile from tiles.png).
	_crate = Sprite2D.new()
	_crate.texture = load("res://art/tiles.png")
	var cell: int = _crate.texture.get_width() / int(MapData.TILE_COLUMNS)
	var crate_index: int = MapData.TILE_OBJ["c"]
	_crate.region_enabled = true
	_crate.region_rect = Rect2(crate_index * cell, cell, cell, cell)
	_crate.scale = Vector2(16.0 / cell, 16.0 / cell)
	_crate.centered = false
	_crate.position = Vector2(-8, -44)
	_crate.visible = false
	add_child(_crate)

	# The selected item held up over the head (set_overhead).
	_overhead = Sprite2D.new()
	_overhead.visible = false
	add_child(_overhead)

	# The swing effect for weapons. art/slash.png: frame 0 sword arc, frame 1 spear thrust.
	_slash = Sprite2D.new()
	_slash.texture = load("res://art/slash.png")
	_slash.hframes = 2
	_slash.scale = Vector2.ONE * (16.0 / _slash.texture.get_height())     # any size; shown 16 high
	_slash.visible = false
	add_child(_slash)

	# The mining laser's beam.
	_beam = Line2D.new()
	_beam.width = 1.5
	_beam.default_color = Color(1.0, 0.35, 0.3)
	_beam.visible = false
	add_child(_beam)

	# The tool or weapon shown in the hand while it is being used (a picture from art/items.png).
	_tool = Sprite2D.new()
	_tool.texture = load("res://art/items.png")
	_tool.region_enabled = true
	_tool.scale = Vector2.ONE * (16.0 / _tool.texture.get_height())     # icons can be any size
	_tool.visible = false
	add_child(_tool)

	_held = Sprite2D.new()
	_held.scale = Vector2.ONE * (2.0 / 3.0)       # one tool pixel = one player pixel
	_held.visible = false
	add_child(_held)

	# Weapon art is drawn pointing right with the grip at the left end, so it can be turned about the hand.
	_spear_tex = load("res://art/weapon_spear.png")
	_sword_tex = load("res://art/weapon_sword.png")
	_weapon_tex = {"spear": _spear_tex, "sword": _sword_tex,
		"precursor_spear": load("res://art/weapon_precursor_spear.png"), "precursor_sword": load("res://art/weapon_precursor_sword.png")}
	_weapon = Sprite2D.new()
	_weapon.centered = false
	_weapon.visible = false
	add_child(_weapon)

	_cam = Camera2D.new()
	_cam.position = Vector2(0, -8)
	_cam.zoom = Vector2.ONE * 1.5          # 640x360 screen, 24-pixel art at two-thirds: one art pixel per screen pixel
	add_child(_cam)
	if remote:
		_cam.enabled = false
	else:
		_cam.make_current()


func set_limits(size: Vector2i, headroom: int = 0) -> void:
	# A room smaller than the view (640x360 at 1.5x zoom: about 427x240 world units) is centred instead of
	# sitting in the top-left corner.
	var pad_x: int = maxi(0, (427 - size.x) / 2)
	var pad_y: int = maxi(0, (240 - size.y) / 2)
	_cam.limit_left = -pad_x
	_cam.limit_top = -pad_y - headroom
	_cam.limit_right = size.x + pad_x
	_cam.limit_bottom = size.y + pad_y
	_cam.reset_smoothing()


# The direction the player is facing, as a vector.
func facing() -> Vector2:
	var dirs: Array = [Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]
	var d: Vector2 = dirs[_dir]
	return d


func _icon_rect(icon: int) -> Rect2:
	var cell: float = _tool.texture.get_height()
	return Rect2(icon * cell, 0, cell, cell)


# The character screen replaces the whole walk sheet when a look changes.
func set_sheet(tex: Texture2D, actions: Texture2D = null) -> void:
	_sprite.frame = 0
	_sprite.texture = tex
	_sprite.vframes = WalkCycle.rows(tex)
	var step := WalkCycle.pose(_last_phase, _sprite.vframes) if is_walking() else 0
	_sprite.frame_coords = Vector2i(_dir, step)
	var frame_w: float = tex.get_width() / 4.0
	_sprite.scale = Vector2.ONE * (16.0 / frame_w)
	_action_body.frame = 0
	_action_body.texture = actions
	_water_arm.texture = null
	_aim_walk.texture = null
	if actions is Poses.ActionSheet:
		_water_arm.texture = actions.watering_arms
		_aim_walk.texture = actions.aim_walk
	elif actions != null and actions.resource_path == "res://art/player_actions.png":
		if ResourceLoader.exists("res://art/player_watering_arms.png"):
			_water_arm.texture = load("res://art/player_watering_arms.png")
		if ResourceLoader.exists("res://art/player_aim_walk.png"):
			_aim_walk.texture = load("res://art/player_aim_walk.png")
	if actions != null:
		_action_body.vframes = WalkCycle.rows(actions)
	_action_body.scale = _sprite.scale
	_pilot.bind(PilotMotion.walk_texture(tex))
	var native_poses := _pilot.visible and actions != null and _action_body.vframes == Poses.COUNT
	_pilot_tools.bind_action(native_poses)
	_pilot_aim.bind_action(native_poses)
	_pilot_sleeve.bind_action(native_poses)
	_idle_seconds = 0.0
	if sitting:
		_update_sitter()
	_refresh_body_pose()


# Holds an item out for a moment. icon is its position in art/items.png.
func show_tool(icon: int) -> void:
	_tell("show_tool", [icon])
	_cancel_aim()
	var spots: Array = [Vector2(6, -9), Vector2(6, -13), Vector2(-9, -12), Vector2(9, -12)]
	_tool.region_rect = _icon_rect(icon)
	_tool.scale = Vector2.ONE * (16.0 / _tool.texture.get_height())
	_tool.offset = Vector2.ZERO
	_tool.position = spots[_dir]
	_tool.rotation = 0.0
	_tool.flip_v = false
	_tool.flip_h = _dir == 2
	_behind(_tool, _dir == 1)
	_tool.visible = true
	_tool_time = 0.3


# The blaster held out in the hand, pointed where it fired (11 Dec; Z: "the blaster pistol is very glitched").
# It used to go through show_tool: the full 16-pixel icon, half your height, pinned at a fixed spot by your
# chest whatever the pose. Now the arm is held out (the BRACE pose), the pistol sits in that hand at a pistol's
# size, turned to the shot, and behind you when you face away. Returns the muzzle in the world, where the bolt
# leaves from.
const BLASTER_SCALE := 0.45                    # world pixels per icon pixel: about 10 wide
const BLASTER_GRIP := Vector2(8, 15)           # in the icon (24 × 24, pointing right): the hand on the grip
const BLASTER_MUZZLE := Vector2(23, 9)         # and the end of the barrel
const AIM_HOLD := 0.3
var _aim_time := 0.0
var _aim_facing := 0


func _cancel_aim() -> void:
	if _aim_time > 0.0:
		_aim_time = 0.0
		_tool_time = 0.0
		_tool.visible = false


func aim_blaster(aim: Vector2, icon: int) -> Vector2:
	_tell("aim_blaster", [aim, icon])
	if aim.length() < 0.01:
		aim = facing()
	var step := _sprite.frame_coords.y
	face(position + aim)
	_aim_facing = _dir
	_sprite.frame_coords = Vector2i(_dir, step)
	var hand: Vector2 = Poses.world_grip(Poses.BRACE, _dir) if _action_body.texture != null else HAND
	var angle := aim.angle()
	var left := absf(angle) > PI / 2.0
	_tool.region_rect = _icon_rect(icon)
	_tool.scale = Vector2.ONE * BLASTER_SCALE
	var cell: float = _tool.texture.get_height()
	var grip := BLASTER_GRIP - Vector2(cell, cell) * 0.5
	if left:
		grip.y = -grip.y
	_tool.offset = -grip                        # the grip turns about the hand
	_tool.position = hand
	_tool.rotation = angle
	_tool.flip_h = false
	_tool.flip_v = left
	_behind(_tool, _dir == 1)
	_tool.visible = true
	_tool_time = AIM_HOLD
	_aim_time = AIM_HOLD
	_refresh_body_pose()
	var muzzle := BLASTER_MUZZLE - BLASTER_GRIP
	if left:
		muzzle.y = -muzzle.y
	return position + _tool.position + (muzzle * BLASTER_SCALE).rotated(angle)


# Pushed back by a hit (stops at walls).
func knock(push: Vector2) -> void:
	for i in 3:
		var next: Vector2 = position + push / 3.0
		if not _blocked(next):
			position = next


# Blinks red for a moment after being hurt.
func flash() -> void:
	_tell("flash", [])
	_flash_time = 0.6


# Turns to face a point in the world.
func face(target: Vector2) -> void:
	var d: Vector2 = target - position
	if absf(d.x) > absf(d.y):
		_dir = 2 if d.x < 0.0 else 3
	else:
		_dir = 1 if d.y < 0.0 else 0
	_sprite.frame_coords = Vector2i(_dir, 0)


# Draws the mining laser's beam from the player to a point in the world for a moment.
func fire_laser(target: Vector2, icon: int, tool_id: String = "") -> void:
	if not remote and _laser_told <= 0.0:
		_laser_told = 0.08             # it's called every frame while you cut: your partner hears of it 12 times a second
		_tell("laser", [target, icon, tool_id])
	_quiet += 1
	_fire_laser(target, icon, tool_id)
	_quiet -= 1


func _fire_laser(target: Vector2, icon: int, tool_id: String) -> void:
	_cancel_aim()
	face(target + Vector2(0, 8))
	if tool_id != "" and tool_action(tool_id, "laser", target):
		return
	# Hold the laser in the hand, pointed at the vein, with the beam coming out of its tip.
	var hand: Vector2 = HAND + facing() * 5.0
	var aim: Vector2 = (target - position) - hand
	_tool.region_rect = _icon_rect(icon)
	_tool.scale = Vector2.ONE * (16.0 / _tool.texture.get_height())
	_tool.offset = Vector2.ZERO
	_tool.position = hand
	_tool.rotation = aim.angle()
	_tool.flip_h = false
	_tool.flip_v = absf(aim.angle()) > PI / 2.0
	_tool.visible = true
	_tool_time = 0.3
	_behind(_tool, _dir == 1)
	_behind(_beam, _dir == 1)
	_beam.clear_points()
	_beam.add_point(hand + aim.normalized() * 7.0)
	_beam.add_point(target - position)
	_beam.visible = true
	_beam_time = 0.18


# Held tool art has its grip in the centre of the texture.
func tool_action(tool_id: String, kind: String, beam_to: Vector2 = Vector2.INF) -> bool:
	_tell("tool_action", [tool_id, kind, beam_to])
	if kind == "chop" and AXE_SHEETS.has(tool_id):
		_start_held(AXE_SHEETS[tool_id], kind, CHOP_LENGTH)
		return true
	var path := "res://art/tools/%s/%s.png" % [tool_id, HELD_VIEWS[_dir]]
	if not ResourceLoader.exists(path):
		return false
	if kind == "laser" and _held_kind == kind and _held_time > 0.0 and _held_facing == _dir and _held.texture.resource_path == path:
		# Mining refreshes the target each tick. Let the initial recoil finish,
		# then hold steady until the button is released.
		_held_time = maxf(_held_time, 0.09)
	else:
		_start_held(load(path), kind, 0.49 if kind == "scythe" else HELD_LEN)
	if kind == "laser":
		var from: Vector2 = _held.position + LASER_EMITTER[_held_facing] * Poses.ART_SCALE
		_beam.clear_points()
		_beam.add_point(from)
		_beam.add_point(beam_to - position if beam_to != Vector2.INF else from + facing() * 10.0)
		_beam.visible = true
		_beam_time = 0.18 if beam_to != Vector2.INF else 0.08
		# Facing away, the laser is held in front of you: your body hides the beam as it hides the tool. It was
		# always drawn on top, so cutting a vein straight above you put the beam across the back of your head
		# (Zachary, 30 Nov, watching Loki mine).
		_behind(_beam, _held_facing == 1)
		if _held_facing != 1:
			_behind(_held, false)          # the tool stays over its own beam
	return true


func show_pickup(picture: Texture2D, gather_only := false) -> void:
	if picture != null:
		_gather_only = gather_only
		_start_held(picture, "pickup", 0.29 if gather_only else 0.62)


# Send the release with the pickup actions. Position packets arrive less
# often and can still describe the step just before a stationary harvest.
func put_away_pickup() -> void:
	if _held_time <= 0.0 or _held_kind != "pickup":
		return
	_held_time = 0.0
	_held.visible = false
	_refresh_body_pose()
	_tell("put_away_pickup", [])


func _start_held(picture: Texture2D, kind: String, duration: float) -> void:
	_cancel_aim()
	_tool.visible = false
	_held.frame = 0
	_held.hframes = 1
	_held.vframes = 1
	_held.texture = picture
	if kind == "chop":
		_held.hframes = picture.get_width() / 80
		_held.vframes = HELD_VIEWS.size()
	_held_kind = kind
	_held_facing = _dir
	_held_length = duration
	_held_time = duration
	_held.scale = Vector2.ONE * Poses.ART_SCALE
	_held.offset = Vector2.ZERO
	if kind == "pickup":
		var size := picture.get_size()
		_held.scale *= minf(1.0, minf(14.0 / size.x, 14.0 / size.y))
	_held.visible = true
	_behind(_held, _held_facing == 1 and kind != "pickup")
	if kind in ["water", "fill"] and _held_facing != 1:
		move_child(_water_arm, -1)
	_animate_held()
	_refresh_body_pose()


func _chop_frame() -> int:
	var time := _held_length - _held_time
	for i in CHOP_ENDS.size():
		if time < CHOP_ENDS[i]:
			return i
	return CHOP_ENDS.size()


func _held_pose() -> int:
	if _held_kind == "chop":
		return CHOP_POSES[_chop_frame()]
	var progress := 1.0 - _held_time / _held_length
	if _held_kind == "pickup" and _gather_only:
		# Reach and gather only. Every harvested item has its own flight.
		progress *= 0.42
	return Poses.tool_row(_held_kind, progress, _action_body.vframes if _action_body.texture != null else 0)


func _animate_held() -> void:
	if _held_kind == "chop":
		var frame := _chop_frame()
		_held.frame_coords = Vector2i(CHOP_FRAMES[frame], _held_facing)
		var grip: Vector2 = CHOP_GRIPS[_held_facing][frame]
		_held.position = Poses.world_grip(CHOP_POSES[frame], _held_facing) + (Vector2(40, 40) - grip) * Poses.ART_SCALE
		_held.rotation = 0.0
		_held.flip_v = false
		_behind(_held, _held_facing == 1)
		return
	var t := clampf(1.0 - _held_time / _held_length, 0.0, 1.0)
	var row := _held_pose()
	var side := -1.0 if _held_facing == 2 else 1.0
	var rows := _action_body.vframes if _action_body.texture != null else 0
	if rows >= Poses.PREVIOUS_COUNT:
		_held.position = Poses.world_grip(row, _held_facing, rows)
	else:
		var old_row: int = Poses.LEGACY_ROWS[row]
		_held.position = HELD_GRIP[_held_facing] + Vector2(0, -6 if old_row == 6 else 2 if old_row == 7 else 0)
	_held.rotation = 0.0
	_held.flip_v = false
	match _held_kind:
		"hoe":
			if _held_facing >= 2:
				# Lift slowly, accelerate through contact, then ease out.
				var angle := -1.48 * smoothstep(0.0, 0.31, t) + 1.91 * smoothstep(0.35, 0.53, t) - 0.43 * smoothstep(0.79, 1.0, t)
				_held.rotation = angle * side
			else:
				_held.flip_v = _held_facing == 0 and row == Poses.LIFT
		"water":
			_held.offset = -Poses.CAN_RIM[_held_facing] if rows == Poses.COUNT else Vector2.ZERO
			if rows == Poses.COUNT:
				var tip := smoothstep(0.43, 0.55, t) * (1.0 - smoothstep(0.73, 0.90, t))
				if _held_facing >= 2:
					var lift := smoothstep(0.10, 0.27, t) * (1.0 - smoothstep(0.38, 0.50, t))
					_held.rotation = side * (0.97 * tip - 0.12 * lift)
				else:
					_held.rotation = tip * (0.22 if _held_facing == 0 else -0.18)
			elif _held_facing >= 2:
				var tilt := smoothstep(0.06, 0.27, t) * (1.0 - smoothstep(0.76, 0.99, t))
				_held.rotation = 0.68 * tilt * side
		"fill":
			# filling the can at the tap (29 Nov): held out level in both hands, dipping a little as it gets heavier
			_held.offset = -Poses.CAN_RIM[_held_facing] if rows == Poses.COUNT else Vector2.ZERO
			_held.position.y += roundf(1.5 * t)
		"scythe":
			var sweep := -0.86 + 2.71 * smoothstep(0.20, 0.62, t) - 0.78 * smoothstep(0.78, 1.0, t)
			_held.rotation = sweep * (-side if _held_facing == 1 else side)
		"pickup":
			_held.visible = row == Poses.SHOW_ITEM
			_held.position = _on_palms(_held.texture, _held.scale.y, _held_facing)
		"laser":
			if _beam.visible and _beam.get_point_count() == 2:
				_beam.set_point_position(0, _held.position + LASER_EMITTER[_held_facing] * Poses.ART_SCALE)


# World position on the actual rotated can, sampled as each droplet leaves the spout.
func watering_spout() -> Vector2:
	if _held_kind != "water" or _held_time <= 0.0 or not _held.visible:
		return Vector2.INF
	return _held.to_global(_held.offset + Poses.CAN_SPOUT[_held_facing])


# Draws a held item behind the body (when facing away) or in front of it.
func _behind(item: Node, yes: bool) -> void:
	move_child(item, 0 if yes else get_child_count() - 1)


# Shows the weapon swing in the direction the player is facing.
func swing(kind: String) -> void:
	_tell("swing", [kind])
	_cancel_aim()
	_attack_kind = kind
	_attack_dir = facing()
	_attack_facing = _dir
	_attack_time = ATTACK_LEN
	var spear: bool = kind.ends_with("spear")      # (the Precursor spear stabs like the Zaa'sh one)
	_weapon.texture = _weapon_tex.get(kind, _spear_tex if spear else _sword_tex)
	# Weapon art can be any size: the spear is shown 7 high in the world, the sword 9.
	var weapon_scale: float = 2.0 / 3.0       # 24-pixel-grid art, like everything else
	_weapon.scale = Vector2(weapon_scale, weapon_scale)
	_weapon.offset = (Vector2(-3, -3.5) if spear else Vector2(-2, -4.5)) / weapon_scale
	_weapon.flip_v = _attack_dir.x < 0.0
	_weapon.visible = true
	_behind(_weapon, _dir == 1)
	# The crescent opens to the right in the sheet. Turn its bright
	# outer edge away from the player. The straight streak already points out.
	_slash.frame = 1 if spear else 0
	_slash.flip_h = not spear
	_slash.rotation = _attack_dir.angle()
	_animate_attack()


# The body's pose through a swing (23 Nov), from the tool poses: the sword is wound up, swept across
# and followed through, like the scythe; the spear is drawn back to the chest, thrust out at arm's
# length, and recovered.
func _attack_row() -> int:
	var k: float = 1.0 - clampf(_attack_time / ATTACK_LEN, 0.0, 1.0)
	if _attack_kind.ends_with("spear"):
		return Poses.GRIP if k < 0.3 else (Poses.FOLLOW if k < 0.75 else Poses.RECOVER)
	return Poses.WINDUP if k < 0.25 else (Poses.SWEEP if k < 0.55 else (Poses.FOLLOW if k < 0.8 else Poses.RECOVER))


# The lean is drawn into the shoulders. Leave the planted boots on the ground.
func _animate_attack() -> void:
	var k: float = 1.0 - clampf(_attack_time / ATTACK_LEN, 0.0, 1.0)
	var lean: float = sin(k * PI)
	var hand: Vector2 = HAND + _attack_dir * 3.0
	var posed := _action_body.texture != null and _action_body.vframes >= Poses.PREVIOUS_COUNT and not sitting
	if posed:
		hand = Poses.world_grip(_attack_row(), _attack_facing, _action_body.vframes)
	if _attack_kind.ends_with("spear"):
		_weapon.position = hand if posed else hand + _attack_dir * (lean * 13.0 - 7.0)
		_weapon.rotation = _attack_dir.angle()
	else:
		var sweep: float = lerpf(-1.4, 1.4, k)
		if _attack_dir.x < 0.0:
			sweep = -sweep
		_weapon.position = hand
		_weapon.rotation = _attack_dir.angle() + sweep
	var thrust := _attack_kind.ends_with("spear")
	_slash.visible = k >= (0.3 if thrust else 0.25) and k < 0.75
	_slash.position = _weapon.position + _attack_dir * (22.0 if thrust else 15.0)
	_sprite.position = Vector2(-8, -30)
	_refresh_body_pose()


# Use the bottom edge so even a short item meets the hands.
func _on_palms(picture: Texture2D, size: float, dir: int) -> Vector2:
	var lead := 0.0 if dir < 2 else (-Poses.ART_SCALE if dir == 2 else Poses.ART_SCALE)
	return Vector2(lead, PALM_Y - picture.get_height() * size * 0.5)


# Hold the selected item up. A blank id puts it away.
func set_overhead(item: String, picture: Texture2D = null) -> void:
	if item != overhead_item:
		_tell("set_overhead", [item])
	overhead_item = item
	if item != "":
		if picture == null:
			picture = load(EAT_FOOD)
		_overhead.texture = picture
		var size := picture.get_size()
		_overhead.scale = Vector2.ONE * Poses.ART_SCALE * minf(1.0, minf(14.0 / size.x, 14.0 / size.y))
	_refresh_body_pose()


func set_carrying(value: bool) -> void:
	if value != carrying:
		_tell("set_carrying", [value])
	carrying = value
	_crate.visible = value
	_refresh_body_pose()


# Plays the eating animation, facing the screen (1.02 s). look is the character-screen choices
# (scripts/player_maker.gd). Food is the
# item's picture; null uses the ration's.
# Returns false, changing nothing, if it can't play just now (sitting, carrying, or already eating).
func play_eating(look: Dictionary, food: Texture2D = null) -> bool:
	if eating or sitting or carrying or _action_body.texture == null:
		return false
	_cancel_aim()
	if food == null and ResourceLoader.exists(EAT_FOOD):
		food = load(EAT_FOOD)
	if _eat_food == null:
		_eat_mouth = Sprite2D.new()
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.set_pixel(0, 0, Color("3b1e22"))
		img.set_pixel(1, 0, Color("3b1e22"))
		img.set_pixel(0, 1, Color("b4505a"))
		img.set_pixel(1, 1, Color("9c3f4a"))
		_eat_mouth.texture = ImageTexture.create_from_image(img)
		_eat_mouth.centered = false
		_eat_mouth.scale = Vector2.ONE * Poses.ART_SCALE
		_eat_mouth.visible = false
		add_child(_eat_mouth)
		_eat_food = Sprite2D.new()
		_eat_food.visible = false
		add_child(_eat_food)
	var at: Vector2i = EAT_MOUTH
	_eat_mouth.position = Vector2(-8, -30) + Vector2(at) * Poses.ART_SCALE
	_eat_food.texture = food
	_eat_size = Poses.ART_SCALE
	if food != null:
		var size := food.get_size()
		_eat_size *= minf(1.0, minf(12.0 / size.x, 12.0 / size.y))
	_dir = 0
	_sprite.frame_coords = Vector2i(0, 0)
	eating = true
	_eat_time = 0.0
	_animate_eating()
	return true


func _animate_eating() -> void:
	var t := _eat_time
	var mouth := _eat_mouth.position + Vector2(1, 1) * Poses.ART_SCALE
	var held := _on_palms(_eat_food.texture, _eat_size, 0) if _eat_food.texture != null else Vector2.ZERO
	_eat_food.visible = _eat_food.texture != null and t < EAT_HOLD + EAT_DROP
	# let go at the end of the hold: it falls, shrinking into the mouth
	var k := clampf((t - EAT_HOLD) / EAT_DROP, 0.0, 1.0)
	_eat_food.position = held.lerp(mouth, k * k)
	_eat_food.scale = Vector2.ONE * _eat_size * lerpf(1.0, 0.45, k * k)
	_eat_mouth.visible = t >= EAT_HOLD and t < EAT_HOLD + EAT_DROP + EAT_CHEW
	var gulp := t >= EAT_HOLD + EAT_DROP + EAT_CHEW and t < EAT_HOLD + EAT_DROP + EAT_CHEW + 0.12
	_sprite.position = Vector2(-8, -30) + (Vector2(0, Poses.ART_SCALE) if gulp and not _pilot.visible else Vector2.ZERO)
	_eat_mouth.modulate = _sprite.modulate
	_eat_food.modulate = _sprite.modulate
	_refresh_body_pose()


# The gear page takes its standing picture from the first row of the active walk sheet.
func front_sheet() -> Texture2D:
	return _sprite.texture


# A bubble over the player's head (overhead_emotes/), picked on the datapad's emote page (V).
var _emote = null
func show_emote(id: StringName, from_wheel: bool = false) -> void:
	_tell("show_emote", [String(id), from_wheel])
	if from_wheel:
		world.sfx("emote_" + String(id), 1.0, -4.0)
	if _emote == null:
		if not ResourceLoader.exists("res://overhead_emotes/overhead_emote.tscn"):
			return
		_emote = load("res://overhead_emotes/overhead_emote.tscn").instantiate()
		_emote.scale = Vector2.ONE * (2.0 / 3.0)       # 24-pixel art; its foot sits just above the 32-tall sprite
		add_child(_emote)
	_emote.show_story(id, 1.4)


func _look_colour(look: Dictionary, key: String) -> Color:
	var hex: String = str(look.get(key, ""))
	return Color.html(hex) if Color.html_is_valid(hex) else Color.WHITE


func _eating_done() -> void:
	eating = false
	_eat_food.visible = false
	_eat_mouth.visible = false
	_sprite.position = Vector2(-8, -30)
	_refresh_body_pose()


func _process(delta: float) -> void:
	_laser_told = maxf(0.0, _laser_told - delta)
	if remote and _remote_laser_time > 0.0:
		_remote_laser_time -= delta
		_fire_laser(_remote_laser[0], int(_remote_laser[1]), str(_remote_laser[2]))
	if _attack_time > 0.0:
		_attack_time -= delta
		_animate_attack()
		if _attack_time <= 0.0:
			_weapon.visible = false
			_sprite.position = Vector2(-8, -30)
			_refresh_body_pose()
	if _tool_time > 0.0:
		_tool_time -= delta
		if _tool_time <= 0.0:
			_tool.visible = false
	if _aim_time > 0.0:
		_aim_time -= delta
		if _aim_time <= 0.0:
			_refresh_body_pose()
	if _held_time > 0.0:
		var before := _held_time
		_held_time -= delta
		var contact_at: float = CHOP_LENGTH - CHOP_CONTACT
		if _held_kind == "chop" and before > contact_at and _held_time <= contact_at:
			axe_contact.emit()
		_animate_held()
		if _held_time <= 0.0:
			_held.visible = false
	if _flash_time > 0.0:
		_flash_time -= delta
		_sprite.modulate = Color(1.0, 0.45, 0.45) if int(_flash_time * 16.0) % 2 == 0 and _flash_time > 0.0 else Color.WHITE
	if _beam_time > 0.0:
		_beam_time -= delta
		_beam.default_color = Color(1.0, 0.35, 0.3) if int(_beam_time * 40.0) % 2 == 0 else Color(1.0, 0.85, 0.8)
		if _beam_time <= 0.0:
			_beam.visible = false
	if eating:
		_eat_time += delta
		if _eat_time >= EAT_HOLD + EAT_DROP + EAT_CHEW + EAT_GULP:
			_eating_done()
		else:
			_animate_eating()
	_move_player(delta)
	if is_walking() or eating or carrying or _held_time > 0.0 or _attack_time > 0.0 or _aim_time > 0.0 or _tool_time > 0.0 or overhead_item != "":
		_idle_seconds = 0.0
	else:
		_idle_seconds += delta
	_refresh_body_pose()


func _move_player(delta: float) -> void:
	if scene_walking:
		return              # a heart-event scene is walking the player (scene_step)
	if remote:
		return              # another player's figure: remote_follow moves it
	if frozen or eating or sitting:
		_stop_walking()
		return

	# As in Stardew, a tool swing or an attack plants your feet until it's done; the poses have
	# standing legs, so walking through them slid you along like a moonwalk (23 Nov).
	if (_held_time > 0.0 and _held_kind != "pickup") or _attack_time > 0.0:
		_stop_walking()
		return

	var dir: Vector2 = world.gamepad.walk(delta) if world.get("gamepad") != null \
			else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		_stop_walking()
		return
	# A controller stick pushed part of the way walks slowly; otherwise it is full speed (26 Dec).
	var strolling: bool = dir.length() < 0.6
	dir = dir.normalized()
	if _held_time > 0.0 and _held_kind == "pickup":
		put_away_pickup()

	if absf(dir.x) > absf(dir.y):
		_dir = 2 if dir.x < 0.0 else 3
	else:
		_dir = 1 if dir.y < 0.0 else 0

	var start := position
	# put down somewhere already on a wall's picture (an old save, a door): let them walk off it
	var faces := not _blocked(position)
	var base: float = CARRY_SPEED if carrying else SPEED
	if strolling or Input.is_action_pressed("walk_slow"):
		base = minf(base, WALK_SPEED)
	var speed: float = base * speed_mult * trail_mult * gear_mult
	var step: Vector2 = dir * speed * delta
	var next_x: Vector2 = position + Vector2(step.x, 0)
	if not _blocked(next_x, faces, step.x != 0.0):
		position = next_x
	else:
		dir.x = 0.0
	var next_y: Vector2 = position + Vector2(0, step.y)
	if not _blocked(next_y, faces, step.y != 0.0):
		position = next_y
	else:
		dir.y = 0.0

	if position == start:
		_stop_walking()
		return
	# A diagonal against a wall becomes a straight step. Face the
	# open direction while sliding, even if the blocked input was stronger.
	if dir.y == 0.0:
		_dir = 2 if dir.x < 0.0 else 3
	elif dir.x == 0.0:
		_dir = 1 if dir.y < 0.0 else 0
	# Advance by the unblocked part of this step. Subtracting map positions
	# loses precision on large maps and puts footfalls a frame behind NPCs.
	var distance := speed * delta * dir.length()
	_running = base == SPEED
	_walk_distance = fmod(_walk_distance + distance, WalkCycle.STRIDE)
	var beat := WalkCycle.phase(_walk_distance)
	_sprite.frame_coords = Vector2i(_dir, WalkCycle.pose(beat, _sprite.vframes))
	if beat != _last_phase and beat % 2 == 0:
		world.footfall(position)
	_last_phase = beat


func scene_halt() -> void:
	_stop_walking()


func _stop_walking() -> void:
	_running = false
	_walk_distance = 0.0
	_last_phase = -1
	_sprite.frame_coords = Vector2i(_dir, 0)


# The walk sprite remains the source of direction, contact row, and the datapad picture.
func _refresh_body_pose() -> void:
	var visible_body := not sitting
	var can_pose := visible_body and _action_body.texture != null
	var row := -1
	var dir := _dir
	var aim_step := 0
	if can_pose and eating:
		# the hands stay up while the food falls
		if _eat_time < EAT_HOLD + (0.0 if _pilot.visible else EAT_DROP):
			row = 0
			dir = 0
	elif can_pose and _attack_time > 0.0 and _action_body.vframes >= Poses.PREVIOUS_COUNT:
		row = _attack_row()
		dir = _attack_facing
	elif can_pose and _aim_time > 0.0 and _action_body.vframes >= Poses.PREVIOUS_COUNT:
		# Aim stays put as movement changes direction. The hands drop one
		# art pixel on the two contacts, in sync with the custom walk layers.
		row = Poses.BRACE
		dir = _aim_facing
		if _aim_walk.texture != null:
			aim_step = _sprite.frame_coords.y
		_tool.position = Poses.world_grip(row, dir)
		if aim_step in [1, 2]:
			_tool.position.y += Poses.ART_SCALE
	elif can_pose and carrying:
		row = _sprite.frame_coords.y
	elif can_pose and _held_time > 0.0:
		row = _held_pose()
		dir = _held_facing
		if _action_body.vframes == Poses.LEGACY_COUNT:
			row = Poses.LEGACY_ROWS[row]
	elif can_pose and overhead_item != "":
		row = _sprite.frame_coords.y        # the carry rows follow the walking legs
	_aim_walk.visible = aim_step > 0
	if _aim_walk.visible:
		_aim_walk.frame_coords = Vector2i(dir, aim_step - 1)
		_aim_walk.transform = _sprite.transform
		_aim_walk.modulate = _sprite.modulate
	_action_body.visible = row >= 0 and aim_step == 0
	_sprite.visible = visible_body and row < 0
	if row >= 0:
		_action_body.frame_coords = Vector2i(dir, row)
		_action_body.position = _sprite.position
		_action_body.modulate = _sprite.modulate
	var water_index := Poses.WATER_ROWS.find(row) if _held_kind in ["water", "fill"] else -1
	_water_arm.visible = water_index >= 0 and dir != 1 and _water_arm.texture != null
	if _water_arm.visible:
		_water_arm.transform = _action_body.transform
		_water_arm.modulate = _action_body.modulate
		_water_arm.frame_coords = Vector2i(dir, water_index)
	if _overhead != null:
		var holding := overhead_item != "" and not carrying and not eating and row >= 0 and row <= 4 and _held_time <= 0.0
		_overhead.visible = holding
		if holding:
			var lift := Poses.ART_SCALE if row in [1, 2] else 0.0
			_overhead.position = _on_palms(_overhead.texture, _overhead.scale.y, dir) + Vector2(0, lift)
			_overhead.z_index = 0
	if carrying and _crate != null:
		# The two contact frames lower the hands by one native pixel.
		var bob := Poses.ART_SCALE if row in [1, 2] else 0.0
		_crate.position.x = -8.0
		_crate.position.y = PALM_Y - 16.0 + bob if can_pose else -44.0
	if _pilot.visible:
		_refresh_pilot()


func _refresh_pilot() -> void:
	if sitting:
		if _pilot_seat != null and _pilot_seat.visible:
			_pilot_seat.frame = PilotMotion.idle_row(_idle_seconds, true) - PilotArt.SIT
		return
	if not _sprite.visible:
		return
	var row := _sprite.frame_coords.y
	if eating:
		var bite := _eat_time - EAT_HOLD
		if bite < EAT_DROP:
			row = PilotArt.RELEASE
		elif bite < EAT_DROP + EAT_CHEW:
			row = PilotArt.BITE
		elif bite < EAT_DROP + EAT_CHEW + .095:
			row = PilotArt.CHEW
		elif bite < EAT_DROP + EAT_CHEW + .20:
			row = PilotArt.GULP
		else:
			row = PilotArt.SMILE
	elif _running and row > 0 and not scene_walking:
		row = PilotArt.RUN + row - 1
	elif row == 0 and not is_walking():
		row = PilotMotion.idle_row(_idle_seconds, false, not frozen and not scene_walking and _tool != null and not _tool.visible)
	_pilot.frame_coords = Vector2i(_sprite.frame_coords.x, row)


# faces: also keep off the tile in front of a wall below you, where the wall's picture is drawn (it
# stands a tile tall above its own tile), so you don't walk on top of the walls on a room's south side.
func _blocked(p: Vector2, faces: bool = true, moving: bool = false) -> bool:
	for off in [Vector2(-5, -6), Vector2(5, -6), Vector2(-5, 0), Vector2(5, 0)]:
		var corner: Vector2 = p + off
		if world.solid_at(corner):
			if moving and world.has_method("touched_barrier"):
				world.touched_barrier(corner)
			return true
		if faces and world.has_method("wall_face_at") and world.wall_face_at(corner):
			return true
		if world.has_method("person_in_way") and world.person_in_way(corner, position):
			return true
	return false

# Keep the seat anchor and any chair back in player space. A gear change
# can refresh the sitter without replaying the action on the network.
const SIT_HIP := 36          # art row of the hips in a standing frame
var sitting := false
var _sit_sprite: Sprite2D
var _seat_hip := Vector2.ZERO
var _seat_hide := INF


func set_sitting(value: bool, direction: int = 0, hip: Vector2 = Vector2.ZERO, hide_below: float = INF) -> void:
	# (the last one is where you are now: main.gd partner_did puts your partner's copy of you there first)
	_tell("set_sitting", [value, direction, hip, hide_below, position])
	_cancel_aim()
	sitting = value
	_idle_seconds = 0.0
	_dir = direction
	_stop_walking()
	if value:
		_seat_hip = hip - position
		_seat_hide = hide_below - position.y
		if _sit_sprite == null:
			_sit_sprite = Sprite2D.new()
			_sit_sprite.centered = false
			_sit_sprite.scale = Vector2.ONE * Poses.ART_SCALE
			add_child(_sit_sprite)
			_pilot_seat = PilotMotion.new()
			_pilot_seat.setup(_sit_sprite)
		_update_sitter()
	if _sit_sprite != null:
		_sit_sprite.visible = value
	_refresh_body_pose()


func _update_sitter() -> void:
	var built := _sit_picture(_dir)
	var img: Image = built[0]
	var hip_x: float = built[1]
	var at := (_seat_hip - Vector2(hip_x, SIT_HIP) * Poses.ART_SCALE).round()
	if _seat_hide < INF:
		var keep := clampi(floori((_seat_hide - at.y) / Poses.ART_SCALE), 0, img.get_height())
		if keep < img.get_height():
			img.fill_rect(Rect2i(0, keep, img.get_width(), img.get_height() - keep), Color.TRANSPARENT)
	_sit_sprite.texture = ImageTexture.create_from_image(img)
	_sit_sprite.position = at
	if _pilot.visible:
		var keep_rows := 32 if _seat_hide == INF else floori(_seat_hide - at.y)
		_pilot_seat.sit_from(_pilot.texture, _dir, keep_rows)
	else:
		_pilot_seat.bind(null)


# [picture, hip x]. Older packs still derive this from the standing frame.
func _sit_picture(face: int) -> Array:
	if _pilot.visible:
		var rect := Rect2i(face*16, PilotArt.SIT*32, 16, 32)
		return [PilotArt.portrait(_pilot.texture.get_image().get_region(rect)), 12.0]
	var sheet: Image = _sprite.texture.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	sheet.convert(Image.FORMAT_RGBA8)
	var fw := int(sheet.get_width() / 4)
	var fh := int(sheet.get_height() / _sprite.vframes)
	var stand := sheet.get_region(Rect2i(face * fw, 0, fw, fh))
	if face < 2:
		var out := Image.create(fw, fh, false, Image.FORMAT_RGBA8)
		out.blit_rect(stand, Rect2i(0, 0, fw, SIT_HIP + 2), Vector2i.ZERO)
		# from behind, the legs go forward under the seat or table, out of sight
		if face == 0:
			out.blit_rect(stand, Rect2i(0, SIT_HIP + 4, fw, fh - SIT_HIP - 4), Vector2i(0, SIT_HIP + 2))
		return [out, _middle(stand, SIT_HIP)]
	# Sideways: worked out facing right, then mirrored for left. The legs stick straight out along the
	# seat (23 Nov): the front of the legs, from the hips down, is turned a quarter, so the shins face
	# the ceiling and the boots stand up at the far end.
	if face == 2:
		stand.flip_x()
	var w := fw + 12
	var side := Image.create(w, fh, false, Image.FORMAT_RGBA8)
	side.blit_rect(stand, Rect2i(0, 0, fw, SIT_HIP + 2), Vector2i.ZERO)
	var knees := _opaque(stand, SIT_HIP + 2)
	var front: int = knees[knees.size() - 1] if not knees.is_empty() else fw / 2
	for y in range(SIT_HIP + 2, SIT_HIP + 5):          # the seat of the trousers, on the cushion
		for x in _opaque(stand, y):
			if x < front - 1:
				side.set_pixel(x, y, stand.get_pixel(x, y))
	for y in range(SIT_HIP, fh - 2):
		for x in _opaque(stand, y):
			if x < front - 4 and y < SIT_HIP + 6:
				continue     # the back of the legs is out of sight; the whole boot shows
			var nx: int = front - 1 + (y - SIT_HIP)
			var ny: int = SIT_HIP + (front - x)
			if ny >= 0 and ny < fh and nx >= 0 and nx < w:
				side.set_pixel(nx, ny, stand.get_pixel(x, y))
	var hip_x := _middle(stand, SIT_HIP)
	if face == 2:
		side.flip_x()
		hip_x = w - 1 - hip_x
	return [side, hip_x]


func _opaque(img: Image, y: int) -> Array:
	var xs := []
	for x in img.get_width():
		if img.get_pixel(x, y).a > 0.0:
			xs.append(x)
	return xs


func _middle(img: Image, y: int) -> float:
	var xs := _opaque(img, y)
	return img.get_width() / 2.0 if xs.is_empty() else (float(xs[0]) + float(xs[xs.size() - 1])) / 2.0


# ---------------------------------------------------------------- heart-event scenes (scripts/cutscene.gd)
var scene_walking := false


# Face 0 down, 1 up, 2 left, 3 right.
func scene_face(dir: int) -> void:
	_dir = dir
	_sprite.frame_coords = Vector2i(_dir, 0)


# Consume a frame of the whole path at resident pace. Waiting for the next
# frame to acknowledge each tile made the player drift behind their partner.
func scene_step(points: Array, delta: float) -> bool:
	_running = false
	var step := WALK_SPEED * delta
	var remaining := step
	while remaining > 0.0 and not points.is_empty():
		var target: Vector2 = points[0]
		var heading := target - position
		var length := heading.length()
		if length > 0.5:
			if absf(heading.x) > absf(heading.y):
				_dir = 2 if heading.x < 0.0 else 3
			else:
				_dir = 1 if heading.y < 0.0 else 0
		if length <= remaining + 0.001:
			position = target
			points.pop_front()
			remaining = maxf(0.0, remaining - length)
		else:
			position = position.move_toward(target, remaining)
			remaining = 0.0
	if step > remaining:
		_walk_distance = fmod(_walk_distance + (step - remaining), WalkCycle.STRIDE)
		var beat := WalkCycle.phase(_walk_distance)
		_sprite.frame_coords = Vector2i(_dir, WalkCycle.pose(beat, _sprite.vframes))
		if beat != _last_phase and beat % 2 == 0:
			world.footfall(position)
		_last_phase = beat
	return points.is_empty()


# ---------------------------------------------------------------- co-op (scripts/net.gd)

# What your figure does is shown on your partner's screen too (main.gd player_did): the tool or weapon, which way
# you face, and what it's aimed at.
func _tell(what: String, args: Array) -> void:
	if remote or _quiet > 0 or world == null or not world.has_method("player_did"):
		return
	world.player_did(what, args, _dir)


# Walking now (for your partner's copy of you).
func is_walking() -> bool:
	return _last_phase != -1


# Walk to each new sample at a steady speed. On a late packet, hold the
# last drawing briefly. Advancing on a timer here would play footfalls
# in place. After a longer stall return to the standing pose.
func remote_follow(target: Vector2, dir: int, moving: bool, delta: float) -> void:
	var gap := position.distance_to(target)
	var jump := gap > 64.0
	if jump:
		position = target
		_follow_goal = target
		_follow_speed = 0.0
	elif target != _follow_goal or (_follow_speed == 0.0 and gap > 0.0):
		_follow_goal = target
		_follow_speed = gap / WalkCycle.POSE_INTERVAL
	var start := position
	if gap > 0.0 and not jump:
		var reach := _follow_speed * delta
		# Resolve sub-pixel rounding on the last frame of the sample.
		position = target if gap <= reach + 0.001 else position.move_toward(target, reach)
	if (_held_time > 0.0 and _held_kind != "pickup") or _attack_time > 0.0 or eating or sitting:
		_stop_walking()
		return
	_dir = dir
	var moved := start.distance_to(position)
	if moved > 0.0 and (moving or is_walking()):
		_follow_pause = 0.0
		# The peer already sends distances at fixed intervals. Keep the same
		# contact phase on a change of pace, including across a late sample.
		_running = not carrying and _follow_speed > (WALK_SPEED + SPEED) * 0.5
		_walk_distance = fmod(_walk_distance + moved, WalkCycle.STRIDE)
		_last_phase = WalkCycle.phase(_walk_distance)
	elif moving and not jump and is_walking():
		_follow_pause += delta
		if _follow_pause > 2.0 * WalkCycle.POSE_INTERVAL:
			_stop_walking()
			return
	else:
		_stop_walking()
		return
	_sprite.frame_coords = Vector2i(_dir, WalkCycle.pose(_last_phase, _sprite.vframes))


# Another player's figure holds the mining laser on a vein: fired again every frame, as their own game does,
# for a fifth of a second after it last said so.
func remote_laser(target: Vector2, icon: int, tool_id: String) -> void:
	_remote_laser = [target, icon, tool_id]
	_remote_laser_time = 0.22
