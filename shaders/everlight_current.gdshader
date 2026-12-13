shader_type canvas_item;
// The map painter reserves exact art pixels after painting the bridges,
// overhanging flowers, docks and lamp light. Animate only those pixels.
uniform vec2 art_size;
uniform bool moonlit = false;

float hash(vec2 p) {
	vec3 t = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	t += dot(t, t.yzx + 33.33);
	return fract((t.x + t.y) * t.z);
}

void fragment() {
	vec3 zone = texture(TEXTURE, UV).rgb;
	if (max(max(zone.r, zone.g), zone.b) < 0.5) { discard; }
	vec2 p = floor(UV * art_size);
	float t = floor(TIME * 12.0) / 12.0;
	vec3 light = moonlit ? vec3(.57,.80,1.0) : vec3(.85,1.0,.99);
	float alpha = 0.0;
	if (zone.r > .5 && zone.g > .5) {
		// Tongues of the fire turn yellow and fade to orange as they rise.
		float phase = hash(floor(p / vec2(5.0,9.0))) * 8.0;
		float pulse = sin(t * 7.0 + phase + p.y * .22);
		light = mix(vec3(1.0,.32,.02),vec3(1.0,.98,.56),step(.0,pulse));
		alpha = abs(pulse) * .48;
	} else if (zone.g > .5) {
		// Ribbons falling at different speeds. Half-pixel offsets would
		// smear the light on the painted streams, so step in whole pixels.
		float seed = hash(vec2(floor(p.x/3.0),1.0));
		float row = mod(p.y - floor(t*(61.0 + 42.0*seed)) + floor(seed*47.0),45.0);
		float length_px = 3.0 + floor(seed * 12.0);
		alpha = (1.0 - step(length_px,row)) * (.14 + seed * .32);
		if (mod(p.x,3.0) < 1.0) { alpha *= .45; }
	} else if (zone.b > .5) {
		// The pool churns in little broken rows across the base of the fall.
		float surge = hash(floor(p/vec2(6.0,2.0)) + vec2(0.0,floor(t*6.0)));
		alpha = step(.54,surge) * (.08 + .32*surge);
	} else {
		// Long quiet intervals between moving ripples and brief glints.
		float row = floor(p.y/7.0);
		float seed = hash(vec2(row,3.0));
		float band = mod(p.x + floor(t*(2.0+seed*6.0)) + floor(seed*174.0),72.0);
		float pulse = sin(t*1.9 + seed*55.0 + floor(p.x/40.0));
		if (mod(p.y,7.0)==floor(seed*7.0) && band<floor(6.0+pulse*5.0)) {
			alpha = .09 + .18 * max(0.0,pulse);
		}
		vec2 cell = floor(p/vec2(41.0,31.0));
		float phase = hash(cell);
		vec2 offset = abs(mod(p,vec2(41.0,31.0))-floor(vec2(5.0+phase*30.0,4.0+hash(cell.yx)*22.0)));
		float peak = sin(t*(1.6+phase) + phase*52.0);
		if (peak>.92 && min(offset.x,offset.y)==0.0 && max(offset.x,offset.y)<=floor((peak-.92)*28.0)) {
			alpha=max(alpha,(peak-.92)*8.0);
		}
	}
	COLOR = vec4(light,alpha);
}
