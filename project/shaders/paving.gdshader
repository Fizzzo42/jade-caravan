shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 stone : source_color = vec3(0.66, 0.6, 0.52);
uniform vec3 earth : source_color = vec3(0.6, 0.5, 0.38);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 t = wp.xz / vec2(1.6, 1.1);
	t.x += floor(t.y) * 0.5;
	vec2 f = fract(t);
	float edge = smoothstep(0.0, 0.06, f.x) * smoothstep(1.0, 0.94, f.x) * smoothstep(0.0, 0.08, f.y) * smoothstep(1.0, 0.92, f.y);
	float n = texture(noise, floor(t) * 0.137).r;
	float avenue = 1.0 - smoothstep(4.0, 5.0, abs(wp.x));
	float plaza = 1.0 - smoothstep(9.0, 11.0, length(wp.xz - vec2(0.0, 4.0)));
	float paved = max(max(avenue, plaza), 1.0 - smoothstep(3.0, 4.0, abs(wp.z + 8.0)) * step(abs(wp.x), 20.0));
	vec3 col = mix(earth * (0.9 + texture(noise, wp.xz * 0.3).r * 0.2), stone * (0.85 + n * 0.3) * mix(0.6, 1.0, edge), paved);
	ALBEDO = col; ROUGHNESS = 1.0;
}
