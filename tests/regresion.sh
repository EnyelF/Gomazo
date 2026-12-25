#!/bin/bash
# simula en paralelo todas las arenas y modos con varias semillas y solo muestra lo que falle. uso: regresion.sh segundos semillas…
cd "$(dirname "$0")/.."; s=${1:-50}; shift; o=$(mktemp -d); i=0
for sd in ${@:-1 2}; do for q in clasico:volcan clasico:balsa clasico:disco clasico:sushi clasico:hielo clasico:granja clasico:pinball colina:volcan colina:granja bomba:disco bomba:hielo corona:sushi corona:volcan futbol:futbol basquet:basquet hockey:hockey; do echo "$q $sd $((4 + (sd + i++) % 5))"; done; done | O=$o S=$s xargs -P 4 -I{} sh -c 'set -- {}; m=${1%%:*}; a=${1##*:}; timeout 200 godot --headless --path . --fixed-fps 60 --script tests/sim.gd -- $a $3 $S $m $(($2 % 3 == 2 ? 2 : 0)) 0 x $2 > $O/${m}_${a}_$2.log 2>&1'
echo "partidas: $(ls $o | wc -l)  completas: $(grep -l "^RES" $o/* | wc -l)  con error: $(grep -l "SCRIPT ERROR" $o/* | wc -l)"; grep -h "SCRIPT ERROR" -A8 $o/* | head -${ERR:-40}; grep -L "^RES" $o/*; echo "registros en $o"
