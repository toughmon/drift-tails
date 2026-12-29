shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 레이서와 머신용. 카메라 코앞에 오면 점무늬로 지워진다.
// 반투명으로 섞으면 뒤통수 너머로 앞쪽 얼굴이 비친다. 모든 부품이 같은 무늬로 지워지면 그럴 일이 없다.
// 메시에 담긴 재질 (ForgeKit.use): UV.x = 금속성, UV.y = 거칠기, COLOR.a = 1 이면 보통, 0 이면 스스로 빛남

uniform sampler2DArray detail : filter_linear_mipmap_anisotropic, repeat_enable;

instance uniform float solid = 1.0; // 1 = 또렷함, 0 = 안 보임
instance uniform float power = 1.0; // 빛나는 부품의 세기. 부스트할 때 밝아진다

varying vec3 v_pos;
varying vec3 v_normal;

void vertex() {
	// 버텍스 컬러는 sRGB 로 들어 있다
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	v_pos = VERTEX;
	v_normal = NORMAL;
}

// 세 방향에서 입힌 무늬. rgb = 노멀을 밀 방향, a = 밝기
vec4 skin(vec3 p, vec3 w, float layer) {
	vec4 x = texture(detail, vec3(p.zy, layer));
	vec4 y = texture(detail, vec3(p.xz, layer));
	vec4 z = texture(detail, vec3(p.xy, layer));
	vec3 push = vec3(0.0, x.g - 0.5, x.r - 0.5) * w.x + vec3(y.r - 0.5, 0.0, y.g - 0.5) * w.y + vec3(z.r - 0.5, z.g - 0.5, 0.0) * w.z;
	return vec4(push * 2.0, x.b * w.x + y.b * w.y + z.b * w.z);
}

void fragment() {
	float threshold = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (solid < 1.0 && solid <= threshold) {
		discard;
	}

	float glow = 1.0 - COLOR.a;
	float metal = UV.x;
	float rough = UV.y;
	vec3 color = COLOR.rgb;
	vec3 w = pow(abs(normalize(v_normal)), vec3(6.0));
	w /= w.x + w.y + w.z;

	float is_metal = step(0.5, metal);
	float is_paint = (1.0 - is_metal) * step(rough, 0.55);
	float is_cloth = step(0.9, rough);
	float layer = is_metal > 0.5 ? 8.0 : 5.0;
	float tile = is_metal > 0.5 ? 0.55 : (is_paint > 0.5 ? 1.1 : 0.42);
	vec4 s = skin(v_pos / tile, w, layer);
	float bump = is_metal * 0.35 + is_paint * 0.05 + (1.0 - is_metal - is_paint) * 0.5;
	// 천에는 씨실과 날실
	vec2 cloth_uv = (w.x > 0.5 ? v_pos.zy : (w.y > 0.5 ? v_pos.xz : v_pos.xy)) * 150.0;
	float fade = clamp(1.4 - fwidth(cloth_uv.x) * 0.9 - fwidth(cloth_uv.y) * 0.9, 0.0, 1.0);
	float weave = (sin(cloth_uv.x) * sin(cloth_uv.y)) * is_cloth * fade;

	float tone = (s.a - 0.5) * 2.0;
	color *= 1.0 + tone * mix(0.35, 0.12, is_paint) + weave * 0.16;
	// 한 픽셀 안에서 급히 꺾이는 모서리는 거칠게 봐서, 빛점이 점선처럼 튀지 않게 한다
	vec3 nx = dFdx(NORMAL);
	vec3 ny = dFdy(NORMAL);
	float bend = min(dot(nx, nx) + dot(ny, ny), 0.4);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(s.xyz * bump * (1.0 - glow), 0.0)).xyz);

	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = color * (1.0 - glow);
	METALLIC = metal;
	float r = clamp(rough - tone * 0.3 * (1.0 - is_paint), 0.12, 1.0);
	ROUGHNESS = sqrt(clamp(r * r + bend * 1.4, 0.0, 1.0));
	SPECULAR = 0.45 * (1.0 - glow);
	// 도장면 위의 투명한 코팅: 하늘이 옅게 비친다
	CLEARCOAT = is_paint * (1.0 - glow) * 0.6 * (1.0 - bend * 2.0);
	CLEARCOAT_ROUGHNESS = sqrt(clamp(0.07 + bend * 1.4, 0.0, 1.0));
	RIM = mix(0.3, 0.16, is_paint) * (1.0 - glow);
	RIM_TINT = 0.6;
	// 색이 하얗게 바래지 않도록 진하게 하고, 정면으로 보이는 가운데만 살짝 밝힌다
	float core = pow(facing, 4.0);
	vec3 light = mix(COLOR.rgb * COLOR.rgb, COLOR.rgb, 0.45 + 0.4 * core);
	EMISSION = light * glow * (0.75 + 0.65 * power);
}
