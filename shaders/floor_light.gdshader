shader_type canvas_item;

// Only the coverage of each source matters. Leave the wall faces,
// painted exterior and structural shadows exactly where the bake put them.
uniform sampler2D walls : filter_nearest, repeat_disable;
uniform vec2 extent;
varying vec2 map_uv;
varying vec4 ink;

void vertex() {
	map_uv = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / extent;
	ink = COLOR;
}

void fragment() {
	float paper = 1.0 - texture(walls, map_uv).a;
	COLOR = vec4(ink.rgb, ink.a * texture(TEXTURE, UV).a * paper);
}
