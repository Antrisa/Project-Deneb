shader_type canvas_item;
// Roofs and crowns are part of the painting and again on the foreground.
// Leave the floor alone and let the walking character show through.
uniform vec2 feet = vec2(-1000.0);
uniform bool rooted = false;
varying vec2 world;
varying float in_front;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	in_front = (!rooted || MODEL_MATRIX[3].y > feet.y) ? 1.0 : 0.0;
}

void fragment() {
	vec2 pixel = floor(world * 1.5) / 1.5;
	vec2 offset = (pixel - feet + vec2(0.0,13.0)) / vec2(11.0,18.0);
	float reveal = 1.0 - smoothstep(.76,1.22,length(offset));
	COLOR.a *= 1.0 - in_front * reveal * .83;
}
