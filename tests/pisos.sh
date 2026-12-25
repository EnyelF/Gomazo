#!/bin/bash
# compara piso dibujado y piso físico en todas las arenas
cd "$(dirname "$0")/.."; for a in ${ARENAS:-volcan balsa disco sushi hielo granja pinball}; do echo $a; done | xargs -P 4 -I{} sh -c 'timeout 60 godot --headless --path . --script tests/pisos.gd -- {} 2>&1 | grep -E "PISO|puntos|SCRIPT|sin contar|at: res" | sort | uniq -c' 
