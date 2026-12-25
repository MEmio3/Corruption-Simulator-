def board(x,y,z=1.42):
    place('Chalkboard',x,y,z)
    for i in range(3):
        obj=place('Invoice',x+(i-1)*.35,y-.034,z+.44+.06*sin(i*4))
        obj.rotation_euler.x=pi/2
        obj.rotation_euler.y=(i-1)*.09
def pot(x,y,z=.2):
    place('ClayJar',x,y,z)
    place('Taro',x,y,z+.38)
def tea():
    shell(8,4,'Honey',['Open']*4,[3])
    place('Counter',-2.92,-1.75,.2)
    place('Counter',-.96,-1.75,.2)
    place('Stove',-3.43,-1.75,1.14)
    place('Kettle',-3.43,-1.75,1.353,.24)
    for i in range(3):place('TeaTin',-2.97+i*.21,-1.59,1.14)
    for i in range(4):place('ChaCup',-2.98+i*.18,-1.93,1.14,-.5+i*.3)
    place('SpoonPot',-2.22,-1.69,1.14)
    for i,c in enumerate(['Rust','Indigo']):
        x=-1.51+i*.97
        place('BidBox_'+c,x,-1.68,1.14)
        place(['ThinBid','ThickBid'][i],x,-1.995,1.14,.07)
    board(-1,1.88)
    place('Desk',3.32,.35,.2,-pi/2)
    place('Invoice',3.32,.35,1,.37)
    place('Bell',3.32,-.13,1)
    place('Stool',2.55,.32,.2)
    place('Table',-2.91,.56,.2)
    for i in [-1,1]:place('Bench',-2.91,.56+i*.73,.2)
    place('ChaCup',-2.85,.4,.94)
    place('Bench',2.93,-1.71,.2)
    pot(3.55,-1.18)
    for i in [-1,1]:pot(3.59*i,-3.02,0)
def inspect():
    shell(6,4,'Lagoon',['Open']*3,[1],False)
    for s in [-1,1]:
        place('Desk',s*1.98,-1.38,.2)
        place('Bench',s*2.43,.43,.2,pi/2)
    place('StampPad',1.76,-1.42,1)
    place('Stamp',2.14,-1.53,1)
    place('Invoice',2.47,-1.37,1,.18)
    place('Hammer',-2.32,-1.52,1,.29)
    place('TapeMeasure',-1.62,-1.45,1)
    place('RodBundle',-2.39,.42,.66,pi/2)
    place('BambooBundle',2.39,.42,.66,pi/2)
    board(-2,1.89)
    pot(2.51,1.48)
def office(code):
    civic=code=='C1'
    w,d=(12,8) if civic else (8,6)
    r=d/2
    shell(w,d,{'C1':'Chalk','C2':'Sage','M2':'Rose'}[code],['Service','Service','Open','Open','Service','Service'] if civic else ['Service','Portal','Panel','Service'],[0] if civic else [3],False)
    for s in [-1,1]:
        x=(3 if civic else 2.63)*s
        place('Desk',x,.42,.2)
        place('Stool',x,1.25,.2)
        place('Bell',x-.51,.35,1)
        place('Invoice',x,.42,1,-.20)
        place('Stamp',x+.44,.35,1)
        board(x,r-.12)
        place('Bench',x,-r+1.02,.2)
        pot(s*(w/2-.47),-r+.52)
    if civic:
        place('Desk',0,2.68,.2)
        for i in range(3):place('Invoice',i*.42-.42,2.68,1)
    else:
        board(1,-r-.135,1.27)
        for i in range(4):place('ThickBid',-3.52+.34*i,-r,1.217)
def market():
    shell(12,6,'Rose',['Open']*6, [0,5])
    for s in [-1,1]:
        for i in range(2):
            x=s*(3+2*i)
            place('Counter',x,-2.69,.2)
            for j in [-1,0,1]:
                place('Crate',x+.62*j,-2.67,1.14)
                if i or j:place('FruitTray',x+.62*j,-2.67,1.39)
        board(3*s,2.88)
        place('Table',3*s,.61,.2)
        place('Stool',3*s,1.38,.2)
        pot(s*5.52,-1.63)
def create(name):
    global scene
    scene=bpy.data.scenes.new(name)
    bpy.context.window.scene=scene
    scene.unit_settings.system='METRIC'
    if name.startswith('H'):home(name.split('_')[1])
    elif name=='M3_Bank':bank()
    elif name=='T_Tea':tea()
    elif name=='I_Inspection':inspect()
    elif name=='M1_Market':market()
    else:
        office('C2' if name=='C3' else name)
        if name=='C1':
            place('CivicCrest',0,-4.19,2.89)
            for x in [-5,-3,3,5]:place('Lamp',x,-4,1.217)
        if name=='C2':
            for x in [-1,1]:place('Archives',x,2.63,.2)
            place('JobRail',1,-3.15,.81)
        if name=='M2':
            place('JobRail',1,-3.15,.81)
            place('TimeClock',-1,2.91,1.28)
        if name=='C3':
            place('Podium',1,-1.58,.2)
            place('Antenna',2,0,4.54)
            place('CivicCrest',0,-3.19,2.89)
    bpy.context.view_layer.update()
