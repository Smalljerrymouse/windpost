extends RefCounted
## Trim for the moored liner. Indexed shells in metres. No bodies or interaction.
## Each batch shares the ship's mesh cache. Avoid a node for every rail and jewel.
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const Deck=preload("res://deck.gd")
const WING=Rect2(2,2,1532,292)
const SHELL=Rect2(4,300,1526,185)
const BRAID=Rect2(40,511,1382,80)
const ROSE=Rect2(4,609,380,380)
const STONE=Rect2(395,621,360,357)
const ANCHOR=Rect2(773,620,362,359)
const FAN=Rect2(1151,604,375,380)
# Coordinates beyond the first sheet select the dial maker's sheet.
const BOOK=Rect2(1610,13,364,472)
const DIAL=Rect2(2059,5,486,489)
const QUILL=Rect2(2575,39,478,400)
const LILY=Rect2(1541,519,495,489)
const BOSS=Rect2(2076,527,455,459)
const SERVICE=Rect2(2625,815,371,80)
const PRINT=Vector2(1536,1024)
var points=PackedVector3Array()
var uv=PackedVector2Array()
var normals=PackedVector3Array()
var indices=PackedInt32Array()

static func silver():
	# Keep art and shader off the shipwreck load path.
	var m=ShaderMaterial.new()
	m.shader=load("res://champleve.gdshader")
	m.set_shader_parameter("pierced",load("res://courier_chisel.png"))
	m.set_shader_parameter("watch",load("res://courier_dial.png"))
	return m

func _put(p,n,src,u,v):
	points.append(p)
	normals.append(n.normalized())
	uv.append((src.position+src.size*Vector2(u,1.-v))/PRINT)

func _join(start:int,n:int,m:int):
	for row in m:
		var k=start+row*(n+1)
		for col in n:
			var a=k+col
			var b=a+n+1
			indices.append(a)
			indices.append(b)
			indices.append(a+1)
			indices.append(a+1)
			indices.append(b)
			indices.append(b+1)

func _flush(ship,mat,label):
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=points
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh.surface_set_material(0,mat)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.name=label
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(node)
	points.clear()
	normals.clear()
	uv.clear()
	indices.clear()
	return node

# The lobes and bezel rise separately from the field. Slopes of the cut metal
# are modelled even in low quality. Fine chasing lives in the surface finish.
func boss(src,p,a,b,f,n=20):
	var start=points.size()
	var depth=minf(a.length(),b.length())
	var right=a.normalized()
	var up=b.normalized()
	var profile=[[.001,.224,0.],[.194,.192,.51],[.316,.072,.34],[.51,.102,-.17],[.756,.056,.28],[.866,.113,-.24],[1.015,0.,.71]]
	if n<=12:profile=[profile[0],profile[2],profile[5],profile[6]]
	for k in profile.size():
		var r=profile[k][0]
		for j in n+1:
			var angle=TAU*j/n
			var c=cos(angle)
			var s=sin(angle)
			var wave=cos(8.*angle) if k in [3,4] else 0.
			var t=(right*c+up*s)*profile[k][2]
			var relief=depth*(profile[k][1]+wave*.048)
			_put(p+(a*c+b*s)*r+f*relief,f+t,src,.5+c*r*.5,.5+s*r*.5)
	_join(start,n,profile.size()-1)

# Half-width vectors a, b. Crown across the strip and sculpt the central
# seal and feather shafts independently along its length.
func chase(src,p,a,b,f,h:float,n=12,m=4):
	if src==SHELL and n<=12:
		m=2
		n=mini(n,8)
	if src==BRAID and n>1:
		m=2
		n=2
	var start=points.size()
	for row in m+1:
		var v=float(row)/m
		var y=2.*v-1.
		for j in n+1:
			var u=float(j)/n
			var x=u*2.-1.
			var stamp=1.-smoothstep(.06,.38,absf(x)) if src==WING else 0.
			var lift=(1.-y*y)*(.5+.44*stamp)+.23*stamp
			var n1=f+b.normalized()*(y*.43)+a.normalized()*(x*.15)
			_put(p+a*x+b*y+f*(h*lift),n1,src,u,v)
	_join(start,n,m)

# The same moulding wraps both upright arches and horizontal, flared drums.
func bend(src,p,a,b,up,r0:float,r1:float,high:float,begin:float,arc:float,n:int,segments:int,rounding:float):
	var start=points.size()
	for i in 4:
		var v=i/3.
		var y=v*2.-1.
		for j in n+1:
			var u=float(j)/n
			var t=begin+u*arc
			var ray=a*cos(t)+b*sin(t)
			var radial=ray if high>0. else up
			var across=up if high>0. else ray
			var q=p+ray*lerpf(r0,r1,v)+up*y*high*.5+radial*(rounding*(1.-y*y))
			_put(q,radial+across*y*.29,src,u,v)
	_join(start,n,3)
	if segments>1:bend(src,p,a,b,up,r0,r1,high,begin+arc,arc,n,segments-1,rounding)

func tape(p,d,up,f,length_:float,width:float):
	chase(BRAID,p,d*length_*.5,up*width*.5,f,width*.18,4,3)

func _counter(p):
	boss(ROSE,p+Z*.602+U*.57,X*.348,U*.348,Z,32)
	for s in [-1,1]:
		chase(SHELL,p+X*s*.861+U*.456+Z*.524,X*.451,U*.166,Z,.036)
		tape(p+X*s*.878+U*.77+Z*.518,X,U,Z,.932,.062)
		tape(p+X*s*1.351+U*.45+Z*.521,U,X,Z,.471,.057)
		chase(QUILL,p+X*s*.599+U*1.817-Z*.209,X*s*.221,U*.298,Z,.019,6)
		tape(p+X*s*.937+U*1.385-Z*.209,U,X,Z,.71,.133)
	# Raised leather cover on the actual passport and a wrapped service bell.
	chase(BOOK,p+U*1.827-Z*.001,X*.398,U*.502,Z,.019,8,6)
	var gong=p+Vector3(.859,1.139,.197)
	bend(SERVICE,gong,X,Z,U,.204,.198,.067,0.,PI*.5,8,4,.005)
	bend(SHELL,gong+U*.061,X,Z,U,.202,.111,.064,0.,PI*.5,8,4,.007)
	tape(p+U*.922+Z*.577,X,U,Z,2.684,.072)
	bend(BRAID,p+U*1.769-Z*.204,X,U,Z,.852,.994,0.,0.,PI*.5,14,2,.021)
	chase(WING,p+U*2.307-Z*.468,X*.687,U*.163,-Z,.04,18)
	tape(p+U*1.036-Z*.594,X,U,-Z,2.677,.076)

func _glass(p):
	for s in [-1,1]:
		tape(p+X*s*.929+U*1.051+Z*.132,U,X,Z,1.636,.16)
		tape(p+X*s*.865+U*1.051-Z*.125,U,X,-Z,1.602,.102)
		boss(STONE,p+X*s*.982+U*.432+Z*.167,X*.098,U*.103,Z,12)
	bend(BRAID,p+U*1.871+Z*.129,X,U,Z,.855,1.018,0.,0.,PI*.5,20,2,.019)
	bend(BRAID,p+U*1.871-Z*.127,X,U,-Z,.834,1.011,0.,0.,PI*.5,20,2,.019)
	boss(FAN,p+U*2.799+Z*.222,X*.164,U*.17,Z)
	chase(SHELL,p+U*.129+Z*.456,X*.934,U*.107,Z,.027)
	chase(WING,p+U*1.881-Z*.132,X*.872,U*.306,-Z,.047,24,6)
	boss(ROSE,p+U*1.069-Z*.106,X*.301,U*.334,-Z)

func _chart(p):
	bend(BRAID,p+U*.85,X,Z,U,1.146,1.357,.116,0.,PI*.5,16,4,.018)
	bend(SHELL,p+U*.51,X,Z,U,.864,.809,.265,0.,PI*.5,16,4,.033)
	bend(BRAID,p+U*.161,X,Z,U,1.152,1.096,.081,0.,PI*.5,16,4,.013)
	for i in 8:
		var t=TAU*i/8.
		var d=X*cos(t)+Z*sin(t)
		boss(STONE,p+d*1.356+U*.946,d.cross(U)*.071,U*.07,d,12)

func _tower(p):
	for s in [-1,1]:
		var q=p+X*.917*s
		for k in [1.027,2.166]:
			bend(BRAID,q+U*k,X,Z,U,.171,.169,.098,0.,TAU,14,1,.01)
		for j in [-1,1]:
			var f=Z*j
			chase(SHELL,q+U*1.624+f*.181,U*.682,X*.104,f,.029)
			boss(STONE,q+U*1.624+f*.207,X*.069,U*.086,f,12)
		var front=Z*s
		chase(SHELL,p+U*2.829+front*.222,X*1.24,U*.117,front,.027,20)
		bend(BRAID,p+U*2.868+front*.199,X,U,front,.814,1.033,0.,0.,PI*.5,14,2,.018)
		tape(p+U*.153+front*.464,X,U,front,1.947,.091)
	boss(ANCHOR,p+U*3.588+Z*.215,X*.312,U*.312,Z,28)
	boss(ROSE,p+U*3.588-Z*.214,X*.306,U*.306,-Z)

func _canopy(s):
	var front=-Z*s
	var origin=Vector3(0,4.632 if s<0 else 6.349,6.068*s)
	var scale_=.648 if s<0 else 1.
	var clock=origin+front*(.409*scale_)
	chase(DIAL,clock,X*.749*scale_,U*.749*scale_,front,.002,6,6)
	for hand in [-1,1]:
		var wing=origin+front*.436*scale_+X*1.473*hand*scale_+U*.128*scale_
		chase(QUILL,wing,X*hand*.925*scale_,U*.711*scale_,front,.065*scale_,12)
	boss(STONE,clock+front*.072*scale_,X*.088*scale_,U*.088*scale_,front,12)
	chase(WING,origin-front*.434*scale_,X*2.67*scale_,U*.661*scale_,-front,.121*scale_,22,6)
	# Follow each hanging valance at the hem and along the fuller fold.
	for j in [-1,1]:
		var d=X*j
		for k in 3:
			var start=points.size()
			for v in 5:
				for i in 15:
					var t=(k+i/14.)/3.
					var x=.44+t*8.518
					var y=5.62-.554*t-1.096*sin(PI*t)-(.901*pow(1.-t,1.18) if s<0 else 0.)
					var t2=(5.804-.89*t*t-y)
					var width=minf(.53,maxf(.13,t2-.177))
					var rise=.157+width*(v*.25)
					var w=1.-rise/maxf(.01,t2)
					var dist=lerpf(.23,.394+.044*sin(t*TAU*4.),w)+.085*sin(w*TAU)*sin(t*PI)
					var p=Z*6.11*s+d*x+U*(y+rise)+front*(dist+.082+.04*sin(PI*v*.25))
					_put(p,front+U*(v-2)*.17,SHELL,i/14.,v*.25)
			_join(start,14,4)
		var pin=Z*6.11*s+d*8.305+U*4.696+front*.58
		boss(FAN,pin+front*.091,X*.227,U*.237,front,16)
	# Deep brows along the glazing. Keep the centre clear for the clock.
	for k in 8:
		var start=points.size()
		for row in 4:
			for j in 8:
				var angle=PI*(k+j/7.)/8.
				var p=Vector3(9.36*cos(angle),3.37+2.23*sin(angle)+.045+row*.072,6.13*s)
				p-=front*(.19+.031*sin(row*PI/3.))
				_put(p,-front+U*.27*(row-1.5),BRAID,j/7.,row/3.)
		_join(start,7,3)

func _hall(deck):
	# Solid rings and underside of the glass lantern. Leave the opal
	# segments exposed rather than putting opaque metal across the light.
	for j in 2:
		var r=2.062-j*.712
		var y=6.628-.774*j
		bend(BRAID,U*(y-.054),X,Z,U,r+.081,r+.082,.116,0.,PI*.25,8,8,.011)
		bend(SHELL,U*(y-.161),X,Z,-U,r-.146,r+.057,0.,0.,PI*.25,8,8,.009)
	bend(BRAID,U*6.126,X,Z,U,.867,.842,.115,0.,PI*.5,10,4,.011)
	bend(BRAID,U*5.327,X,Z,U,.649,.627,.093,0.,PI*.5,10,4,.013)
	for p in deck.stanchions:
		var f=X*-signf(p.x)
		bend(BRAID,p+U*.37,X,Z,U,.411,.366,.165,0.,TAU,12,1,.016)
		bend(BRAID,p+U*3.047,X,Z,U,.308,.308,.21,0.,TAU,12,1,.024)
		bend(SHELL,p+U*4.953,X,Z,U,.395,.592,.342,0.,PI,10,2,.025)
		chase(SHELL,p+U*1.711+f*.288,U*.967,Z*.147,f,.036)
		chase(LILY,p+U*1.711+f*.321,Z*.188,U*.217,f,.029,6)
	for s in [-1,1]:
		_canopy(s)
		for k in [-1,0,1]:
			var p=X*9.12*s+Z*4*k
			chase(SHELL,p+U*5.023,Z*1.644,U*.151,-X*s,.026)
		# Trim the sides of the runner between the rose and the navigation desk.
		tape(X*s*1.181+U*.02-Z*5.28,Z,X,U,3.318,.14)
		for z in [-4.,0.,4.]:
			tape(X*s*8.814+U*.019+Z*z,Z,X,U,3.987,.165)

func _bridge(s):
	var base=preload("res://packet_bridge.gd").BASE
	var f=Z*s
	var c=base+f*2.823
	chase(SHELL,c+U*2.699+f*.165,X*1.213,U*.098,f,.011)
	chase(WING,base+U*3.454+f*4.038,X*1.978,U*.426,f,.081,24,6)
	for j in [-1,1]:
		var p=c+X*.536*j
		chase(LILY,p+U*.568+f*.167,X*.348,U*.346,f,.052,8,6)
		bend(BRAID,p+U*2.022+f*.221,X,U,f,.324,.41,0.,0.,PI,14,2,.014)
		tape(p+U*1.305+X*.483*j+f*.149,U,X,f,2.548,.071)
		tape(p+U*.191+f*.167,X,U,f,.789,.057)
		tape(p+U*.949+f*.167,X,U,f,.789,.057)
	# Ship's name sits amidships of the scrolls, never under them.
	var axis=Vector3(.683*s,0.,.731).normalized()
	var out=Vector3(axis.z*s,0.,-absf(axis.x))
	var nose=Vector3(4.068*s,.964,-49.491)+out*.167
	chase(WING,nose,axis*2.901,U*.895,out,.156,24,6)
	var side=Vector3(9.1*s,1.62,-43.)
	var dir=Vector3(.675*s,0.,1.).normalized()
	var norm=Vector3(dir.z*s,0.,-absf(dir.x))
	chase(SHELL,side+norm*.051,dir*3.325,U*.211,norm,.041,22)
	chase(SHELL,side-U*1.28+norm*.051,dir*3.325,U*.211,norm,.041,22)
	var side_f=X*s
	for k in [-1,1]:
		var ornate=base+U*6.441+side_f*4.215+Z*1.023*k
		chase(SHELL,ornate,Z*1.014,U*.142,side_f,.021,10,2)
		chase(SHELL,base+U*6.441+f*3.47+X*1.201*k,X*1.187,U*.143,f,.021,10,2)
		chase(SHELL,base+U*3.876+f*3.936+X*2.469*k,X*.91,U*.095,f,.02,8,2)
	var stack=base+X*s*1.586+U*6.75-Z*.419
	boss(ANCHOR,stack+(U+Z*.23)*3.39+X*s*1.189,Z*.487,U*.476,X*s)

func _rails(deck):
	# The existing handrail top is continuous and 1.03 m above its deck.
	# Small corner castings follow the ramp pitch below the wood handhold.
	var stops=[Deck.AFT,19.,14.,13.6,8.,Deck.STAIR_HEAD,-12.,-26.,-27.6,-31.,-33.2,-39.,-47.,Deck.FORE]
	for s in [-1,1]:
		for k in range(1,stops.size()):
			var z0=stops[k-1]
			var z1=stops[k]
			var a=Vector3(s*(deck.width_at(z0)-.20),deck._level(0,z0),z0)
			var b=Vector3(s*(deck.width_at(z1)-.20),deck._level(0,z1),z1)
			var dir=(b-a).normalized()
			var inward=dir.cross(U).normalized()*-s
			var count=maxi(1,ceili(a.distance_to(b)/1.55))
			if a.distance_to(b)<.8:continue
			var width=a.distance_to(b)/count
			for i in count:
				var q=a.lerp(b,(i+.5)/count)
				chase(BRAID,q+U*.999+inward*.064,dir*width*.5,U*.026,inward,.005,1,1)
				if i%2==0:
					chase(SHELL,q+inward*.024+U*.754,dir*width*.49,U*.182,inward,.027,4,2)
				else:
					chase(BOSS,q+inward*.027+U*.754,dir*.114,U*.114,inward,.028,2,2)

func _sounding_bell():
	# Local to the swinging axis. Leave the lip and the pull rope clear.
	bend(BRAID,-U*.477,X,Z,U,.422,.396,.107,0.,PI*.5,10,4,.009)
	bend(SHELL,-U*.803,X,Z,U,.513,.429,.327,PI*.25,PI*.5,12,4,.019)
	bend(BRAID,-U*1.213,X,Z,U,.681,.665,.067,0.,PI*.5,10,4,.009)
	boss(BOSS,-U*.816+Z*.497,X*.172,U*.172,Z,20)
	boss(ANCHOR,-U*.83-Z*.494,X*.154,U*.154,-Z,20)

func build(liner,mat):
	var deck=liner.route
	_counter(deck.spots[0].p)
	_glass(deck.spots[1].p)
	_chart(deck.spots[2].p)
	_hall(deck)
	_flush(liner.ship,mat,"SaloonSilver")
	_tower(deck.spots[3].p)
	for s in [-1,1]:_bridge(s)
	chase(WING,Vector3(0.,.995,23.147),X*3.064,U*.872,Z,.144,22,6)
	boss(ANCHOR,Vector3(0.,.943,-52.338),X*.457,U*.457,-Z)
	_flush(liner.ship,mat,"MailLine")
	_rails(deck)
	_flush(liner.ship,mat,"Handrails")
	_sounding_bell()
	var fillet=_flush(liner.ship,mat,"BellChasing")
	fillet.position=liner.pendulum.position
