extends RefCounted
## Scenic landmarks are outside the collision envelope of the playable route.
## The cable run, mill sails, whale and drifting mail bags are rigid 3D models.
const MeshBatch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const B=Vector3.BACK
const CHALK=Color("fff2d4")
const BLUE=Color("254561")
const GOLD=Color("ffc151")
const RED=Color("ed523e")
const CYAN=Color("58d8c3")
const WOOD=Color("985036")
const BRASS=Color("a46037")
const INK=Color("26344b")
var movers=[]
var pivots=[]
var floats=[]
var signals=[]
var whale
var flippers=[]
var tail
var route
var mat
var back
var scene
var decor
var palette
var rng=RandomNumberGenerator.new()
var biome:int

func install(world):
	route=world.route
	palette=world.pal
	biome=world.biome
	mat=world.terrain_mat
	back=world.backdrop_mat
	scene=world.animations
	decor=world.extras
	rng.seed=route.code*271828+route.stage*277+71
	var m=MeshBatch.new()
	for i in range(4):
		var index=mini(route.end,route.length*i+3)
		var c=route.main[index].p
		var side=1 if i%2 else -1
		var p=c+Vector3(15.8*side,-7.8,-0.5)
		match biome:
			0:
				_post(m,p,side)
				if i==1 or i==3: _line(m,c,side)
			1:
				_arch(m,p,side)
				_mill(m,c-Vector3(15.0*side,9.0,0),-side,4.8)
			2:
				_lode(m,p,side)
				_lode(m,c-Vector3(16.3*side,12.1,6.5),-side)
			3:
				_station(m,p,side)
			4:
				_town(m,p,side)
				_lamps(m,c-Vector3(14.0*side,4.6,2.0),-side)
			5:
				_mill(m,p,side,7.5)
				_bells(m,c-Vector3(15.2*side,9.7,2.8),-side)
	if biome==0:
		_balloon(Vector3(-43.0,16.6,-29.5),5.28,RED)
		_balloon(Vector3(48,11,-49),5.2,CYAN)
	elif biome==3:
		_white_whale()
	elif biome==5:
		for i in range(6):
			_balloon(Vector3(34*(-1 if i%2 else 1)+rng.randf_range(-7,8),rng.randf_range(4,19),-12-i*8),rng.randf_range(2.6,5.9),[CYAN,RED,GOLD][i%3])
	m.emit(scene,mat,"Landmarks")

func _pillar(m,p:Vector3,w:float):
	var foot=p-U*39
	m.pole(foot,p-U*1.7,w*2.35,w*1.17,palette[6].lerp(palette[3],0.39),7)
	m.pole(p-U*1.71,p-U*0.27,w*1.19,w*1.07,palette[5],7,false)
	m.pole(p-U*0.28,p,w*1.07,w,palette[8],7)

func _planks(m,p:Vector3,s:float,body:Color,roof:Color):
	m.box(p+U*s*0.64,Vector3(1.77,1.32,1.36)*s,body)
	for j in [-1,1]:
		var edge=p+R*j*s*1.09+U*s*1.24
		var high=p+U*s*2.04
		m.quad(edge+B*s*0.85,edge-B*s*0.85,high-B*s*0.85,high+B*s*0.85,roof*(1.09 if j>0 else 0.84))
		m.pole(edge+B*s*0.85,high+B*s*0.85,s*0.047,s*0.047,WOOD,4)
		m.box(p+Vector3(j*0.53,0.87,0.689)*s,Vector3(0.33,0.32,0.05)*s,Color("ffe886"))
		m.box(p+Vector3(j*0.84,0.67,0.70)*s,Vector3(0.095,1.29,0.11)*s,WOOD)
		m.box(p+Vector3(j*0.891,0.82,0.06)*s,Vector3(0.034,0.38,0.42)*s,GOLD)
	m.tri(p+Vector3(-1.02,1.26,0.68)*s,p+Vector3(1.02,1.26,0.68)*s,p+Vector3(0,2.037,0.68)*s,body)
	m.box(p+Vector3(0,0.45,0.692)*s,Vector3(0.38,0.88,0.043)*s,WOOD)
	m.box(p+Vector3(0.46,1.84,-0.32)*s,Vector3(0.29,0.80,0.29)*s,INK)
	m.box(p+Vector3(0.46,2.22,-0.32)*s,Vector3(0.36,0.12,0.36)*s,BRASS)

func _post(m,p:Vector3,side:int):
	_pillar(m,p,3.7)
	_planks(m,p+R*side,1.87,CHALK,RED)
	var pole=p-R*side*1.55+B
	m.pole(pole,pole+U*4.91,0.14,0.09,WOOD)
	m.tri(pole+U*4.91,pole+U*3.76,pole+U*4.35+R*2.03,RED)
	m.pole(pole+U*4.92,pole+U*5.18,0.18,0.16,GOLD,5)

func _line(m,c:Vector3,side:int):
	var start=c+Vector3(-19.2,8.2,-1.8)
	var end=c+Vector3(20.4,9.4,3.9)
	for anchor in [start,end]:
		_pillar(m,anchor-U*9.2,2.9)
		m.pole(anchor-U*9.36,anchor+U*0.5,0.35,0.21,WOOD)
		m.box(anchor,Vector3(1.51,0.5,1.5),INK)
	var prev=start
	for j in range(1,11):
		var a=0.1*j
		var q=start.lerp(end,a)-U*(sin(a*PI)*1.4)
		m.pole(prev,q,0.043,0.043,INK,4,false)
		prev=q
	var cabin=MeshBatch.new()
	cabin.box(-U*1.97,Vector3(2.68,1.96,1.81),RED)
	cabin.box(-U*1.58,Vector3(2.73,0.83,1.86),BLUE)
	cabin.box(-U*0.98,Vector3(2.92,0.23,2.05),CHALK)
	cabin.box(-U*2.34,Vector3(2.71,0.14,1.87),GOLD)
	cabin.box(-U*2.96,Vector3(2.28,0.14,1.54),BRASS)
	for j in [-1,1]:
		cabin.pole(Vector3(j*0.89,-0.98,0),Vector3(j*0.23,0,0),0.085,0.08,INK)
		cabin.box(Vector3(j*0.62,-1.59,0),Vector3(0.10,0.86,1.89),CHALK)
	cabin.box(Vector3.ZERO,Vector3(1.14,0.18,0.3),INK)
	var car=cabin.emit(scene,mat,"CablePost")
	movers.append([car,start,end,side])

func _arch(m,p:Vector3,side:int):
	var c=p+Vector3(0,2.4,0)
	var arc=Vector3(0.46*side,0,-0.91).normalized()
	var cross=Vector3(-arc.z,0,arc.x)
	var sand=Color("e48d4d")
	var rim=Color("f8c279")
	for j in [-1,1]:
		var point=c+arc*j*5.35
		m.pole(point-U*32,point,4.3,1.77,palette[5],7)
		m.pole(point-U*3.2,point-U*2.46,2.24,2.11,sand,7)
		m.pole(point-U*1.83,point-U*1.59,1.97,1.95,rim,7)
	for i in range(11):
		var a=i*PI/11
		var b=(i+1)*PI/11
		var v=arc*cos(a)+U*sin(a)
		var w=arc*cos(b)+U*sin(b)
		var col=sand.lerp(palette[5],rng.randf())
		var thick=cross*rng.randf_range(1.02,1.45)
		var r=rng.randf_range(6.1,6.61)
		for j in [-1,1]:
			var z=c+thick*j
			m.quad(z+v*4.1,z+w*4.1,z+w*r,z+v*r,col*(1.0 if j!=side else 0.74))
			var paint=z+cross*j*0.016
			m.quad(paint+v*r,paint+w*r,paint+w*(r-0.25),paint+v*(r-0.21),rim)
		m.quad(c+v*4.13+thick,c+w*4.13+thick,c+w*4.13-thick,c+v*4.13-thick,palette[6])
		m.quad(c+v*r+thick,c+w*r+thick,c+w*r-thick,c+v*r-thick,rim)

func _mill(m,p:Vector3,side:int,h:float):
	_pillar(m,p,3.6)
	m.pole(p,p+U*h,2.23,1.44,CHALK,8)
	m.pole(p+U*h,p+U*(h+2.14),2.3,0,RED,8)
	m.pole(p+U*h*0.52,p+U*h*0.63,1.86,1.78,BRASS,8)
	var axle=Vector3(-side*0.82,0,0.57)
	var pivot=p+U*h*0.94+axle*2.65
	m.pole(p+U*h*0.94,pivot,0.39,0.35,WOOD)
	var sails=MeshBatch.new()
	for i in range(4):
		var a=i*PI/2
		var y=Vector3(cos(a),sin(a),0)
		var x=Vector3(-y.y,y.x,0)
		var tip=y*h*0.68
		sails.pole(Vector3.ZERO,tip,0.09,0.055,WOOD,5)
		sails.quad(tip*0.31,tip,tip+x*1.08,tip*0.31+x*0.56,CHALK)
		sails.quad(tip*0.83+B*0.02,tip+B*0.02,tip+x*1.08+B*0.02,tip*0.83+x+ B*0.02,RED)
	sails.stone(Vector3.ZERO,Vector3.ONE*0.49,GOLD,8)
	var rotating=sails.emit(scene,mat,"Windmill")
	rotating.position=pivot
	rotating.rotation.y=atan2(axle.x,axle.z)
	pivots.append([rotating,side])

func _lode(m,p:Vector3,side:int):
	_pillar(m,p,3.42)
	for j in range(6):
		var x=p+Vector3(rng.randf_range(-2.1,2.1),-1.38,rng.randf_range(-1.86,1.86))
		var q=x+Vector3(rng.randf_range(-1.65,1.65),rng.randf_range(3.7,10.4),rng.randf_range(-1.16,1.3))
		var col=[Color("b376e4"),Color("5bc6de"),Color("8163c7")][j%3]
		m.pole(x,q,1.05,0.78,col,5,false,0.41)
		m.pole(q,q+U*1.47,0.78,0,col.lerp(CHALK,0.61),5)
	var fall=p-R*side*3.43+B*0.48
	for j in range(7):
		var a=fall+B*(j-3)*0.30
		var b=a+B*0.32
		var c=b-U*23-R*side*1.43
		var d=a-U*23-R*side*1.43
		var edge=-R*side*rng.randf_range(0.59,0.81)
		m.band(d+edge,c+edge,b+edge,a+edge,palette[6],Color("4aaadd") if j%2 else Color("99eff8"))
		m.box(a+R*side*0.60-U*0.46,Vector3(2.13,0.83,0.32),palette[5])
		m.stone(a+edge,Vector3(0.47,0.28,0.46),Color("c6ffff"),5)

func _station(m,p:Vector3,side:int):
	_pillar(m,p,3.6)
	_planks(m,p+Vector3(0,0,-0.68),2.13,Color("3876aa"),CHALK)
	var tower=p+R*side*1.61+B*1.64
	m.pole(tower,tower+U*6.8,0.15,0.095,BLUE)
	m.pole(tower+U*6.55,tower+U*6.55-R*1.29,0.083,0.084,BLUE)
	m.pole(tower+U*6.61,tower+U*6.61-R*2.23,0.62,0.28,RED,7)
	for i in [0.26,0.62]:
		var r=0.626-i*0.34
		m.pole(tower+U*6.61-R*2.23*i,tower+U*6.61-R*2.23*(i+0.15),r,r-0.049,CHALK,7)
	var dish=p-R*side*1.68+B*0.91
	m.pole(dish,dish+U*3.95,0.174,0.17,BLUE)
	var normal=Vector3(side*-0.71,0.74,0.23).normalized()
	m.pole(dish+U*3.9,dish+U*3.9+normal*0.61,0.27,1.63,CHALK,11)
	m.pole(dish+U*3.9,dish+U*3.9+normal*1.63,0.064,0.148,RED,7)

func _town(m,p:Vector3,side:int):
	_pillar(m,p,4.33)
	for j in range(3):
		var pt=p+Vector3((-1.97+j*1.94)*side,0,(j-1)*1.65)
		var h=1.65 if j!=1 else 2.7
		_planks(m,pt,h,[Color("9b5a6b"),Color("443e73"),Color("3b607b")][j],Color("322346"))
		for k in range(3):
			m.box(pt+Vector3(-0.9*side,0.62,k*0.36-0.32)*h,Vector3(0.06,0.35,0.17)*h,GOLD)
	var mast=p+U*6.76
	m.pole(p,mast,0.16,0.112,WOOD)
	m.stone(mast,Vector3.ONE*0.48,Color("ffdd6c"),7)

func _lamps(m,p:Vector3,side:int):
	_pillar(m,p-U*5.7,3.25)
	for k in range(3):
		var base=p-R*side+B*2.3*(k-1)
		var tip=base+U*rng.randf_range(1.85,5.30)
		m.pole(base-U*6.7,tip,0.18,0.11,INK)
		m.pole(tip,tip+U*0.25,1.19,0.92,RED,6)
		m.pole(tip-U*1.61,tip,0.54,0.58,Color("ffbb52"),6)
		m.pole(tip-U*1.53,tip-U*1.27,0.66,0.65,BRASS,6)
	var lanterns=MeshBatch.new()
	for i in range(8):
		var root=Vector3(rng.randf_range(-2.2,2.2),rng.randf_range(2,9.6),rng.randf_range(-8,7.2))
		lanterns.pole(root,root+U*1.08,0.31,0.46,[GOLD,RED,Color("fea677")][i%3],6)
		lanterns.pole(root+U*0.21,root+U*0.72,0.36,0.44,Color("ffed93"),6)
	var lift=lanterns.emit(decor,mat,"SkyLanterns")
	signals.append([lift,p,side])

func _bells(m,p:Vector3,side:int):
	_pillar(m,p,4.62)
	var edge=Vector3(0.82,0,0.57*side)
	for j in [-1,1]:
		var pos=p+edge*3*j
		m.pole(pos,pos+U*8.04,0.50,0.37,RED)
		m.pole(pos+U*0.91,pos+U*1.38,0.59,0.55,GOLD)
		m.pole(pos+U*7.97,pos+U*8.78,0.63,0,BRASS)
	for i in [6.9,7.92]:
		m.pole(p+U*i-edge*4.22,p+U*i+edge*4.22,0.32,0.32,BRASS)
	var bell=p+U*6.25
	m.pole(bell+U*0.08,bell+U*0.85,0.118,0.117,INK)
	m.pole(bell-U*2.51,bell+U*0.39,1.51,0.69,GOLD,10)
	m.pole(bell-U*2.58,bell-U*2.2,1.74,1.69,BRASS,10)
	m.stone(bell-U*2.64,Vector3.ONE*0.45,GOLD,6)
	for i in range(-3,4):
		var left=p+edge*i+U*6.69
		m.tri(left,left+edge*0.97,left+edge*0.4-U*1.19,CHALK if i%2 else RED)

func _balloon(p:Vector3,h:float,color:Color):
	var m=MeshBatch.new()
	var rings=[Vector2(0.17,-0.30),Vector2(0.56,0.25),Vector2(0.54,0.55),Vector2(0.33,0.79),Vector2(0,0.85)]
	for j in range(12):
		var a=j*TAU/12
		var b=(j+1)*TAU/12
		var dir=Vector3(cos(a),0,sin(a))
		var next=Vector3(cos(b),0,sin(b))
		var shade=0.88+0.11*cos(a)
		var c=(CHALK if j%3==0 else color)*shade
		for k in range(4):
			var lo=rings[k]
			var hi=rings[k+1]
			var one=dir*lo.x+U*lo.y
			var two=next*lo.x+U*lo.y
			var three=next*hi.x+U*hi.y
			var four=dir*hi.x+U*hi.y
			m.band(one*h,two*h,three*h,four*h,c*(0.77 if k==0 else 0.95),c*(1.07 if k>1 else 1.0))
	m.pole(-U*h*0.34,-U*h*0.29,h*0.18,h*0.18,BRASS,9)
	m.box(-U*h*0.64,Vector3(0.31,0.23,0.27)*h,WOOD)
	for x in [-1,1]:
		for z in [-1,1]:
			m.pole(Vector3(x*0.14,-0.31,z*0.12)*h,Vector3(x*0.14,-0.59,z*0.12)*h,h*0.014,h*0.014,BRASS,4)
	var node=m.emit(decor,back,"AirMail")
	floats.append([node,p,rng.randf()*TAU])

func _white_whale():
	var m=MeshBatch.new()
	var ice=Color("bce0f2")
	var fin=Color("72b5da")
	# Change in body girth, back height and belly depth from nose to tail.
	var profile=[Vector4(-8.9,0.12,0.1,0.1),Vector4(-7.7,2.52,1.82,1.7),Vector4(-5.1,3.5,2.87,2.6),Vector4(-2.0,3.48,3.17,2.7),Vector4(2.5,2.21,2.20,1.62),Vector4(6.9,0.94,0.91,0.7),Vector4(9.1,0.53,0.47,0.38)]
	var old=[]
	for j in range(profile.size()):
		var d=profile[j]
		var ring=[]
		for k in 12:
			var a=TAU*k/12
			var y=sin(a)*(d.z if k<6 else d.w)
			ring.append(Vector3(d.x,y+maxf(d.x-2,0)*0.145,d.y*cos(a)))
		if j>0:
			for k in 12:
				var l=(k+1)%12
				var col=CHALK if k>=6 else ice
				col=col*(0.85+0.19*sin(TAU*k/12))
				m.quad(old[k],old[l],ring[l],ring[k],col)
		old=ring
	for side in [-1,1]:
		var cheek=Vector3(-5.22,0.16,3.47*side)
		m.stone(cheek,Vector3(0.423,0.474,0.171),INK,8)
		m.stone(cheek+Vector3(-0.113,0.17,0.181*side),Vector3(0.14,0.155,0.059),CHALK,5)
		m.pole(Vector3(-8.85,-0.063,0.26*side),Vector3(-7.68,-0.59,2.45*side),0.061,0.058,BLUE,5,false)
		m.pole(Vector3(-7.68,-0.59,2.45*side),Vector3(-5.69,-0.64,3.28*side),0.058,0.047,BLUE,5,false)
		m.pole(Vector3(-5.69,-0.64,3.28*side),Vector3(-5.33,-0.51,3.39*side),0.047,0.034,BLUE,5,false)
		m.stone(Vector3(-4.17,-0.46,side*3.41),Vector3(0.42,0.19,0.11),Color("ffc1a7"),7)
		for j in range(3):
			var point=Vector3(-6.61,-1.14-0.21*j,side*(2.45-0.18*j))
			var bend=Vector3(-4.7,-1.41-0.26*j,side*(3.032-0.33*j))
			var end=Vector3(-2.71,-1.63-0.31*j,side*(2.98-0.39*j))
			m.pole(point,bend,0.041,0.056,Color("9ebcc9"),4,false)
			m.pole(bend,end,0.056,0.042,Color("9ebcc9"),4,false)
		for j in 4:
			var spot=Vector3(-1.47+j*0.85,0.79+sin(j*1.61)*0.26,(3.24-0.21*j)*side)
			m.stone(spot,Vector3(0.23,0.27,0.19),CHALK,5)
	m.pole(Vector3(0.41,2.41,0),Vector3(1.68,4.39,0),0.67,0.098,fin,5)
	# Twin mail bags are tied at the waist of the sky courier.
	var waist=Vector3(1.40,0.24,0)
	var previous=waist+Vector3(0,0,2.67)
	for k in range(1,17):
		var a=k*TAU/16
		var next=waist+Vector3(0,2.37*sin(a),2.67*cos(a))
		m.pole(previous,next,0.159,0.159,Color("b6482f"),5,false)
		previous=next
	for side in [-1,1]:
		var pack=waist+Vector3(0.0,0.32,2.66*side)
		m.box(pack,Vector3(2.11,1.54,0.61),RED)
		m.box(pack+U*0.46,Vector3(2.18,0.63,0.71),Color("ff943e"))
		m.box(pack+Vector3(0,0.089,0.38*side),Vector3(1.61,0.91,0.103),CHALK)
		var center=pack+Vector3(0,0.043,0.45*side)
		m.tri(center-R*0.79+U*0.47,center+R*0.79+U*0.47,center-U*0.19,RED)
		m.tri(center-R*0.68+U*0.48+B*0.03*side,center+R*0.68+U*0.48+B*0.03*side,center-U*0.078+B*0.03*side,CHALK)
	whale=m.emit(scene,back,"Meringue")
	for side in [-1,1]:
		var blade=MeshBatch.new()
		var knuckle=Vector3(0.12,-0.92,2.26*side)
		var tip=Vector3(3.71,-1.56,4.19*side)
		var outer=Vector3(2.11,-1.51,3.97*side)
		var joint=Vector3(2.71,0.04,0.17*side)
		var center=Vector3(1.47,-0.39,2.02*side)
		var edge=[Vector3.ZERO,knuckle,outer,tip,joint]
		for i in range(5):
			var j=(i+1)%5
			blade.wash(center,edge[i],edge[j],ice,fin,ice)
			blade.wash(center-U*0.61,edge[i],edge[j],CHALK*0.76,fin,ice)
		var wing=blade.emit(whale,back,"Flipper")
		wing.position=Vector3(-2.83,-0.43,3.13*side)
		flippers.append([wing,side])
	var fin_mesh=MeshBatch.new()
	for side in [-1,1]:
		var tip=Vector3(2.93,1.52,side*4.02)
		var rim=[Vector3(-0.94,0.06,0),Vector3(0.15,0.36,side*2.42),tip,Vector3(2.25,0.71,side*1.63),Vector3(2.22,0.21,0)]
		var center=Vector3(1.07,0.86,side*1.41)
		for i in range(5):
			var j=(i+1)%5
			fin_mesh.wash(center,rim[i],rim[j],ice,fin,ice)
			fin_mesh.wash(center-U*0.72,rim[i],rim[j],CHALK*0.74,fin,ice)
	tail=fin_mesh.emit(whale,back,"Fluke")
	tail.position=Vector3(8.76,0.98,0)
	var plume=MeshBatch.new()
	for i in range(7):
		var a=i*2.39
		var dir=Vector3(cos(a),0,sin(a))
		var high=2.21+0.41*(i%3)
		var end=dir*1.08+U*high
		plume.pole(Vector3.ZERO,end,0.146,0.054,Color("adf0ff"),5,false)
		plume.stone(end+dir*0.28,Vector3.ONE*(0.16+0.06*(i%3)),CHALK,5)
	var breath=plume.emit(whale,back,"Mist")
	breath.position=Vector3(-4.02,2.78,0)
	breath.visible=false

func tick(time:float,p:Vector3,low:bool):
	decor.visible=not low
	for e in movers:
		var k=0.5+0.486*sin(time*0.22+e[3])
		e[0].position=e[1].lerp(e[2],k)-U*(1.4*sin(PI*k))
		e[0].rotation.z=0.047*sin(time*1.7+e[3])
	for e in pivots: e[0].rotation.z=e[1]*time*0.73
	if whale:
		whale.position=p*Vector3(0.86,0.99,0.96)+Vector3(42*cos(time*0.084+0.68),14.8+2.8*sin(time*0.59),-42*sin(time*0.084+0.68))
		whale.rotation.y=atan2(-cos(time*0.084+0.68),sin(time*0.084+0.68))
		whale.rotation.z=-0.081*cos(time*0.59)
		for f in flippers: f[0].rotation.x=f[1]*(-0.04+0.21*sin(time*1.3))
		tail.rotation.z=0.21*sin(time*1.64)
	if low: return
	for e in signals:
		e[0].position=e[1]+Vector3(0.83*sin(time*0.42),1.65*sin(time*0.45+e[2]),0)
	for e in floats:
		e[0].position=e[1]+p*Vector3(0.84,0.97,0.92)+Vector3(2.65*sin(time*0.18+e[2]),1.37*cos(time*0.51+e[2]),0)
		e[0].rotation.z=0.047*sin(time*0.71+e[2])
