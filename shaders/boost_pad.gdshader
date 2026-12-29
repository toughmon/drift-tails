shader_type spatial;
render_mode unshaded;
// 부스트 패드: 앞으로 흐르는 화살표 무늬

uniform vec3 back : source_color = vec3(1.0, 0.42, 0.13);
uniform vec3 arrow : source_color = vec3(1.0, 0.9, 0.3);

void fragment() {
	float v = UV.y * 3.0 - TIME * 2.4 - abs(UV.x - 0.5) * 1.5;
	float band = fract(v);
	float edge = fwidth(v);
	float on = smoothstep(0.0, edge, band) * (1.0 - smoothstep(0.5, 0.5 + edge, band));
	ALBEDO = mix(back, arrow, on) * mix(0.95, 1.5, on);
}
