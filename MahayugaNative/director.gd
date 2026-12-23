extends RefCounted

# Local actor-space camera paths. The hero faces -Z, the boss faces +Z.
const ARRIVAL=[
	[0.,Vector3(-1.53,.27,2.49),Vector3(0,.78,0),37.],
	[.32,Vector3(-1.24,1.17,2.63),Vector3(0,1.37,0),34.],
	[.6,Vector3(.08,1.58,2.84),Vector3(0,1.47,0),32.],
	[1.,Vector3(1.68,1.22,3.58),Vector3(0,1.09,0),40.]]
const THRONE=[
	[0.,Vector3(2.44,1.28,5.65),Vector3(0,2.95,0),42.],
	[.42,Vector3(.58,3.22,5.54),Vector3(0,3.57,0),32.],
	[.67,Vector3(-.39,3.35,5.67),Vector3(0,3.62,0),34.],
	[1.,Vector3(-1.86,1.82,6.47),Vector3(0,2.52,0),43.]]
var time=0.
var length=0.
var actor
var motion
var boss=false
var ending=false
var active=false
var bars:Control
var caption:Label
var subtitle:Label
var key_light:OmniLight3D

func _init(ui,root):
	bars=Control.new()
	bars.size=Vector2(1280,720)
	ui.add_child(bars)
	bars.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for y in [0,646]:
		var bar=ColorRect.new()
		bar.color=Color("070510")
		bar.position.y=y
		bar.size=Vector2(1280,74)
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bars.add_child(bar)
	caption=root.label(bars,"",Vector2(48,18),26,Color("ffcd69"))
	subtitle=root.label(bars,"",Vector2(48,669),20)
	root.label(bars,"Tap or press Space to skip",Vector2(985,673),17,Color("e6bb70"))
	key_light=OmniLight3D.new()
	key_light.light_color=Color("ffab63")
	key_light.omni_range=5
	root.add_child(key_light)
	bars.hide()
	key_light.hide()

func begin(node,controller,is_boss,title,story):
	ending=false
	boss=is_boss
	time=0.
	actor=node
	motion=controller
	length=3.45 if boss else 2.85
	active=true
	caption.text=title
	subtitle.text=story
	bars.show()
	key_light.show()
	motion.previous=node.position
	motion.stride=0

func play(camera,dt):
	time+=minf(dt,.066)
	var t=clampf(time/length,0,1)
	var track=THRONE if boss else ARRIVAL
	if ending:
		track=[[0.,Vector3(-3.4,1.7,6.1),Vector3(0,2.64,0),44.],[.53,Vector3(-.8,2.41,6.21),Vector3(0,1.94,0),39.],[1.,Vector3(2.83,2.96,6.61),Vector3(0,1.45,0),41.]]
	var i=0
	while i<track.size()-2 and t>track[i+1][0]:i+=1
	var a=track[i]
	var b=track[i+1]
	var u=(t-a[0])/(b[0]-a[0])
	var pos=a[1].cubic_interpolate(b[1],track[maxi(0,i-1)][1],track[mini(i+2,track.size()-1)][1],u)
	var target=a[2].lerp(b[2],smoothstep(0.,1.,u))
	var basis=Basis(Vector3.UP,actor.rotation.y)
	camera.position=actor.position+basis*pos
	camera.look_at(actor.position+basis*target)
	camera.fov=lerpf(a[3],b[3],smoothstep(0.,1.,u))
	key_light.position=actor.position+basis*Vector3(1.68,3.2 if boss else 2.05,1.24)
	key_light.light_energy=1.14+sin(t*PI)*1.33
	if ending:motion.fall(t)
	else:motion.entrance(dt,t,boss)
	return t>=1.

func end(camera):
	active=false
	bars.hide()
	key_light.hide()
	camera.fov=43
	motion.tick(0.,0.,1.,0)
	actor=null
	motion=null
