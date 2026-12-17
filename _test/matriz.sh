#!/bin/bash
# 0.25: matriz de balance con el bot: 4 regiones x 5 dificultades.
#   - supervivencia: 12 min sin inmortalidad (¿muere? ¿en qué minuto?)
#   - jefes: 31 min inmortal en las dificultades 1 y 5 (¿cuánto dura cada jefe? ¿gana?)
# Uso: bash _test/matriz.sh [salida]   (2 partidas a la vez; tarda ~40 min)
G=${GODOT:-/opt/godot/Godot_v4.3-stable_linux.x86_64}
OUT=${1:-/tmp/matriz}
mkdir -p $OUT
cd "$(dirname "$0")/.."
correr() {   # nombre args...
	local n=$1; shift
	timeout 1500 $G --headless --script res://_test/bot.gd -- "$@" sin_npc > $OUT/$n.log 2>&1
}
trabajos=()
for r in imperium fell wastes barrenSea; do
	for d in 1 2 3 4 5; do trabajos+=("vivir_${r}_$d 12 region=$r dif=$d"); done
	[ -z "$SOLO_VIVIR" ] && for d in 1 5; do trabajos+=("jefes_${r}_$d 31 inmortal region=$r dif=$d"); done
done
i=0
for t in "${trabajos[@]}"; do
	correr $t &
	i=$((i+1))
	if (( i % 2 == 0 )); then wait; fi
done
wait
for f in $OUT/*.log; do
	echo "$(basename $f .log): $(grep '^FIN' $f)"
	grep '^JEFE' $f | sed 's/^/    /'
done > $OUT/resumen.txt
cat $OUT/resumen.txt
