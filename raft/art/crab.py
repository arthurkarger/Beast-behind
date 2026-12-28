"""Custom seven-bone shore crab and parent-space mesh bake, invoked by deckhand.py."""
def crab():
    bpy.ops.object.select_all(action='DESELECT')
    ar=bpy.data.objects.new('Reef runner',bpy.data.armatures.new('Claws'))
    scene.collection.objects.link(ar)
    bpy.context.view_layer.objects.active=ar
    ar.select_set(True)
    ar.location=(7.5,0,-3)
    ar.data.display_type='STICK'
    ar.show_in_front=True
    pivots={'Shell':(0,0,.9),'ForeR':(.75,.13,.71),'ForeL':(-.75,.13,.71),
            'HindR':(.75,-.28,.71),'HindL':(-.75,-.28,.71),'PincerR':(.73,.54,.87),'PincerL':(-.73,.54,.87)}
    bpy.ops.object.mode_set(mode='EDIT')
    for name,loc in pivots.items():
        bone=ar.data.edit_bones.new(name)
        bone.head=loc;bone.tail=V(loc)+V((0,.4,0))
        if name!='Shell':bone.parent=ar.data.edit_bones['Shell']
    bpy.ops.object.mode_set(mode='OBJECT')
    shapes=[]
    def piece(name,p,size,color,pitch=0,tilt=0,yaw=0):
        bpy.ops.mesh.primitive_cube_add(size=1)
        o=bpy.context.object
        o.name=name+' segment'
        o.parent=ar;o.parent_type='BONE';o.parent_bone=name
        o.location=V(p)-V(pivots[name])-V((0,.4,0))
        q=angle((pitch,tilt,yaw));o.rotation_mode='QUATERNION';o.rotation_quaternion=q
        o.scale=size
        m=bpy.data.materials.get(color) or bpy.data.materials.new(color)
        m.diffuse_color=tuple((i/255)**2.2 for i in bytes.fromhex(color))+(1,)
        o.data.materials.append(m)
        x,y,z=V(p)-V(pivots[name])
        shapes.append([list(pivots).index(name)+1,color,x,z,-y,size[0],size[2],size[1],q.x,q.z,-q.y,q.w])
    piece('Shell',(0,0,.9),(2.02,1.48,.61),'CE4338')
    piece('Shell',(0,0,1.24),(1.66,1.23,.21),'ED6343')
    piece('Shell',(0,.04,.59),(1.59,1.3,.24),'FFB46B')
    piece('Shell',(0,.74,.84),(.48,.08,.12),'642635')
    for s,n in [(1,'R'),(-1,'L')]:
        piece('Shell',(.51*s,.48,1.4),(.16,.18,.47),'BD4338',0,s*11)
        piece('Shell',(.56*s,.56,1.63),(.29,.28,.32),'242338')
        piece('Shell',(.56*s,.705,1.69),(.1,.03,.11),'FFF5DA')
        piece('Shell',(.56*s,-.12,1.355),(.32,.24,.035),'FFA359',0,0,s*14)
        for j in range(4):
            k=('Fore' if j%2==0 else 'Hind')+n
            y=.47-.34*j
            piece(k,(s*1.19,y,.76),(.79,.18,.2),'FA7850',0,-18*s,s*(16-10*j))
            piece(k,(s*1.69,y*1.32,.51),(.22,.17,.98),'B43836',0,-s*26)
            piece(k,(s*1.88,y*1.32,.09),(.18,.16,.2),'632846',0,-s*26)
        k='Pincer'+n
        piece(k,(1.12*s,.88,.87),(.31,.93,.29),'AF3041',0,-6*s,-s*44)
        piece(k,(1.35*s,1.27,1.02),(.69,.7,.6),'F35234',8,-s*12,s*16)
        piece(k,(1.23*s,1.64,1.2),(.57,.51,.27),'FF8950',13,0,s*22)
        piece(k,(1.22*s,1.63,.88),(.38,.56,.17),'FFD699',-8,0,s*28)
    def key(t,tilt,roll,step,right,left,dz=0,dy=0):
        return t,V((0,dy,dz)),[angle((tilt,roll,step*.21)),angle((step,0,8)),angle((-step,0,-8)),
           angle((-step,0,-8)),angle((step,0,8)),angle((right,0,right*.33)),angle((left,0,-left*.33))]
    actions={}
    actions['scuttle']=(0,[key(0,1,4,17,8,1),key(6,-2,0,0,4,6,.09),key(12,1,-4,-17,1,8),key(18,-2,0,0,6,4,.09),key(24,1,4,17,8,1)])
    actions['snap']=(24,[key(0,0,0,0,4,4),key(13,13,5,-7,41,37,-.09,-.18),key(20,14,-2,3,56,52,-.08,-.19),key(24,-13,1,16,-9,-5,.1,.56),key(29,-6,-5,9,5,1,0,.3),key(43,0,0,0,4,4)])
    actions['flinch']=(2,[key(0,0,0,0,3,3),key(4,12,13,19,49,37,.16,-.32),key(14,-3,-6,-9,16,17),key(21,0,0,0,3,3)])
    actions['topple']=(21,[key(0,0,0,0,6,7),key(9,21,-43,26,54,41,.53),key(17,0,-128,-21,21,21,.41),key(23,0,-182,32,5,3,-.14),key(34,0,-171,4,22,32,-.13),key(54,0,-178,-8,12,13,-.42)])
    ar['bones']=json.dumps(list(pivots))
    write(ar,list(pivots),actions)
    def lua(arr):return json.dumps(arr,separators=(',',':')).replace('[','{').replace(']','}')
    centers=[[x,z,-y] for x,y,z in pivots.values()]
    (base.parent/'src'/'RunnerRig.luau').write_text('-- Blender segments in bone space\nreturn {pivots='+lua(centers)+',shapes={\n'+''.join('    '+lua([round(v,5) if isinstance(v,float) else v for v in row])+',\n' for row in shapes)+'}}\n')
crab()
