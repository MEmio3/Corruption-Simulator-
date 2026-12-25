from pathlib import Path
import numpy as np
import csv,json
root=Path(__file__).resolve().parents[1]
kit=root/'GodotKit'
lane=(kit/'TeaLaneRoads.tscn').read_text()
rows=[]
for file in sorted((kit/'Vegetation').glob('*.gltf')):
    doc=json.loads(file.read_text())
    n=lane.count('name="'+file.stem+'_')
    tris=sum(doc['accessors'][p['indices']]['count']//3 for m in doc['meshes'] for p in m['primitives'])
    rows.append([file.stem,tris,n,tris*n])
with open(root/'QA'/'TreeCounts.csv','w',newline='') as f:
    csv.writer(f).writerows([['Species','Full detail triangles','Placements','Full detail total']]+rows)
print('Full detail trees',sum(r[-1] for r in rows if not r[0].startswith('Verge')))
geo={}
for file in sorted((kit/'Roads').glob('*.gltf')):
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
            assert np.all(abs(u[:,0]*v[:,1]-u[:,1]*v[:,0])>1e-12),file
            geo[file.stem]=read(a['POSITION'])
    print(file.stem,tris)
def section(key,x):
    pts=geo[key]
    strip=pts[np.isclose(pts[:,0],x),1:]
    return strip[np.argsort(strip[:,1])]
for a,b in [('Lane_Packed','Lane_Monsoon'),('Lane_Monsoon','Lane_Packed'),('Lane_Packed','Lane_Fade'),('Lane_Fade','Lane_Plain'),('Drain_Earth','Drain_Earth')]:
    assert np.allclose(section(a,2),section(b,-2),atol=.00001)
for a,b,z in [('Bend30','Lane_Packed',0),('Drain30_Inner','Drain_Earth',-2.45),('Drain30_Outer','Drain_Earth',2.45)]:
    start=section(a,0)
    end=section(b,-2)
    assert np.allclose(start,end+[0,24/np.pi+z],atol=.00001)
    pts=geo[a]
    last=pts[np.isclose(pts[:,0],pts[:,2]*np.tan(np.pi/6),atol=.00001)]
    last=last[np.argsort(last[:,2])]
    assert np.allclose(last[:,1],start[:,0],atol=.00001)
    assert np.allclose(np.hypot(last[:,0],last[:,2]),start[:,1],atol=.00001)
print('PASS | UV area, normals, tangents, straight and curved joins')
