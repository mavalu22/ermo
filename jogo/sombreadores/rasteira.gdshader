// Capim, moitas e flores em volta da camera. As instancias sao fixas num quadrado que se repete; a altura vem do terreno.
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, depth_prepass_alpha, alpha_to_coverage, specular_disabled;
#include "res://sombreadores/comum.gdshaderinc"
#include "res://gerado/paleta.gdshaderinc"
#include "res://sombreadores/terreno_dados.gdshaderinc"
uniform sampler2DArray folhas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D regiao0 : filter_linear, repeat_disable;
uniform sampler2D regiao1 : filter_linear, repeat_disable;
uniform float lado = 148.0;                 // tamanho do quadrado que se repete
uniform float densidade[8];                 // chance de existir em cada regiao
uniform float grupo[8];                     // quanto maior, mais em moitas separadas
uniform vec2 escala = vec2(0.42, 1.27);
uniform bool capim = true;
varying flat int camada;
varying vec3 cor;
varying vec3 normal_m;
varying float viva;

float sorteio(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec2 base = MODEL_MATRIX[3].xz, w = base + lado * floor((olho.xz - base) / lado + 0.5);
	float s1 = sorteio(floor(w * 8.0) * 0.013), s2 = sorteio(floor(w * 8.0).yx * 0.017 + 3.0), s3 = sorteio(floor(w * 8.0) * 0.019 + 7.0);
	float d = distance(w, olho.xz), raio = lado * 0.5;
	vec4 r1 = textureLod(ruido, w / 410.0, 0.0), r2 = textureLod(ruido, w / 67.0, 0.0);
	vec2 q = (w + (vec2(r1.g, r1.a) - 0.5) * 110.0 + (r2.rg - 0.5) * 26.0) / 16384.0 + 0.5;
	vec4 ra = textureLod(regiao0, q, 0.0), rb = textureLod(regiao1, q, 0.0);
	float W[8] = { ra.x, ra.y, ra.z, ra.w, rb.x, rb.y, rb.z, rb.w };
	float t = smoothstep(0.40, 0.60, r1.r * 0.6 + r2.g * 0.4), dens = 0.0, gr = 0.0;
	vec3 chao = vec3(0.0);
	for (int i = 0; i < 8; i++) { dens += densidade[i] * W[i]; gr += grupo[i] * W[i]; chao += mix(CHAO_A[i], CHAO_B[i], t) * W[i]; }
	viva = 1.0 - smoothstep(raio * 0.72, raio * 0.98, d);
	if (s1 > dens || textureLod(ruido, w / 95.0, 0.0).g * 2.0 - 1.0 < gr) { viva = 0.0; }
	vec3 h = vec3(0.0);
	if (viva > 0.0) {
		vec4 m = marcas_em(w);
		vec2 b = beira_em(w);
		h = chao_em(w);
		if (max(m.x, max(m.y, m.z)) > (capim ? -0.15 : -0.9) || m.w > 0.35 || b.y > 0.05 || b.x > 0.7 || h.x < 1.4 || h.x > 480.0 || length(h.yz) > 0.8) { viva = 0.0; }
	}
	ivec4 mt = ivec4(round(CUSTOM0 * 255.0));
	camada = mt.x;
	float e = mix(escala.x, escala.y, s2 * s2) * viva, a = s3 * TAU, c = cos(a), s = sin(a);
	vec3 v = VERTEX * e, o;
	v = vec3(c * v.x + s * v.z, v.y, c * v.z - s * v.x);
	float f = vento * (0.35 + 0.65 * textureLod(ruido, w / 60.0 - TIME * 0.02, 0.0).r) * v.y;
	v.xz += f * (capim ? 0.28 : 0.06) * vec2(sin(TIME * 1.7 + w.x * 0.35 + w.y * 0.2), cos(TIME * 1.3 + w.y * 0.3) * 0.6);
	o = vec3(w.x, h.x - 0.04, w.y) + v;
	normal_m = capim ? normalize(vec3(-h.y, 1.0, -h.z) + vec3(c, 0.0, -s) * 0.25) : normalize(vec3(c * NORMAL.x + s * NORMAL.z, NORMAL.y, c * NORMAL.z - s * NORMAL.x));
	cor = capim ? chao * (0.86 + 0.34 * s1) * vec3(1.05, 1.1, 0.92) : (mt.y == 1 ? mix(vec3(0.21, 0.32, 0.045), vec3(0.29, 0.35, 0.07), s1) * (0.88 + 0.26 * s3) : TOM[mt.y]);
	if (viva <= 0.0) { o = vec3(w.x, -5000.0, w.y); }
	VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * normal_m;
}

void fragment() {
	vec4 a = texture(folhas, vec3(UV, float(camada)));
	vec3 media = textureLod(folhas, vec3(0.5, 0.5, float(camada)), 9.0).rgb;
	ALPHA = a.a * (1.0 + max(0.0, log2(max(length(dFdx(UV)), length(dFdy(UV))) * 512.0)) * 0.25);
	ALPHA_SCISSOR_THRESHOLD = 0.45; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * 512.0;
	ALBEDO = a.rgb * (capim ? 0.86 : 0.56) / media * cor * mix(0.55, 1.0, COLOR.a);
	NORMAL = normalize(mat3(VIEW_MATRIX) * normal_m);
	ROUGHNESS = 0.85; BACKLIGHT = ALBEDO * vec3(0.5, 0.56, 0.25);
}
