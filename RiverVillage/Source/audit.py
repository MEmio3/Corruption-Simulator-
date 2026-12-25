from pathlib import Path
import struct,json,numpy as np,csv
root=Path(__file__).resolve().parents[1]
rows=[]
for path in sorted(root.glob('*/*.glb')):
    if path.parent.name not in ('Buildings','Parts'):continue
    raw=path.read_bytes()
    magic,ver,size,n=struct.unpack_from('<4sIII',raw)
    assert magic==b'glTF' and ver==2 and size==len(raw)
    j=json.loads(raw[20:20+n])
    def get(i):
        a=j['accessors'][i]
        v=j['bufferViews'][a['bufferView']]
        width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        return np.frombuffer(raw,{5123:'<u2',5125:'<u4',5126:'<f4',5121:'u1'}[a['componentType']],a['count']*width,28+n+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,width)
    counts=[]
    bad=0
    for mesh in j['meshes']:
        count=0
        for p in mesh['primitives']:
            a=p['attributes']
            normal=get(a['NORMAL'])
            tangent=get(a['TANGENT'])
            uv=get(a['TEXCOORD_0'])
            assert np.isfinite(uv).all() and np.isfinite(tangent).all()
            assert np.allclose(np.linalg.norm(normal,axis=1),1,atol=.001)
            idx=get(p['indices']).reshape(-1,3)
            tri=uv[idx]
            u=tri[:,1]-tri[:,0];v=tri[:,2]-tri[:,0]
            bad+=np.count_nonzero(abs(u[:,0]*v[:,1]-u[:,1]*v[:,0])<1e-12)
            count+=len(idx)
        counts.append(count)
    total=sum(counts[o['mesh']] for o in j['nodes'] if 'mesh' in o and not o['name'].endswith('-colonly'))
    anim=len(j.get('animations',[]))
    assert all('uri' not in i for i in j.get('images',[]))
    if path.parent.name=='Buildings':
        assert any(o['name'].endswith('-colonly') for o in j['nodes'])
        assert anim>0
        print(path.stem,total,anim,bad)
    if bad:print('CHECK UV',path.stem,bad)
    rows.append([path.parent.name,path.stem,total,anim,bad,len(j['materials']),len(raw)])
with open(root/'Inventory.csv','w',newline='') as f:
    csv.writer(f).writerows([['Folder','Asset','Visible triangles','Clips','Degenerate UV triangles (unique meshes)','Materials','Bytes']]+rows)
print('Audited',len(rows))
