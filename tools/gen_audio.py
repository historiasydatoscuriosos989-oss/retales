"""Sintetiza todos los sonidos y la musica. Las voces de cintas y megafonia salen de espeak-ng, filtradas."""
import numpy as np, os, subprocess, sys, json, re
from multiprocessing import Pool
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
from scipy.io import wavfile
SR=44100; HERE=os.path.dirname(os.path.abspath(__file__)); OUT=HERE+'/../godot/snd'
def R(s): return np.random.default_rng(s)
def T(d): return np.arange(int(d*SR))/SR
def N(d,s=0): return R(s).normal(size=int(d*SR))
def flt(x,k,f): return sosfilt(butter(2,np.array(f)/(SR/2),k,output='sos'),x)
lp=lambda x,f: flt(x,'low',f); hp=lambda x,f: flt(x,'high',f); bp=lambda x,a,b: flt(x,'band',[a,b])
def env(d,a,r,p=1): t=T(d); return np.minimum(t/max(a,1e-4),1)*np.exp(-np.maximum(t-a,0)/r)**p
def ph(f): return 2*np.pi*np.cumsum(f)/SR
def rev(x,d=1.6,w=.35,bright=5000,s=9,tail=True):
    t=T(d); ir=lp(R(s).normal(size=len(t)),bright)*np.exp(-t*6.9/d); ir/=np.sqrt((ir**2).sum()); y=fftconvolve(x,ir); z=np.zeros(len(y)); z[:len(x)]=x
    y=z*(1-w*.4)+y*w; return y if tail else y[:len(x)]
def loop(x,f=1.5):
    n=int(f*SR); a=x[:-n].copy(); r=np.linspace(0,1,n); a[:n]=a[:n]*np.sqrt(r)+x[-n:]*np.sqrt(1-r); return a
def mixat(L,d):
    y=np.zeros(int(d*SR))
    for t,x,g in L: i=int(t*SR); m=min(len(x),len(y)-i); y[i:i+m]+=x[:m]*g
    return y
def wob(d,rate,s): # ruido lento suave 0..1
    n=max(4,int(d*rate)+2); p=R(s).random(n); return np.interp(np.linspace(0,n-1,int(d*SR)),np.arange(n),p)
def tone(f,d,a,r,h=(1,),s=0): t=T(d); return sum(g*np.sin(2*np.pi*f*(i+1)*t+s) for i,g in enumerate(h))*env(d,a,r)
def growl(d,f0,s,agg=1.):
    t=T(d); f=f0*(1+.25*(wob(d,7,s)-.5)+.12*(wob(d,40,s+1)-.5)); p=ph(f); src=np.sign(np.sin(p))*.4+np.sin(p*.5)*.8+((p/2/np.pi)%1-.5)
    src=src*(1+.7*np.sin(ph(np.full(len(t),27.+6*agg))))+N(d,s+2)*.55*agg
    y=sum(bp(src,a*.8,a*1.25)*g for a,g in((260,1.2),(560,1),(1150,.6),(2500,.35*agg))); return np.tanh(y*2.2)
def step(kind,s):
    r=R(s); d=.34; v=r.uniform(.88,1.12); th=lp(N(d,s),170*v)*env(d,.002,.035)*9
    if kind=='tile': return th*.7+bp(N(d,s+1),1500*v,5200)*env(d,.001,.013)*.8+bp(N(d,s+2),700,1900*v)*env(d,.001,.03)*.35
    if kind=='concrete': return th+bp(N(d,s+1),900*v,3800)*env(d,.002,.03)*.35+hp(N(d,s+3),4000)*(N(d,s+4)>1.8)*env(d,.01,.07)*.4
    if kind=='wood': return th*.8+tone(118*v,d,.001,.05,(1,.5,.4,.2))*.7+bp(N(d,s+1),600,2400)*env(d,.001,.018)*.5
    d=.55; bub=sum(mixat([(q,np.sin(ph(np.linspace(380*v,1300*v,int(.05*SR))))*np.hanning(int(.05*SR)),.35)],d) for q in r.uniform(.03,.32,7)); return bp(N(d,s),350,3200*v)*env(d,.02,.12)*.8+bub+lp(N(d,s+1),200)*env(d,.004,.05)*5
def mbox(f,d=2.2): t=T(d); return (np.sin(2*np.pi*f*t)*np.exp(-t*2.2)+.5*np.sin(2*np.pi*f*3.01*t)*np.exp(-t*5)+.22*np.sin(2*np.pi*f*6.2*t)*np.exp(-t*11))*np.minimum(t/.002,1)+bp(N(d,3),3000,8000)*np.exp(-t*160)*.15
NOTE={n:440*2**((i-9)/12) for i,n in enumerate(['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'])}
def hz(s): return NOTE[s[:-1]]*2**(int(s[-1])-4)
NANA=[('A4',1),('C5',1),('E5',2),('D5',1),('C5',1),('B4',2),('G#4',1),('B4',1),('D5',2),('C5',1),('B4',1),('A4',2),('A4',1),('C5',1),('E5',2),('F5',1),('E5',1),('D5',2),('C5',1),('B4',1),('G#4',2),('A4',4)]
def nana(bt,det=0,seed=1):
    r=R(seed); L=[]; t=.05
    for n,b in NANA: L.append((t+r.uniform(-.012,.012),mbox(hz(n)*2**((det+r.uniform(-9,9))/1200)),.8)); (b>=2) and L.append((t+bt,mbox(hz(n)/2*2**(r.uniform(-9,9)/1200)),.35)); t+=b*bt
    return L,t
def drone(d,fs,s,nz=.3,cut=420):
    y=sum(np.sin(ph(f*(1+.006*(wob(d+2,.4,s+i)-.5)))+i)*(.3+.7*wob(d+2,.25,s+20+i)) for i,f in enumerate(fs)); return loop(lp(np.tanh(y*.8),1400)*.5+lp(N(d+2,s),cut)*(.3+.7*wob(d+2,.3,s+40))*nz*4,2)
def creak(d,s): f=np.interp(np.linspace(0,1,int(d*SR)),np.linspace(0,1,6),R(s).uniform(170,420,6)); p=ph(f*.22); x=(np.sin(p)>.93)*1.; return bp(x+.05*N(d,s),400,2600)*np.hanning(int(d*SR))**.4*3
def metalhit(d,s,b=1): r=R(s); t=T(d); return sum(np.sin(2*np.pi*f*b*t+r.random()*6)*np.exp(-t*r.uniform(3,11)) for f in(173,311,427,683,941,1370,1890,2640))*.25+N(d,s)*np.exp(-t*70)*.6
S={}
def sfx(n,ogg=True):
    def w(f): S[n]=f; return f
    return w
for k in('tile','concrete','wood','water'):
    for i in range(4): S[f'step_{k}{i}']=(lambda k=k,i=i: rev(step(k,i*13+len(k)),.7,.16))
S['rain']=lambda: loop(hp(N(9,1),900)*.28*(.8+.4*wob(9,3,2))+lp(N(9,3),500)*.8+bp(N(9,5),2500,7000)*(np.abs(N(9,6))>2.7)*1.6,1.5)
S['rain_roof']=lambda: loop(lp(hp(N(9,1),180),900)*.7*(.8+.4*wob(9,2,2))+rev(bp(N(9,5),500,1700)*(np.abs(N(9,6))>3.2)*4,1.,.5,tail=False),1.5)
S['amb_lobby']=lambda: drone(24,(41,61.7,82.6,123),10,.5)+mixat([(6,rev(creak(1.6,4),2.5,.8),.10),(15,rev(metalhit(1.2,5,.6),3,.9,1500),.05)],24)
S['amb_factory']=lambda: drone(24,(36.7,55,73.6,77.9),30,.7,300)+mixat([(4,rev(metalhit(1.5,6,.5),3.5,.9,1200),.10),(13,rev(metalhit(1.1,8,.8),3.5,.9,1800),.05),(18,rev(creak(2.2,9),3,.8),.10)],24)
def amb_nursery(): L,t=nana(.62,-25,5); m=mixat(L,24); m=lp(rev(m*(1+.0*m),3.5,.75,2600,tail=False),2200); return drone(24,(49,73.5,98.7,104),50,.25)+m*.16
S['amb_nursery']=amb_nursery
S['amb_basement']=lambda: drone(24,(32.7,49,65.4,69.3),70,.6,260)+mixat([(t,rev(np.sin(ph(np.linspace(1100*v,1900*v,int(.05*SR))))*np.hanning(int(.05*SR)),2.6,.8),.22) for t,v in((1.1,1),(3.9,.8),(5.2,1.2),(8.8,.9),(11.6,1.1),(12.1,.8),(16.4,1),(19.7,.7),(21,1.2))],24)
S['amb_furnace']=lambda: drone(24,(43.6,65.4,87.3,92.5),90,1.1,380)+loop(lp(N(26,91),160)*2.2*(.5+wob(26,6,92)),2)
def chase():
    bt=60/148; d=bt*32; kick=np.sin(ph(48+110*np.exp(-T(.4)*32)))*env(.4,.002,.12); tom=np.sin(ph(80+60*np.exp(-T(.4)*18)))*env(.4,.002,.13); L=[]
    for b in range(32):
        L.append((b*bt,kick,1.1)); (b%4==3) and L.extend([(b*bt+bt/2,tom,.8),(b*bt+bt*.75,tom,.7)]); L.append((b*bt+bt/2,hp(N(.08,b),5000)*env(.08,.001,.02),.22))
        for q in range(4): f=[55,55,58.27,51.9][b//8]*(2 if q==2 else 1); t=T(bt/4*.95); x=((f*t)%1-.5)+((f*1.007*t)%1-.5); L.append((b*bt+q*bt/4,lp(x,900)*np.exp(-t*9),.55))
        if b%8==0: x=sum(np.sign(np.sin(ph(np.full(int(bt*7*SR),f*(1+.004*k)))))for k in range(3) for f in(233,247,349.2)); L.append((b*bt,bp(x,300,2600)*np.minimum(T(bt*7)/(bt*5),1)**2,.055))
        if b%16==14: L.append((b*bt,rev(metalhit(1.,b,.7),1.5,.4),.35))
    return np.tanh(mixat(L,d)*1.1)
S['chase']=chase
def scare(): d=2.4; t=T(d); f=np.linspace(1,.55,len(t)); y=sum(np.sign(np.sin(ph(q*f*(1+.02*wob(d,30,int(q))))))for q in(311,466,493,740,1108,1480,1567)); y=np.tanh((bp(y,300,7000)*.6+growl(d,150,3,1.6)*2.2+hp(N(d,4),1200)*.9)*1.6); return rev(y*np.minimum(t/.004,1)*np.exp(-np.maximum(t-1.1,0)*3)+np.sin(ph(50+60*np.exp(-t*9)))*np.exp(-t*3)*1.2,1.8,.3)
S['scare']=scare
S['sting']=lambda: rev(sum(bp(np.sign(np.sin(ph(np.full(int(1.6*SR),f)))),200,4000) for f in(138,146.8,207.6,220*1.02))*env(1.6,.01,.5)*.4+np.sin(ph(45+50*np.exp(-T(1.6)*8)))*env(1.6,.005,.5)*1.4,3,.5)
S['swell']=lambda: (lambda x: np.concatenate([x[::-1],np.zeros(10)]))(rev(sum(np.sin(2*np.pi*f*T(2))for f in(110,116.5,164.8,174.6))*np.exp(-T(2)*3)*.4,2.5,.8))
for i,(d,f,a) in enumerate(((1.7,62,.8),(2.3,48,.6),(1.2,85,1.3))): S[f'growl{i}']=(lambda d=d,f=f,a=a,i=i: rev(growl(d,f,i*7+1,a)*np.hanning(int(d*SR))**.6,2.2,.35))
S['roar']=lambda: rev(growl(2.6,92,77,1.6)*env(2.6,.12,1.1),3,.5)
S['breath']=lambda: loop(np.concatenate([bp(N(1.6,1),250,1500)*np.hanning(int(1.6*SR))*.8,np.zeros(int(.3*SR)),(bp(N(2.,2),180,900)*1.2+growl(2.,38,5,.5)*.35)*np.hanning(int(2*SR)),np.zeros(int(.6*SR))]),.2)
for i in range(3): S[f'mstep{i}']=(lambda i=i: rev(lp(N(.6,i+90),120)*env(.6,.004,.07)*13+bp(N(.6,i+95),300,1600)*env(.6,.03,.06)*.5,1.6,.35,1800))
S['door']=lambda: rev(mixat([(0,metalhit(.3,3,1.6),.35),(.08,creak(1.1,12),.7),(1.05,lp(N(.4,4),220)*env(.4,.003,.07)*9,.6)],1.7),1.6,.3)
S['slam']=lambda: rev(lp(N(.8,4),260)*env(.8,.002,.09)*12+metalhit(.8,31,.7)*.6,2.5,.45)
S['locked']=lambda: rev(mixat([(0,metalhit(.2,41,2.2),.5),(.11,metalhit(.2,42,2.0),.5),(.24,metalhit(.2,43,2.3),.4)],.5),.8,.2)
S['pickup']=lambda: rev(mixat([(0,metalhit(.25,51,3),.3),(.05,tone(880,.5,.003,.12,(1,.3)),.25),(.13,tone(1318,.6,.003,.16,(1,.3)),.25)],.8),1,.25)
S['paper']=lambda: hp(N(.5,61),1800)*(.2+.8*(wob(.5,45,62)>.5))*np.hanning(int(.5*SR))
S['click']=lambda: mixat([(0,bp(N(.03,1),1500,6000)*env(.03,.0005,.004),1),(.045,bp(N(.03,2),900,4000)*env(.03,.0005,.005),.6)],.12)
S['lever']=lambda: rev(mixat([(0,creak(.35,71),.5),(.3,metalhit(.7,72,.8),.8),(.3,lp(N(.3,73),300)*env(.3,.002,.05)*8,.6)],1.1),1.8,.35)
S['power']=lambda: rev(mixat([(0,lp(N(.5,81),300)*env(.5,.002,.08)*10,.9),(.1,np.tanh(3*np.sin(ph(np.interp(T(3),[0,1.4,3],[18,100,100]))))*np.interp(T(3),[0,1,2.4,3],[0,.5,.35,0]),.6),(.5,bp(N(.2,82),2000,9000)*env(.2,.001,.03),.6),(.9,bp(N(.2,83),2000,9000)*env(.2,.001,.03),.4)],3.2),2.2,.3)
S['beep']=lambda: tone(1250,.11,.004,.06,(1,.2,.25)); S['error']=lambda: tone(170,.4,.004,.25,(1,.6,.5,.4)); S['ok']=lambda: mixat([(0,tone(988,.25,.004,.1,(1,.3)),.7),(.12,tone(1480,.6,.004,.2,(1,.3)),.7)],.75)
S['heart']=lambda: mixat([(0,np.sin(ph(42+40*np.exp(-T(.3)*30)))*env(.3,.004,.06),1.2),(.24,np.sin(ph(38+34*np.exp(-T(.3)*30)))*env(.3,.004,.06),.85)],.6)
def engine(): d=2.; f=40; t=T(d); s=sum(np.sin(2*np.pi*f*k*t+k*k)*g for k,g in((.5,.6),(1,1),(1.5,.5),(2,.7),(3,.4),(4,.35),(6,.2),(8,.12))); return np.tanh(s*.7*(1+.25*np.sin(2*np.pi*f*.5*t)))
S['engine']=engine
S['crash']=lambda: rev(mixat([(0,lp(N(1,1),400)*env(1,.001,.12)*8,1),(0,metalhit(1.3,91,.7),1),(.03,hp(N(1.2,92),2600)*env(1.2,.002,.2),.7)]+[(q,metalhit(.3,int(q*100),3),.12) for q in(.2,.31,.47,.6,.8)],1.8),1.4,.25)
S['skid']=lambda: bp(np.sign(np.sin(ph(900+260*wob(1.,30,5))))*.3+N(1.,6),700,1900)*np.hanning(int(SR))**.5
for i,n in enumerate(('A4','C5','D5','E5','G5')): S[f'mb{i}']=(lambda n=n: rev(mbox(hz(n)),1.8,.3))
S['nana']=lambda: (lambda q: rev(mixat(q[0],q[1]+1),2.6,.4))(nana(.42,0,3))
def giggle(s,p):
    r=R(s); L=[]; t=.02
    for i in range(6): d=.13; f=p*(1.25-.07*i)*r.uniform(.95,1.05); q=T(d); x=((ph(f*(1+.18*np.sin(np.pi*q/d)))/2/np.pi)%1-.5); L.append((t,(bp(x,700,1300)+bp(x,2300,3600)*.8+bp(N(d,s+i),2500,6000)*.1)*np.hanning(len(q)),1)); t+=.165-.006*i
    return rev(mixat(L,t+.3),2.4,.55,3500)
S['giggle0']=lambda: giggle(3,430); S['giggle1']=lambda: giggle(8,365)
S['scurry']=lambda: rev(mixat([(i*.075+R(i).uniform(0,.02),bp(N(.05,i),700,3600)*env(.05,.001,.01),.8) for i in range(9)],.9),1.2,.3)
S['valve']=lambda: rev(mixat([(i*.5,creak(.55,100+i),.8) for i in range(3)]+[(1.6,metalhit(.5,111,.8),.4)],2.2),2,.4)
S['drain']=lambda: rev(lp(N(5,121),700)*np.hanning(int(5*SR))**.5+growl(5,30,122,.3)*.25*np.hanning(int(5*SR)),2,.3)
S['fire']=lambda: loop(lp(N(6,131),420)*1.1*(.5+wob(6,9,132))+bp(N(6,133),1200,6000)*(np.abs(N(6,134))>3.1)*5,1)
S['flame']=lambda: rev(lp(N(2.4,141),900)*np.interp(T(2.4),[0,.15,1.5,2.4],[0,1,.7,0])*2.2+lp(N(2.4,142),120)*env(2.4,.01,.4)*8,2,.3)
S['alarm']=lambda: lp(rev(np.sign(np.sin(ph(np.interp(T(2)%1,[0,.7,1],[420,720,420]))))*.4,1.2,.5,tail=False),2600)
S['flash']=lambda: rev(mixat([(0,hp(N(.4,151),1500)*env(.4,.001,.05),1),(0,tone(90,.4,.001,.08),1.),(.1,tone(5200,1.3,.02,.5),.10)],1.5),1.4,.3)
S['thunder']=lambda: rev(lp(N(5,161),240)*(env(5,.02,1.2)*(.4+wob(5,9,162)))*9+lp(N(5,163),1800)*env(5,.003,.09)*1.4,4,.6,700)
S['boom']=lambda: rev(np.sin(ph(34+70*np.exp(-T(1.8)*10)))*env(1.8,.003,.45)*1.6+lp(N(1.8,171),500)*env(1.8,.002,.3)*5,3,.4,1500)
S['bulb']=lambda: rev(mixat([(0,hp(N(.4,181),2800)*env(.4,.0005,.05),1)]+[(q,tone(f,.2,.001,.03),.25) for q,f in((.09,4100),(.13,5200),(.2,4600),(.27,6100))],.6),1.2,.3)
S['metal_far']=lambda: lp(rev(metalhit(1.4,191,.55),4,1.),1100)
S['hum']=lambda: loop(sum(np.sin(2*np.pi*100*k*T(3))*g for k,g in((1,1),(2,.6),(3,.25),(5,.12)))*.3+hp(N(3,5),5000)*.02,.5)
S['rip']=lambda: hp(N(.7,201),900)*(.3+.7*(wob(.7,70,202)>.45))*np.interp(T(.7),[0,.05,.6,.7],[0,1,1,0])
def voice(a):
    k,txt,mode=a; tmp=f'/tmp/v_{os.getpid()}.wav'
    v,p,s={'tape':('es+m3',34,142),'alba':('es+f2',52,138),'pa':('es+m7',28,128),'doll':('es+f5',88,120)}[mode]
    subprocess.run(['espeak-ng','-v',v,'-p',str(p),'-s',str(s),'-w',tmp,txt],check=True)
    sr,x=wavfile.read(tmp); os.remove(tmp); x=resample_poly(x/32768.,SR//50,sr//50); d=len(x)/SR; n=len(x)
    idx=np.arange(n)+60*np.sin(2*np.pi*.9*np.arange(n)/SR)+22*np.sin(2*np.pi*5.1*np.arange(n)/SR); x=np.interp(idx,np.arange(n),x)   # lloro de cinta
    if mode=='pa': y=np.tanh(bp(x,450,2600)*5)*.6; y=rev(y,3.2,.7,2200)+0
    elif mode=='doll': y=rev(bp(x,500,5000),2.5,.6)
    else: y=np.tanh(bp(x,280,3600)*3.2)*.7+(bp(R(5).normal(size=n),1500,7000)*.035+(R(6).random(n)>.9998)*.3); y=np.concatenate([S['click']()*.8,y,S['click']()])
    write('v_'+k,y,'48k')
def write(n,x,br='80k'):
    x=np.nan_to_num(np.asarray(x,float)); x=x-x.mean(); x=x/np.abs(x).max()*.89; loops=n.startswith(('amb_','rain')) or n in('chase','engine','fire','alarm','hum','breath')
    if not loops: m=min(400,len(x)//4); x[-m:]*=np.linspace(1,0,m)
    f=f'{OUT}/{n}.wav'; wavfile.write(f,SR,(x*32767).astype(np.int16))
    subprocess.run(['ffmpeg','-v','error','-y','-i',f,'-ac','1','-c:a','libvorbis','-b:a',br,f'{OUT}/{n}.ogg'],check=True); os.remove(f)
def one(n): write(n,S[n]()); return n
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); vs=[(k,re.sub(r'\[.*?\]','',v['t']),v['v']) for k,v in json.load(open(HERE+'/../godot/voices.json')).items()]
    with Pool(4) as p: a=p.map(one,list(S),chunksize=1); p.map(voice,vs,chunksize=1)
    print(len(a),'sonidos',len(vs),'voces')
