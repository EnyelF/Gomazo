#!/bin/bash
# simula todas las arenas en paralelo (sin dibujar). uso: tests/all.sh segundos jugadores modo equipos semilla
cd "$(dirname "$0")/.."
for a in ${ARENAS:-volcan balsa disco sushi hielo granja pinball}; do echo $a; done | xargs -P 4 -I{} sh -c 'timeout 110 godot --headless --path . --fixed-fps 60 --script tests/sim.gd -- {} '"${2:-6} ${1:-40} ${3:-clasico} ${4:-0} 0 x ${5:-1}"' > /tmp/sim_{}.log 2>&1'
for a in ${ARENAS:-volcan balsa disco sushi hielo granja pinball}; do grep RES /tmp/sim_$a.log || echo "SIN RESULTADO $a"; grep -E "SCRIPT ERROR|^ERROR|USER WARNING|WARNING: cuerpo" -A3 /tmp/sim_$a.log | sort | uniq -c | sort -rn | head -${ERR:-6}; done
