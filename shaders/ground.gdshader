shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// 땅. 평평한 곳은 풀·낙엽·눈, 가파른 곳은 바위, 물가는 모래로 픽셀마다 나눠 칠한다.
#include "res://shaders/surface_kinds.gdshaderinc"

uniform float flat_layer = 1.0;
uniform float flat_tile = 2.4;
uniform float flat_bump = 0.9;
uniform vec3 flat_a : source_color = vec3(0.47, 0.67, 0.24);
uniform vec3 flat_b : source_color = vec3(0.37, 0.56, 0.19);
uniform vec3 flat_c : source_color = vec3(0.6, 0.74, 0.32);
uniform vec3 steep_a : source_color = vec3(0.76, 0.67, 0.53);
uniform vec3 steep_b : source_color = vec3(0.58, 0.5, 0.42);
uniform float steep_from = 0.27; // 1 - 노멀의 y
uniform vec3 shore : source_color = vec3(0.93, 0.85, 0.64);
uniform float shore_y = -1000.0;
uniform float flat_rough = 0.88;
uniform float glitter = 0.0;

varying vec3 v_pos;
varying vec3 v_normal;

void vertex() {
	VERTEX += vec3(0.0); // 깊이 단계도 이 셰이더로 그린다 (이유는 surface.gdshader)
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(v_normal);
	vec2 p = v_pos.xz;
	vec4 wide = texture(grain, p / 96.0);
	vec4 near = texture(grain, p / 17.0 + 0.37);

	// 평평한 면. 크기가 다른 두 장을 섞어 반복되는 티를 없앤다.
	vec4 d = texture(detail, vec3(p / flat_tile, flat_layer));
	vec4 e = texture(detail, vec3(vec2(p.y, -p.x) / (flat_tile * 2.7), flat_layer));
	vec3 flat_color = mix(flat_a, flat_b, smoothstep(0.35, 0.65, wide.r + (near.g - 0.5) * 0.35));
	flat_color = mix(flat_color, flat_c, smoothstep(0.55, 0.75, near.r + (wide.g - 0.5) * 0.4) * 0.6);
	flat_color *= mix(1.0, d.b * 2.0, 0.95) * mix(1.0, e.b * 2.0, 0.45);
	vec2 flat_n = ((d.rg * 2.0 - 1.0) + (e.rg * 2.0 - 1.0) * 0.5) * flat_bump;

	// 가파른 면. 옆에서 비춘 무늬 두 장
	vec3 side = pow(abs(n), vec3(5.0));
	float lean = side.x / max(side.x + side.z, 1e-4);
	vec4 rx = texture(detail, vec3(v_pos.zy * vec2(1.0, -1.0) / 5.5, 2.0));
	vec4 rz = texture(detail, vec3(v_pos.xy * vec2(1.0, -1.0) / 5.5, 2.0));
	vec4 r = mix(rz, rx, lean);
	float strata = texture(grain, vec2(0.13 + near.r * 0.03, v_pos.y / 21.0)).g;
	vec3 steep_color = mix(steep_a, steep_b, smoothstep(0.3, 0.7, strata * 0.6 + wide.g * 0.4)) * mix(1.0, r.b * 2.0, 1.1);
	vec3 steep_n = vec3(0.0, r.g * 2.0 - 1.0, 0.0) + mix(vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, 1.0), lean) * (r.r * 2.0 - 1.0);

	float slope = 1.0 - n.y + (r.a - 0.5) * 0.12 + (near.g - 0.5) * 0.22;
	float steep = smoothstep(steep_from - 0.025, steep_from + 0.035, slope);

	// 물가의 모래
	float beach = 1.0 - smoothstep(-0.25, 0.25, v_pos.y - shore_y + (near.g - 0.5) * 1.6);
	vec4 s = texture(detail, vec3(p / 2.6, 7.0));
	flat_color = mix(flat_color, shore * mix(1.0, s.b * 2.0, 0.9), beach);
	flat_n = mix(flat_n, (s.rg * 2.0 - 1.0) * 0.6, beach);

	vec3 bent = normalize(n + mix(vec3(flat_n.x, 0.0, -flat_n.y), steep_n, steep));
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ALBEDO = mix(flat_color, steep_color, steep);
	ROUGHNESS = mix(flat_rough, 0.86, max(steep, beach));
	SPECULAR = mix(0.25, 0.3, steep);
	if (glitter > 0.0) {
		// 눈밭의 반짝임: 보는 방향에 따라 다른 알갱이가 켜진다
		float spark = smoothstep(0.86, 0.95, d.b) * step(0.6, fract(near.g * 37.0 + dot(VIEW, vec3(3.1, 5.7, 2.3)) * 2.0));
		EMISSION = vec3(0.9, 0.95, 1.0) * spark * glitter * (1.0 - steep);
	}
}
