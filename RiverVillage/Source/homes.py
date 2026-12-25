begin()
for i in range(4):
    box('Teal',(.062+i*.124,0,0),(.122,.046,1.11))
for h in [-.39,.39]:
    for s in [-1,1]:box('Cane',(.247,s*.033,h),(.491,.025,.065))
    box('Iron',(.096,-.056,h),(.19,.018,.052))
    rod('Iron',(0,-.061,h-.058),(0,-.061,h+.058),.019)
finish('Shutter')
begin()
for i in range(5):rod('Iron',((i-2)*.175,0,0),((i-2)*.175,0,1.19),.014)
finish('WindowGrille')
begin()
box('Sal',(0,0,.11),(1.89,1.28,.18))
box('Milk',(0,0,.27),(1.91,1.29,.16))
box('Blue',(-.38,0,.364),(1.12,1.3,.042))
for s in [-1,1]:
    box('Milk',(.62,s*.31,.414),(.42,.53,.127))
    box('Cane',(-.79+.055*s,0,.39),(.026,1.302,.018))
finish('Cot',.019)
begin()
box('Teal',(0,0,.22),(.86,.48,.43))
for s in [-1,1]:
    box('Brass',(s*.32,0,.224),(.044,.49,.447))
box('Bark',(0,0,.45),(.89,.49,.062))
box('Brass',(0,-.26,.405),(.091,.031,.132))
finish('Trunk')
begin()
box('Teal',(0,0,0),(3.98,.16,.43))
for z in [-.185,.185]:box('Cane',(0,-.09,z),(3.98,.034,.031))
rod('Brass',(0,-.08,0),(0,-.144,0),.16,24)
for s in [-1,1]:
    for i in range(3):box('Milk',(s*(.47+.24*i),-.09,0),(.116,.028,.116),(0,pi/4,0))
finish('CivicCrest')
begin()
for i in range(20):
    x=-.95+i*.1
    box('Zinc',(x,-.84,-.164),(.1,1.72,.046),(.192,0,0))
    box('Zinc',(x-.048,-.84,-.15),(.018,1.72,.052),(.192,0,0))
box('Sal',(0,-1.61,-.38),(2,.14,.13))
finish('Veranda')
def home(color):
    shell(6,4,color,['Window','Portal','Window'],[],False)
    for x in [-2,0,2]:
        place('Veranda',x,-2,3.025)
        place('Floor_2m',x,-3)
        if x:
            place('WindowGrille',x,-2,1.22)
            for s in [-1,1]:
                o=place('Shutter',x+s*.506,-2.164,1.81,(-.12 if s==1 else pi+.12))
                o['close_degrees']=s*-173
    for s in [-1,1]:
        place('CanopyPost',s*2.86,-3.58,.2)
    place('Step',0,-4.21)
    place('Bench',-1.89,-3.09,.2)
    place('Sandals',.97,-3.53,.2,.19)
    place('Bucket',2.02,-2.66,.2)
    pot(2.33,-3.38)
    place('Cot',-1.86,.96,.2)
    place('Trunk',-2.51,-.73,.2,pi/2)
    place('Desk',2.4,.21,.2,pi/2)
    place('Lamp',2.41,.72,1)
    place('Stool',1.66,.23,.2)
    place('Laundry',3.92,.21,0,pi/2)
    for i in range(8):place('Grass',3.24+.13*sin(i),i*.44-1.76,0,i)
def bank():
    shell(10,6,'Lagoon',['Service','Panel','Portal','Panel','Service'],[4],False)
    for s in [-1,1]:
        place('Desk',s*3.94,-2.24,.2)
        place('Stool',s*3.94,-1.4,.2)
        place('ReceiptPrinter',s*3.94,-2.24,1)
        place('Ledger',s*3.94-.51,-2.24,1)
        place('Archives',s*2.88,2.59,.2)
        place('Bench',s*2,.72,.2,pi/2)
        board(s*2,-3.11)
    place('CivicCrest',0,-3.18,2.89)
def collisions():
    begin()
    def block(x,y,z,w,d,h):box('Ink',(x,y,z),(w,d,h))
    for o in list(scene.objects):
        name=o.name.split('.')[0]
        x,y,z=o.location
        side=abs(sin(o.rotation_euler.z))>.5
        if name.startswith('Portal'):
            for s in [-1,1]:block(x+s*.85,y,z+1.5,.3,.16,3)
            block(x,y,z+2.66,1.4,.16,.68)
        elif name.startswith(('Panel','Service','Window')):
            block(x,y,z+1.5,.16 if side else 2,2 if side else .16,3)
        elif name in ['Pillar','CanopyPost','Step','Floor_2m','Bench','Counter','Desk','Table','Archives','Trunk','Cot','Podium','Stool','Rack']:
            w,d,h=o.dimensions
            block(x,y,z+h/2,d if side else w,w if side else d,h)
    finish('StaticBounds',0)
    obj=place('StaticBounds')
    obj.name=scene.name+'-colonly'
    obj.display_type='WIRE'
    obj.hide_render=True
    return obj
