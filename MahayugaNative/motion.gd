extends RefCounted

# Rotate each joint in model axes so mirrored arms use the same movement vocabulary.
var rig:Skeleton3D
var bind={}
var step=0.0
var stride=0.0
var breath=0.0
var recoil=0.0
var previous=Vector3.ZERO
var body:Node3D
var tool:Node3D
var actor:Node3D
var kind:int
var wrist:int

func _init(root,skin,item,id):
	actor=root
	body=skin
	tool=item
	kind=id
	rig=skin.find_children("*","Skeleton3D",true,false)[0]
	wrist=rig.find_bone("forearm-1")
	previous=root.position
	breath=randf()*TAU
	for i in rig.get_bone_count():
		var parent=rig.get_bone_parent(i)
		var frame=rig.get_bone_global_rest(parent).basis.get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
		bind[rig.get_bone_name(i)]=[i,frame.inverse(),frame*rig.get_bone_rest(i).basis.get_rotation_quaternion()]

func rotate_joint(joint,angles):
	var b=bind[joint]
	rig.set_bone_pose_rotation(b[0],b[1]*Quaternion.from_euler(angles)*b[2])

func tick(dt,remaining,duration,combo,air=0.0,roll=0.0,wind=0.0):
	var travel=previous.distance_to(actor.position)
	previous=actor.position
	var speed=travel/maxf(dt,.001)
	if travel>1.0:speed=0.0
	stride=move_toward(stride,clampf(speed*.36,0,1),dt*7)
	step+=dt*clampf(speed*2.8,5.0,13.0)
	breath+=dt*2.15
	recoil=maxf(0,recoil-dt*4)
	var idle=sin(breath)
	var lift=sin(air*PI)
	var low=sin(roll*PI)
	var run=stride*(1-lift)
	var walk=sin(step)*run
	var p=1.0-clampf(remaining/duration,0,1)
	var anticipation=sin(PI*clampf(p/.4,0,1))+wind*.65
	var hit=sin(PI*clampf((p-.17)/.83,0,1))
	var twist=1 if combo%2 else -1
	var chop=combo==3 or kind==2
	var heavy=kind in [2,5,6]
	var thrust=hit*(1.18 if heavy else .94)
	var lean=.09+run*.19+low*.75+hit*.28-anticipation*.14-recoil*.31
	body.position.y=lift*1.23-low*.19+absf(walk)*.046-.112*hit
	rotate_joint("hips",Vector3(0,.12*walk+.16*twist*hit,.09*low))
	rotate_joint("chest",Vector3(lean-.025*idle,(-.24*walk+.09+twist*(anticipation*.45-hit*.69)),.06*walk-.19*hit*twist))
	rotate_joint("head",Vector3(-lean*.72+.015*idle,-.1+.13*walk+.31*hit*twist,.02*idle))
	for d in [-1,1]:
		var side=str(d)
		var swing=walk*d
		var knee=maxf(0,cos(step)*d)*run
		rotate_joint("thigh"+side,Vector3(-swing*.61-.14*knee-(.86 if d==1 else .4)*lift-.68*low-.46*hit*d,d*.045,-d*.035))
		rotate_joint("shin"+side,Vector3(.91*knee+.86*lift+.99*low+.32*hit,0,0))
		var off=d==1
		var arm_arc=swing*.52+(.14 if off else -.07)
		arm_arc+=.31*hit if off else (.77*anticipation-thrust)
		var close=.32 if off else -.035
		if kind==6:close-=.27
		rotate_joint("arm"+side,Vector3(arm_arc,-d*.15-hit*.42*twist,d*(-close+.14*run+.32*lift+.21*hit)))
		rotate_joint("forearm"+side,Vector3(-.28-.45*run-.27*low-.42*anticipation+.32*hit,0,-.11*d))
	var delta=rig.get_bone_global_pose(wrist)*rig.get_bone_global_rest(wrist).affine_inverse()
	var grip=actor.to_local(rig.to_global(delta*Vector3(-.553,1.146,.235)))
	tool.rotation=Vector3(.055+.06*idle+.28*run-.73*anticipation+hit*(1.68 if chop else 1.29),hit*twist*.85,.12+twist*hit*1.11)
	if kind==6:tool.rotation.z+=.81*(1-hit)
	tool.position=grip-tool.basis*Vector3(0,1.065,0)
