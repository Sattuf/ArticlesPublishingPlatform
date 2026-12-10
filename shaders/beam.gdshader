// عمود الضوء الذهبي فوق القرية: يُرى من بعيد ولا يتأثر بالضباب.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.82, 0.35);
uniform float strength = 1.0;
uniform float half_height = 110.0;

varying float vy;

void vertex() {
	vy = VERTEX.y;
}

void fragment() {
	float rim = pow(abs(dot(NORMAL, VIEW)), 1.4);
	float h = clamp((vy + half_height) / (2.0 * half_height), 0.0, 1.0);
	float fade = (1.0 - h) * smoothstep(0.0, 0.04, h);
	ALBEDO = color * strength * rim * (0.25 + 0.9 * fade);
}
