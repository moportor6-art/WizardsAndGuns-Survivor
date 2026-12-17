#!/bin/bash
# 0.10.1: prueba de punta a punta del actualizador por capas (tarda unos minutos: exporta 3 veces).
# En un clon temporal: base 0.10.1 (acumulado), capa 0.10.2 (un dato) y capa 0.10.3 (código); luego el juego:
# baja solo las capas, las carga al arrancar, aplica la de datos sin reiniciar, y un juego viejo ve la base.
cd "$(dirname "$0")/.."
G=${GODOT:-/opt/godot/Godot_v4.3-stable_linux.x86_64}
RAIZ=$(pwd); T=/tmp/wcap; rm -rf $T /tmp/cp; git clone -q "$RAIZ" $T; cp -r .godot $T/ 2>/dev/null
cd $T && git checkout -q $(cd "$RAIZ" && git rev-parse HEAD)
GODOT=$G python3 tools/hacer_capa.py 2f65021 0.10.1 /tmp/cp/a /tmp/no_hay.json --notas base | tail -1
git add -A; git commit -qm v0.10.1
python3 -c "import json;p='data/balance.json';d=json.load(open(p));d['mapa']['prueba_capa']=0.77;json.dump(d,open(p,'w'),ensure_ascii=False,indent=1)"
git commit -qam dato; GODOT=$G python3 tools/hacer_capa.py 2f65021 0.10.2 /tmp/cp/b /tmp/cp/a/manifiesto.json --notas datos | tail -1
git add -A; git commit -qm v0.10.2
sed -i 's/^extends RefCounted$/extends RefCounted\nconst PRUEBA_CAPA := "codigo-capa"/' scripts/juego/arma.gd
git commit -qam codigo; GODOT=$G python3 tools/hacer_capa.py 2f65021 0.10.3 /tmp/cp/c /tmp/cp/b/manifiesto.json --notas codigo | tail -1
cd "$RAIZ"
for paso in "limpiar" "preparar /tmp/cp" "comprobar" "limpiar" "caliente /tmp/cp" "limpiar apk"; do
	timeout 300 $G --headless --script res://_test/capas.gd -- $paso 2>&1 | grep -E "OK|FALLA|SCRIPT ERROR"
done
