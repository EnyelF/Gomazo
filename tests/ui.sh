#!/bin/bash
# recorre guiones con controles simulados, en paralelo. uso: ui.sh guion1 guion2 …  (capturas en /tmp/ui_<guion>_NN.png)
cd "$(dirname "$0")/.."; for g in "$@"; do rm -f /tmp/ui_${g}_*; echo $g; done | xargs -P 4 -I{} sh -c 'OUT={} timeout ${T:-110} gd --resolution ${RES:-1280x720} --windowed --fixed-fps 60 --script tests/ui.gd -- tests/guiones/{}.txt > /tmp/ui_{}.log 2>&1 || echo "{} no terminó"'
for g in "$@"; do grep -E "→|ERROR| = " -A1 /tmp/ui_$g.log | grep -v "^--" | sort | uniq -c | sort -rn | head -${ERR:-12}; done
