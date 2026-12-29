shader_type canvas_item;
// 로고 글자의 금빛. 글자 가운데에서 색이 꺾여 금속처럼 보이고, 가끔 빛이 훑고 지나간다.

uniform float size = 230.0;
uniform float shine = -1.0;

varying vec2 spot;

void vertex() {
	spot = VERTEX / size; // 글자 밑줄이 y = 0
}

void fragment() {
	float t = clamp((spot.y + 0.8) / 0.92, 0.0, 1.0);
	vec3 sky = mix(vec3(1.0, 0.98, 0.86), vec3(1.0, 0.8, 0.27), smoothstep(0.0, 0.5, t));
	vec3 earth = mix(vec3(0.9, 0.42, 0.07), vec3(1.0, 0.82, 0.32), smoothstep(0.5, 1.0, t));
	vec3 gold = mix(sky, earth, step(0.5, t));
	float sweep = smoothstep(0.16, 0.0, abs(spot.x * 0.28 + spot.y * 0.12 - shine));
	COLOR.rgb = mix(gold, vec3(1.0), sweep * 0.75);
}
