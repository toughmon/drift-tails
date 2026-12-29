shader_type spatial;
// 네온 도시의 건물. 크기가 제각각인 상자들을 한 번에 그리고, 창문은 월드 좌표로 찍는다.
// INSTANCE_CUSTOM: r = 건물마다 다른 씨앗, g = 옥상 띠 색(0 없음, 0.5 시안, 1 마젠타)

uniform vec3 warm : source_color = vec3(1.0, 0.82, 0.48);
uniform vec3 cyan : source_color = vec3(0.35, 0.93, 1.0);
uniform vec3 magenta : source_color = vec3(1.0, 0.45, 0.85);

varying vec3 world_pos;
varying vec3 world_normal;
varying flat float seed;
varying flat float trim;
varying flat float top_y;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	seed = INSTANCE_CUSTOM.r * 91.7;
	trim = INSTANCE_CUSTOM.g;
	top_y = (MODEL_MATRIX * vec4(0.0, 0.5, 0.0, 1.0)).y;
}

void fragment() {
	vec3 wall = pow(COLOR.rgb, vec3(2.2));
	float up = clamp(world_pos.y / 60.0, 0.0, 1.0);
	wall = mix(wall * 0.75, wall * 1.5, up);
	ALBEDO = wall;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	EMISSION = wall * 0.22;
	if (abs(world_normal.y) < 0.5) {
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), world_normal));
		vec2 uv = vec2(dot(world_pos, t), world_pos.y) / vec2(3.0, 3.7);
		vec2 cell = floor(uv);
		vec2 f = fract(uv);
		vec2 w = fwidth(uv);
		vec2 lo = smoothstep(vec2(0.2, 0.22) - w, vec2(0.2, 0.22) + w, f);
		vec2 hi = 1.0 - smoothstep(vec2(0.8, 0.76) - w, vec2(0.8, 0.76) + w, f);
		float pane = lo.x * lo.y * hi.x * hi.y;
		float detail = 1.0 - smoothstep(0.35, 0.9, max(w.x, w.y)); // 멀어지면 자잘한 무늬 대신 은은한 빛으로
		float r = hash(cell + seed);
		float lit = step(0.52, r);
		float kind = hash(cell * 1.7 + seed + 3.0);
		vec3 light = kind < 0.62 ? warm : (kind < 0.82 ? cyan : magenta);
		float below_roof = step(world_pos.y, top_y - 2.2);
		vec3 dim = wall * 1.6;
		vec3 glass = mix(dim, light * (0.75 + 0.5 * hash(cell + 9.0)), lit);
		EMISSION += mix(vec3(0.0), glass, pane * detail * below_roof);
		EMISSION += (warm * 0.10 + magenta * 0.04) * (1.0 - detail) * below_roof;
		// 옥상을 두르는 네온 띠
		float band = step(top_y - 1.3, world_pos.y) * step(world_pos.y, top_y - 0.7);
		vec3 neon = trim > 0.75 ? magenta : cyan;
		EMISSION += neon * band * step(0.25, trim) * 1.8;
	}
}
