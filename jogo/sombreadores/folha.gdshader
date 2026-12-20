// Copas e plantas de perto: cartoes com recorte, luz que atravessa e vento.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, alpha_to_coverage, diffuse_burley, specular_schlick_ggx;
#include "res://sombreadores/comum.gdshaderinc"
#include "res://gerado/paleta.gdshaderinc"
uniform sampler2DArray folhas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 faixa = vec4(-1.0, 0.0, 100000000.0, 1000000000.0);
instance uniform float balanco = 1.0;
varying flat int camada;
varying vec3 cor;
varying vec3 normal_m;
varying float aparece;

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	aparece = presenca(faixa, distance(raiz.xz, olho.xz));
	ivec4 m = ivec4(round(CUSTOM0 * 255.0));
	camada = m.x;
	cor = m.y == 1 ? COLOR.rgb : TOM[m.y];
	normal_m = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)) * NORMAL;
	float f = vento * balanco, o = raiz.x * 0.07 + raiz.z * 0.05;
	vec3 v = VERTEX;
	VERTEX.xz += f * vec2(sin(TIME * 0.9 + o) + 0.5 * sin(TIME * 2.1 + o * 2.3), cos(TIME * 0.8 + o * 1.3) * 0.6) * v.y * v.y * 0.0011;
	VERTEX += f * 0.045 * vec3(sin(TIME * 3.1 + v.x * 1.7 + v.y * 2.0 + o), sin(TIME * 2.6 + v.z * 1.9 + o) * 0.7, cos(TIME * 2.9 + v.x * 1.3 + v.z * 1.5)) * min(v.y * 0.5 + 0.15, 1.0);
	if (aparece <= 0.0) { VERTEX = vec3(0.0); }
}

void fragment() {
	if (aparece < 1.0 && granulado(FRAGCOORD.xy) > aparece) { discard; }
	vec4 a = texture(folhas, vec3(UV, float(camada)));
	vec3 media = textureLod(folhas, vec3(0.5, 0.5, float(camada)), 9.0).rgb;
	float lod = max(0.0, log2(max(length(dFdx(UV)), length(dFdy(UV))) * 512.0));
	vec3 c = a.rgb * (camada == F_CAPIM ? 0.86 : camada == F_FLORES ? 0.80 : 0.56) / media * cor * mix(0.55, 1.0, COLOR.a);
	ALPHA = a.a * (1.0 + lod * 0.22);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.35;
	ALPHA_TEXTURE_COORDINATE = UV * 512.0;
	NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(normal_m));
	ALBEDO = c; ROUGHNESS = 0.75; SPECULAR = 0.2;
	BACKLIGHT = c * vec3(0.55, 0.62, 0.28);
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.1;
}
