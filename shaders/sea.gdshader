shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// 각진 로우폴리 바다. 꼭짓점을 출렁이고 화면 미분으로 면 노멀을 만든다.

uniform vec3 shallow : source_color = vec3(0.16, 0.74, 0.78);
uniform vec3 deep : source_color = vec3(0.05, 0.4, 0.72);
uniform float shallow_radius = 250.0;
uniform float deep_radius = 430.0;

varying vec3 v_world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y += sin(w.x * 0.11 + TIME * 0.9) * 0.35 + sin(w.z * 0.14 - TIME * 0.7 + w.x * 0.05) * 0.35;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	v_world = w;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(n, VIEW) < 0.0 ? -n : n;
	float far = smoothstep(shallow_radius, deep_radius, length(v_world.xz));
	vec3 col = mix(shallow, deep, far);
	// 군데군데 흰 물결
	vec2 cell = v_world.xz * vec2(0.09, 0.22) + vec2(TIME * 0.12, 0.0);
	float r = hash(floor(cell));
	vec2 f = fract(cell);
	float crest = step(0.93, r) * step(abs(f.y - 0.5) * 2.0, (0.5 - abs(f.x - 0.5)) * 0.9);
	ALBEDO = mix(col, vec3(0.92, 0.98, 1.0), crest * 0.8);
	ROUGHNESS = 0.35;
	SPECULAR = 0.4;
}
