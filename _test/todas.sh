#!/bin/bash
# Todas las pruebas de Wizards and Guns Survivor (headless)
cd "$(dirname "$0")/.."
G=${GODOT:-/opt/godot/Godot_v4.3-stable_linux.x86_64}
timeout 600 $G --headless --import >/dev/null 2>&1
fallos=0
correr() { # nombre, patrón de éxito, args...
	n=$1; ok=$2; shift 2
	salida=$(timeout 1800 $G --headless --script res://_test/$n.gd -- "$@" 2>&1)
	if echo "$salida" | grep -q "SCRIPT ERROR"; then echo "✗ $n (error de script)"; echo "$salida" | grep -A2 "SCRIPT ERROR" | head -6; fallos=$((fallos+1));
	elif echo "$salida" | grep -qE "$ok"; then echo "✓ $n: $(echo "$salida" | grep -E "$ok" | tail -1)";
	else echo "✗ $n"; echo "$salida" | tail -5; fallos=$((fallos+1)); fi
}
correr _compilar "COMPILADO"
correr datos "DATOS OK"
correr actualizador "ACTUALIZADOR OK"
correr polvoras "POLVORAS OK"
correr investigacion "INVESTIGACION OK"
correr objetos "OBJETOS OK"
correr enemigos "ENEMIGOS OK"
correr mapas "MAPAS OK"
correr audio "AUDIO OK"
correr menus_movil "MENUS MOVIL OK"
correr efectos "EFECTOS OK"
correr visibilidad "VISIBILIDAD OK"
correr progresion "PROGRESION OK"
correr controles "CONTROLES OK"
correr hud_dinamico "HUD DINAMICO OK"
correr guia "GUIA OK"
correr armeria "ARMERIA OK"
correr auto "AUTO OK"
correr guardado "GUARDADO OK"
correr torre "TORRE OK"
correr recompensas "RECOMPENSAS OK"
correr caos "CAOS OK"
correr jefes "JEFES OK"
correr historia "HISTORIA OK"
correr libros "LIBROS OK"
correr npc201 "NPC201 OK"
correr contenido23 "CONTENIDO23 OK"
correr mundo231 "MUNDO231 OK"
correr audio232 "AUDIO232 OK"
correr sinfin24 "SINFIN24 OK"
correr revision25 "REVISION25 OK"
correr campana10 "CAMPANA10 OK"
correr cruce1012 "CRUCE1012 OK"
correr estres "ESTRES tope=900 enemigos=2[0-9][0-9] .*cuadro_medio=[0-5]\.[0-9]+ms" 900
correr bot "FIN .*victoria=true" 36 inmortal
correr bot "FIN tiempo=" 8
# simulador de balance (largo): _test/simulador.gd -- <partidas> <minutos> [seccion.clave=valor]
echo "fallos: $fallos"
exit $fallos
