shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
varying float axial;
void vertex() { axial = .5 - VERTEX.y; }
void fragment() {
	float x = clamp(axial, 0., 1.);
	float core = max(dot(NORMAL, VIEW), 0.);
	float wave = sin(33.*x - TIME*26. + 1.3*sin(TIME*37.));
	vec3 hot = mix(vec3(.18,.55,1.), vec3(.95,1.,1.), core);
	ALBEDO = mix(hot, vec3(1.,.32,.055), smoothstep(.12,.78,x));
	ALPHA = (1.-x*x) * (.32+.68*core) * (.85+.15*wave);
}
