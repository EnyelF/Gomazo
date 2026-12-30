#!/bin/bash
# Rehace el video de presentación completo. Uso: tools/video/hacer.sh carpeta_de_trabajo [salida.mp4]
# Necesita godot 4.6, ffmpeg, python3 con numpy y scipy, y xvfb. Sin placa de video tarda cerca de 40 minutos; se puede cortar y seguir después.
set -e; V=$(cd "$(dirname "$0")" && pwd); T=$(realpath -m "$1"); O=$(realpath -m "${2:-$V/../../salida/GOMAZO-video.mp4}"); export T; mkdir -p "$T/hd" "$T/cuadros"
[ -d "$T/proj" ] || python3 "$V/copia.py" "$T/proj"
cp "$V"/{montar.gd,montaje.gd,cortes.txt} "$T/proj/tomas/"; cd "$T/proj"
G='xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy --resolution 1920x1080 --windowed --fixed-fps 60'; export G
echo "1) tomas"; grep -v '^#' "$V/tomas.txt" | grep . | xargs -P 4 -L 1 bash -c 'n=$0; [ -f "$T/hd/$n.ok" ] && exit 0; eval "$G" --write-movie "$T/hd/$n.avi" --script tomas/toma.gd -- id=$n "$@" > "$T/hd/$n.log" 2>&1; if grep -q "^FIN" "$T/hd/$n.log" && ! grep -q "SCRIPT ERROR" "$T/hd/$n.log"; then touch "$T/hd/$n.ok"; else echo "MAL $n"; exit 1; fi'
echo "2) cuadros"; for k in "$T"/hd/*.ok; do n=$(basename "$k" .ok); C="$T/cuadros/$n"; [ -f "$C/ok" ] && continue; m=$(grep -o "MARCA [0-9]*" "$T/hd/$n.log" | cut -d' ' -f2); mkdir -p "$C/t"; ffmpeg -y -v error -i "$T/hd/$n.avi" -c:v copy -f image2 "$C/t/%05d.jpg"
	i=1; for f in $(ls "$C/t" | tail -n +$((m + 1))); do mv "$C/t/$f" "$C/$(printf %04d $i).jpg"; i=$((i + 1)); done; rm "$C"/t/*.jpg 2> /dev/null || true; rmdir "$C/t"; touch "$C/ok"; done
echo "3) montaje"; for i in 0 1 2 3; do echo $((i * 1035)) $(((i + 1) * 1035)); done | xargs -P 4 -L 1 bash -c 'eval "$G" --write-movie "$T/parte_$0.avi" --script tomas/montar.gd -- ini=$0 fin=$1 "cuadros=$T/cuadros" > "$T/parte_$0.log" 2>&1; ! grep -E "SCRIPT ERROR|falta" "$T/parte_$0.log"'
echo "4) sonido"; python3 "$V/musica.py" "$T/musica.wav"; python3 "$V/mezcla.py" "$T/hd" "$T/musica.wav" "$T/mezcla.wav"
echo "5) video final"; python3 "$V/une.py" "$T" "$O"
