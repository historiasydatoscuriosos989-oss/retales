"""Genera los materiales PBR (color, normal, rugosidad) del juego. Todo es procedural y original."""
import numpy as np, os, sys, zlib
from multiprocessing import Pool
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
N=1024
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../godot/tex')
rng=np.random.default_rng(7)
yy,xx=np.mgrid[0:N,0:N]/N

def noise(beta=1.8,lo=1,hi=400,ax=1,ay=1,seed=None):
    r=np.random.default_rng(seed) if seed is not None else rng
    f=np.fft.fft2(r.normal(size=(N,N)))
    ky=np.fft.fftfreq(N)[:,None]*N*ax; kx=np.fft.fftfreq(N)[None]*N*ay
    k=np.hypot(kx,ky); k[0,0]=1
    a=k**(-beta)*(k>=lo)*(k<=hi); a[0,0]=0
    n=np.real(np.fft.ifft2(f*a)); n-=n.mean(); n/=n.std()
    return n
def s01(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def vor(n,seed=0):
    r=np.random.default_rng(seed); p=r.random((n,2))
    d,i=cKDTree(p,boxsize=1).query(np.stack([xx,yy],-1).reshape(-1,2),k=2)
    return d[:,0].reshape(N,N),d[:,1].reshape(N,N),i[:,0].reshape(N,N)
def cracks(n,w,seed):
    wx=noise(2,2,60,seed=seed)*.012; wy=noise(2,2,60,seed=seed+1)*.012
    r=np.random.default_rng(seed); p=r.random((n,2))
    q=np.stack([(xx+wx)%1,(yy+wy)%1],-1).reshape(-1,2)
    d,_=cKDTree(p,boxsize=1).query(q,k=2)
    e=(d[:,1]-d[:,0]).reshape(N,N)
    return (1-s01(e,0,w))*s01(noise(2,1,8,seed=seed+2),.2,1.1)
def mix(a,b,t):
    if np.ndim(t)==2: t=t[...,None]
    return a*(1-t)+b*t
def col(*c): return np.ones((N,N,3))*np.array(c)/255.
def shade(c,n,k): return c*(1+k*n[...,None])
def dim(c,m): return c*m[...,None]
def save(name,c,h,r,strength):
    strength*=1.9
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*strength; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*strength
    n=np.stack([-gx,gy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    cav=np.clip((h-gaussian_filter(h,8,mode='wrap'))*2.2,-.45,.2); c=dim(c,1+cav)
    for s,a,sz in((name+'_c',c,N),(name+'_n',n*.5+.5,N),(name+'_r',r,N//2)):
        im=Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8))
        if sz!=N: im=im.resize((sz,sz),Image.LANCZOS)
        im.save(f'{OUT}/{s}.png')
def grime(): return s01(noise(2,1,120),.2,2)
def grid(e,u): return s01(e,*u)

def tile():
    k=4; u=xx*k%1; v=yy*k%1; iu=(xx*k).astype(int); iv=(yy*k).astype(int)
    g=s01(np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)),.008,.022)
    chk=((iu+iv)%2).astype(float); tint=rng.random((k,k))[iv,iu]
    c=shade(mix(col(44,42,40),col(176,165,142),chk),tint-.5,.18)
    vein=1-s01(np.abs(noise(2.1,2,80)),0,.10); c=mix(c,mix(col(80,76,70),col(120,108,90),chk),vein*.35)
    cr=cracks(26,.012,11); d=grime()
    c=mix(col(40,34,27),mix(c,col(52,42,30),d*.55),g); c=dim(c,1-.7*cr)
    sc=s01(noise(1.2,20,400,ax=.15),1.6,2.6)
    save('tile',c,g*.5+tint*.06-cr*.35+noise(1.6,4)*.01,np.clip(.2+.45*d+.5*(1-g)+.3*cr+.12*sc+.05*noise(1.5,4),.08,1),5)
def concrete():
    n=noise(1.7,4); f=noise(.9,30); d=s01(noise(1.6,5,160),.3,2.6); cr=cracks(14,.008,31)
    c=shade(shade(col(112,108,101),n,.1),f,.05); c=mix(c,col(58,48,38),d*.6)
    holes=s01(noise(1.1,40,300),2.3,2.9); wet=s01(noise(1.9,4,60),.5,2.0)
    c=dim(c,(1-.5*holes-.45*cr)*(1-.28*wet))
    save('concrete',c,n*.05+f*.02-holes*.3-cr*.4,np.clip(.82-.60*wet+.05*f,.1,1),5)
def plaster():
    n=noise(1.9,1); f=noise(1.,20); w=noise(1.7,2,300)
    peel=s01(w,1.15,1.22); edge=s01(w,1.0,1.16)-peel
    c=shade(col(168,158,132),n,.07); st=s01(noise(1.9,1,90,ax=3,ay=.35),.4,2.3); c=mix(c,col(98,76,48),st*.6)
    c=dim(mix(c,shade(col(120,108,94),f,.12),peel),1+.12*edge); cr=cracks(10,.007,51)
    save('plaster',dim(c,1-.6*cr),-peel*.5+edge*.12+f*.018+n*.03-cr*.35,np.clip(.72+.2*peel-.12*st+.04*f,.2,1),5)
def panel():
    k=8; u=xx*k%1; g=s01(np.minimum(u,1-u),.015,.05); t=rng.random(k)[(xx*k).astype(int)]
    gr=noise(1.4,3,500,ax=1,ay=.06); chip=s01(noise(1.7,2,260)+.8*(1-g),1.25,1.35)
    c=shade(shade(col(50,78,68),t-.5,.22),gr,.05); c=mix(c,shade(col(110,82,54),gr,.2),chip)
    d=grime(); c=dim(mix(c,col(26,22,16),d*.5),.35+.65*g)
    save('panel',c,g*.6-chip*.12+gr*.03,np.clip(.42+.35*chip+.25*d+.05*gr,.1,1),6)
def bond(ny,nx):
    r=(yy*ny).astype(int); x2=xx*nx+(r%2)*.5; u=x2%1; v=yy*ny%1
    return np.minimum(u,1-u),np.minimum(v,1-v),rng.random((ny,nx))[r,x2.astype(int)%nx]
def brick():
    a,b,t=bond(12,5); g=s01(np.minimum(a*2.4,b)+noise(1.7,8,120)*.012,.05,.13); f=noise(1.1,12); n=noise(1.9,1)
    c=shade(shade(mix(col(112,52,38),col(78,42,36),t),f,.12),n,.08); c=mix(shade(col(112,104,94),f,.1),c,g)
    d=grime(); c=mix(c,col(30,26,22),d*.6); c=mix(c,col(170,164,150),s01(noise(1.8,2,60),1.3,2.4)*.35)
    save('brick',c,g*.6+t*.12*g+f*.05+n*.03,np.clip(.86+.05*f-.12*d,.2,1),5)
def subway():
    a,b,t=bond(12,6); e=np.minimum(a*2,b); g=s01(e,.03,.1); miss=(t>.965)*1.
    d=s01(noise(1.9,1,120,ax=2.5,ay=.4),.1,2.1); cr=cracks(24,.012,71)
    c=mix(col(60,52,42),shade(col(172,176,162),t-.5,.12),g); c=mix(c,col(82,60,34),d*.65); c=mix(c,col(92,86,78),miss*g)
    save('subway',dim(c,1-.6*cr),s01(e,.02,.22)*.6*(1-miss)-cr*.25+noise(1.8,4)*.008,np.clip(.14+.5*d+.5*(1-g)+.6*miss+.3*cr,.08,1),5)
def metal():
    n=noise(1.9,1); f=noise(1.,20); w=noise(1.7,2,300); ru=s01(w,.55,1.0); ed=s01(w,.4,.6)-s01(w,.6,.8)
    c=mix(shade(col(122,126,124),n,.05),mix(col(112,56,24),col(56,32,22),s01(f+n*.6,-1,1.4)),ru); c=dim(c,1-.25*ed)
    st=s01(noise(1.7,2,200,ax=4,ay=.25),.7,2.2); c=mix(c,col(74,42,24),st*.5)
    sc=s01(noise(.9,30,480,ay=.12),2.1,2.9); c=mix(c,col(180,182,180),sc*(1-ru)*.4)
    save('metal',c,-ed*.1+ru*(.15+f*.09)+f*.008,np.clip(.34+.5*ru+.15*st+.04*f,.15,1),5)
def wallpaper():
    k=4; base=mix(col(150,142,120),col(118,138,136),((xx*k*2).astype(int)%2).astype(float)); m=np.zeros((N,N))
    for a in range(k):
        for b in range(k):
            dx=(xx-(a+.38+.25*(b%2))/k+.5)%1-.5; dy=(yy-(b+.5)/k+.5)%1-.5
            ang=np.arctan2(dy,dx)+.3*b; r=np.hypot(dx,dy)
            if (a+b)%2: s=.05*(.62+.38*np.cos(5*ang)); m=np.maximum(m,s01(s-r,-.004,.004))
            else: m=np.maximum(m,(1-s01(r,.044,.048))*s01(np.hypot(dx-.02,dy),.036,.04))
    f=noise(1,30); c=shade(mix(base,col(196,160,86),m*.85),f,.04)
    st=s01(noise(1.9,1,90,ax=2.5,ay=.4),.2,2.2); c=mix(c,col(78,58,36),st*.7)
    w=noise(1.8,2,260,ay=.5); tear=s01(w,1.35,1.4); ed=s01(w,1.2,1.36)-tear; c=dim(mix(c,shade(col(118,108,94),f,.1),tear),1+.25*ed)
    save('wallpaper',c,-tear*.35+ed*.2+f*.015+m*.03,np.clip(.7+.15*tear-.1*st,.2,1),5)
def ceiling():
    k=2; u=xx*k%1; v=yy*k%1; g=s01(np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)),.018,.026)
    f=noise(.7,60,500); ho=s01(f,1.7,2.1)*g; n=noise(2,1,60); st=s01(n,.8,1.7); ring=s01(n,.7,.85)-s01(n,.85,1.0)
    c=mix(shade(col(150,146,134),noise(1.8,2),.04),col(104,76,42),st*.5+ring*.35); c=dim(mix(col(104,104,100),c,g),1-.6*ho)
    save('ceiling',c,-g*.35-ho*.3+f*.012,np.clip(.9-.45*(1-g),.2,1),4)
def fabric():
    k=64; chk=((xx*k*2).astype(int)+(yy*k*2).astype(int))%2
    w=np.where(chk,np.abs(np.sin(xx*k*2*np.pi)),np.abs(np.sin(yy*k*2*np.pi))); fz=noise(.6,60,500); n=noise(1.8,1)
    c=shade(shade(shade(col(200,196,188),w-.6,.45),fz,.09),n,.06); c=mix(c,col(92,74,56),grime()*.45)
    save('fabric',c,w*.35+fz*.07+n*.05,np.clip(.93+.03*fz,.5,1),4)
def wood():
    k=5; i=(yy*k).astype(int); v=yy*k%1; t=rng.random(k)[i]; off=rng.random(k)[i]
    u=(xx+off)%1; g=s01(np.minimum(np.minimum(v,1-v),np.minimum(u,1-u)*k*.5),.01,.035)
    gr=np.take_along_axis(noise(1.3,3,500,ax=.05,ay=1),(u*N).astype(int)%N,1); rings=np.sin(v*7+gr*.9+t*9)*.5
    c=shade(shade(mix(col(122,86,52),col(84,58,38),t),gr,.14),rings,.14); d=grime(); c=dim(mix(c,col(34,28,22),d*.55),.25+.75*g)
    save('wood',c,g*.5+gr*.05+rings*.03,np.clip(.6+.22*d+.07*gr,.2,1),5)
def asphalt():
    d1,d2,i=vor(16000,5); st=s01(d2-d1,0,.004); t=rng.random(16000)[i]; n=noise(2,1,60); cr=cracks(8,.01,91); wet=s01(n,.0,1.1)
    c=dim(shade(col(50,50,52),t-.5,.55),(.6+.4*st)*(1-.6*cr)*(1-.35*wet))
    save('asphalt',c,(st*.22+t*.1)*(1-.8*wet)-cr*.4+n*.05,np.clip(.8-.66*wet,.07,1),5)
def ground():
    n=noise(1.9,1); f=noise(1.,20); d1,d2,i=vor(5200,8); t=rng.random(5200)[i]; leaf=(1-s01(d1,.002,.008))*(t>.35)
    c=shade(shade(col(44,38,27),n,.18),f,.14); c=mix(c,mix(col(94,62,28),col(66,62,30),t),leaf*.75); c=mix(c,col(38,54,26),s01(noise(1.9,1,60),.6,1.6)*.6)
    save('ground',c,leaf*.25+f*.09+n*.12,np.clip(.8+.05*f-.25*leaf,.2,1),5)
def bark():
    n=noise(1.5,2,200,ax=2.5,ay=.35); f=noise(1,30); c=shade(shade(col(66,52,40),n,.28),f,.1); c=mix(c,col(52,64,38),s01(noise(1.9,1,60),.7,1.7)*.5)
    save('bark',c,np.abs(n)*.32+f*.04,np.clip(.92+.03*f,.3,1),5)
NAMES='tile concrete plaster panel brick subway metal wallpaper ceiling fabric wood asphalt ground bark'.split()
def run(n):
    global rng
    rng=np.random.default_rng(zlib.crc32(n.encode())); globals()[n](); return n
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    with Pool(4) as p: print(p.map(run,NAMES,chunksize=1))
    sh=Image.new('RGB',(7*260,2*520))
    for i,n in enumerate(NAMES):
        for j,s in enumerate('cn'): sh.paste(Image.open(f'{OUT}/{n}_{s}.png').resize((260,260)),(i%7*260,i//7*520+j*260))
    if len(sys.argv)>1: sh.save(sys.argv[1])
