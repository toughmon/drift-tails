shader_type canvas_item;
// 부스트 중 화면 가장자리에 흐르는 속도선.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.777;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.545);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.46)) * vec2(aspect, 1.0);
	float r = length(p);
	float slot = floor((atan(p.y, p.x) / 6.2831 + 0.5) * 110.0);
	float inside = fract((atan(p.y, p.x) / 6.2831 + 0.5) * 110.0);
	float seed = hash(slot + floor(TIME * 14.0) * 3.0);
	float line = step(0.8, seed) * smoothstep(0.5, 0.1, abs(inside - 0.5));
	float edge = smoothstep(0.5, 0.95, r);
	COLOR = vec4(1.0, 1.0, 1.0, line * edge * strength * 0.55);
}
