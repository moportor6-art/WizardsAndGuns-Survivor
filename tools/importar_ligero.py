# 0.19: los sprites enormes de los jefes se importan con compresión con pérdida (WebP 0.85): la capa baja de
# ~70 MB a ~27 MB sin que se note en pantalla. Uso: tras `godot --headless --import`, correr esto y volver a importar.
import glob, sys
LIGEROS = ["talia", "manowar", "manowar_1_baby", "manowar_2_child", "manowar_3_teen", "criptojefe", "manos_caos", "papa_colgajo", "liche", "grieta_evento"]
n = 0
for d in LIGEROS + sys.argv[1:]:
    for f in glob.glob("assets/sprites/%s/*.png.import" % d):
        t = open(f).read()
        t2 = t.replace("compress/mode=0", "compress/mode=1").replace("compress/lossy_quality=0.7", "compress/lossy_quality=0.85")
        if t2 != t:
            open(f, "w").write(t2); n += 1
print("importación ligera:", n, "cambiados")
