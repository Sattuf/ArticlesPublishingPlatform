// غيمة العاصفة: رمادية داكنة، تومض بالبرق أحياناً.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 base : source_color = vec3(0.29, 0.3, 0.42);
uniform float flash = 0.0;

void fragment() {
	ALBEDO = base * (0.8 + 0.4 * COLOR.r);
	ROUGHNESS = 1.0;
	EMISSION = vec3(0.75, 0.8, 1.0) * flash * 2.5;
}
