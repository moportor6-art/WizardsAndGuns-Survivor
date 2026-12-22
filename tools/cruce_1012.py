# 1.0.12: crossover con MagicCraft Survivors. La Reaper (personaje 8 de MagicCraft, «Conjunto de Reaper») jugable en
# Wizards and Guns: sus sprites (tools/cruce_reaper.py), su varita «Guadaña de muerte» como arma (5 niveles), su
# Serpiente espectral + Cristal de veneno como tambor inicial y su reliquia «Segadora» (veneno y quemadura x2).
import json
def rd(f): return json.load(open("data/" + f))
def wr(f, d): json.dump(d, open("data/" + f, "w"), ensure_ascii=False, indent=1)
A = rd("armas.json")
for i in range(1, 6):
    A["guadana-muerte-%d" % i] = {
        "alcance": 9.5 + 0.5 * i, "azar": 0.0, "balas_por_tiro": 1, "dispersion": 0.0, "entre_tiros": round(0.36 - 0.02 * i, 2),
        "recarga": round(1.0 - 0.05 * i, 2), "tambor": 6 + i, "mult_efecto": round(1.0 + 0.06 * (i - 1), 2), "mult_tamano": 1.15,
        "mult_velocidad": 0.8, "mortero": False, "retroceso": 0.0, "rareza": min(3, i - 1), "tipo": 2,
        "icono": "guadana-muerte-%d" % i, "id": "guadana-muerte-%d" % i,
        "nombre": "Guadaña de muerte " + ["I", "II", "III", "IV", "V"][i - 1],
        "desc": "La varita de la Reaper (MagicCraft Survivors): suelta serpientes espectrales que atraviesan y envenenan."}
wr("armas.json", A)
F = rd("familias_armas.json")
F["guadana"] = {"nombre": "Guadaña de muerte", "niveles": ["guadana-muerte-%d" % i for i in range(1, 6)], "especial": True, "cruce": "reaper"}
wr("familias_armas.json", F)
C = {
    "_nota": "1.0.12: crossover con MagicCraft Survivors (tools/cruce_1012.py)",
    "personajes": {
        "gunmancer": {"nombre": "Gunmancer", "desc": "El de siempre.", "icono": "res://assets/iconos/armas/pistol-1-crafted.png"},
        "reaper": {
            "nombre": "Reaper", "origen": "MagicCraft Survivors (Conjunto de Reaper, crossover de «Backpack Battles»)",
            "desc": "Empieza con la Guadaña de muerte: serpientes espectrales que atraviesan y envenenan. Segadora: el veneno y la quemadura hacen el doble de daño. Vida −10 %.",
            "icono": "res://assets/iconos/cruce/reaper.png", "sprite": "reaper", "arma": "guadana",
            "recamaras": [{"bala": "poison-1", "polvoras": ["passthrough-enemy", "wave-1"]}, {"bala": "poison-1", "polvoras": ["passthrough-enemy"]}],
            "dot_mult": 2.0, "vida_mult": 0.9,
            "reliquia": {"nombre": "Segadora", "icono": "res://assets/iconos/cruce/segadora.png", "desc": "El daño de quemadura y veneno ×2."},
            "desbloqueo": {"texto": "Vence al Dios exiliado al final del Oculus en ★★★★ o más.", "dificultad": 4, "jefe": "dios"},
            "alias": {"disparar": "idle", "dano": "idle", "beber": "idle", "cambiar": "idle", "victoria": "idle", "tele_in": "idle",
                      "tele_out": "idle", "esquivar": "mover", "esquivar_atras": "mover_atras"}
        }
    }
}
wr("cruce.json", C)
print("ok")
