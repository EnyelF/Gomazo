#!/bin/bash
# Una sala con N invitados pasando por la internet de mentira. uso: red.sh ida_vuelta_ms variación_ms pérdida_% [invitados]   (más opciones por variables: ver red_run.gd)
# VER=1 dibuja y saca capturas · los registros quedan en $DIR (tiene que ser una carpeta nueva)
cd "$(dirname "$0")/.." || exit 1; R=${1:-80}; V=${2:-5}; L=${3:-0}; N=${4:-1}; export DIR=${DIR:-$(mktemp -d)}; mkdir -p "$DIR"
[ -e "$DIR/codigo" ] && { echo "usa una carpeta nueva: $DIR ya tiene una prueba"; exit 1; }
B=$((30000 + RANDOM % 9000)); D=${DURA:-75}
python3 tools/red/internet.py --ida-vuelta $R --varia $V --pierde $L --puerta $B --stun $((B + 1)) --segundos $D ${CERRADO:+--cerrado} ${CORTE:+--corte $CORTE} > "$DIR/red.log" 2>&1 & P=$!
export GOMAZO_RED=${RED:-"{\"stun\":[[\"127.0.0.1\",$((B + 1))]],\"upnp\":false,\"en_casa\":false}"} INV=$N
if [ -n "$VER" ]; then G="xvfb-run -a -s '-screen 0 1280x720x24' godot --resolution ${RES:-960x540} --windowed --audio-driver Dummy"; else G="godot --headless"; fi
ROL=anf timeout $((D + 15)) sh -c "$G --path . --script tests/red.gd" > "$DIR/anf.log" 2>&1 & A=$!
for i in $(seq 1 $N); do ROL=inv NRO=$i timeout $((D + 15)) sh -c "$G --path . --script tests/red.gd" > "$DIR/inv$i.log" 2>&1 & I="$I $!"; done
wait $A $I; kill $P 2>/dev/null; wait $P; [ -n "$MUDO" ] || { grep -hE "^\[" "$DIR"/anf.log "$DIR"/inv*.log | grep -v foto; cat "$DIR/red.log"; }
E=$(cat "$DIR"/anf.log "$DIR"/inv*.log | grep -E "SCRIPT ERROR|^ERROR" | grep -vcE "still in use at exit|with GL ID"); echo "RTT=$R±$V pérdida=$L% invitados=$N modo=${MODO:-clasico}/${ARENA:-volcan} errores=$E  ($DIR)"; [ $E = 0 ] || cat "$DIR"/anf.log "$DIR"/inv*.log | grep -E "SCRIPT ERROR|^ERROR" -A4 | grep -v "^--" | sort | uniq -c | sort -rn | head -${ERR:-20}
