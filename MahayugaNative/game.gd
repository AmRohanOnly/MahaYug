extends Node3D

var player: Node3D
var model: Node3D
var skeleton: Skeleton3D
var rest_rotations := {}
var weapon: Node3D
var camera: Camera3D
var ui: Control
var menu: Control
var hud: Control
var status: Label
var mode := "lobby"
var clock := 0.0
var yaw := 0.0
var distance := 5.5
var attack := 0.0
var dodge := 0.0
var special := 0.0
var stamina := 100.0
var move_input := Vector2.ZERO
var touch_keys := {}
var targets: Array[Node3D] = []
var rings: Array[MeshInstance3D] = []
var hits := 0
var challenge := 0
var running := false
var paused := false
var strike_count := 0
var sound := true
var audio: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var tone_left := 0.0
var tone_phase := 0.0
var gold := Color("d4a04e")
var stone: StandardMaterial3D
var metal: StandardMaterial3D
var dark: StandardMaterial3D
var fire: StandardMaterial3D

func mat(c: Color, metallic: float = 0.0, rough: float = .7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.metallic=metallic
	m.roughness=rough
	return m

func mesh(parent: Node3D, shape: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh=shape
	o.position=pos
	o.material_override=material
	parent.add_child(o)
	return o

func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size=size
	return mesh(parent,shape,pos,material)

func cylinder(parent: Node3D, pos: Vector3, bottom: float, top: float, height: float, material: Material, segments: int = 24) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius=bottom
	shape.top_radius=top
	shape.height=height
	shape.radial_segments=segments
	return mesh(parent,shape,pos,material)

func torus(parent: Node3D, pos: Vector3, radius: float, width: float, material: Material) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius=radius-width
	shape.outer_radius=radius+width
	shape.rings=48
	shape.ring_segments=8
	return mesh(parent,shape,pos,material)

func _ready() -> void:
	Engine.max_fps=30
	stone=mat(Color("675c69"))
	stone.albedo_texture=load("res://assets/stone_diff.jpg")
	stone.uv1_triplanar=true
	stone.uv1_scale=Vector3.ONE*.5
	metal=mat(gold,.75,.33)
	dark=mat(Color("302c42"))
	fire=mat(Color("fff0b0"))
	fire.emission_enabled=true
	fire.emission=Color("ff6a16")
	fire.emission_energy_multiplier=4
	var env := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode=Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama=load("res://assets/sky.png")
	sky.sky_material=sky_material
	settings.sky=sky
	settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color=Color("a3b9e9")
	settings.ambient_light_energy=.35
	settings.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	settings.fog_enabled=true
	settings.fog_density=.003
	settings.fog_sky_affect=0.0
	settings.fog_light_color=Color("9b90b5")
	settings.glow_enabled=true
	env.environment=settings
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-32,-40,0)
	sun.light_color=Color("ffe0b2")
	sun.light_energy=1.0
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=35
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-24,140,0)
	rim.light_color=Color("75b6ff")
	rim.light_energy=.7
	add_child(rim)
	build_world()
	player=Node3D.new()
	add_child(player)
	model=load("res://assets/shiva.glb").instantiate()
	player.add_child(model)
	skeleton=find_skeleton(model)
	if skeleton:
		for i in skeleton.get_bone_count():rest_rotations[i]=skeleton.get_bone_pose_rotation(i)
	weapon=load("res://assets/trident.glb").instantiate()
	player.add_child(weapon)
	weapon.position=Vector3(-.48,.08,.08)
	camera=Camera3D.new()
	camera.fov=43
	add_child(camera)
	build_ui()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate=22050
	audio=AudioStreamPlayer.new()
	audio.stream=stream
	add_child(audio)
	audio.play()
	playback=audio.get_stream_playback()
	if FileAccess.file_exists("user://progress.json"):
		var saved=JSON.parse_string(FileAccess.get_file_as_string("user://progress.json"))
		if saved is Dictionary: strike_count=int(saved.get("strikes",0))
	if "--smoke" in OS.get_cmdline_user_args():
		await get_tree().create_timer(3).timeout
		get_viewport().get_texture().get_image().save_png("user://lobby.png")
		start()
		await get_tree().create_timer(2).timeout
		get_viewport().get_texture().get_image().save_png("user://gameplay.png")
		print("SMOKE_OK skeleton=",skeleton!=null," targets=",targets.size())
		get_tree().quit()
	if "--verify" in OS.get_cmdline_user_args():
		start()
		assert(skeleton != null)
		player.position=targets[0].position+Vector3(0,0,1)
		for i in range(4):
			attack=0
			strike()
		assert(not targets[0].visible)
		assert(challenge==1)
		var saved_hits=hits
		paused=true
		attack=0
		strike()
		assert(hits==saved_hits)
		paused=false
		stamina=100
		evade()
		assert(stamina==75)
		save()
		assert(FileAccess.file_exists("user://progress.json"))
		lobby()
		assert(mode=="lobby")
		print("VERIFY_OK rig, damage, target defeat, pause, dodge, save, lobby")
		get_tree().quit()

func find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:return n
	for child in n.get_children():
		var found=find_skeleton(child)
		if found:return found
	return null

func palace(pos: Vector3, size: float) -> void:
	var root := Node3D.new()
	root.position=pos
	root.scale=Vector3.ONE*size
	add_child(root)
	for level in range(4):
		var w=4.6-level*.8
		box(root,Vector3(0,level*2+.4,0),Vector3(w,.45,w),metal)
		box(root,Vector3(0,level*2+1.2,0),Vector3(w-.5,1.6,w-.5),dark)
		for s in [-1,1]:
			for i in range(5):
				var x=(i-2)*w/5
				cylinder(root,Vector3(x,level*2+1.3,s*(w-.3)/2),.09,.065,1.6,metal,8)
		for i in range(8):
			var a=i*TAU/8
			cylinder(root,Vector3(cos(a)*w*.5,level*2+2.1,sin(a)*w*.5),.35,0,.8,metal,8)
	cylinder(root,Vector3(0,9.2,0),1.1,0,3,metal,12)
	cylinder(root,Vector3(0,11,0),.12,0,1,metal,8)

func build_world() -> void:
	for i in range(4):cylinder(self,Vector3(0,-.3-i*.25,0),13+i*.35,13+i*.35,.3,stone,64)
	var tilemesh := BoxMesh.new()
	tilemesh.size=Vector3(.97,.12,.97)
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=tilemesh
	var positions: Array[Vector3]=[]
	for x in range(-13,14):
		for z in range(-13,14):
			if Vector2(x,z).length()<12.8:positions.append(Vector3(x,-.09,z))
	mm.instance_count=positions.size()
	for i in positions.size():
		mm.set_instance_transform(i,Transform3D(Basis(),positions[i]))
		mm.set_instance_color(i,Color(.62,.58,.65).darkened(randf()*.2))
	var tiles := MultiMeshInstance3D.new()
	tiles.multimesh=mm
	var tilemat=mat(Color.WHITE)
	tilemat.albedo_texture=load("res://assets/stone_diff.jpg")
	tilemat.normal_enabled=true
	tilemat.normal_texture=load("res://assets/stone_normal.jpg")
	tilemat.uv1_triplanar=true
	tilemat.uv1_scale=Vector3.ONE*.45
	tilemat.vertex_color_use_as_albedo=true
	tiles.material_override=tilemat
	add_child(tiles)
	for r in [2.0,2.15,5.8,6.0,11.5,12.5]:torus(self,Vector3(0,.005,0),r,.025,metal)
	for i in range(24):
		var a=i*TAU/24
		var p=Vector3(sin(a)*12.5,0,cos(a)*12.5)
		cylinder(self,p+Vector3(0,.4,0),.32,.25,.8,dark,8)
		cylinder(self,p+Vector3(0,.85,0),.45,.45,.12,metal,12)
		cylinder(self,p+Vector3(0,1.03,0),.12,.25,.3,fire,8)
		if i%3==0:
			var l := OmniLight3D.new()
			l.position=p+Vector3.UP*1.3
			l.light_color=Color("ff8b38")
			l.light_energy=1.5
			l.omni_range=4
			add_child(l)
	for i in range(12):
		var a=i*TAU/12
		var p=Vector3(sin(a)*35,-3,cos(a)*35)
		palace(p,.8+float(i%3)*.3)
		cylinder(self,p-Vector3.UP*5,1,6,10,dark,7)
		if i%2==0:
			var water=mat(Color(.3,.7,.95,.6),.15,.2)
			water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			box(self,p+Vector3(3,-7,0),Vector3(.7,16,.08),water)
	palace(Vector3(0,-1,-25),2)
	# Repeated pillars form a ceremonial entrance with visible depth.
	for side in [-1,1]:
		for j in range(6):
			var p=Vector3(side*5,0,-7-j*2.3)
			cylinder(self,p+Vector3.UP*.2,.52,.52,.4,metal,8)
			cylinder(self,p+Vector3.UP*2.2,.3,.24,4,stone,12)
			for h in [.6,3.6,4.0]:cylinder(self,p+Vector3.UP*h,.4,.4,.16,metal,12)
	box(self,Vector3(0,4.3,-7),Vector3(11,.55,1),stone)
	for i in range(3):
		var target := Node3D.new()
		target.position=Vector3((i-1)*3,0,-5-abs(i-1))
		target.set_meta("health",100)
		add_child(target)
		cylinder(target,Vector3(0,.8,0),.12,.1,1.6,dark)
		var shield=cylinder(target,Vector3(0,1.25,0),.42,.42,.12,metal)
		shield.rotation.x=PI/2
		var ring=torus(target,Vector3(0,1.25,.08),.3,.025,fire)
		ring.rotation.x=PI/2
		targets.append(target)

func style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	s.content_margin_left=18
	s.content_margin_right=18
	s.content_margin_top=10
	s.content_margin_bottom=10
	return s

func label(parent: Control, text: String, pos: Vector2, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_color_override('font_shadow_color',Color.BLACK)
	l.add_theme_constant_override('shadow_outline_size',4)
	l.text=text
	l.position=pos
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func button(parent: Control,text: String,rect: Rect2,fn: Callable) -> Button:
	var b := Button.new()
	b.text=text
	b.position=rect.position
	b.size=rect.size
	b.add_theme_stylebox_override("normal",style(Color(.035,.035,.08,.92),gold))
	b.add_theme_stylebox_override("hover",style(Color(.2,.12,.04,.95),Color("ffe0a0")))
	b.add_theme_stylebox_override("pressed",style(Color(.3,.17,.03,.95),gold))
	b.add_theme_font_size_override("font_size",19)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	ui=Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.add_child(ui)
	menu=Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu)
	label(menu,"M A H A Y U G A",Vector2(405,35),44,gold)
	label(menu,"G O D S   V S   R A V A N A",Vector2(450,93),21)
	label(menu,"THE FALL OF LANKA",Vector2(65,247),26,gold)
	label(menu,"A sacred threshold.\nA kingdom beyond the clouds.\nEnter the courtyard and master the trident.",Vector2(65,295),17)
	button(menu,"ENTER LANKA",Rect2(65,410,245,58),start)
	button(menu,"CHARACTER TURN",Rect2(65,480,245,48),func(): running=not running)
	button(menu,"SOUND ON / OFF",Rect2(65,540,245,45),func(): sound=not sound)
	label(menu,"SHIVA",Vector2(585,598),34,gold)
	label(menu,"The divine warrior",Vector2(560,640),19)
	label(menu,"VISUAL MILESTONE 01",Vector2(965,625),17,gold)
	label(menu,"Shiva • Lanka courtyard",Vector2(965,653),15)
	hud=Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	hud.hide()
	status=label(hud,"",Vector2(30,25),20,gold)
	button(hud,"LOBBY",Rect2(1110,25,140,45),lobby)
	label(hud,"WASD move • Drag to look • Space dodge • Click / J strike • Q divine wave • Esc pause",Vector2(170,685),16)
	for item in [["W",Vector2(110,500)],["A",Vector2(40,570)],["S",Vector2(110,570)],["D",Vector2(180,570)]]:
		var key:String=item[0]
		var b=button(hud,key,Rect2(item[1],Vector2(60,60)),func(): pass)
		b.button_down.connect(func():touch_keys[key]=true)
		b.button_up.connect(func():touch_keys[key]=false)
	button(hud,"STRIKE",Rect2(1100,570,150,75),strike)
	button(hud,"DODGE",Rect2(945,610,135,55),evade)
	button(hud,"DIVINE WAVE",Rect2(1050,490,200,55),wave)

func start() -> void:
	mode="game"
	paused=false
	menu.hide()
	hud.show()
	player.position=Vector3(0,0,3)
	player.rotation.y=PI
	yaw=0
	for t in targets:t.visible=true;t.set_meta("health",100)
	hits=0
	challenge=0

func lobby() -> void:
	mode="lobby"
	menu.show()
	hud.hide()
	player.position=Vector3.ZERO
	player.rotation=Vector3.ZERO
	paused=false
	save()

func save() -> void:
	var f=FileAccess.open("user://progress.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"strikes":strike_count}))

func strike() -> void:
	if mode!="game" or paused or attack>0:return
	attack=.6
	tone_left=.17
	strike_count+=1
	for t in targets:
		if t.visible and player.position.distance_to(t.position)<2.5:
			var health=int(t.get_meta("health"))-25
			t.set_meta("health",health)
			hits+=1
			if health<=0:t.hide();challenge+=1
	effect(player.position+Vector3.UP*.1,1.7)
	if challenge==3:save()

func evade() -> void:
	if stamina>=25 and dodge<=0 and not paused:
		dodge=.28
		stamina-=25

func wave() -> void:
	if special>0 or mode!="game" or paused:return
	special=6
	tone_left=.4
	effect(player.position+Vector3.UP*.1,6)
	for t in targets:
		if t.visible and player.position.distance_to(t.position)<6:
			t.set_meta("health",int(t.get_meta("health"))-50)
			hits+=1
			if int(t.get_meta("health"))<=0:t.hide();challenge+=1

func effect(p: Vector3, radius: float) -> void:
	var m=mat(Color("75eaff"))
	m.emission_enabled=true
	m.emission=Color("22aaff")
	m.emission_energy_multiplier=3
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring=torus(self,p,1,.035,m)
	ring.scale=Vector3.ONE*.1
	var tween=create_tween().set_parallel(true)
	tween.tween_property(ring,"scale",Vector3.ONE*radius,.55)
	tween.tween_property(m,"albedo_color:a",0.0,.55)
	tween.chain().tween_callback(ring.queue_free)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:paused=not paused
			KEY_J:strike()
			KEY_SPACE:evade()
			KEY_Q:wave()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:strike()
	if event is InputEventMouseMotion and event.button_mask!=0:yaw-=event.relative.x*.006
	if event is InputEventScreenDrag:yaw-=event.relative.x*.006

func held(code: Key, touch: String) -> float:
	return 1.0 if Input.is_physical_key_pressed(code) or touch_keys.get(touch,false) else 0.0

func pose(name: String, rotation: Vector3) -> void:
	if not skeleton:return
	var index=skeleton.find_bone(name)
	if index>=0:skeleton.set_bone_pose_rotation(index,rest_rotations[index]*Quaternion.from_euler(rotation))

func _process(dt: float) -> void:
	clock+=dt
	if playback:
		var count=playback.get_frames_available()
		for i in count:
			var v=sin(tone_phase)*.12*min(1.0,tone_left*6) if sound and tone_left>0 else 0.0
			playback.push_frame(Vector2(v,v))
			tone_phase+=TAU*(90+tone_left*500)/22050
			tone_left-=1.0/22050
	if mode=="lobby":
		camera.position=Vector3(0,1.40,4.45)
		camera.look_at(Vector3(0,1.05,0))
		if running:player.rotation.y+=dt*.45
	else:
		var movement=Vector3.ZERO
		if not paused:
			attack=max(0,attack-dt)
			dodge=max(0,dodge-dt)
			special=max(0,special-dt)
			stamina=min(100,stamina+dt*18)
			var input=Vector2(held(KEY_D,"D")-held(KEY_A,"A"),held(KEY_S,"S")-held(KEY_W,"W"))
			movement=Vector3(input.x,0,input.y).rotated(Vector3.UP,yaw).normalized()
			if dodge>0 and movement.length()<.1:movement=Vector3(0,0,-1).rotated(Vector3.UP,yaw)
			player.position+=movement*dt*(7.5 if dodge>0 else 2.8)
			var flat=Vector2(player.position.x,player.position.z)
			if flat.length()>12:flat=flat.normalized()*12;player.position.x=flat.x;player.position.z=flat.y
			if movement.length()>.1:player.rotation.y=lerp_angle(player.rotation.y,atan2(movement.x,movement.z),dt*12)
		camera.position=player.position+Vector3(sin(yaw)*distance,2.9,cos(yaw)*distance)
		camera.look_at(player.position+Vector3(0,1.1,0))
		running=movement.length()>.1
		status.text="SHIVA   •   STAMINA %d\nCourtyard trials  %d / 3   •   Hits %d\n%s" % [stamina,challenge,hits,"PAUSED" if paused else ("Trial complete • Return to the lobby" if challenge>=3 else "Approach the golden targets and strike")]
	var cycle=sin(clock*10)*.52 if mode=="game" and running else 0.0
	pose("thigh-1",Vector3(cycle,0,0));pose("thigh1",Vector3(-cycle,0,0))
	pose("shin-1",Vector3(max(0,-cycle)*.7,0,0));pose("shin1",Vector3(max(0,cycle)*.7,0,0))
	pose("chest",Vector3(0,sin(attack/.6*PI)*.55 if attack>0 else sin(clock*1.6)*.015,0))
	pose("arm-1",Vector3(-cycle*.2,0,-.12));pose("arm1",Vector3(cycle*.2,0,.12))
	var swing=sin(attack/.6*PI) if attack>0 else 0.0
	weapon.rotation.x=swing*1.22
	var grip=Vector3(-.553,1.146,.235)
	if skeleton:
		var hand=skeleton.find_bone("forearm-1")
		if hand>=0:
			var skinning=skeleton.get_bone_global_pose(hand)*skeleton.get_bone_global_rest(hand).affine_inverse()
			grip=player.to_local(skeleton.to_global(skinning*grip))
	weapon.position=grip-weapon.basis*Vector3(0,1.065,0)
	model.position.y=abs(cycle)*.025


