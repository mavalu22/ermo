// Valores do mundo inteiro, atualizados por ceu.gd a cada quadro.
global uniform vec3 olho;          // posicao da camera principal, tambem na passada de sombra
global uniform float noite;        // 0 dia, 1 noite
global uniform float vento;
global uniform vec3 sol_direcao;
global uniform vec3 sol_cor;
global uniform vec3 ceu_alto;
global uniform vec3 ceu_horizonte;
global uniform float nuvens;

float granulado(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

// quanto a peca aparece a esta distancia: x a y surge, z a w some; x negativo, aparece desde perto
float presenca(vec4 faixa, float d) {
	return min(faixa.x < 0.0 ? 1.0 : smoothstep(faixa.x, faixa.y, d), 1.0 - smoothstep(faixa.z, faixa.w, d));
}
