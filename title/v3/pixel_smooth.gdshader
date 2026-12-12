// Pixel art that moves and turns smoothly without blurring (Z, 12 Dec: "fighter still moves kinda stiff").
// Each texel stays a crisp block; only its outermost screen pixel blends with the next one, so the sprite can sit
// between pixels and lean without whole rows popping or dropping out. Needs linear filtering on the sprite.
shader_type canvas_item;

// In fragment(), COLOR already has the plain texture sample multiplied in, so keep the tint from vertex().
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 px = UV * size;
	vec2 seam = floor(px + 0.5);
	vec2 d = max(fwidth(px), vec2(1e-4));
	px = seam + clamp((px - seam) / d, -0.5, 0.5);
	COLOR = texture(TEXTURE, px / size) * tint;
}
