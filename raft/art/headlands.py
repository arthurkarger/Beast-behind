"""Export the same sculpted shoreline as collision wedges and as UV triangles.
Runs inside islands.py. Local X points inland, the landing beach faces west."""
regions=['sand','dune','grass','grove','stone','moss']
surfaces=['-- Blender surface triangles. Each vertex is X,Y,Z,U,V.','return {']
for name,(points,faces) in maps.items():
    vertices=[Vector((1.55*x,y*(1.25 if y>0 else 1),1.55*z)) for x,z,y in points]
    triangles=[]
    for kind,polys in faces.items():
        for ids in polys:
            for j in range(1,len(ids)-1):
                ids3=[ids[0],ids[j],ids[j+1]]
                a,b,c=(vertices[k] for k in ids3)
                if (b-a).cross(c-a).y<0:ids3.reverse()
                triangles.append((ids3,regions.index(kind)))
    mesh=bpy.data.meshes.new(name+' • UV')
    mesh.from_pydata([axes@v for v in vertices],[],[i for i,k in triangles])
    layer=mesh.uv_layers.new(name='Cove atlas')
    surfaces.append('    '+name+'={')
    for f,(ids,idx) in zip(mesh.polygons,triangles):
        vals=[]
        for loop,i in zip(f.loop_indices,ids):
            x,y,z=vertices[i]
            # Each material gets a 128-pixel tile, padded to avoid mip bleeding.
            u=(idx%3+.04+x/140)/3
            v=(idx//3+.5+z/183)/2
            assert int(u*3)==idx%3 and int(v*2)==idx//3
            layer.data[loop].uv=(u,1-v)
            vals+=[x,y,z,u,v]
        surfaces.append('        {'+','.join(str(round(n,6)) for n in vals)+'},')
    surfaces.append('    },')
    obj=bpy.data.objects.new(name+' • close surface',mesh)
    scene.collection.objects.link(obj)
    obj.location=groups[name].instance_offset
    obj.hide_render=True;obj.hide_set(True)
(out/'src'/'CoastalUV.luau').write_text('\n'.join(surfaces+['}'])+'\n')
# Distinct grotto profiles. The uninterrupted passage faces the landing side.
for key,hue,moss,peak,fall in [('SaltArch','A37051','DBB664',11,False),('BlackPass','495568','819058',18,False),('VeilGrotto','466461','6EBC4D',16,True)]:
    group(key)
    for side in [-1,1]:
        for i,(x,w) in enumerate([(-5,5.5),(0,6.1),(5,5.3)]):
            high=9.8+((2*i+side)%3)*.9
            for j,(bottom,top,depth) in enumerate([(-4,2.4,5.7),(2.35,6,5.2),(5.9,high,5.6)]):
                part('Strata',x,(bottom+top)/2,side*(6.7+.3*(i%2)),w,top-bottom,depth,
                     [hue,'765D53' if key=='SaltArch' else '5A676B',hue][j],ry=(i-j)*6)
            part('Rimstone',x,high,side*6.54,w+.36,.65,6.1,moss,ry=7*i)
    part('Vault',0,10.3,0,15.3,2.7,16.8,hue,ry=-4)
    part('LipRock',-.6,11.87,0,16.4,.68,17.4,moss,ry=-4)
    for j in range(4):
        x,y,z=3-j*2,12+(peak-11)*.31,(-1)**j*5
        part('Outcrop',x,y,z,6-j*.3,2+(peak-11)*.75,4.5,hue,ry=16*j,rz=7*j-9)
    for j in range(7):
        z=1.7*j-5
        part('Stalactite',-7.1,9.21,z,.6,1.1+.32*(j%3),1.04,hue,ry=16*j,shape='wedge')
        if key=='VeilGrotto':
            part('Vine',-8.25,10.18,z,.16,3+(j%3)*.56,.18,'337144',rz=4)
    if fall:
        for i in range(5):
            z=-4.6+i*.89
            part('Falls',-8.64,5.8,z,.47,12.82,.98,['39BDC8','88F0E3','61D9EF'][i%3],rz=-2)
            part('Foam',-8.96,.32,z,2.12,.62,1.35,'D6FFF8',ry=i*17)
    if key=='BlackPass':
        for j in range(5):
            part('Crystal',2-j,.79,-3.12,.62,2.2+.47*(j%3),.62,'44DEC3',rz=18*j-22)
    if key=='SaltArch':
        for s in [-1,1]:
            part('Timber',-7.1,4,s*3.47,.6,9,.66,timber)
            part('Brace',-7.13,7.27,s*2.8,.64,3,.64,palette[3],rx=-s*39)
        part('Timber',-7.1,8.3,0,.68,.63,8.2,palette[2])
