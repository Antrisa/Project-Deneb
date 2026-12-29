extends RefCounted
## Tiny ground plants, kept on the grass side of the park and dome borders.
## The ground pass precedes water, placed floors, furrows and crops.
const Maps := preload("res://scripts/map_data.gd")
const ART := 16.0 / 24
const INK := {
	".": "2a412382", "s": "214433", "d": "295633", "g": "46762c", "m": "69a436",
	"l": "9ec746", "h": "ddde72", "p": "a24062", "r": "e17184", "a": "ffb598",
	"b": "645196", "u": "ae92ed", "w": "fff4db", "o": "ec9843", "y": "ffd769"
}
# Each sprig is anchored at the bottom of its leaves. The tallest is
# only half a tile so the ground cover cannot read as a harvestable crop.
const SPRIGS := [
	["    l    ", " h  m  l ", "  l g m  ", "   mgm   ", "  .dg..  "],
	["   l  ml ", " hlmmgm  ", "  mgdgml ", "   gdg   ", "  .ds..  "],
	["      hl    ", " l    lm  ml", " ml  mgg ll ", "  mg gg mg  ", "   dgmgdgml ", "  .dmgsggd. ", "   ...d...  "],
	["     w   ", " w  wyw  ", "wyw  og l", " o  lm g ", "  g  gml ", "   dgsd. ", "  ..s..  "],
	["   a      ", "  arr  ar ", " hrp  arrp", "  p lm p  ", "  g  g g l", " lml g gm ", "   gdgmd  ", "  ..sd..  "],
	["     u   ", "   u ub  ", "   buw   ", " l ubbl  ", " ml b gg ", "  ggmg  l", "   sdgmgg", "  ..sd.. "],
	["     o      ", "  y oyo     ", " oyo d  y   ", "  g  g oyo  ", "  gh m  d ll", " lmlgg lmgm ", "  mgdmgmdg  ", "  .dsggsd.  "],
	["         h  ", "  h   l  m  ", "  l   m  m  ", "  m l g  g  ", " lg m g  g l", "  g g g gd m", "  dmggg dgm ", "  .dgmdgds. ", "   ...s...  "],
]
static var _sprigs := []


static func _init_sprigs() -> void:
	for rows in SPRIGS:
		var art := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var c: String = rows[y][x]
				if c != " ":
					art.set_pixel(x, y, Color(INK[c]))
		_sprigs.append(ImageTexture.create_from_image(art))


static func _sow(n: Node2D, at: Vector2i, pick: int, side: Vector2i, t: int, depth: int) -> void:
	var pic: Texture2D = _sprigs[pick]
	var w := pic.get_width()
	var h := pic.get_height()
	var x := t - w / 2 if side.x == 0 else (depth if side.x < 0 else 24 - depth - w)
	var y := t - h / 2 if side.y == 0 else (depth if side.y < 0 else 24 - depth - h)
	n.draw_texture(pic, Vector2(at + Vector2i(clampi(x, 0, 24 - w), clampi(y, 0, 24 - h))))


static func paint(n: Node2D, key: String, rows: Array, part: Rect2i) -> void:
	if _sprigs.is_empty():
		_init_sprigs()
	var grass: Array = Maps.FLOOR_CONTACTS[key]
	# Work at the art resolution for these tiny sprites.
	n.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * ART)
	for y in range(maxi(1, part.position.y), mini(part.end.y, rows.size() - 1)):
		for x in range(maxi(1, part.position.x), mini(part.end.x, rows[0].length() - 1)):
			if grass[y][x] != "l":
				continue
			var at := Vector2i(x, y) * 24
			var roll := absi(x * 73856093 ^ y * 19349663 ^ x * y * 719)
			var flower := 3 + absi((x / 4 + 2 * (y / 3)) ^ (y / 4)) % 4
			for edge: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				var u := x + edge.x
				var v := y + edge.y
				if grass[v][u] == "l":
					continue
				var near: String = rows[v][u]
				var bank := near in "YO"
				var garden := key == "agri" and y >= 56
				var rock := near in "W#"
				if not (garden or bank or rock) and roll % 10 >= (5 if near == "a" else 2):
					continue
				_sow(n, at, 7 if bank and roll % 3 != 1 else roll % 3, edge, 6 + (roll >> 3) % 12, 2)
				if garden or ((rock or bank) and roll % 8 < 4):
					var accent := flower if roll % 4 != 0 else 1
					if garden and roll % 5 != 0:
						accent = (5 if x < 55 else 4) if roll % 3 else 3
					_sow(n, at, accent, edge, 6 if roll % 2 == 0 else 17, 5 + (roll >> 6) % 5)
					_sow(n, at, (roll >> 8) % 3, edge, 17 if roll % 2 == 0 else 6, 1)
	n.draw_set_transform_matrix(Transform2D.IDENTITY)
