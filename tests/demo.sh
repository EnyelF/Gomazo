#!/bin/bash
# (con FOTO=1 y otra LISTA saca solo la miniatura de la arena) graba las muestras de todos los minijuegos (o de los que se pidan). cada línea: modo arena jugadores desde semilla
cd "$(dirname "$0")/.."; grep -E "^(${1:-.*}) " ${LISTA:-tests/demo.txt} | xargs -P 4 -L 1 sh -c 'timeout -s INT 100 gd --resolution 960x540 --windowed --fixed-fps 60 --script tests/demo.gd -- $0 $1 $2 $3 $4 2>&1 | grep -E "listo|SCRIPT ERROR"'
