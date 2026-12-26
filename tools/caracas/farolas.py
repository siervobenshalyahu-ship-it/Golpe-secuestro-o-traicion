# Calcula posiciones de farolas en el borde de las calles reales (por zona) -> assets/caracas/farolas.json
import json,glob,numpy as np,sys
sys.path.insert(0,'tools/caracas')
from PIL import Image,ImageDraw
src=open('tools/caracas/minimapa.py').read().split('img=Image.new')[0]
exec(src)
T=250.0;L=4000.0;R=2.0;G=int(L/R)   # celdas de 2 m
mask=Image.new('L',(G,G),0);d=ImageDraw.Draw(mask)
ys=np.full((G,G),np.nan,np.float32)
for fn in sorted(glob.glob('assets/caracas/t_*.glb')):
    kx,kz=map(int,fn.split('t_')[1][:-4].split('_'))
    o=leer(fn)
    for nm,(pos,col) in o.items():
        if not nm.startswith('Planos'): continue
        for i in range(0,len(pos)-2,3):
            tri=pos[i:i+3]; c=[int(v) for v in col[i][:3]]
            if c[2]>c[0]+20 or sum(c)>330: continue       # agua o paseos claros
            pts=[((kx*T+T/2+v[0])/R,(kz*T+T/2+v[2])/R) for v in tri]
            d.polygon(pts,fill=255)
            for (px,pz),v in zip(pts,tri):
                ix,iz=int(px),int(pz)
                if 0<=ix<G and 0<=iz<G: ys[iz,ix]=v[1]
m=np.array(mask)>0
# borde: calle con algun vecino que no es calle a 3 celdas (6 m)
e=np.zeros_like(m)
for dx,dz in ((3,0),(-3,0),(0,3),(0,-3)):
    e|= m & ~np.roll(np.roll(m,dx,1),dz,0)
# rellenar alturas desde el vecino mas cercano con dato (rapido: dilatacion repetida)
for _ in range(12):
    nan=np.isnan(ys)&m
    if not nan.any(): break
    for dx,dz in ((1,0),(-1,0),(0,1),(0,-1)):
        sh=np.roll(np.roll(ys,dx,1),dz,0); ys=np.where(np.isnan(ys)&~np.isnan(sh),sh,ys)
zs,xs=np.nonzero(e)
rng=np.random.default_rng(7); idx=rng.permutation(len(xs))
sep=38.0; ocupado={}; out={}; n=0
for k in idx:
    x=xs[k]*R+R/2-L/2; z=zs[k]*R+R/2-L/2; y=ys[zs[k],xs[k]]
    if np.isnan(y): continue
    cx,cz=int(x//sep),int(z//sep); ok=True
    for ax in (-1,0,1):
        for az in (-1,0,1):
            for (qx,qz) in ocupado.get((cx+ax,cz+az),()):
                if (qx-x)**2+(qz-z)**2<sep*sep: ok=False;break
            if not ok:break
        if not ok:break
    if not ok: continue
    ocupado.setdefault((cx,cz),[]).append((x,z))
    tx=int((x+L/2)//T); tz=int((z+L/2)//T)
    out.setdefault(f'{tx}_{tz}',[]).append([round(float(x-(tx*T-L/2+T/2)),1),round(float(y),2),round(float(z-(tz*T-L/2+T/2)),1)])
    n+=1
json.dump(out,open('assets/caracas/farolas.json','w'),separators=(',',':'))
print('farolas',n,'zonas',len(out))

# ---- puntos de calle alrededor de cada zona de capitulo (coordenadas relativas al punto de inicio)
ZONAS={'barrio':(-1628.0,109.96,-357.0),'avenida':(-200.0,61.96,-40.0),'miraflores':(-425.0,49.5,175.0)}
sal={}
for nom,(cx,gy,cz) in ZONAS.items():
    pts=[]
    for rad in (110,170,260):
        pts=[]
        x0=int((cx-rad+L/2)/R);x1=int((cx+rad+L/2)/R);z0=int((cz-rad+L/2)/R);z1=int((cz+rad+L/2)/R)
        for iz in range(max(z0,0),min(z1,G-1),3):
            for ix in range(max(x0,0),min(x1,G-1),3):
                if not m[iz,ix] or np.isnan(ys[iz,ix]): continue
                x=ix*R+R/2-L/2-cx; z=iz*R+R/2-L/2-cz
                if x*x+z*z>rad*rad: continue
                pts.append([round(float(x),1),round(float(ys[iz,ix]-gy),2),round(float(z),1)])
        if len(pts)>=60: break
    sal[nom]=pts; print(nom,len(pts))
json.dump(sal,open('assets/caracas/calles_zonas.json','w'),separators=(',',':'))
