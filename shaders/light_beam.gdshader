shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled;
// 스포트라이트 빛줄기: 위는 진하고 아래로 갈수록 옅다.
// 원뿔의 먼 쪽 면만 그려서, 빛 속에 선 레이서가 뿌옇게 덮이지 않는다.

uniform vec3 color : source_color = vec3(1.0, 0.95, 0.8);
uniform float strength = 0.3;

void fragment() {
	float facing = pow(abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = color;
	ALPHA = strength * facing * (1.0 - UV.y * 0.8) * smoothstep(0.0, 0.05, UV.y);
}
