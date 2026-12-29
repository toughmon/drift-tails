shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
// 연기와 물안개 한 덩이. 늘 카메라를 보는 네모에 뭉게뭉게한 가장자리를 그린다. 파티클의 나이에 따라 옅어진다.

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shade : source_color = vec3(0.62, 0.68, 0.78);
uniform float density = 0.85;

varying float v_seed;
varying float v_age;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	v_seed = fract(float(INSTANCE_ID) * 0.6180339);
	v_age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 q = UV * 0.3 + vec2(v_seed, v_seed * 7.3);
	float n = texture(grain, q).b;
	float a = smoothstep(1.0, 0.45, r + (0.5 - n) * 1.1);
	// 위에서 빛을 받는 둥근 덩어리
	float lit = clamp(0.62 - p.y * 0.38 + (n - texture(grain, q + vec2(0.0, 0.03)).b) * 2.5, 0.0, 1.0);
	ALBEDO = COLOR.rgb * mix(shade, vec3(1.0), lit);
	// 땅에 박힌 경계가 칼로 자른 듯 보이지 않게
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float soft = clamp((VERTEX.z - back.z / back.w) / 0.35, 0.0, 1.0);
	ALPHA = a * density * COLOR.a * soft * smoothstep(1.0, 0.35, v_age);
}
