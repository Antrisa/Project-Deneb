shader_type canvas_item;
// Wallpaper in your quarters (4 Dec 2026; scripts/home_style_data.gd). Drawn over the baked walls, on the wall map
// art/lunar/wallmap_<key>.png that tools/bake_floor.py makes for each version of the players' flats:
//   red    how far down the 2-tile wall face this pixel is (0 at the top, 1 at the foot)
//   green  the baked wall's shading here (x 1.25), so the paper is lit and shaded like the wall it covers
//   blue   the room the face belongs to (32 x its number in home_style_data.gd ROOM_KINDS, 0 for none)
//   alpha  where the plain wall shows (no lip, foot line, window, picture or lamp)
// Everything is looked up per art pixel, so the paper stays crisp pixel art.
uniform sampler2D papers : filter_nearest;      // art/lunar/wallpapers.png: each paper 48 x 48, side by side
uniform vec2 map_size = vec2(1296.0, 648.0);     // the wall map's size in art pixels
// each room's wallpaper: its place in papers, or -1 for the wall as built (rooms 1-5 as in ROOM_KINDS)
uniform float room1 = -1.0;
uniform float room2 = -1.0;
uniform float room3 = -1.0;
uniform float room4 = -1.0;
uniform float room5 = -1.0;
uniform float face_px = 48.0;

void fragment() {
	ivec2 p = ivec2(floor(UV * map_size));
	vec4 m = texelFetch(TEXTURE, p, 0);
	if (m.a < 0.5) { discard; }
	int room = int(round(m.b * 255.0 / 32.0));
	float idx = -1.0;
	if (room == 1) { idx = room1; }
	else if (room == 2) { idx = room2; }
	else if (room == 3) { idx = room3; }
	else if (room == 4) { idx = room4; }
	else if (room == 5) { idx = room5; }
	if (idx < 0.0) { discard; }
	int f = int(face_px);
	int v = clamp(int(round(m.r * (face_px - 1.0))), 0, f - 1);
	int u = p.x - (p.x / f) * f;
	vec3 c = texelFetch(papers, ivec2(int(idx) * f + u, v), 0).rgb;
	COLOR = vec4(c * m.g * 1.25, 1.0);
}
