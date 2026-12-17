#!/usr/bin/env python3
"""0.10: audio original "tal cual". Convierte de los bancos FMOD del cliente (extraídos con tools/auditoria/banco.py en
WAG_AUDIO, por defecto /home/claude/wag/audio) la música de cada región y de los jefes, los ambientes, los disparos por
tipo de arma y elemento, sus recargas, la voz de cada enemigo (alerta, ataque, muerte) y los sonidos de eventos e interfaz.
Escribe assets/audio/*.ogg y data/sonidos.json (qué sonido usa cada cosa). Lo de la 0.1 (tools/audio_01.py) se mantiene."""
import os, subprocess, json
A = os.environ.get("WAG_AUDIO", "/home/claude/wag/audio")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(RAIZ, "assets", "audio"); os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- música (banco Music; eventos "Imperium Music", "Fell Music"...)
MUSICA = {
    # The Way of the Gear, Of Wands and Wanderers y Take Your Shot ya están de la 0.1 (imperium, menu y jefe)
    "m_imperium_2": "Music/It's Your Turn Now, Kid.", "m_imperium_4": "Music/Overgrowth.",
    "m_fell_1": "Music/Ballad of the Bog.", "m_fell_2": "Music/Cauldron of Moss and Bone.", "m_fell_3": "Music/What's Buried Should Stay.",
    "m_wastes_1": "Music/Frozen Age (cold) - v2", "m_wastes_2": "Music/Snowdrifter (cold) - v2", "m_wastes_3": "Music/Heavytread (cold) - v2",
    "m_wastes_4": "Music/The Snow and the Silence (cold) - v2",
    "m_barrensea_1": "Music/Tidebreaker.", "m_barrensea_2": "Music/The Ghost of Salt and Spray.", "m_barrensea_3": "Music/And Vultures Yet Circle.",
    "m_jefe_fell": "Music/Bedlam's Last Breaeth (guitar loop)", "m_jefe_wastes": "Music/Blizzard of Woe",
    "m_jefe_barrensea": "Music/Eye for an Eye", "m_caos": "Music/Chaos Reigns", "m_golpe": "Music/Heist STATIC layer (loop)",
    "m_titulo": "Title Screen/Inheritor (2nd half, loop)",
}
LISTAS = {"imperium": ["imperium", "m_imperium_2", "m_imperium_4", "menu"], "fell": ["m_fell_1", "m_fell_2", "m_fell_3"],
          "wastes": ["m_wastes_1", "m_wastes_2", "m_wastes_3", "m_wastes_4"], "barrenSea": ["m_barrensea_1", "m_barrensea_2", "m_barrensea_3"]}
JEFES = {"imperium": "jefe", "fell": "m_jefe_fell", "wastes": "m_jefe_wastes", "barrenSea": "m_jefe_barrensea"}
AMBIENTE = {"a_imperium": "Title Screen/forest amb 1", "a_fell": "Ambiances/fell loop 3", "a_wastes": "Ambiances/Wastes Atmos Base",
            "a_barrensea": "Ambiances/Desert Wind Base", "a_caos": "Ambiances/Void Ambience L2"}
AMB_REGION = {"imperium": "a_imperium", "fell": "a_fell", "wastes": "a_wastes", "barrenSea": "a_barrensea"}

# ---------------------------------------------------------------- armas: tipo x elemento (banco Guns)
ARMAS = {
    "pistol":  {"base": "Guns/HC Pistol", "fuego": "Guns/Pistol Fire 1 Base", "hielo": "Guns/Ice Pistol L3", "veneno": "Guns/Poison Pistol L4",
                "chispa": "Guns/Spark Pistol L5", "fuerza": "Guns/force bullet L2", "aceite": "Guns/Oil Base"},
    "shotgun": {"base": "Guns/New Shotgun", "fuego": "Guns/Fire Shotgun 1 final", "hielo": "Guns/Ice Shotgun L3", "veneno": "Guns/Poison Shotgun 1",
                "chispa": "Guns/Spark Shotgun L5", "fuerza": "Guns/Force Shotgun L2", "aceite": "Guns/Oil Shotgun"},
    "rifle":   {"base": "Guns/Rifle Main", "fuego": "Guns/Fire Rifle 1 final", "hielo": "Guns/Ice Rifle L3", "veneno": "Guns/Poison Rifle L4",
                "chispa": "Guns/Spark Rifle L5", "fuerza": "Guns/Force Rifle L1 Base", "aceite": "Guns/Oil Rifle"},
    "smg":     {"base": "Guns/SMG Base Final", "fuego": "Guns/SMG Fire Shot 3f", "hielo": "Guns/Ice SMG L3", "veneno": "Guns/L4 Poison SMG",
                "chispa": "Guns/Spark SMG L5", "fuerza": "Guns/SMG Stasis Base", "aceite": "Guns/Oil SMG"},
    "mortar":  {"base": "Guns/Mortar Fire L", "fuego": "Guns/Mortar Fire L", "hielo": "Guns/Kolanna Mortar base", "veneno": "Guns/Rotten Log Mortar Fire",
                "chispa": "Guns/Mortar Fire L", "fuerza": "Guns/Kolanna - Mortar Fire", "aceite": "Guns/Mortar Fire L"},
    "minigun": {"base": "Guns/Minigun Mech", "fuego": "Guns/Minigun Mech", "hielo": "Guns/Minigun Mech", "veneno": "Guns/Minigun Mech",
                "chispa": "Guns/Minigun Mech", "fuerza": "Guns/Minigun Mech", "aceite": "Guns/Minigun Mech"},
}
RECARGAS = {"pistol": "Guns/New Pistol Reload v4 - Full", "shotgun": "Guns/Shotgun-reload-02-full", "rifle": "Guns/New Rifle Reload - Full v2",
            "smg": "Guns/SMG Reload-all", "mortar": "Guns/Mortar Reload - full", "minigun": "Guns/Minigun Reload"}
# sonido de la 0.1 de cada familia de bala -> elemento
ELEMENTO = {"disparo": "base", "disparo_fuego": "fuego", "disparo_hielo": "hielo", "disparo_veneno": "veneno", "disparo_chispa": "chispa", "disparo_fuerza": "fuerza"}

# ---------------------------------------------------------------- enemigos: alerta / ataque / muerte
I, F, W, B, C, O, BO = "Enemies - Imperium", "Enemies - The Fell", "Enemies - Frozen Wastes", "Enemies - Barren Sea", "Enemies - Chaos", "Enemies (Other)", "Bosses"
VOZ = {
    # Caos
    "acaro": {"ataque": f"{C}/Mite Explode Attack (Start)", "muerte": f"{C}/Mite Vocals", "alerta": f"{C}/Mite Spawn"},
    "ojo_caos": {"ataque": f"{C}/chaos eye beam charge", "muerte": f"{C}/CE_death_splat", "alerta": f"{C}/Chaos Eye Blink"},
    "devorador": {"ataque": f"{C}/Slug Barf (full)", "muerte": f"{C}/Slug Death", "alerta": f"{C}/Slug Whip-1-tell"},
    "emisario": {"ataque": f"{C}/Harpoon-1-Tell", "muerte": f"{C}/Emissary Death", "alerta": f"{C}/Emissary Alert Vocals"},
    "testigo": {"ataque": f"{C}/Witness multi beam start", "muerte": f"{C}/Witness death", "alerta": f"{C}/Alert Vocal"},
    # El Páramo
    "phibb": {"ataque": f"{F}/bite vocal", "muerte": f"{F}/death v", "alerta": f"{F}/GenericAlertBurble"},
    "mama_phibb": {"ataque": f"{F}/big phibb - bubble throw", "muerte": f"{F}/Big phibb -- death pt", "alerta": f"{F}/Big phibb Alert"},
    "rrana": {"ataque": f"{F}/spit base", "muerte": f"{F}/Death pt1", "alerta": f"{F}/aggro-L"},
    "rrana_putrefacta": {"ataque": f"{F}/spit base", "muerte": f"{F}/Death pt2", "alerta": f"{F}/aggro-L"},
    "tio": {"ataque": f"{F}/Shieldbash-0-prep", "muerte": f"{F}/Swuncle Death + shield", "alerta": f"{F}/swuncle - idle greetings"},
    "miliciano": {"ataque": f"{F}/spear-0-prep", "muerte": f"{F}/Swuncle Death + shield", "alerta": f"{F}/swuncle - idle greetings"},
    "primo": {"ataque": f"{F}/Cousin bite", "muerte": f"{F}/Cousin death", "alerta": f"{F}/Cousin screech"},
    "anarquista": {"ataque": f"{F}/Fell bandit - Knife-1-charge", "muerte": f"{F}/Fell Bandit Death - pt", "alerta": f"{F}/Fell Bandit - Battlecry"},
    "granadero_paramo": {"ataque": f"{F}/Grenade Warning", "muerte": f"{F}/Fell Bandit Death - pt", "alerta": f"{F}/Fell Bandit - Battlecry"},
    "saqueador_pantano": {"ataque": f"{F}/Scavenger Grenade", "muerte": f"{F}/Death (Hit)", "alerta": f"{O}/scavenger - alert vocal"},
    "molybdos": {"ataque": f"{F}/SMG Base Final", "muerte": f"{F}/Death (Fall)", "alerta": f"{F}/Gun Spin"},
    # Los Yermos
    "vulf": {"ataque": f"{W}/01-bite-tell", "muerte": f"{W}/vulf death (no squeaks)", "alerta": f"{W}/howl"},
    "vulf_viejo": {"ataque": f"{W}/01-bite-tell", "muerte": f"{W}/vulf death (no squeaks)", "alerta": f"{W}/howl"},
    "vulf_real": {"ataque": f"{W}/frostbreath-1-tell-v", "muerte": f"{W}/vulf death (no squeaks)", "alerta": f"{W}/howl"},
    "colmillolargo": {"ataque": f"{W}/frostbreath-1-tell-v", "muerte": f"{W}/vulf death (no squeaks)", "alerta": f"{W}/howl"},
    "colmillolargo_viejo": {"ataque": f"{W}/01-bite-tell", "muerte": f"{W}/vulf death (no squeaks)", "alerta": f"{W}/howl"},
    "cachorro": {"ataque": f"{W}/bite-01-tell", "muerte": f"{W}/vulf death (no squeaks)", "alerta": f"{W}/pup howl (full)"},
    "cachorro_colmillo": {"ataque": f"{W}/bite-01-tell", "muerte": f"{W}/vulf death (no squeaks)", "alerta": f"{W}/pup howl (full)"},
    "explorador": {"ataque": f"{W}/barbarian warrior sword raise", "muerte": f"{W}/Barb Death - pt1 vocal", "alerta": f"{W}/BG Aggro Alert"},
    "guardia_rey": {"ataque": f"{W}/kingsguard vocal - Axe Swing", "muerte": f"{W}/kingsguard vocal - Death", "alerta": f"{W}/kingsguard vocal - Axe Up"},
    "general_magna": {"ataque": f"{W}/Kingsguard - clusterbomb", "muerte": f"{W}/kingsguard vocal - Death", "alerta": f"{W}/kingsguard vocal - Axe Up"},
    "granadero_barbaro": {"ataque": f"{W}/grenade-1-throw", "muerte": f"{W}/Barb Death - pt", "alerta": f"{W}/BG Aggro Alert"},
    "zyra": {"ataque": f"{W}/Ice Blast-1-tell", "muerte": f"{W}/Barb Death - pt2 vocal", "alerta": f"{W}/GenericAlertFemale"},
    "automata": {"ataque": f"{W}/smash-0-prep (base)", "muerte": f"{I}/LM - death impact", "alerta": f"{W}/pre-slam tell"},
    "automata_averiada": {"ataque": f"{W}/smash-0-prep (base)", "muerte": f"{I}/LM - death impact", "alerta": f"{W}/pre-slam tell"},
    "saqueador_nieve": {"ataque": f"{W}/Rockthrow Rocks", "muerte": f"{W}/Death pt", "alerta": f"{O}/scavenger - alert vocal"},
    # El mar Árido
    "ermitano": {"ataque": f"{B}/claw-0-prep-vocal", "muerte": f"{B}/death v", "alerta": f"{B}/hide-reveal (claw) v"},
    "violinista": {"ataque": f"{B}/Fiddler Crab Attack Vocals (Charge Cue Only)", "muerte": f"{B}/Death v", "alerta": f"{B}/Fiddler Crab Attack Vocals (Spotted Cue Only)"},
    "obsidiana": {"ataque": f"{B}/fiddler spray - prep", "muerte": f"{B}/Death v", "alerta": f"{B}/Fiddler Crab Attack Vocals (Spotted Cue Only)"},
    "patibulo": {"ataque": f"{B}/fiddler spray - prep", "muerte": f"{B}/Death v", "alerta": f"{B}/Fiddler Crab Attack Vocals (Spotted Cue Only) - Long"},
    "rape": {"ataque": f"{B}/chomp-01-tell", "muerte": f"{B}/Angler death pt1", "alerta": f"{B}/Angler Battlecry"},
    "rape_joven": {"ataque": f"{B}/speeder chomp-01-tell", "muerte": f"{B}/Speeder Death pt1", "alerta": f"{B}/Speeder Battlecry"},
    "reina_rape": {"ataque": f"{B}/spit-02-tell", "muerte": f"{B}/Angler death pt2", "alerta": f"{B}/Angler Battlecry"},
    "cazamagos": {"ataque": f"{B}/mage-hunter pistol", "muerte": f"{B}/MH - Death - Hit + Vocal", "alerta": f"{B}/hide-reveal (rise)"},
    "cazamagos_elite": {"ataque": f"{B}/mage hunter - melee-0-prep", "muerte": f"{B}/MH - Death - Hit + Vocal", "alerta": f"{B}/hide-reveal (rise)"},
    "percebe": {"ataque": f"{F}/Scavenger Grenade", "muerte": f"{B}/Death", "alerta": f"{O}/scavenger - alert vocal"},
    "rey_pirata": {"ataque": f"{F}/Scavenger Grenade", "muerte": f"{B}/Death", "alerta": f"{O}/scavenger - alert vocal"},
    "canon_pirata": {"ataque": f"{B}/shoot-0-prep", "muerte": f"{I}/LM - death impact", "alerta": f"{O}/Turret Alert"},
    # Imperium (lo que no tenía sonido propio en la 0.1)
    "saqueador": {"alerta": f"{O}/scavenger - alert vocal"},
    "mecana_corrupta": {"muerte": f"{I}/Small Mechana Death"},
    "constructora_archimaga": {"muerte": f"{I}/LM - death impact", "alerta": f"{O}/Wizgun Enemy Alert Cue Final"},
    "jeremy": {"ataque": f"{F}/swipe-0-prep (vocal)", "muerte": f"{F}/Death pt2 - Rake", "alerta": f"{F}/GenericAlertBurble"},
}
# los cultos pistoleros, por arma
for c in ("hierro", "plomo", "cobalto", "acero"):
    for a, g in (("pistol", "Guns/Pistol Shot (Basic)"), ("rifle", "Guns/Rifle Base"), ("shotgun", "Guns/New Shotgun"), ("smg", "Guns/SMG Base Final")):
        VOZ[f"pistolero_{c}_{a}"] = {"ataque": g, "muerte": f"{F}/Death (Fall)", "alerta": f"{O}/Wizgun Enemy Alert Cue Final"}
    VOZ[f"bombardero_{c}"] = {"ataque": f"{F}/Grenade Warning", "muerte": f"{F}/Death (Fall)", "alerta": f"{O}/Wizgun Enemy Alert Cue Final"}

# ---------------------------------------------------------------- eventos del mapa e interfaz
EVENTOS = {
    "e_falla_abre": f"{C}/event rift - Hatch", "e_falla_cierra": f"{C}/Rift Death shatter", "e_falla_idle": f"{C}/event rift - idle base",
    "e_recompensa": f"{O}/Wizgun Enemy Alert Cue Final", "e_emboscada": f"{C}/Ambush Rift Base", "e_invoca": f"{O}/enemy summoned",
    "e_elite": f"{O}/Enemy_Suspicion_Defense_Cue",
    "i_cofre": "Player/open chest 1", "i_oro": "Player/Arcane Pickup - 03", "i_nivel": "UI/Upgrade + Unlock",
}

def archivos(carpeta):
    try: return sorted(os.listdir(os.path.join(A, carpeta)))
    except FileNotFoundError: return []

def buscar(p):
    d, n = p.split("/", 1)
    fs = archivos(d)
    n2 = n.rstrip(".")
    for f in fs:
        if f[:-4] == n2 or f[:-4].strip() == n2.strip(): return os.path.join(A, d, f)
    for f in fs:
        if f.startswith(n2): return os.path.join(A, d, f)
    for f in fs:
        if n2.lower() in f.lower(): return os.path.join(A, d, f)
    return None

def convertir(src, dst, musica):
    args = ["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-c:a", "libvorbis"]
    # música en estéreo a 56 kbps (56 kbps, 32 kHz): el parche se queda en un tamaño razonable para el móvil
    args += (["-b:a", "56k", "-ar", "32000"] if musica == True else (["-q:a", "0", "-ac", "1", "-ar", "32000"] if musica == "mono" else ["-q:a", "2", "-ac", "1", "-ar", "32000"]))
    subprocess.run(args + [dst], check=True)

falta = []; hechos = {}
def uno(clave, origen, musica=False):
    src = buscar(origen)
    if not src: falta.append(f"{clave} <- {origen}"); return None
    dst = os.path.join(OUT, clave + ".ogg")
    if not os.path.exists(dst) or os.path.getmtime(dst) < os.path.getmtime(src) or os.environ.get("REHACER"):
        convertir(src, dst, musica)
    hechos[clave] = os.path.basename(src)
    return clave

for k, p in MUSICA.items(): uno(k, p, True)
for k, p in AMBIENTE.items(): uno(k, p, "mono")
armas = {}
for t, els in ARMAS.items():
    armas[t] = {}
    for el, p in els.items():
        k = uno(f"arma_{t}_{el}", p)
        if k: armas[t][el] = k
recargas = {t: uno(f"recarga_{t}", p) for t, p in RECARGAS.items()}
voces = {}
for e, d in VOZ.items():
    voces[e] = {}
    for tipo, p in d.items():
        k = uno(f"v_{e}_{tipo}", p)
        if k: voces[e][tipo] = k
eventos = {k: uno(k, p) for k, p in EVENTOS.items()}

out = {"_nota": "0.10: generado por tools/audio_10.py desde los bancos FMOD del cliente. Música por región (lista que se va alternando), por jefe y de eventos; ambiente por región; disparo por tipo de arma y elemento; recarga por tipo; voz de cada enemigo (alerta, ataque, muerte); eventos e interfaz.",
       "musica_regiones": {r: [k for k in l if k in hechos or os.path.exists(os.path.join(OUT, k + ".ogg"))] for r, l in LISTAS.items()}, "musica_jefe": JEFES, "musica_titulo": "m_titulo",
       "musica_caos": "m_caos", "musica_golpe": "m_golpe", "ambiente_regiones": AMB_REGION, "ambiente_caos": "a_caos",
       "armas": armas, "recargas": {k: v for k, v in recargas.items() if v}, "elemento_de_sonido": ELEMENTO,
       "enemigos": {k: v for k, v in voces.items() if v}, "eventos": {k: v for k, v in eventos.items() if v}, "origen": hechos}
json.dump(out, open(os.path.join(RAIZ, "data", "sonidos.json"), "w"), ensure_ascii=False, indent=1)
print("convertidos", len(hechos)); print("faltan", len(falta)); print("\n".join(falta))
