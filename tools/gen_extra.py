"""Rama de pino con transparencia, icono, ruido y ajustes de importacion de los mapas normales."""
import numpy as np, os, glob
from PIL import Image, ImageDraw, ImageFilter
D=os.path.dirname(os.path.abspath(__file__))+'/../godot/'; r=np.random.default_rng(2)
im=Image.new('RGBA',(1024,512),(22,34,18,0)); d=ImageDraw.Draw(im)
def twig(x,y,a,L,w,n):
    for i in range(n):
        t=i/n; px,py=x+np.cos(a)*L*t,y+np.sin(a)*L*t
        for s in(1,-1):
            for _ in range(2):
                b=a+s*r.uniform(.5,1.05); l=(1-t*.55)*r.uniform(26,46); g=r.uniform(.6,1.35); c=(int(34*g),int(52*g),int(27*g),255); d.line([px,py,px+np.cos(b)*l,py+np.sin(b)*l],fill=c,width=3)
    d.line([x,y,x+np.cos(a)*L,y+np.sin(a)*L],fill=(58,42,28,255),width=w)
for i in range(13):
    t=i/13
    for s in(1,-1): twig(20+930*t,256,s*r.uniform(.55,.8),(1-t)*250+40,4,int((1-t)*26)+6)
twig(0,256,0,1000,9,90); im.save(D+'tex/needles.png')
f=np.fft.fft2(r.normal(size=(256,256))); k=np.hypot(*np.meshgrid(np.fft.fftfreq(256)*256,np.fft.fftfreq(256)*256)); k[0,0]=1; n=np.real(np.fft.ifft2(f*k**-1.7)); n=(n-n.min())/(n.max()-n.min()); Image.fromarray((n*255).astype(np.uint8)).save(D+'tex/noise.png')
# icono: boton con costura
i=Image.new('RGBA',(512,512),(0,0,0,0)); g=ImageDraw.Draw(i); g.rounded_rectangle([8,8,504,504],96,fill=(122,30,26,255)); g.rounded_rectangle([34,34,478,478],78,outline=(226,205,160,255),width=5)
g.ellipse([126,126,386,386],fill=(14,12,12,255)); g.ellipse([150,150,362,362],outline=(60,54,50,255),width=9)
for a in range(4): x,y=256+46*np.cos(a*np.pi/2+.78),256+46*np.sin(a*np.pi/2+.78); g.ellipse([x-15,y-15,x+15,y+15],fill=(226,205,160,255))
g.line([223,223,289,289],fill=(196,58,44,255),width=13); g.line([289,223,223,289],fill=(196,58,44,255),width=13); i.resize((256,256),Image.LANCZOS).save(D+'icon.png')
for p in glob.glob(D+'tex/*_n.png'):
    open(p+'.import','w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://tex/%s"\n\n[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.9\ncompress/normal_map=1\nmipmaps/generate=true\ndetect_3d/compress_to=0\n'%os.path.basename(p))
