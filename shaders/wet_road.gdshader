shader_type spatial;
// 비에 젖은 듯 반짝이는 도로. 양옆 네온 난간의 빛이 길게 비친다.
// UV.x = 중심선에서의 거리(m), UV.y = 출발선부터의 거리(m)

uniform vec3 left_light : source_color = vec3(0.18, 0.94, 1.0);
uniform vec3 right_light : source_color = vec3(1.0, 0.31, 0.85);
uniform float half_width = 8.5;
uniform float strength = 0.55;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float u = UV.x / half_width;
	float puddle = smoothstep(0.42, 0.72, noise(UV * vec2(0.34, 0.13)));
	float streak = noise(vec2(UV.x * 1.7, UV.y * 0.16)) * 0.7 + noise(vec2(UV.x * 5.0, UV.y * 0.5)) * 0.3;
	vec3 light = left_light * pow(clamp((0.45 - u) / 1.45, 0.0, 1.0), 2.2) + right_light * pow(clamp((0.45 + u) / 1.45, 0.0, 1.0), 2.2);
	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = base * mix(1.0, 0.72, puddle);
	EMISSION = light * strength * (0.25 + puddle * 0.9) * (0.35 + streak) * (0.35 + grazing);
	ROUGHNESS = mix(0.5, 0.16, puddle);
	SPECULAR = 0.6;
}
