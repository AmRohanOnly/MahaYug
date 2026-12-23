"""Run with Blender 4.5 in background mode. Source and outputs live alongside the project."""
import bpy,bmesh,math,random
import numpy as np
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi,exp
base=Path(__file__).resolve().parent
out=base.parent/'assets'
random.seed(72)
def texture():
    n=1024
    y,x=np.mgrid[0:n,0:n].astype('float32')*(2*pi/n)
    grain=np.random.default_rng(39).normal(0,.055,x.shape)
    thread=np.sin(x*182)*np.cos(y*176)
    relief=np.sin(x*8+np.sin(y*6)*2.8)
    leaf=np.cos(y*16+np.sin(x*8)*2)
    edge=np.exp(-np.abs(relief+leaf)*11)
    facets=np.cos(x*8)*np.sin(y*6)
    image=bpy.data.images.new('Brocade',width=n,height=n)
    rgba=np.stack([.55+grain+.1*thread+.18*facets,edge,.47+.22*facets+.14*thread+grain,np.ones_like(x)],axis=-1)
    image.pixels.foreach_set(np.clip(rgba,0,1).astype('float32').ravel())
    image.filepath_raw=str(out/'brocade.png')
    image.file_format='PNG'
    image.save()
texture()
def bell(v,c,w):return exp(-((v-c)/w)**2)
def shape(x,y,z):
    a=abs(x)
    front=max(0,min(1,(-y-.055)*11))
    jaw=bell(z,1.702,.047)
    cheek=bell(z,1.76,.029)*bell(a,.061,.035)
    rib=bell(z,1.462,.13)
    waist=bell(z,1.161,.11)*bell(a,0,.25)
    hip=bell(z,.911,.122)
    chest=bell(z,1.411,.069)*bell(a,.099,.081)
    arm=bell(a,.342,.125)*bell(z,1.35,.129)
    if who=='Shiva':
        x*=1+.098*rib-.08*waist+.065*jaw
        y-=front*(.011*jaw+.012*cheek+.032*chest+.012*bell(z,1.81,.012))
        y+=(y+.12)*.32*arm
        for h in (1.32,1.229,1.145):y-=.018*front*bell(z,h,.036)*bell(a,.055,.043)
    elif who=='Vishnu':
        x*=1+.055*rib-.062*waist-.036*jaw
        y-=front*(.011*cheek+.009*bell(a,0,.019)*bell(z,1.768,.045)+.017*chest)
    elif who=='Hanuman':
        x*=1+.142*rib+.095*hip+.196*jaw+.14*bell(z,1.79,.07)
        y+=(y+.13)*.51*arm
        y-=front*(.062*jaw+.036*chest+.029*bell(z,1.81,.026))
        y*=1+.135*rib
    elif who=='Durga':
        x*=1-.125*jaw-.097*rib-.135*waist+.095*hip+.042*cheek
        y-=front*(.009*cheek+.014*bell(z,1.734,.012)*bell(a,0,.031)+.023*chest)
        y*=1-.103*waist
    else:
        x*=1+.205*rib+.235*jaw+.104*hip+.09*bell(z,1.797,.06)
        y+=(y+.1)*.59*arm
        y*=1+.22*rib+.14*waist
        y-=front*(.014*cheek+.032*jaw+.049*chest+.021*bell(z,1.81,.015))
    return x,y,z

def sculpt(who):
    bpy.ops.wm.open_mainfile(filepath=str(base/'Shiva.blend'))
    bpy.context.preferences.filepaths.save_version=0
    obj=next(o for o in bpy.context.scene.objects if o.type=='MESH' and len(o.data.vertices)>20000)
    obj.name=who+' figure'
    rig=obj.parent
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    deform=bm.verts.layers.deform.verify()
    mats={m.name:i for i,m in enumerate(obj.data.materials)}
    def newmat(name,color,metal):
        m=bpy.data.materials.new(name)
        m.diffuse_color=(*color,1)
        m.use_nodes=True
        node=m.node_tree.nodes.get('Principled BSDF')
        node.inputs['Base Color'].default_value=(*color,1)
        node.inputs['Metallic'].default_value=metal
        node.inputs['Roughness'].default_value=.32
        mats[name]=len(obj.data.materials)
        obj.data.materials.append(m)
    newmat('Temple gold',(.92,.40,.045),.65)
    newmat('Garnet',(.34,.012,.011),.23)
    newmat('Enamel',(.012,.035,.125),.36)
    newmat('Fur',(.277,.066,.018),.05)
    newmat('Shadow',(.012,.006,.011),.05)
    remove=[]
    for v in bm.verts:
        if not v.link_faces:continue
        m=obj.data.materials[v.link_faces[0].material_index].name
        x,y,z=v.co
        if m=='Antique gold' and any(obj.vertex_groups[idx].name.startswith(('arm','forearm')) for idx in v[deform].keys()):
            remove.append(v)
            continue
        if m=='Indigo skin' or (m in ('Antique gold','Rudraksha') and 1.1<z<1.65):
            v.co=shape(x,y,z)
            if x<-.48 and z<1.216 and z>.965 and y<-.171:
                # Curl the fingers back around the haft and keep the wrist fixed.
                bend=min(1,max(0,(1.152-z)/.128))
                v.co.x+=.071*(1-cos(bend*2.62))
                v.co.y+=.049*sin(bend*2.62)
                v.co.z+=.081*bend*bend
            if m=='Rudraksha':v.co.y-=.014
        if who!='Shiva':
            if m=='Rudraksha' or (m=='Matted black hair' and z>1.952) or (m=='Ivory' and z>1.815):
                remove.append(v)
            elif m=='Matted black hair' and z<1.7 and who in ('Hanuman','Ravana'):
                remove.append(v)
    bmesh.ops.delete(bm,geom=remove,context='VERTS')
    def vertex(p,joint):
        v=bm.verts.new(p)
        v[deform][obj.vertex_groups[joint].index]=1
        return v
    def surface(rows,mat,joint,loop=True):
        rows=[[vertex(v,joint) for v in row] for row in rows]
        for top,bottom in zip(rows,rows[1:]):
            for j in range(0 if loop else 1,len(top)):
                f=bm.faces.new((top[j-1],top[j],bottom[j],bottom[j-1]))
                f.material_index=mats[mat]
                f.smooth=True
    def ell(p,r,mat,joint='head',tilt=0):
        rows=[]
        for i in range(9):
            b=pi*(i+.005)/8.01-pi/2
            row=[]
            for k in range(14):
                a=k*pi/7
                x,y,z=r[0]*cos(a)*cos(b),r[1]*sin(a)*cos(b),r[2]*sin(b)
                row.append((p[0]+x*cos(tilt)-z*sin(tilt),p[1]+y,p[2]+z*cos(tilt)+x*sin(tilt)))
            rows.append(row)
        surface(rows,mat,joint)
    def chain(path,r,mat,joint='head'):
        rows=[]
        for i,p in enumerate(path):
            t=(Vector(path[min(i+1,len(path)-1)])-Vector(path[max(0,i-1)])).normalized()
            u=t.cross(Vector((0,1,0))).normalized()
            if u.length<.1:u=Vector((1,0,0))
            v=t.cross(u)
            width=r*(1-.93*(i/(len(path)-1))**3)
            rows.append([Vector(p)+width*(u*cos(a*pi/4)+v*sin(a*pi/4)) for a in range(8)])
        surface(rows,mat,joint)
    for d in (-1,1):
        for j,(x,y,z,r) in enumerate([(.327,-.006,1.419,.071),(.345,-.008,1.396,.069),(.482,-.128,1.222,.052),(.504,-.154,1.209,.05),(.52,-.18,1.193,.047)]):
            bone=('arm' if j<2 else 'forearm')+str(d)
            center=Vector(shape(d*x,y,z))
            axis=Vector((.69*d,-.1,-1) if j<2 else (.77*d,-1.41,-1)).normalized()
            u=axis.cross(Vector((0,1,0))).normalized()
            w=axis.cross(u)
            rows=[]
            for a in np.linspace(0,2*pi,9):
                rows.append([center+axis*.013*sin(a)+(r+.008*cos(a))*(cos(b)*u+sin(b)*w) for b in np.linspace(0,2*pi,32,endpoint=False)])
            surface(rows,'Temple gold' if j!=3 else 'Garnet',bone)
        ell((d*.038,-.18,1.79),(.005,.002,.005),'Shadow')
        ell((d*.036,-.182,1.792),(.0014,.001,.0014),'Ivory')
        chain([(d*.013,-.184,1.798),(d*.041,-.181,1.808),(d*.071,-.16,1.809)],.0045,'Shadow')
        if who=='Shiva':
            for k in range(13):
                path=[]
                for j in range(18):
                    t=j/17
                    path.append((d*(.083+.24*t+.049*sin(t*8+k*.36)),.018+.275*t+.017*cos(k*2.7+t*14),1.86-(.58+.13*sin(k))*t+.048*sin(8*t+k)))
                chain(path,.012,'Shadow')
        if who=='Hanuman':
            ell((d*.113,-.063,1.78),(.047,.026,.067),'Fur')
            ell((d*.041,-.189,1.735),(.064,.053,.049),'Fur')
            ell((d*.019,-.237,1.75),(.019,.012,.012),'Shadow')
            for k in range(9):
                chain([(d*.066,-.128,1.802-k*.01),(d*.124,-.107,1.78-k*.011),(d*(.15-k*.009),-.09,1.717-k*.013)],.018,'Fur')
        if who=='Durga':
            ell((d*.106,-.089,1.712),(.029,.015,.048),'Temple gold')
            ell((d*.106,-.105,1.713),(.017,.009,.024),'Garnet')
            for k in range(15):
                chain([(d*(.083+.061*t+.024*sin(t*12+k*.5)),.01+t*.26+.048*sin(k*4+t*6),1.88-t*(.86+.07*cos(k))) for t in [i/21 for i in range(22)]],.019,'Shadow')
        if who=='Ravana':
            chain([(d*.003,-.208,1.749),(d*.047,-.204,1.741),(d*.086,-.18,1.727),(d*.113,-.155,1.754)],.013,'Shadow')
            for k in range(10):
                chain([(d*k*.008,-.183,1.703),(d*k*.007,-.182,1.658),(d*k*.004,-.145,1.578+k*.009)],.011,'Shadow')
        if who in ('Vishnu','Ravana'):
            for k in range(7):
                ell((d*(.26+.025*k),-.113,1.544-.016*k),(.057,.078,.114-k*.007),'Temple gold' if k%2==0 else 'Enamel','chest',d*(.61+k*.09))
        if who!='Shiva':
            for k in range(22):
                t=k/21
                ell((d*(.012+.204*t),-.239+.144*t*t,1.308+.245*t*t),(.017,.011,.019),'Temple gold','chest')
    if who=='Hanuman':
        chain([(0,.14,.954),(.11,.33,.8),(.28,.49,.887),(.43,.44,1.12),(.43,.36,1.407),(.33,.23,1.64),(.24,.17,1.692)],.034,'Fur','hips')
    if who!='Shiva':
        for k in range(-5,6):
            a=k*.257
            height=(.14+.133*exp(-k*k*.28))*(1.26 if who=='Ravana' else 1)
            p=(.147*sin(a),-.074-.153*cos(a),1.865+height*.46)
            ell(p,(.029,.027,height*.57),'Temple gold',tilt=-a*.24)
            ell((p[0],p[1]-.025,p[2]-.013),(.018,.012,height*.24),'Enamel' if who=='Vishnu' else 'Garnet')
        ell((0,-.247,1.31),(.047,.024,.064),'Temple gold','chest')
        ell((0,-.267,1.31),(.028,.011,.046),'Garnet','chest')
    if who=='Durga':
        ell((0,-.19,1.826),(.006,.004,.011),'Garnet')
        for k in range(3):
            rows=[]
            for i in range(32):
                t=i/31
                rows.append([(.223*sin(t*2*pi),-.209*cos(t*2*pi),1.292+.171*sin(t*2*pi)+j*.018+k*.053) for j in range(4)])
            surface(rows,'Garnet' if k==1 else 'Temple gold','chest',False)
    bm.normal_update()
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    rig.select_set(True)
    bpy.ops.wm.save_as_mainfile(filepath=str(base/(who+'_master.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out/(who.lower()+'_master.glb')),use_selection=True,export_format='GLB',export_apply=True)
    print('EXPORTED',who,len(obj.data.vertices),flush=True)
for who in ['Shiva','Vishnu','Hanuman','Durga','Ravana']:
    sculpt(who)
