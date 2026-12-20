// Gente, bichos e o que levam na mao. Como objeto.gdshader, com cores por figura, piscar de golpe e virar cinza.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://sombreadores/comum.gdshaderinc"
#include "res://gerado/paleta.gdshaderinc"
uniform sampler2DArray cores : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray relevos : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
instance uniform vec3 cor1 : source_color = vec3(0.75, 0.70, 0.62);
instance uniform vec3 cor2 : source_color = vec3(0.35, 0.28, 0.22);
instance uniform vec3 pele : source_color = vec3(0.55, 0.36, 0.25);
instance uniform float golpe = 0.0;          // 1 no instante em que apanha
instance uniform float cinza = 0.0;          // 0 inteiro, 1 desfeito
varying flat ivec2 tipo;
varying flat float sorte;
varying vec3 cor;
varying vec3 local;
varying vec3 normal_m;
varying vec3 tangente_m;

void vertex() {
	ivec4 m = ivec4(round(CUSTOM0 * 255.0));
	tipo = m.xz;
	sorte = float(m.w) * 0.013;
	cor = m.y == 1 ? cor1 : m.y == 2 ? cor2 : m.y == 4 ? pele : TOM[m.y];
	local = VERTEX;
	mat3 giro = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	normal_m = giro * NORMAL;
	tangente_m = giro * (abs(NORMAL.y) > 0.99 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)));
}

void fragment() {
	float borda = 0.0;
	if (cinza > 0.0) {
		float g = texture(ruido, local.xy * 0.9 + local.z * 0.4).r * 0.6 + texture(ruido, local.zy * 2.3).g * 0.4;
		float c = cinza * 0.75 + 0.15;
		if (g < c) { discard; }
		borda = smoothstep(c + 0.06, c, g);
	}
	vec3 N = normalize(normal_m);
	NORMAL = normalize(mat3(VIEW_MATRIX) * N);
	int f = tipo.y;
	if (f == 1) {                              // vidro: de noite, algumas janelas acendem
		vec2 q = floor(local.xy * vec2(0.9, 0.6) + 0.5);
		float acesa = step(0.42, fract(sin(dot(q, vec2(12.9, 78.2)) + sorte * 91.7) * 437.5));
		ALBEDO = vec3(0.02, 0.024, 0.03); ROUGHNESS = 0.06; SPECULAR = 0.8;
		EMISSION = vec3(1.0, 0.50, 0.16) * 1.3 * acesa * noite * (0.75 + 0.35 * sin(local.y * 5.0 + sorte));
	} else if (f == 2) {
		ALBEDO = vec3(0.0); EMISSION = vec3(3.6, 1.75, 0.55) * (1.0 + 0.12 * sin(TIME * 11.0 + sorte * 9.0));
	} else if (f == 3) {
		ALBEDO = vec3(0.6, 0.57, 0.5); ROUGHNESS = 0.3; EMISSION = vec3(4.2, 2.3, 0.85) * (1.0 + 0.08 * sin(TIME * 9.0 + sorte * 20.0)) * noite;
	} else if (f == 6) {
		ALBEDO = vec3(0.010, 0.009, 0.008); ROUGHNESS = 1.0; SPECULAR = 0.0;
	} else {
		float L = float(tipo.x);
		vec4 a, m;
		if (f == 4) {                          // pedra: projetada pelos tres lados
			vec3 w = pow(abs(N), vec3(4.0)); w /= w.x + w.y + w.z;
			vec3 u = local / 2.2 + sorte;
			a = texture(cores, vec3(u.zy, L)) * w.x + texture(cores, vec3(u.xz, L)) * w.y + texture(cores, vec3(u.xy, L)) * w.z;
			m = texture(relevos, vec3(u.zy, L)) * w.x + texture(relevos, vec3(u.xz, L)) * w.y + texture(relevos, vec3(u.xy, L)) * w.z;
		} else {
			vec3 u = vec3(f == 5 ? UV + sorte * vec2(5.3, 2.9) : UV, L);
			a = texture(cores, u); m = texture(relevos, u);
		}
		vec3 T = normalize(tangente_m - N * dot(tangente_m, N)), B = cross(N, T);
		vec2 d = (m.xy * 2.0 - 1.0) * (1.0 - 0.7 * smoothstep(40.0, 200.0, length(VERTEX)));
		NORMAL = normalize(mat3(VIEW_MATRIX) * (N + T * d.x + B * d.y));
		vec3 c = a.rgb * cor;
		if (f == 5) {                          // parede: barro respingado no pe e escorrido de chuva
			float g = texture(ruido, vec2(local.x + local.z, local.y) * 0.11 + sorte).r, e = texture(ruido, vec2((local.x + local.z) * 0.5, local.y * 0.045) + sorte * 1.7).g;
			c = mix(c, c * vec3(0.58, 0.47, 0.34), smoothstep(1.3 * g + 0.25, 0.0, local.y - 0.15) * 0.62) * (1.0 - 0.24 * smoothstep(0.50, 0.72, e) * smoothstep(0.5, 2.6, local.y));
		}
		ALBEDO = c * mix(0.45, 1.0, COLOR.a); ROUGHNESS = clamp(a.a, 0.2, 1.0); SPECULAR = 0.35;
		AO = m.w * COLOR.a; AO_LIGHT_AFFECT = 0.2;
	}
	ALBEDO = mix(ALBEDO, vec3(0.10, 0.095, 0.09), clamp(cinza * 2.5, 0.0, 1.0) * 0.85);
	EMISSION += vec3(1.0, 0.82, 0.62) * golpe * 0.55 + vec3(1.0, 0.42, 0.10) * borda * 1.6;
}
