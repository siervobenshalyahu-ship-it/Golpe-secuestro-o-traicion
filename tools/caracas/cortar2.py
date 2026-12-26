import json,struct,sys,os,numpy as np
from leer import cargar
SX=19997.2; SY=13331.5; G=66.7; N=16; L=4000.0; T=L/N
o,_=cargar()
def tris(name):
    p=o[name][0].astype(np.float64).reshape(-1,3,3)
    p[...,0]*=SX; p[...,2]*=SX; p[...,1]=p[...,1]*SY-G
    return p
def normal(p):
    n=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]); l=np.linalg.norm(n,axis=1,keepdims=True); l[l==0]=1; return n/l
def hexc(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float64)/255
# ---- relieve: malla regular del terreno en metros
_t=o['Terrain'][0].astype(np.float64).reshape(-1,3,3).copy()
_t[...,0]*=SX; _t[...,2]*=SX; _t[...,1]=_t[...,1]*SY-G
_nt=np.cross(_t[:,1]-_t[:,0],_t[:,2]-_t[:,0]); _nt/=np.maximum(np.linalg.norm(_nt,axis=1,keepdims=True),1e-9)
TERR=_t[_nt[:,1]>0.5]; TERR_N=_nt[_nt[:,1]>0.5]
_v=TERR.reshape(-1,3); _q=np.unique(np.round(_v,3),axis=0)
XS=np.unique(np.round(_q[:,0],2)); ZS=np.unique(np.round(_q[:,2],2))
HH=np.full((len(XS),len(ZS)),np.nan)
HH[np.searchsorted(XS,np.round(_q[:,0],2)),np.searchsorted(ZS,np.round(_q[:,2],2))]=_q[:,1]
# diagonal de cada celda (A: (0,0)-(1,1))
DIAG=np.zeros((len(XS)-1,len(ZS)-1),bool)
_ix=np.searchsorted(XS,np.round(TERR[...,0],2)); _iz=np.searchsorted(ZS,np.round(TERR[...,2],2))
_ci=_ix.min(1); _ck=_iz.min(1)
for t in range(len(TERR)):
    d=set(zip(_ix[t]-_ci[t],_iz[t]-_ck[t]))
    if (0,0) in d and (1,1) in d and 0<=_ci[t]<DIAG.shape[0] and 0<=_ck[t]<DIAG.shape[1]: DIAG[_ci[t],_ck[t]]=True
def alt(x,z):
    i=np.clip(np.searchsorted(XS,x)-1,0,len(XS)-2); k=np.clip(np.searchsorted(ZS,z)-1,0,len(ZS)-2)
    fx=np.clip((x-XS[i])/(XS[i+1]-XS[i]),0,1); fz=np.clip((z-ZS[k])/(ZS[k+1]-ZS[k]),0,1)
    h00=HH[i,k];h10=HH[i+1,k];h01=HH[i,k+1];h11=HH[i+1,k+1]; A=DIAG[i,k]
    a1=h00+(h10-h00)*fx+(h11-h10)*fz   # tri (0,0),(1,0),(1,1)  si fx>=fz
    a2=h00+(h11-h01)*fx+(h01-h00)*fz   # tri (0,0),(0,1),(1,1)
    r1=np.where(fx>=fz,a1,a2)
    b1=h00+(h10-h00)*fx+(h01-h00)*fz   # tri (0,0),(1,0),(0,1) si fx+fz<=1
    b2=h11+(h01-h11)*(1-fx)+(h10-h11)*(1-fz)
    r2=np.where(fx+fz<=1,b1,b2)
    return np.where(A,r1,r2)
def partir(p,maxl=26.0,veces=4):
    for _ in range(veces):
        e=np.stack([np.linalg.norm(p[:,1]-p[:,0],axis=1),np.linalg.norm(p[:,2]-p[:,1],axis=1),np.linalg.norm(p[:,0]-p[:,2],axis=1)],1)
        m=e.max(1)>maxl
        if not m.any(): break
        q=p[m]; ee=e[m]; w=ee.argmax(1); n=len(q); r=np.arange(n)
        a=q[r,w]; b=q[r,(w+1)%3]; c=q[r,(w+2)%3]; mid=(a+b)/2
        t1=np.stack([a,mid,c],1); t2=np.stack([mid,b,c],1)
        p=np.concatenate([p[~m],t1,t2])
    return p
def plano(name,off,col):
    p=tris(name); n=normal(p); p=p[n[:,1]>0.5].copy()
    if len(p)==0: return np.zeros((0,3,3)),np.zeros((0,3,3)),np.zeros((0,3,3))
    p=partir(p)
    p[...,1]=alt(p[...,0],p[...,2])+off
    c=np.tile(col,(len(p),3,1))
    return p,np.tile([0,1,0],(len(p),3,1)).astype(np.float64),c
def volumen(name,col_fn):
    p=tris(name); n=normal(p); k=n[:,1]>-0.5; p=p[k]; n=n[k]
    return p,np.repeat(n[:,None,:],3,1),col_fn(p,n)
def hashc(p,celda):
    cx=np.floor(p[:,:,0].mean(1)/celda).astype(np.int64); cz=np.floor(p[:,:,2].mean(1)/celda).astype(np.int64)
    h=(cx*73856093 ^ cz*19349663) & 0xffff; return (h/65535.0)
def col_edif(p,n):
    h=hashc(p,11.0); ah=p[:,:,1].max(1)-alt(p[:,:,0].mean(1),p[:,:,2].mean(1))
    base=np.array([[.80,.52,.40],[.88,.72,.45],[.92,.86,.70],[.86,.62,.62],[.62,.78,.66],[.60,.74,.88],
                   [.62,.62,.62],[.93,.93,.90],[.68,.38,.30],[.94,.82,.40],[.40,.55,.78],[.78,.70,.58]])
    c=base[(h*12).astype(int)%12]*(0.85+0.25*((h*37)%1))[:,None]
    alta=ah>45; c[alta]=np.array([.45,.58,.72])*(0.85+0.3*((h[alta]*13)%1))[:,None]
    techo=n[:,1]>0.5; c[techo]=c[techo]*0.55+np.array([.12,.12,.12])
    return np.repeat(c[:,None,:],3,1)
def col_arb(p,n):
    h=hashc(p,5.0); c=np.array([.12,.33,.10])*(0.7+0.6*h)[:,None]+np.array([0.0,0.03,0.0])
    return np.repeat(c[:,None,:],3,1)
def col_fijo(h): 
    c=hexc(h); return lambda p,n:np.tile(c,(len(p),3,1))
planos=[]  # (y, nombre, color)
capas_planas=[('Paved areas',.25,'7d7d78'),('Sand and beaches',.27,'d8cf92'),('Sports fields',.3,'4f9a4a'),('Running tracks',.32,'a8553a'),('Sports courts',.33,'3c62a0'),
  ('Airports',.35,'585a5e'),('Trails',.38,'8a6a45'),('Roads',.45,'3d3f45'),('Rail',.5,'1e1e20'),('Water',.55,'3f86d0'),('Swimming pools',.6,'5cc0f0')]
P=[plano(n,y,hexc(c)) for n,y,c in capas_planas]
V_ed=[volumen('Buildings',col_edif)]
for nm in ('Monuments','Tanks and chimneys','Substations','Cable cars','Power lines'):
    V_ed.append(volumen(nm,col_fijo('9a9a96')))
V_ar=[volumen('Trees',col_arb)]
def unir(lista):
    if not lista: return None
    return tuple(np.concatenate([l[i] for l in lista]) for i in range(3))
PL=unir(P); ED=unir(V_ed); AR=unir(V_ar)
# Menos arboles (mitad): se descartan las celdas de 8 m pares
_c=AR[0].mean(1); _cx=np.floor(_c[:,0]/8).astype(np.int64); _cz=np.floor(_c[:,2]/8).astype(np.int64)
_k=((_cx*73856093)^(_cz*19349663))%2==0
print([a.shape for a in AR]); AR=tuple(a[_k] for a in AR)
def col_terr():
    ny=TERR_N[:,1]; roca=np.array([.46,.39,.31]); pasto=np.array([.33,.39,.25]); k=np.clip((0.86-ny)/0.2,0,1)[:,None]
    c=pasto*(1-k)+roca*k; return np.repeat(c[:,None,:],3,1)
TE=(TERR,np.repeat(TERR_N[:,None,:],3,1),col_terr())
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
import shutil; shutil.rmtree('tiles',ignore_errors=True); os.makedirs('tiles',exist_ok=True)
ixt,izt=idx(TE[0]); ixp,izp=idx(PL[0]); ixe,ize=idx(ED[0]); ixa,iza=idx(AR[0])
tot=0; info={}
for ix in range(N):
    for iz in range(N):
        cx=-L/2+(ix+.5)*T; cz=-L/2+(iz+.5)*T; centro=np.array([cx,0,cz])
        ms=[]
        sp=(ixp==ix)&(izp==iz); se=(ixe==ix)&(ize==iz); sa=(ixa==ix)&(iza==iz)
        st=(ixt==ix)&(izt==iz)
        ms.append(('Terreno',TE[0][st],TE[1][st],TE[2][st]))
        pos=PL[0][sp]; nrm=PL[1][sp]; col=PL[2][sp]
        ms.append(('Planos',pos,nrm,col))
        if se.any(): ms.append(('Edificios',ED[0][se],ED[1][se],ED[2][se]))
        if sa.any(): ms.append(('Arboles',AR[0][sa],AR[1][sa],AR[2][sa]))
        ms=[m for m in ms if len(m[1])>0]
        if not ms: continue
        glb(f'tiles/t_{ix}_{iz}.glb',ms,centro)
        tot+=os.path.getsize(f'tiles/t_{ix}_{iz}.glb')
print('MB',tot/1e6, 'tris edificios',len(ED[0]),'planos',len(PL[0]),'arboles',len(AR[0]))
