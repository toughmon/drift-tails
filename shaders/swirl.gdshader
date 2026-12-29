shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// 카트를 휘감는 바람 줄기. 머리 쪽이 진하고 꼬리로 갈수록 사라진다.

instance uniform vec4 tint : source_color = vec4(0.36, 0.95, 0.75, 1.0);

void fragment() {
	float edge = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y);
	float core = smoothstep(0.35, 0.0, abs(UV.y - 0.5));
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.55);
	ALPHA = tint.a * edge * smoothstep(0.0, 0.7, UV.x) * smoothstep(1.0, 0.93, UV.x);
}
