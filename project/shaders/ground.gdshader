shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 sand : source_color = vec3(0.68, 0.55, 0.37);
uniform vec3 grass : source_color = vec3(0.46, 0.53, 0.27);
uniform vec3 dirt : source_color = vec3(0.56, 0.42, 0.28);
uniform vec3 road : source_color = vec3(0.72, 0.60, 0.44);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wp.xz * 0.012).r;
	float n2 = texture(noise, wp.xz * 0.09).r;
	float n3 = texture(noise, wp.xz * 0.5).r;
	// greener near town and the reeds in the west, sandier towards the southern dunes
	float g = smoothstep(0.38, 0.62, n) * (1.0 - smoothstep(70.0, 115.0, wp.z)) + smoothstep(-15.0, -45.0, wp.x) * 0.35;
	vec3 col = mix(sand, grass, clamp(g, 0.0, 0.85));
	col = mix(col, dirt, smoothstep(0.58, 0.85, n2) * 0.55);
	float rd = 1.0 - smoothstep(2.6, 3.8, abs(wp.x + sin(wp.z * 0.06) * 3.0 * smoothstep(34.0, 50.0, wp.z)));
	col = mix(col, road, rd * step(29.0, wp.z) * 0.85);
	col *= 0.9 + n3 * 0.2;
	ALBEDO = col; ROUGHNESS = 1.0;
}
