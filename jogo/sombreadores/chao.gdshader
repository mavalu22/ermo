// Copyright © 2023-2026 Cory Petkovsek, Roope Palmroos, and Contributors.
// Geometria e alturas: sombreador minimo do Terrain3D (MIT). A pintura do chao, de fragment() em diante,
// e a da maquete do Ermo: oito regioes, estradas e ruas por campo de distancia, rocha nas encostas, neve e beira de agua.

shader_type spatial;
render_mode blend_mix,depth_draw_opaque,cull_back,diffuse_burley,specular_schlick_ggx,skip_vertex_transform;

// Defined Constants
#define MAX_REGIONS 1024 // Match Terrain3DMaterial.max_regions. Set to 64-256 for mobile

// Inline Functions
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    #define fma(a, b, c) ((a) * (b) + (c))
    #define dFdxCoarse(a) dFdx(a)
    #define dFdyCoarse(a) dFdy(a)
#endif

// Private uniforms
// Commented uniforms aren't needed for this shader, but are available for your own needs.
group_uniforms private;
uniform vec3 _target_pos = vec3(0.f);
uniform float _mesh_size = 48.f;
uniform float _subdiv = 1.f;
uniform uint _background_mode = 1u; // NONE = 0, FLAT = 1, NOISE = 2
uniform uint _mouse_layer = 0x80000000u; // Layer 32
uniform float _vertex_spacing = 1.0;
uniform float _vertex_density = 1.0; // = 1./_vertex_spacing
uniform float _region_size = 1024.0;
uniform float _region_texel_size = 0.0009765625; // = 1./region_size
uniform int _region_map_size = 32;
uniform int _region_map[1024];
//uniform vec2 _region_locations[MAX_REGIONS];
//uniform float _texture_normal_depth_array[32];
//uniform float _texture_ao_strength_array[32];
//uniform float _texture_ao_affect_array[32];
//uniform float _texture_roughness_mod_array[32];
//uniform float _texture_uv_scale_array[32];
//uniform vec2 _texture_detile_array[32];
//uniform vec4 _texture_color_array[32];
uniform highp sampler2DArray _height_maps : repeat_disable;
uniform highp sampler2DArray _control_maps : repeat_disable;
uniform highp sampler2DArray _color_maps : filter_linear_mipmap, repeat_disable;
//uniform highp sampler2DArray _texture_array_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
//uniform highp sampler2DArray _texture_array_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
group_uniforms;

// Public uniforms
group_uniforms general_uniforms;
uniform bool flat_terrain_normals = false;
group_uniforms;

#include "res://sombreadores/comum.gdshaderinc"
#include "res://gerado/paleta.gdshaderinc"
uniform sampler2DArray cores : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray relevos : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D regiao0 : filter_linear_mipmap, repeat_disable;
uniform sampler2D regiao1 : filter_linear_mipmap, repeat_disable;
const float LADO = 16384.0;

// Varyings & Types
// Some are required for editor functions
varying vec3 v_vertex;
varying float v_vertex_xz_dist;
varying vec3 v_camera_pos;

////////////////////////
// Vertex
////////////////////////

// Takes in world space XZ (UV) coordinates
// Returns ivec3 with:
// XY: (0 to _region_size - 1) coordinates within a region
// Z: layer index used for texturearrays, -1 if not in a region
ivec3 get_index_coord(const vec2 uv) {
	vec2 r_uv = round(uv);
	ivec2 pos = ivec2(floor(r_uv * _region_texel_size)) + (_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(_region_map_size));
	int map_val = _region_map[pos.y * _region_map_size + pos.x];
	int raw_index = map_val - 1;
	// Real regions limited by max_regions
	int is_region = bounds * int(raw_index >= 0) * int(raw_index < MAX_REGIONS);
	// Editor dummies are negative; keep them != -1 so the shader still sees a region
	int is_dummy = bounds * int(map_val < 0);
	int layer_index = is_region * raw_index
	               + is_dummy * (map_val - 1)
	               - (1 - is_region - is_dummy);
	return ivec3(ivec2(mod(r_uv, _region_size)), layer_index);
}

// Takes in world space XZ (UV) and returns if the coordinate should be part of the NONE background.
bool is_none_bg(const vec2 uv) {
	ivec4 regions = ivec4(
		get_index_coord(uv - vec2(0.5, 0.0)).z,
		get_index_coord(uv - vec2(0.0, 0.5)).z,
		get_index_coord(uv + vec2(1.0, 0.0)).z,
		get_index_coord(uv + vec2(0.0, 1.0)).z);
	return any(equal(regions, ivec4(-1)));
}

float interpolated_height(vec2 pos) {
	const vec2 offsets = vec2(0, 1);
	vec2 index_id = floor(pos);
	ivec3 index[4];
	index[0] = get_index_coord(index_id + offsets.xy);
	index[1] = get_index_coord(index_id + offsets.yy);
	index[2] = get_index_coord(index_id + offsets.yx);
	index[3] = get_index_coord(index_id + offsets.xx);
	float h0 = texelFetch(_height_maps, index[0], 0).r;
	float h1 = texelFetch(_height_maps, index[1], 0).r;
	float h2 = texelFetch(_height_maps, index[2], 0).r;
	float h3 = texelFetch(_height_maps, index[3], 0).r;
	vec2 f = fract(pos);
	vec2 i = 1.0 - f;
	vec4 w = vec4(i.x * f.y, f.x * f.y, f.x * i.y, i.x * i.y);
	float h = h0 * w[0] + h1 * w[1] + h2 * w[2] + h3 * w[3];
	return h;
}

void vertex() {
	// Save Camera Position to varying for access in later functions
	v_camera_pos = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;

	// Get vertex of flat plane in world coordinates and set world UV
	v_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	// Distance from target node to vertex on a flat plane
	v_vertex_xz_dist = length(v_vertex.xz - _target_pos.xz);

	// Geomorph vertex across clipmap LODs, set end and start for linear height interpolate
	float scale = MODEL_MATRIX[0][0];
	float inv_scale = 1.0 / scale;
	float max_xz = max(abs(v_vertex.x - _target_pos.x), abs(v_vertex.z - _target_pos.z));
	float vertex_lerp = smoothstep(0.0, 1.0, (max_xz * inv_scale - _mesh_size - 4.0) / (_mesh_size - 4.0));
	vec2 vertex_fract = fract(VERTEX.xz * 0.5) * 2.0;
	// For LOD0 morph from a regular grid to an alternating grid to align with LOD1+
	vec2 shift = (scale < _vertex_spacing / _subdiv + 1e-6) ? // LOD0 or not
		// Shift from regular to symmetric
		mix(vertex_fract, vec2(vertex_fract.x, -vertex_fract.y),
			round(fract(round(mod(v_vertex.z * inv_scale, 4.0)) *
			round(mod(v_vertex.x * inv_scale, 4.0)) * 0.25))) :
		// Symmetric shift
		vertex_fract * round((fract(v_vertex.xz * 0.25 * inv_scale) - 0.5) * 4.0);
	vec2 start_pos = v_vertex.xz * _vertex_density;
	vec2 end_pos = (v_vertex.xz - shift * scale) * _vertex_density;
	v_vertex.xz -= shift * scale * vertex_lerp;

	// UV coordinates in region space. 0-1 covers 1 region, 1-2 is the next region, etc.
	UV = v_vertex.xz * _vertex_density;

	// UV coordinates in region space + texel offset. Values are 0 to 1 within regions
	UV2 = fma(UV, vec2(_region_texel_size), vec2(0.5 * _region_texel_size));

	// Discard vertices for Holes. 1 lookup
	ivec3 v_region = get_index_coord(start_pos);
	uint control = floatBitsToUint(texelFetch(_control_maps, v_region, 0)).r;
	bool hole = bool(control >>2u & 0x1u);

	// Show holes to all cameras except mouse camera (on exactly 1 layer)
	if ( !(CAMERA_VISIBLE_LAYERS == _mouse_layer) &&
			(hole || (_background_mode == 0u && is_none_bg(UV)))) {
		v_vertex.x = 0. / 0.;
	} else {
		// Set final vertex height.
		float h;
		// This branch is static for each of the clipmap segments
		// Interpolated reads only occur where sub-texel values are required.
		if (scale < _vertex_spacing) {
			h = interpolated_height(UV);
		} else {
			ivec3 coord_a = get_index_coord(start_pos);
			ivec3 coord_b = get_index_coord(end_pos);
			h = mix(texelFetch(_height_maps, coord_a, 0).r,texelFetch(_height_maps, coord_b, 0).r,vertex_lerp);
		}
		v_vertex.y = h;
	}

	// Convert model space to view space w/ skip_vertex_transform render mode
	VERTEX = (VIEW_MATRIX * vec4(v_vertex, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	BINORMAL = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
	TANGENT = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
}

////////////////////////
// Fragment
////////////////////////

// soma uma camada de material: cor, relevo (xy), fresta (z) e aspereza (w)
void por(float camada, float esc, vec2 w, vec2 dx, vec2 dy, vec3 tinta, float p, bool tingir, float dist, inout vec4 ac, inout vec4 an) {
	vec3 u = vec3(w / esc, camada);
	vec4 a = textureGrad(cores, u, dx / esc, dy / esc), n = textureGrad(relevos, u, dx / esc, dy / esc);
	vec3 media = textureLod(cores, vec3(0.5, 0.5, camada), 10.0).rgb;
	float longe = smoothstep(14.0, 110.0, dist);
	if (longe > 0.0) {                         // de longe, mistura uma copia maior e girada, para a repeticao nao aparecer
		vec3 b = textureGrad(cores, vec3(vec2(w.y, -w.x) * 0.173 / esc, camada), dx * 0.173 / esc, dy * 0.173 / esc).rgb;
		a.rgb = mix(a.rgb, a.rgb * 0.45 + b * 0.55, longe);
	}
	vec3 c = tingir ? tinta * (a.rgb / media) : a.rgb * tinta;
	float k = p * (0.25 + pow(n.z + 0.05, 2.0) * 2.4);
	ac += vec4(c, 1.0) * k;
	an += vec4(n.xy * 2.0 - 1.0, n.w, a.a) * k;
}

void fragment() {
	// Recover UVs
	vec2 uv = UV;
	//vec2 uv2 = UV2;

	// Lookup offsets, ID and blend weight
	const vec3 offsets = vec3(0, 1, 2);
	vec2 index_id = floor(uv);
	vec2 weight = min(fract(uv), 1.0 - 1e-7);
	vec2 invert = 1.0 - weight;
	vec4 weights = vec4(
		invert.x * weight.y, // 0
		weight.x * weight.y, // 1
		weight.x * invert.y, // 2
		invert.x * invert.y  // 3
	);

	vec3 base_ddx = dFdxCoarse(v_vertex);
	vec3 base_ddy = dFdyCoarse(v_vertex);
	//vec4 base_derivatives = vec4(base_ddx.xz, base_ddy.xz);
	// Calculate the effective mipmap for regionspace, and if less than 0,
	// skip all extra lookups required for bilinear blend.
	float region_mip = log2(max(length(base_ddx.xz), length(base_ddy.xz)) * _vertex_density);
	bool bilerp = region_mip < 4.0;

	ivec3 index[4];
	// control map lookups, used for some normal lookups as well
	index[0] = get_index_coord(index_id + offsets.xy);
	index[1] = get_index_coord(index_id + offsets.yy);
	index[2] = get_index_coord(index_id + offsets.yx);
	index[3] = get_index_coord(index_id + offsets.xx);

	// Terrain normals
	vec3 index_normal[4];
	float h[4];
	// allows additional derivatives, eg world noise, brush previews etc
	float u = 0.0;
	float v = 0.0;

	// Re-use index[] for the first lookups, skipping some math. 3 lookups
	h[3] = texelFetch(_height_maps, index[3], 0).r; // 0 (0,0)
	h[2] = texelFetch(_height_maps, index[2], 0).r; // 1 (1,0)
	h[0] = texelFetch(_height_maps, index[0], 0).r; // 2 (0,1)
	index_normal[3] = normalize(vec3(h[3] - h[2] + u, _vertex_spacing, h[3] - h[0] + v));

	// Set flat world normal - overriden if bilerp is true
	vec3 w_normal = index_normal[3];

	// Branching smooth normals must be done seperatley for correct normals at all 4 index ids
	if (bilerp) {
		// 5 lookups
		// Fetch the additional required height values for smooth normals
		h[1] = texelFetch(_height_maps, index[1], 0).r; // 3 (1,1)
		float h_4 = texelFetch(_height_maps, get_index_coord(index_id + offsets.yz), 0).r; // 4 (1,2)
		float h_5 = texelFetch(_height_maps, get_index_coord(index_id + offsets.zy), 0).r; // 5 (2,1)
		float h_6 = texelFetch(_height_maps, get_index_coord(index_id + offsets.zx), 0).r; // 6 (2,0)
		float h_7 = texelFetch(_height_maps, get_index_coord(index_id + offsets.xz), 0).r; // 7 (0,2)

		// Calculate the normal for the remaining index ids.
		index_normal[0] = normalize(vec3(h[0] - h[1] + u, _vertex_spacing, h[0] - h_7 + v));
		index_normal[1] = normalize(vec3(h[1] - h_5 + u, _vertex_spacing, h[1] - h_4 + v));
		index_normal[2] = normalize(vec3(h[2] - h_6 + u, _vertex_spacing, h[2] - h[1] + v));

		// Set interpolated world normal
		w_normal =
			index_normal[0] * weights[0] +
			index_normal[1] * weights[1] +
			index_normal[2] * weights[2] +
			index_normal[3] * weights[3] ;
	}

	// ------------------------------------------------ pintura
	vec3 N = normalize(w_normal), p = v_vertex;
	vec2 w = p.xz, dx = base_ddx.xz, dy = base_ddy.xz;
	float dist = length(p - v_camera_pos);
	vec2 praia = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		uint c = floatBitsToUint(texelFetch(_control_maps, index[i], 0).r);
		praia += vec2(float(c >> 7u & 255u), float(c >> 15u & 255u)) / 255.0 * weights[i];
	}
	vec2 ru = UV2;
	ivec2 rp = ivec2(floor(ru)) + _region_map_size / 2;
	vec4 m = textureLod(_color_maps, vec3(fract(ru), float(_region_map[rp.y * _region_map_size + rp.x] - 1)), max(region_mip, 0.0));
	m.rgb = (m.rgb - 0.5) * 16.0;
	vec4 r1 = texture(ruido, w / 410.0), r2 = texture(ruido, w / 67.0), r3 = texture(ruido, w / 9.3);
	vec2 q = (w + (vec2(r1.g, r1.a) - 0.5) * 110.0 + (r2.rg - 0.5) * 26.0) / LADO + 0.5;
	vec4 ra = texture(regiao0, q), rb = texture(regiao1, q);
	float W[8] = { ra.x, ra.y, ra.z, ra.w, rb.x, rb.y, rb.z, rb.w };
	float soma = max(dot(ra + rb, vec4(1.0)), 0.001);
	float t = smoothstep(0.40, 0.60, r1.r * 0.6 + r2.g * 0.4);
	float pl[5] = { 0.0, 0.0, 0.0, 0.0, 0.0 };
	vec3 tl[5] = { vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0) };
	vec3 cr = vec3(0.0), cc = vec3(0.0);
	float cob = 0.0;
	for (int i = 0; i < 8; i++) {
		float k = W[i] / soma;
		if (k < 0.02) { continue; }
		float tb = k * t, ta = k - tb;
		pl[MAT_A[i]] += ta; tl[MAT_A[i]] += CHAO_A[i] * ta;
		pl[MAT_B[i]] += tb; tl[MAT_B[i]] += CHAO_B[i] * tb;
		float faixa = i == 3 ? 0.80 + 0.42 * step(0.5, fract(p.y / 23.0 + r1.g * 1.3)) * step(0.28, fract(p.y / 9.0 + r2.r * 0.5)) : 1.0;   // camadas das chapadas
		cr += PEDRA[i] * k * faixa; cc += COPA[i] * k; cob += COBERTURA[i] * k;
	}
	float jag = (r3.r - 0.5) * 1.5 + (r2.a - 0.5) * 0.8;
	float terra = smoothstep(-0.35, 0.45, m.y + jag * 0.7), pedra = smoothstep(-0.12, 0.16, m.x + jag * 0.32);
	float laje = smoothstep(-0.10, 0.10, m.z + jag * 0.10) * (1.0 - pedra), pisado = m.w * smoothstep(0.25, 0.75, m.w * 0.75 + r3.g * 0.6);
	float ing = N.y + (r2.g - 0.5) * 0.16 + (r3.r - 0.5) * 0.08;
	float ro = smoothstep(0.80, 0.66, ing) * (1.0 - max(terra, max(pedra, laje)));
	float neve = smoothstep(470.0, 620.0, p.y + (r1.r - 0.5) * 260.0) * smoothstep(0.60, 0.78, ing);
	float mar = praia.x * (1.0 - 0.8 * max(pedra, laje));
	float resto = (1.0 - ro) * (1.0 - neve) * (1.0 - max(pedra, laje));
	float sujo = clamp(max(terra, pisado * 0.85), 0.0, 1.0), trilho = 0.0;
	if (terra > 0.0 && m.y > 0.6) { trilho = smoothstep(0.32, 0.10, abs(m.y - 1.45)); }
	vec4 ac = vec4(0.0), an = vec4(0.0);
	for (int i = 0; i < 5; i++) { if (i != 3) { pl[i] *= 1.0 - mar * 0.85; tl[i] *= 1.0 - mar * 0.85; } }
	pl[3] = mix(pl[3], 1.0, mar * 0.85);
	tl[3] = mix(tl[3], mix(vec3(0.50, 0.39, 0.25), vec3(0.70, 0.59, 0.40), W[5] / soma), mar * 0.85);
	for (int i = 0; i < 5; i++) {
		float k = pl[i] * resto * (1.0 - sujo);
		if (k > 0.03) { por(CAMADA[i], ESCALA[i], w, dx, dy, tl[i] / max(pl[i], 0.001), k, true, dist, ac, an); }
	}
	if (sujo * resto > 0.03) { por(M_TERRA, E_TERRA, w, dx, dy, mix(vec3(0.36, 0.22, 0.12), cr * 0.95, 0.35) * (1.0 - 0.22 * trilho), sujo * resto, true, dist, ac, an); }
	if (pedra > 0.02) { por(M_CALCAMENTO, E_CALCAMENTO, w, dx, dy, vec3(1.02, 0.98, 0.92), pedra, false, dist, ac, an); }
	if (laje > 0.02) { por(M_LAJE, E_LAJE, w, dx, dy, vec3(1.0, 0.97, 0.91), laje, false, dist, ac, an); }
	if (neve > 0.02) { por(M_NEVE, E_NEVE, w, dx, dy, vec3(0.95), neve * (1.0 - ro), false, dist, ac, an); }
	vec3 n = N, c = vec3(0.0);
	float ao = 1.0, rug = 0.95;
	if (ac.w > 0.0) {
		c = ac.rgb / ac.w;
		vec3 nl = an.xyz / ac.w;
		vec2 d = nl.xy * (1.0 - 0.85 * smoothstep(40.0, 260.0, dist));
		n = normalize(vec3(N.x + d.x * N.y, N.y, N.z + d.y * N.y));
		ao = nl.z; rug = an.w / ac.w;
	}
	if (ro > 0.02) {                          // rocha projetada pelos lados, com escalas maiores de longe
		float e = E_ROCHA * 1.6, kx = abs(N.x) / (abs(N.x) + abs(N.z) + 0.0001);
		vec3 media = textureLod(cores, vec3(0.5, 0.5, M_ROCHA), 10.0).rgb;
		vec3 x1 = textureGrad(cores, vec3(p.zy / e, M_ROCHA), base_ddx.zy / e, base_ddy.zy / e).rgb, x2 = textureGrad(cores, vec3(p.xy / e, M_ROCHA), base_ddx.xy / e, base_ddy.xy / e).rgb;
		vec4 n1 = textureGrad(relevos, vec3(p.zy / e, M_ROCHA), base_ddx.zy / e, base_ddy.zy / e), n2 = textureGrad(relevos, vec3(p.xy / e, M_ROCHA), base_ddx.xy / e, base_ddy.xy / e);
		bool zy = kx > 0.5;
		vec2 lado = zy ? p.zy : p.xy, lx = zy ? base_ddx.zy : base_ddx.xy, ly = zy ? base_ddy.zy : base_ddy.xy;
		vec3 f1 = textureGrad(cores, vec3(lado * 0.23 / e, M_ROCHA), lx * 0.23 / e, ly * 0.23 / e).rgb;
		vec3 f2 = textureGrad(cores, vec3(lado.yx * 0.061 / e + 0.3, M_ROCHA), lx.yx * 0.061 / e, ly.yx * 0.061 / e).rgb;
		vec3 cx = mix(mix(mix(x2, x1, kx), f1, 0.55 * smoothstep(20.0, 160.0, dist)), f2, 0.5 * smoothstep(200.0, 1100.0, dist));
		vec4 nx = mix(n2, n1, kx);
		vec2 d = (nx.xy * 2.0 - 1.0) * (1.0 - 0.8 * smoothstep(60.0, 400.0, dist));
		vec3 nr = normalize(N + vec3(d.x * (1.0 - kx), d.y, d.x * kx) * 1.1);
		c = mix(c, cr * cx / media, ro); n = normalize(mix(n, nr, ro)); ao = mix(ao, nx.w, ro); rug = mix(rug, 0.88, ro);
	}
	float copa = cob * smoothstep(1000.0, 1700.0, dist) * (1.0 - ro) * (1.0 - neve) * (1.0 - max(terra, max(pedra, laje))) * (1.0 - mar);   // mata que ja nao se desenha
	c = mix(c, cc * (0.75 + 0.5 * r2.g), copa * 0.9) * (0.86 + 0.28 * r1.g) * mix(1.0, 0.52, praia.y);
	rug = mix(rug, 0.35, praia.y * 0.8);

	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	ALBEDO = c;
	ROUGHNESS = clamp(rug, 0.2, 1.0);
	SPECULAR = 0.35;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
}
