from pathlib import Path
import numpy as np
import csv,json
root=Path(__file__).resolve().parents[1]
kit=root/'GodotKit'
geo={}
for file in sorted((kit/'Roadside').glob('*.gltf')):
    doc=json.loads(file.read_text())
    data=file.with_suffix('.bin').read_bytes()
    def read(i):
        a=doc['accessors'][i]
        v=doc['bufferViews'][a['bufferView']]
        cols={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1}[a['type']]
        return np.frombuffer(data,{5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],a['count']*cols,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,cols)
    tris=0
    for mesh in doc['meshes']:
        for p in mesh['primitives']:
            a=p['attributes']
            idx=read(p['indices']).reshape(-1,3)
            tris+=len(idx)
            uv=read(a['TEXCOORD_0'])[idx]
            n=read(a['NORMAL'])
            t=read(a['TANGENT'])
            assert np.allclose(np.linalg.norm(n,axis=1),1,atol=1e-4)
            assert np.isfinite(t).all() and np.isfinite(uv).all()
            assert np.allclose(np.linalg.norm(t[:,:3],axis=1),1,atol=.001)
            u=uv[:,1]-uv[:,0];v=uv[:,2]-uv[:,0]
            bad=np.sum(abs(u[:,0]*v[:,1]-u[:,1]*v[:,0])<=1e-12)
            if bad:print('UV issues',file.stem,bad)
            geo[file.stem]=read(a['POSITION'])
    print(file.stem,tris)
