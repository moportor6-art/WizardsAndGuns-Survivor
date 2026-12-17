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
}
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
	return r

static func _t() -> Dictionary:
	var x: Dictionary = T.t()
	if not x.get("entreno") is Dictionary:
		x["entreno"] = {}
	return x.entreno

static func nivel(fam: String, st: String) -> int:
	return int((_t().get(fam, {}) as Dictionary).get(st, 0))

static func tope(fam: String, st: String) -> int:
	return TOPE_CARENCIA if st in carencias(fam) else TOPE

static func coste(fam: String, st: String) -> int:
	var c := COSTE_BASE + COSTE_NIVEL * nivel(fam, st)
	return int(round(c * 0.6)) if st in carencias(fam) else c

static func entrenar(fam: String, st: String) -> bool:
	if nivel(fam, st) >= tope(fam, st) or not T.pagar({"arcana": coste(fam, st)}):
		return false
	if not (_t().get(fam) is Dictionary):
		_t()[fam] = {}
	_t()[fam][st] = nivel(fam, st) + 1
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
