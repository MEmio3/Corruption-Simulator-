from pathlib import Path
import numpy as np
from PIL import Image
path=Path(__file__).resolve().parents[1]/'Textures'
rng=np.random.default_rng(370)
N=1024
y,x=np.mgrid[0:N,0:N]/N

def noise(w,h):
    a=rng.normal(size=(h,w))
    u,v=x*w,y*h
    i,j=u.astype(int),v.astype(int)
    s,t=u-i,v-j
    s=s*s*(3-2*s)
    t=t*t*(3-2*t)
    return ((1-s)*a[j,i]+s*a[j,(i+1)%w])*(1-t)+((1-s)*a[(j+1)%h,i]+s*a[(j+1)%h,(i+1)%w])*t

def save(name,value,height,power):
    dx=np.roll(height,1,1)-np.roll(height,-1,1)
    dy=np.roll(height,-1,0)-np.roll(height,1,0)
    normal=np.stack([dx*power,dy*power,np.ones_like(dx)],2)
    normal/=np.linalg.norm(normal,axis=2,keepdims=True)
    for kind,data in [('Color',value),('Normal',127.5+127.5*normal)]:
        Image.fromarray(np.clip(data,0,255).astype('uint8')).save(path/(name+kind+'.png'))

broad=noise(6,6)
mid=noise(36,36)
fine=noise(236,236)
grain=noise(768,768)
pits=np.clip((-fine-1.1)*1.6,0,1)
save('Lime',229+7*broad+4*mid+3*fine-18*pits,mid*.3+fine*.18+grain*.07-pits,.63)
wave=np.sin(2*np.pi*(y*64+noise(5,12)*.56+noise(12,30)*.15))
wood=noise(10,160)+.54*wave+.4*noise(32,450)
save('Wood',211+13*wood+10*broad+4*grain,wood+.15*grain,.18)
wear=np.clip((noise(12,6)+fine*.24-1.2)*2,0,1)
save('Tin',223+7*noise(75,4)+4*mid-42*wear+3*grain,wear+.1*fine+.05*grain,.35)
weave=np.sin(x*2*np.pi*160)+np.sin(y*2*np.pi*160)
save('Canvas',233+5*broad+4*weave+3*fine,weave,.09)
u=x*8+(np.floor(y*20)%2)*.5
v=y*20
gap=np.minimum(np.abs(u-np.round(u))*2.5,np.abs(v-np.round(v)))
face=np.clip((gap+.008*fine-.038)*18,0,1)
tile=rng.uniform(.78,1.1,(20,8))[v.astype(int),u.astype(int)%8]
brick=np.array([182,92,58])*tile[:,:,None]
save('Brick',brick*face[:,:,None]+np.array([166,143,118])*(1-face[:,:,None])+(fine*5+grain*4)[:,:,None],face+.025*fine,2)
