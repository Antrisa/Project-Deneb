shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The sun rests just above the western horizon. A warm key on brighter
// planes, cooler skylight in shade. The village clock never drives either.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec3 land = textureLod(scene, SCREEN_UV, 0.0).rgb;
	float luma = dot(land, vec3(.32,.49,.19));
	float west = clamp(1.0 - SCREEN_UV.x * .76 - SCREEN_UV.y * .24, 0.0, 1.0);
	float light = smoothstep(.16,.74,luma + (west - .5) * .10);
	float warm = max(land.r - land.b, 0.0);
	float green = smoothstep(.0,.14,land.g * 1.19 - land.r) * smoothstep(.02,.22,land.g - land.b);
	float evening = smoothstep(.10,.43,warm);
	vec3 shade = land * vec3(.78,.70,.945) + vec3(.076,.021,.13);
	vec3 peach = land * vec3(.90,.90,.90) + vec3(.092,.008,.04);
	vec3 col = mix(shade,peach,light);
	// Retain dark contours and distinguish the blue of open water.
	col.r += .047 * evening * (1.0 - green);
	col.g += .078 * green;
	col.r -= .057 * green;
	col.b += .031 * evening;
	col.b += .052 * (1.0 - light) * smoothstep(.13,.5,land.b);
	col = mix(land,col,.50 + .50 * smoothstep(.02,.18,luma));
	float haze = .100*west*west + .012*(1.0-SCREEN_UV.y);
	col = mix(col,vec3(1.0,.31,.32),haze);
	COLOR = vec4(col,1.0);
}
