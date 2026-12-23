extends RefCounted

# Sculpt in the imported mesh's bind space. Keep the original joint weights.
static func sculpt(p:Vector3,id:int)->Vector3:
	var x=absf(p.x)
	var y=p.y
	var z=p.z
	var power:float=[.78,.45,1.0,-.35,.28,1.1,1.55][id]
	var torso=1.0-smoothstep(.19,.29,x)
	var shoulder=exp(-pow((y-1.475)/.125,2))
	var flank=exp(-pow((y-1.19)/.135,2))*torso
	var bicep=exp(-pow((y-1.37)/.131,2))*smoothstep(.235,.315,x)
	var jaw=exp(-pow((y-1.704)/.048,2))
	var face=smoothstep(1.645,1.70,y)*smoothstep(.09,.16,z)
	var pec=exp(-pow((y-1.416)/.077,2)-pow((x-.107)/.097,2))
	var chest=smoothstep(.055,.136,z)
	var lower=exp(-pow((y-.79)/.19,2))
	p.x*=1.0+power*(.119*shoulder-.077*flank+.056*lower+.15*jaw)
	p.z+=(z-.13)*.22*bicep*power
	p.z*=1.0+power*(.13*shoulder*torso+.15*lower+.16*flank)
	p.z+=power*.027*pec*chest
	for row in 3:
		var abs_y=1.325-row*.092
		p.z+=power*.016*chest*exp(-pow((y-abs_y)/.044,2)-pow((x-.052)/.045,2))
	p.z+=face*(.009*exp(-pow((y-1.807)/.019,2))+.009*jaw)
	if id==2:p.z+=.035*jaw*face
	if id==6:p.x*=1.0+.13*torso*flank
	return p

static func rebuild(data,id):
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var coords=PackedVector2Array()
	var normals=PackedVector3Array()
	normals.resize(points.size())
	for i in points.size():
		var v=points[i]
		coords.append(Vector2(v.x,v.y))
		points[i]=sculpt(v,id)
	for tri in range(0,indices.size(),3):
		var a=indices[tri]
		var b=indices[tri+1]
		var c=indices[tri+2]
		var n=(points[c]-points[a]).cross(points[b]-points[a])
		normals[a]+=n
		normals[b]+=n
		normals[c]+=n
	for i in points.size():
		var original=data[Mesh.ARRAY_NORMAL][i]
		var n=normals[i].normalized()
		if n.dot(original)<0:n=-n
		normals[i]=original.lerp(n,.75).normalized()
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV2]=coords
