#!/usr/bin/env python3
"""Internet de mentira para probar las salas en una sola PC.
uso: internet.py --ida-vuelta 80 --varia 8 --pierde 1 [--puerta 40000] [--stun 34780] [--segundos 60]
 - contesta como un servidor STUN: a quien crea la sala le dice que su dirección es la de este programa
 - cada invitado también queda detrás de un "router": la sala lo ve en una puerta de este programa
 - con --cerrado, el router de la sala no deja entrar a nadie hasta que la sala le haya hablado primero (como muchos de verdad)
 - todo lo que pasa por acá se retrasa (la mitad en cada sentido), con variación al azar y pérdidas
"""
import argparse, heapq, random, selectors, signal, socket, struct, time
a=argparse.ArgumentParser(); a.add_argument('--ida-vuelta',type=float,default=80); a.add_argument('--varia',type=float,default=0); a.add_argument('--pierde',type=float,default=0); a.add_argument('--puerta',type=int,default=40000); a.add_argument('--stun',type=int,default=34780); a.add_argument('--segundos',type=float,default=60); a.add_argument('--semilla',type=int,default=1); a.add_argument('--cerrado',action='store_true'); a.add_argument('--corte',type=str,default='')
o=a.parse_args(); random.seed(o.semilla); S=selectors.DefaultSelector()
def s(p):
    q=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); q.bind(('127.0.0.1',p)); q.setblocking(False); q.setsockopt(socket.SOL_SOCKET,socket.SO_RCVBUF,1<<21); return q
stun=s(o.stun); ent=s(o.puerta); S.register(stun,selectors.EVENT_READ,'stun'); S.register(ent,selectors.EVENT_READ,'ent')
sala=None; cli={}; hablado=set(); rechazados=0; cola=[]; n=0; t0=time.monotonic(); cuenta={'ida':[0,0],'vuelta':[0,0],'perdidos':0}
c0,c1=(map(float,o.corte.split('-')) if o.corte else (-1,-1))   # corte total entre esos segundos
def cara(de):   # la puerta con la que se ve a este invitado desde afuera
    if de not in cli: cli[de]=s(0); S.register(cli[de],selectors.EVENT_READ,de)
    return cli[de]
def manda(q,d,dst,lado):
    global n
    now=time.monotonic(); cuenta[lado][0]+=1; cuenta[lado][1]+=len(d)+28
    if random.random()*100<o.pierde or c0<=now-t0<c1: cuenta['perdidos']+=1; return
    # la variación de internet es casi siempre chica, con algún atraso grande suelto
    v=abs(random.gauss(0,o.varia)) if o.varia else 0
    if o.varia and random.random()<.01: v+=o.varia*4
    n+=1; heapq.heappush(cola,(now+o.ida_vuelta/2000+v/1000,n,q,d,dst))
sigue=[1]; signal.signal(signal.SIGTERM,lambda *_: sigue.clear())
while sigue and time.monotonic()-t0<o.segundos:
    esp=.05 if not cola else max(0,min(.05,cola[0][0]-time.monotonic()))
    for k,_ in S.select(esp):
        while True:
            try: d,de=k.fileobj.recvfrom(65535)
            except (BlockingIOError,ConnectionRefusedError): break
            if k.data=='stun':
                if len(d)<20: continue
                if sala is None: sala=de
                m=('127.0.0.1',o.puerta) if de==sala else ('127.0.0.1',cara(de).getsockname()[1])
                x=struct.pack('!HHI',0x0101,12,0x2112A442)+d[8:20]+struct.pack('!HHBBH',0x20,8,0,1,m[1]^0x2112)+bytes(p^r for p,r in zip(socket.inet_aton(m[0]),b'\x21\x12\xa4\x42')); stun.sendto(x,de)
            elif k.data=='ent':
                if sala is None: continue
                if o.cerrado and de not in hablado: rechazados+=1; continue
                manda(cara(de),d,sala,'ida')
            else: hablado.add(k.data); manda(ent,d,k.data,'vuelta')
    now=time.monotonic()
    while cola and cola[0][0]<=now:
        _,_,q,d,dst=heapq.heappop(cola)
        try: q.sendto(d,dst)
        except OSError: pass
T=time.monotonic()-t0; print('RED invitado→sala %.1f kB/s · sala→invitados %.1f kB/s (%.0f paquetes/s) · perdidos %d · rechazados por el router %d'%(cuenta['ida'][1]/T/1000,cuenta['vuelta'][1]/T/1000,cuenta['vuelta'][0]/T,cuenta['perdidos'],rechazados),flush=True)
