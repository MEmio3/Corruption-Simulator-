for wall in ['Honey','Lagoon','Rose','Sage','Chalk']:
    for style in ['Panel','Service','Window','Portal']:
        begin()
        if style=='Panel':
            box(wall,(0,0,1.5),(2,.14,3))
            box('Brick',(0,0,.155),(2,.155,.31))
        else:
            w=1.48 if style=='Portal' else (1.13 if style=='Window' else 1.56)
            top=2.36 if style=='Portal' else 2.23
            box(wall,(0,0,(top+3)/2),(2,.14,3-top))
            for s in [-1,1]:
                box(wall,(s*(2+w)/4,0,top/2),((2-w)/2,.14,top))
                box('Sal',(s*(w/2-.033),0,top/2),(.066,.19,top))
            box('Sal',(0,0,top),(w+.12,.19,.09))
            if style in ['Service','Window']:
                box(wall,(0,0,.49),(w,.14,.98))
                box('Brick',(0,0,.155),(2,.155,.31))
                box('Cane',(0,0,.98),(w+.16,.48 if style=='Service' else .28,.075))
        finish(style+'_'+wall,.008)
begin()
for i in range(7):
    box('Teal',(.1+i*.198,0,1.155),(.196,.055,2.31))
for h in [.24,2.06]:
    box('Sal',(.694,.046,h),(1.35,.04,.1))
for h in [.32,1.95]:
    box('Iron',(.135,-.036,h),(.27,.02,.062))
    rod('Iron',(0,-.035,h-.055),(0,-.035,h+.055),.022)
    for u in [.045,.215]:rod('Brass',(u,-.046,h),(u,-.06,h),.012)
rod('Brass',(1.23,-.025,1.07),(1.23,-.105,1.07),.034)
rod('Brass',(1.08,-.11,1.07),(1.26,-.11,1.07),.022)
finish('Door_HingeLeft')
begin()
box('Brick',(0,0,.08),(2,2,.16))
box('Dust',(0,0,.18),(2,2,.04))
finish('Floor_2m')
begin()
box('Dust',(0,0,.05),(1.96,.42,.1))
finish('Step')
begin()
box('Sal',(0,0,1.5),(.155,.18,3))
box('Bark',(0,0,.13),(.19,.21,.26))
box('Cane',(0,0,2.83),(.19,.21,.085))
finish('Pillar')
begin()
box('Sal',(0,0,0),(2,.16,.16))
finish('Tie')
begin()
beam('Sal',(0,0,0),(.54,0,.54),.095)
finish('Brace')
for depth in (4,6,8):
    begin()
    r=depth/2
    piece([(x,y,z) for x in [-.055,.055] for y,z in [(-r,0),(r,0),(0,r*.4)]],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)],'Sal')
    for s in [-1,1]:
        beam('Cane',(0,s*r,0),(0,0,r*.4),.095,.16)
    finish('Gable'+str(depth))
    begin()
    # Solid folded sheets with ridges running down the slope
    for i in range(40):
        x=-1+i*.05
        a=.021*(i%2)
        b=.021*((i+1)%2)
        section=[(x,a),(x+.05,b),(x+.05,b-.016),(x,a-.016)]
        piece([(u,y,z+.4*y) for y in [-r-.33,0] for u,z in section],[(0,1,2,3),(7,6,5,4)]+[(k,(k+1)%4,(k+1)%4+4,k+4) for k in range(4)],'Zinc')
    box('Bark',(0,-r-.32,-.4*(r+.32)-.074),(2,.09,.12))
    for x in [-.88,.88]:
        beam('Sal',(x,-r-.3,-.4*(r+.3)-.09),(x,0,-.09),.092)
    finish('Slope'+str(depth),0)
begin()
rod('Zinc',(-1,0,0),(1,0,0),.075)
finish('Ridge',0)
begin()
for i in range(6):
    x=(i-2.5)/3
    c='Milk' if i%2 else 'Chilli'
    box(c,(x,-.8,-.18),(1/3,1.64,.032),(.2213,0,0))
    box(c,(x,-1.60,-.43),(1/3,.034,.16))
    pts=[(x+.166*cos(k*pi/10),-.0,-.505-.107*sin(k*pi/10)) for k in range(11)]
    piece([(u,y,z) for y in [-1.616,-1.584] for u,_,z in pts],[tuple(range(11)),tuple(reversed(range(11,22)))]+[(k,(k+1)%11,11+(k+1)%11,k+11) for k in range(11)],c)
rod('Iron',(-1,-1.565,-.42),(1,-1.565,-.42),.034)
finish('Scallop',.002)
begin()
rod('Sal',(0,0,0),(0,0,2.47),.057)
for h in (.12,2.26,2.34):rod('Cane',(0,0,h),(0,0,h+.045),.068)
beam('Sal',(0,0,2.0),(0,.55,2.55),.067)
finish('CanopyPost')
def shell(width,depth,wall,front,back=(),awning=True):
    r=depth/2
    q=width/2
    for i in range(width//2):
        x=-q+1+2*i
        for j in range(depth//2):place('Floor_2m',x,-r+1+2*j)
        for side in [-1,1]:
            style=front[i] if side==-1 else ('Portal' if i in back else 'Panel')
            if style!='Open':place(style+'_'+wall,x,side*r,.2,0 if side==-1 else pi)
            if style in ['Portal','Open'] and not scene.name.startswith('H'):place('Step',x,side*(r+.21))
            if style=='Portal':
                door=place('Door_HingeLeft',x+.697*side,side*(r+.075),.215,0 if side==-1 else pi)
                door.keyframe_insert(data_path='rotation_euler',frame=1)
                door.rotation_euler.z-=pi/2
                door.keyframe_insert(data_path='rotation_euler',frame=22)
                door.rotation_euler.z+=pi/2
                door.animation_data.action.name='Open_'+('Front' if side==-1 else 'Rear')
                door['swing_degrees']=-90
                scene.frame_end=22
            place('Tie',x,side*r,3.193)
            place('Slope'+str(depth),x,0,3.31+r*.4,0 if side==-1 else pi)
        place('Ridge',x,0,3.31+r*.4)
        if awning:place('Scallop',x,-r,3.04)
    for s in [-1,1]:
        place('Gable'+str(depth),s*q,0,3.2)
        for j in range(depth//2):
            place('Panel_'+wall,s*q,-r+1+2*j,.2,s*pi/2)
        for j in range(1,depth//2):place('Pillar',s*q,-r+2*j,.2)
        for i in range(width//2+1):
            x=-q+2*i
            place('Pillar',x,s*r,.2)
            if s==-1 and awning and (i==0 or i==width//2 or (i%2==0 and front[i]!='Open' and front[i-1]!='Open')):
                place('CanopyPost',x,-r-1.56)
            if i<width//2 and s==-1 and front[i]=='Open':
                place('Brace',x,-r,2.57)
                place('Brace',x+2,-r,2.57,pi)
