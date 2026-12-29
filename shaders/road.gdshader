shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// 아스팔트와 차선. 골재 알갱이, 바퀴가 다닌 자국, 메운 금, 닳은 페인트를 그린다. wet 이면 네온이 비치는 젖은 길.
// UV.x = 중심선에서의 거리(m), UV.y = 출발선부터의 거리(m)
#include "res://shaders/surface_kinds.gdshaderinc"

uniform vec3 asphalt : source_color = vec3(0.37, 0.38, 0.4);
uniform vec3 dust : source_color = vec3(0.6, 0.55, 0.45);
uniform float half_width = 8.5;
uniform float wet = 0.0;
uniform vec3 left_light : source_color = vec3(0.18, 0.94, 1.0);
uniform vec3 right_light : source_color = vec3(1.0, 0.31, 0.85);
uniform float strength = 0.4;

varying flat int v_kind;
varying vec3 v_t;
varying vec3 v_b;

void vertex() {
	VERTEX += vec3(0.0); // 깊이 단계도 이 셰이더로 그린다 (이유는 surface.gdshader)
	v_kind = kind_of(COLOR.a);
	COLOR.rgb = to_linear(COLOR.rgb);
	v_t = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	v_b = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
}

void fragment() {
	vec4 d = texture(detail, vec3(UV / 2.4, 0.0));
	vec4 broad = texture(grain, UV / vec2(23.0, 41.0));
	vec4 fine = texture(grain, UV / 9.0 + 0.21);
	float u = UV.x / half_width;

	vec3 color = asphalt * mix(1.0, d.b * 2.0, 1.15) * mix(0.8, 1.2, broad.g);
	float rough = 0.86 + (0.5 - d.b) * 0.3;

	// 차로마다 바퀴가 지나 반들반들해진 두 줄
	float lane = abs(abs(UV.x) - half_width * 0.5);
	float track = exp(-pow((lane - 0.95) / 0.42, 2.0)) * smoothstep(0.2, 0.6, broad.r + 0.15);
	color *= 1.0 - track * 0.2;
	rough -= track * 0.16;

	// 새로 덧댄 자리와 타르로 메운 금
	float patch_id = floor(UV.y / 31.0);
	float mended = step(0.72, fract(sin(patch_id * 91.7) * 437.5)) * step(abs(UV.x - (fract(patch_id * 0.37) - 0.5) * half_width), 2.4) * step(abs(fract(UV.y / 31.0) - 0.5), 0.13);
	color *= 1.0 - mended * 0.16;
	float crack = smoothstep(0.35, 0.75, texture(grain, UV / 15.0).a);
	color *= 1.0 - crack * 0.5;
	rough -= crack * 0.25;

	// 가장자리에 쌓인 먼지
	float edge = smoothstep(0.84, 1.0, abs(u) + (fine.g - 0.5) * 0.14);
	color = mix(color, dust * mix(1.0, d.b * 2.0, 0.8), edge * 0.5 * (1.0 - wet));

	float bump = 0.9;
	if (v_kind == LINE) {
		// 골재가 솟은 데부터 벗겨진 페인트
		float keep = smoothstep(0.2, 0.42, fine.g * 0.75 + broad.r * 0.35 - (d.b - 0.5) * 0.9);
		color = mix(color, COLOR.rgb * mix(1.0, d.b * 2.0, 0.25), keep);
		rough = mix(rough, 0.55, keep);
		bump = mix(bump, 0.45, keep);
	}

	SPECULAR = 0.35;
	if (wet > 0.0) {
		float puddle = smoothstep(0.42, 0.62, texture(grain, UV / vec2(17.0, 44.0) + 0.6).r + (d.a - 0.5) * 0.12);
		float streak = 0.55 + 0.9 * texture(grain, vec2(UV.x / 7.0, UV.y / 60.0)).g;
		vec3 light = left_light * pow(clamp((0.45 - u) / 1.45, 0.0, 1.0), 2.2) + right_light * pow(clamp((0.45 + u) / 1.45, 0.0, 1.0), 2.2);
		float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
		color *= mix(1.0, 0.68, puddle);
		rough = mix(rough * 0.55, 0.05, puddle);
		bump *= mix(0.7, 0.06, puddle);
		EMISSION = light * strength * (0.2 + puddle * 0.8) * streak * (0.3 + grazing) * mix(1.0, d.b * 2.0, 0.6 * (1.0 - puddle));
		SPECULAR = 0.6;
	}
	ALBEDO = color;
	ROUGHNESS = clamp(rough, 0.03, 1.0);
	NORMAL = normalize(NORMAL + (v_t * (d.r * 2.0 - 1.0) + v_b * (d.g * 2.0 - 1.0)) * bump);
}
