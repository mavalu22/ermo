// Arvores de longe: um cartao virado para a camera com o retrato do lado certo.
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, depth_prepass_alpha, alpha_to_coverage, shadows_disabled, specular_disabled;
#include "res://sombreadores/comum.gdshaderinc"
uniform sampler2DArray retratos : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray retratos_normal : filter_linear_mipmap, repeat_disable;
instance uniform vec4 faixa = vec4(184.0, 190.0, 1300.0, 1500.0);
instance uniform vec3 especie = vec3(0.0, 10.0, 4.0);    // primeira camada, lado do retrato, altura do centro
varying flat float camada;
varying flat float giro;
varying vec3 cor;
varying float aparece;
const float VOLTAS = 8.0;

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float e = length(MODEL_MATRIX[0].xyz);
	giro = atan(-MODEL_MATRIX[0].z, MODEL_MATRIX[0].x);
	aparece = presenca(faixa, distance(raiz.xz, olho.xz));
	cor = COLOR.rgb;
	vec3 c = raiz + vec3(0.0, especie.z * e, 0.0), v = normalize(olho - c);
	float az = atan(v.x, v.z), alto = step(0.48, asin(clamp(v.y, -1.0, 1.0)));
	camada = especie.x + alto * VOLTAS + mod(floor((az - giro) / TAU * VOLTAS + 0.5), VOLTAS);
	vec3 D = vec3(cos(az), 0.0, -sin(az)), U = alto > 0.5 ? normalize(cross(v, D)) : vec3(0.0, 1.0, 0.0);
	vec3 p = c + (D * VERTEX.x + U * VERTEX.y) * especie.y * e;
	if (aparece <= 0.0) { p = raiz; }
	UV = VERTEX.xy + 0.5;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * v;
}

void fragment() {
	if (aparece < 1.0 && 1.0 - granulado(FRAGCOORD.xy) > aparece) { discard; }
	vec4 a = texture(retratos, vec3(UV, camada)), m = texture(retratos_normal, vec3(UV, camada));
	vec3 n = normalize(m.xyz * 2.0 - 1.0 + 0.0001);
	float s = sin(giro), c = cos(giro);
	n = vec3(c * n.x + s * n.z, n.y, c * n.z - s * n.x);
	ALPHA = a.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * 192.0;
	ALBEDO = a.rgb * mix(vec3(1.0), cor, m.a);
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	ROUGHNESS = 0.85; BACKLIGHT = ALBEDO * vec3(0.5, 0.56, 0.25) * m.a;
}
