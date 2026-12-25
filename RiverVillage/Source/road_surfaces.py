"""Procedural tile data in metres. Tangent normals use +Y up."""
from pathlib import Path
import numpy as np
from PIL import Image
folder=Path(__file__).resolve().parents[1]/'GodotKit/Roads/Maps'
folder.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(317)
N=1024
v,u=np.mgrid[0:N,0:N].astype('f')/N
x=u*4
y=(.5-v)*4
def noise(w,h=None):
    h=h or w
    a=rng.standard_normal((h,w)).astype('f')
    p,q=u*w,v*h
    i,j=p.astype(int),q.astype(int)
    s,t=p-i,q-j
    s=s*s*(3-2*s)
    t=t*t*(3-2*t)
    return (a[j,i]*(1-s)+a[j,(i+1)%w]*s)*(1-t)+(a[(j+1)%h,i]*(1-s)+a[(j+1)%h,(i+1)%w]*s)*t
def sat(a):return np.clip(a,0,1)
def save(key,c,h,r):
    dx=np.roll(h,1,1)-np.roll(h,-1,1)
    dy=np.roll(h,-1,0)-np.roll(h,1,0)
    norm=np.stack((dx,dy,np.full_like(h,8/N)),2)
    norm/=np.linalg.norm(norm,axis=2,keepdims=True)
    for kind,p in [('Albedo',c),('Normal',127.5*(1+norm)),('Roughness',r*255)]:
        Image.fromarray(np.clip(p,0,255).astype('uint8')).save(folder/(key+kind+'.png'))
def blend(a,b,t):return a+(np.array(b)-a)*t[:,:,None]
a,b,c,d,e,f=[noise(k) for k in (5,12,31,87,225,701)]
stones=sat((e+.27*f-1.45)*2.6)
grit=.0021*d+.0015*e+.0011*f+.004*stones
grain=5*a+5*b+4*c+4*d+4*e+6*f+22*stones
base=np.array([150,108,72])+grain[:,:,None]
earth=blend(base,[82,79,40],sat(.32+.32*a+.14*b+.1*c)*.74)
save('Yard',earth,.005*c+grit,.89+.04*d)
mud=blend(base,[83,53,36],sat(.62+.14*b+.09*c))
save('Silt',mud,.003*c+grit*.66,.45+.12*b+.07*e)
flow=noise(4,95)
save('Water',np.array([84,72,48])+(a*3+b*2)[:,:,None],.00085*flow+.00023*c,.13+.025*d)
for key,wet in [('Packed',False),('Monsoon',True),('Plain',False),('Fade',False)]:
    rng=np.random.default_rng(142)
    col=base+np.array([19,18,11])
    height=.003*c+grit
    rough=.88+.035*d
    edge=sat((abs(y)-1.26+.06*b+.04*d)*1.55)
    col=blend(col,earth,edge)
    no_track=col.copy()
    if key!='Plain':
        for side in [-1,1]:
            drift=.057*np.sin(x*np.pi/2)+.031*np.sin(x*np.pi)
            dist=y-side*.74-drift+.008*d+.005*e
            wheel=np.exp(-(dist/.215)**2)
            line=np.exp(-(dist/.113)**4)
            rib=sat((np.cos(2*np.pi*(x*6.5-abs(dist)*4+.044*e))-.05)*2.1)*line
            rib*=sat(.64+.32*b+.18*d)
            thin=noise(9,210)
            height=height*(1-.53*wheel)-.006*line-.006* rib+.00097*thin*wheel
            col=blend(col,[92,59,39] if wet else [131,88,54],.51*wheel)
            col+=((thin*4-3+2*e)*wheel-rib*25+9*np.exp(-((abs(dist)-.235)/.052)**2))[:,:,None]
            rough-=wheel*.15+rib*.11
        if wet:
            amount=sat((1-((x-1.93)/1.61)**2-((y+.74)/.64)**2+.09*c+.06*d)*1.65)
            amount*=sat(np.minimum(x,4-x)*3)
            col=blend(col,mud,amount)
            rough=rough*(1-amount)+amount*(.33+.07*b)
    if key=='Fade':
        t=u*u*(3-2*u)
        col=blend(col,no_track,t)
        height=height*(1-t)+(.003*c+grit)*t
        rough=rough*(1-t)+(.88+.035*d)*t
    save(key,col,height,rough)
