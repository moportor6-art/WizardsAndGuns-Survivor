#!/usr/bin/env python3
"""0.6/0.7: copia al proyecto los iconos de pociones y encantamientos, el kit de interfaz original y la fuente.

- iconos: los Sprites del cliente por PathID (data/objetos.json -> _iconos) -> assets/iconos/objetos/
- interfaz: los sprites que exporta tools/auditoria/ui_ext.py (/home/claude/wag/ui) -> assets/ui/, reducidos para el móvil,
  con assets/ui/ui.json (tamaño y borde 9-slice de cada uno)
- fuente: Londrina Solid (la del HUD original, licencia OFL) -> assets/fuentes/
"""
import json, os, shutil, UnityPy
from PIL import Image
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AA = "/home/claude/wag/cliente/recursos wizards and guns/wizardwithagun_Data/StreamingAssets/aa/StandaloneWindows64/"
UI = "/home/claude/wag/ui/"
UnityPy.config.FALLBACK_UNITY_VERSION = "2020.3.48f1"

# ---- iconos de objetos
obj = json.load(open(os.path.join(RAIZ, "data/objetos.json")))
quiero = dict(obj["_iconos"])
out = os.path.join(RAIZ, "assets/iconos/objetos"); os.makedirs(out, exist_ok=True)
n = 0
for f in sorted(os.listdir(AA)):
    if not f.endswith(".bundle") or not quiero:
        continue
    env = UnityPy.load(AA + f)
    for o in env.objects:
        if o.type.name == "Sprite" and str(o.path_id) in quiero:
            try:
                im = o.read().image.convert("RGBA")
            except Exception:
                continue
            im.thumbnail((96, 96))
            for nombre in quiero.pop(str(o.path_id)):
                im.save(os.path.join(out, nombre + ".png")); n += 1
print("iconos de objetos:", n, "sin icono:", sum(quiero.values(), []))

# ---- kit de interfaz: tamaño máximo por pieza (lado mayor) para no inflar el parche
USO = {
    "hud-bottombar-health-frame": 200, "hud-bottombar-health-fill": 200, "hud-bottombar-health-fill-green": 200, "hud-bottombar-health-fill-yellow": 200,
    "hud-bottombar-health-lowhealth": 260, "hud-bottombar-hoodedfigure01": 240, "hud-bottombar-ammo-frame": 180, "hud-bottombar-ammo-fill": 200,
    "hud-bottombar-ammo-fill-yellow": 200, "hud-bottombar-bullets-frame": 260, "hud-bottombar-backplate01": 280, "hud-bottombar-belt": 680,
    "boss-health-bar": 700, "hud-npchealthbar-frame": 322, "hud-npchealthbar-fill-red": 284, "hud-npchealthbar-fill-orange": 284,
    "hud-npchealthbar-fill-green": 284, "hud-npchealthbar-fill": 284, "hud-chaosclock-normal-frame": 420, "reloadbar-normal": 133,
    "reloadbar-success": 133, "potion-container": 101, "equipped-potion": 118, "equipped-gun": 95, "gun-bar": 466,
    "tooltip-background": 132, "container-trimmed": 271, "panel": 392, "confirm-button": 164, "confirm-button-2": 164, "cancel-button": 164,
    "separator-filigree-big": 972, "separator-filigree-small": 965, "skill-box-container-complete": 160, "skill-box-container-partial": 160,
    "skill-box-container-unlearned": 160, "skill-box-container-locked": 160, "cell-normal": 264, "selected-cell": 264, "square-button": 112,
    "loadingbench-frame-simple": 168, "loadingbench-chamber": 600, "chest-bg-wood": 480, "chest-strapping": 389, "task-box": 388,
    "storagechest-wood": 220, "storagechest-iron": 220, "storagechest-stone": 220, "map-icon-chest-wood": 61, "map-icon-chest-iron": 61,
    "map-icon-chest-stone": 61, "map-icon-young-joshua": 64, "map-icon-boss-portal": 64, "vignette-lowhealth-2": 960, "arcana": 49,
    "equipment-hat": 70, "equipment-robe": 64, "equipment-gloves": 53, "equipment-boots": 53, "equipment-amulet": 56, "equipment-backpack": 57,
    "hud-staticon-heal": 100, "speed-up": 74, "hud-staticon-water": 99, "checkmark": 99, "lock": 128, "scrollbar-grabber": 68,
    "ui-settings-checkbox-backing": 80, "ui-settings-checkmark": 80, "loadingbench-icon-bullet": 82, "loadingbench-icon-powder": 92,
    "empty-powder-slot": 26, "pip-current": 42, "pip-other": 42, "in-world-count-bg": 102, "progress-tracker": 121,
}
meta = json.load(open(UI + "_meta.json"))
dest = os.path.join(RAIZ, "assets/ui"); os.makedirs(dest, exist_ok=True)
info = {}
for k, lado in USO.items():
    im = Image.open(UI + k + ".png").convert("RGBA")
    esc = min(1.0, lado / max(im.size))
    if esc < 1.0:
        im = im.resize((max(1, round(im.width * esc)), max(1, round(im.height * esc))), Image.LANCZOS)
    im.save(os.path.join(dest, k + ".png"))
    b = meta[k]["borde"]
    info[k] = {"w": im.width, "h": im.height, "borde": [round(x * esc) for x in b]}
json.dump(info, open(os.path.join(dest, "ui.json"), "w"), indent=0, sort_keys=True)
print("interfaz:", len(info))

# ---- fuente original del HUD (Londrina Solid, OFL)
fd = os.path.join(RAIZ, "assets/fuentes"); os.makedirs(fd, exist_ok=True)
for f in ("LondrinaSolid-Regular.ttf", "LondrinaSolid-Black.ttf", "OFL.txt"):
    shutil.copy("/home/claude/wag/fuentes/" + f, os.path.join(fd, f))
print("fuente: Londrina Solid")
