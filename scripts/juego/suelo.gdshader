shader_type canvas_item;
// 0.9: suelo del original. Cada tile lleva su material (textura del cliente). Donde un terreno de más prioridad
// toca a otro, se dibuja su forma de borde (ground-shape-*: relleno blanco, tinta negra; 4 variantes) sobre el vecino,
// como hace el juego. La ventana de tiles alrededor del jugador la calcula mapa.gd (biomas, Perlin y estructuras).

uniform sampler2D mapa : filter_nearest;            // R = índice de material (0..255), G = 1 si un vecino tiene más prioridad (1.0.11)
uniform sampler2D ruido_tex : filter_linear, repeat_enable;   // 1.0.11: ruido de valor precalculado (256x256)
uniform vec2 tam;                                     // tiles de la ventana
uniform vec2 origen;                                  // tile de la esquina de la ventana
uniform sampler2DArray suelos : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray formas : filter_linear_mipmap;
uniform float m_tex[64];
uniform float m_forma[64];
uniform float m_prio[64];
uniform vec3 m_tinte[64];
uniform float m_agua[64];
uniform vec3 brillo = vec3(1.0);
uniform float tiles_por_textura = 16.0;
uniform float ancho_borde = 2.0;                      // un cuadrante de forma abarca 2 tiles (el borde del tile cae en su banda blanca)
uniform vec3 tinta = vec3(0.045, 0.035, 0.06);
uniform float ondulado = 0.32;
uniform bool detalle = true;                          // false: sin bordes entintados (móviles modestos)                        // deformación de los bordes de tile (en tiles)

int mat_en(vec2 t) {
	vec2 c = clamp(t, vec2(0.0), tam - 1.0);
	return int(texelFetch(mapa, ivec2(c), 0).r * 255.0 + 0.5);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// 1.0.11: el mismo ruido de valor suave, pero con una sola lectura de textura (antes 4 hash con seno):
// el filtro lineal entre los valores de la red, con la fracción suavizada, da la misma interpolación
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return texture(ruido_tex, (i + f + 0.5) / 256.0).r;
}

void fragment() {
	vec2 t0 = UV * tam;
	vec2 w = origen + t0;
	// los bordes entre tiles se curvan (como los del original) sin mover la textura
	vec2 t = t0 + ondulado * (vec2(ruido(w * 0.9), ruido(w * 0.9 + 17.3)) - 0.5) * 2.0
	              + ondulado * 0.5 * (vec2(ruido(w * 2.3 + 5.1), ruido(w * 2.3 + 9.7)) - 0.5) * 2.0;
	vec2 ti = floor(t);
	int propio = mat_en(ti);
	int mejor = propio;
	float prio = m_prio[propio];
	int estado = 0;    // 0 propio, 1 tinta, 2 relleno del vecino
	// 1.0.11: la mayoría de los tiles no tiene vecinos de más prioridad: se salta la búsqueda de bordes
	bool hay_borde = texelFetch(mapa, ivec2(clamp(ti, vec2(0.0), tam - 1.0)), 0).g > 0.5;
	for (int dy = -1; dy <= ((detalle && hay_borde) ? 1 : -2); dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			if (dx == 0 && dy == 0) continue;
			vec2 n = ti + vec2(float(dx), float(dy));
			int m = mat_en(n);
			float p = m_prio[m];
			if (p <= m_prio[propio] || p < prio) continue;
			if (m_forma[m] < 0.0) {
				// agua y lodo: sin forma de borde en el original (son la capa de abajo); borde orgánico sin tinta
				vec2 l = abs(t - (n + 0.5));
				float onda = 0.5 + 0.2 * (hash(floor(t * 4.0) + origen) - 0.3);
				if (max(l.x, l.y) < onda && p > prio) { mejor = m; prio = p; estado = 2; }
				continue;
			}
			vec2 q = (t - (n + 0.5)) / ancho_borde + 0.5;
			if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) continue;
			float v = floor(hash(n + origen) * 4.0);
			vec2 uv = (vec2(mod(v, 2.0), floor(v / 2.0)) + q) * 0.5;
			vec4 s = texture(formas, vec3(uv, m_forma[m]));
			if (s.a < 0.5) continue;
			int r = s.r > 0.5 ? 2 : 1;
			if (p > prio) { mejor = m; prio = p; estado = r; }
			else if (m == mejor && r == 2) { estado = 2; }
		}
	}
	vec2 mundo = w;
	vec2 tuv = mundo / tiles_por_textura;
	if (m_agua[mejor] > 0.5) tuv += vec2(TIME * 0.012, TIME * 0.007);
	vec3 col = texture(suelos, vec3(tuv, m_tex[mejor])).rgb * m_tinte[mejor];
	if (estado == 1) col = tinta;
	COLOR = vec4(col * brillo, 1.0);
}
