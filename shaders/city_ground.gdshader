shader_type spatial;
// 고가도로 아래로 내려다보이는 저녁 도시의 바닥: 격자 도로, 가로등 불빛, 물길

uniform vec3 block_color : source_color = vec3(0.17, 0.14, 0.34);
uniform vec3 street_color : source_color = vec3(0.26, 0.21, 0.45);
uniform vec3 lamp : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 water : source_color = vec3(0.12, 0.55, 0.72);
uniform float grid = 64.0;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	VERTEX += vec3(0.0); // 깊이 단계도 이 셰이더로 그린다 (이유는 surface.gdshader)
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 cell = abs(fract(p / grid) - 0.5) * grid; // 격자선(도로 한가운데)까지는 grid/2 - cell
	vec2 to_street = grid * 0.5 - cell;
	float street = 1.0 - step(7.0, min(to_street.x, to_street.y));
	vec3 color = mix(block_color * (0.8 + 0.4 * hash(floor(p / grid + 0.5))), street_color, street);
	vec3 glow = vec3(0.0);
	// 도로 양옆 가로등
	vec2 lamp_cell = vec2(16.0);
	vec2 q = abs(fract(p / lamp_cell) - 0.5) * lamp_cell.x;
	float pool = 1.0 - smoothstep(0.0, 6.5, length(q));
	glow += lamp * pool * street * 0.75;
	// 구불구불한 물길
	float canal = abs(p.y - 26.0 * sin(p.x * 0.011) - 6.0);
	float wet = 1.0 - smoothstep(17.0, 18.0, canal);
	float ripple = 0.5 + 0.5 * sin(p.x * 0.5 + sin(p.y * 0.7 + TIME) * 1.5 + TIME * 0.8);
	color = mix(color, water * 0.6, wet);
	glow = mix(glow, water * (0.35 + 0.35 * ripple * ripple), wet);
	ALBEDO = color;
	EMISSION = glow + color * 0.25;
	ROUGHNESS = mix(0.85, 0.15, wet);
}
