// الأشجار: لون كل شجرة يأتي من بيانات النسخة (INSTANCE_CUSTOM)، والأوراق تتمايل قليلاً مع الريح.
// ألفا لون الرأس تحدد الجزء: 1 = أوراق (تتلوّن وتتمايل)، 0.5 = صخر ملوّن (يتلوّن ولا يتمايل)، 0 = لون ثابت.
shader_type spatial;
render_mode diffuse_lambert;

uniform float wind = 1.0;
uniform vec3 snow : source_color = vec3(1.0);
uniform float snow_amount = 0.0;

varying vec3 v_col;

void vertex() {
	float tw = step(0.25, COLOR.a);
	float sw = step(0.75, COLOR.a);
	vec3 tint = mix(vec3(1.0), INSTANCE_CUSTOM.rgb, tw);
	v_col = COLOR.rgb * tint;
	float h = max(VERTEX.y - 0.25, 0.0);
	float ph = INSTANCE_CUSTOM.a * 6.2831;
	VERTEX.x += sin(TIME * 1.3 + ph) * 0.035 * h * sw * wind;
	VERTEX.z += cos(TIME * 1.1 + ph) * 0.025 * h * sw * wind;
	// قمم بيضاء للعوالم الثلجية (على الأوراق والصخور الملوّنة)
	float top = smoothstep(0.5, 0.85, NORMAL.y) * tw * snow_amount;
	v_col = mix(v_col, snow, top);
}

void fragment() {
	ALBEDO = pow(v_col, vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
