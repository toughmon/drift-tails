shader_type spatial;
// 네온 도시의 건물. 크기가 제각각인 상자들을 한 번에 그리고, 층과 창문은 월드 좌표로 찍는다.
// 창문 안쪽은 시선에 따라 벽과 천장이 어긋나 보이도록 방 하나씩을 흉내 낸다.
// INSTANCE_CUSTOM: r = 건물마다 다른 씨앗, g = 옥상 띠 색(0 없음, 0.5 시안, 1 마젠타)

uniform vec3 warm : source_color = vec3(1.0, 0.8, 0.46);
uniform vec3 cyan : source_color = vec3(0.35, 0.93, 1.0);
uniform vec3 magenta : source_color = vec3(1.0, 0.45, 0.85);
uniform vec3 dusk : source_color = vec3(0.86, 0.45, 0.66);
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray detail : filter_linear_mipmap_anisotropic, repeat_enable;

const vec2 ROOM = vec2(3.0, 3.7);

varying vec3 world_pos;
varying vec3 world_normal;
varying flat float seed;
varying flat float trim;
varying flat float top_y;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// 0~1 상자 안에서 lo~hi 사이인 만큼 (가장자리는 한 픽셀에 걸쳐 부드럽게)
float inside(vec2 f, vec2 lo, vec2 hi, vec2 w) {
	vec2 a = smoothstep(lo - w, lo + w, f) * (1.0 - smoothstep(hi - w, hi + w, f));
	return a.x * a.y;
}

void vertex() {
	VERTEX += vec3(0.0); // 깊이 단계도 이 셰이더로 그린다 (이유는 surface.gdshader)
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	seed = floor(INSTANCE_CUSTOM.r * 91.7);
	trim = INSTANCE_CUSTOM.g;
	top_y = (MODEL_MATRIX * vec4(0.0, 0.5, 0.0, 1.0)).y;
}

void fragment() {
	vec3 wall = pow(COLOR.rgb, vec3(2.2));
	float up = clamp(world_pos.y / 60.0, 0.0, 1.0);
	wall = mix(wall * 0.6, wall * 1.35, up);
	float rough = 0.78;
	float metal = 0.0;
	vec3 glow = wall * 0.16;
	if (abs(world_normal.y) < 0.5) {
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), world_normal));
		vec2 m = vec2(dot(world_pos, t), world_pos.y);
		vec2 uv = m / ROOM;
		vec2 cell = floor(uv);
		vec2 f = fract(uv);
		vec2 w = max(fwidth(uv) * 0.7, vec2(0.0015));
		float near = 1.0 - smoothstep(0.3, 0.8, max(w.x, w.y)); // 멀어지면 자잘한 무늬 대신 은은한 빛으로
		float below = step(world_pos.y, top_y - 2.2);

		// 벽: 층마다 튀어나온 띠와 기둥, 빗물 자국
		vec4 d = texture(detail, vec3(m / 4.0, 5.0));
		float slab = 1.0 - inside(f, vec2(-1.0, 0.07), vec2(2.0, 2.0), w);
		float pier = 1.0 - inside(f, vec2(0.05, -1.0), vec2(0.95, 2.0), w);
		float streak = texture(grain, vec2(m.x / 5.0, m.y / 60.0)).g;
		wall *= mix(1.0, d.b * 2.0, 0.8) * mix(0.72, 1.18, streak);
		wall *= 1.0 + 0.45 * slab * near + 0.18 * pier * near;
		wall *= 1.0 - 0.45 * inside(f, vec2(-1.0, 0.9), vec2(2.0, 1.02), w) * near; // 위층 띠가 드리운 그늘

		// 창틀과 유리
		vec2 lo = vec2(0.14, 0.17);
		vec2 hi = vec2(0.86, 0.84);
		float frame = inside(f, lo - vec2(0.03, 0.025), hi + vec2(0.03, 0.025), w);
		float pane = inside(f, lo, hi, w);
		float bars = 1.0 - (1.0 - inside(f, vec2(0.488, -1.0), vec2(0.512, 2.0), w)) * (1.0 - inside(f, vec2(-1.0, 0.62), vec2(2.0, 0.64), w));
		pane *= below;
		frame *= below;
		float r = hash(cell + seed);
		float lit = step(0.5, r);
		float kind = hash(cell * 1.7 + seed + 3.0);
		vec3 light = kind < 0.66 ? warm : (kind < 0.84 ? cyan : magenta);

		// 방 안: 시선을 따라 뒷벽·옆벽·천장 가운데 먼저 닿는 곳
		vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
		vec3 dir = vec3(dot(view, t), view.y, max(dot(view, -world_normal), 0.05));
		vec3 pos = vec3(f * ROOM, 0.0);
		vec3 wall_at = vec3(dir.x > 0.0 ? ROOM.x : 0.0, dir.y > 0.0 ? ROOM.y : 0.0, 3.6);
		vec3 reach = (wall_at - pos) / (sign(dir) * max(abs(dir), vec3(1e-4)));
		float hit = min(reach.x, min(reach.y, reach.z));
		vec3 spot = pos + dir * hit;
		float side = hit == reach.z ? 1.0 : (hit == reach.y ? (dir.y > 0.0 ? 1.25 : 0.45) : 0.72);
		vec2 lamp = vec2(ROOM.x * 0.5, ROOM.y * 0.95) - spot.xy;
		float room = side * (0.45 + 0.85 * exp(-dot(lamp, lamp) * 0.16)) * mix(1.0, 0.75, spot.z / 3.6);
		// 뒷벽 앞의 가구와 커튼
		float shelf = hit == reach.z ? step(spot.y, 0.9 + 0.9 * hash(cell + floor(spot.x * 1.4) + 5.0)) * 0.45 : 0.0;
		float drape = step(0.55, hash(cell + seed + 21.0)) * step(abs(f.x - 0.5), 0.36) * smoothstep(0.2 + 0.12 * hash(cell), 0.24 + 0.12 * hash(cell), abs(f.x - 0.5));
		vec3 indoor = light * room * (1.0 - shelf) * (0.75 + 0.5 * hash(cell + 9.0));
		indoor = mix(indoor, light * 0.5 * (0.8 + 0.2 * sin(f.x * 170.0)), drape);
		vec3 dark = mix(wall * 0.35, dusk * 0.34, 0.35 + 0.4 * f.y); // 불 꺼진 유리에 비친 노을
		vec3 glass = mix(dark, mix(light * 0.8, indoor, near), lit);

		vec3 trim_color = wall * 0.4;
		wall = mix(wall, trim_color, frame * near);
		wall = mix(wall, vec3(0.02), pane * (1.0 - bars) * near);
		glow = mix(glow, glass, pane * (1.0 - bars * near) * near);
		glow += (warm * 0.10 + magenta * 0.05) * (1.0 - near) * below;
		rough = mix(rough, 0.08, pane * near);
		// 옥상을 두르는 네온 띠
		float band = step(top_y - 1.3, world_pos.y) * step(world_pos.y, top_y - 0.7);
		vec3 neon = trim > 0.75 ? magenta : cyan;
		glow += neon * band * step(0.25, trim) * 1.8;
	} else {
		// 옥상: 환풍기와 물탱크 자리의 얼룩
		vec4 d = texture(detail, vec3(world_pos.xz / 5.0, 5.0));
		wall *= d.b * 1.3;
	}
	ALBEDO = wall;
	EMISSION = glow;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
}
