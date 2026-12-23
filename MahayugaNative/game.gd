extends Node3D

var guard=0.0
var counter_cd=0.0
var dais:Node3D
var field:Node3D
var director
var player: Node3D
var model: Node3D
var skeleton: Skeleton3D
const Motion=preload('res://motion.gd')
var animator
var weapon: Node3D
var camera: Camera3D
var ui: Control
var menu: Control
var hud: Control
var status: Label
var mode := "lobby"
var clock := 0.0
var yaw := 0.0
var attack := 0.0
var dodge := 0.0
var special := 0.0
var stamina := 100.0
var move_input := Vector2.ZERO
var touch_keys := {}

var running := false
var paused := false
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
	sky_material=ShaderMaterial.new()
	sky_material.shader=preload("res://horizon.gdshader")
	sky_material.set_shader_parameter("painting",load("res://assets/sky.png"))
	sky.sky_material=sky_material
	settings.sky=sky
	settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color=Color("a3b9e9")
	settings.ambient_light_energy=.24
	settings.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	settings.fog_enabled=true
	settings.fog_density=.019
	settings.fog_sky_affect=0.0
	settings.fog_light_color=Color("766084")
	settings.adjustment_enabled=true
	settings.adjustment_contrast=1.11
	settings.adjustment_saturation=1.06
	settings.glow_enabled=true
	env.environment=settings
	add_child(env)
	var sun := DirectionalLight3D.new()
	sunlight=sun
	sun.rotation_degrees=Vector3(-43,-28,0)
	sun.light_color=Color("ffe0b2")
	sun.light_energy=1.34
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=24
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-24,140,0)
	rim.light_color=Color("75b6ff")
	rim.light_energy=1.48
	add_child(rim)
	field=Node3D.new()
	add_child(field)
	var existing=get_children()
	build_world()
	for child in get_children():
		if child not in existing:child.reparent(field)
	shrine()
	player=Node3D.new()
	add_child(player)
	model=load("res://assets/shiva.glb").instantiate()
	player.add_child(model)
	skeleton=find_skeleton(model)
	weapon=load("res://assets/trident.glb").instantiate()
	player.add_child(weapon)
	weapon.position=Vector3(-.48,.08,.08)
	camera=Camera3D.new()
	camera.fov=43
	add_child(camera)
	if baking:
		set_process(false)
		for id in 7:
			var form=CAST[id].instantiate()
			add_child(form)
			dress(form,id)
			form.queue_free()
		await get_tree().process_frame
		print("BAKE_OK")
		get_tree().quit()
		return
	build_ui()
	director=preload("res://director.gd").new(ui,self)
	if "--verify" in OS.get_cmdline_user_args():
		set_process(false)
		await verify()
		return
	var stream := AudioStreamGenerator.new()
	stream.mix_rate=22050
	audio=AudioStreamPlayer.new()
	audio.stream=stream
	add_child(audio)
	audio.play()
	playback=audio.get_stream_playback()
	if "--smoke" in OS.get_cmdline_user_args():
		await get_tree().create_timer(3).timeout
		get_viewport().get_texture().get_image().save_png("user://lobby.png")
		start()
		await get_tree().create_timer(1.52).timeout
		get_viewport().get_texture().get_image().save_png("user://arrival.png")
		while director.active:await get_tree().process_frame
		await get_tree().create_timer(4).timeout
		get_viewport().get_texture().get_image().save_png("user://gameplay.png")
		print("FPS ",Engine.get_frames_per_second())
		print("SMOKE_OK skeleton=",skeleton!=null," enemies=",foes.size())
		for u in foes:u.node.queue_free()
		foes.clear()
		stage=3
		spawn_wave()
		await get_tree().create_timer(1.84).timeout
		get_viewport().get_texture().get_image().save_png("user://throne.png")
		while director.active:await get_tree().process_frame
		await get_tree().create_timer(2).timeout
		get_viewport().get_texture().get_image().save_png("user://boss.png")
		cast(1)
		await get_tree().create_timer(.22).timeout
		get_viewport().get_texture().get_image().save_png("user://strike.png")
		for sample in 4:
			await get_tree().create_timer(1.0).timeout
			print("BOSS_FPS ",Engine.get_frames_per_second())
		victory_scene()
		await get_tree().create_timer(1.66).timeout
		get_viewport().get_texture().get_image().save_png("user://fall.png")
		while director.active:await get_tree().process_frame
		print("FINALE ",mode," wins=",profile.wins)
		for id in [1,2,3]:
			select(id)
			await get_tree().create_timer(.55).timeout
			get_viewport().get_texture().get_image().save_png("user://hero%d.png" % id)
		get_tree().quit()


func find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:return n
	for child in n.get_children():
		var found=find_skeleton(child)
		if found:return found
	return null

func build_world() -> void:
	for i in range(4):cylinder(self,Vector3(0,-.3-i*.25,0),13+i*.35,13+i*.35,.3,stone,64)
	var tilemesh := BoxMesh.new()
	tilemesh.size=Vector3(.996,.12,.996)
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
		mm.set_instance_color(i,Color(.32,.28,.35).darkened(randf()*.2))
	var tiles := MultiMeshInstance3D.new()
	tiles.multimesh=mm
	var tilemat=ShaderMaterial.new()
	tilemat.shader=preload("res://basalt.gdshader")
	tilemat.set_shader_parameter("rock",load("res://assets/stone_diff.jpg"))
	tilemat.set_shader_parameter("relief",load("res://assets/stone_normal.jpg"))
	tiles.material_override=tilemat
	add_child(tiles)
	for r in [11.5,12.5]:torus(self,Vector3(0,.005,0),r,.025,metal)
	for i in range(24):
		var a=i*TAU/24
		var p=Vector3(sin(a)*12.5,0,cos(a)*12.5)
		var pillar=Node3D.new()
		add_child(pillar)
		pillar.position=p
		columns.append(pillar)
		cylinder(pillar,Vector3(0,.4,0),.32,.25,.8,stone,8)
		cylinder(pillar,Vector3(0,.85,0),.45,.45,.12,metal,12)
		cylinder(pillar,Vector3(0,1.03,0),.12,.25,.3,fire,8)
		sparks(pillar,Vector3.UP*1.14,Color("ff6d0d"),26,Vector3(.13,.01,.11),.57)
		if i%4==0:
			var l=OmniLight3D.new()
			l.position=Vector3.UP*1.3
			l.light_color=Color("ff8b38")
			l.light_energy=1.5
			l.omni_range=4
			pillar.add_child(l)

func shatter(origin,radius):
	for pillar in columns:
		if not pillar.visible or origin.distance_to(pillar.position)>radius:continue
		pillar.hide()
		if "--verify" in OS.get_cmdline_user_args():continue
		for k in 7:
			var piece=box(arena,pillar.position+Vector3.UP*.7,Vector3(.24,.18,.29),metal if k==1 else stone)
			var v=Vector3(cos(k*2.4),0,sin(k*2.4))*(1.0+k*.23)
			var tw=piece.create_tween()
			tw.tween_property(piece,"position",piece.position+v*.4+Vector3.UP*(.5+.08*k),.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(piece,"rotation",v*3,.25)
			tw.tween_property(piece,"position",pillar.position+v-Vector3.UP*.24,.54).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(piece.queue_free)

func style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(2)
	s.shadow_color=Color("07041c99")
	s.shadow_size=7
	s.set_corner_radius_all(13)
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

func effect(p: Vector3, radius: float) -> void:
	if "--verify" in OS.get_cmdline_user_args():return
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

func held(code: Key, touch: String) -> float:
	return 1.0 if Input.is_physical_key_pressed(code) or touch_keys.get(touch,false) else 0.0

func _process(dt: float) -> void:
	clock+=dt
	if playback:
		var count=playback.get_frames_available()
		for i in count:
			var v=sin(tone_phase)*.12*min(1.0,tone_left*6) if sound and tone_left>0 else 0.0
			if sound:
				music_time+=1.0/22050
				var beat=music_time*(2.4 if mode=="game" else 1.6)
				var note=NOTES[int(beat)%8]
				var t=fmod(beat,1.0)
				v+=.023*sin(TAU*73.415*music_time)+.035*sin(TAU*note*t*.5)*sin(PI*t)*exp(-2*t)
				if mode=="game":v+=.06*sin(102*t-30*t*t)*exp(-9*t)
			playback.push_frame(Vector2(v,v))
			tone_phase+=TAU*(90+tone_left*500)/22050
			tone_left-=1.0/22050
	if director.active:
		if director.play(camera,dt):end_sequence()
		return
	if mode=="lobby":
		camera.position=Vector3(.12,1.16,4.52)
		camera.look_at(Vector3(0,1.17,0))
		if running:player.rotation.y+=dt*.45
	elif mode=="game" and not paused:
		battle(dt)
	else:return
	animator.tick(dt,attack,.56 if hero==2 else .44,combo,jump/.72,dodge/.33)

const NOTES=[146.83,220.0,293.66,261.63,220.0,196.0,164.81,196.0]
const NAMES=["Shiva","Vishnu","Hanuman","Durga"]
const ROLES=["Guardian","Protector","Vanguard","Huntress"]
const SKILLS=["Divine ward","Healing tide","Earthbreaker","Flame surge"]
const SUPER=["Tandava","Sudarshana","Mountain fall","Shakti"]
const LIFE=[260,195,230,185]
const POWER=[27,21,36,30]
const REACH=[3.2,8.0,2.9,3.7]
const SKIN=["5777da","359adb","b76639","cc8964","603e61","863537","632747"]
const CLOTH=["","1544ab","bc2417","c10d25","251933","362644","710f26"]
const CHAPTER=["The outer gate","The archers of Lanka","The gatekeeper","Ravana"]
const FILE="user://campaign.json"
var profile={"relics":[false,false,false,false],"equipped":-1,"hero":0,"gold":100,"gems":0,"xp":0,"open":0,"wins":0,"kills":0,"rank":[0,0,0,0],"potions":2,"quest":false,"day":"","sound":true,"lite":false,"best":0}
var hero=0
var hp=0
var maximum=0
var energy=0
var shield=0.0
var jump=0.0
var combo=0
var chain=0.0
var stage=0
var phase=1
var foes=[]
var friends=[]
var locked=true
var arena:Node3D
var gauges=[]
var actions=[]
var banner:Label
var notice:Label
var message_time=0.0
var elapsed=0.0
var radar:Control
var stick:Control
var finger=-1
var pitch=0.0
var testing="--verify" in OS.get_cmdline_user_args() or "--smoke" in OS.get_cmdline_user_args()
var portrait=preload("res://assets/lobby.jpg")
var hazard:StandardMaterial3D
var flash:ColorRect
var combo_text:Label

func load_profile():
	if not testing and FileAccess.file_exists(FILE):
		var data=JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if data is Dictionary:
			profile.merge(data,true)
			for i in int(profile.open):profile.relics[i]=true
	hero=int(profile.hero)
	sound=profile.sound
	get_viewport().scaling_3d_scale=.73 if profile.lite else 1.0

func save():
	var f=FileAccess.open("user://trial-test.json" if testing else FILE,FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(profile))

func sphere(parent,p,s,m):
	var shape=SphereMesh.new()
	shape.radial_segments=12
	shape.rings=7
	var obj=mesh(parent,shape,p,m)
	obj.scale=s
	return obj

var sky_material:ShaderMaterial
var columns=[]
var baking="--bake" in OS.get_cmdline_user_args() and not OS.has_feature("template")
const CAST=[
	preload("res://assets/shiva_master.glb"),
	preload("res://assets/vishnu_master.glb"),
	preload("res://assets/hanuman_master.glb"),
	preload("res://assets/durga_master.glb"),
	preload("res://assets/shiva.glb"),
	preload("res://assets/shiva.glb"),
	preload("res://assets/ravana_master.glb")]
var variants={}
const Anatomy=preload("res://anatomy.gd")

func fitted_mesh(src,id):
	if variants.has(id):return variants[id]
	var path="res://assets/form_%d.res" % id
	if not baking and ResourceLoader.exists(path):
		variants[id]=load(path)
		return variants[id]
	# Store the bind pose coordinates separately from the animated surface.
	var armour_mesh=ArrayMesh.new()
	for i in src.get_surface_count():
		var arrays=src.surface_get_arrays(i)
		var material=src.surface_get_material(i)
		if id in [0,1,2,3,6]:
			var coords=PackedVector2Array()
			for v in arrays[Mesh.ARRAY_VERTEX]:coords.append(Vector2(v.x,v.y))
			arrays[Mesh.ARRAY_TEX_UV2]=coords
		elif material and material.resource_name=="Indigo skin":
			Anatomy.rebuild(arrays,id)
		elif material and material.resource_name in ["Rudraksha","Antique gold"]:
			var points=arrays[Mesh.ARRAY_VERTEX]
			for j in points.size():
				var v=points[j]
				if v.y>1.13 and v.y<1.647:
					points[j]=Anatomy.sculpt(v,id)
					if material.resource_name=="Rudraksha":points[j].z+=.017
			arrays[Mesh.ARRAY_VERTEX]=points
		armour_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		armour_mesh.surface_set_material(i,material)
	if baking:
		var result=ResourceSaver.save(armour_mesh,path,ResourceSaver.FLAG_COMPRESS)
		assert(result==OK)
	variants[id]=armour_mesh
	return armour_mesh

func dress(body,id):
	for part in body.find_children("*","MeshInstance3D",true,false):
		part.mesh=fitted_mesh(part.mesh,id)
		if baking:continue
		for i in part.mesh.get_surface_count():
			var original=part.mesh.surface_get_material(i)
			if not original:continue
			match original.resource_name:
				"Indigo skin":
					var fitted=ShaderMaterial.new()
					fitted.shader=preload("res://armour.gdshader")
					fitted.set_shader_parameter("skin_color",Color(SKIN[id]))
					fitted.set_shader_parameter("fabric",Color(CLOTH[id] if id else "a61a04"))
					fitted.set_shader_parameter("sleeves",id not in [0,2,6])
					fitted.set_shader_parameter("demon",id>=4)
					fitted.set_shader_parameter("detail",preload("res://assets/brocade.png"))
					part.set_surface_override_material(i,fitted)
				"Tiger hide","Temple gold","Antique gold","Crimson silk","Garnet","Enamel":
					if id in [4,5] or (id==0 and original.resource_name=="Tiger hide"):continue
					var ornament=ShaderMaterial.new()
					ornament.shader=preload("res://weave.gdshader")
					ornament.set_shader_parameter("brocade",preload("res://assets/brocade.png"))
					ornament.set_shader_parameter("gilt",original.resource_name in ["Temple gold","Antique gold"])
					ornament.set_shader_parameter("cloth_color",Color("122778" if original.resource_name=="Enamel" else (CLOTH[id] if id else "ac1210")))
					part.set_surface_override_material(i,ornament)
	if id==0 or (baking and id!=6):return
	var head=Vector3(0,1.82,0)
	var silk=mat(Color(CLOTH[id] if id else "a61a04"))
	if id==3:
		for row in 4:
			torus(body,Vector3(0,.465+row*.039,0),.379-row*.013,.009,metal)
		cylinder(body,Vector3(0,.75,0),.37,.18,.64,silk)
		cylinder(body,Vector3(0,.45,0),.38,.37,.045,metal)
	if id==1:
		for row in 3:
			torus(body,Vector3(0,1.27+row*.09,0),.241,.013,metal).scale.z=.82
		torus(body,head+Vector3(0,0,-.152),.243,.008,fire).rotation.x=PI/2
	if id in [4,5]:

		for s in [-1,1]:
			sphere(body,Vector3(s*.24,1.51,0),Vector3(.24,.18,.32),metal)
			if id>=4:cylinder(body,head+Vector3(s*.125,.13,0),.052,0,.22,metal,8).rotation.z=-s*.45
	if id in [4,5]:
		cylinder(body,head+Vector3.UP*.11,.155,.128,.17,metal,10)
		cylinder(body,head+Vector3.UP*.265,.105,0,.2,metal,10)
	else:
		for row in 3:
			torus(body,head+Vector3(0,.077+row*.046,.066),.156-row*.012,.01,metal)
		cylinder(body,head+Vector3(0,.137,.066),.15,.076,.172,silk,18)
	if id==6:
		var obsidian=mat(Color("22131b"),.51,.36)
		var ruby=mat(Color("ff1604"))
		ruby.emission_enabled=true
		ruby.emission=Color("ff0900")
		ruby.emission_energy_multiplier=5
		for side in [-1,1]:
			sphere(body,Vector3(side*.038,1.79,.18),Vector3(.037,.014,.017),ruby)
			sphere(body,Vector3(side*.042,1.739,.176),Vector3(.12,.025,.034),dark).rotation.z=-side*.31
			for k in 4:
				var plate=sphere(body,Vector3((.31+.028*k)*side,1.55-.038*k,0),Vector3(.392-k*.015,.145,.5),metal if k%2==0 else obsidian)
				plate.rotation.z=side*.21
			for k in 5:
				var x=(k+1)*.15*side
				if side==1 and k==4:continue
				var y=1.615-.023*k
				var collar=cylinder(body,Vector3(x,y,-.027*k),.106,.078,.165,obsidian,10)
				collar.rotation.z=-.15*side
				var overlap=sphere(body,Vector3(x,y-.061,-.027*k),Vector3(.315,.127,.26),metal)
				overlap.rotation.z=-.14*side
				torus(body,Vector3(x,y-.04,-.027*k),.096,.009,metal)
			for k in 9:
				var angle=k*.14
				var jewel=sphere(body,Vector3(side*(.035+.277*sin(angle)),1.27+.245*(1-cos(angle)),.249-.073*sin(angle)),Vector3(.047,.042,.032),metal)
		for k in 7:
			var beard=cylinder(body,Vector3((k-3)*.019,1.674+.011*abs(k-3),.154),.002,.023,.113-.016*abs(k-3),dark,6)
			beard.rotation.x=-.27
		sphere(body,Vector3(0,1.27,.253),Vector3(.107,.134,.045),metal)
		sphere(body,Vector3(0,1.27,.27),Vector3(.071,.099,.041),ruby)
		var face
		var path="res://assets/crown_faces.res"
		if not baking and ResourceLoader.exists(path):
			face=load(path)
		else:
			face=ArrayMesh.new()
			var src=body.find_children("*","MeshInstance3D",true,false)[0].mesh
			for i in src.get_surface_count():
				var material=src.surface_get_material(i)
				if not material or material.resource_name not in ["Indigo skin","Matted black hair","Ivory","Eyes","Temple gold","Garnet","Shadow"]:continue
				var data=src.surface_get_arrays(i)
				var points=data[Mesh.ARRAY_VERTEX]
				var indices=data[Mesh.ARRAY_INDEX]
				var surface=SurfaceTool.new()
				surface.begin(Mesh.PRIMITIVE_TRIANGLES)
				var count=0
				for f in range(0,indices.size(),3):
					var height=points[indices[f]].y
					if height<1.642 or height>2.26 or abs(points[indices[f]].x)>.173:continue
					if points[indices[f]].z<-.045:continue
					for k in 3:
						var v=indices[f+k]
						surface.set_normal(data[Mesh.ARRAY_NORMAL][v])
						surface.add_vertex(points[v]-head)
					count+=1
				if count:
					surface.set_material(mat(Color("633235")) if material.resource_name=="Indigo skin" else (ruby if material.resource_name=="Ivory" else material))
					surface.index()
					surface.commit(face)
			if baking:
				var result=ResourceSaver.save(face,path,ResourceSaver.FLAG_COMPRESS)
				assert(result==OK)
				return
		for offset in range(-5,5):
			if offset==0:continue
			var p=head+Vector3(offset*.15,-.024*abs(offset),-.027*abs(offset))
			var copy=mesh(body,face,p,null)
			copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			copy.rotation.y=offset*.12
			copy.scale=Vector3.ONE*(.76-.028*abs(offset))
			torus(copy,Vector3(0,.093,.055),.137,.011,metal)

	# Bind crowns, fitted armour and the additional faces to moving joints.
	var sk=find_skeleton(body)
	var mounts={}
	for obj in body.get_children():
		if not obj is MeshInstance3D:continue
		var joint="head" if obj.position.y>1.62 or (id==6 and abs(obj.position.x)>.44) else ("chest" if obj.position.y>1.13 else "hips")
		if not mounts.has(joint):
			var anchor=BoneAttachment3D.new()
			sk.add_child(anchor)
			anchor.bone_name=joint
			mounts[joint]=anchor
		var local=sk.get_bone_global_rest(sk.find_bone(joint)).affine_inverse()*obj.transform
		obj.reparent(mounts[joint],false)
		obj.transform=local

func arm(parent,id):
	var w=Node3D.new()
	parent.add_child(w)
	if id==6:
		cylinder(w,Vector3(0,1.07,0),.026,.024,.49,metal,10)
		sphere(w,Vector3(0,1.26,0),Vector3(.43,.092,.097),metal)
		var blade=mat(Color("97a0af"),.81,.21)
		cylinder(w,Vector3(0,1.64,0),.086,.061,.73,blade,4).scale.z=.31
		cylinder(w,Vector3(0,2.113,0),.061,0,.22,blade,4).scale.z=.31
		cylinder(w,Vector3(0,1.65,.023),.008,.003,.74,fire,6)
	elif id in [0,3]:
		w.add_child(preload("res://assets/trident.glb").instantiate())
	elif id==1:
		torus(w,Vector3(0,1.3,0),.26,.04,metal).rotation.x=PI/2
		torus(w,Vector3(0,1.3,0),.3,.013,fire).rotation.x=PI/2
	else:
		cylinder(w,Vector3(0,1.29,0),.027,.032,.94,metal,10)
		if id in [2,5]:
			sphere(w,Vector3(0,1.75,0),Vector3(.38,.46,.38),metal)
			torus(w,Vector3(0,1.75,0),.19,.018,fire)
		else:cylinder(w,Vector3(0,1.82,0),.09,0,.52,metal,6)
	return w

func select(id):
	hero=id
	profile.hero=id
	model.queue_free()
	weapon.queue_free()
	model=CAST[id].instantiate()
	player.add_child(model)
	skeleton=find_skeleton(model)
	dress(model,id)
	weapon=arm(player,id)
	animator=Motion.new(player,model,weapon,id)
	player.scale=Vector3(.84,1,.9) if id==3 else Vector3.ONE
	lobby()

func unit(id,p,life,scale_factor):
	if id>=4:life=int(life*(1+mission*.24))
	var n=Node3D.new()
	arena.add_child(n)
	n.position=p
	n.scale=Vector3.ONE*scale_factor
	var body=CAST[id].instantiate()
	n.add_child(body)
	dress(body,id)
	var w=arm(n,id)
	w.position=Vector3(-.55,.08,.235)
	var tag=Label3D.new()
	tag.position.y=2.24
	tag.font_size=26
	tag.visible=id==4
	tag.pixel_size=.006
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate=Color("80e9ff") if id<4 else Color("ffbd88")
	n.add_child(tag)
	var u={"motion":Motion.new(n,body,w,id),"node":n,"id":id,"hp":life,"max":life,"cd":.7+randf(),"wind":0.0,"ring":null,"radius":0.0,"tag":tag,"w":w,"rig":find_skeleton(body),"swing":0.0,"count":0,"archer":false}
	(friends if id<4 else foes).append(u)
	return u

func announce(msg):
	notice.text=msg
	message_time=2.2

func spawn_wave():
	phase=1
	match stage:
		0,1:
			for i in range(3+stage):
				var u=unit(4,Vector3((i-1.5)*2,0,-4+i%2),240+stage*80,.93)
				u.archer=stage==1 and i%2==0
		2:
			unit(5,Vector3(0,0,-3),1450,1.48)
			for side in [-1,1]:unit(4,Vector3(side*4,0,-4),270,1)
		3:
			unit(6,Vector3(0,0,-3),4300,2.1)
	if mission==2:
		capture=0
		if not seal:seal=torus(arena,Vector3.UP*.07,4.5,.06,fire)
		seal.show()
	announce(RULES[mission] if stage==0 else CHAPTER[stage].to_upper())
	yaw=0
	player.position=Vector3(0,0,4)
	for i in friends.size():
		friends[i].node.position=Vector3((i-1)*2.5,0,5.6)
		if friends[i].hp>0:friends[i].hp=min(110,friends[i].hp+35)
	hp=min(maximum,hp+35)

	if stage in [0,3] and "--verify" not in OS.get_cmdline_user_args():
		begin_sequence()

func begin_sequence():
	mode="cinematic"
	hud.hide()
	finger=-1
	move_input=Vector2.ZERO
	if stage==3:
		director.begin(foes[0].node,foes[0].motion,true,"RAVANA   /   LORD OF LANKA","Ten crowns. One throne. Break his guard before the courtyard falls.")
	else:
		for a in friends:a.node.rotation.y=PI
		director.begin(player,animator,false,NAMES[hero].to_upper()+"   /   "+MISSIONS[mission],RULES[mission])
	director.play(camera,0.)

func end_sequence():
	var ending=director.ending
	director.end(camera)
	mode="game"
	if ending:
		player.show()
		foes[0].node.hide()
		camera.position=player.position+Vector3(1,1.52,4.8).rotated(Vector3.UP,player.rotation.y)
		camera.look_at(player.position+Vector3.UP)
		finish(true)
		return
	hud.show()
	battle(0.)

func victory_scene():
	var boss=foes[0]
	mode="cinematic"
	hud.hide()
	boss.node.show()
	for ally in friends:ally.node.hide()
	player.hide()
	director.begin(boss.node,boss.motion,true,"THE FALL OF LANKA","The crowns fall silent. The siege is over.")
	director.ending=true
	director.length=2.65
	director.play(camera,0.)

func closest(p,units):
	var best=null
	var d=INF
	for u in units:
		if u.hp<=0:continue
		var dist=p.distance_squared_to(u.node.position)
		if dist<d:
			d=dist
			best=u
	return best

func hurt(u,amount):
	if u.hp<=0 or amount<=0:return
	u.motion.recoil=1
	u.hp=max(0,u.hp-amount)
	var p=u.node.position+Vector3.UP*1.55
	var t=Label3D.new()
	arena.add_child(t)
	t.position=p
	t.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	t.text=str(amount)
	t.modulate=Color("ffe099")
	t.font_size=58
	var tween=t.create_tween()
	tween.tween_property(t,"position:y",p.y+.92,.52)
	tween.tween_callback(t.queue_free)
	if u.hp==0:
		if u.ring:u.ring.queue_free()
		u.node.hide()
		if u.id>=4:
			profile.kills+=1
			profile.gold+=6
			profile.xp+=5
			effect(u.node.position,.8)

func cast(kind):
	if mode!="game" or paused:return
	if kind==0 and attack>0:return
	if kind==1 and special>0:return
	if kind==2 and energy<100:return
	var victim=closest(player.position,foes)
	if not victim:return
	var dir=victim.node.position-player.position
	player.rotation.y=atan2(dir.x,dir.z)
	var power=attack_power()
	var radius=REACH[hero]
	if kind==0:
		combo=combo%3+1 if chain>0 else 1
		chain=1.15
		if combo==3:power*=2
		if hero==1:
			var disk=torus(arena,player.position+Vector3.UP*1.25,.28,.035,fire)
			var tw=disk.create_tween()
			tw.tween_property(disk,"position",disk.position+dir.limit_length(radius),.21)
			tw.tween_callback(disk.queue_free)
	elif kind==1:
		special=5.5 if profile.equipped==2 else 7
		radius=6
		power*=2
		announce(SKILLS[hero])
		match hero:
			0:shield=3
			1:
				hp=min(maximum,hp+50)
				for ally in friends:
					if ally.hp>0:ally.hp=min(110,ally.hp+38)
			2:
				for enemy in foes:enemy.cd+=1.4
			3:power*=2
	else:
		energy=0
		radius=24
		power*=6
		shield=2
		announce(SUPER[hero])
	attack=.44 if hero!=2 else .56
	tone_left=.16+kind*.18
	slash(kind)
	shatter(player.position,min(radius,6.0))
	for u in foes:
		if u.hp>0 and player.position.distance_to(u.node.position)<=radius:
			if kind==0 and hero==1 and u!=victim:continue
			hurt(u,power)
			if kind!=2:energy=min(100,energy+8)
	effect(player.position+Vector3.UP*.13,1.9 if kind==0 else radius)

func update_unit(u,dt):
	var n=u.node
	var ally=u.id<4
	var target=closest(n.position,foes) if ally else null
	if ally and not target:return
	var dest=target.node.position if ally else player.position
	dest.y=0
	var dir=dest-n.position
	var reach=2.1 if ally else (14.0 if u.archer else [2.2,3.1,4.2][u.id-4])
	var moving=dir.length()>reach and u.wind<=0
	n.rotation.y=lerp_angle(n.rotation.y,atan2(dir.x,dir.z),dt*8)
	u.cd-=dt
	u.swing=max(0,u.swing-dt)
	u.motion.tick(dt,u.swing,.39,u.count,0,0,u.wind)
	u.tag.text=str(u.hp)
	if moving:n.position+=dir.normalized()*dt*(2.65 if ally else 1.65+phase*.28)
	if u.wind>0:
		u.wind-=dt
		if u.wind<=0:
			var p=u.ring.position
			shatter(p,u.radius)
			u.ring.queue_free()
			u.ring=null
			u.swing=.39
			effect(p,u.radius)
			var damage=[13,25,28+phase*6][u.id-4]
			if player.position.distance_to(p)<u.radius and guard>0:
				energy=min(100,energy+25)
				hurt(u,POWER[hero]*3)
				shield=.85
				guard=0
				announce("Counter   •   +25 charge")
				slash(1)
			elif player.position.distance_to(p)<u.radius and dodge<=0 and shield<=0 and jump<.25:
				hp=max(0,hp-damage)
				animator.recoil=1
				flash.color.a=.35
				tone_left=.32
			for a in friends:
				if a.node.position.distance_to(p)<u.radius:hurt(a,int(damage*.55))
			u.cd=1.6-phase*.27
	elif u.cd<=0 and not moving:
		if ally:
			hurt(target,min(target.hp-1,6+u.id))
			u.cd=1.45
			u.swing=.39
		else:
			u.count+=1
			u.wind=.94-phase*.09
			var slam=u.id==6 and u.count%2==0
			u.radius=5.6 if slam else [1.65,2.5,2.8][u.id-4]
			var center=n.position if slam else dest
			u.ring=torus(arena,center+Vector3.UP*.065,u.radius,.068,hazard)
			if u.id==6:announce("Shockwave • Jump!" if slam else "Hellfire • Dodge!")
	for other in friends+foes:
		if other==u or other.hp<=0:continue
		var diff=n.position-other.node.position
		if diff.length()<1.05 and u.wind<=0:n.position+=diff.normalized()*dt*1.5
	n.position=n.position.limit_length(11.8)



func panel(parent,x,y,w,h):
	var p=Panel.new()
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	p.add_theme_stylebox_override("panel",style(Color("100e22e8"),gold))
	parent.add_child(p)
	return p

func art(parent,region,rect):
	var atlas=AtlasTexture.new()
	atlas.atlas=portrait
	atlas.region=region
	var pic=TextureRect.new()
	if region.size.x>500 or region.size.y==55:
		var fade=ShaderMaterial.new()
		fade.shader=preload("res://crest.gdshader")
		fade.set_shader_parameter("bounds",Vector4(region.position.x/1600.0,region.position.y/900.0,region.size.x/1600.0,region.size.y/900.0))
		pic.material=fade
	pic.texture=atlas
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.position=rect.position
	pic.size=rect.size
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(pic)

func clear(parent):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func lobby():
	player.show()
	sky_material.set_shader_parameter("war",false)
	dais.show()
	field.hide()
	sunlight.light_color=Color("ffe0b2")
	impact=null
	seal=null
	if arena:arena.queue_free()
	arena=null
	foes.clear()
	friends.clear()
	mode="lobby"
	paused=false
	hud.hide()
	menu.show()
	clear(menu)
	player.position=Vector3.ZERO
	jump=0
	player.rotation=Vector3(0,.36,0)
	model.position.y=0
	running=false
	attack=0
	save()
	art(menu,Rect2(495,0,563,194),Rect2(456,0,368,127))
	panel(menu,30,30,288,92)
	art(menu,Rect2(1156+hero*79,388,76,86),Rect2(39,36,70,79))
	label(menu,"Player001   •   Lv. %d\n%d / 100 XP" % [1+int(profile.xp/100),int(profile.xp)%100],Vector2(128,43),20,gold)
	panel(menu,927,30,323,55)
	label(menu,"%d  GOLD      %d  GEMS" % [profile.gold,profile.gems],Vector2(956,42),20,gold)
	for i in 7:
		var choice=["PLAY","UPGRADES","INVENTORY","QUESTS","SETTINGS","CONTROLS","RELICS"][i]
		var btn=button(menu,choice,Rect2(35,154+i*68,290 if i==0 else 246,60),start if i==0 else page.bind(choice))
		if i==0:
			btn.add_theme_stylebox_override("normal",style(Color("9e450a"),Color("ffdf79")))
			btn.add_theme_font_size_override("font_size",26)
		frame(btn,i==0)
		if i<4:
			var y=[205,464,531,596][i]
			var x=[40,51,50,52][i]
			art(btn,Rect2(x,y,72,55),Rect2(12,6,50,48))
	panel(menu,882,164,366,230)
	label(menu,"CHOOSE YOUR HERO",Vector2(946,178),21,gold)
	for i in 4:
		var btn=button(menu,"",Rect2(897+i*86,224,78,93),select.bind(i))
		art(btn,Rect2(1156+i*79,388,76,86),Rect2(3,4,72,85))
		if i==hero:btn.add_theme_stylebox_override("normal",style(gold,Color.WHITE))
	label(menu,"%s   •   %s   •   Rank %d\n%d HP     %d ATK     %s" % [NAMES[hero],ROLES[hero],profile.rank[hero]+1,max_life(),attack_power(),SKILLS[hero]],Vector2(906,327),17)
	panel(menu,914,420,334,211)
	art(menu,Rect2(1213,515,344,137),Rect2(922,429,318,119))
	frame(button(menu,"MISSIONS   /   %02d" % (mission+1),Rect2(940,556,284,58),campaign),true)
	if mission>0:
		panel(menu,922,429,318,72)
		label(menu,MISSIONS[mission],Vector2(942,447),23,gold)
	label(menu,MISSIONS[mission],Vector2(926,645),19,gold)
	button(menu,"Turn   •   "+NAMES[hero],Rect2(519,635,242,53),func():running=not running)
	label(menu,"Victories  %d     •     Defeated  %d" % [profile.wins,profile.kills],Vector2(40,651),18,gold)

func page(title):
	lobby()
	if title=="RELICS":
		relic_screen()
		return
	var p=panel(menu,311,152,650,464)
	label(p,title,Vector2(40,29),30,gold)
	button(p,"BACK",Rect2(476,380,145,56),lobby)
	var info=""
	var action=""
	var available=false
	match title:
		"UPGRADES":
			var cost=80+40*profile.rank[hero]
			info="%s   •   Rank %d / 10\n\nEach rank adds 12 health and 4 attack.\nBalance   %d gold" % [NAMES[hero],profile.rank[hero]+1,profile.gold]
			action="Upgrade   •   %d gold" % cost if profile.rank[hero]<9 else "Max rank"
			available=profile.gold>=cost and profile.rank[hero]<9
		"INVENTORY":
			info="Healing potions   × %d\n\nRestores 75 health in battle.\nBalance   %d gold    •    %d gems" % [profile.potions,profile.gold,profile.gems]
			action="Buy potion   •   30 gold"
			available=profile.gold>=30
			button(p,"Buy 3   •   1 gem",Rect2(365,278,232,60),purchase.bind("gems")).disabled=profile.gems<1
		"QUESTS":
			info="Break the siege    •    %d / 10 enemies\nConquer Lanka    •    %d victories\nBest clear    •    %s" % [min(profile.kills,10),profile.wins,("%d s" % profile.best) if profile.best else "—"]
			action="Claim 100 gold" if not profile.quest else "Reward claimed"
			available=profile.kills>=10 and not profile.quest
			button(p,"Daily   •   1 potion",Rect2(365,278,232,60),purchase.bind("daily")).disabled=profile.day==Time.get_date_string_from_system()
		"SETTINGS":
			info="Sound and rendering   •   30 FPS target"
			action="Sound   "+("ON" if sound else "OFF")
			available=true
			button(p,"Light" if profile.lite else "Full resolution",Rect2(365,278,232,60),purchase.bind("lite"))
		"CONTROLS":
			info="WASD or left stick    •    Drag to look    •    L lock\nJ or click to strike    •    Chain 3 for double damage\nQ skill    •    R ultimate at 100 charge    •    H potion\nSpace dodge    •    F jump    •    Shift sprint\nE counter just before impact   •   T revive for 1 potion\nEsc pause    •    Evade the red rings before impact.\n\n%s     /     %s" % [SKILLS[hero],SUPER[hero]]
	label(p,info,Vector2(40,104),19)
	if action:button(p,action,Rect2(40,278,300,60),purchase.bind(title)).disabled=not available

func purchase(item):
	var dest=item
	match item:
		"UPGRADES":
			var cost=80+40*profile.rank[hero]
			if profile.gold>=cost and profile.rank[hero]<9:
				profile.gold-=cost
				profile.rank[hero]+=1
		"INVENTORY":
			if profile.gold>=30:
				profile.gold-=30
				profile.potions+=1
		"gems":
			dest="INVENTORY"
			if profile.gems>=1:
				profile.gems-=1
				profile.potions+=3
		"QUESTS":
			if not profile.quest and profile.kills>=10:
				profile.gold+=100
				profile.quest=true
		"daily":
			dest="QUESTS"
			var today=Time.get_date_string_from_system()
			if profile.day!=today:
				profile.day=today
				profile.potions+=1
		"SETTINGS":
			sound=not sound
			profile.sound=sound
		"lite":
			dest="SETTINGS"
			profile.lite=not profile.lite
			get_viewport().scaling_3d_scale=.73 if profile.lite else 1.0
	page(dest)

func build_ui():
	var canvas=CanvasLayer.new()
	add_child(canvas)
	ui=Control.new()
	canvas.add_child(ui)
	menu=Control.new()
	hud=Control.new()
	ui.add_child(hud)
	ui.add_child(menu)
	for node in [ui,menu,hud]:
		node.size=Vector2(1280,720)
		node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flash=ColorRect.new()
	flash.size=ui.size
	flash.color=Color(1,0,0,0)
	flash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	panel(hud,22,20,309,126)
	status=label(hud,"",Vector2(38,29),18,gold)
	for i in 4:
		var g=ProgressBar.new()
		g.position=Vector2(39,65+i*24) if i<3 else Vector2(397,42)
		g.size=Vector2(270 if i<3 else 482,14)
		g.show_percentage=false
		var track=StyleBoxFlat.new()
		track.bg_color=Color("291e2b")
		g.add_theme_stylebox_override("background",track)
		g.add_theme_stylebox_override("fill",StyleBoxFlat.new())
		g.get_theme_stylebox("fill").bg_color=Color(["df4149","53d6a3","459ffd","bd202c"][i])
		hud.add_child(g)
		g.size.y=13
		gauges.append(g)
	banner=label(hud,"",Vector2(397,8),21,gold)
	notice=label(hud,"",Vector2(0,649),21)
	notice.size.x=1280
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	combo_text=label(hud,"",Vector2(35,159),18)
	radar=panel(hud,1104,20,150,150)
	radar.draw.connect(draw_map)
	stick=Control.new()
	stick.position=Vector2(142,562)
	stick.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(stick)
	stick.draw.connect(draw_stick)
	var cmds=[["Strike",1095,522,162,162,cast.bind(0)],["Skill",983,552,100,100,cast.bind(1)],["Ultimate",1055,388,131,131,cast.bind(2)],["Dodge",856,596,108,108,evade],["Jump",746,596,101,101,leap],["Potion",1172,302,91,91,heal],["Lock",1104,182,150,56,toggle_lock],["Pause",949,29,134,57,pause_game],["Counter",902,457,140,60,parry],["Revive",1010,300,150,58,revive]]
	for c in cmds:
		var b=button(hud,c[0],Rect2(c[1],c[2],c[3],c[4]),c[5])
		b.focus_mode=Control.FOCUS_NONE
		actions.append(b)
	for i in actions.size():
		if i>=6:frame(actions[i],false)
		else:medallion(actions[i],i)
	hazard=mat(Color("ff1515"))
	hazard.emission_enabled=true
	hazard.emission=Color("ff1200")
	hazard.emission_energy_multiplier=3
	load_profile()
	select(hero)

func draw_map():
	var mid=Vector2(75,75)
	radar.draw_arc(mid,68,0,TAU,64,gold,1.5)
	for u in friends+foes+[{"node":player,"hp":hp,"id":-1}]:
		if u.hp<=0:continue
		var v=u.node.position.rotated(Vector3.UP,-yaw)
		radar.draw_circle(mid+Vector2(v.x,v.z)*5.4,5 if u.id<0 else 3,Color.WHITE if u.id<0 else (Color.CYAN if u.id<4 else Color.ORANGE_RED))

func draw_stick():
	stick.draw_circle(Vector2.ZERO,96,Color("100e22aa"))
	stick.draw_arc(Vector2.ZERO,96,0,TAU,64,gold,3)
	stick.draw_circle(move_input*63,34,Color("e8c78daf"))

func start():
	player.show()
	for pillar in columns:pillar.show()
	sky_material.set_shader_parameter("war",true)
	dais.hide()
	field.show()
	if arena:arena.queue_free()
	impact=null
	storm=3
	sunlight.light_color=Color(["ffe0b2","ff9165","94bdff","ed79a2"][mission])
	arena=Node3D.new()
	add_child(arena)
	foes.clear()
	friends.clear()
	menu.hide()
	hud.show()
	mode="game"
	guard=0
	counter_cd=0
	paused=false
	stage=0
	maximum=max_life()
	hp=maximum
	energy=0
	stamina=100
	attack=0
	special=0
	dodge=0
	jump=0
	chain=0
	shield=0
	elapsed=0
	pitch=0
	locked=true
	player.rotation.y=PI
	for i in 4:
		if i!=hero and mission!=3:unit(i,Vector3.ZERO,110,.92)
	spawn_wave()

func pause_game():
	if mode!="game":return
	paused=not paused
	if paused:overlay("PAUSED","Red rings mark incoming strikes. Jump or dodge.")
	else:
		menu.hide()
		hud.show()

func overlay(title,msg):
	hud.hide()
	move_input=Vector2.ZERO
	finger=-1
	clear(menu)
	menu.show()
	var p=panel(menu,313,202,654,305)
	label(p,title,Vector2(50,37),32,gold)
	label(p,msg,Vector2(50,110),19)
	button(p,"Resume" if paused else "Replay",Rect2(50,205,251,62),pause_game if paused else start)
	button(p,"Lobby",Rect2(349,205,251,62),lobby)

func finish(won):
	if mode!="game":return
	mode="result"
	if won:
		profile.relics[mission]=true
		profile.open=max(profile.open,min(3,mission+1))
		profile.gold+=150+mission*75
		profile.gems+=2
		profile.xp+=100
		profile.wins+=1
		if not profile.best or elapsed<profile.best:profile.best=ceil(elapsed)
	save()
	overlay("LANKA LIBERATED" if won else "DEFEAT",("+%d gold     +2 gems     +100 XP     •     %d seconds" % [150+mission*75,elapsed]+"\nRelic available    •    "+RELICS[mission]) if won else "Your earned gold and experience are safe.")

func evade():
	if stamina>=25 and dodge<=0:
		dodge=.33
		stamina-=25

func leap():
	if jump<=0:jump=.72

func parry():
	if mode!="game" or paused or counter_cd>0 or stamina<20:return
	stamina-=20
	guard=.36
	counter_cd=1.6
	effect(player.position+Vector3.UP*.9,1.15)

func fallen():
	for a in friends:
		if a.hp==0:return a
	return null

func revive():
	var a=fallen()
	if mode!="game" or paused or not a or profile.potions<=0:return
	profile.potions-=1
	a.node.position=(player.position+Vector3.RIGHT).limit_length(11.5)
	a.node.show()
	a.hp=75
	a.cd=.3
	announce(NAMES[a.id]+" returns")
	save()

func heal():
	if profile.potions>0 and hp<maximum:
		hp=min(maximum,hp+75)
		profile.potions-=1
		save()

func toggle_lock():
	locked=not locked

func _input(e):
	if mode=="cinematic":
		if (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]) or (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			get_viewport().set_input_as_handled()
			end_sequence()
		return
	if mode!="game":return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		pause_game()
		return
	if paused:return
	if e is InputEventScreenTouch:
		if e.pressed:
			for b in actions:
				if b.visible and b.get_global_rect().has_point(e.position):
					get_viewport().set_input_as_handled()
					b.pressed.emit()
					return
		if e.pressed and e.position.distance_to(stick.position)<126:
			finger=e.index
			move_input=((e.position-stick.position)/70).limit_length()
		elif not e.pressed and finger==e.index:
			finger=-1
			move_input=Vector2.ZERO
	if e is InputEventScreenDrag and e.index==finger:
		move_input=((e.position-stick.position)/70).limit_length()
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE:evade()
			KEY_F:leap()
			KEY_J:cast(0)
			KEY_Q:cast(1)
			KEY_R:cast(2)
			KEY_H:heal()
			KEY_E:parry()
			KEY_T:revive()
			KEY_L:toggle_lock()

func _unhandled_input(e):
	if mode!="game" or paused:return
	if e is InputEventMouseButton and e.button_index==1 and e.pressed and e.device!=-1:cast(0)
	if (e is InputEventMouseMotion and e.button_mask!=0 and e.device!=-1) or (e is InputEventScreenDrag and e.index!=finger):
		locked=false
		yaw-=e.relative.x*.006
		pitch=clamp(pitch+e.relative.y*.01,-1,3)



func battle(dt):
	elapsed+=dt
	guard=max(0,guard-dt)
	counter_cd=max(0,counter_cd-dt)
	mission_tick(dt)
	attack=max(0,attack-dt)
	dodge=max(0,dodge-dt)
	special=max(0,special-dt)
	jump=max(0,jump-dt)
	shield=max(0,shield-dt)
	chain=max(0,chain-dt)
	message_time-=dt
	flash.color.a=max(0,flash.color.a-dt)
	var input_vec=(Input.get_vector("ui_left","ui_right","ui_up","ui_down")+move_input+Vector2(held(KEY_D,"D")-held(KEY_A,"A"),held(KEY_S,"S")-held(KEY_W,"W"))).limit_length()
	var movement=Vector3(input_vec.x,0,input_vec.y).rotated(Vector3.UP,yaw)
	var sprint=(Input.is_key_pressed(KEY_SHIFT) or move_input.length()>.95) and stamina>5 and movement.length()>.1
	stamina=clamp(stamina+dt*(-12 if sprint else (28 if profile.equipped==1 else 18)),0,100)
	if dodge>0 and movement.length()<.1:movement=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	player.position=(player.position+movement*dt*(10 if dodge>0 else (5 if sprint else 3.45))).limit_length(11.6)
	running=movement.length()>.1
	var victim=closest(player.position,foes)
	if victim:
		var dir=victim.node.position-player.position
		if locked and dir.length()>.8:yaw=lerp_angle(yaw,atan2(-dir.x,-dir.z),dt*5)
		var face=dir if locked or attack>0 else movement
		if face.length()>.1:player.rotation.y=lerp_angle(player.rotation.y,atan2(face.x,face.z),dt*12)
	if stage==3 and foes[0].hp>0:
		var next=3 if foes[0].hp<=foes[0].max*.3 else (2 if foes[0].hp<=foes[0].max*.665 else 1)
		if next>phase:
			phase=next
			for k in range(phase-2,24,3):shatter(columns[k].position,.5)
			announce("RAVANA    •    PHASE %d" % phase)
			for s in [-1,1]:unit(4,Vector3(s*5,0,-4),240,1)
	for u in foes+friends:
		if u.hp>0:update_unit(u,dt)
	if hp<=0:
		finish(false)
		return
	if not closest(player.position,foes) and (mission!=2 or capture>=15):
		if stage==3:
			victory_scene()
			if "--verify" in OS.get_cmdline_user_args():
				director.play(camera,.04)
				end_sequence()
			return
		for u in foes:u.node.queue_free()
		foes.clear()
		stage+=1
		spawn_wave()
		save()
	var anchor=player.position
	var duel=stage==3 and foes[0].hp>0
	var separation=player.position.distance_to(foes[0].node.position) if duel else 7.
	var tight=clampf((4.5-separation)/3.5,0,1)
	var dist=5.65+tight*1.5 if duel else 5.1
	var offset=Vector3(cos(yaw),0,-sin(yaw))
	anchor+=offset*.49
	camera.position=anchor+Vector3(sin(yaw)*dist,(2.46+tight*.61 if duel else 2.41)+pitch,cos(yaw)*dist)
	camera.look_at(anchor-offset*(.4 if duel else .0)+Vector3.UP*(1.93+tight*.15 if duel else 1.03))
	status.text="%s    %d / %d    %s" % [NAMES[hero],hp,maximum,"Ward" if shield>0 else ""]
	notice.visible=message_time>0
	var remaining=0
	for u in foes:
		if u.hp>0:remaining+=1
	banner.text="%d / 4     %s     •     %s" % [stage+1,CHAPTER[stage],"Phase %d" % phase if stage==3 and foes[0].hp>0 else "%d enemies" % remaining]
	if mission==2 and capture<15:banner.text="Hold the gold circle     %d / 15 s" % capture
	gauges[0].value=100.0*hp/maximum
	gauges[1].value=stamina
	gauges[2].value=energy
	gauges[3].visible=stage>=2 and foes[0].hp>0
	gauges[3].value=100.0*foes[0].hp/foes[0].max
	combo_text.text=""
	for a in friends:combo_text.text+="%s   %d HP\n" % [NAMES[a.id],a.hp]
	if chain>0:combo_text.text+="Combo   ×%d" % combo
	actions[1].text="%ds" % ceil(special) if special>0 else "Skill  Q"
	actions[2].text=SUPER[hero] if energy>=100 else "Ult  %d%%" % energy
	actions[5].text="Heal   ×%d" % profile.potions
	actions[8].text="%.1f" % counter_cd if counter_cd>0 else "Counter"
	actions[9].visible=fallen()!=null and profile.potions>0
	actions[6].text="Unlock" if locked else "Lock"
	stick.queue_redraw()
	radar.queue_redraw()

func verify():
	for item in ["UPGRADES","INVENTORY","QUESTS","CONTROLS","SETTINGS"]:page(item)
	campaign()
	purchase("daily")
	purchase("daily")
	assert(profile.potions==3)
	purchase("INVENTORY")
	assert(profile.gold==70 and profile.potions==4)
	for id in 4:
		mission=id
		select(id)
		start()
		pause_game()
		cast(0)
		assert(attack==0)
		pause_game()
		evade()
		assert(stamina==75)
		var seen=0
		for tick in 9600:
			if mode!="game":break
			var target=closest(player.position,foes)
			if target:
				player.position=player.position.move_toward(target.node.position, .105) if player.position.distance_to(target.node.position)>2 else player.position
				if player.position.distance_to(target.node.position)<3:
					cast(0)
					cast(1)
					cast(2)
				if hp<90:heal()
				for enemy in foes:
					if enemy.wind>0 and enemy.wind<.19:leap()
			if mission==2 and not target:player.position=Vector3.ZERO
			if impact and storm<.2:leap()
			battle(1.0/30)
			seen=max(seen,phase)
			if tick%60==0:await get_tree().process_frame
		print(NAMES[id]," stage ",stage," phase ",seen," time ",elapsed," hp ",hp)
		assert(mode=="result" and hp>0 and seen==3)
		lobby()
		await get_tree().process_frame
	assert(int(JSON.parse_string(FileAccess.get_file_as_string("user://trial-test.json")).wins)==4)
	assert(profile.open==3)
	assert(profile.relics==[true,true,true,true])
	equip(0)
	assert(max_life()==LIFE[hero]+45)
	equip(3)
	assert(attack_power()==POWER[hero]+9)
	equip(3)
	assert(profile.equipped==-1)
	mission=0
	start()
	shatter(columns[0].position,1)
	assert(not columns[0].visible and columns[1].visible)
	begin_sequence()
	assert(mode=="cinematic")
	director.play(camera,.05)
	end_sequence()
	assert(mode=="game" and camera.fov==43 and hud.visible)
	var opponent=foes[0]
	opponent.wind=.02
	opponent.radius=2
	opponent.ring=torus(arena,player.position,2,.01,hazard)
	parry()
	update_unit(opponent,.04)
	assert(hp==maximum and energy==25 and opponent.hp<opponent.max)
	hurt(friends[0],500)
	profile.potions=0
	revive()
	assert(friends[0].hp==0)
	profile.potions=1
	var stock=profile.potions
	revive()
	assert(friends[0].hp==75 and friends[0].node.visible and profile.potions==stock-1)
	lobby()
	purchase("UPGRADES")
	assert(profile.rank[hero]==1)
	start()
	hp=1
	for i in 600:
		battle(.033)
		if mode=="result":break
	assert(hp==0 and mode=="result")
	start()
	assert(hp==maximum)
	lobby()
	await get_tree().process_frame
	print("VERIFY_OK")
	get_tree().quit()



const MISSIONS=["The Fall of Lanka","Rain of Fire","The Last Sanctuary","The Ten Crowns"]
const RULES=["Break the gates and defeat Ravana.","Dodge falling fire marked by red rings.","Hold the central seal for 15 seconds in each wave.","Fight alone against the king and his elite guard."]
var mission=0
var storm=0.0
var impact=null
var seal=null
var capture=0.0
var sunlight:DirectionalLight3D
var music_time=0.0

func campaign():
	lobby()
	var p=panel(menu,262,100,756,527)
	label(p,"THE LANKA CAMPAIGN",Vector2(36,24),28,gold)
	for i in 4:
		var btn=button(p,"%02d     %s" % [i+1,MISSIONS[i]],Rect2(32,85+i*86,304,64),choose_mission.bind(i))
		btn.disabled=i>profile.open
		label(p,("Win the previous battle to unlock." if btn.disabled else RULES[i].replace("15 seconds","15 seconds
")),Vector2(355,94+i*86),15)
	button(p,"Back",Rect2(532,442,185,55),lobby)

func choose_mission(i):
	mission=i
	lobby()

func mission_tick(dt):
	if mission==2 and capture<15:
		if player.position.length()<4.5:capture+=dt
		if capture>=15:
			seal.hide()
			announce("Sanctuary secured")
	if mission==1 or mission==3:
		storm-=dt
		if impact and storm<=0:
			var center=impact.position
			shatter(center,2.3)
			if player.position.distance_to(center)<2.3 and dodge<=0 and shield<=0 and jump<.25:
				hp=max(0,hp-29)
				flash.color.a=.38
			effect(center,2.3)
			impact.queue_free()
			impact=null
			storm=2.4 if mission==1 else 1.65
		elif not impact and storm<=0:
			impact=torus(arena,player.position+Vector3.UP*.12,2.3,.09,hazard)
			var meteor=sphere(impact,Vector3.UP*8,Vector3.ONE*.66,fire)
			meteor.create_tween().tween_property(meteor,"position:y",0.0,.95)
			storm=.95



func frame(btn,bright=false):
	for theme in ["normal","hover","pressed","disabled","focus"]:
		btn.add_theme_stylebox_override(theme,StyleBoxEmpty.new())
	var surface=ColorRect.new()
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.show_behind_parent=true
	btn.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://gilded.gdshader")
	surface.material=paint
	paint.set_shader_parameter("ratio",btn.size.x/btn.size.y)
	paint.set_shader_parameter("tint",Color("902600") if bright else Color("0b0b1bf6"))
	paint.set_shader_parameter("hot",1.0 if bright else .0)
	btn.add_theme_color_override("font_color",Color("ffebad") if bright else Color("fff5da"))
	btn.add_theme_color_override("font_outline_color",Color("190c07"))
	btn.add_theme_constant_override("outline_size",5)
	btn.button_down.connect(func():surface.modulate=Color(1.6,1.45,1.1))
	btn.button_up.connect(func():surface.modulate=Color.WHITE)

func sparks(parent,pos,tint,count,spread,height):
	var particles=CPUParticles3D.new()
	particles.position=pos
	particles.amount=count
	particles.lifetime=1.45
	particles.preprocess=1.4
	particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents=spread
	particles.direction=Vector3(.22,1,0)
	particles.spread=23
	particles.initial_velocity_min=height*.55
	particles.initial_velocity_max=height
	particles.gravity=Vector3(0,.24,0)
	particles.scale_amount_min=.25
	particles.scale_amount_max=1.0
	var ramp=Gradient.new()
	ramp.colors=PackedColorArray([Color.WHITE,tint,Color(tint,0)])
	ramp.offsets=PackedFloat32Array([0,.37,1])
	particles.color_ramp=ramp
	var quad=QuadMesh.new()
	quad.size=Vector2(.025,.044) if count>200 else Vector2(.115,.28)
	var m=mat(Color.WHITE)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo=true
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var glow=GradientTexture2D.new()
	glow.width=32
	glow.height=48
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1,.5)
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color.WHITE,Color("ffc13a99"),Color("ff451700")])
	gradient.offsets=PackedFloat32Array([0,.29,1])
	glow.gradient=gradient
	m.albedo_texture=glow
	quad.material=m
	particles.mesh=quad
	parent.add_child(particles)
	return particles

func shrine():
	dais=Node3D.new()
	add_child(dais)
	for i in 4:
		var r=1.84-i*.145
		cylinder(dais,Vector3(0,-.5+.14*i,0),r,r,.14,stone,72)
		torus(dais,Vector3(0,-.438+.14*i,0),r,.023,metal)
	for r in [.68,.77,1.12,1.29]:
		torus(dais,Vector3.ZERO,r,.012,fire if r==.77 else metal)
	for i in 32:
		var a=i*TAU/32
		var petal=torus(dais,Vector3(sin(a),0,cos(a))*.94,.106,.011,metal)
		petal.scale=Vector3(.52,1,1.46)
		petal.rotation.y=a
	for side in [-1,1]:
		var p=Vector3(side*1.33,-.26,-.87)
		cylinder(dais,p,.26,.13,1.05,stone,10)
		for y in [.04,.19,.28]:cylinder(dais,p+Vector3.UP*y,.2,.18,.056,metal,12)
		cylinder(dais,p+Vector3.UP*.35,.12,.295,.15,metal,16)
		torus(dais,p+Vector3.UP*.435,.286,.025,metal)
		cylinder(dais,p+Vector3.UP*.435,.253,.253,.025,fire)
		sparks(dais,p+Vector3.UP*.45,Color("ff6400"),130,Vector3(.135,.01,.09),.5)
		var l=OmniLight3D.new()
		l.position=p+Vector3.UP*.7
		l.light_color=Color("ff741a")
		l.light_energy=4
		l.omni_range=2.75
		dais.add_child(l)
	sparks(self,Vector3(0,-.2,0),Color("ffac40"),540,Vector3(10,.1,10),2.5)

func slash(kind):
	if testing and "--verify" in OS.get_cmdline_user_args():return
	var color=Color(["36adff","ffc231","ff6b13","ff3363"][hero])
	var axis=Node3D.new()
	arena.add_child(axis)
	axis.position=player.position+Vector3.UP*(.83+model.position.y)
	axis.rotation.y=player.rotation.y
	axis.rotation.z=.38 if combo%2 else -.38
	var radius=1.86+.63*kind
	for layer in 3:
		var surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 49:
			var t=i/48.0
			var a=lerpf(-1.94,1.94,t)
			var dir=Vector3(sin(a),.05*sin(a*7+layer),cos(a))
			var r=radius+layer*.102
			var width=[.43,.072,.023][layer]*sin(PI*t)
			surface.set_color(Color(color,0 if layer==0 else .69))
			surface.add_vertex(dir*(r-width))
			surface.set_color(Color(Color.WHITE if layer else color,.86))
			surface.add_vertex(dir*r)
		var m=mat(Color.WHITE)
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo=true
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		mesh(axis,surface.commit(),Vector3.ZERO,m)
	var light=OmniLight3D.new()
	light.light_color=color
	light.light_energy=4.8
	light.omni_range=4.2
	axis.add_child(light)
	axis.scale=Vector3.ONE*.36
	var tw=axis.create_tween().set_parallel()
	tw.tween_property(axis,"scale",Vector3.ONE,.23)
	tw.tween_property(axis,"rotation:y",axis.rotation.y+.94,.34)
	tw.tween_property(light,"light_energy",0.0,.39)
	tw.chain().tween_callback(axis.queue_free)


func medallion(b,i):
	var regions=[Rect2(1401,671,165,165),Rect2(1298,767,101,101),Rect2(1298,767,101,101),Rect2(1248,660,100,100),Rect2(1334,580,100,100),Rect2(1470,533,94,94)]
	var atlas=AtlasTexture.new()
	atlas.atlas=preload("res://assets/combat.jpg")
	atlas.region=regions[i]
	var image=TextureRect.new()
	image.texture=atlas
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	image.show_behind_parent=true
	b.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mask=ShaderMaterial.new()
	mask.shader=preload("res://disc.gdshader")
	var rect=regions[i]
	mask.set_shader_parameter("bounds",Vector4(rect.position.x/1600.0,rect.position.y/900.0,rect.size.x/1600.0,rect.size.y/900.0))
	image.material=mask
	for state in ["normal","hover","pressed","disabled","focus"]:
		var padding=StyleBoxEmpty.new()
		padding.content_margin_top=b.size.y*.61
		b.add_theme_stylebox_override(state,padding)
	b.add_theme_color_override("font_outline_color",Color.BLACK)
	b.add_theme_constant_override("outline_size",6)
	b.add_theme_font_size_override("font_size",17)
	b.button_down.connect(func():image.modulate=Color(1.65,1.5,1.35))
	b.button_up.connect(func():image.modulate=Color.WHITE)

const RELICS=["Lotus of Life","Wind Anklet","Wheel of Time","Flame of Lanka"]
const BOONS=["+45 maximum health","+10 stamina per second","Skill cooldown reduced by 1.5 s","+9 attack power"]

func max_life():
	return LIFE[hero]+int(profile.rank[hero])*12+(45 if profile.equipped==0 else 0)

func attack_power():
	return POWER[hero]+int(profile.rank[hero])*4+(9 if profile.equipped==3 else 0)

func equip(id):
	if not profile.relics[id]:return
	profile.equipped=-1 if profile.equipped==id else id
	page("RELICS")

func relic_screen():
	var p=panel(menu,231,82,818,565)
	label(p,"RELICS",Vector2(36,25),30,gold)
	label(p,"Equip one blessing for your party leader.",Vector2(36,80),19)
	for i in 4:
		var y=139+84*i
		var unlocked=profile.relics[i]
		label(p,RELICS[i],Vector2(38,y),22,gold)
		label(p,BOONS[i] if unlocked else "Win "+MISSIONS[i],Vector2(38,y+33),17)
		var text="Remove" if profile.equipped==i else ("Equip" if unlocked else "Locked")
		button(p,text,Rect2(584,y,196,56),equip.bind(i)).disabled=not unlocked
	button(p,"Back",Rect2(584,481,196,56),lobby)
