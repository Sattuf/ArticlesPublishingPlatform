// السماء: تدرّج من الأفق إلى الأعلى، قرص الشمس (أو القمر)، ونجوم في الليل.
shader_type sky;

uniform vec3 top_color : source_color = vec3(0.35, 0.6, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.62, 0.85, 0.94);
uniform vec3 bottom_color : source_color = vec3(0.2, 0.35, 0.25);
uniform vec3 disc_color : source_color = vec3(1.0, 0.92, 0.75);
uniform float disc_size = 900.0;
uniform float night = 0.0;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c;
	if (d.y >= 0.0) {
		c = mix(horizon_color, top_color, smoothstep(0.0, 0.55, d.y));
	} else {
		c = mix(horizon_color, bottom_color, smoothstep(0.0, 0.25, -d.y));
	}
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += disc_color * (pow(s, disc_size) * 8.0 + pow(s, 10.0) * 0.22);
	}
	if (night > 0.01 && d.y > 0.0) {
		vec3 p = d * 220.0;
		float h = hash(floor(p));
		float star = step(0.9965, h) * (1.0 - smoothstep(0.0, 0.45, length(fract(p) - 0.5)));
		c += vec3(star * night * 1.6 * smoothstep(0.0, 0.2, d.y));
	}
	COLOR = c;
}
