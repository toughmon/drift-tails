shader_type spatial;
// 개울과 폭포. UV.x = 가로(0~1), UV.y = 흐른 거리(m), UV2.x = 가파른 정도(폭포면 1)

uniform vec3 deep : source_color = vec3(0.13, 0.42, 0.62);
uniform vec3 shallow : source_color = vec3(0.36, 0.72, 0.82);
uniform vec3 foam : source_color = vec3(0.95, 0.99, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	VERTEX.y += sin(TIME * 2.3 + UV.y * 0.8 + UV.x * 5.0) * 0.07 * (1.0 - UV2.x);
}

void fragment() {
	float steep = UV2.x;
	float across = abs(UV.x * 2.0 - 1.0);
	float speed = mix(3.0, 9.0, steep);
	float flow = UV.y - TIME * speed;
	float n = noise(vec2(UV.x * 7.0, flow * 0.28)) * 0.65 + noise(vec2(UV.x * 17.0, flow * 0.7)) * 0.35;
	float line = smoothstep(0.66 - steep * 0.32, 0.7 - steep * 0.3, n);
	float shore = smoothstep(0.62, 0.95, across + n * 0.25);
	vec3 water = mix(deep, shallow, clamp(n * 0.8 + across * 0.3, 0.0, 1.0));
	ALBEDO = mix(water, foam, clamp(line * 0.85 + shore * 0.35 * (1.0 - steep), 0.0, 1.0));
	float e = 0.02;
	float nx = noise(vec2((UV.x + e) * 7.0, flow * 0.28)) * 0.65 + noise(vec2((UV.x + e) * 17.0, flow * 0.7)) * 0.35;
	float ny = noise(vec2(UV.x * 7.0, (flow + 0.3) * 0.28)) * 0.65 + noise(vec2(UV.x * 17.0, (flow + 0.3) * 0.7)) * 0.35;
	NORMAL = normalize(NORMAL + ((VIEW_MATRIX * vec4(n - nx, 0.0, n - ny, 0.0)).xyz) * 1.6);
	ROUGHNESS = mix(0.06, 0.55, clamp(line + shore * 0.5, 0.0, 1.0));
	SPECULAR = 0.6;
	EMISSION = foam * line * steep * 0.18;
}
