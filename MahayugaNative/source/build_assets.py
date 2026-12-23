import bpy, math, random, os, sys
from mathutils import Vector
random.seed(24)
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE=os.path.join(ROOT,'source/base')
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def material(name,color,metal=0,rough=.5):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 n=m.node_tree.nodes.get('Principled BSDF');n.inputs['Base Color'].default_value=(*color,1);n.inputs['Metallic'].default_value=metal;n.inputs['Roughness'].default_value=rough
 return m
skin=material('Indigo skin',(.19,.34,.62),.1,.46)
gold=material('Antique gold',(.83,.43,.085),.82,.26)
dark=material('Matted black hair',(.018,.013,.025),.05,.72)
red=material('Crimson silk',(.38,.014,.025),.12,.5)
bead=material('Rudraksha',(.105,.035,.015),0,.9)
ivory=material('Ivory',(.9,.8,.59),.1,.4)
black=material('Eyes',(.005,.008,.014),.1,.2)
cloth=material('Tiger hide',(.69,.32,.07),0,.91)
# Bake an original tiger pattern into a portable texture.
N=512; pixels=[]
for y in range(N):
 for x in range(N):
  u=x/N;v=y/N; stripe=abs(math.sin(u*43+math.sin(v*21)*2.6+math.sin(v*47)*.4))
  c=(.035,.022,.017) if stripe<.15+.1*math.sin(v*13+u*5)**2 else (.72+.15*math.sin(u*9),.35+.12*math.sin(u*9),.095)
  pixels.extend((*c,1))
im=bpy.data.images.new('Tiger hide pattern',width=N,height=N);im.pixels=pixels;im.filepath_raw=ROOT+'/assets/tiger.png';im.file_format='PNG';im.save()
tex=cloth.node_tree.nodes.new('ShaderNodeTexImage');tex.image=im;cloth.node_tree.links.new(tex.outputs['Color'],cloth.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
parts=[]
def finish(o,name,mat,bone=None):
 o.name=name;o.data.materials.append(mat)
 if o.type=='MESH':
  for p in o.data.polygons:p.use_smooth=True
 parts.append((o,bone));return o
def ball(name,p,s,mat,bone=None):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,location=p);o=bpy.context.object;o.scale=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return finish(o,name,mat,bone)
def tube(name,points,r,mat,bone=None):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=2
 sp=c.splines.new('POLY');sp.points.add(len(points)-1)
 for p,co in zip(sp.points,points):p.co=(*co,1)
 o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.convert(target='MESH');o.select_set(False);return finish(o,name,mat,bone)
verts=[];faces=[];uvs=[];fuv=[];group=''
for line in open(BASE+'/base.obj'):
 a=line.split()
 if not a:continue
 if a[0]=='v':verts.append(Vector(tuple(map(float,a[1:4]))))
 elif a[0]=='vt':uvs.append(tuple(map(float,a[1:3])))
 elif a[0]=='g':group=a[1]
 elif a[0]=='f' and group=='body':
  faces.append([int(t.split('/')[0])-1 for t in a[1:]]);fuv.append([int(t.split('/')[1])-1 for t in a[1:]])
for filename,strength in [('asian-male-young.target',1),('universal-male-young-maxmuscle-averageweight.target',.8)]:
 for line in open(BASE+'/'+filename):
  a=line.split()
  if len(a)==4 and not a[0].startswith('#'):verts[int(a[0])]+=Vector(tuple(map(float,a[1:])))*strength
used=set(i for f in faces for i in f);bottom=min(verts[i].y for i in used);top=max(verts[i].y for i in used);scale=1.92/(top-bottom)
coords=[]
for v in verts:
 z=(v.y-bottom)*scale;x=v.x*scale;y=-v.z*scale
 bulk=math.exp(-((z-1.46)/.18)**2)*math.exp(-(x/.30)**4)
 x*=1+.17*bulk;y*=1+.095*bulk
 coords.append((x,y,z))
mesh=bpy.data.meshes.new('Human anatomy');mesh.from_pydata(coords,[],faces);mesh.update();body=bpy.data.objects.new('Shiva body',mesh);bpy.context.collection.objects.link(body);finish(body,'Shiva body',skin)
uv=mesh.uv_layers.new()
for p,inds in zip(mesh.polygons,fuv):
 for li,ti in zip(p.loop_indices,inds):uv.data[li].uv=uvs[ti]
# Remove helper vertices which are not part of the skin surface.
bpy.context.view_layer.objects.active=body;body.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.delete_loose();bpy.ops.object.mode_set(mode='OBJECT');body.select_set(False)
for side in [-1,1]:
 for feature in ['eye','hand','foot']:
  groupname='joint-'+('l' if side==1 else 'r')+'-'+feature
  group='';ids=set()
  for l in open(BASE+'/base.obj'):
   if l.startswith('g '): group=l.split()[1]
   if group.startswith(groupname) and l.startswith('f '):ids.update(int(i.split('/')[0])-1 for i in l.split()[1:])
  if ids:print('MARKER',groupname,sum((Vector(coords[i]) for i in ids),Vector())/len(ids))
ball('Crown hair',(0,-.073,1.868),(.112,.126,.083),dark,'head')
for side in (-1,1):
 ball('Eye',(side*.0373,-.161,1.7895),(.016,.016,.0155),ivory,'head')
 ball('Iris',(side*.0373,-.176,1.79),(.006,.003,.006),black,'head')
 tube('Brow',[(side*.014,-.187,1.804),(side*.04,-.183,1.814),(side*.066,-.167,1.811)],.004,dark,'head')
 for i in range(12):
  t=i/11
  tube('Flowing hair',[(side*.066,-.13+t*.075,1.908),(side*.112,-.096+t*.098,1.83),(side*(.127+.023*t),-.056+t*.13,1.68),(side*(.21+.018*math.sin(i)),.02+t*.1,1.54),(side*.175,.08+t*.075,1.35+.1*math.sin(i))],.011,dark,'head')
# Hair strands follow the scalp and shoulders, with a tied topknot.
for i in range(62):
 a=2*math.pi*i/62; x=.107*math.cos(a);y=.075*math.sin(a)+.015
 pts=[(x*.35,y*.4,1.96),(x,y,1.88),(x*1.1,y*1.35,1.78)]
 if y>-.025:pts += [(x*1.9,y*1.8,1.62),(x*2.1+.02*math.sin(i),y*2,1.48+random.random()*.1)]
 tube('Hair lock',pts,.007+random.random()*.004,dark,'head')
for i in range(9):
 a=i*.7;ball('Topknot',(.035*math.cos(a),.04+.035*math.sin(a),1.99+i*.006),(.057,.05,.045),dark,'head')
for i in range(25):
 t=i/24*math.pi*1.4+.4;tube('Crescent',[(.03+.045*math.cos(t),-.072,2.02+.055*math.sin(t)),(.03+.045*math.cos(t+.05),-.072,2.02+.055*math.sin(t+.05))],.007,ivory,'head')
# Waist hide and draped red silk. All panels carry proper UV coordinates.
def garment(name,radius,z0,z1,mat):
 vs=[];fs=[];count=64
 for row in range(9):
  t=row/8
  for j in range(count):
   a=j/count*math.tau;r=radius+.045*t+.012*math.sin(a*16)*t
   vs.append((r*math.cos(a),r*.72*math.sin(a),z0+(z1-z0)*t+(.025*math.sin(a*11) if row==8 else 0)))
 for row in range(8):
  for j in range(count):a=row*count+j;b=row*count+(j+1)%count;fs.append((a,b,b+count,a+count))
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update();ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);finish(ob,name,mat,'hips');uv=me.uv_layers.new()
 for face in me.polygons:
  for li in face.loop_indices:
   idx=me.loops[li].vertex_index;uv.data[li].uv=(idx%count/count,idx//count/8)
 sol=ob.modifiers.new('Cloth thickness','SOLIDIFY');sol.thickness=.003
garment('Tiger skin wrap',.245,1.02,.58,cloth)
garment('Crimson waistband',.196,1.06,.96,red)
for row in range(3):
 pts=[(.205*math.cos(i/64*math.tau),.151*math.sin(i/64*math.tau),1.03+row*.017) for i in range(65)];tube('Waist chain',pts,.006,gold,'hips')
for row in range(3):
 for i in range(29):
  a=i/28*math.pi;ball('Rudraksha necklace',(.18*math.cos(a),-.098-.093*math.sin(a),1.63-(.17+row*.065)*math.sin(a)),(.012,.011,.013),bead,'chest')
for s in [-1,1]:
 ball('Ear ornament',(s*.105,-.075,1.77),(.016,.009,.038),gold,'head')
 for z in [.14,.17]:tube('Ankle ornament',[(s*.201+.048*math.cos(i/24*math.tau),-.116+.048*math.sin(i/24*math.tau),z) for i in range(25)],.008,gold,'shin'+str(s))
for z in [1.825,1.837,1.849]:tube('Forehead ash',[(-.033,-.184,z),(.033,-.184,z)],.004,ivory,'head')
ball('Third eye',(0,-.188,1.84),(.004,.003,.011),red,'head')
# A separate trident can be attached to the animated hand in the engine.
before=len(parts)
tube('Trident shaft',[(0,0,0),(0,0,1.83)],.012,gold)
for side in [-1,0,1]:
 pts=[(0,0,1.6),(side*.12,0,1.68),(side*.13,0,1.86),(side*.095,0,2.03 if side==0 else 1.96)]
 tube('Trident prong',pts,.018,gold)
ball('Trident jewel',(0,-.012,1.68),(.034,.022,.04),red)
weaponparts=parts[before:];parts=parts[:before]
for o,_ in weaponparts:o.select_set(True)
bpy.context.view_layer.objects.active=weaponparts[0][0];bpy.ops.object.join();weapon=bpy.context.object;weapon.name='Trident'
bpy.ops.export_scene.gltf(filepath=ROOT+'/assets/trident.glb',use_selection=True,export_format='GLB');weapon.hide_set(True);weapon.select_set(False)
# Bone names are stable for the gameplay animation controller.
rigdata=bpy.data.armatures.new('Shiva skeleton');rig=bpy.data.objects.new('ShivaRig',rigdata);bpy.context.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
bones={}
def bone(n,h,t,parent=None):
 b=rigdata.edit_bones.new(n);b.head=h;b.tail=t
 if parent:b.parent=rigdata.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('hips',(0,0,.94),(0,0,1.16));bone('chest',(0,0,1.16),(0,0,1.56),'hips');bone('head',(0,0,1.56),(0,0,1.94),'chest')
for s in [-1,1]:
 bone('thigh'+str(s),(s*.1,0,.96),(s*.105,0,.52),'hips');bone('shin'+str(s),(s*.105,0,.52),(s*.1,0,.1),'thigh'+str(s))
 bone('arm'+str(s),(s*.18,0,1.52),(s*.38,0,1.3),'chest');bone('forearm'+str(s),(s*.38,0,1.3),(s*.53,0,1.1),'arm'+str(s))
bpy.ops.object.mode_set(mode='OBJECT');rig.select_set(False)
def segment(p,a,b):
 d=b-a;t=max(0,min(1,(p-a).dot(d)/d.length_squared));return (p-a-t*d).length
for ob,fixed in parts:
 for n in bones:ob.vertex_groups.new(name=n)
 for v in ob.data.vertices:
  if fixed:ob.vertex_groups[fixed].add([v.index],1,'REPLACE');continue
  p=ob.matrix_world@v.co; ranked=sorted((segment(p,a,b),n) for n,(a,b) in bones.items())[:2];ws=[1/max(.015,d)**5 for d,n in ranked];total=sum(ws)
  for (d,n),w in zip(ranked,ws):ob.vertex_groups[n].add([v.index],w/total,'REPLACE')
 mod=ob.modifiers.new('Skeleton','ARMATURE');mod.object=rig;ob.parent=rig
for ob in bpy.context.selected_objects:ob.select_set(False)
for ob,_ in parts:ob.select_set(True)
bpy.context.view_layer.objects.active=body
bpy.ops.object.join()
rig.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.wm.save_as_mainfile(filepath=ROOT+'/source/Shiva.blend')
bpy.ops.export_scene.gltf(filepath=ROOT+'/assets/shiva.glb',use_selection=True,export_format='GLB',export_apply=True)
print('ASSETS COMPLETE',len(body.data.vertices),'body vertices')


