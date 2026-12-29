shader_type spatial;
// 까치. COLOR.a = 1 이면 몸통, 0 이면 날개 끝. 끝으로 갈수록 크게 펄럭인다.
// UV.x = 금속성, UV.y = 거칠기 (ForgeKit)

void vertex() {
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	float reach = 1.0 - COLOR.a;
	float beat = sin(TIME * 17.0 + float(INSTANCE_ID) * 1.9);
	VERTEX.y += reach * reach * beat * 0.6;
	VERTEX.x *= 1.0 - reach * abs(beat) * 0.22;
	VERTEX.y -= beat * 0.06; // 몸도 조금씩 오르내린다
}

void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = UV.x;
	ROUGHNESS = UV.y;
	RIM = 0.3;
	RIM_TINT = 0.6;
}
