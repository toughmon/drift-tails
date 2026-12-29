shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// 타이어 자국. UV2.x = 찍힌 시각, now 와의 차이만큼 옅어진다.

uniform float now = 0.0;
uniform float life = 5.0;
uniform vec3 tint : source_color = vec3(0.07, 0.07, 0.1);

varying float fade;

void vertex() {
	fade = clamp(1.0 - (now - UV2.x) / life, 0.0, 1.0);
	if (fade <= 0.0) {
		VERTEX = vec3(0.0); // 다 지워진 자국은 그리지 않는다
	}
}

void fragment() {
	float across = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = tint;
	ALPHA = COLOR.a * across * min(fade * 1.6, 1.0) * 0.5;
}
