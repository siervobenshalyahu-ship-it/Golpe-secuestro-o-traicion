import json,struct,sys,os,numpy as np
from leer import cargar
SX=19997.2; SY=13331.5; G=66.7; N=8; L=4000.0; T=L/N
o,_=cargar()
def tris(name):
    p=o[name][0].astype(np.float64).reshape(-1,3,3)
    p[...,0]*=SX; p[...,2]*=SX; p[...,1]=p[...,1]*SY-G
    return p
def normal(p):
    n=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]); l=np.linalg.norm(n,axis=1,keepdims=True); l[l==0]=1; return n/l
def hexc(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float64)/255
def plano(name,y,col,jit=0.0):
    p=tris(name); n=normal(p); p=p[n[:,1]>0.5].copy(); p[...,1]=y
    c=np.tile(col,(len(p),3,1)); 
    return p,np.tile([0,1,0],(len(p),3,1)).astype(np.float64),c
def volumen(name,col_fn):
    p=tris(name); n=normal(p); k=n[:,1]>-0.5; p=p[k]; n=n[k]; p[...,1]=np.maximum(p[...,1],0)
    return p,np.repeat(n[:,None,:],3,1),col_fn(p,n)
def hashc(p,celda):
    cx=np.floor(p[:,:,0].mean(1)/celda).astype(np.int64); cz=np.floor(p[:,:,2].mean(1)/celda).astype(np.int64)
    h=(cx*73856093 ^ cz*19349663) & 0xffff; return (h/65535.0)
def col_edif(p,n):
    h=hashc(p,9.0); alt=p[:,:,1].max(1)
    base=np.array([[.78,.74,.66],[.70,.68,.64],[.82,.80,.76],[.66,.60,.55],[.72,.76,.78],[.85,.78,.66]])
    c=base[(h*6).astype(int)%6]*(0.88+0.2*((h*37)%1))[:,None]
    alta=alt>45; c[alta]=np.array([.55,.65,.74])*(0.9+0.2*((h[alta]*13)%1))[:,None]
    techo=n[:,1]>0.5; c[techo]*=0.68
    return np.repeat(c[:,None,:],3,1)
def col_arb(p,n):
    h=hashc(p,5.0); c=np.array([.12,.33,.10])*(0.7+0.6*h)[:,None]+np.array([0.0,0.03,0.0])
    return np.repeat(c[:,None,:],3,1)
def col_fijo(h): 
    c=hexc(h); return lambda p,n:np.tile(c,(len(p),3,1))
planos=[]  # (y, nombre, color)
capas_planas=[('Paved areas',.03,'7d7d78'),('Sand and beaches',.032,'d8cf92'),('Sports fields',.035,'4f9a4a'),('Running tracks',.037,'a8553a'),('Sports courts',.038,'3c62a0'),
  ('Airports',.04,'585a5e'),('Trails',.045,'8a6a45'),('Roads',.06,'3d3f45'),('Rail',.065,'1e1e20'),('Water',.05,'3f86d0'),('Swimming pools',.07,'5cc0f0')]
P=[plano(n,y,hexc(c)) for n,y,c in capas_planas]
V_ed=[volumen('Buildings',col_edif)]
for nm in ('Monuments','Tanks and chimneys','Substations','Cable cars','Power lines'):
    V_ed.append(volumen(nm,col_fijo('9a9a96')))
V_ar=[volumen('Trees',col_arb)]
def unir(lista):
    if not lista: return None
    return tuple(np.concatenate([l[i] for l in lista]) for i in range(3))
PL=unir(P); ED=unir(V_ed); AR=unir(V_ar)
# suelo: un cuadrado por zona
def idx(p): 
    c=p.mean(1); ix=np.clip(((c[:,0]+L/2)//T).astype(int),0,N-1); iz=np.clip(((c[:,2]+L/2)//T).astype(int),0,N-1); return ix,iz
def glb(ruta,mallas,centro):
    # mallas: lista (nombre,pos,nrm,col)
    buf=bytearray(); bvs=[]; acc=[]; meshes=[]; nodes=[]
    for nom,pos,nrm,col in mallas:
        pos=(pos.reshape(-1,3)-centro).astype(np.float32); nrm=nrm.reshape(-1,3).astype(np.float32)
        col=np.concatenate([col.reshape(-1,3),np.ones((len(pos),1))],1); col=(np.clip(col,0,1)*255).astype(np.uint8)
        att={}
        for key,arr,ct,ty,norm in (('POSITION',pos,5126,'VEC3',False),('NORMAL',nrm,5126,'VEC3',False),('COLOR_0',col,5121,'VEC4',True)):
            while len(buf)%4: buf.append(0)
            off=len(buf); buf+=arr.tobytes(); bvs.append({'buffer':0,'byteOffset':off,'byteLength':arr.nbytes,'target':34962})
            a={'bufferView':len(bvs)-1,'componentType':ct,'count':len(pos),'type':ty}
            if norm: a['normalized']=True
            if key=='POSITION': a['min']=pos.min(0).tolist(); a['max']=pos.max(0).tolist()
            acc.append(a); att[key]=len(acc)-1
        meshes.append({'name':nom,'primitives':[{'attributes':att,'mode':4}]}); nodes.append({'name':nom,'mesh':len(meshes)-1})
    j={'asset':{'version':'2.0','generator':'caracas-tiles'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':meshes,'accessors':acc,'bufferViews':bvs,'buffers':[{'byteLength':len(buf)}]}
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*((4-len(js)%4)%4)
    while len(buf)%4: buf.append(0)
    out=struct.pack('<III',0x46546C67,2,12+8+len(js)+8+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf)
    open(ruta,'wb').write(out)
os.makedirs('tiles',exist_ok=True)
ixp,izp=idx(PL[0]); ixe,ize=idx(ED[0]); ixa,iza=idx(AR[0])
cs=hexc('55603f')
tot=0; info={}
for ix in range(N):
    for iz in range(N):
        cx=-L/2+(ix+.5)*T; cz=-L/2+(iz+.5)*T; centro=np.array([cx,0,cz])
        ms=[]
        sp=(ixp==ix)&(izp==iz); se=(ixe==ix)&(ize==iz); sa=(ixa==ix)&(iza==iz)
        h=T/2; gq=np.array([[[cx-h,0,cz-h],[cx-h,0,cz+h],[cx+h,0,cz-h]],[[cx+h,0,cz-h],[cx-h,0,cz+h],[cx+h,0,cz+h]]],np.float64)
        pos=np.concatenate([gq,PL[0][sp]]); nrm=np.concatenate([np.tile([0,1,0],(2,3,1)),PL[1][sp]]).astype(np.float64); col=np.concatenate([np.tile(cs,(2,3,1)),PL[2][sp]])
        ms.append(('Planos',pos,nrm,col))
        if se.any(): ms.append(('Edificios',ED[0][se],ED[1][se],ED[2][se]))
        if sa.any(): ms.append(('Arboles',AR[0][sa],AR[1][sa],AR[2][sa]))
        glb(f'tiles/t_{ix}_{iz}.glb',ms,centro)
        tot+=os.path.getsize(f'tiles/t_{ix}_{iz}.glb')
print('MB',tot/1e6, 'tris edificios',len(ED[0]),'planos',len(PL[0]),'arboles',len(AR[0]))
