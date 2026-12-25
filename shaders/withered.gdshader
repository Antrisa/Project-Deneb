shader_type canvas_item;
// A withered crop (scripts/agri_terrain.gd): its own drawing in dry straw browns, light and shade kept.

void fragment() {
	float l = dot(COLOR.rgb, vec3(0.35, 0.5, 0.15));
	COLOR.rgb = mix(vec3(0.16, 0.10, 0.07), vec3(0.86, 0.72, 0.48), clamp(l * 1.35, 0.0, 1.0));
}
