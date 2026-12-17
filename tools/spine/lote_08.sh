#!/bin/bash
# Pre-render de 0.8: los enemigos de El Páramo, el mar Árido, los Yermos gélidos, los cultos pistoleros y el Caos.
# Uso: lote_08.sh [salida]   (necesita /home/claude/wag/spine con .skel/.atlas/páginas de tools/auditoria y node con tools/spine)
S=/home/claude/wag/spine; O=${1:-/home/claude/wag/sprites08}; R="node /home/claude/wagtools/spine/render.mjs"
export MAXF=${MAXF:-16}
r(){ sk=$1; out=$2; esc=$(python3 -c "print($3*2)"); skin=$4; shift 4; [ -f $O/$out/meta.json ] && return; SIN_AA=1 $R $S $sk $O/$out 12 $esc "$skin" "$@" >/dev/null 2>/tmp/r_$out.log || echo "FALLO $out"; grep -h "sin anim\|sin skin" /tmp/r_$out.log; echo "ok $out"; }
# El Páramo
r phibb phibb 0.30 base idle=idle mover=run atacar=attack-start huir=run-scared oculto=hiding morir=death &
r phibb phibb_mama 0.34 big-phibb idle=idle mover=walk atacar=attack-start oculto=digging morir=death
wait
r phrogg rrana 0.24 base idle=basic/idle/idle mover=basic/walk atacar=actions/attacks/ranged-pus/pus-1-tell especial=actions/attacks/melee-bite/bite-1-tell morir=actions/death/death &
r phrogg rrana_putrefacta 0.30 decayed idle=basic/idle/idle mover=basic/walk atacar=actions/attacks/ranged-pus/pus-1-tell especial=actions/attacks/melee-bite/bite-1-tell morir=actions/death/death
wait
r fell-uncle tio 0.22 base idle=basic/idle mover=basic/walk atacar=actions/attacks/spear/spear-1-tell morir=actions/death &
r fell-uncle miliciano 0.22 militia,militia-shield idle=basic/idle mover=basic/run atacar=actions/shield/shieldbash/shieldbash-1-run especial=actions/attacks/spear/spear-1-tell morir=actions/death
wait
r fell-cousin primo 0.17 base idle=base/idles/idle mover=base/walk atacar=actions/attacks/trample/trample-1-attackloop especial=actions/attacks/spit-charge oculto=base/idles/hidden/hidden-idle-bury morir=actions/death &
r fell-gunslinger anarquista 0.22 base idle=base/idles/idle mover=base/movement/run atacar=actions/attacks/ranged/smg/smg-2-shoot especial=actions/attacks/melee/knife/knife-1-tell morir=actions/deaths/death-base
wait
r fell-gunslinger granadero_paramo 0.25 grenadier idle=base/idles/idle mover=base/movement/run atacar=actions/attacks/ranged/grenade/grenade especial=actions/attacks/ranged/bullet-spray/bullet-spray-2-shoot morir=actions/deaths/death-base &
r mechana-sm mecana_corrupta 0.22 swamp idle=base/idle mover=base/walk atacar=actions/attacks/placeholder-ranged-1/1-attack1-tell especial=actions/attacks/ranged-mortar/mortar-1-tell
wait
r scavenger saqueador_pantano 0.20 swamp idle=basics/idle/idle mover=basics/run atacar=actions/attacks/garbage-throw/throw-alts/throw-poison-1-tell morir=actions/death/basic-1 &
r scavenger saqueador_nieve 0.20 cold idle=basics/idle/idle mover=basics/run atacar=actions/attacks/garbage-throw/throw-alts/throw-ice-1-tell morir=actions/death/basic-1
wait
r scavenger percebe 0.20 pirate idle=basics/idle/idle mover=basics/run atacar=actions/attacks/garbage-throw/throw-alts/throw-tnt-1-tell morir=actions/death/basic-1 &
r scavenger rey_pirata 0.26 monarch idle=basics/idle/idle mover=basics/run atacar=actions/attacks/garbage-throw/throw-alts/throw-tnt-1-tell especial=actions/attacks/melee-smash/smash-1-tell huir=basics/run-scared morir=actions/death/basic-1
wait
r fell-gran jeremy 0.24 base idle=base/idles/monster-idle mover=actions/monster-form/walk-monster atacar=base/idles/monster-idle morir=actions/death &
# El mar Árido
r hermit ermitano 0.24 base idle=basic/idle/idle mover=basic/run atacar=actions/attacks/snip/snip-1-tell oculto=basic/shell/shell-idle morir=actions/death
wait
r fiddler violinista 0.20 base idle=basic/idle/idle mover=basic/walk atacar=actions/melee-claw/claw-1-tell especial=actions/breath/breath-1-spew-loop oculto=basic/hide/hide-idle morir=actions/death &
r fiddler obsidiana 0.22 stone idle=basic/idle/idle mover=basic/walk atacar=actions/melee-claw/claw-1-tell especial=actions/breath/breath-1-spew-loop oculto=basic/hide/hide-idle morir=actions/death
wait
r fiddler patibulo 0.27 gibbet idle=basic/idle/idle mover=basic/walk atacar=actions/melee-claw/claw-1-tell especial=actions/breath/breath-1-spew-loop morir=actions/death &
r angler rape 0.20 base idle=base/idle mover=base/run atacar=action/attacks/chomp/chomp-1-tell especial=action/attacks/spit/spit-1-tell morir=action/death
wait
r angler-corvette rape_joven 0.20 base idle=base/idle mover=base/run atacar=actions/attacks/melee/chomp/chomp-1-tell especial=actions/attacks/ranged/spit/spit-1-tell morir=actions/death &
r angler-queen reina_rape 0.15 base idle=base/idle mover=base/walk atacar=actions/attacks/ranged/lightning/lightning-1-tell especial=actions/attacks/spawn/spawn-1-tell morir=actions/death
wait
r mage-hunter cazamagos 0.22 base idle=basic/idle mover=basic/run atacar=actions/shoot/shoot-1-tell especial=actions/melee/melee-1-tell oculto=basic/hidden/hidden-idle morir=actions/death &
r mage-hunter cazamagos_elite 0.25 assassin idle=basic/idle mover=basic/run atacar=actions/shoot/shoot-1-tell especial=actions/melee/melee-1-tell oculto=basic/hidden/hidden-idle morir=actions/death
wait
r mechana-turret canon_pirata 0.20 mermaid idle=base/idles/idle atacar=actions/attacks/shoot/2-shoot-tell morir=actions/deaths/death &
# Los Yermos gélidos
r vulf vulf 0.20 base idle=base/idle/idle mover=base/run atacar=actions/attacks/bite-01-tell especial=actions/attack-ram/ram-1-tell morir=actions/death
wait
r vulf vulf_viejo 0.21 collared-grey idle=base/idle/idle mover=base/run atacar=actions/attacks/bite-01-tell especial=actions/attack-ram/ram-1-tell morir=actions/death &
r vulf vulf_real 0.22 dark idle=base/idle/idle mover=base/run atacar=actions/attacks/bite-01-tell especial=actions/frostbreath/frostbreath-1-tell morir=actions/death
wait
r vulf colmillolargo 0.27 king idle=base/idle/idle mover=base/run atacar=actions/bite-king/bite-01-tell-king especial=actions/frostbreath-king/frostbreath-1-tell-king salto=actions/attack-pounce-king/pounce-1-tell morir=actions/death-king &
r vulf colmillolargo_viejo 0.25 collared-king idle=base/idle/idle mover=base/run atacar=actions/bite-king/bite-01-tell-king especial=actions/frostbreath-king/frostbreath-1-tell-king morir=actions/death-king
wait
r vulf-pup cachorro 0.20 base idle=basic/idle/idle mover=basic/run atacar=actions/attacks/bite/01-bite-tell morir=actions/death &
r vulf-pup cachorro_colmillo 0.22 snarl-pup idle=basic/idle/idle mover=basic/run atacar=actions/attacks/bite/01-bite-tell morir=actions/death
wait
r barbarian-gunslinger granadero_barbaro 0.20 base idle=basic/idle/idle mover=basic/run atacar=actions/attacks/mortar/mortar-1-tell especial=actions/attacks/doubleblast/doubleblast-1-tell morir=actions/death &
r barbarian-gunslinger zyra 0.24 elite idle=basic/idle/idle mover=basic/run atacar=actions/attacks/mortar/mortar-1-tell especial=actions/attacks/doubleblast/doubleblast-1-tell morir=actions/death
wait
r barbarian-warrior explorador 0.20 base idle=basic/idle mover=basic/run atacar=actions/attacks/axe-swing-melee/swing-1-tell especial=actions/attacks/grenade/grenade-1-tell morir=actions/death &
r barbarian-warrior guardia_rey 0.22 royal-guard idle=basic/idle mover=basic/run atacar=actions/attacks/axe-swing-melee/swing-1-tell especial=actions/attacks/clusterbomb/clusterbomb-1-tell morir=actions/death
wait
r barbarian-warrior general_magna 0.26 elite-kings-guard idle=basic/idle mover=basic/run atacar=actions/attacks/axe-swing2-melee/swing2-1-tell especial=actions/attacks/groundpount-aoe/groundpound-1-tell morir=actions/death &
r mechana-lg automata 0.15 warmech idle=base/idles/idle mover=base/walk atacar=actions/attacks/warmech/fire/1-firespell-warmech-tell especial=actions/attacks/beam/1-beam-tell morir=actions/death
wait
r mechana-lg automata_averiada 0.14 warmech-rusted idle=base/idles/idle mover=base/walk atacar=actions/attacks/warmech/fire/1-firespell-warmech-tell especial=actions/attacks/beam/1-beam-tell morir=actions/death &
# Caos
r chaos-mite acaro 0.24 base idle=base/idle/idle mover=base/movement/run atacar=actions/attacks/explosion/explosion-01-tell especial=actions/attacks/whip/whip-01-tell morir=actions/deaths/death
wait
r chaos-eye ojo_caos 0.22 base idle=base/idles/idle mover=base/movement/walk atacar=actions/attacks/ranged-eyebeam/eyebeam-1-tell especial=actions/attacks/melee-aoeslam/aoeslam-1-tell morir=actions/deaths/death &
r chaos-slug devorador 0.20 base idle=base/idle/idle mover=base/movement/walk atacar=actions/attacks/ranged-spew/spew-1-tell especial=actions/attacks/portal/portal-1-idle morir=actions/deaths/death-base
wait
r chaos-witness testigo 0.17 base idle=base/idles/idle mover=base/movement/walk atacar=actions/attacks/ranged/single-beam/singlebeam-1-tell especial=actions/attacks/ranged/spinning-beam/spinningbeam-1-tell morir=actions/death/death-base &
r emissaryofchaos-rig-export emisario 0.16 base idle=base/idles/idle mover=base/movement/run atacar=actions/attacks/melee/swipe/swipe-1-tell especial=actions/attacks/ranged/mite-toss/mite-toss-1-tell morir=actions/deaths/death-base
wait
# cultos pistoleros: el muñeco del mago (se tiñe por metal en el juego; el muñeco por piezas llega en la 1.2)
r base-wizard pistolero 0.24 default idle=basic/idle/base-forward mover=basic/run/forward atacar=actions/recoil/pistol/light morir=actions/death/basic-1
python3 /home/claude/wagtools/spine/reducir.py $O
