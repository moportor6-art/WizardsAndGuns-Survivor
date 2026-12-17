# 1.0: música que faltaba del original: el Oculus y el Dios exiliado, la Torre, la fanfarria de jefe vencido y los
# finales bueno y malo. Va después de tools/audio_232.py. Misma calidad que la música base (56 kb/s, 32 kHz).
import json, subprocess
M = "/home/claude/wag/audio/Music/"
PISTAS = {
    "m_oculus": "The Space Between (final)", "m_dios": "The End of All Things", "m_torre": "The Ballad of Hilda",
    "m_jefe_vencido": "Boss Defeat Fanfare (shorter)", "m_heraldo_vencido": "Man-O-War Defeat",
    "m_final_bueno": "One Horizon (good ending loop)", "m_final_malo": "Hard Pill (bad ending loop)",
}
S = json.load(open("data/sonidos.json"))
for k, f in PISTAS.items():
    corto = k.endswith("vencido")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", M + f + ".ogg", "-c:a", "libvorbis"] + (["-q:a", "2", "-ar", "32000"] if corto else ["-b:a", "56k", "-ar", "32000"]) + ["assets/audio/%s.ogg" % k], check=True)
    S["origen"][k] = f + ".ogg"
S["origen"].setdefault("imperium", "The Way of the Gear.ogg")
S["origen"].setdefault("menu", "Of Wands and Wanderers.ogg")
S["musica_modo"] = {"oculus": "m_oculus"}
S["musica_jefe_final"] = {"dios": "m_dios"}
S["musica_torre"] = "m_torre"
S["fanfarria_jefe"] = "m_jefe_vencido"
S["fanfarria_heraldo"] = "m_heraldo_vencido"
S["musica_final"] = {"bueno": "m_final_bueno", "malo": "m_final_malo"}
json.dump(S, open("data/sonidos.json", "w"), ensure_ascii=False, indent=1)
print("ok", len(PISTAS))
