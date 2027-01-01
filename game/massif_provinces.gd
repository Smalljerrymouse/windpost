extends "res://massif_landmarks.gd"
## Counterparts of the original road monuments. Keep each footing on the
## surveyed shoulder, including the two separate rock arches and three masts.
const FLAME=Color("ff7629")
const CARBON=Color("362434")
const OXIDE=Color("924236")
const MINT=Color("76fff4")
const COBALT=Color("304e92")
var zone:int

func _axis(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

func _post(m,p:Vector3,side:int):
	if zone!=6:
		super._post(m,p,side)
		return
	_pillar(m,p,3.7)
	# A three-tier semaphore house resembling a spiral shell.
	var base=p+R*side
	m.pole(base,base+U*3.12,1.84,1.44,Color("2a6b70"),9)
	for j in 6:
		var d=_axis(j*PI/3)
		var q=base+d*1.63+U*1.83
		m.pole(q-U*0.59,q+U*0.52,0.25,0.2,CHALK,6)
		m.pole(q-U*0.41,q+U*0.34,0.284,0.25,Color("4de8df"),6)
	for i in 4:
		var v=base+U*(3.04+i*0.877)-R*side*(i*0.15)
		var width=2.39-i*0.38
		m.pole(v,v+U*0.293,width,width*0.95,CHALK,11)
		m.pole(v+U*0.292,v+U*0.98,width*0.95,width*0.68,RED if not i%2 else Color("ff9d62"),11,false)
	var q=base+U*6.08-R*side*0.45
	m.pole(q,q+U*2.53,0.092,0.056,WOOD)
	m.tri(q+U*2.41,q+U*1.18,q+U*1.62+R*2.07,CYAN)
	m.tri(q+U*2.43,q+U*2.22,q+U*1.62+R*2.07,CHALK)

func _shell(m,p:Vector3,side:int):
	# Pearl resting inside a pair of hinged fan valves.
	m.pole(p,p+U*1.04,1.86,1.62,Color("377e7d"),11)
	var hinge=p+U*1.08-B*0.87
	for j in 16:
		var a=PI*j/16
		var b=PI*(j+1)/16
		var c=Color("ff9b78") if j%2 else Color("f87566")
		var left=hinge+R*cos(a)*3.51+U*sin(a)*4.76
		var right=hinge+R*cos(b)*3.51+U*sin(b)*4.76
		var lip=(left+right)*0.5+B*0.41
		m.wash(hinge,left,lip,CHALK,c,c*0.82)
		m.wash(hinge,right,lip,CHALK,c,c*1.04)
		var base=hinge+R*cos(a)*3.51+B*sin(a)*3.94
		var next=hinge+R*cos(b)*3.51+B*sin(b)*3.94
		m.wash(hinge,base+U*0.63,next+U*0.63,c*0.63,c,CHALK)
		m.stone(lip,Vector3(0.23,0.25,0.198),CHALK,5)
	m.stone(p+U*2.346+B*0.32,Vector3.ONE*1.16,MINT,10)
	m.stone(p+U*2.83+B*1.34-R*0.24,Vector3.ONE*0.27,CHALK,7)
	accents.lantern(p+U*2.69+B*1.42,CYAN)

func _balloon(p:Vector3,h:float,color:Color):
	if zone!=6:
		super._balloon(p,h,color)
		return
	var m=MeshBatch.new()
	# Rigged outrigger gliders move on the former balloon course.
	m.pole(-R*h*0.56,R*h*0.56,0.12,0.12,WOOD,6)
	for side in [-1,1]:
		var keel=B*h*0.13*side-U*h*0.14
		var bow=keel+R*h*0.69+U*h*0.139
		m.pole(keel,bow,0.34,0.043,RED,6)
		m.pole(keel,keel-R*h*0.57+U*0.32,0.34,0.051,BRASS,6)
		var wind=B*side*h*0.063
		var mast=wind+U*h*(1.07 if side==1 else 0.84)
		m.pole(wind,mast,0.083,0.059,WOOD,6)
		var low=R*h*0.73*side+U*0.44
		var seam=low*0.51+mast*0.36+B*h*0.163
		m.tri(mast,low,seam,color if side>0 else CYAN)
		m.tri(wind,mast,seam,CHALK)
		m.tri(wind,low,seam,Color("ffc765"))
		m.tri(mast-U*0.68,mast,mast-R*1.57-U*0.27,RED)
	var sail=m.emit(decor,back,"PaperSkiff")
	floats.append([sail,p,rng.randf()*TAU])

func _arch(m,p:Vector3,side:int):
	if zone!=7:
		super._arch(m,p,side)
		return
	var axis=Vector3(0.46*side,0,-0.91).normalized()
	var sand=Color("da6a38")
	var cream=Color("ffd280")
	# Twin hoodoos have independently eroded necks, with a footpath below.
	for i in [-1,1]:
		var foot=p+axis*5.38*i
		var base=route.point(foot.x,foot.z)-U*2.88
		var offset=axis*i*0.34
		var last=base
		var height=9.1+i*1.56
		var width=2.57
		for pair in [[0.31,1.83],[0.43,2.16],[0.461,2.24],[0.78,1.18],[0.86,2.34],[0.91,2.34],[1.05,1.9]]:
			var top=foot+U*height*pair[0]+offset*sin(pair[0]*2.21)
			var c=cream if pair[0]==0.461 or pair[0]==0.91 else (sand if pair[0]<0.87 else OXIDE)
			m.pole(last,top,width,pair[1],c,8,false,0.78)
			last=top
			width=pair[1]
		m.pole(last,last+U*0.29,width,width*0.77,cream,8)
	var left=p-axis*5.31+U*5.23
	var right=p+axis*5.31+U*7.0
	var old=left
	for i in range(1,15):
		var q=left.lerp(right,i/14.0)-U*1.41*sin(i*PI/14)
		m.pole(old,q,0.057,0.051,WOOD,5,false)
		m.tri(old,q,(old+q)*0.5-U*0.93,CHALK if i%3==1 else Color("21a595"))
		old=q

func _mill(m,p:Vector3,side:int,h:float):
	if zone!=7:
		super._mill(m,p,side,h)
		return
	_pillar(m,p,3.37)
	# Desert daylight collector. The gold lens sits in a reclaimed
	# waterwheel; the metal spokes turn on the existing windmill bearings.
	m.pole(p,p+U*4.72,2.39,1.99,Color("b65c3a"),8)
	m.pole(p+U*4.48,p+U*5.07,2.32,2.41,CHALK,8)
	m.pole(p+U*5.07,p+U*5.46,2.26,1.91,Color("427a78"),8)
	for i in 7:
		var d=_axis(i*TAU/7)
		var q=p+d*2.16+U*2.42
		m.pole(q-U*0.81,q+U*0.47,0.317,0.25,WOOD,5)
		m.pole(q-U*0.63,q+U*0.38,0.341,0.27,Color("ffd17c"),5)
	var axis=Vector3(-side*0.82,0,0.57)
	var pivot=p+U*7.88+axis*0.93
	m.pole(p+U*5.34,pivot-axis*0.84,0.38,0.28,INK)
	m.pole(pivot-axis*0.84,pivot,0.51,0.39,GOLD)
	var wheel=MeshBatch.new()
	wheel.pole(-B*0.36,B*0.36,1.34,1.34,Color("ff9b28"),12)
	wheel.pole(B*0.35,B*0.48,0.72,0.52,CHALK,9)
	for i in 18:
		var a=i*TAU/18
		var b=(i+1)*TAU/18
		var d=Vector3(cos(a),sin(a),0)
		var e=Vector3(cos(b),sin(b),0)
		wheel.pole(d*2.63,e*2.63,0.094,0.094,BRASS,4,false)
		wheel.tri(d*2.67,e*2.67,d*3.78,CHALK if i%2 else GOLD)
		if i%2==0: wheel.pole(d*1.32,d*2.63,0.114,0.071,INK,5,false)
	var rotor=wheel.emit(scene,mat,"SunCollector")
	rotor.position=pivot
	rotor.rotation.y=atan2(axis.x,axis.z)
	pivots.append([rotor,side*0.36])

func _lode(m,p:Vector3,side:int):
	if zone!=8:
		super._lode(m,p,side)
		return
	_pillar(m,p,3.53)
	var axis=Vector3(side*0.54,0,0.85).normalized()
	# Hollow bole with a spiral porch and lantern windows below the gills.
	var shaft=p+U*7.42
	m.pole(p,shaft,1.943,1.04,Color("7e5b4d"),10)
	m.pole(shaft-U*1.86,shaft-U*1.31,1.35,1.49,Color("4cae91"),10)
	for i in 12:
		var d=_axis(i*TAU/12)
		var h=2.31+i*0.41
		var ledge=p+d*(2.21-0.042*i)+U*h
		m.box(ledge,Vector3(0.87,0.24,1.473),Color("a67142"),-i*TAU/12)
		near.pole(ledge+U*0.07,ledge+U*0.69,0.043,0.034,WOOD)
		if i%3==0:
			var lamp=ledge-d*0.54+U*0.57
			m.stone(lamp,Vector3(0.38,0.62,0.42),GOLD,6)
			accents.lantern(lamp,GOLD)
	var base=shaft-U*0.27
	var hue=Color("d93e5e") if side<0 else Color("e0783f")
	var rim=Color("f4e094")
	for i in 16:
		var a=i*TAU/16
		var b=(i+1)*TAU/16
		var q=base+_axis(a)*5.49+U*(0.39+sin(3*a)*0.34)
		var r=base+_axis(b)*5.49+U*(0.39+sin(3*b)*0.34)
		var t=base+_axis(a)*2.77+U*2.72
		var u=base+_axis(b)*2.77+U*2.72
		m.wash(base-U*0.68,q,r,CHALK,rim if i%2 else CYAN,GOLD)
		m.band(q,r,r+U*0.4,q+U*0.4,CHALK,rim)
		m.band(q+U*0.4,r+U*0.4,u,t,hue*0.69,hue)
		m.wash(t,u,base+U*3.19,hue,hue,hue.lerp(GOLD,0.61))
		if i%3==1:
			near.stone(q.lerp(t,0.65)+U*0.24,Vector3(0.47,0.18,0.45),Color("ffedbf"),5)
			m.pole(q,q-U*1.27,0.052,0.051,Color("2a7553"),4,false)
			m.stone(q-U*1.28,Vector3(0.21,0.42,0.22),CYAN,5)
	var door=p+axis*1.93
	m.pole(door,door+U*2.15,0.69,0.59,BLUE,7)
	m.stone(door+U*1.67+axis*0.61,Vector3(0.29,0.37,0.26),GOLD,6)

func _station(m,p:Vector3,side:int):
	if zone!=9:
		super._station(m,p,side)
		return
	_pillar(m,p,3.61)
	var root=p-B*0.68
	# A basalt smelter and furnace throat, with open brickwork louvers.
	m.pole(root,root+U*2.53,1.68,1.56,CARBON,9)
	m.pole(root+U*2.51,root+U*5.92,1.59,0.84,OXIDE,9)
	m.pole(root+U*5.92,root+U*8.28,0.86,1.24,CARBON,9)
	m.pole(root+U*8.26,root+U*8.59,1.48,1.42,BRASS,9)
	m.disk(root+U*8.61,1.01,1.01,FLAME,9)
	for i in 8:
		var d=_axis(i*PI/4)
		var grate=root+d*1.56+U*1.21
		m.pole(grate-U*0.85,grate+U*0.74,0.431,0.36,FLAME,6)
		for j in range(-2,2):
			near.pole(grate+U*(j*0.37),grate+U*(j*0.37+0.087),0.464,0.45,INK,6)
		if i%2==0: accents.lantern(grate+d*0.52,FLAME)
		for j in [2.3,4.7,6.7]:
			var w=1.76 if j<3.0 else (1.24 if j<6.0 else 1.09)
			var a=root+d*w+U*j
			var b=root+_axis((i+1)*PI/4)*w+U*j
			m.pole(a,b,0.094,0.107,BRASS,4,false)
	var pipe=root+R*side*2.07
	m.pole(root+U*3.51,pipe+U*3.51,0.389,0.339,BRASS)
	m.pole(pipe+U*3.51,pipe+U*6.77,0.35,0.24,CARBON)
	m.pole(pipe+U*6.66,pipe+U*7.04,0.42,0.38,OXIDE)

func _observatory(m,p:Vector3,side:int):
	if zone!=9:
		super._observatory(m,p,side)
		return
	_pillar(m,p,3.86)
	for k in 7:
		var d=_axis(k*2.39996)
		var start=p+d*(0.28+0.249*k)-U*0.31
		var high=start+U*(10.52-1.02*k)+d*(1.01+k*0.23)
		var foot=start.lerp(high,0.72)
		m.pole(start,foot,0.84,0.72,Color("362435"),6,false)
		m.pole(foot,foot+U*0.24,0.734,0.67,FLAME,6,false)
		m.pole(foot+U*0.24,high,0.67,0.41,Color("673441"),6)
		m.pole(high,high+U*1.13,0.421,0.0,GOLD,6)
		accents.lantern(high,FLAME)

func _town(m,p:Vector3,side:int):
	if zone!=10:
		super._town(m,p,side)
		return
	_pillar(m,p,4.0)
	m.pole(p,p+U*3.81,1.92,1.24,COBALT,8)
	var heart=p+U*7.91
	var normal=Vector3(-0.64*side,0,0.78)
	for s in [-1,1]:
		var top=heart+normal.cross(U)*3.72*s
		var foot=p+normal.cross(U)*1.27*s+U*3.43
		m.pole(foot,top,0.46,0.21,INK,7)
		m.pole(top,top+U*3.36,0.19,0.036,GOLD,6)
		m.stone(top+U*3.44,Vector3.ONE*0.31,MINT,6)
	var gyre=MeshBatch.new()
	for j in 2:
		var r=3.13-j*0.73
		for i in 20:
			var a=i*PI/10
			var b=(i+1)*PI/10
			var da=Vector3(cos(a),sin(a),0)
			var db=Vector3(cos(b),sin(b),0)
			gyre.pole(da*r,db*r,0.096,0.096,MINT if j==0 else GOLD,4,false)
			if i%5==0:
				gyre.tri(da*(r+1.27),da*r,db*r,CHALK)
	var rotor=gyre.emit(scene,mat,"StormOrrery")
	rotor.position=heart
	rotor.rotation.y=atan2(normal.x,normal.z)
	pivots.append([rotor,side])
	m.pole(heart-U*2.29,heart,0.01,0.86,COBALT,6)
	m.pole(heart,heart+U*2.29,0.86,0.0,MINT,6)
	accents.lantern(heart,CYAN)

func _lamps(m,p:Vector3,side:int):
	if zone!=10:
		super._lamps(m,p,side)
		return
	_pillar(m,p-U*5.7,3.31)
	for k in range(3):
		var base=p-R*side+B*2.3*(k-1)
		var top=base+U*rng.randf_range(1.85,5.3)
		m.pole(base-U*6.8,top,0.179,0.119,COBALT,6)
		for i in 5:
			var ring=top-U*(0.44*i)
			m.pole(ring-U*0.27,ring,0.49,0.64,MINT if i%2 else BRASS,7)
		m.pole(top,top+U*1.31,0.14,0.02,GOLD,6)
		m.stone(top+U*1.31,Vector3.ONE*0.23,Color("dcfeff"),5)
	# Match the placement stream of the eight airborne lights on night maps.
	for i in 24: rng.randf()

func _white_whale():
	if zone!=9:
		super._white_whale()
		return
	# A fire kite ray, with articulated wings and a long rudder. It follows
	# the same obstacle-tested path and orientation as the ice whale.
	var body=MeshBatch.new()
	var nose=-R*7.04
	var tail_root=R*4.84
	var spine=U*1.63-R*0.51
	var belly=-U*1.13
	for side in [-1,1]:
		var flank=B*2.11*side
		body.wash(nose,spine,flank,OXIDE,CARBON,FLAME)
		body.wash(nose,belly,flank,GOLD,CHALK,FLAME)
		body.wash(tail_root,spine,flank,FLAME,CARBON,OXIDE)
		body.wash(tail_root,belly,flank,OXIDE,CHALK,FLAME)
		var cheek=nose*0.53+flank*0.55
		body.stone(cheek,Vector3(0.33,0.25,0.35),GOLD,6)
		body.stone(cheek+flank*0.126-R*0.09,Vector3.ONE*0.136,INK,5)
		body.pole(cheek,cheek-R*1.57+U*1.83+B*1.33*side,0.33,0.018,FLAME,6)
	for i in range(6):
		var root=R*(i*0.88-0.55)+U*(1.48-i*0.25)
		body.tri(root,root+U*1.07+R*1.37,root+R*1.23-U*0.31,GOLD if i%2 else FLAME)
	whale=body.emit(scene,back,"EmberRay")
	for side in [-1,1]:
		var wing=MeshBatch.new()
		var edge=B*side
		var joint=-R*3.15-edge
		var tip=R*1.24+edge*7.07+U*1.47
		var heel=R*3.56-edge*1.2
		var crown=R*0.71+U*1.17+edge*2.12
		wing.wash(joint,tip,crown,CARBON,OXIDE,FLAME)
		wing.wash(heel,crown,joint,CARBON,OXIDE,CARBON)
		for i in 5:
			var a=tip.lerp(heel,i*0.2)
			var b=tip.lerp(heel,(i+1)*0.2)
			var points=(a+b)*0.5+R*1.31+edge*0.45
			wing.wash(crown,a,b,OXIDE,FLAME,GOLD)
			wing.tri(a,b,points,GOLD if i%2 else FLAME)
		wing.pole(joint,tip,0.179,0.069,CARBON,6,false)
		var part=wing.emit(whale,back,"Wing")
		part.position=B*1.67*side
		flippers.append([part,side])
	var fin=MeshBatch.new()
	fin.pole(-R*0.56,R*5.37+U*0.61,0.491,0.098,CARBON,6,false)
	fin.pole(R*4.95+U*0.61,R*7.68+U*1.39,0.48,0,GOLD,5)
	tail=fin.emit(whale,back,"Rudder")
	tail.position=tail_root
	var sparks=MeshBatch.new()
	for i in 11:
		var q=_axis(i*2.4)*(0.21+0.049*i)+U*0.166*i
		sparks.stone(q,Vector3(0.071,0.158,0.061),GOLD,4)
	sparks.emit(whale,back,"Sparks")
