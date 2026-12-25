#!/bin/bash
# simula cada modo nuevo con bots (sin dibujar). uso: tests/modos.sh segundos jugadores semilla
cd "$(dirname "$0")/.."
for q in ${MODOS:-bomba:volcan bomba:granja corona:balsa corona:hielo futbol:futbol basquet:basquet hockey:hockey}; do echo $q; done | xargs -P 4 -I{} sh -c 'q={}; m=${q%%:*}; a=${q##*:}; timeout 110 godot --headless --path . --fixed-fps 60 --script tests/sim.gd -- $a '"${2:-6} ${1:-60}"' $m 0 0 x '"${3:-1}"' > /tmp/modo_${m}_$a.log 2>&1'
for q in ${MODOS:-bomba:volcan bomba:granja corona:balsa corona:hielo futbol:futbol basquet:basquet hockey:hockey}; do l=/tmp/modo_${q%%:*}_${q##*:}.log; echo "== $q"; grep -E "RES|TANTOS|pts=" $l || echo "SIN RESULTADO"; grep -E "SCRIPT ERROR|^ERROR|USER WARNING|WARNING: cuerpo" -A3 $l | sort | uniq -c | sort -rn | head -${ERR:-6}; done
