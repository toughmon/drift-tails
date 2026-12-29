shader_type spatial;
// 레이서와 머신용. 카메라 코앞에 오면 점무늬로 지워진다.
// 반투명으로 섞으면 뒤통수 너머로 앞쪽 얼굴이 비친다. 모든 부품이 같은 무늬로 지워지면 그럴 일이 없다.
// 메시에 담긴 재질 (ForgeKit.use): UV.x = 금속성, UV.y = 거칠기, COLOR.a = 1 이면 보통, 0 이면 스스로 빛남

instance uniform float solid = 1.0; // 1 = 또렷함, 0 = 안 보임
instance uniform float power = 1.0; // 빛나는 부품의 세기. 부스트할 때 밝아진다

void vertex() {
	// 버텍스 컬러는 sRGB 로 들어 있다
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}

void fragment() {
	float threshold = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (solid < 1.0 && solid <= threshold) {
		discard;
	}
	float glow = 1.0 - COLOR.a;
	ALBEDO = COLOR.rgb * (1.0 - glow);
	METALLIC = UV.x;
	ROUGHNESS = UV.y;
	SPECULAR = 0.4 * (1.0 - glow);
	RIM = 0.3 * (1.0 - glow);
	RIM_TINT = 0.6;
	// 색이 하얗게 바래지 않도록 진하게 하고, 정면으로 보이는 가운데만 살짝 밝힌다
	float core = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 light = mix(COLOR.rgb * COLOR.rgb, COLOR.rgb, 0.45 + 0.4 * core);
	EMISSION = light * glow * (0.75 + 0.65 * power);
}
