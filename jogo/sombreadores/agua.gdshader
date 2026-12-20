// Mar, lagoas e rios. CUSTOM0: direcao (xy) e velocidade (z) da correnteza.
shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx;
#include "res://sombreadores/comum.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D regiao1 : filter_linear, repeat_disable;
uniform sampler2D cena : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 mundo;
varying vec3 corrente;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; corrente = CUSTOM0.xyz; }

float on(vec2 p) { return texture(ruido, p).r; }
vec3 onda(vec2 p, vec2 f, float e) {
	vec2 u1 = p / 31.0 + TIME * vec2(0.010, 0.006) - f * TIME * 0.055, u2 = p.yx / 13.0 - TIME * vec2(0.013, 0.008) - f.yx * TIME * 0.11, u3 = p / 4.3 + TIME * vec2(0.03, -0.02) - f * TIME * 0.35;
	vec2 x = vec2(0.006, 0.0), y = vec2(0.0, 0.006);
	vec2 g = vec2(on(u1 + x) - on(u1 - x), on(u1 + y) - on(u1 - y)) * 1.6 + vec2(on(u2 + y) - on(u2 - y), on(u2 + x) - on(u2 - x)) * 1.3 + vec2(on(u3 + x) - on(u3 - x), on(u3 + y) - on(u3 - y)) * 0.9;
	return normalize(vec3(-g.x * e, 1.0, -g.y * e));
}
float ate_o_fundo(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, textureLod(fundo, uv, 0.0).r, 1.0);
	return -v.z / v.w;
}
void fragment() {
	float d = length(VERTEX), z0 = -VERTEX.z;
	vec3 n = onda(mundo.xz, corrente.xy * corrente.z, (1.1 + corrente.z * 1.4) * (1.0 - 0.75 * smoothstep(150.0, 2500.0, d)));
	float cosv = max(z0 / d, 0.2), fu = max(ate_o_fundo(SCREEN_UV, INV_PROJECTION_MATRIX) - z0, 0.0) / cosv;
	vec2 uo = SCREEN_UV + n.xz * 0.045 * min(fu * 0.5, 1.0) * min(6.0 / z0, 1.0);
	float z2 = ate_o_fundo(uo, INV_PROJECTION_MATRIX);
	if (z2 < z0) { uo = SCREEN_UV; } else { fu = max(z2 - z0, 0.0) / cosv; }
	float barro = texture(regiao1, mundo.xz / 16384.0 + 0.5).z;
	vec3 some = exp(-mix(vec3(0.42, 0.12, 0.085), vec3(0.50, 0.36, 0.55), barro) * fu * 0.9);
	float es = texture(ruido, mundo.xz / 5.0 + TIME * 0.02 - corrente.xy * corrente.z * TIME * 0.25).g, be = 0.5 + 0.5 * sin(TIME * 1.1 - fu * 5.0 + es * 5.0);
	float espuma = clamp(smoothstep(0.55, 0.0, fu) * smoothstep(0.40, 0.70, es * 0.8 + be * 0.28) + smoothstep(0.35, 1.1, corrente.z) * smoothstep(0.50, 0.68, es) * 0.8, 0.0, 0.85) * mix(1.0, 0.25, smoothstep(80.0, 600.0, d));
	float borda = smoothstep(0.0, 0.10, fu);
	ALBEDO = mix(mix(vec3(0.020, 0.105, 0.115), vec3(0.075, 0.082, 0.040), barro) * (1.0 - dot(some, vec3(0.333))), vec3(0.80, 0.84, 0.82), espuma) * borda;
	EMISSION = textureLod(cena, uo, 0.0).rgb * mix(vec3(1.0), some, borda) * (1.0 - espuma * borda);
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	ROUGHNESS = mix(0.06, 0.8, espuma); SPECULAR = 0.5 * borda;
}
