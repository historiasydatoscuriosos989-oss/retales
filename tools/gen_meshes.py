"""Esculpe las criaturas con campos de distancia (SDF) y las exporta con huesos, pesos, parches y costuras."""
import numpy as np, os, sys, struct
from multiprocessing import Pool
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import fast_simplification
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../godot/mesh')
V=lambda *a: np.array(a,float)

# ---------- primitivas ----------
def seg_d(p,a,b):
    ab=b-a; t=np.clip(((p-a)@ab)/max(ab@ab,1e-9),0,1); return np.linalg.norm(p-a-t[...,None]*ab,axis=-1),t
def cap(a,b,r1,r2=None):
    a,b=V(*a),V(*b); r2=r1 if r2 is None else r2
    def f(p): d,t=seg_d(p,a,b); return d-(r1+(r2-r1)*t)
    return f,np.minimum(a,b)-max(r1,r2),np.maximum(a,b)+max(r1,r2)
def ell(c,r,rot=None):
    c,r=V(*c),V(*r)
    def f(p):
        q=p-c
        if rot is not None: q=q@rot
        k0=np.linalg.norm(q/r,axis=-1); k1=np.linalg.norm(q/(r*r),axis=-1); return k0*(k0-1)/np.maximum(k1,1e-6)
    m=r.max(); return f,c-m,c+m
def rx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def rz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])

def sculpt(prims,carves,vox,target):
    """prims: (prim, suavizado, material)"""
    lo=np.min([p[0][1] for p in prims],0)-.06; hi=np.max([p[0][2] for p in prims],0)+.06
    n=np.ceil((hi-lo)/vox).astype(int); D=np.full(n,9.,np.float32)
    def box(pr,m):
        a=np.maximum(((pr[1]-m-lo)/vox).astype(int),0); b=np.minimum(((pr[2]+m-lo)/vox).astype(int)+2,n)
        s=tuple(slice(i,j) for i,j in zip(a,b)); g=np.stack(np.meshgrid(*[lo[i]+np.arange(a[i],b[i])*vox for i in range(3)],indexing='ij'),-1)
        return s,g
    for pr,k,_ in prims:
        s,g=box(pr,k+.05); d=pr[0](g); a=D[s]
        h=np.clip(.5+.5*(a-d)/max(k,1e-5),0,1); D[s]=a*(1-h)+d*h-k*h*(1-h)
    for pr,k in carves:
        s,g=box(pr,k+.05); d=-pr[0](g); a=D[s]; h=np.clip(.5-.5*(a-d)/max(k,1e-5),0,1); D[s]=a*(1-h)+d*h+k*h*(1-h)
    v,f,_,_=marching_cubes(D,0,spacing=(vox,)*3); v=v+lo; f=f[:,::-1] if False else f
    if len(f)>target: v,f=fast_simplification.simplify(v.astype(np.float32),f.astype(np.int32),target_count=target)
    v=v.astype(float); f=f.astype(int)
    c=v[f]; vol=np.einsum('ij,ij->i',c[:,0],np.cross(c[:,1],c[:,2])).sum()
    if vol<0: f=f[:,::-1]
    md=np.stack([pr[0](v) for pr,_,_ in prims],1); mat=np.array([m for _,_,m in prims])[md.argmin(1)]
    return v,f,mat
def normals(v,f):
    c=v[f]; fn=np.cross(c[:,1]-c[:,0],c[:,2]-c[:,0]); n=np.zeros_like(v)
    for i in range(3): np.add.at(n,f[:,i],fn)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
def weights(v,bones,p=6,skip=()):
    d=np.stack([seg_d(v,V(*a),V(*b))[0]/s for _,a,b,s in bones],1)
    for i in skip: d[:,i]=9
    w=1/np.maximum(d,.004)**p; ix=np.argsort(-w,1)[:,:4]; w=np.take_along_axis(w,ix,1); w/=w.sum(1,keepdims=True)
    return ix,w
def export(name,v,f,col,ix=None,w=None):
    n=normals(v,f); f=f[:,::-1]  # Godot: cara frontal en sentido horario
    with open(f'{OUT}/{name}.bin','wb') as h:
        h.write(struct.pack('<iii',len(v),f.size,0 if ix is None else 1))
        for a in(v,n,col): h.write(np.ascontiguousarray(a,np.float32).tobytes())
        h.write(np.ascontiguousarray(f,np.int32).tobytes())
        if ix is not None: h.write(ix.astype(np.int32).tobytes()); h.write(w.astype(np.float32).tobytes())
    print(name,len(v),len(f)); return v,n,f,col
def rod(a,b,up,r,sides=5):
    t=b-a; t/=np.linalg.norm(t); s=np.cross(t,up); s/=np.linalg.norm(s)+1e-9; u=np.cross(s,t)
    an=np.arange(sides)/sides*2*np.pi; ring=(np.cos(an)[:,None]*s+np.sin(an)[:,None]*u)*r
    v=np.concatenate([a+ring*.5,(a+b)/2+ring+up*r*.8,b+ring*.5]); f=[]
    for k in range(2):
        for i in range(sides):
            j=(i+1)%sides; p,q=k*sides,(k+1)*sides; f+=[[p+i,p+j,q+j],[p+i,q+j,q+i]]
    return v,np.array(f)
def cone(base,tip,r,sides=7):
    t=tip-base; s=np.cross(t,V(.3,.1,1)); s/=np.linalg.norm(s); u=np.cross(t,s); u/=np.linalg.norm(u); an=np.arange(sides)/sides*2*np.pi
    ring=np.cos(an)[:,None]*s+np.sin(an)[:,None]*u; v=np.concatenate([base+ring*r,(base+tip)/2+ring*r*.72,tip[None]]); f=[]
    for i in range(sides):
        j=(i+1)%sides; f+=[[i,j,sides+j],[i,sides+j,sides+i],[sides+i,sides+j,2*sides]]
    return v,np.array(f)
def patches(v,f,mat,which,pal,seed,nseeds,skip_near=None):
    """Voronoi de retales: color, dibujo de la tela, costura hundida y puntadas cruzadas."""
    r=np.random.default_rng(seed); sel=np.isin(mat,which); vs=v[sel]
    pts=[vs[r.integers(len(vs))]]                       # puntos bien repartidos
    d=np.linalg.norm(vs-pts[0],axis=1)
    for _ in range(nseeds-1): i=(d*r.uniform(.75,1,len(d))).argmax(); pts.append(vs[i]); d=np.minimum(d,np.linalg.norm(vs-vs[i],axis=1))
    pts=np.array(pts); dd,ii=cKDTree(pts).query(v,k=2); e=dd[:,1]-dd[:,0]
    pc=np.array(pal)[r.integers(len(pal),size=nseeds)]*r.uniform(.8,1.12,(nseeds,1)); pt=r.choice([0,0,1,2,3],nseeds)
    n=normals(v,f); col=np.zeros((len(v),4)); col[:,:3]=pc[ii[:,0]]; col[:,3]=pt[ii[:,0]]/10
    s=np.clip(1-e/.016,0,1)*sel; v2=v-n*(s*.009)[:,None]; col[:,:3]*=(1-.75*s)[:,None]
    st=[]; cand=np.where(sel&(e<.012))[0]; r.shuffle(cand); used=[]
    for i in cand:
        if skip_near is not None and np.linalg.norm(v[i]-skip_near[0])<skip_near[1]: continue
        if used and np.min(np.linalg.norm(np.array(used)-v[i],axis=1))<.042: continue
        used.append(v[i]); t=pts[ii[i,1]]-pts[ii[i,0]]; t-=n[i]*(t@n[i]); t/=np.linalg.norm(t)+1e-9
        t+=np.cross(n[i],t)*r.uniform(-.5,.5); L=r.uniform(.017,.026); st.append((rod(v[i]-t*L-n[i]*.003,v[i]+t*L-n[i]*.003,n[i],.0042),i))
    return v2,col,st
def add(V0,F0,C0,I0,W0,parts):
    """parts: ((v,f), color rgba, hueso o indice de vertice del que hereda pesos)"""
    vs,fs,cs,is_,ws=[V0],[F0],[C0],[I0],[W0]; off=len(V0)
    for (pv,pf),c,b in parts:
        vs.append(pv); fs.append(pf+off); off+=len(pv); cs.append(np.tile(c,(len(pv),1)))
        if isinstance(b,tuple): ix,w=np.array([b[0],0,0,0]),np.array([1.,0,0,0])
        else: ix,w=I0[b],W0[b]
        is_.append(np.tile(ix,(len(pv),1))); ws.append(np.tile(w,(len(pv),1)))
    return [np.concatenate(a) for a in(vs,fs,cs,is_,ws)]

# ---------- RETALES ----------
# (nombre, inicio, fin, escala de influencia) : el orden coincide con BONES en creature.gd
RB=[('hips',(0,1.12,0),(0,1.28,0),1.3),('spine',(0,1.28,0),(0,1.6,0),1.3),('chest',(0,1.6,0),(0,1.95,0),1.4),('neck',(0,1.95,0),(0,2.1,.03),.8),
 ('head',(0,2.24,.03),(0,2.42,.05),2.2),('jaw',(0,2.12,.2),(0,2.12,.3),.55),
 ('earL1',(.13,2.52,0),(.2,2.8,-.02),.8),('earL2',(.2,2.8,-.02),(.24,3.1,-.03),.8),('earR1',(-.13,2.52,0),(-.24,2.76,0),.8),('earR2',(-.24,2.76,0),(-.42,2.62,.05),.8)]
for s,q in(('L',1),('R',-1)):
    RB+=[('arm'+s,(.24*q,1.9,0),(.6*q,1.5,-.02),1),('fore'+s,(.6*q,1.5,-.02),(.92*q,1.02,.05),1),('hand'+s,(.92*q,1.02,.05),(1.0*q,.88,.07),1)]
    for k in range(4):
        a=(1.0+.035*k-.05)*q,.88-.012*abs(k-1),.13-.05*k; b=(a[0]+.05*q,a[1]-.13,a[2]+.0); c=(b[0]+.0*q,b[1]-.14,b[2]+.02)
        RB+=[(f'f{k}a'+s,a,b,.55),(f'f{k}b'+s,b,c,.55)]
    RB+=[('leg'+s,(.12*q,1.1,0),(.17*q,.62,.04),1),('shin'+s,(.17*q,.62,.04),(.18*q,.1,-.02),1),('foot'+s,(.18*q,.07,0),(.2*q,.05,.24),1)]
def retales():
    B={b[0]:b for b in RB}; ix={b[0]:i for i,b in enumerate(RB)}; P=[]
    A=lambda pr,k=.05,m=0: P.append((pr,k,m))
    A(ell((0,1.2,0),(.17,.15,.13))); A(ell((0,1.42,.03),(.2,.2,.16)),.08); A(ell((0,1.75,0),(.25,.23,.15)),.1)
    A(cap((-.22,1.92,0),(.22,1.92,0),.075),.08); A(cap((0,1.9,0),(0,2.14,.03),.06,.075),.05)
    A(ell((0,2.33,.03),(.3,.27,.27)),.05); A(ell((0,2.2,.2),(.21,.13,.14)),.09)
    A(cap((.13,2.52,0),(.2,2.8,-.02),.05,.075),.05); A(cap((.2,2.8,-.02),(.24,3.12,-.03),.075,.03),.03)
    A(cap((-.13,2.52,0),(-.24,2.76,0),.05,.07),.05); A(cap((-.24,2.76,0),(-.43,2.6,.05),.07,.035),.03)
    for q,s in((1,'L'),(-1,'R')):
        a,b=B['arm'+s][1:3]; c,d=B['fore'+s][1:3]; h,h2=B['hand'+s][1:3]
        A(cap(a,b,.075,.052),.06); A(ell(b,(.062,.062,.062)),.03); A(cap(c,d,.055,.042),.03); A(cap(h,h2,.05,.062),.04)
        for k in range(4):
            a,b=B[f'f{k}a'+s][1:3]; c,d=B[f'f{k}b'+s][1:3]; A(cap(a,b,.024,.021),.018); A(cap(c,d,.021,.011),.008)
        a,b=B['leg'+s][1:3]; c,d=B['shin'+s][1:3]; A(cap(a,b,.1,.062),.07); A(ell(b,(.07,.07,.075)),.03); A(cap(c,d,.06,.05),.03)
        A(ell((.19*q,.07,.1),(.095,.075,.2)),.05)
    # nariz
    A(ell((0,2.31,.33),(.045,.032,.03)),.008,1)
    face=ell((0,2.2,.2),(.21,.13,.14))[0]; C=[]; arc=[]
    for t in np.linspace(-1,1,17):
        x=t*.205; y=2.15+.085*t*t; z=.2+.14*np.sqrt(max(0,1-(x/.23)**2-((y-2.2)/.14)**2)); arc.append(V(x,y,z))
    for a,b in zip(arc[:-1],arc[1:]): C.append((cap(a-V(0,0,.02),b-V(0,0,.02),.036),.008))
    C.append((ell((.115,2.4,.275),(.058,.058,.05)),.012)); C.append((ell((-.115,2.4,.275),(.045,.045,.02)),.01))
    v,f,mat=sculpt(P,C,.0125,46000)
    pal=[(.60,.53,.41),(.52,.36,.16),(.36,.13,.12),(.20,.29,.31),(.30,.22,.16),(.17,.20,.29),(.55,.49,.40),(.40,.36,.30)]
    v2,col,st=patches(v,f,mat,[0],pal,5,74,(V(0,2.2,.36),.2))
    I,W=weights(v2,RB)
    dm=np.min([np.abs(c[0][0](v)) for c in C[:-2]],0); ins=np.clip(1-dm/.012,0,1)*(v[:,2]>.12)
    col[:,:3]=col[:,:3]*(1-ins[:,None])+V(.10,.012,.012)*ins[:,None]; col[ins>.5,3]=.6
    de=np.abs(C[-2][0][0](v)); q=np.clip(1-de/.012,0,1); col[:,:3]*=(1-.93*q)[:,None]
    col[mat==1]=[.03,.025,.025,.7]
    # mandibula: lo que queda bajo la sonrisa
    ly=2.15+.085*(v[:,0]/.205)**2; jw=np.clip((ly-v[:,1])/.02,0,1)*np.clip((v[:,2]-.1)/.08,0,1)*(np.abs(v[:,0])<.21)*np.clip((v[:,1]-2.0)/.05,0,1)
    W=W*(1-jw[:,None]); k=W.argmin(1); I[np.arange(len(v)),k]=np.where(jw>0,ix['jaw'],I[np.arange(len(v)),k]); W[np.arange(len(v)),k]+=jw; W/=W.sum(1,keepdims=True)
    parts=[(m,(.035,.03,.028,.5),i) for m,i in st]; r=np.random.default_rng(3)
    for j in range(1,16):       # dientes
        a=arc[j];
        for up in(1,-1):
            L=r.uniform(.036,.062); o=V(r.uniform(-.006,.006)+(.011 if up<0 else 0),0,0); base=a+o+V(0,.034*up,-.022); tip=base+V(r.uniform(-.008,.008),-up*L,.012)
            c=V(.62,.55,.38)*r.uniform(.7,1.05); parts.append((cone(base,tip,.0125),(*c,.8),(ix['head'] if up>0 else ix['jaw'],)))
    # costura vertical en la frente
    for j in range(9):
        y=2.42+j*.021; z=.03+.27*np.sqrt(max(0,1-((y-2.33)/.27)**2)); parts.append((rod(V(-.03,y-.006,z),V(.03,y+.008,z),V(0,.3,1)/1.044,.0055),(.03,.025,.025,.5),(ix['head'],)))
    return ('retales',)+tuple(add(v2,f,col,I,W,parts))

# ---------- LOS PEQUENOS ----------
def doll(pose):
    P=[]; A=lambda pr,k=.02,m=0: P.append((pr,k,m)); fw,hu=[(0,0),(.05,.0),(.12,-.05)][pose]
    H=V(0,.6+hu,fw); A(ell(H,(.118,.125,.115)),.02,0); A(ell(H+V(0,-.055,.055),(.07,.055,.055)),.03,0)
    for q in(1,-1): A(ell(H+V(.065*q,-.035,.075),(.032,.028,.025)),.02,0)
    A(ell(H+V(0,.035,-.025),(.131,.118,.118)),.004,1)
    for q in(1,-1): A(ell(H+V(.135*q,-.02,-.02),(.045,.075,.045),rz(.3*q)),.02,1); A(ell(H+V(.155*q,-.1,-.015),(.032,.055,.032)),.015,1)
    A(cap((0,.42+hu,fw*.7),(0,.5+hu,fw*.9),.03),.02,0)
    A(cap((0,.28,fw*.2),(0,.44+hu,fw*.7),.135,.052),.03,2); A(ell((0,.42+hu,fw*.7),(.085,.05,.06)),.02,3)
    el=[[(.17,.34,.02),(.2,.24,.05)],[(.16,.4,.1),(.14,.42,.21)],[(.15,.5,.2),(.1,.58,.34)]][pose]
    for q in(1,-1):
        s=lambda p: (p[0]*q,p[1]+hu*(pose!=0),p[2]); e,h=el;
        if pose==1 and q<0: e,h=(.17,.35,-.02),(.19,.25,-.06)
        A(cap((.07*q,.43+hu,fw*.7),s(e),.042,.034),.015,2); A(cap(s(e),s(h),.026,.022),.012,0); A(ell(s(h),(.028,.03,.028)),.012,0)
        lz=0 if pose==0 else(.09*q if pose==1 else -.06+.1*(q>0)); A(cap((.055*q,.26,0),(.06*q,.06,lz),.036,.028),.01,4); A(ell((.062*q,.035,lz+.025),(.036,.034,.06)),.012,5)
    C=[(ell(H+V(.047*q,.008,.108),(.027,.031,.03)),.005) for q in(1,-1)]
    C+=[(cap(H+V(-.045,-.062,.098),H+V(0,-.076,.115),.0085),.003),(cap(H+V(.045,-.062,.098),H+V(0,-.076,.115),.0085),.003)]
    v,f,mat=sculpt(P,C,.0062,15000)
    pal=np.array([(.74,.68,.60,.9),(.12,.07,.045,.4),(.42,.10,.11,.1),(.66,.62,.54,0),(.62,.58,.5,.1),(.05,.04,.04,.7)]); col=pal[mat].copy()
    d=np.min([np.abs(c[0][0](v)) for c in C],0); q=np.clip(1-d/.006,0,1)*(mat==0); col[:,:3]=col[:,:3]*(1-q[:,None])+V(.012,.006,.006)*q[:,None]
    ck=np.linalg.norm(v-(H+V(.065,-.035,.095)),axis=1); col[(ck<.022)&(mat==0),:3]*=(1.0,.72,.68); ck=np.linalg.norm(v-(H+V(-.065,-.035,.095)),axis=1); col[(ck<.022)&(mat==0),:3]*=(1.0,.72,.68)
    r=np.random.default_rng(pose+4); pts=H+r.normal(size=(26,3))*.1; dd,_=cKDTree(pts).query(v,k=2); e=dd[:,1]-dd[:,0]; cr=(e<.0035)*(mat==0)*(v[:,0]>H[0]-.01); col[cr>0,:3]*=.22
    for q in(1,-1):                # lagrimones negros
        m=(mat==0)&(np.abs(v[:,0]-(H[0]+.047*q))<.007)&(v[:,1]<H[1])&(v[:,1]>H[1]-.075)&(v[:,2]>H[2]+.04); col[m,:3]*=.2
    return f'doll{pose}',v,f,col,None,None
def plush(kind):
    P=[]; A=lambda pr,k=.03,m=0: P.append((pr,k,m))
    A(ell((0,.13,0),(.105,.115,.09))); A(ell((0,.3,.015),(.1,.092,.09)),.02); A(ell((0,.13,.045),(.07,.08,.06)),.01,1)
    for q in(1,-1): A(cap((.08*q,.19,.01),(.15*q,.1,.05),.036,.034),.02); A(cap((.05*q,.05,.03),(.08*q,.035,.14),.045,.042),.02); A(ell((.082*q,.037,.168),(.03,.032,.014)),.004,1); A(ell((.038*q,.325,.1),(.012,.013,.01)),.001,2)
    if kind==0:
        A(ell((0,.275,.09),(.045,.036,.035)),.015,1); A(ell((0,.292,.125),(.014,.01,.009)),.001,2)
        for q in(1,-1): A(ell((.075*q,.38,.0),(.037,.037,.02)),.012); A(ell((.075*q,.38,.014),(.022,.022,.012)),.002,1)
    if kind==1:
        A(ell((0,.275,.085),(.045,.033,.03)),.015,1); A(ell((0,.29,.115),(.012,.009,.008)),.001,2); A(cap((.045,.38,0),(.075,.53,-.01),.024,.03),.015); A(cap((-.045,.38,0),(-.09,.47,.0),.024,.03),.015); A(cap((-.09,.47,0),(-.15,.41,.03),.03,.022),.01)
    if kind==2:
        A(ell((0,.275,.12),(.055,.017,.05)),.004,3); A(ell((0,.4,0),(.018,.03,.03)),.015)
    v,f,mat=sculpt(P,[],.0085,3600)
    base=[(.36,.22,.12),(.50,.44,.44),(.62,.46,.13)][kind]; pal=np.array([(*base,0),(.62,.54,.42,0),(.02,.02,.02,.7),(.66,.30,.08,.0)]); return f'plush{kind}',v,f,pal[mat],None,None
def hand():
    P=[]; A=lambda pr,k=.008,m=0: P.append((pr,k,m)); R=.031
    A(ell((.034,-.012,.0),(.021,.04,.05)),.01); A(ell((.012,-.04,.012),(.034,.02,.045)),.012)
    for i in range(4):
        z=-.045+i*.0235; an=np.radians(np.array([-25,35,95,150])-i*4); p=[V(np.cos(a)*(R+.004),np.sin(a)*(R+.004),z) for a in an]
        for j in range(3): A(cap(p[j],p[j+1],.0125-.0008*j,.0118-.0008*j),.004)
    A(cap((.022,-.034,.03),(-.022,-.028,.0),.0165,.014),.012); A(cap((-.022,-.028,.0),(-.034,-.004,-.032),.014,.0115),.005)
    A(cap((.03,-.035,.05),(.055,-.085,.15),.027,.03),.02); A(cap((.05,-.076,.125),(.115,-.2,.36),.041,.055),.004,1); A(cap((.049,-.074,.121),(.053,-.082,.137),.045),.003,1)
    v,f,mat=sculpt(P,[],.0032,11000); pal=np.array([(.40,.27,.17,.75),(.26,.30,.36,0)]); return 'hand',v,f,pal[mat],None,None
def job(a): return a[0](*a[1:])
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    with Pool(4) as p: R=p.map(job,[(retales,),(doll,0),(doll,1),(doll,2),(plush,0),(plush,1),(plush,2),(hand,)],chunksize=1)
    for r in R: export(*r)
    open(f'{OUT}/retales_bones.txt','w').write('\n'.join(f'{b[0]} {" ".join(f"{x:.4f}" for x in (*b[1],*b[2]))}' for b in RB))
