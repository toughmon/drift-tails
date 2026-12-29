// 배경 재질표. 번호는 scripts/surfaces.gd 의 Kind, 층은 tools/make_textures.py 의 LAYERS 와 짝이 맞아야 한다.
// 재질 번호는 버텍스 컬러의 투명도에 담겨 온다: a = 1 - 번호 / 32

uniform sampler2DArray detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;

const int PAINT = 0;
const int ROCK = 1;
const int SNOW = 2;
const int WOOD = 3;
const int METAL = 4;
const int CONCRETE = 5;
const int BARK = 6;
const int SHINGLE = 7;
const int ICE = 8;
const int LEAF = 9;
const int PLANK = 10;
const int SOIL = 11;
const int GLASS = 12;
const int LINE = 13;

const int LAYER_ASPHALT = 0;

//                                P    R    S    W    M    C    B    Sh   I    L    Pl   So   G    Li
const float LAYER_OF[14] = float[](5.0, 2.0, 3.0, 4.0, 8.0, 5.0, 9.0, 10.0, 11.0, 5.0, 4.0, 7.0, 5.0, 0.0);
const float TILE_OF[14] = float[](1.7, 4.5, 3.4, 0.9, 1.3, 3.0, 1.5, 2.4, 7.0, 1.0, 1.4, 2.2, 4.0, 2.4);
const float BUMP_OF[14] = float[](0.35, 1.0, 0.8, 0.9, 0.6, 0.9, 1.1, 1.0, 0.7, 0.0, 0.9, 1.0, 0.0, 0.5);
const float TONE_OF[14] = float[](0.6, 1.1, 1.0, 1.1, 1.0, 1.2, 1.2, 1.1, 1.0, 0.3, 1.1, 1.2, 0.0, 0.6);
const float ROUGH_OF[14] = float[](0.62, 0.86, 0.7, 0.72, 0.36, 0.85, 0.95, 0.72, 0.08, 0.78, 0.74, 0.95, 0.06, 0.6);
const float SHINE_OF[14] = float[](0.4, 0.3, 0.45, 0.35, 0.6, 0.3, 0.15, 0.35, 0.85, 0.25, 0.35, 0.15, 0.9, 0.4);
const float METAL_OF[14] = float[](0.0, 0.0, 0.0, 0.0, 0.72, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);

int kind_of(float a) {
	return clamp(int((1.0 - a) * 32.0 + 0.5), 0, 13);
}

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}
