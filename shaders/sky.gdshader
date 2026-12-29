shader_type sky;
// 하늘: 지평선에서 위로 번지는 색, 해, 뭉게구름, 별. 시간에 따라 바뀌지 않아 반사용 하늘을 한 번만 굽는다.

uniform vec3 top : source_color = vec3(0.16, 0.46, 0.86);
uniform vec3 horizon : source_color = vec3(0.72, 0.88, 0.98);
uniform vec3 ground : source_color = vec3(0.2, 0.5, 0.7);
uniform float curve = 0.16; // 작을수록 지평선 색이 얇다
uniform vec3 sun_glow : source_color = vec3(1.0, 0.92, 0.75);
uniform float glow_size = 1.0;
uniform vec3 cloud_lit : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shade : source_color = vec3(0.68, 0.78, 0.9);
uniform float cover = 0.5; // 0 = 맑음, 1 = 흐림
uniform float cloud_size = 1.0;
uniform float stars = 0.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

float puff(vec2 p) {
	float big = texture(grain, p * 0.21).b;
	float mid = texture(grain, p * 0.63 + 0.31).b;
	float small = texture(grain, p * 1.9 + 0.17).b;
	return big * 0.62 + mid * 0.26 + small * 0.12;
}

void sky() {
	float h = EYEDIR.y;
	vec3 color = mix(horizon, top, 1.0 - exp(-max(h, 0.0) / curve));
	color = mix(color, ground, 1.0 - exp(min(h, 0.0) / 0.08));
	vec3 sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float s = max(dot(EYEDIR, sun), 0.0);
	color += sun_glow * (pow(s, 9.0) * 0.16 + pow(s, 90.0) * 0.28) * glow_size * smoothstep(-0.05, 0.1, h);
	if (stars > 0.0 && h > 0.0) {
		vec3 g = EYEDIR * 150.0;
		vec3 cell = floor(g);
		float r = fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 43758.5);
		float dot_size = length(fract(g) - 0.5);
		color += vec3(1.0, 0.96, 0.88) * step(0.988, r) * smoothstep(0.3, 0.08, dot_size) * stars * smoothstep(0.08, 0.4, h);
	}
	float disc = AT_CUBEMAP_PASS ? 0.0 : smoothstep(0.99962, 0.99978, s);
	color = mix(color, sun_glow * 2.2, disc * step(0.0, h));
	if (h > 0.015 && cover > 0.0) {
		vec2 p = EYEDIR.xz / (h + 0.16) * 0.8 / cloud_size;
		float d = puff(p);
		float edge = mix(0.78, 0.38, cover);
		float mask = smoothstep(edge, edge + 0.07, d);
		// 해 쪽으로 조금 옮긴 자리보다 두꺼우면 밝은 면
		float toward = puff(p + normalize(sun.xz + 1e-4) * 0.09);
		float lit = clamp(0.62 + (d - toward) * 3.4, 0.0, 1.0);
		float thick = smoothstep(edge, edge + 0.3, d);
		vec3 cloud = mix(cloud_shade, cloud_lit, clamp(lit * 0.8 + (1.0 - thick) * 0.35, 0.0, 1.0));
		cloud += sun_glow * pow(s, 6.0) * (1.0 - thick) * 0.3;
		color = mix(color, cloud, mask * smoothstep(0.015, 0.13, h));
	}
	COLOR = color;
}
