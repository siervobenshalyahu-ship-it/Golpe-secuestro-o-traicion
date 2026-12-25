import json,struct,numpy as np
F="/mnt/user-data/attachments/c06c9a89-e77a-5056-b4eb-9aeb92a57944/027773f8-caracas-terraprinter.com_1.glb"
def cargar():
    f=open(F,'rb').read()
    cl,ct=struct.unpack('<II',f[12:20]); j=json.loads(f[20:20+cl])
    bl,bt=struct.unpack('<II',f[20+cl:28+cl]); b=f[28+cl:28+cl+bl]
    out={}
    for n in j['nodes']:
        if 'mesh' not in n: continue
        me=j['meshes'][n['mesh']]
        for p in me['primitives']:
            a=j['accessors'][p['attributes']['POSITION']]; bv=j['bufferViews'][a['bufferView']]
            pos=np.frombuffer(b,np.float32,count=a['count']*3,offset=bv.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
            out[n['name']]=(pos,j['materials'][p['material']])
    return out,j
if __name__=='__main__':
    o,j=cargar()
    for k,(p,m) in o.items(): print(k,len(p)//3,'tris', p.min(0).round(4),p.max(0).round(4))
    print([ (n.get('name'),n.get('translation'),n.get('scale')) for n in j['nodes']][:3], j['nodes'][-1])
