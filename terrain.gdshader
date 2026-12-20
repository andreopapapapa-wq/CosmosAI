shader_type spatial;
render_mode cull_disabled;
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
void fragment() {
	float far_view = smoothstep(500., 6000., length(VERTEX));
	float ocean = smoothstep(.08,.38,COLOR.b-COLOR.g);
	vec3 ground = texture(soil, UV).rgb;
	ALBEDO = mix(ground, COLOR.rgb, far_view);
	ROUGHNESS = mix(.94,.24,ocean*far_view);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15*(1.-far_view);
}
