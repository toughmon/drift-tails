shader_type spatial;
render_mode cull_back, specular_schlick_ggx, depth_draw_always;
// 바다. 잔물결 노멀에 하늘이 비치고, 물이 얕은 곳은 바닥이 들여다보이며 가장자리에 거품이 인다.

uniform vec3 shallow : source_color = vec3(0.13, 0.72, 0.74);
uniform vec3 deep : source_color = vec3(0.02, 0.27, 0.55);
uniform vec3 foam : source_color = vec3(0.95, 0.99, 1.0);
uniform float shallow_radius = 230.0;
uniform float deep_radius = 520.0;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;

varying vec3 v_world;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y += sin(w.x * 0.11 + TIME * 0.9) * 0.22 + sin(w.z * 0.14 - TIME * 0.7 + w.x * 0.05) * 0.22;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	v_world = w;
}

float height(vec2 p) {
	float a = texture(grain, p / 46.0 + vec2(TIME * 0.008, TIME * 0.005)).g;
	float b = texture(grain, p.yx / 19.0 - vec2(TIME * 0.012, TIME * 0.007)).g;
	float c = texture(grain, p / 7.0 + vec2(-TIME * 0.02, TIME * 0.024)).g;
	return a * 1.5 + b * 0.5 + c * 0.12;
}

void fragment() {
	vec2 p = v_world.xz;
	float far = length(VERTEX);
	// 멀어질수록 물결을 눌러서 자글거리지 않게 한다
	float calm = 1.0 / (1.0 + far * 0.011);
	float e = 0.4 + far * 0.012;
	float h = height(p);
	vec3 n = normalize(vec3((h - height(p + vec2(e, 0.0))) / e, 1.0 / (0.85 * calm), (h - height(p + vec2(0.0, e))) / e));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float open = smoothstep(shallow_radius, deep_radius, length(p));
	vec3 water = mix(shallow, deep, clamp(open + (texture(grain, p / 210.0).r - 0.5) * 0.35, 0.0, 1.0));

	// 물 밑 바닥까지의 두께
	float raw = texture(depth_texture, SCREEN_UV).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float below = length(back.xyz / back.w) - far;
	float grazing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float sunk = below * mix(0.25, 1.0, grazing);

	float lace = texture(grain, p / 9.0 + vec2(TIME * 0.02, 0.0)).b;
	float wash = sin(TIME * 0.9 - sunk * 2.2 + texture(grain, p / 30.0).r * 9.0) * 0.5 + 0.5;
	float rim = 1.0 - smoothstep(0.15, 0.75 + wash * 0.7, sunk);
	float white = rim * smoothstep(0.28, 0.5, lace + rim * 0.35);
	// 먼바다의 흰 물마루
	float crest = smoothstep(1.62, 1.74, h + lace * 0.22) * (1.0 - smoothstep(160.0, 420.0, far)) * 0.75;
	white = clamp(white + crest, 0.0, 1.0);

	ALBEDO = mix(water, foam, white);
	// 해를 등진 물결이 비쳐 보이는 빛
	EMISSION = shallow * smoothstep(0.95, 1.5, h) * 0.05 * (1.0 - open) * (1.0 - white);
	ALPHA = mix(clamp(0.45 + sunk * 0.22, 0.0, 1.0), 1.0, white);
	ROUGHNESS = mix(0.07, 0.6, white);
	SPECULAR = 0.5;
}
