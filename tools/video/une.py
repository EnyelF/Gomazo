# Une las partes del montaje con la mezcla y ajusta el volumen final. uso: python3 une.py carpeta_de_trabajo salida.mp4
import sys, re, json, subprocess
T, O = sys.argv[1:3]; P = [0, 1035, 2070, 3105]; N = 1035; I = []; F = []
for i, p in enumerate(P):   # cada parte trae un par de cuadros de arranque: el primero útil lo dice el registro
    m = int(re.search(r'EMPIEZA (\d+)', open(f'{T}/parte_{p}.log').read()).group(1)); I += ['-i', f'{T}/parte_{p}.avi']; F.append(f'[{i}:v]trim=start_frame={m}:end_frame={m + N},setpts=PTS-STARTPTS[v{i}]')
r = subprocess.run(['ffmpeg', '-hide_banner', '-i', f'{T}/mezcla.wav', '-af', 'loudnorm=I=-14:TP=-1.2:LRA=11:print_format=json', '-f', 'null', '-'], capture_output=True, text=True).stderr; j = json.loads(r[r.rindex('{'):r.rindex('}') + 1]); print({k: j[k] for k in ('input_i', 'input_tp', 'input_lra')})
ln = f"loudnorm=I=-14:TP=-1.2:LRA=11:measured_I={j['input_i']}:measured_TP={j['input_tp']}:measured_LRA={j['input_lra']}:measured_thresh={j['input_thresh']}:offset={j['target_offset']}:linear=true,aresample=48000"
fc = ';'.join(F) + ';' + ''.join(f'[v{i}]' for i in range(4)) + 'concat=n=4:v=1,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p[v]'
subprocess.run(['ffmpeg', '-y', '-v', 'error', *I, '-i', f'{T}/mezcla.wav', '-filter_complex', fc, '-map', '[v]', '-map', '4:a', '-af', ln, '-c:v', 'libx264', '-preset', 'slow', '-crf', '18', '-maxrate', '16M', '-bufsize', '32M', '-r', '60', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-metadata', 'title=¡GOMAZO!', O], check=True); print('listo', O)
