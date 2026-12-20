shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec3 sunlight;
varying float day;
void vertex() {
	day = smoothstep(-.18, .35, dot(NORMAL, sunlight));
}
void fragment() {
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
	ALBEDO = mix(vec3(.06,.27,.87), vec3(.36,.8,1.), rim);
	ALPHA = day * (.035 + .64 * rim);
}
