#!/bin/bash
# Una PC y un "celular" en la misma red: el celular encuentra la sala, entra tocando, escribe su nombre, pelea y elige el remate. uso: DIR=carpeta_nueva cerca.sh
cd "$(dirname "$0")/.." || exit 1; export DIR=${DIR:-$(mktemp -d)}; mkdir -p "$DIR"; export GOMAZO_RED='{"stun":[],"upnp":false,"difusion":"127.0.0.1"}' GALLIUM_OVERRIDE_CPU_CAPS=avx
ROL=anf timeout 85 godot --headless --path . --script tests/cerca.gd > "$DIR/anf.log" 2>&1 &
ROL=inv GOMAZO_TACTIL=1 timeout 85 xvfb-run -a -s "-screen 0 ${PANT:-1600x720}x24" godot --path . --audio-driver Dummy --script tests/cerca.gd > "$DIR/inv.log" 2>&1 &
wait; grep -hE "^\[" "$DIR"/anf.log "$DIR"/inv.log; cat "$DIR"/*.log | grep -E "SCRIPT ERROR|^ERROR" -A3 | grep -vE "^--|still in use|GL ID" | sort | uniq -c | sort -rn | head -12
