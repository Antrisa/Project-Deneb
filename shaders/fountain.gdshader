shader_type canvas_item;

// Keep the pedestal and falling water solid below the back rim. Only
// the upper bowl and lantern can eclipse someone on the path behind it.
uniform float cover : hint_range(0.0, 1.0) = 0.0;
varying float relative_y;

void vertex() {
	relative_y = VERTEX.y * MODEL_MATRIX[1].y;
}

void fragment() {
	float upper = 1.0 - smoothstep(-45.0, -24.0, relative_y);
	COLOR.a *= 1.0 - 0.84 * cover * upper;
}
