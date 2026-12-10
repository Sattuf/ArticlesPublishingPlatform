// المادة العامة للمجسّمات الملوّنة (الطائر، الوحوش، القرية):
// اللون من الرأس نفسه. ألفا أقل من 0.5 = جزء مضيء (عيون، نوافذ، نار).
shader_type spatial;
render_mode cull_back;

uniform float emission_strength = 2.2;
uniform float glow_boost = 0.0;

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float emi = 1.0 - step(0.5, COLOR.a);
	ALBEDO = c * (1.0 - emi * 0.6);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	EMISSION = c * emi * (emission_strength + glow_boost);
}
