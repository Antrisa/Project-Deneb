extends RefCounted
# Wallpaper for your quarters, and the gloak floors and paths (4 Dec 2026). Zachary, after the gloak furniture: "and
# some themed wallpapers and floors/paths for it too". Drawings in artwork/station/rooms/gloak.aseprite.
#
# Wallpaper: use a roll in a room of your own quarters and its walls take the paper; use the same roll there again
# to take it down (the roll comes back), or another to swap (the old roll comes back). Each room has its own paper,
# kept per flat in main.gd home_paper and shared in co-op (net.gd VALUES). How it's drawn: tools/bake_floor.py bakes a
# wall map for each version of the players' flats (art/lunar/wallmap_<key>.png: where the plain wall face shows, how
# far down the face, its shading, and its room), and shaders/wallpaper.gdshader draws the chosen papers from
# art/lunar/wallpapers.png over the baked walls (area.gd set_paper). Pictures, lamps, windows, the cornice lip and the
# foot line stay as they are.

# The wallpapers, in their order in art/lunar/wallpapers.png (each 48 x 48, a 2-tile wall face, side by side).
const PAPERS := ["gloak_panelling", "moonquilt_paper", "gloak_leaf_paper", "nightfall_stripe"]
const FACE_PX := 48

# A flat's rooms, as the wall map numbers them (its blue channel is 32 x 1 + the place in this string) and as
# home_paper keys them: the floor most of the room is laid with (tools/bake_floor.py ROOM_KINDS is the same string).
const ROOM_KINDS := "ohtaj"
# Floor -> the room it's in (the kitchen corner is the living room's).
const ROOM_OF := {"o": "o", "k": "o", "h": "h", "t": "t", "a": "a", "j": "j"}
const ROOM_NAMES := {"o": "living room", "h": "bedroom", "t": "washroom", "a": "spouse's room", "j": "child's room"}

# The gloak floors and paths: decorations like the floors in decor_data.gd (main.gd PLACEABLE), laid on the floor
# layer and walked over by everyone. Art in art/decor/<id>.png, 24 x 24.
const FLOORS := {
	"gloak_boards": {"art": "decor/gloak_boards", "w": 1, "h": 1, "name": "Gloak boards", "station": "", "decor": true, "deco": true, "walk": true, "floor": true},
	"gloak_herringbone": {"art": "decor/gloak_herringbone", "w": 1, "h": 1, "name": "Gloak herringbone", "station": "", "decor": true, "deco": true, "walk": true, "floor": true},
	"nightstone_pavers": {"art": "decor/nightstone_pavers", "w": 1, "h": 1, "name": "Nightstone pavers", "station": "", "decor": true, "deco": true, "walk": true, "floor": true},
	"gloak_chip_path": {"art": "decor/gloak_chip_path", "w": 1, "h": 1, "name": "Gloak chip path", "station": "", "decor": true, "deco": true, "walk": true, "floor": true},
}
