# 0.25: revisión antes de la 1.0. Apunta la entidad del original en los enemigos y jefes que no la llevaban
# (para que la comparación con el original los cuente) y aplica los ajustes de balance de la revisión con el bot.
import json
def rd(f): return json.load(open("data/" + f))
def wr(f, d): json.dump(d, open("data/" + f, "w"), ensure_ascii=False, indent=1)
E = rd("enemigos.json")
for k, ent in {"esqueleto_rompedor": "necro-skeletonWorker-T00", "esqueleto_constructor": "necro-skeletonBuilder-T00"}.items():
    E["enemigos"][k]["entidad"] = ent
# el rape veloz completo (el original tiene la versión que solo muerde, que ya era el rape joven, y esta, que escupe)
rv = dict(E["enemigos"]["rape_joven"])
rv.update({"nombre": "Rape veloz", "entidad": "barrenSea-landAnglerSpeeder-T16", "ia": "salto", "ataque_entidad": "attack-landangler-shoot1-2",
           "cada": 3.2, "vida": 1100, "velocidad": 175, "nivel": 16, "termino": "Name/NPC/AnglerFish"})
E["enemigos"]["rape_veloz"] = rv
for o in E["regiones"]["barrenSea"]["oleadas"]:
    if int(o["desde"]) >= 22 and "rape" in o["tipos"]:
        o["tipos"]["rape_veloz"] = 1
# Mar Yermo: el rape joven (muerde fuerte y corre) ya no sale en el primer minuto ni en la mitad de los grupos
o0 = E["regiones"]["barrenSea"]["oleadas"][0]
if o0["desde"] == 0 and o0["tipos"].get("rape_joven") == 2:
    o0["tipos"] = {"ermitano": 2}
    E["regiones"]["barrenSea"]["oleadas"].insert(1, {"cada": 6.0, "desde": 1, "grupo": 1, "hasta": 30, "tipos": {"rape_joven": 1}})
for j in E["regiones"]["wastes"]["jefes"]:   # Zyra (minuto 10) se alargaba a 160 s
    if j.get("base") == "zyra":
        j["mult_vida"] = 0.25
wr("enemigos.json", E)
J = rd("jefes.json")
J["jefes"]["liche"]["entidad"] = "necro-lich-T00"
J["jefes"]["dios"]["entidad"] = "chaos-trueChaos-T0"
J["jefes"]["dios"]["entidades_extra"] = ["chaos-chaosBoss-T0", "chaos-trueChaos-spellBook-T0"]
J["enemigos"]["mano_caos"]["entidad"] = "chaos-chaosHand-left-T0"
J["enemigos"]["mano_caos"]["entidades_extra"] = ["chaos-chaosHand-right-T0"]
wr("jefes.json", J)
print("entidades apuntadas")

# balance de la revisión con el bot (1.0): jefes de evento del Caos y jefes de región en peleas de 20 a 90 s
for k, v in {"mecaguardian_evento": 1900, "reina_evento": 2400, "liche": 800}.items():
    J["jefes"][k]["vida"] = v
wr("jefes.json", J)
B = rd("balance.json")
B["survivor"]["vida_jefes"] = 2.6
B["survivor"]["dano_rampa_inicio"] = 0.55
B["survivor"]["dano_rampa_min"] = 6
B["survivor"]["vida_jefes_evento"] = 0.6
B["survivor"]["vida_evento_temprano"] = 0.5
B["mundo"]["manada_cada_min"] = 3.0
B["dificultad"].update({"rampa_inicio": 0.3, "rampa_min": 8, "jefes_parte": 0.6,
    "_nota_10": "1.0: los primeros 8 min la vida y el daño extra de la dificultad van del 30 % al 100 %; los jefes y élites solo reciben el 60 % de la vida extra"})
B["mapa"].update({"alto_translucido": 56.0, "alfa_translucido": 0.4})
wr("balance.json", B)
print("balance de jefes")
