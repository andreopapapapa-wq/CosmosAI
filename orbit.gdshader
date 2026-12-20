shader_type sky;
uniform sampler2D atlas : source_color, filter_linear, repeat_enable;
uniform float vacuum = 0.0;
uniform vec3 sunlight;
uniform vec3 zenith = vec3(0.,1.,0.);

void sky() {
	vec3 d = EYEDIR;
	float elevation = max(dot(d, zenith), 0.);
	float daylight = smoothstep(-0.15, 0.15, dot(zenith, sunlight));
	vec3 air = mix(vec3(.76,.87,1.), vec3(.09,.34,.76), sqrt(elevation));
	float space = max(vacuum, 1. - daylight);
	vec3 col = air * (1. - space);
	if (space > .001) {
		float band = dot(d, normalize(vec3(.38,1.,-.28)));
		vec3 dust = vec3(.045,.054,.095) * exp(-18.*abs(band));
		col += space * (vec3(.004,.007,.018) + dust + texture(atlas, SKY_COORDS).rgb);
	}
	float arc = length(d - sunlight);
	col += vec3(1.,.88,.65) * (1. - smoothstep(.009,.012,arc) + .32*exp(-20.*arc));
	COLOR = col;
}
