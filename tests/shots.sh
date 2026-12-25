#!/bin/bash
# capturas de cada arena en paralelo. uso: shots.sh desde hasta cada [jugadores]
cd "$(dirname "$0")/.."; rm -f /tmp/sh_*
for a in ${ARENAS:-volcan balsa disco sushi hielo granja pinball}; do echo $a; done | FROM=$1 xargs -P 4 -I{} sh -c 'timeout 100 gd --resolution ${RES:-1280x720} --windowed --fixed-fps 60 --script tests/sim.gd -- {} '"${4:-6} $2 ${MODE:-clasico} ${TEAMS:-0} $3"' /tmp/sh_{} '"${SEED:-1}"' > /tmp/shl_{}.log 2>&1; grep -E "SCRIPT ERROR" -A2 /tmp/shl_{}.log | head -5'
sheet /tmp/sh ${COLS:-3} ${W:-640} /tmp/sheet.png
