import numpy as np
from pathlib import Path
from PIL import Image
dest=Path(__file__).resolve().parents[1]/'GodotKit/Roadside/Maps'
palette=['1c252b','c7bfa7','207b78','d74529','155543','f5ae31','86302c','6f432a','214f71','479986','ebbf66','3d2929','b51e37','129588','134978','ce4731']
rgb=np.empty((1024,1024,3))
relief=np.zeros((1024,1024))
rng=np.random.default_rng(48)
y,x=np.mgrid[0:256,0:256]/256
def col(hexcode):return tuple(bytes.fromhex(hexcode))
for i,hexcode in enumerate(palette):
    c=np.full((256,256,3),col(hexcode),float)
    grain=rng.normal(size=x.shape)
    weave=np.sin(x*128*np.pi)*np.cos(y*128*np.pi)
    h=grain*.022+weave*.026
    if i==7:
        lines=np.sin(145*y+np.sin(8*x+53*y))
        c+=lines[:,:,None]*7;h+=lines*.12
    if i==0:
        h+=np.sin((x+abs(y-.5)*.62)*np.pi*44)*.16
    if i>=12:
        def ink(mask,color):
            c[mask]=col(color);h[mask]+=.32
        band=np.minimum(y,1-y)
        ink(band<.153,'0a423f')
        ink((band<.035)|(abs(band-.154)<.009),'f7c652')
        ink(abs(band-.053)<.007,'fff4c5')
        ink(abs(band-.104)+.044*abs(np.sin(x*12*np.pi))<.043,'ec6640')
        for j in range(3):
            u=x-(j+.5)/3;v=y-.5
            r=np.hypot(u,v*.67)
            a=np.arctan2(v*.67,u)
            ink(r<.119+.029*np.cos(a*8),'ffd375')
            ink(r<.101+.029*np.cos(a*8),'124f51')
            ink(r<.076+.024*np.cos(a*8),'f96742')
            ink(r<.044,'ffdd70')
            ink(r<.022,'352138')
        h+=weave*.04
    sy=slice(256*(i//4),256*(i//4+1));sx=slice(256*(i%4),256*(i%4+1))
    rgb[sy,sx]=c+(grain*3+weave*3+5*np.sin(5*x+4*y))[:,:,None]
    relief[sy,sx]=h
dy,dx=np.gradient(relief)
n=np.stack((-dx,dy,np.ones_like(dx)),axis=2)
n/=np.linalg.norm(n,axis=2,keepdims=True)
for key,arr in [('RickshawPaint',rgb),('RickshawNormal',127.5*(1+n))]:
    Image.fromarray(np.clip(arr,0,255).astype('uint8')).save(dest/(key+'.png'))
