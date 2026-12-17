# 0.24: Modo Sin Fin. Lee las chaos-entitytable del original (volcado de chaos_assets con tools/auditoria/volcar.py)
# y escribe data/sinfin.json: los 15 grupos de los desafíos del Caos (5 escalones x 3) con nuestros enemigos.
# No sube nada del cliente: solo los grupos convertidos.
import json, os
V = os.environ.get("WAG_VOLCADO", "/home/claude/wag/volcado")
d = json.load(open(V + "/chaos.json"))
P = json.load(open(V + "/prefab_pids.json"))
NOMBRES = {"chaos-chaosMite-mini-T01": ("acaro", 0.45), "chaos-chaosMite-T01": ("acaro", 1.0), "chaos-chaosEye-T04": ("ojo_caos", 1.0),
           "chaos-chaosSlug-T09": ("devorador", 1.0), "chaos-chaosEmissary-T14": ("emisario", 1.0), "chaos-chaosWitness-T19": ("testigo", 1.0)}
grupos = []
for v in sorted(d.values(), key=lambda v: v["m_Name"]):
    n = v["m_Name"]
    if "Challenge-New" not in n:
        continue
    esc = int(n.split("-New-")[1][:2])
    g = []
    for e in v["tableEntries"]:
        pref = P[str(e["entity"]["m_PathID"])][1]
        eid, vida = NOMBRES[pref]
        g.append({"id": eid, "n": [int(e["minCount"]), int(e["maxCount"])], "vida": vida})
    grupos.append({"origen": n, "escalon": esc, "enemigos": g})
S = {
    "_nota": "0.24: Modo Sin Fin (tools/sinfin_24.py). Grupos de las chaos-entitytable del original (Challenge-New 01-05, 3 por escalón).",
    "nombre": "Modo Sin Fin",
    "oleada_seg": 40, "descanso_seg": 8, "grupos_base": 1, "grupos_por_oleada": 0.4, "grupos_max": 12,
    "escalon_cada": 4, "vida_inicio": 0.45, "vida_por_oleada": 0.08, "dano_inicio": 0.7, "dano_por_oleada": 0.03,
    "jefe_cada": 5, "jefe_vida_ciclo": 0.35,
    "jefes": ["jynx", "bill", "constructo_archimaga", "liche", "snarl", "lanudo", "reina_evento", "mecaguardian_evento", "manowar"],
    "arcana_oleada": 6, "arcana_jefe": 25, "ranking_max": 10,
    "grupos": grupos,
}
json.dump(S, open("data/sinfin.json", "w"), ensure_ascii=False, indent=1)
print(len(grupos), "grupos")
