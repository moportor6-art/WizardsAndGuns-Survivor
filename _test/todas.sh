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
correr bot "FIN .*victoria=true" 36 inmortal
correr bot "FIN tiempo=" 8
echo "fallos: $fallos"
exit $fallos
