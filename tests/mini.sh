#!/bin/bash
# minijuegos con bots, en paralelo. uso: mini.sh segundos "modo:jugadores:equipos ..."  (con CAP=cada saca capturas en /tmp/mn_<modo>_NN.png)
cd "$(dirname "$0")/.."; for g in $2; do echo $g; done | S=$1 xargs -P 4 -I{} sh -c 'IFS=: read m n e s <<X
{}
X
G="godot --headless --path ."; [ -n "$CAP" ] && G="gd --resolution ${RES:-1280x720} --windowed"; timeout -s INT ${T:-100} $G --fixed-fps 60 --script tests/sim.gd -- ${A:-granja} $n $S $m ${e:-0} ${CAP:-0} /tmp/mn_$m ${s:-1} > /tmp/mn_$m$s.log 2>&1; echo "== {}: $(grep -E "RES|DURAC|TANTOS|SCRIPT ERROR" -A${V:-0} /tmp/mn_$m$s.log | sort | uniq -c | cut -c1-260 | head -${L:-8})"'
