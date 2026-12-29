shader_type spatial;
render_mode blend_mix, cull_back, shadows_disabled, unshaded;
// 바람 구슬. 어느 쪽에서 봐도 소용돌이가 정면으로 보인다.
// INSTANCE_CUSTOM.x = 크기(0이면 안 보임), .y = 위상.

uniform bool is_ring = false;

varying float v_show;
varying float v_near; // 카메라 코앞에서는 시야를 가리지 않게 흐려진다
varying float v_phase;

void vertex() {
	float t = TIME + INSTANCE_CUSTOM.y * 6.2831;
	if (is_ring) {
		float c = cos(t * 2.4);
		float s = sin(t * 2.4);
		VERTEX.xz = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xz;
	}
	VERTEX *= INSTANCE_CUSTOM.x;
	VERTEX.y += sin(t * 2.0) * 0.12;
	v_show = INSTANCE_CUSTOM.x;
	v_near = smoothstep(3.0, 6.5, length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz));
	v_phase = t;
}

void fragment() {
	vec3 mint = vec3(0.02, 0.72, 0.46);
	vec3 pale = vec3(0.86, 1.0, 0.95);
	if (is_ring) {
		ALBEDO = pale;
		ALPHA = 0.85 * step(0.02, v_show) * v_near;
	} else {
		vec3 n = normalize(NORMAL);
		float r = length(n.xy);
		float a = atan(n.y, n.x);
		float wave = sin(a * 2.0 + r * 8.0 - v_phase * 4.5);
		float swirl = smoothstep(0.2, 0.55, wave) * smoothstep(0.92, 0.7, r);
		float rim = smoothstep(0.72, 1.0, r);
		ALBEDO = mix(mint, pale, max(swirl, rim * 0.8));
		ALPHA = clamp(0.78 + rim * 0.22 + swirl * 0.4, 0.0, 1.0) * step(0.02, v_show) * v_near;
	}
}
