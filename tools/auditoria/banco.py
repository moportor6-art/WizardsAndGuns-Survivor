# Extrae las muestras de un banco FMOD (.bank -> FSB5 -> .ogg/.wav): banco.py <banco> <salida> [--lista]
import fsb5, sys, os
b = open(sys.argv[1], "rb").read()
out = sys.argv[2]; os.makedirs(out, exist_ok=True)
pos = 0; n = 0
while True:
    i = b.find(b"FSB5", pos)
    if i < 0: break
    f = fsb5.FSB5(b[i:])
    ext = f.get_sample_extension()
    for s in f.samples:
        if "--lista" in sys.argv:
            print(s.name, s.frequency, s.channels, round(s.samples / s.frequency, 2)); continue
        try:
            open(os.path.join(out, s.name + "." + ext), "wb").write(f.rebuild_sample(s)); n += 1
        except Exception as e:
            print("fallo", s.name, e)
    pos = i + 4
print("muestras", n, ext)
