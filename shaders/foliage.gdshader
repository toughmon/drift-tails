shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// 나무·덤불·풀. 잎은 얇은 조각이라 양면을 그리고, 노멀은 나무 모양을 따라 둥글게 넣어 둔다.
// UV.x = 바람에 흔들리는 정도 (m), UV.y = 줄기에서 잎끝까지 (0~1)
#include "res://shaders/surface_kinds.gdshaderinc"

uniform float wind = 1.0;

varying flat int v_kind;
varying vec2 v_uv;
varying float v_tip;

void vertex() {
	v_kind = kind_of(COLOR.a);
	COLOR.rgb = to_linear(COLOR.rgb);
	v_tip = UV.y;
	vec3 a = abs(NORMAL);
	v_uv = (a.x > a.z ? VERTEX.zy : VERTEX.xy) * vec2(1.0, -1.0) + float(INSTANCE_ID) * 1.37;
	if (UV.x > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float gust = 0.6 + 0.4 * sin(TIME * 0.7 + w.x * 0.04 + w.z * 0.03);
		vec3 push = vec3(sin(TIME * 2.1 + w.x * 0.35 + w.z * 0.2), sin(TIME * 3.3 + w.x * 0.9) * 0.35, cos(TIME * 1.7 + w.z * 0.4));
		VERTEX += (inverse(MODEL_MATRIX) * vec4(push * gust * UV.x * wind * length(MODEL_MATRIX[1].xyz), 0.0)).xyz;
	}
}

void fragment() {
	int k = v_kind;
	vec3 color = COLOR.rgb;
	if (k == LEAF) {
		NORMAL = FRONT_FACING ? NORMAL : -NORMAL; // 뒤집힌 노멀을 되돌려 앞뒤가 똑같이 밝다
		color *= mix(0.72, 1.12, v_tip);
		BACKLIGHT = color * 0.45;
		ROUGHNESS = 0.72;
		SPECULAR = 0.25;
	} else {
		vec4 d = texture(detail, vec3(v_uv / TILE_OF[k], LAYER_OF[k]));
		color *= d.b * 2.0;
		ROUGHNESS = ROUGH_OF[k];
		SPECULAR = SHINE_OF[k];
	}
	ALBEDO = color;
}
