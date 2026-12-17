# 0.23.2: audio restante. Capas de la música del original (versión de noche, capa de combate y lamentos del Caos
# de cada tema de región, como los parámetros de FMOD) y sonidos de la Torre, del mapa y de la noche que faltaban.
# Va después de tools/audio_10.py. Música de noche: 44 kb/s 32 kHz estéreo; capas de combate y Caos: 24 kb/s mono (pesan poco).
import json, os, subprocess
M = "/home/claude/wag/audio/"
OUT = "assets/audio/"
def conv(src, dst, modo):
    args = ["ffmpeg", "-y", "-loglevel", "error", "-i", M + src, "-c:a", "libvorbis"]
    args += ["-b:a", "44k", "-ar", "32000"] if modo == "musica" else (["-b:a", "24k", "-ac", "1", "-ar", "24000"] if modo == "capa" else ["-q:a", "2", "-ac", "1", "-ar", "32000"])
    subprocess.run(args + [OUT + dst + ".ogg"], check=True)
CAPAS = {   # tema base -> [noche, combate, caos]
    "imperium": ["The Way of the Gear (Night)", None, "The Way of the Gear Chaos Wails"],
    "m_imperium_2": ["It's Your Turn Now, Kid (night)", "It's Your Turn Now Kid combat rhythm layer", "It's Your Turn chaos wails"],
    "m_imperium_4": ["Overgrowth (night version)", "Overgrowth combat layers", "Overgrowth chaos wails"],
    "menu": ["Of Wands and Wanderers (night)", None, "Of Wands And Wanderers Chaos Wails"],
    "m_fell_1": ["Ballad of the Bog (Night Version)", "Ballad of the Bog combat drums", "Ballad Chaos Wails"],
    "m_fell_2": ["Cauldron of Moss and Bone (night version)", "Cauldron combat layer", "Cauldron wails"],
    "m_fell_3": ["What's Buried Should Stay - Night Version", "What's Buried Should Stay combat layer", "What's Buried Chaos Wails"],
    "m_wastes_1": ["Frozen Age - Night Version (cold) - v2", "Frozen Age - combat drums (cold) - v2", "Frozen Age Chaos Wails"],
    "m_wastes_2": ["Snowdrifter - Night Version (cold) - v2", "Snowdrifter combat drums (cold) - v2", "Snowdrifter Chaos Wails"],
    "m_wastes_3": ["Heavytread - Night Version (cold) - v2", "Heavytread combat layer (cold) - v2", "Heavytread Chaos Wails"],
    "m_wastes_4": ["The Snow and the Silence (Night) (cold) - v2", "The Snow and the Silence - combat drums (cold) - v2", "The Snow And the Silence Chaos Wails"],
    "m_barrensea_1": ["43 Tidebreaker (Night)", "Tidebreaker - combat drums", "Tidebreaker Chaos Wails"],
    "m_barrensea_2": ["The Ghost of Salt and Spray - night music", "The Ghost of Salt and Spray - combat drums", "Ghost of Salt Chaos Wails"],
    "m_barrensea_3": ["And Vultures Yet Circle - Night Version", "And Vultures Yet Circle combat drums", "Vultures Chaos Wails"],
}
S = json.load(open("data/sonidos.json"))
S["capas"] = {}
for base, (noche, combate, caos) in CAPAS.items():
    c = {}
    for k, f, modo in (("noche", noche, "musica"), ("combate", combate, "capa"), ("caos", caos, "capa")):
        if f and os.path.exists(M + "Music/" + f + ".ogg"):
            conv("Music/" + f + ".ogg", "%s_%s" % (base, k), modo)
            c[k] = "%s_%s" % (base, k)
            S["origen"]["%s_%s" % (base, k)] = f + ".ogg"
        elif f:
            print("falta", f)
    S["capas"][base] = c
EFECTOS = {   # sonidos de la Torre, del mapa y de la noche
    "t_construir": "The Tower/Build Furnace", "t_construir2": "The Tower/Build Cauldron", "t_horno": "UI/Furnace Processing Finish",
    "t_compost": "The Tower/Composter End", "t_evap": "UI/Evap Finish All", "t_pocion": "The Tower/Potion Station", "t_coser": "The Tower/Sewing Mechana",
    "t_investigar": "UI/Research Page Turn", "t_libro": "NPCs/Book In (magic)", "t_sello": "NPCs/process bounty - stamp main", "t_tablon": "NPCs/Bounty Booth - arm - 01",
    "t_caos_despierta": "The Tower/Chaos Awakens", "t_caos_baja": "UI/Chaos Reduced v2",
    "u_mapa": "UI/Map Reveal", "u_fragmento": "UI/Fragment Pickup", "u_libro": "UI/First Edition Pickup", "u_npc": "NPCs/Chronomancer Appears",
    "u_anochece": "UI/Nightfall Transition cue", "u_amanece": "UI/Daybreak Transition cue", "u_portal": "Environment/Portal Open v8",
    "v_esqueleto_alerta": "Enemies (Other)/skeleton hammer cough 01", "v_esqueleto_ataque": "Enemies (Other)/skeleton hammer hit 01",
    "v_esqueleto_muerte": "Enemies (Other)/skeleton hammer death", "v_baba_ataque": "Environment/Goobombs - Splash", "v_baba_muerte": "Environment/Goobomb Splasshes",
}
for k, f in EFECTOS.items():
    src = f + ".ogg"
    if not os.path.exists(M + src):
        alt = [x for x in os.listdir(M + os.path.dirname(f)) if x.startswith(os.path.basename(f))]
        if not alt: print("falta", f); continue
        src = os.path.dirname(f) + "/" + sorted(alt)[0]
    conv(src, k, "efecto")
    S["origen"][k] = os.path.basename(src)
for e in ("esqueleto_rompedor", "esqueleto_constructor"):
    S["enemigos"][e] = {"alerta": "v_esqueleto_alerta", "ataque": "v_esqueleto_ataque", "muerte": "v_esqueleto_muerte"}
S["enemigos"]["bomba_baba"] = {"alerta": "v_baba_ataque", "ataque": "v_baba_ataque", "muerte": "v_baba_muerte"}
json.dump(S, open("data/sonidos.json", "w"), ensure_ascii=False, indent=1)
tam = sum(os.path.getsize(OUT + f) for f in os.listdir(OUT) if f.endswith(".ogg") and (f.split(".")[0] in EFECTOS or any(f.startswith(b + "_") and f.split(".")[0].rsplit("_", 1)[1] in ("noche", "combate", "caos") for b in CAPAS) and f != "m_caos.ogg"))
print("capas", sum(len(c) for c in S["capas"].values()), "efectos", len(EFECTOS), "MB", round(tam / 1e6, 1))
