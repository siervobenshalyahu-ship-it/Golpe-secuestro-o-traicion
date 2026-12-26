import json,struct,glob,numpy as np
from PIL import Image,ImageDraw
T=250.0;N=16;L=4000.0;PX=2048;K=PX/L
def leer(p):
    f=open(p,'rb').read()
    cl=struct.unpack('<I',f[12:16])[0]; j=json.loads(f[20:20+cl]); bl=struct.unpack('<I',f[20+cl:24+cl])[0]; b=f[28+cl:28+cl+bl]
    out={}
    for n in j['nodes']:
        if 'mesh' not in n: continue
        for pr in j['meshes'][n['mesh']]['primitives']:
            a=j['accessors'][pr['attributes']['POSITION']];bv=j['bufferViews'][a['bufferView']]
            pos=np.frombuffer(b,np.float32,count=a['count']*3,offset=bv.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
            col=None
            if 'COLOR_0' in pr['attributes']:
                c=j['accessors'][pr['attributes']['COLOR_0']];cv=j['bufferViews'][c['bufferView']]
                nc=4 if c['type']=='VEC4' else 3
                col=np.frombuffer(b,np.uint8,count=c['count']*nc,offset=cv.get('byteOffset',0)+c.get('byteOffset',0)).reshape(-1,nc)
            out[n['name']]=(pos,col)
    return out
img=Image.new('RGB',(PX,PX),(32,36,30)); d=ImageDraw.Draw(img)
def P(x,z,kx,kz): return ((kx*T+T/2+x)*K,(kz*T+T/2+z)*K)
for cap in ('Terreno','Edificios','Planos'):
    for fn in sorted(glob.glob('assets/caracas/t_*.glb')):
        kx,kz=map(int,fn.split('t_')[1][:-4].split('_'))
        o=leer(fn)
        for nm,(pos,col) in o.items():
            if not nm.startswith(cap): continue
            for i in range(0,len(pos)-2,3):
                tri=pos[i:i+3]
                if cap=='Terreno':
                    if tri[:,1].mean()>0: pass
                    continue
                c=tuple(int(v) for v in (col[i][:3] if col is not None else (120,120,120)))
                if cap=='Edificios':
                    if abs(tri[0,1]-tri[1,1])>0.1 or abs(tri[1,1]-tri[2,1])>0.1: continue
                    if tri[:,1].mean()<5: continue
                    fill=(92,86,80)
                else:
                    if c[2]>c[0]+20: fill=(60,110,170)
                    elif sum(c)>330: fill=(205,205,195)
                    else: fill=(150,150,145)
                d.polygon([P(v[0],v[2],kx,kz) for v in tri],fill=fill)
img.save('assets/caracas/minimapa.png'); print('ok')
