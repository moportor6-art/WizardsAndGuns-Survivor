#!/usr/bin/env python3
"""0.1: elige y convierte los sonidos originales (FMOD -> .ogg ligero) a assets/audio.
Origen: bancos extraídos con tools/auditoria/banco.py en WAG_AUDIO (por defecto /home/claude/wag/audio)."""
import os, subprocess, sys
A = os.environ.get("WAG_AUDIO", "/home/claude/wag/audio")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(RAIZ, "assets", "audio"); os.makedirs(OUT, exist_ok=True)
SFX = {
    "disparo": "Guns/HC Pistol v1 - 01", "disparo2": "Guns/HC Pistol v1 - 04",
    "disparo_fuego": "Guns/Pistol Fire 1 Base - 01", "disparo_hielo": "Guns/Ice Pistol L3 - 01",
    "disparo_veneno": "Guns/Poison Pistol L4 - 01", "disparo_chispa": "Guns/Spark Pistol L5 - 01",
    "disparo_fuerza": "Guns/force bullet L2 - 01", "rayo": "Guns/Big Zap - 01",
    "recarga": "Guns/New Pistol Reload v4 - Full - 02", "carga_bala": "Guns/Bullet Load",
    "dano_enemigo": "Player/Enemy Damage", "dano_jugador": "Player/Player Damage - 01",
    "recoger": "Player/Arcane Pickup - 01", "objeto": "Player/Item pickup v3 - 01",
    "muerte_mecana": "Enemies - Imperium/Small Mechana Death 01", "muerte_aojato": "Enemies - Imperium/Jynx Death v2",
    "muerte_cria": "Enemies - Imperium/Billy the Cornkid - death", "muerte_bill": "Enemies - Imperium/Bill Death - -pt1",
    "muerte_robot": "Enemies - Imperium/LM - death impact - 01", "muerte": "Enemies - Imperium/Death",
    "grito_mecaguardian": "Enemies - Imperium/Mechlander - Attack Vocals - 01", "grito_saqueador": "Enemies - Imperium/Scavenger Attack Vocal - 01",
    "cabra": "Enemies - Imperium/Goat Vocal - 01", "embestida": "Enemies - Imperium/Bill - attack whoosh",
    "golpe": "Enemies - Imperium/Attack Whoosh", "torreta": "Enemies - Imperium/Turret Alert",
    "escopeta_isa": "Bosses/mechantress-shotgun-fire 01", "isa_recarga": "Bosses/mechantress shotgun load",
    "isa_pisada": "Bosses/Mechantress Stomps - 01",
    "menu_abrir": "UI/Open Menu (basic)", "menu_cerrar": "UI/Exit Menu v2", "clic": "UI/FE Entry Select",
    "nivel": "UI/Master + Unlock", "curar": "UI/Healing v5", "caida": "UI/Player Down v3",
}
MUSICA = {"imperium": "Music/The Way of the Gear", "jefe": "Music/Take Your Shot", "menu": "Music/Of Wands and Wanderers", "victoria": "Music/Boss Defeat Fanfare (shorter)"}

def buscar(p):
    d, n = p.split("/", 1)
    carpeta = os.path.join(A, d)
    for f in sorted(os.listdir(carpeta)):
        if f[:-4] == n or f[:-4].strip() == n.strip():
            return os.path.join(carpeta, f)
    for f in sorted(os.listdir(carpeta)):
        if f.startswith(n):
            return os.path.join(carpeta, f)
    return None

def convertir(src, dst, musica):
    args = ["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-c:a", "libvorbis"]
    args += (["-q:a", "3", "-ar", "44100"] if musica else ["-q:a", "2", "-ac", "1", "-ar", "32000"])
    subprocess.run(args + [dst], check=True)

falta = []
for tabla, musica in ((SFX, False), (MUSICA, True)):
    for k, p in tabla.items():
        src = buscar(p)
        if not src:
            falta.append(p); continue
        convertir(src, os.path.join(OUT, k + ".ogg"), musica)
print("faltan:", falta)
