// Ceu com sol, lua, estrelas e nuvens.
shader_type sky;
render_mode use_half_res_pass;
#include "res://sombreadores/comum.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float breu = 0.0;
float dn(vec2 q) { return texture(ruido, q).r * 0.60 + texture(ruido, q * 2.7 + 0.3).g * 0.27 + texture(ruido, q * 7.9).g * 0.13; }
void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0), s = max(dot(d, sol_direcao), 0.0);
	vec3 c = mix(ceu_horizonte, ceu_alto, 1.0 - pow(1.0 - h, 3.2)) + sol_cor * (pow(s, 5.0) * 0.055 * (1.0 + 2.0 * pow(1.0 - h, 5.0)) + pow(s, 48.0) * 0.12);
	c *= d.y < 0.0 ? mix(1.0, 0.72, clamp(-d.y * 3.0, 0.0, 1.0)) : 1.0;
	if (!AT_CUBEMAP_PASS) {
		c += sol_cor * smoothstep(0.99984, 0.99991, s) * 26.0 * (1.0 - noite);
		if (d.y > 0.0 && noite > 0.1) {
			vec2 q = d.xz / (d.y + 0.35) * 70.0, i = floor(q);
			float k = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5), z = length(fract(q) - 0.5 - 0.3 * vec2(fract(k * 91.0) - 0.5, fract(k * 57.0) - 0.5));
			c += vec3(0.8, 0.88, 1.0) * smoothstep(0.985, 1.0, k) * smoothstep(0.10, 0.0, z) * 1.6 * noite * smoothstep(0.05, 0.4, d.y) * (1.0 - breu);
			c += vec3(0.9, 0.95, 1.0) * smoothstep(0.9991, 0.9994, s) * 2.2 * noite * (1.0 - breu);
		}
	}
	if (d.y > 0.012) {
		vec2 q = d.xz / (d.y + 0.07) * 0.115 + POSITION.xz / 60000.0 + TIME * vec2(0.00035, 0.00012);
		float cv = smoothstep(0.50, 0.70, dn(q)) * nuvens;
		if (cv > 0.0) {
			float tr = exp(-max(dn(q + sol_direcao.xz * 0.022 / max(sol_direcao.y + 0.25, 0.3)) - 0.46, 0.0) * 7.0);
			vec3 nu = sol_cor * (0.10 + 0.42 * tr + 0.75 * pow(s, 8.0) * tr * (1.0 - cv * 0.7)) + ceu_alto * (0.62 + 0.25 * (1.0 - cv)) + ceu_horizonte * 0.12;
			c = mix(c, nu, cv * smoothstep(0.012, 0.16, d.y) * 0.93);
		}
	}
	COLOR = c;
}
