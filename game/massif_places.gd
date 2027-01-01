extends "res://massif_provinces.gd"
## Fixed, seed-dependent places on the outlying shoulders of each valley.
## None of the moving scenery is required to read the playable route.
var supports=[]
var anchors=[]
var whale_start=Vector3(22,28,-52)
var companions=[]
var whale_heading=0.0
var courses=[]
var basins=[]
const ORBIT=96

func install(world):
	route=world.route
	basins=world.basins
	palette=world.pal
	biome=world.biome
	zone=world.zone
	mat=world.geology_mat
	back=world.backdrop_mat
	scene=world.animations
	decor=world.extras
	rng.seed=world.layout_code*271828+world.layout_stage*277+71
	accents=world.stations
	for region in 4:
		var m=MeshBatch.new()
		var side=1 if (world.layout_code+region)%2==1 else -1
		var z=lerpf(route.camps[region].p.z,route.camps[region+1].p.z,0.72 if biome==0 and region==0 else 0.51)
		var a=_site(world,side,z)
		var b=_site(world,-side,z-0.123*route.dry_span(region))
		if a==null or b==null: continue
		match biome:
			0:
				_post(m,a,side)
				if zone==6: _shell(m,b,-side)
				else: _planks(m,b,2.61,Color("edd5ab"),Color("397e92"))
				_pillar(m,b,4.17)
				if region in [0,2]: _cable(m,a,b,side,world)
			1:
				_arch(m,a,side)
				_mill(m,b,-side,8.7)
			2:
				_lode(m,a,side)
				_lode(m,b,-side)
			3:
				_station(m,a,side)
				_observatory(m,b,-side)
			4:
				_town(m,a,side)
				_lamps(m,b+U*5.7,-side)
				for j in range(-1,2):
					accents.lantern(b+U*7.88+R*side+B*j*2.3,MINT if zone==10 else GOLD)
			5:
				_mill(m,a,side,10.35)
				_bells(m,b,-side)
		if biome in [0,5]:
			var p=a+Vector3(15*side,16.3+rng.randf_range(1.3,9.5),-9.4)
			_balloon(p,5.2+rng.randf_range(0.18,2.1),[RED,GOLD,CYAN,RED][region])
			if biome==5: _balloon(b+Vector3(-8*side,13.4,-7.6),4.35,[CYAN,RED,GOLD,RED][region])
		_finish_ornament()
		_register(world,a,b,side)
		m.emit(scene,mat,"Vantage")
	_finish_cascade(world)
	if biome==3:
		_white_whale()
		for j in range(2):
			var calf=whale.duplicate()
			scene.add_child(calf)
			companions.append(calf)

func _white_whale():
	if zone==3:
		preload("res://depot_whale.gd").build(self)
	else:
		super._white_whale()

func _site(world,side:int,z:float):
	# Prefer an accessible shoulder. In very steep valleys widen the search
	# before omitting the landmark, never force a fallback across the path.
	var point=null
	var best=-INF
	var center=route.trail_x(z)
	for i in range(208):
		var x:float
		var target:float
		if i<45:
			x=clampf(center+side*rng.randf_range(26.0,87.0),route.X0+34.,route.X0+route.NX*route.CELL-34.)
			target=z+rng.randf_range(-22,19)
		else:
			if point!=null: break
			x=side*(23.0+9.22*((i-45)%11))
			target=z+5.7*((i-45)/11-7)
		if route.shore(): target=minf(-71.0,target)
		var v=route.place(x,clampf(target,22.-route.DEPTH,-15),4.4)
		if absf(v.x-route.trail_x(v.z))<19: continue
		if world.in_basin(v.x,v.z,11.):continue
		if route.shore() and (v.z> -69 or v.y<3.4): continue
		if world.path_near(v.x,v.z,11.2 if biome==1 else 8.65): continue
		if not _open(world,v): continue
		var hi=v.y
		var lo=v.y
		for j in 8:
			var a=j*TAU/8
			var h=route.height_at(v.x+cos(a)*3.8,v.z+sin(a)*3.8)
			hi=maxf(h,hi)
			lo=minf(h,lo)
		var score=v.y-2.05*(hi-lo)-0.071*absf(v.x-center)
		if biome==2: score+=minf(v.y-route.height_at(v.x-7.43*side,v.z),13.0)*1.1
		if score>best:
			best=score
			point=v
			point.y=minf(v.y+1.9,hi+0.064)
	if point!=null:
		world.reserved.append([point,8.1 if biome==1 else 6.2])
		anchors.append(point)
		world.shade_requests.append([point,5.5,false])
	return point

func _open(world,v:Vector3)->bool:
	for a in route.passages:
		if absf(v.x-a.x)<a.w+8.0 and absf(v.z-a.z)<a.l+8.0: return false
	for s in world.reserved:
		if absf(s[0].x-v.x)<s[1]+8.4 and absf(s[0].z-v.z)<s[1]+8.4: return false
	for mark in route.tiles:
		if absf(mark.p.z-v.z)<8.21 and absf(mark.p.x-v.x)<8.21: return false
	for span in route.bridges:
		var a=Vector2(span.from.x,span.from.z)
		var b=Vector2(span.to.x,span.to.z)
		var p=Vector2(v.x,v.z)
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<81.0: return false
	return true

func _pillar(m,p:Vector3,w:float):
	# Stone retaining walls stop below the surface at each individual corner.
	# This avoids the artificial 39-metre cylinders of the menu diorama.
	var previous=[]
	for j in range(13):
		var theta=j*PI/6.0
		var axis=Vector3(cos(theta),0,sin(theta))
		var start=p+axis*w
		var middle=start-U*0.24+axis*0.19
		var slope=route.height_at(middle.x,middle.z)
		var width=clampf((p.y-slope)*0.18,0.16,1.54)+0.19*cos(theta*5.24)
		var foot=route.point(middle.x+axis.x*width,middle.z+axis.z*width)-U*0.75
		foot.y=minf(foot.y,middle.y-0.39)
		if previous:
			var k=0.89+0.13*cos(theta-0.4)
			var border=palette[5].lerp(palette[8],0.5)*k
			var stone=palette[6].lerp(palette[5],0.47)*k
			m.tri(p,previous[0],start,border)
			m.band(previous[1],middle,start,previous[0],stone,border)
			m.band(previous[2],foot,middle,previous[1],stone*0.64,stone*1.09)
		previous=[start,middle,foot]

func _support(world,q:Vector3,radius:float):
	var root=route.point(q.x,q.z)
	world.trunks.append({"p":root,"radius":radius})

func _register(world,a:Vector3,b:Vector3,side:int):
	match biome:
		0:
			_support(world,a+R*side,1.45)
			_support(world,b,1.95)
		1:
			var axis=Vector3(0.46*side,0,-0.91).normalized()
			for sign_ in [-1,1]: _support(world,a+axis*sign_*5.38,1.75)
			_support(world,b,2.19)
		2:
			_support(world,a,1.93)
			_support(world,b,1.93)
		3:
			_support(world,a-B*0.68,1.63)
			_support(world,b,2.39)
		4:
			_support(world,a,1.77)
			for j in range(-1,2): _support(world,b+R*side+B*j*2.3,0.18)
		5:
			_support(world,a,2.19)
			for j in [-1,1]: _support(world,b+Vector3(0.82,0,-0.57*side)*3.0*j,0.49)

func _cable(m,a:Vector3,b:Vector3,side:int,world):
	var high=maxf(a.y,b.y)+8.6
	for i in range(31):
		var q=a.lerp(b,float(i)/30.0)
		high=maxf(high,route.height_at(q.x,q.z)+10.7)
	var start=a+B*2.65
	var end=b+B*2.65
	start.y=high
	end.y=high+0.75
	for x in [start,end]:
		var base=route.point(x.x,x.z)
		var offset=Vector3(0.81,0,0.33)
		for k in [-1,1]:
			m.pole(base+offset*k-U*1.7,x+offset*k*0.25,0.17,0.12,WOOD)
		m.box(x,Vector3(2.43,0.36,1.1),BLUE)
		world.trunks.append({"p":base,"radius":0.64})
	var previous=start
	for i in range(1,21):
		var f=i/20.0
		var p=start.lerp(end,f)-U*3.7*sin(PI*f)
		m.pole(previous,p,0.058,0.058,INK,4,false)
		previous=p
	var cabin=MeshBatch.new()
	cabin.box(-U*2.08,Vector3(3.75,2.03,2.30),RED)
	cabin.box(-U*1.68,Vector3(3.81,0.81,2.34),BLUE)
	cabin.box(-U*1.08,Vector3(3.92,0.25,2.51),CHALK)
	cabin.box(-U*2.51,Vector3(3.79,0.15,2.37),GOLD)
	cabin.box(-U*3.06,Vector3(3.32,0.24,1.93),BRASS)
	for k in [-1,1]:
		cabin.pole(Vector3(k*1.19,-1.08,0),Vector3(k*0.42,0,0),0.097,0.08,INK)
		cabin.box(Vector3(k*0.72,-1.78,0),Vector3(0.11,0.97,2.38),CHALK)
	cabin.box(Vector3.ZERO,Vector3(1.41,0.22,0.4),INK)
	var car=cabin.emit(scene,mat,"AerialMail")
	car.rotation.y=atan2(-(end.z-start.z)*signf(end.x-start.x),absf(end.x-start.x))
	supports.append([car,start,end,side])

func tick(time:float,p:Vector3,low:bool):
	# The same course, including the weather and moving cable cars, is
	# evaluated from the run clock on every device.
	super.tick(time,Vector3.ZERO,low)
	if waterfall: waterfall.set_shader_parameter("elapsed",time)
	for e in supports:
		var t=0.5+0.475*sin(time*0.099+e[3]*0.47)
		e[0].position=e[1].lerp(e[2],t)-U*3.7*sin(t*PI)
		e[0].rotation.z=0.041*sin(time*1.42+e[3])
	if whale and not courses.is_empty():
		if zone==3:
			var detail=preload("res://field_quality.gd").level_from_low(low)
			preload("res://depot_whale.gd").tune(whale,detail)
			for calf in companions:preload("res://depot_whale.gd").tune(calf,detail)
		_pass(whale,courses[0],time,p,low)
		_pass(companions[0],courses[1],time-1.5,p,low)
		_pass(companions[1],courses[2],time-7.3,p,low)

func prepare_flight():
	if not whale: return
	var across=R.rotated(U,whale_heading)
	var ahead=-B.rotated(U,whale_heading)
	var side=signf(whale_start.dot(across))
	if absf(side)<0.1: side=1.0
	var eye=U*1.49-ahead*4.36
	var primary
	var cost=INF
	# A body as long as a house can touch a ridge even if its centre is
	# clear. Bring the pod a little nearer if a pass would obscure it.
	for f in [1.0,0.75,0.54,0.38]:
		var start=eye.lerp(whale_start,f)
		var sample=_orbit(start,side,1.32*f,(start-eye).dot(ahead))
		var actual=(sample.h[0]-eye.y)/(start-eye).dot(ahead)
		var score=maxf(0.0,actual-0.423)*10.0+(1.0-f)
		if score<cost:
			primary=sample
			cost=score
		if actual<0.447: break
	# Over a very steep first pitch even a clear starting point can be
	# pushed out of frame by the next ridge. Move this small family onto a
	# lower orbit above the near shoulder, preserving angular scale.
	if (primary.h[0]-eye.y)/primary.depth>0.492:
		for depth in [21.4,15.1,10.3]:
			for ratio in [0.24,-0.26]:
				var start=eye+(ahead+across*side*ratio+U*0.302)*depth
				var sample=_orbit(start,side,depth*0.0215,depth)
				if (sample.h[0]-eye.y)/depth<(primary.h[0]-eye.y)/primary.depth:
					primary=sample
				if (primary.h[0]-eye.y)/primary.depth<0.469: break
			if (primary.h[0]-eye.y)/primary.depth<0.469: break
	courses.append(primary)
	var calf=primary.start+Vector3(21.8*side,5.79,-6.7).rotated(U,whale_heading)*primary.s
	courses.append(_orbit(calf,side,primary.s*0.49,primary.depth))
	courses.append(_orbit(route.camps[3].p+Vector3(-24*side,24,-42),side,1.36,59.0))

func _orbit(start:Vector3,sign_:float,s:float,depth:float):
	var x=R.rotated(U,whale_heading)*minf(31.0,depth*0.52)*sign_
	var z=B.rotated(U,whale_heading)*minf(15.0,depth*0.227)
	var levels=PackedFloat32Array()
	levels.resize(ORBIT)
	for i in range(ORBIT):
		var a=i*TAU/ORBIT
		var p=start-x*sin(a)+z*(1.0-cos(a))
		var along=(-x*cos(a)+z*sin(a)).normalized()
		var across=along.cross(U)
		var height=start.y
		for j in range(-3,4):
			var center=p+along*(3.25*j*s)
			for k in range(-1,2):
				var q=center+across*(3.31*k*s)
				var ground=route.height_at(q.x,q.z)
				if route.get("tors")!=null:
					ground=maxf(ground,route.tors.highest(q.x,q.z))
				if route.get("grottes")!=null:
					ground=maxf(ground,route.grottes.span(q).y)
				for basin in basins:
					if basin[0].has_point(Vector2(q.x,q.z)):
						ground=maxf(ground,basin[1]+18.)
				var roof=route.passage_at(q)
				if roof!=null: ground=maxf(ground,route.crown_pos(roof,q.x,q.z))
				height=maxf(height,ground+7.02*s+1.32)
		levels[i]=height
	# A periodic upper envelope limits climb speed on approach and descent.
	for i in range(2*ORBIT):
		var a=i%ORBIT
		levels[a]=maxf(levels[a],levels[(a+ORBIT-1)%ORBIT]-1.64)
	for i in range(2*ORBIT-1,-1,-1):
		var a=i%ORBIT
		levels[a]=maxf(levels[a],levels[(a+1)%ORBIT]-1.64)
	var h=levels.duplicate()
	for i in range(ORBIT):
		h[i]=0.5*levels[i]+0.25*(levels[(i+1)%ORBIT]+levels[(i+ORBIT-1)%ORBIT])+0.93
	return {"start":start,"x":x,"z":z,"h":h,"s":s,"depth":depth}

func _pass(actor:Node3D,course:Dictionary,t:float,camera:Vector3,low:bool):
	var theta=t*0.091
	var at=course.start-course.x*sin(theta)+course.z*(1.0-cos(theta))
	var s=course.s
	var alpha=fposmod(theta/TAU,1.0)*ORBIT
	var idx=floori(alpha)%ORBIT
	at.y=lerpf(course.h[idx],course.h[(idx+1)%ORBIT],alpha-floorf(alpha))+1.36*s*sin(0.44*t)
	actor.visible=at.distance_squared_to(camera)<(21200.0 if low else 56000.0)
	if not actor.visible: return
	var tangent=(-course.x*cos(theta)+course.z*sin(theta)).normalized()
	actor.position=at
	actor.scale=Vector3.ONE*s
	actor.rotation=Vector3(0.067*sin(0.53*t),atan2(tangent.z,-tangent.x),-0.089*cos(0.59*t))
	var flap=-0.037+0.32*sin(t*1.12)
	actor.get_child(0).rotation.x=-flap
	actor.get_child(1).rotation.x=flap
	actor.get_child(2).rotation.z=0.45*sin(t*1.41+1.27)
	var phase=fposmod(t*0.169+0.23*s,1.0)
	var mist=actor.get_child(3)
	mist.visible=phase<0.51 and not low
	if mist.visible:
		var size=sin(phase*PI/0.51)
		mist.scale=Vector3(0.24+phase*2.61,maxf(0.01,size),0.24+phase*2.61)
		mist.position=Vector3(-4.02+phase*0.58,2.78+phase*1.82,0)
