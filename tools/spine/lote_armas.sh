#!/bin/bash
# 0.11.2: el Gunmancer con cada arma del original (sistema de apuntado del Spine: pose + sprite del arma + orden de dibujo + ángulo).
# Salida: assets/sprites/gunmancer_<arma>/ con idle, mover, idle_atras, mover_atras y disparar. La pistola es el "gunmancer" de siempre.
# Uso: tools/spine/lote_armas.sh [carpeta temporal]
set -e
S=/home/claude/wag/spine; O=${1:-/tmp/gm_armas_lote}; R="node /home/claude/wagtools/spine/render.mjs"; M=aim-system/modifiers; A=aim-system/aiming
rm -rf $O; mkdir -p $O
arma() { # nombre manos sprite_del (o -) apuntado orden_frente orden_atras pose retroceso
	n=$1; h=$2; sp=$3; ap=$4; fr=$5; at=$6; po=$7; re=$8
	local b2=""; [ $h = 2handed ] && b2="-2handed"
	local sf="" sb=""
	[ "$sp" != "-" ] && sf="+$M/sprites/$h/$sp-forward" && sb="+$M/sprites/$h/$sp-backward"
	[ "$n" = minigun ] && sf="" && sb="+$M/sprites/2handed/minigun-backward"
	local apf="+$A/$h/$ap/angle-2-forward" apb="+$A/$h/$ap/angle-0-up"
	MAXF=12 SIN_AA=1 $R $S base-wizard $O/gunmancer_$n 12 0.48 "default,hat" \
		idle="basic/idle/base-forward$b2$sf+$M/draworders/$fr$apf" \
		mover="basic/run/forward$b2+$M/poses/$po$sf+$M/draworders/$fr$apf" \
		idle_atras="basic/idle/base-backward$b2$sb+$M/draworders/$at$apb" \
		mover_atras="basic/run/backward$b2+$M/poses/$po$sb+$M/draworders/$at$apb" \
		disparar="basic/idle/base-forward$b2$sf+$M/draworders/$fr$apf+$M/recoils/$re" >/dev/null 2>&1 || echo "FALLO $n"
	echo "ok $n"
}
arma smg 1handed smg aim_smg front-1handed-idle back-1handed run-1handed-smg smg-recoil
arma shotgun 2handed shotgun aim_shotgun front-2handed back-2handed run-2handed-shotgun shotgun-recoil
arma rifle 2handed rifle aim_rifle front-2handed back-2handed run-2handed-rifle rifle-recoil
arma mortar 2handed mortar aim_mortar front-2handed back-2handed-mortar run-2handed-mortar mortar-recoil
arma minigun 2handed - aim-minigun front-2handed back-2handed-minigun run-2handed-minigun minigun-recoil
arma tommy 2handed tommy aim-tommy front-tommy back-tommy run-2handed-tommy tommy-recoil
python3 "$(dirname "$0")/reducir.py" $O >/dev/null
for d in $O/gunmancer_*; do rm -rf assets/sprites/$(basename $d); cp -r $d assets/sprites/; done
echo listo
