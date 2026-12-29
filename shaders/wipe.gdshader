shader_type canvas_item;
// 화면 전환: 비스듬한 두 칼날이 양쪽에서 닫혔다가 열린다
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float aspect = 1.78;
uniform vec4 color : source_color = vec4(0.043, 0.051, 0.141, 1.0);
uniform vec4 blade : source_color = vec4(1.0, 0.773, 0.239, 1.0);
uniform vec4 second : source_color = vec4(0.784, 0.122, 0.212, 1.0);

void fragment() {
	float reach = aspect * 0.5 + 0.2;
	float d = abs((UV.x - 0.5) * aspect + (UV.y - 0.5) * 0.36);
	float r = open * (reach + 0.12) - 0.1;
	float soft = fwidth(d) * 1.5;
	float cover = smoothstep(r, r + soft, d);
	vec3 paint = mix(blade.rgb, second.rgb, smoothstep(r + 0.018, r + 0.018 + soft, d));
	paint = mix(paint, color.rgb, smoothstep(r + 0.075, r + 0.075 + soft, d));
	COLOR = vec4(paint, cover);
}
