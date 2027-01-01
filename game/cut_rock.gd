extends RefCounted
## Make a continuous rock mass first. All disturbances are defined in metres,
## not in terrain rows or quantised height bands. Do not round heights until
## the last, lossless serialisation step. The course is fitted separately.
const Summit=preload("res://citadel.gd")
const Upland=preload("res://highpath.gd")
var g=RandomNumberGenerator.new()
var blocks=[]
var by_row=[]
var warp=FastNoiseLite.new()
var veins=FastNoiseLite.new()
var ridges=FastNoiseLite.new()

func form(r):
	g.seed=89368+r.terrain_seed*12031
	var sources=[warp,veins,ridges]
	for i in 3:
		var n=sources[i]
		n.seed=g.randi_range(123,213798334)
		n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency=[0.011,0.051,0.023][i]
		n.fractal_type=FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves=2
		n.fractal_gain=0.44
	r.walls.clear()
	r.shelf_spots.clear()
	r.safe_line.clear()
	r.edges.clear()
	r._ridges.clear()
	by_row.resize(r.NZ+1)
	for i in by_row.size():by_row[i]=[]
	for k in 4:
		plan(r,k)
	var way=Upland.new()
	fill(r)
	way.sketch(r)
	way.fit(r)
	finish(r)
	preload("res://rest_pockets.gd").new().fit(r)

func plan(r,k:int):
	var span=r.dry_span(k)
	var shore=k==0 and r.biome==0
	var d=r.segment_z[k]+span*g.randf_range(0.285,0.703)
	if shore:d=clampf(g.randf_range(84.0,span*0.81),76,span-18.)
	var cx=r.trail_x(-d)
	var direct=lerpf(r._bend[k],r._bend[k+1],(d-r.segment_z[k])/span)
	var side=r._dirs[k]
	if absf(cx+34*side)>117.:side=-side
	var altitude=clampf(r.segment_y[k]*g.randf_range(0.38,0.74),13.3,30.)
	var width=g.randf_range(8.,25.)
	var shape=g.randi_range(0,4)
	var tilt=g.randf_range(0.13,0.70)*(-1.0 if g.randf()<0.5 else 1.0)
	var gap=g.randf_range(11.,28.)
	var rim=clampf(cx+side*gap,-102.,102.)
	if shore and signf(r.passages[0].x)!=signf(rim) and d<100:
		rim=lerpf(rim,r.passages[0].x,0.44)
	var floor_=r._camp_y[k]+(r.segment_y[k]-altitude)*0.44
	var w={"k":k,"x":cx,"d":d,"y":floor_,"height":altitude,"gap":gap,"side":side,
		"ledge":rim,"steps":0,"cuts":[],"shift":[],"r":width,"tilt":tilt,"style":shape,
		"edge":g.randf_range(0.94,3.6),"depth":g.randf_range(7.0,16.0),"direct":direct,
		"tooth":g.randf_range(0.058,0.133),"bias":g.randf_range(0.,6.28)}
	if k==r.citadel:Summit.prepare(r,w,g)
	if r.crossings!=null:r.crossings.shape(r,k,w)
	r._ridges.append(width)
	r.walls.append(w)
	# Large eroded bay, its two projecting cheeks and a disrupted spur.
	var pivot=cx+g.randf_range(-13.,13.)
	var sign_=-1. if g.randf()<0.5 else 1.
	var heading=atan(tilt)+g.randf_range(-0.67,0.67)
	_feature(r,pivot,d+7.,g.randf_range(11.,21.),g.randf_range(9.,21.),heading,-g.randf_range(10.,24.),shape%3)
	var a=pivot+side*g.randf_range(15.,24.)
	_feature(r,a,d-3.,g.randf_range(4.8,13.4),g.randf_range(11.,26.),heading+0.32,g.randf_range(8.,23.),1)
	_feature(r,pivot-side*23.,d+5.,g.randf_range(5.2,14.),g.randf_range(9.,21.),-heading,g.randf_range(7.,19.),2)
	_feature(r,direct,d-4.,g.randf_range(4.4,9.6),g.randf_range(14.,29.),heading+1.37,g.randf_range(8.5,19.),2)
	var n=roundi(span*0.136)+g.randi_range(2,8)
	for i in n:
		var v=r.segment_z[k]+span*g.randf_range(0.078,0.945)
		var x=r.trail_x(-v)+g.randf_range(-76.,76.)
		var facing=sign_*g.randf_range(-1.65,1.65)+tilt
		var band=i%5
		var ax=g.randf_range(3.15,12.3)
		var az=g.randf_range(5.,18.)
		if band==3:
			az*=1.65
			ax*=0.7
		var weight=g.randf_range(4.2,18.)*(-1 if band in [1,3] else 1)
		_feature(r,x,v,ax,az,facing,weight,g.randi_range(0,3))

func _feature(r,x:float,d:float,ax:float,az:float,angle:float,amount:float,kind:int):
	var si=sin(angle)
	var co=cos(angle)
	var extent=maxf(ax,az)*1.66+4.0
	var body={"x":x,"d":d,"hx":co/ax,"hz":si/ax,"vx":-si/az,"vz":co/az,"w":amount,
		"n":kind,"extent":extent,"toe":g.randf_range(0.59,0.96),"skew":g.randf_range(-0.29,0.27)}
	blocks.append(body)
	for i in range(maxi(0,int((d+r.Z0-extent)/r.CELL)),mini(r.NZ+1,ceili((d+r.Z0+extent)/r.CELL)+1)):
		by_row[i].append(body)

func fill(r):
	var width:int=r.STRIDE
	r.values.resize(width*(r.NZ+1))
	for iz in r.NZ+1:
		var d=float(iz)*r.CELL-r.Z0
		var k=r._area(d)
		var w=r.walls[k]
		var u=r._phase(k,d)
		var near=k+int(u>0.5)
		var center_x=r._bend[near]
		var dz=d-r.segment_z[near]
		var cx=r.path[iz]
		var ground=r.heights[iz]
		var bank=(r.segment_z[k+1]-d)
		var landfall=r.biome==0 and k==0
		var slope_y=0.
		if d<0:slope_y=-maxf(0,-d-6.)*0.57
		if d>r.DEPTH:slope_y=-maxf(0,d-r.DEPTH-6.)*2.65
		var edge_factor=smoothstep(0.,14.,minf(d-r.segment_z[k],bank))
		var blend_side=r.walls[clampi(k+(-1 if u<0.5 else 1),0,3)].style
		# Displace the geological folds in both horizontal directions. Only
		# their measure at a camp tends to zero, never whole altitude bands.
		for ix in width:
			var x=r.X0+ix*r.CELL
			var macro=r.hill_noise.get_noise_2d(x,d)
			var m=r.terrain_noise.get_noise_2d(x,d)
			var tiny=r.local_noise.get_noise_2d(x,d)
			var bow=warp.get_noise_2d(x,d)
			var f=veins.get_noise_2d(x+4.0*m,d+2.45*macro)
			var rock=ridges.get_noise_2d(x+bow*14.+2.*f,d+macro*16.+tiny*2.7)
			var xp=x+5.1*m+1.18*f+0.54*tiny
			var dp=d+3.55*rock+1.5*f-0.57*tiny
			var dx=xp-w.direct
			var pinch=w.depth*sin(dx*w.tooth+w.bias)
			var face=w.d+clampf(dx*w.tilt,-18.,18.)+pinch+7.5*bow+4.75*m
			var step_=smoothstep(face-w.edge,face+w.edge,dp)
			var wall=(step_-smoothstep(w.d-22.,w.d+22.,d))*w.height
			var outside=smoothstep(47.,101.,absf(x-cx))
			var spur=(0.5-absf(rock*1.27+0.12))*17.9
			var noise=(14.3*macro+8.1*bow+7.2*m+4.6*rock+spur+3.2*f+1.18*tiny)
			var lateral=0.
			var weathered=0.
			for a in by_row[iz]:
				var ax=xp-a.x
				if absf(ax)>a.extent: continue
				var az=dp-a.d
				var b=ax*a.hx+az*a.hz
				var c=ax*a.vx+az*a.vz
				if absf(c)>1.55 or absf(b)>1.64:continue
				b+=c*c*a.skew
				var dist=b*b+c*c
				if dist>2.1: continue
				var t=0.0
				match a.n:
					0: t=1.0-smoothstep(0.08,1.78,dist)
					1: t=(1.0-smoothstep(a.toe*0.65,1.28,dist))*(0.91+0.18*b-0.13*c)
					2: t=(1.0-smoothstep(0.25,1.27,absf(b)+c*c*0.66))*(1.0-smoothstep(0.62,1.21,absf(c)))
					_: t=(1.0-smoothstep(0.60,1.13,dist))*(0.76+0.29*c)
				lateral+=t*a.w
			lateral=clampf(lateral,-31.,32.)
			var shoulder=sin((x+4*bow)*0.096+d*0.056+r._wave2)*2.1
			var dx_cam=x-center_x
			var flank=smoothstep(31.,936.,dx_cam*dx_cam+dz*dz)
			var height=ground+slope_y+noise*(0.42+0.58*flank+0.78*outside)+shoulder
			height+=lateral*(0.21+0.79*flank)+wall*edge_factor*(1.0-0.77*outside)
			height+=outside*(macro*28.+rock*11.)
			# A different character for each mountain, kept subordinate to
			# the two dimensional ridges rather than stamping in terraces.
			weathered=_weathering(w.style,rock,f,m,xp,dp,macro,bow)
			if blend_side!=w.style and absf(dz)<16.:
				var previous=_weathering(blend_side,rock,f,m,xp,dp,macro,bow)
				weathered=lerpf(previous,weathered,.5+.5*smoothstep(0.,16.,absf(dz)))
			height+=weathered*flank
			var limit=0.68+0.16*sin(PI*clampf(d/r.DEPTH,0.,1.))+0.081*macro
			height-=smoothstep(limit,1.065,absf(x/r.X0))*(52.+25.*(1.+m))
			if k==r.citadel:
				height=Summit.height(r,w,x,d,height,macro,m,f,bow,rock,flank,lateral)
			if landfall and d<112.:height=r._beach(x,d,height,m,tiny)
			if r.zone==6:
				# Diagonal wave-cut coves alternate with resistant reef spines.
				var shelf=absf(sin(.085*x+.042*d+2.6*bow+macro))
				var gap=(1.-smoothstep(.04,.39,shelf))*smoothstep(.18,.72,.46+m)
				var spur_top=smoothstep(.55,.88,shelf)*smoothstep(-.4,.35,rock)
				var erode=(spur_top*16.-gap*23.+3.*f)*flank
				if d<94.:
					var channel=smoothstep(19.,45.,absf(x+7.*bow))*smoothstep(3.,26.,d)
					var reef=lerpf(-6.5+f,5.8+7.*rock,smoothstep(.27,.82,shelf+bow*.44))
					height=lerpf(height,reef,channel*(1.-smoothstep(47.,94.,d)))
				height+=erode*smoothstep(49.,105.,d)
			elif r.zone==7:
				# A dry ravine cuts into tilted sandstone plateaux. Scour the
				# exposed edge and keep the lee slope low for shade and detours.
				var band=cos(x*.047+d*.052+macro*3.6+.38*m)
				var table=smoothstep(.16,.56,band+.36*bow)
				var gully=1.-smoothstep(.09,.42,absf(band+.61+.14*m))
				var dune=sin(.142*x-.055*d+2.6*rock)*2.32
				height+=flank*((table-.46)*21.-gully*13.+dune+f*1.4)
			r.values[iz*width+ix]=height

func _weathering(style:int,rock:float,f:float,m:float,xp:float,dp:float,macro:float,bow:float)->float:
	match style:
		1:return (smoothstep(0.18,0.46,rock+f*0.33)-0.2)*11.
		2:return -11.0*(1.-smoothstep(0.03,0.34,absf(rock-m*0.44)))
		3:return 9.7*sin((xp+dp*0.6)*0.172+4.5*macro+bow)
		4:return (0.53-absf(f+m*0.66))*10.
	return 0.

func finish(r):
	# Merge the old tide and traversable cave volumes with the eroded rock,
	# keeping solid ground beneath both sidewalls. Never snap by elevation.
	for iz in r.NZ+1:
		var d=iz*r.CELL-r.Z0
		var k=r._area(d)
		var station=k+int(d>(r.segment_z[k]+r.segment_z[k+1])*0.5)
		var dist=d-r.segment_z[station]
		var x0=r._bend[station]
		var arch=r._under_arch.get(iz)
		for ix in r.STRIDE:
			var x=r.X0+ix*r.CELL
			var id=iz*r.STRIDE+ix
			var h=r.values[id]
			if arch!=null:
				var z=absf(d+arch.z)/arch.l
				var a=absf(x-arch.x)/arch.w
				if a<2.06 and z<1.80:
					var y=arch.y+(d+arch.z)*arch.grade
					var rim=smoothstep(0.48,1.23,a)*arch.lift
					var mix_=(1.-smoothstep(1.06,2.03,a))*(1.-smoothstep(1.,1.8,z))
					var warp_=r.terrain_noise.get_noise_2d(x,d)*0.48+r.local_noise.get_noise_2d(x,d)*0.22
					h=lerpf(h,y+rim+warp_,mix_)
			if absf(dist)<20. and absf(x-x0)<20.:
				var distance=Vector2(x-x0,dist).length()
				distance*=1.+smoothstep(6.,16.,distance)*(.084*sin(.48*x+.27*d)+.09*r.terrain_noise.get_noise_2d(x,d))
				if distance<19.:
					h=lerpf(r._camp_y[station],h,smoothstep(6.7,17.2+sin(x*0.23+d*0.34),distance))
			r.values[id]=roundf(h*64.)/64.
