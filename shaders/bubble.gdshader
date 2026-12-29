shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
// 비눗방울 실드: 테두리만 무지갯빛으로 보이는 투명한 구.

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	float hue = VIEW.y * 2.0 + NORMAL.x * 1.4 + TIME * 0.6;
	vec3 film = 0.72 + 0.28 * cos(6.2831 * (hue * 0.5 + vec3(0.0, 0.33, 0.62)));
	ALBEDO = film;
	EMISSION = film * rim * 0.55;
	ROUGHNESS = 0.05;
	ALPHA = clamp(0.08 + rim * 0.85, 0.0, 0.9);
}
