#!/bin/bash
# Pre-render de 0.1: jugador y enemigos del Imperium
set -e
S=/home/claude/wag/spine; O=${1:-/home/claude/wag/sprites}; R="node /home/claude/wagtools/spine/render.mjs"
r(){ n=$1; sk=$2; out=$3; esc=$(python3 -c "print($4*2)"); skin=$5; shift 5; SIN_AA=1 $R $S $sk $O/$out 12 $esc "$skin" "$@" >/dev/null 2>&1 || echo "FALLO $out"; echo "ok $out"; }
r j base-wizard gunmancer 0.24 "default,hat" idle=basic/idle/base-forward mover=basic/run/forward idle_atras=basic/idle/base-backward mover_atras=basic/run/backward morir=actions/death/basic-1 disparar=actions/recoil/pistol/light dano=actions/impacts/knockback-light esquivar=actions/dash/dash-base-forward esquivar_atras=actions/dash/dash-base-backward beber=actions/potion/drink-1-start cambiar=aim-system/weapon-swap/weapon-swap-0-prep tele_in=actions/teleport/pistol-teleport-in tele_out=actions/teleport/pistol-teleport-out victoria=actions/emotes/emote-009-victory
r e mechana-sm mechana 0.22 base idle=base/idle mover=base/walk-aggressive atacar=actions/attacks/placeholder-ranged-1/1-attack1-tell
r e mechana-turret torreta 0.18 base idle=base/idles/idle atacar=actions/attacks/shoot/2-shoot-tell morir=actions/deaths/death
r e mechlander mechlander 0.22 base idle=base/idles/idle-cannon mover=base/movement/walk atacar=actions/attacks/cannon-shot/cannon-shot-1-tell morir=actions/deaths/death-basic-1
r e jynx jynx 0.28 base idle=basic/idle/idle-stand mover=actions/run atacar=actions/attacks/claw/claw-0-tell morir=actions/death
r e billycorn-thekid billycorn_kid 0.3 base idle=base/idles/idle mover=base/movement/run morir=actions/death
r e billycorn billycorn 0.22 base idle=base/idles/idle-free mover=base/movement/walk atacar=actions/attacks/ram/ram-01-tell morir=actions/deaths/death-1
r e billycorn billycorn_rey 0.27 king idle=base/idles/idle-free mover=base/movement/walk atacar=actions/attacks/ram/ram-01-tell morir=actions/deaths/death-1
r e scavenger carronero 0.2 base idle=basics/idle/idle mover=basics/run atacar=actions/attacks/garbage-throw/throw-1-tell morir=actions/death/basic-1
r e mechana-lg constructo 0.15 base idle=base/idles/idle mover=base/walk atacar=actions/attacks/fire/1-firespell-tell morir=actions/death
r e jynx jynx_sable 0.32 sabretooth idle=basic/idle-sabretooth/idle-stand-sabretooth mover=actions/run-sabretooth atacar=actions/attacks/sabretooth-claw/claw-sabretooth-1-tell morir=actions/death-sabretooth
r e mechantress mechantress 0.2 base idle=basic/idle mover=basic/walk atacar=actions/attacks/shotgun/1-shotgun-tell morir=actions/death
python3 /home/claude/wagtools/spine/reducir.py $O
