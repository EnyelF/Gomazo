#!/bin/bash
# prueba las 16 armas, la patada, el súper y los agarres en duelos controlados, en paralelo
cd "$(dirname "$0")/.."; for g in "portal guante hielo patada super" "estaca furia goma martillo bumeran" "aura pollo ventosa pastel cohete agarrar_rival" "globo banana hoyo agarrar_obj yunque tnt"; do echo "$g"; done | xargs -P 4 -I{} sh -c 'timeout 100 godot --headless --path . --fixed-fps 60 --script tests/armas.gd -- {} 2>&1 | grep -E "BIEN|MAL|SCRIPT ERROR|^ERROR|at:" | sort | uniq -c | sort -rn | head -14'
