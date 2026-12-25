from pathlib import Path
import json,struct,shutil
root=Path(__file__).resolve().parents[1]
target=root/'GodotKit'
target.mkdir(exist_ok=True)
shutil.copytree(root/'Textures',target/'Textures',dirs_exist_ok=True)
for src in sorted(root.glob('*/*.glb')):
    if src.parent.name not in ('Buildings','Parts'):continue
    folder=target/src.parent.name
    folder.mkdir(exist_ok=True)
    data=src.read_bytes()
    size=struct.unpack_from('<I',data,12)[0]
    doc=json.loads(data[20:20+size])
    buf=data[28+size:]
    views=doc['bufferViews']
    image_views=set()
    for im in doc.get('images',[]):
        image_views.add(im.pop('bufferView'))
        name=im['name'].split('.')[0]+'.png'
        assert (target/'Textures'/name).is_file(),name
        im['uri']='../Textures/'+name
    binary=bytearray()
    remap={}
    kept=[]
    for i,v in enumerate(views):
        if i in image_views:continue
        remap[i]=len(kept)
        offset=v.get('byteOffset',0)
        v['byteOffset']=len(binary)
        binary.extend(buf[offset:offset+v['byteLength']])
        binary.extend(bytes(-len(binary)%4))
        kept.append(v)
    doc['bufferViews']=kept
    for a in doc['accessors']:
        a['bufferView']=remap[a['bufferView']]
    doc['buffers']=[dict(byteLength=len(binary),uri=src.stem+'.bin')]
    (folder/(src.stem+'.bin')).write_bytes(binary)
    (folder/(src.stem+'.gltf')).write_text(json.dumps(doc,separators=(',',':')))
print(sum(p.stat().st_size for p in target.rglob('*') if p.is_file()),'bytes')
