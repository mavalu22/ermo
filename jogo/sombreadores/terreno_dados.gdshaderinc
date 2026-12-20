// Leitura dos mapas do Terrain3D fora do sombreador do chao (capim e plantas rasteiras).
uniform float _vertex_spacing = 2.0;
uniform float _vertex_density = 0.5;
uniform float _region_size = 1024.0;
uniform float _region_texel_size = 0.0009765625;
uniform int _region_map_size = 32;
uniform int _region_map[1024];
uniform highp sampler2DArray _height_maps : repeat_disable, filter_nearest;
uniform highp sampler2DArray _control_maps : repeat_disable, filter_nearest;
uniform highp sampler2DArray _color_maps : repeat_disable, filter_linear;

ivec3 ponto(vec2 uv) {
	vec2 r = round(uv);
	ivec2 p = ivec2(floor(r * _region_texel_size)) + _region_map_size / 2;
	int dentro = int(uint(p.x | p.y) < uint(_region_map_size));
	return ivec3(ivec2(mod(r, _region_size)), _region_map[p.y * _region_map_size + p.x] * dentro - 1);
}
// altura em xz e inclinacao (dy/dx, dy/dz)
vec3 chao_em(vec2 p) {
	vec2 u = p * _vertex_density, i = floor(u), f = u - i;
	float a = texelFetch(_height_maps, ponto(i), 0).r, b = texelFetch(_height_maps, ponto(i + vec2(1.0, 0.0)), 0).r;
	float c = texelFetch(_height_maps, ponto(i + vec2(0.0, 1.0)), 0).r, d = texelFetch(_height_maps, ponto(i + vec2(1.0, 1.0)), 0).r;
	return vec3(mix(mix(a, b, f.x), mix(c, d, f.x), f.y), (mix(b, d, f.y) - mix(a, c, f.y)) * _vertex_density, (mix(c, d, f.x) - mix(a, b, f.x)) * _vertex_density);
}
// distancia em metros para dentro de calcamento, terra e laje (negativa fora), e pisado de 0 a 1
vec4 marcas_em(vec2 p) {
	vec2 u = (p * _vertex_density + 0.5) * _region_texel_size;
	ivec2 q = ivec2(floor(u)) + _region_map_size / 2;
	vec4 m = textureLod(_color_maps, vec3(fract(u), float(_region_map[q.y * _region_map_size + q.x] - 1)), 0.0);
	return vec4((m.rgb - 0.5) * 16.0, m.a);
}
// x praia, y molhado
vec2 beira_em(vec2 p) {
	uint v = floatBitsToUint(texelFetch(_control_maps, ponto(p * _vertex_density), 0).r);
	return vec2(float(v >> 7u & 255u), float(v >> 15u & 255u)) / 255.0;
}
