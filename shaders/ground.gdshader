// الأرض: لونان يمتزجان بضجيج ناعم حتى لا تبدو مسطّحة، وساحة فاتحة حول القرية.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 col_a : source_color = vec3(0.24, 0.48, 0.27);
uniform vec3 col_b : source_color = vec3(0.34, 0.57, 0.31);
uniform vec3 clearing_col : source_color = vec3(0.6, 0.72, 0.4);
uniform vec2 village = vec2(0.0, -99999.0);
uniform float clearing_r = 40.0;

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(wpos.xz * 0.025) * 0.65 + noise(wpos.xz * 0.12) * 0.35;
	vec3 c = mix(col_a, col_b, smoothstep(0.25, 0.8, n));
	float d = length(wpos.xz - village);
	c = mix(clearing_col, c, smoothstep(clearing_r - 8.0, clearing_r + 4.0, d + noise(wpos.xz * 0.3) * 6.0));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
