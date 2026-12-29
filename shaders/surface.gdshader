shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// 난간·바위·집·표지판처럼 각진 배경 물체. 면이 향한 쪽으로 재질 무늬를 입힌다.
#include "res://shaders/surface_kinds.gdshaderinc"

varying flat int v_kind;
varying vec2 v_uv;

void vertex() {
	// VERTEX 를 건드려 두면 깊이 단계도 이 셰이더로 그린다. 빼면 AMD 에서 여러 개를 한꺼번에 그릴 때
	// 두 단계의 위치가 미세하게 어긋나 바위와 산이 검게 나온다.
	VERTEX += vec3(0.0);
	v_kind = kind_of(COLOR.a);
	COLOR.rgb = to_linear(COLOR.rgb);
	// 한 면의 세 꼭짓점은 노멀이 같으므로 꼭짓점에서 방향을 정해도 어긋나지 않는다
	vec3 p = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 a = abs(NORMAL);
	vec3 t = vec3(1.0, 0.0, 0.0);
	vec3 b = vec3(0.0, 1.0, 0.0);
	if (a.y > max(a.x, a.z)) {
		b = vec3(0.0, 0.0, -1.0);
	} else if (a.x > a.z) {
		t = vec3(0.0, 0.0, 1.0);
	}
	v_uv = vec2(dot(p, t), -dot(p, b));
	if (v_kind == WOOD || v_kind == PLANK || v_kind == SHINGLE) {
		v_uv = UV; // 결을 따라 미리 넣어 둔 좌표 (m)
	}
	v_uv += vec2(float(INSTANCE_ID) * 3.71, float(INSTANCE_ID) * 1.93);
}

void fragment() {
	int k = v_kind;
	vec2 uv = v_uv / TILE_OF[k];
	vec4 d = texture(detail, vec3(uv, LAYER_OF[k]));
	if (k == ROCK || k == SNOW) {
		// 멀리 있는 산은 같은 무늬가 바둑판처럼 되풀이되지 않게 큰 무늬로 갈아탄다
		d = mix(d, texture(detail, vec3(uv.yx * 0.137, LAYER_OF[k])), smoothstep(35.0, 130.0, -VERTEX.z) * 0.85);
	}
	float macro = texture(grain, v_uv / 19.0).g;
	vec3 color = COLOR.rgb * mix(1.0, d.b * 2.0, TONE_OF[k]) * mix(0.86, 1.14, macro);
	float rough = ROUGH_OF[k] + (0.5 - d.b) * 0.35;
	float bump = BUMP_OF[k];
	if (k == PLANK) {
		// 판자 사이의 홈
		float seam = abs(fract(v_uv.x / 0.34) - 0.5) * 0.34;
		float w = fwidth(v_uv.x);
		color *= mix(0.42, 1.0, smoothstep(0.158 + w, 0.150 - w, seam));
	} else if (k == PAINT) {
		// 군데군데 바랜 칠
		color = mix(color, vec3(dot(color, vec3(0.33))) * 0.75, smoothstep(0.62, 0.85, macro) * 0.3);
	}
	ALBEDO = color;
	METALLIC = METAL_OF[k];
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = SHINE_OF[k];
	// 무늬의 가로·세로가 화면에서 어느 쪽인지 미분으로 구한다
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(v_uv);
	vec2 uy = dFdy(v_uv);
	float turn = sign(ux.x * uy.y - uy.x * ux.y);
	vec3 t = (px * uy.y - py * ux.y) * turn;
	vec3 b = (px * uy.x - py * ux.x) * turn; // 무늬의 위쪽
	t /= max(length(t), 1e-6);
	b /= max(length(b), 1e-6);
	NORMAL = normalize(NORMAL + (t * (d.r * 2.0 - 1.0) + b * (d.g * 2.0 - 1.0)) * bump);
}
