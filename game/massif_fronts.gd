extends RefCounted
## Shelter markings and local hazards follow the authoritative field, timer
## and radii. Nothing here adds a collider or closes the centre of a refuge.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const ICE=Color("99f7f4")
const IVORY=Color("fff3c7")
const TEAL=Color("65d9ae")
const JADE=Color("10dbae")
const POLE=Color("71503a")
const BRASS=Color("eb9f49")
const INK=Color("27445a")
const CANOPY=Color("228880")
const PAINT=[Color("ff7628"),Color("d28eef"),Color("62f0ff"),Color("5fbffc")]
const CUTAWAY="""
uniform vec3 harbor;
void fragment(){
	float depth=-VERTEX.z;
	float radius=length(VERTEX.xy*vec2(1.,0.74));
	float hole=(1.0-smoothstep(0.41,1.03,radius))*(1.0-smoothstep(3.69,4.6,depth));
	hole=max(hole,1.0-smoothstep(0.32,0.71,depth));
	// A small opening around the first landmark is allowed only at spawn.
	float intro=1.0-smoothstep(5.4,11.0,length(CAMERA_POSITION_WORLD));
	if(intro>0.0){
		vec3 mark=(VIEW_MATRIX*vec4(harbor,1.)).xyz;
		if(mark.z<VERTEX.z){
			float gap=length(VERTEX.xy/depth-mark.xy/(-mark.z));
			hole=max(hole,intro*(1.0-smoothstep(0.084,0.145,gap)));
		}
	}
	if(hole>0.0 && fract(dot(vec2(0.75487766,0.5698403),floor(FRAGCOORD.xy)))<hole) discard;
	ALBEDO=COLOR.rgb;
}
"""
const ACTIVE="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float phase;
uniform float quality;
void vertex(){
	float layer=COLOR.a;
	float alarm=step(0.48,phase)*(1.0-step(0.96,phase));
	float rush=step(0.82,phase)*(1.0-step(0.96,phase));
	float inhale=clamp((phase-0.48)/0.34,0.,1.);
	float cycle=0.5-0.5*cos(inhale*12.56637);
	if(layer<0.10){
		// The outside contour stays at its true radius for the whole cycle.
		vec3 base=mix(COLOR.rgb*0.81,vec3(1.,0.71,0.16),0.39);
		vec3 warning=mix(vec3(1.,0.235,0.08),vec3(1.,0.72,0.21),0.73*cycle);
		COLOR.rgb=mix(base,warning,alarm);
		COLOR.rgb=mix(COLOR.rgb,vec3(1.,0.25,0.07),rush);
	}else if(layer<0.37){
		COLOR.rgb=mix(COLOR.rgb,vec3(1.,0.58,0.21),alarm*0.42);
	}else if(layer<0.59){
		// Each triangle is an inward-pointing tooth in local ground space.
		VERTEX.y+=alarm*(0.1+inhale*0.64+cycle*0.19);
		COLOR.rgb=mix(COLOR.rgb,vec3(1.,0.23+0.41*cycle,0.08),alarm);
	}else{
		float burst=clamp((phase-0.82)/0.14,0.,1.);
		float lift=sin(burst*3.14159);
		if(layer>0.91){
			float twist=(1.0-lift)*0.49;
			VERTEX.xz*=1.0+twist;
			VERTEX.y+=0.34*lift;
			VERTEX*=quality;
		}
		VERTEX.y*=0.83+0.17*lift;
		VERTEX*=rush;
	}
}
void fragment(){ALBEDO=COLOR.rgb;}
"""
var r
var storms=[]
var rests=[]
var material:Shader
var shelter_mat:ShaderMaterial
var trimmed=0
var contours=0
var max_drop=0.0
var arch_checks=0
var open_huts=0
var smallest=INF
var eye:Vector3
var marker:Vector3
var motion=[]
var visible_tread
var islands

func install(w):
	r=w.route
	islands=r.get("tors")
	if r.refuges.is_empty() and r.squalls.is_empty(): return
	eye=w.arrival.eye
	marker=w.arrival.target
	if w.biome==3 and w.places.whale: marker=w.places.whale.position
	if w.lighthouse and w.biome==0 and w.lighthouse.guide==null: marker=w.lighthouse.glint.position
	if w.biome==4 and w.arrival.actors: marker=w.arrival.actors[0][0].position
	shelter_mat=ShaderMaterial.new()
	var shade=preload("res://shader_depot.gd").take(w.MAT_CODE.replace("void fragment(){ALBEDO=COLOR.rgb;}",CUTAWAY))
	shelter_mat.shader=shade
	shelter_mat.set_shader_parameter("harbor",marker)
	shelter_mat.set_shader_parameter("haze",w.high_range)
	shelter_mat.set_shader_parameter("mist",w._rgb(w.pal[2]))
	for a in r.refuges: _rest(w,a)
	material=preload("res://shader_depot.gd").take(ACTIVE)
	for a in r.squalls: _storm(w,a)

func _route_axis(p:Vector3)->Vector3:
	var distance=INF
	var normal=X
	var prev=Vector3.ZERO
	for q in r.safe_line:
		if q.distance_squared_to(p)<distance:
			distance=q.distance_squared_to(p)
			var axis=(q-prev).cross(U)
			if axis.length_squared()>0.02: normal=axis.normalized()
		prev=q
	return normal

func _at(origin:Vector3,d:Vector3,lift:float=0.048)->Vector3:
	# Use the same top triangle as a courier. On bridges, a horizontal
	# height map alone would put the entire indicator on the seabed.
	var x=origin.x+d.x
	var z=origin.z+d.z
	var height=r.height_at(x,z)
	if visible_tread!=null:
		# Keep a clipped ring on this island rather than projecting its
		# nearest edge onto the opposing face of the next landing.
		height=maxf(height,visible_tread.span(Vector3(x,origin.y,z)).y)
	return Vector3(d.x,height-origin.y+lift,d.z)

func _ray_close(p:Vector3,rad:float)->bool:
	for start in [eye,U*1.32]:
		var q=Geometry3D.get_closest_point_to_segment(p,start,marker)
		if p.distance_squared_to(q)<rad*rad: return true
	return false

func _contour(m,a,color:Color,quiet:bool):
	# Each arc follows the exact ground. On steep banks the protection also
	# has a height limit, so do not paint a ring across the adjacent plateau.
	var n=96
	var wide=0.116 if quiet else 0.159
	var p=a.p
	var radius=a.radius
	for i in range(n):
		if i%8==(7 if quiet else 0): continue
		var d=_axis(i*TAU/n)
		var e=_axis((i+1)*TAU/n)
		var left=_at(p,d*radius)
		var right=_at(p,e*radius)
		var l=_at(p,d*(radius-wide))
		var t=_at(p,e*(radius-wide))
		var high=maxf(maxf(left.y,right.y),maxf(l.y,t.y))
		var low=minf(minf(left.y,right.y),minf(l.y,t.y))
		var limit=3.56 if quiet else 2.94
		# A cliff can turn a narrow horizontal strip into a metres-long
		# stripe. End the arc at the lip, preserving the true plan radius.
		if high>limit or low< -limit or high-low>0.40 or absf(l.y-left.y)>wide*1.39 or absf(t.y-right.y)>wide*1.39:
			trimmed+=1
			continue
		max_drop=maxf(max_drop,high-low)
		contours+=1
		var ink=color
		if quiet and i%8==3: ink=IVORY
		ink.a=0
		m.quad(left,right,t,l,ink)
		if i%8==4:
			var middle=_at(p,d*(radius-0.43),0.077)
			var side=d.cross(U)
			var v0=_at(p,d*(radius-0.11)+side*0.14,0.082)
			var v1=_at(p,d*(radius-0.11)-side*0.14,0.082)
			if maxf(absf(middle.y-v0.y),absf(middle.y-v1.y))>0.42 or absf(v0.y-v1.y)>0.39: continue
			var tone=IVORY if quiet else BRASS
			tone.a=0.0 if quiet else 0.46
			m.tri(v0,v1,middle,tone)

func _rest(w,a):
	var p=a.p
	visible_tread=islands.underfoot(p+U*.15) if islands!=null else null
	var radius=a.radius
	var m=Batch.new()
	var along=_route_axis(p)
	var axis=along
	var perch=radius*.833
	var cost=INF
	# Avoid anchoring the posts at the bottom of a cliff or directly in the
	# approach. A belayed lean-to can rotate around the ground circle.
	for fraction in [.833,.719,.62,.547]:
		for turn in [0.0,0.33,-0.33,0.63,-0.63,0.89,-0.89]:
			var d=along.rotated(U,turn)
			var h1=_at(p,d*radius*fraction).y
			var h2=_at(p,-d*radius*fraction).y
			var v=absf(h1)+absf(h2)+absf(turn)*.82+(.833-fraction)*2.61
			if v<cost:
				cost=v
				axis=d
				perch=radius*fraction
		if cost<1.83:break
	var front=axis.cross(U)
	var kind=a.kind
	_contour(m,a,JADE,true)
	var heights=0.0
	for i in range(12):
		var d=_axis(i*TAU/12)
		var q=_at(p,d*radius*0.76)
		heights=maxf(heights,minf(q.y,1.23))
	var h=3.83+heights
	var rim=U*h
	var passing=_ray_close(p+rim,0.91*radius)
	if passing: open_huts+=1
	w.reserved.append([p,radius+.43])
	if _ray_close(p+axis*perch+rim*0.55,1.8): axis=-axis
	var right=axis*perch
	var shoulder=_at(p,right,-0.22)
	var mast=right+rim
	var point=shoulder+U*0.84
	if kind in [0,1,4]:
		arch_checks+=1
		smallest=minf(smallest,h-heights-0.67)
		w.shade_requests.append([p,radius*1.15,false])
	# A paired mint pennant means shelter in every biome, including the
	# pools. Offset these toward the outside, leaving the approach free.
	if absf(shoulder.y)<3.0:
		m.pole(shoulder,point+U*1.03,0.082,0.064,INK,5)
		m.pole(point+U*0.87,point+U*1.13,0.092,0.053,IVORY,6)
		var tag=point+U*0.91
		var tip=tag-axis*0.74
		m.quad(tag,tip,tip-U*0.49,tag-U*0.49,CANOPY)
		m.tri(tag-axis*0.12-U*0.17,tag-axis*0.62-U*0.17,tag-axis*0.37-U*0.40,JADE)
		var second=tag-U*.59
		m.tri(second,second-U*.26,second-axis*.54,JADE)
	if kind in [2,3]:
		_pool(m,w,a,right,axis,front)
	elif w.zone==7 and kind==0:
		_oasis(m,shoulder,axis,rim,radius)
	elif kind==1:
		var tip=rim+U*0.18
		var joint=right*0.82+U*3.18
		m.pole(shoulder,joint,0.19,0.13,Color("318062"),7)
		m.pole(joint,tip,0.135,0.18,Color("accc80"),6)
		for i in 14:
			var v=_axis(TAU*i/14)
			var u=_axis(TAU*(i+1)/14)
			var d=v*(radius*0.84)
			var e=u*(radius*0.84)
			var high=tip+U*1.87
			var l=tip+d+U*0.12
			var t=tip+e+U*0.12
			var c=Color("bd4563") if w.zone==8 else Color("237ea1")
			m.tri(tip,l,t,IVORY if i%2 else TEAL)
			m.band(l,t,t+U*0.16,l+U*0.16,TEAL,IVORY)
			m.band(l+U*0.16,t+U*0.16,high+e*0.56-U*0.49,high+d*0.56-U*0.49,c*0.78,c)
			m.tri(high,high+e*0.56-U*0.49,high+d*0.56-U*0.49,c*1.12)
			if i%3==0:
				var bead=l+U*0.25
				m.stone(bead,Vector3(0.14,0.19,0.15),IVORY,4)
	else:
		var shade=Color("197c77") if kind==0 else Color("285478")
		var opposite= -right
		var base=_at(p,opposite,-0.19)
		m.pole(shoulder,mast+U*0.67,0.135,0.089,INK,7)
		m.pole(base,opposite+rim+U*0.39,0.135,0.089,POLE,7)
		m.pole(mast+U*0.62,mast+U*0.83,0.16,0.087,BRASS,7)
		if kind==4:
			var coil=mast+U*0.91
			m.pole(mast,coil+U*1.6,0.105,0.047,BRASS,6)
			for j in 4:
				var disk=coil+U*j*0.235
				m.pole(disk,disk+U*0.12,0.38-0.054*j,0.24-0.024*j,ICE if j%2 else INK,8)
			m.stone(coil+U*1.61,Vector3.ONE*0.164,JADE,6)
			for i in 9:
				var t=i/9.0
				m.pole(shoulder.lerp(mast,t),shoulder.lerp(mast,t+0.028),0.181,0.168,BRASS,6)
		# The cloth becomes a stippled cutaway near the camera.
		var edge=front*radius*0.53
		for s in [-1,1]:
			var left=opposite+rim+edge*s
			var top=right+rim+edge*s
			m.pole(mast,left+right*2.0,0.058,0.059,BRASS,4,false)
			m.pole(opposite+rim,left,0.058,0.059,BRASS,4,false)
			for i in 8:
				var x0=2.0*i/8-1.0
				var x1=2.0*(i+1)/8-1.0
				var a0=rim+right*x0
				var a1=rim+right*x1
				var low=a0+edge*s-U*(0.34*(1.-x0*x0))
				var high=a1+edge*s-U*(0.34*(1.-x1*x1))
				var c=IVORY if i in [1,6] else shade*(0.91 if i%2 else 1.05)
				m.band(low,high,a1+U*0.36,a0+U*0.36,c*0.78,c)
				m.tri(low,high,(low+high)*0.5-U*0.25,JADE if i%2 else IVORY)
	var node=m.emit(w,shelter_mat,"Rest"+str(kind))
	node.position=p
	node.visibility_range_end=139.0
	rests.append([node,a])

static func _axis(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

func _oasis(m,foot,axis,crown,radius):
	# The shade tree grows from the rim. Its long fork keeps the safe
	# centre open for a party of couriers and for the chase camera.
	var fork=axis*radius*0.74+U*2.75
	var tip=crown+U*0.78
	m.pole(foot,fork,0.333,0.225,POLE,7,false)
	m.pole(fork,tip,0.223,0.128,POLE,7)
	for i in 8:
		var d=_axis(i*2.39996)
		var end=tip+d*radius*0.51+U*(0.39+sin(2.39*i)*0.51)
		var green=Color("31805c").lerp(Color("a8bf4c"),0.13*i)
		m.pole(tip-axis*0.06-U*0.11,end,0.147,0.069,POLE,5,false)
		m.stone(end,Vector3(1.62,0.77,1.41),green,6,i*0.8,0.54)
		if i%2==1:
			var bead=end-U*0.92
			m.pole(end,bead,0.031,0.023,INK,4,false)
			m.stone(bead,Vector3(0.14,0.22,0.137),JADE,5)
	m.stone(tip+U*1.26,Vector3(1.97,1.0,1.82),Color("9cc355"),7)

func _pool(m,w,a,right,axis,front):
	var warm=a.kind==2
	var color=Color("49beba") if warm else Color("45aeef")
	var foot=a.p
	# Build a continuous shallow basin along the actual face. Tight rims
	# keep water off the vertical rock; a bright lip catches the moonlight.
	var count=24
	var level=4
	var inner=PackedVector3Array()
	var tint=PackedColorArray()
	for ring in range(level+1):
		var t=float(ring)/level
		var outer=PackedVector3Array()
		var dye=PackedColorArray()
		for i in count:
			var phase=i*TAU/count
			var d=_axis(phase)
			var bump=.52+.047*sin(3.*phase+.12*foot.x)+.036*sin(5.*phase+.5*foot.z)
			var q=(d+axis*d.dot(axis)*.13)*t*a.radius*bump
			var p=_at(foot,q,.064)
			outer.append(p)
			var c=color.lerp(ICE,clampf(.12+.29*t+.12*sin(phase*3.+ring),.06,.64))
			if ring==level:c=c.lerp(IVORY,.48)
			elif ring==0:c=c.lerp(INK,.34)
			dye.append(c)
		if ring:
			for i in count:
				var j=(i+1)%count
				var high=maxf(maxf(outer[i].y,outer[j].y),maxf(inner[i].y,inner[j].y))
				var low=minf(minf(outer[i].y,outer[j].y),minf(inner[i].y,inner[j].y))
				if high>.94 or low< -1.14 or high-low>.58:continue
				m.wash(inner[i],outer[i],outer[j],tint[i],dye[i],dye[j])
				if ring>1:m.wash(outer[j],inner[j],inner[i],dye[j],tint[j],tint[i])
		inner=outer
		tint=dye
	for i in range(9):
		var q=_axis(i*2.39)*(.29+float(i%4)*.37)
		var p=_at(foot,q,.112)
		if absf(p.y)>.63:continue
		m.tri(p-front*.22,p+front*.23,p+axis*.075,IVORY)
	var source=_at(foot,-right*.74)
	for scale_ in [.68,.56,.39]:
		if absf(source.y)<.77:break
		source=_at(foot,-right*scale_)
	for j in 6:
		var side=source+front*(0.77-0.31*j)
		var bed=_at(foot,Vector3(side.x,0.,side.z),-.08)
		if absf(bed.y-side.y)>1.05:continue
		side.y=lerpf(side.y,bed.y,.74)
		m.stone(side,Vector3(0.39,0.26+0.61*sin(j*0.57),0.31),w.pal[6].lerp(INK,0.48),5)
		m.stone(side+U*(0.19+0.53*sin(j*0.57)),Vector3(0.31,0.136,0.29),w.pal[5],5)
	for j in range(-1,2):
		var base=source+front*j*0.215+axis*0.31
		var high=base+U*(0.78-absf(j)*0.19)
		m.band(base-front*0.126,base+front*0.126,high+front*0.126,high-front*0.126,color,ICE)
		m.stone(base,Vector3(0.16,0.093,0.164),ICE,5)
	w.stations.lantern(foot+source+U*0.86,BRASS if warm else ICE)
	var steam=Batch.new()
	for i in range(9):
		var origin=_axis(i*2.4)*0.137+U*i*0.137
		steam.stone(origin,Vector3(0.078,0.124,0.069) if warm else Vector3(0.04,0.075,0.037),IVORY if warm else ICE,4)
	var plume=steam.emit(w,w.geology_mat,"SpringMist")
	motion.append([plume,foot+source+U*1.0,warm])

func _storm(w,a):
	visible_tread=islands.underfoot(a.p+U*.15) if islands!=null else null
	w.reserved.append([a.p,a.radius+.31])
	var m=Batch.new()
	var color=PAINT[a.kind]
	_contour(m,a,color,false)
	var origin_color=Color(color.r,color.g,color.b,0.23)
	for j in 9:
		var d=_axis(j*TAU/9)
		var q=_at(a.p,d*0.38,0.019)
		var c=Color(0.22,0.19,0.26,0.21)
		# A low, hollow vent with distinct colour and teeth even at rest.
		m.stone(q,Vector3(0.184,0.067,0.16),c,4)
		m.tri(q+U*0.075+d*0.12,q+U*0.072-d*0.13,q+U*0.13+d.cross(U)*0.11,origin_color)
		if j%2==1 and a.kind==1:
			m.pole(q,q+U*0.186,0.036,0.026,origin_color,4)
			m.pole(q+U*0.176,q+U*0.284,0.13,0.053,origin_color,5)
	var start=m.colors.size()
	_burst(m,a,color)
	for i in range(start,m.colors.size()):
		var c=m.colors[i]
		c.a=0.74
		m.colors[i]=c
	for j in 18:
		var d=_axis(j*2.39996)*a.radius*(0.35+0.163*(j%4))
		var q=d+U*(0.7+0.43*(j%6))
		var size=0.039+j%3*0.019
		var c=Color(color.r,color.g,color.b,1.0)
		m.tri(q-X*size,q+X*size,q+d*0.076+U*0.183,c)
		m.tri(q-Z*size,q+Z*size,q+d*0.076+U*0.183,c)
	var mat=ShaderMaterial.new()
	mat.shader=material
	var node=m.emit(w,mat,"Squall"+str(a.kind))
	node.position=a.p
	node.extra_cull_margin=1.6
	storms.append([node,mat,a,-1])

func _burst(m,a,color):
	if a.kind==2:
		# A narrow fork grows from the ground. Never flash the full frame.
		var last=Vector3.ZERO
		for j in 9:
			var q=Vector3(0.24*sin(j*2.61),0.35*(j+1),0.29*cos(j*2.11))
			m.pole(last,q,0.079,0.052,ICE,4,false)
			if j in [2,4,6]:
				var mid=q+_axis(2.09*j)*0.74-U*0.47
				var to=mid*Vector3(1.71,0.22,1.71)
				m.pole(q,mid,0.052,0.043,color,4,false)
				m.pole(mid,to,0.045,0.004,ICE,4,false)
			last=q
	elif a.kind==1:
		for i in 13:
			var d=_axis(i*2.39)
			var q=U*(0.36+(i%5)*0.54)+d*(i%4)*0.481
			var side=d.cross(U)*0.21
			m.wash(q-side,q+side,q+U*0.58,color,IVORY,color)
			m.wash(q-side,q+side,q-U*0.22,color,color,INK)
	else:
		for i in 7:
			var d=_axis(i*2.39996)
			var tip=U*(3.02-0.27*i)+d*(i*0.155)
			var start=d*0.31
			m.pole(start,tip,0.19,0.048,color,5,false)
			m.pole(tip,tip+U*0.09+d*0.26,0.095,0.035,IVORY,4,false)
			m.stone(tip+d*0.34,Vector3(0.093,0.134,0.105),color,4)

func tick(t:float,p:Vector3,low:bool):
	for e in storms:
		var n=e[0]
		n.visible=p.distance_squared_to(e[2].p)<(4624.0 if low else 9409.0)
		if not n.visible: continue
		var mat=e[1]
		mat.set_shader_parameter("phase",r.storm_phase(e[2]))
		if e[3]!=int(low):
			e[3]=int(low)
			mat.set_shader_parameter("quality",0.0 if low else 1.0)
	for e in motion:
		e[0].visible=p.distance_squared_to(e[1])<(900 if low else 3025)
		if not e[0].visible: continue
		e[0].position=e[1]+U*(0.14+0.14*sin(t*2.33))
		e[0].rotation.y=t*1.29
		e[0].scale.y=0.76+0.11*sin(t*3.63) if e[2] else 0.41+0.16*sin(t*3.84)
