#!/bin/bash
# Pasa por todos los modos con una sala de verdad y junta las capturas de las dos PC. uso: red_modos.sh carpeta_nueva [modo:arena …]
cd "$(dirname "$0")/.." || exit 1; O=${1:?falta la carpeta}; shift; mkdir -p "$O"
for q in ${@:-clasico:balsa clasico:disco clasico:sushi clasico:hielo clasico:granja clasico:pinball colina:volcan bomba:granja corona:sushi escalada:torre futbol:futbol basquet:basquet hockey:hockey lluvia:balsa galletas:galletas muros:muros pato:pato marea:torre pintura:pintura quemados:quemados mudanza:mudanza carrito:carrito}; do echo $q; done | O=$O xargs -P ${JUNTOS:-2} -I{} bash -c 'q={}; m=${q%%:*}; a=${q##*:}; d=$O/${m}_$a; VER=1 RES=640x360 MODO=$m ARENA=$a FOTOS=${FOTOS:-4} SEG=${SEG:-10} DURA=60 BOTS=${BOTS:-2} DIR=$d tests/red.sh 80 5 0 1 > $d.txt 2>&1; python3 tools/red/pares.py $d $d.png 5 > /dev/null'
grep -h "^RTT\|SCRIPT ERROR\|  ERROR" "$O"/*.txt | grep -v "at exit\|GL ID" | sed 's/  (.*//'
