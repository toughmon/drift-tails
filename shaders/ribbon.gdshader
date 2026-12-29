shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// 꼬리 리본. UV.x = 지난 시간, UV.y = 폭 방향, UV2.x = 부스트로 타오르는 정도.

void fragment() {
	float d = abs(UV.y - 0.5) * 2.0;
	vec3 calm = mix(COLOR.rgb, vec3(1.0), smoothstep(0.64, 0.0, d) * 0.35);
	// 타오를 때: 하얀 심지, 레이서의 빛깔, 양옆에 가는 빛줄기
	float core = smoothstep(0.5 - UV.x * 0.42, 0.08, d);
	float streak = smoothstep(0.07, 0.0, abs(d - 0.76));
	vec3 hot = mix(COLOR.rgb, vec3(1.0), max(core * 0.92, streak * 0.7));
	float gap = 1.0 - 0.75 * smoothstep(0.1, 0.03, abs(d - 0.6));
	ALBEDO = pow(mix(calm, hot, UV2.x), vec3(2.2)) * (1.0 + UV2.x * 0.35);
	ALPHA = COLOR.a * smoothstep(1.0, 0.84, d) * mix(1.0, gap, UV2.x);
}
