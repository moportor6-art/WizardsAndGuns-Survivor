extends RefCounted
## 1.0.5 (de MagicCraft 2.1.20): entrenamiento permanente por familia de arma en la Armería de la Torre (con arcana).
## Las carencias se detectan solas comparando el arma base de cada familia con la mediana de todas las familias
## (tambor, recarga, cadencia, alcance y dispersión): cuestan un 40 % menos y llegan a nivel 8 (el resto, a nivel 5).
## Guardado en la Torre: entreno {familia: {stat: nivel}}.

const T := preload("res://scripts/core/torre.gd")

const STATS := {
	"tambor": {"nombre": "Tambor", "desc": "+15 % de balas en el tambor (al menos +1 en total)", "por": 0.15},
	"recarga": {"nombre": "Recarga", "desc": "recarga un 6 % más rápida", "por": 0.06},
	"cadencia": {"nombre": "Cadencia", "desc": "dispara un 6 % más seguido", "por": 0.06},
	"alcance": {"nombre": "Alcance", "desc": "+6 % de alcance", "por": 0.06},
	"precision": {"nombre": "Precisión", "desc": "−12 % de dispersión", "por": 0.12},
	# 1.0.9: daño, críticos, velocidad de bala, empuje, elementos y balas extra
	"dano": {"nombre": "Daño", "desc": "+5 % de daño de sus balas", "por": 0.05},
	"critico": {"nombre": "Probabilidad de crítico", "desc": "+3 % de crítico", "por": 0.03, "mult": 2},
	"dano_critico": {"nombre": "Daño crítico", "desc": "+10 % de daño en los críticos", "por": 0.10, "mult": 2},
	"vel_bala": {"nombre": "Velocidad de bala", "desc": "balas un 6 % más rápidas", "por": 0.06},
	"empuje": {"nombre": "Empuje", "desc": "+10 % de empuje", "por": 0.10},
	"elemental": {"nombre": "Daño elemental", "desc": "+6 % al fuego, frío, rayo y veneno de sus balas", "por": 0.06},
	"balas_extra": {"nombre": "Balas extra por tiro", "desc": "+1 bala en cada disparo", "por": 1.0, "mult": 6, "tope": 2, "sin_abisal": true},
}
## 1.0.9: el Gunmancer (global, siempre el mismo personaje): se guarda como la familia "_gunmancer"
const GUNMANCER := "_gunmancer"
const STATS_G := {
	"vida_pct": {"nombre": "Vida máxima", "desc": "+5 % de vida máxima", "por": 0.05},
	"p_regen": {"nombre": "Regeneración", "desc": "+2 PS por segundo", "por": 2.0},
	"armadura": {"nombre": "Armadura", "desc": "−3 % de daño recibido", "por": 0.03},
	"esquiva": {"nombre": "Esquiva", "desc": "+2 % de esquivar un golpe", "por": 0.02, "mult": 2},
	"p_esquiva_recarga": {"nombre": "Recarga del dash", "desc": "el dash se recarga un 6 % más rápido", "por": 0.06},
	"p_movimiento": {"nombre": "Velocidad de movimiento", "desc": "+4 % de velocidad", "por": 0.04},
	"robo": {"nombre": "Robo de vida", "desc": "+3 % de curarte un 2 % de la vida al matar", "por": 0.03, "mult": 2},
	"iman": {"nombre": "Imán", "desc": "+12 % de radio para recoger gemas y oro", "por": 0.12},
	"experiencia": {"nombre": "Experiencia", "desc": "+5 % de experiencia", "por": 0.05},
	"oro": {"nombre": "Oro", "desc": "+10 % de oro", "por": 0.10},
}

static func _def(fam: String, st: String) -> Dictionary:
	return STATS_G[st] if fam == GUNMANCER else STATS[st]

## Bonos del Gunmancer para la partida (se suman a los de la Torre)
static func bonos_gunmancer() -> Dictionary:
	var r := {}
	for st in STATS_G:
		var n := nivel(GUNMANCER, st)
		if n > 0:
			r[st] = n * float(STATS_G[st].por)
	return r

const TOPE := 5
const TOPE_CARENCIA := 8
const COSTE_BASE := 40
const COSTE_NIVEL := 40

static var _fam_de: Dictionary = {}
static var _mediana: Dictionary = {}

## Familia de un arma por su id (pistol-1-crafted -> pistol)
static func familia(id_arma: String) -> String:
	if _fam_de.is_empty():
		for f in Datos.familias_armas:
			for n in Datos.familias_armas[f].get("niveles", []):
				_fam_de[str(n)] = str(f)
	return str(_fam_de.get(id_arma, ""))

static func base(fam: String) -> Dictionary:
	var l: Array = Datos.familias_armas.get(fam, {}).get("niveles", [])
	return Datos.armas.get(str(l[0]), {}) if not l.is_empty() else {}

static func _med(k: String) -> float:
	if _mediana.is_empty():
		for kk in ["tambor", "recarga", "entre_tiros", "alcance"]:
			var v: Array = []
			for f in Datos.familias_armas:
				var b := base(f)
				if not b.is_empty():
					v.append(float(b.get(kk, 0.0)))
			v.sort()
			_mediana[kk] = float(v[v.size() / 2]) if not v.is_empty() else 1.0
	return float(_mediana.get(k, 1.0))

## Carencias de una familia (lista de stats)
static func carencias(fam: String) -> Array:
	var b := base(fam)
	if b.is_empty():
		return []
	var r: Array = []
	if float(b.get("tambor", 12)) < _med("tambor") * 0.75:
		r.append("tambor")
	if float(b.get("recarga", 1.2)) >= _med("recarga") * 1.25:
		r.append("recarga")
	if float(b.get("entre_tiros", 0.5)) > _med("entre_tiros") * 1.25:
		r.append("cadencia")
	if float(b.get("alcance", 11)) < _med("alcance") * 0.75:
		r.append("alcance")
	if float(b.get("dispersion", 0.0)) > 0.3:
		r.append("precision")
	if float(b.get("mult_efecto", 1.0)) < 1.0:   # 1.0.9: arma de poco daño
		r.append("dano")
	return r

static func _t() -> Dictionary:
	var x: Dictionary = T.t()
	if not x.get("entreno") is Dictionary:
		x["entreno"] = {}
	return x.entreno

static func nivel(fam: String, st: String) -> int:
	return int((_t().get(fam, {}) as Dictionary).get(st, 0))

static func tope(fam: String, st: String) -> int:
	if _def(fam, st).has("tope"):
		return int(_def(fam, st).tope)
	return TOPE_CARENCIA if fam != GUNMANCER and st in carencias(fam) else TOPE

static func coste(fam: String, st: String) -> int:
	var c := (COSTE_BASE + COSTE_NIVEL * nivel(fam, st)) * int(_def(fam, st).get("mult", 1))
	return int(round(c * 0.6)) if fam != GUNMANCER and st in carencias(fam) else c

static func entrenar(fam: String, st: String) -> bool:
	if nivel(fam, st) >= tope(fam, st) or not T.pagar({"arcana": coste(fam, st)}):
		return false
	if not (_t().get(fam) is Dictionary):
		_t()[fam] = {}
	_t()[fam][st] = nivel(fam, st) + 1
	T.guardar()
	return true

# ---------------------------------------------------------------- 1.0.10: Esencia del Caos
## Se gana en lo difícil: jefes en ★★★★ o más, en un modo de Caos (Oculus, sin fin…) o con el Caos alto,
## y siempre los jefes finales de región. Sube 2 niveles abisales sobre el tope y compra 3 pasivas exclusivas.
const NIVELES_ABISALES := 2
const PASIVAS_CAOS := {
	"tambor": {"nombre": "Tambor sobrecargado", "desc": "Con el tambor lleno, la primera bala de cada arma hace +15 % de daño.", "coste": 30},
	"aliento": {"nombre": "Segundo aliento", "desc": "Una vez por partida, al caer revives con el 30 % de la vida.", "coste": 40},
	"eco": {"nombre": "Eco del Caos", "desc": "Cada 10 bajas, la siguiente recarga es instantánea.", "coste": 35},
}

static func esencia() -> int:
	return int(T.t().get("esencia", 0))

static func ganar_esencia(n: int) -> void:
	T.t()["esencia"] = esencia() + n
	T.guardar()

static func extremo(p: Node2D) -> bool:
	var Jf = load("res://scripts/juego/jefes.gd")
	return int(Datos.dificultad) >= 4 or str(Jf.modo_activo()) != "normal" or (p != null and p.get("caos") != null and int(p.caos.nivel) >= 3)

static func niveles_abisales(fam: String, st: String) -> int:
	return 0 if bool(_def(fam, st).get("sin_abisal", false)) else NIVELES_ABISALES

static func abisal_coste(fam: String, st: String) -> int:
	return (6 + 6 * (nivel(fam, st) - tope(fam, st))) * int(_def(fam, st).get("mult", 1))

static func entrenar_abisal(fam: String, st: String) -> bool:
	var n := nivel(fam, st)
	var c := abisal_coste(fam, st)
	if n < tope(fam, st) or n >= tope(fam, st) + niveles_abisales(fam, st) or esencia() < c:
		return false
	T.t()["esencia"] = esencia() - c
	if not (_t().get(fam) is Dictionary):
		_t()[fam] = {}
	_t()[fam][st] = n + 1
	T.guardar()
	return true

static func tiene_pasiva(k: String) -> bool:
	return k in (T.t().get("pasivas_caos", []) as Array)

static func aura() -> bool:
	return PASIVAS_CAOS.keys().all(func(k): return tiene_pasiva(k))

static func comprar_pasiva(k: String) -> bool:
	var c := int(PASIVAS_CAOS[k].coste)
	if tiene_pasiva(k) or esencia() < c:
		return false
	T.t()["esencia"] = esencia() - c
	if not (T.t().get("pasivas_caos") is Array):
		T.t()["pasivas_caos"] = []
	T.t().pasivas_caos.append(k)
	T.guardar()
	return true

## Bono total de un stat para una familia de arma (fracción: 0.12 = 12 %)
static func bono(fam: String, st: String) -> float:
	if fam == "":
		return 0.0
	return nivel(fam, st) * float(STATS[st].por)

static func tambor_extra(fam: String, tam: int) -> int:
	var n := nivel(fam, "tambor")
	return 0 if n == 0 else maxi(1, int(round(tam * n * float(STATS.tambor.por))))
