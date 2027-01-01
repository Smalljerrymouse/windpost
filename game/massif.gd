extends "res://ridge.gd"
## Regular cells with identical diagonals for play and rendering. The archived
## charts keep their own dimensions, so an old camp is never reprojected.
const CELL=1.5
var NX=192
var NZ=328
var X0=-144.0
const Z0=30.0
var STRIDE=193
const INTERVAL=6.0
var DEPTH=432.0
var values=PackedFloat32Array()
var path=PackedFloat32Array()
var heights=PackedFloat32Array()
var camps=[]
var layers=[]
var canyons=[]
var forest={}
var posts=[]
var outposts=[]
var boom=[]
var branch=[]
var airways=[]
var gradients=PackedFloat32Array()
var haze_floor=-85.0
var basin=[]
var terrain_seed=0
var altitude_step=0.0
var landmark=[]
var cliffs=[]
var viewpoints=[]
var terrain_noise=FastNoiseLite.new()
var local_noise=FastNoiseLite.new()
var hill_noise=FastNoiseLite.new()
var biome_style=0
var _wave=0.0
var _wave2=0.0
var _dirs=[]
var _camp_y=[]
var _bend=[]
var walls=[]
var safe_line=[]
var rugged=false
var grottes=null
var vaults={}
var tors=null
var citadel=-1
var special=-1
var crossings=null
var aid_pad=Vector3.INF
const Bay=preload("res://basin.gd")
const Citadel=preload("res://citadel.gd")
const CutRock=preload("res://cut_rock.gd")
const StoneRoofs=preload("res://stone_roofs.gd")
var notches=PackedFloat32Array()
var contour=PackedFloat32Array()
var shelf_spots=[]
var edges=[]
var _ridges=[]
var bridge_cells={}
var beam_signs=[]
var live_time=0.0
var broken={}
var passages=[]
var segment_z=[]
var segment_y=[]
var currents=[]
var cache_map={}
var _under_arch={}
var dress=0
var chapter_seed=0
var from_atlas=false
var route_length=0
var pilot_seconds=0.0
var expedition_index=0
var tested_pass=0
var local_word=""
# The grid stays 1.5 m. Rows are labels along the route; their physical
# separation changes between cols. The same seed produces the same profile.
const SPANS=[
	[144,76.5,129,82.5], [79.5,154.5,78,120], [127.5,60,159,85.5],
	[76.5,132,105,118.5], [160.5,76.5,133.5,61.5], [103.5,142.5,117,69]
]
const RISES=[
	[37,32,44,35],[37,66,43,68],[43,39,53,36],
	[45,58,57,74],[49,37,40,28],[66,65,76,57]
]
const LOCAL_NAMES=[["珊瑚湾","简灯礁"],["落日崖","赤沙门"],["兰雨溪","回声穴"],["望鲸台","霜浮桥"],["夜枭谷","碎星湾"],["破晓岭","燃云脊"]]
func dry_span(k:int)->float:
	return segment_z[k+1]-segment_z[k]

func _area(d:float)->int:
	if d<segment_z[2]:
		return 0 if d<segment_z[1] else 1
	return 2 if d<segment_z[3] else 3

func _phase(k:int,d:float)->float:
	return clampf((d-segment_z[k])/dry_span(k),0.0,1.0)

func z_of(row:int)->float:
	var k=clampi(row/length,0,3)
	return -(segment_z[k]+(row-k*length)*dry_span(k)/float(length))

var living
func sea_level(t:float)->float:
	var phase=t*(0.181+0.008*(terrain_seed%11))+wind_phase
	if living!=null and voyage_live:return living.tide(t,phase)
	return -1.80+1.15*sin(phase)

func shore() -> bool: return stage>=0 and biome==0

func _dimensions(large:bool):
	NX=224 if large else 192
	NZ=456 if large else 328
	STRIDE=NX+1
	X0=-.5*CELL*NX
	DEPTH=NZ*CELL-2.*Z0

func _profile():
	var spans=SPANS[biome].duplicate()
	var rises=RISES[biome].duplicate()
	dress=rng.randi_range(0,1)
	chapter_seed=terrain_seed
	local_word=LOCAL_NAMES[biome][dress]
	# Change the order and proportions of the ascents without moving the edges.
	if dress==1:
		for arr in [spans,rises]:
			var c=arr[1]
			arr[1]=arr[2]
			arr[2]=c
	# Permute the passes together, preserving a long coast for the shipwreck.
	for i in range(3,0,-1):
		var swap=rng.randi_range(1 if biome==0 else 0,i)
		for arr in [spans,rises]:
			var a=arr[i]
			arr[i]=arr[swap]
			arr[swap]=a
	segment_z=[0.0]
	segment_y=[]
	# Move the internal borders independently of the outer boundary.
	for i in 3:
		var min_len=129.0 if biome==0 and i==0 else 60.0
		var transfer=clampf(1.5*rng.randi_range(-13,13),min_len-spans[i],spans[i+1]-60.0)
		spans[i]+=transfer
		spans[i+1]-=transfer
	if rugged:
		# Distribute the additional depth along the distinct watersheds.
		var remainder=DEPTH
		for i in 4:
			spans[i]=snappedf(spans[i]*1.26+19.5,1.5) if i<3 else remainder
			remainder-=spans[i]
			rises[i]=float(rises[i])*1.145
		Citadel.layout(self,spans,rises)
		Bay.profile(self,spans,rises)
	for i in 4:
		segment_z.append(segment_z.back()+spans[i])
		segment_y.append(float(rises[i])+rng.randf_range(-6.0,6.0)+minf(5.5,stage/6.0))
	segment_z[4]=DEPTH
	live_time=0.0
	broken={}
	passages.clear()
	currents.clear()
	bridge_cells.clear()
	beam_signs.clear()
	cache_map.clear()
	_under_arch.clear()


const SkyCycle=preload("res://weather_cycle.gd")
var front_length=0.0
var refuges=[]
var squalls=[]
var fronts=[]
var change_in=0.0
var forecast=0
var voyage_live=false

func in_waterway(p:Vector3)->bool:
	if crossings==null or absf(p.x)>=119.:return false
	var k=_area(-p.z)
	var w=walls[k]
	return w.has("basin_kind") and -p.z>=segment_z[k]+11. and -p.z<=segment_z[k+1]-11. and p.y<w.water+1.7

func update_climate(t:float):
	if living!=null and voyage_live:
		SkyCycle.tick(self,t*living.rate)
		live_time=t
		change_in/=living.rate
	else:SkyCycle.tick(self,t)

func classic_shelter(p:Vector3)->int:
	# Classic has no front cycle. Both loose parcels and their owners
	# still use real roofs and the same open rain leaves.
	if roof(p)<9999.:return 5
	if zone==2 and living!=null:return living.shade(p,live_time)
	return -1

func shelter_at(p:Vector3)->int:
	if zone==7 and has_meta("windpost") and get_meta("windpost").shade_at(p):return 7
	var cover=SkyCycle.cover_at(self,p)
	if cover<0 and living!=null:
		if zone==2 and living.shade(p,live_time)==1:return 1
		if zone in [1,7] and weather==6 and living.in_shadow(self,p):return 7
	return cover


func storm_phase(a:Dictionary)->float:
	return fposmod(live_time/9.0+a.phase,1.0)

func build(s:int,level:int,difficulty:int):
	living=null
	vaults.clear()
	var new_zone=zone_at(s,level)
	var base=new_zone%6
	var lookup=chart_source(s,level)
	var actual=level/leg_count(s)*6+base
	var source="res://wild_maps/%03d.wp" if is_extended(s) else "res://maps/%03d.wp"
	var variant=new_zone if is_extended(s) and new_zone>=6 else -1
	if lookup>=0 and _read_bank(source%lookup,base,variant):
		from_atlas=true
		expedition_index=lookup
	else:
		survey(visible_code(s),actual,difficulty,0,is_extended(s),variant)
	code=s
	stage=level
	mode=difficulty
	rank=rank_of(s)
	zone=new_zone
	title=ZONES[zone]
	local_word=place_word(zone,dress,local_word)
	base_weather=opening_weather(zone,weather) if is_extended(s) else weather
	weather=base_weather
	forecast=weather
	voyage_live=is_extended(s)
	refuges.clear()
	squalls.clear()
	fronts.clear()
	front_length=0.0
	# Apply once after either source has rebuilt its old crossings and safe
	# route. Survey/packed_region must never bake this second pass back in.
	if shore():preload("res://massif_coast_rock.gd").new().carve(self)
	if voyage_live:
		SkyCycle.lay(self)
		preload("res://item_routes.gd").distribute(self)
		_rebuild_cache()
	update_climate(0.0)

# Opt in only after the atlas, weather and supplies have been restored.
# The new solids never enter the saved rock_pack or renumber an old hold.
func enable_solo_detours(mail:Array=[],encounters:Array=[]):
	if not rugged or tors==null or tors.detours_ready:return
	tors.detours_ready=true
	preload("res://solo_detours.gd").new().fit(self,mail,encounters)

func survey(s:int,level:int,difficulty:int,attempt:int=0,wild:bool=false,variant:int=-1):
	rugged=wild
	_dimensions(wild)
	grottes=null
	tors=null
	crossings=null
	citadel=-1
	special=variant
	if variant>=8:crossings=Bay.new()
	zone=level%6 if variant<6 else variant
	from_atlas=false
	tested_pass=attempt
	code=s
	stage=level
	mode=difficulty
	biome=stage%6
	length=18
	end=72
	rng.seed=code*2833+level*106897+787+attempt*1982147+maxi(variant,0)*269801
	terrain_seed=rng.randi_range(1,10000000)
	weather=[0,1,2,5,1,3][biome] if level<6 else rng.randi_range(0,5)
	if level==0 and code%4==3: weather=4
	if level<6 and terrain_seed%5==1: weather=[0,4,2,5,3,1][biome]
	wind_phase=rng.randf()*TAU
	title=NAMES[biome]
	_wave=rng.randf()*TAU
	_wave2=rng.randf()*TAU
	_camp_y=[0.0]
	_bend=[0.0]
	_dirs.clear()
	layers.clear()
	canyons.clear()
	cliffs.clear()
	basin.clear()
	airways.clear()
	viewpoints.clear()
	tiles.clear()
	rows.clear()
	main.clear()
	camps.clear()
	hazards.clear()
	bridges.clear()
	outposts.clear()
	posts.clear()
	forest.clear()
	branch.clear()
	_setup_noise()
	_profile()
	var forms=[0,1,2,3,4,5,6]
	var orientation=1.0 if rng.randf()<0.5 else -1.0
	for region in 4:
		var last=float(_bend[-1])
		var shift=rng.randf_range(20.0,minf(70.0,dry_span(region)*0.63))
		if rugged:shift=rng.randf_range(30.,minf(99.,dry_span(region)*.77))
		if region==0: shift=rng.randf_range(23.0,48.0)
		elif region==1 or rng.randf()<0.62: orientation=-orientation
		var border=75. if rugged else 57.
		if absf(last+orientation*shift)>border: orientation=-orientation
		var stop_x=snappedf(clampf(last+orientation*shift,-border,border),CELL)
		if absf(stop_x)<8: stop_x=9.0*orientation
		_bend.append(stop_x)
		var side=-1.0 if rng.randf()<0.5 else 1.0
		if absf((last+stop_x)*0.5+side*55)>79: side=-side
		_dirs.append(side)
		var gain=segment_y[region]
		_camp_y.append(_camp_y.back()+gain)
		var thick=rng.randf_range(4.05,7.1)
		var shape=forms.pop_at(rng.randi_range(0,forms.size()-1))
		var form=_form(shape)
		layers.append({"thick":thick,"style":shape%4,"form":form,"shelf":rng.randf_range(0.46,0.91),"lift":rng.randf_range(25,52)})
		canyons.append(rng.randf_range(48,80))
		cliffs.append(rng.randf_range(-4.0,6.0))
	peak=_camp_y[-1]
	drift=_bend[-1]
	path.resize(NZ+1)
	heights.resize(NZ+1)
	for zi in NZ+1:
		var along=zi*CELL-Z0
		path[zi]=_trail(along)
		heights[zi]=_base(along)
	_passages()
	if rugged:
		CutRock.new().form(self)
		if crossings!=null:crossings.cut(self)
		if variant>=6:walls[0]["variant"]=variant
	else:
		_scarps()
		_fill()
	_annotate()
	_itinerary()

# Each terrain type has a cross-section model. Their edges blend at the pass.
# 0 cuesta, 1 pillars, 2 hanging valley, 3 folded rock, 4 caldera, 5 glacial
# cut, 6 eroded stacks. They deform the playable surface, not just a skyline.
func _form(style:int):
	return {"id":style,"power":rng.randf_range(16,34),"t":rng.randf_range(0.3,0.68),
		"scale":rng.randf_range(0.063,0.128),"flip":(-1.0 if rng.randf()<0.5 else 1.0),
		"deep":rng.randf_range(0.55,1.35),"cross":rng.randf_range(-29.0,29.0)}

func _shape(form,delta:float,along:float,mid:float,large:float,detail:float)->float:
	var p=delta*form.flip+form.cross+mid*9.0
	var h=0.0
	match form.id:
		0:
			var the_edge=along+0.36*p-9.0*large
			h=smoothstep(-3.5,1.5,the_edge)*(1.0-smoothstep(1.5,42.0,the_edge))
		1:
			h=smoothstep(0.12,0.65,mid+0.16+detail*0.18+0.23*large)*1.25-0.18
		2:
			var cut=p+11.0*sin(along*0.086)
			h=smoothstep(7.0,16.0,absf(cut)+detail*3.0)-0.7
		3:
			h=sin(p*form.scale+along*0.119+mid)*0.56+0.37*mid
		4:
			var ring=sqrt(p*p+along*along*1.18)+large*8
			h=smoothstep(13.0,21.0,ring)-0.8*smoothstep(24.0,43.0,ring)-0.44
		5:
			h=0.37-1.36*(1.0-smoothstep(2.5,12.5,absf(p-along*0.73)+3.0*detail))
		6:
			var cut=absf(cos(p*0.144+large*3.7)+sin(along*0.157+mid*1.6))
			h=smoothstep(0.97,1.43,cut+0.42*detail)-0.23
	return h*form.power

func _setup_noise():
	var n=0
	for f in [terrain_noise,local_noise,hill_noise]:
		f.seed=terrain_seed+n*4521
		f.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency=[0.022,0.094,0.0083][n]
		f.fractal_type=FastNoiseLite.FRACTAL_FBM
		f.fractal_octaves=[3,2,2][n]
		f.fractal_gain=0.47
		n+=1

func _trail(d:float)->float:
	var k=_area(d)
	var t=_phase(k,d)
	var bulge=sin(PI*t)
	var line=lerpf(_bend[k],_bend[k+1],smoothstep(0,1,t))+bulge*(_dirs[k]*layers[k].lift+sin(d*0.067+_wave)*9.5+4*sin(d*0.107+_wave2))
	if biome==0 and k==0: line*=smoothstep(27.0,100.0,d)
	return line

func _base(d:float)->float:
	var k=_area(d)
	var t=clampf((d-segment_z[k]-8.5)/(dry_span(k)-17.0),0.0,1.0)
	var y=float(_camp_y[k])
	var gain=float(_camp_y[k+1])-y
	var u=t
	match layers[k].style:
		0: u=t-sin(TAU*t)*0.075
		1: u=0.48*t+0.52*smoothstep(0.28,0.66,t)
		2: u=t+sin(2.0*TAU*t)*0.059
		3: u=t+sin(TAU*t)*0.11
	if biome==0 and k==0: u*=smoothstep(33,94,d)
	return y+u*gain

func _scarps():
	# Each district has its own summit face, an exposed direct line, and
	# a broken shoulder. Notches move laterally between expeditions.
	walls.clear()
	shelf_spots.clear()
	safe_line.clear()
	edges.clear()
	_ridges.clear()
	var gen=RandomNumberGenerator.new()
	gen.seed=terrain_seed*2221+971
	for k in 4:
		var span=dry_span(k)
		var distance=snappedf(segment_z[k]+clampf(span*gen.randf_range(0.31,0.68),minf(31.5,span*0.48),span-minf(31.5,span*0.48)),1.5)
		if biome==0 and k==0: distance=snappedf(clampf(segment_z[1]*gen.randf_range(0.61,0.75),91.5,segment_z[1]-31.5),1.5)
		var base_x=snappedf(trail_x(-distance),CELL)
		# Cross the windward face, not the hollow with the cave in it.
		var side=_dirs[k]
		for a in passages:
			if a.area==k and absf(a.x-base_x)<39: side=signf(base_x-a.x)
		if side==0: side=1.0
		if absf(base_x+side*33)>108: side=-side
		var gap=snappedf(gen.randf_range(13,23.5)+biome*1.05,CELL)
		var rest_x=base_x+gap*side
		var lift=clampf(16.0+gen.randf_range(-1.0,3.0)+biome*1.41+k*0.81,14.5,segment_y[k]*0.72)
		var steps=ceili(lift/(6.25 if biome in [2,3] else 7.2))
		var ratio=clampf(((distance-segment_z[k])-11)/(span-22),0.38,0.60)
		if biome==0 and k==0: ratio=0.43
		var base_y=float(_camp_y[k])+(segment_y[k]-lift)*ratio
		var half=6.0+maxf(0,dry_span(k)-75.0)*0.051
		var w={"d":distance,"x":base_x,"y":base_y,"height":lift,"ledge":rest_x,"side":side,"steps":steps,"r":half,"k":k,"gap":gap}
		walls.append(w)
		var offsets=[]
		# The low and high chimneys may lean, kink or double back.
		var pattern=gen.randi_range(0,3)
		var arc=gen.randf_range(2.45,5.25)
		var direction=1.0 if gen.randf()<0.5 else -1.0
		w["shift"]=[]
		for j in steps:
			var z=distance+(j-(steps-1)*0.5)*6
			offsets.append(z)
			var u=float(j)/float(steps-1)
			var bias=0.0
			match pattern:
				0: bias=2.0*u-1.0
				1: bias=sin(PI*u)*1.35-0.67
				2: bias=0.54 if j%2==0 else -0.54
				3: bias=sin(PI*u*1.5-0.4)*0.71
			w.shift.append(bias*arc*direction)
		w["cuts"]=offsets
		for j in range(1,steps):
			shelf_spots.append(Vector3(shelf_x(w,offsets[j]-3),base_y+lift*j/steps,-offsets[j]+3))
		_ridges.append(half)
func shelf_x(w,d:float)->float:
	if w.has("course"):
		var offset=clampf((d+Z0)/CELL,0,NZ-.001)
		return lerpf(notches[int(offset)],notches[int(offset)+1],offset-int(offset))
	if not w.has("shift"): return w.ledge
	var index=clampf((d-w.cuts[0])/6.0,0,w.steps-1.0001)
	return w.ledge+lerpf(w.shift[int(index)],w.shift[int(index)+1],smoothstep(0.12,0.88,index-int(index)))

func _scarp(w,x:float,d:float,h:float,mid:float,detail:float)->float:
	var dx=x-w.x
	var ad=absf(d-w.d)
	var margin=1.0-smoothstep(26,47,absf(dx))
	if margin<0.001 or ad>26: return h
	var ridge=1.0-smoothstep(10.0,21.0,ad)
	var wide=4.35 if biome<2 else 3.42
	var exit_side=absf(x-shelf_x(w,d))
	var step_fraction=1.0-smoothstep(wide,wide+5.0,exit_side)
	var s=0.0
	for cut in w.cuts: s+=smoothstep(cut-1.13,cut+0.9,d)
	var split=s/w.steps
	var z=w.d+sin(x*0.23+_wave)*0.89+1.83*mid+0.37*detail
	var shear=smoothstep(z-1.42,z+1.2,d)
	var y=w.y+lerpf(shear,split,step_fraction)*w.height
	y+=(mid*2.12+detail*0.84)*(1-step_fraction*0.92)
	return lerpf(h,y,margin*ridge)

func _itinerary():
	safe_line.clear()
	if rugged:
		for k in 4:
			if walls[k].has("basin_kind"):
				safe_line.append_array(crossings.areaways(self,walls[k]))
			else:
				for uv in walls[k].course:safe_line.append(point(uv.x,uv.y))
			safe_line.append(camps[k+1].p)
		grottes=StoneRoofs.new()
		grottes.seed_cliffs(self)
		tors=preload("res://tor_field.gd").new()
		tors.seed_cliffs(self)
		if crossings!=null:
			crossings.activate(self)
			_rebuild_cache()
		return
	for k in 4:
		var start=roundi((segment_z[k]+Z0)/CELL)
		var stop=roundi((segment_z[k+1]+Z0)/CELL)
		for iz in range(start+2,stop-1,2):
			safe_line.append(point(notches[iz],Z0-iz*CELL))
		safe_line.append(camps[k+1].p)

func _switchbacks():
	# Shape one narrow, unmarked traverse across each face. Even a solo
	# traveller with an empty pack can cross if they find the resting ledges.
	notches.resize(NZ+1)
	contour.resize(NZ+1)
	for i in NZ+1:
		var d=i*CELL-Z0
		var k=_area(d)
		var w=walls[k]
		var offset=d-w.d
		var low=segment_z[k]
		var high=segment_z[k+1]
		var slope=0.0
		var cx=path[i]
		var half=w.steps*3.0
		var foot=w.d-half
		var head=w.d+half
		var beach=biome==0 and k==0
		var t=absf(offset)
		var bend=0.0
		var ledge=shelf_x(w,d)
		if offset<0:
			var left=(maxf(53.0,-passages[0].z+passages[0].l+3.0) if beach else low)
			var f=clampf((d-left)/(foot-left),0.0,1.0)
			bend=smoothstep(0.04,0.91,f)
			if beach:
				var cave=passages[0]
				cx=lerpf(0.0,cave.x,smoothstep(4.5,clampf(-cave.z-cave.l,20,28),d))
				cx=lerpf(cx,ledge,smoothstep(0.0,0.92,f))
				slope=_terrace(d,left,foot,cave.y+cave.grade*cave.l+0.23,w.y,biome)
			else:
				cx=lerpf(lerpf(_bend[k],cx,0.37),ledge,bend)
				slope=_terrace(d,low+4.5,foot,_camp_y[k],w.y,biome)
		else:
			var f=clampf((high-d)/(high-head),0.0,1.0)
			bend=smoothstep(0.04,0.93,f)
			cx=lerpf(lerpf(_bend[k+1],cx,0.37),ledge,bend)
			slope=_terrace(d,head,high-4.5,w.y+w.height,_camp_y[k+1],biome)
		if t<=half:
			cx=ledge
			var u=0.0
			for cut in w.cuts: u+=smoothstep(cut-1.13,cut+0.9,d)
			slope=w.y+u*w.height/w.steps
		notches[i]=cx
		contour[i]=slope

func _terrace(d:float,a:float,b:float,low:float,high:float,bio:int)->float:
	var delta=high-low
	var steps=maxi(1,ceili(delta/(5.6 if bio in [2,3] else 6.45)))
	var u=clampf((d-a)/(b-a),0.0,1.0)
	var wave=u*steps
	var j=floorf(wave)
	var v=wave-j
	var rise=lerpf(0.16,0.26,0.5+0.5*sin(j*2.4+_wave))
	var shape=j+0.15*v+0.85*smoothstep(0.5-rise,0.5+rise,v)
	return low+delta*shape/steps

func _fill():
	_switchbacks()
	for a in passages:
		if biome==0 and a.area==0: continue
		var near_x=0.0
		var count=0
		var side=walls[a.area].side
		var rim=999.0*side
		for i in range(maxi(0,floori((Z0-a.z-1.2*a.l)/CELL)),mini(NZ,ceili((Z0-a.z+1.2*a.l)/CELL))+1):
			var c=notches[i]
			if side*c<side*rim: rim=c
		if side*(rim-a.x)<a.w+8.0: a.x=rim-side*(a.w+8.0)
	values.resize(STRIDE*(NZ+1))
	for iz in NZ+1:
		var d=float(iz)*CELL-Z0
		var k=_area(d)
		var u=_phase(k,d)
		var ease=sin(u*PI)
		var cx=path[iz]
		var cy=heights[iz]
		var nearest_camp=k+(1 if u>0.5 else 0)
		var camp_x=_bend[nearest_camp]
		var camp_z=d-segment_z[nearest_camp]
		var cw=cos(d*0.048+_wave2)
		var layer=layers[k]
		var form=layer.form
		var along=d-segment_z[k]-form.t*dry_span(k)
		var wall=walls[k]
		var has_wall=absf(d-wall.d)<25.0
		var left_x=cx+_dirs[k]*(-40.0-16.0*cw)*ease
		var right_x=cx+_dirs[k]*(46.0+10.0*sin(d*0.047+_wave))*ease
		var ravine=cx-_dirs[k]*(22.0+8*cw)*ease
		var h0=float(_camp_y[k])
		var h1=float(_camp_y[k+1])
		var fall=0.0
		if d<0.0: fall=-maxf(0,-d-6)*0.57
		if d>432.0: fall=-maxf(0,d-438)*2.65
		for ix in NX+1:
			var x=X0+ix*CELL
			var dx=absf(x-cx)
			var large=hill_noise.get_noise_2d(x,d)
			var mid=terrain_noise.get_noise_2d(x,d)
			var detail=local_noise.get_noise_2d(x,d)
			var away=smoothstep(3.0,65.0,dx)
			var shoulder=smoothstep(0.6,12.0,dx)
			var gap=absf(x-ravine)
			var knife=1.0-smoothstep(2.0,9.0,gap+2.6*detail)
			var fork=1.0-smoothstep(4.5,17.0,absf(x-left_x))
			var fast=1.0-smoothstep(2.0,12.0,absf(x-right_x))
			var flank=absf(x/144.0)
			var side=(large*48.0+mid*15.5+detail*3.0+4.7*sin(x*0.054+d*0.115+_wave))*away
			side+=shoulder*(mid*6.0+detail*1.75+sin(x*0.095-d*0.09)*3.0)
			side-=knife*ease*ease*(22.0+sin(x*0.19)*6.8)*form.deep
			side+=_shape(form,x-cx,along,mid,large,detail)*ease*(0.22+0.78*shoulder)
			var plain=cy+side+mid*2.7+detail*0.62
			var bypass=lerpf(h0,h1,u)+mid*5.7+detail*0.88+3.0*sin(x*0.1+0.04*d)
			plain=lerpf(plain,bypass,fork*0.96)
			plain=lerpf(plain,cy+ease*6.2+mid*6.0+detail*1.75,fast*0.83)
			var level_size=(float(layer.thick)+1.25*away+fast*0.74-fork*1.25)
			var t=(plain-(large*4.0+2.0*mid)*shoulder)/level_size
			var f=t-floorf(t)
			var sharpness=clampf(float(layer.shelf)+away*0.09-fork*0.32,0.32,0.97)
			var wall_width=lerpf(0.27,0.045,sharpness)
			var ledge=(smoothstep(0.5-wall_width,0.5+wall_width,f)-f)*level_size
			var height=plain+sharpness*ledge+detail*(0.16+0.45*away)
			var dist=Vector2(x-camp_x,camp_z).length()
			var safe=1.0-smoothstep(7.4,22.0,dist)
			height=lerpf(height,float(_camp_y[nearest_camp]),safe)
			var limit=0.63+0.18*sin(PI*clampf(d/DEPTH,0,1))+0.09*large
			height-=smoothstep(limit,1.06,flank)*(45.0+32.0*(1+mid))
			height+=fall
			if biome==0 and d<112.0:
				height=_beach(x,d,height,mid,detail)
			if has_wall: height=_scarp(wall,x,d,height,mid,detail)
			if _under_arch.has(iz):
				var arch=_under_arch[iz]
				var a=absf(x-arch.x)/arch.w
				if a<2.3:
					# Chisel a real through-route under the high shelf.
					var v=absf(d+arch.z)/arch.l
					var y0=arch.y+(d+arch.z)*arch.grade
					var toe=smoothstep(0.48,1.23,a)*arch.lift
					var edge=1.0-smoothstep(1.14,2.3,a)
					var ground=y0+toe+mid*0.45+detail*0.31
					height=lerpf(height,ground,edge*(1.0-smoothstep(1.0,1.85,v)))
			var notch=absf(x-notches[iz])
			if notch<10.0 and d>=0 and d<=DEPTH:
				var carve=1-smoothstep(3.08+0.28*cw,9.6,notch)
				if biome==0 and k==0: carve*=smoothstep(52.0,62.0,d)
				var finish=smoothstep(4.5,7.0,minf(absf(d-segment_z[k]),absf(d-segment_z[k+1])))
				var guided=contour[iz]+(mid*0.95+detail*0.42)*finish
				height=lerpf(height,guided,carve)
			values[iz*STRIDE+ix]=roundf(height*64.0)/64.0

func _beach(x:float,d:float,height:float,mid:float,detail:float)->float:
	var dx=absf(x)
	var sand=clampf((d-7.0)*0.076,-5.0,2.2)+0.39*mid+0.125*detail
	sand=lerpf(sand,0.0,1.0-smoothstep(4.6,9.5,Vector2(x,d).length()))
	# The stern sits outside the walking beach. Water on three sides.
	sand-=smoothstep(44.0,88.0,dx+mid*13.0)*7
	sand-=smoothstep(9.0,23.0,-d+mid*3.0)*8
	sand-=smoothstep(15.0,43.0,-x)*smoothstep(0,26,14-d)*8
	# The opening chooses a cave bank and a headland independently of all
	# upland walls. A winding tidal channel can be forded at low water.
	var g=passages[0]
	var river=absf(x-3.7*sin(d*0.142+_wave2)-1.6*mid)
	var tide_gate=smoothstep(g.start,g.start+8.1,d)*(1-smoothstep(g.exit,g.exit+12.0,d))*(1.0-smoothstep(g.tide_width,g.tide_width+8.0,river))
	sand=lerpf(sand,g.bed+detail*0.21+mid*0.28,tide_gate)
	var rock_x=-x*signf(g.x)
	var promontory=smoothstep(g.rim-9.0,g.rim,rock_x+mid*4.8)*(1-smoothstep(g.rim+13.0,62,rock_x))
	var s=d+3.5*sin(rock_x*0.157+_wave)+mid*5.8
	var steps=smoothstep(g.s0,g.s0+4,s)*g.h0+smoothstep(g.s1,g.s1+3,s)*g.h1+smoothstep(g.s2,g.s2+3,s)*g.h2
	if rugged:
		var bank=rugged_bank(rock_x,s,mid,detail,g)
		sand+=promontory*bank
	else:sand+=promontory*steps
	var rock=smoothstep(43,82,d-0.15*dx)
	var slope=smoothstep(0,19,d)*smoothstep(41,58,dx)*(1-smoothstep(60,88,dx))
	var headland=sand+slope*(maxf(4.0,mid*36+12)+smoothstep(18,34,d)*13)
	var c=lerpf(headland,height,rock)
	return c

func rugged_bank(x:float,d:float,bow:float,fine:float,g):
	var inside=absf(x-g.rim-6.)
	var grade=smoothstep(g.s0-5.,g.s2+13.,d+5.*bow)*g.h1
	var head=smoothstep(g.s0+2.*bow,g.s1+2.5,d)*g.h0
	var scar=smoothstep(g.s2-3.3,g.s2+1.,d+sin(x*.15+_wave)*4.)*g.h2
	var spur=(1.-smoothstep(3.,12.,absf(inside-7.)+2.*bow))*smoothstep(15.,32.,d)
	return grade+head+scar+spur*(7.2+4.*fine)+bow*2.6+fine*.65

func _passages():
	var gen=RandomNumberGenerator.new()
	gen.seed=terrain_seed+100824
	# Plan lateral crossings independently of the terrain fill and the loot RNG.
	for k in 4:
		var z=-(segment_z[k]+dry_span(k)*gen.randf_range(0.35,0.64))
		var x=clampf(trail_x(z)-_dirs[k]*gen.randf_range(36,63),-94,94)
		var grade=0.09+gen.randf()*0.18
		var w=gen.randf_range(6.5,10.5)
		var l=clampf(dry_span(k)*gen.randf_range(0.087,0.142),6.9,16.7)
		var y=_base(-z)
		var lift=gen.randf_range(6.0,9.0)
		if biome==0 and k==0:
			var bank=-1.0 if terrain_seed%2==0 else 1.0
			x=bank*gen.randf_range(20.8,32.0)
			z=-gen.randf_range(33.0,39.5)
			grade=gen.randf_range(0.015,0.052)
			w=gen.randf_range(8.7,12.1)
			l=gen.randf_range(10.5,14.4)
			y=gen.randf_range(0.95,1.32)
			lift=gen.randf_range(7.75,13.8)
		elif k==citadel or Bay.active(special,k):continue
		elif k==1+dress and gen.randf()<0.77: continue
		var cave={"x":x,"y":y,"z":z,"w":w,"l":l,"lift":lift,"grade":grade,"area":k}
		if biome==0 and k==0:
			cave.merge({"start":gen.randf_range(10.0,16.5),"exit":gen.randf_range(28,37),
				"tide_width":gen.randf_range(3.25,6),"bed":gen.randf_range(-2.45,-1.55),
				"rim":gen.randf_range(20.5,29.5),"s0":gen.randf_range(13.0,21.0),"s1":gen.randf_range(25.0,32.0),"s2":gen.randf_range(38,47),
				"h0":gen.randf_range(3.15,5.85),"h1":gen.randf_range(4.42,7.26),"h2":gen.randf_range(4.0,6.0)})
		_add_passage(cave)
func _add_passage(a):
	passages.append(a)
	for i in range(maxi(0,floori((Z0-a.z-1.85*a.l)/CELL)),mini(NZ,ceili((Z0-a.z+1.85*a.l)/CELL))+1):
		_under_arch[i]=a

func ceiling_pos(a,x:float,z:float)->float:
	if vaults.has(a.area):return vaults[a.area].span(x,z).x
	var u=clampf(absf(x-a.x)/a.w,0,1)
	return a.y+(a.z-z)*a.grade+a.lift*(0.68-0.54*u*u)+0.12*cos(z*1.3)

func crown_pos(a,x:float,z:float)->float:
	if vaults.has(a.area):return vaults[a.area].span(x,z).y
	var u=clampf(absf(x-a.x)/a.w,0,1)
	return a.y+(a.z-z)*a.grade+a.lift*(1.06-u*u*0.18)+0.12*cos(z*1.3)

func passage_at(p:Vector3):
	var id=roundi((Z0-p.z)/CELL)
	if not _under_arch.has(id): return null
	var a=_under_arch[id]
	if absf(p.x-a.x)>a.w or absf(p.z-a.z)>a.l: return null
	if vaults.has(a.area) and vaults[a.area].span(p.x,p.z).y< -9000.:return null
	return a

func roof(p:Vector3)->float:
	if tors==null:return _old_roof(p)
	return minf(tors.ceiling(p),_old_roof(p))

func _old_roof(p:Vector3)->float:
	var a=passage_at(p)
	if a==null: return grottes.ceiling(p) if grottes!=null else 10000.0
	if p.y>=crown_pos(a,p.x,p.z)-0.37: return 10000.0
	return ceiling_pos(a,p.x,p.z)

func upper_floor(p:Vector3)->float:
	if tors==null:return _old_cap(p)
	return maxf(tors.upper(p),_old_cap(p))

func _old_cap(p:Vector3)->float:
	var a=passage_at(p)
	if a==null:return grottes.upper(p) if grottes!=null else -10000.0
	var y=crown_pos(a,p.x,p.z)
	return y if p.y>=y-0.37 else -10000.0

func footing(p:Vector3)->Vector3:
	var cap=upper_floor(p)
	if cap> -9000. and cap>height_at(p.x,p.z):
		if tors!=null and tors.upper(p)>=cap:return tors.normal(p)
		if not vaults.is_empty():
			var a=passage_at(p)
			if a!=null and vaults.has(a.area):return vaults[a.area].normal
		return grottes.normal(p) if grottes!=null else Vector3.UP
	return normal_at(p.x,p.z)

func camera_blocked(p:Vector3)->bool:
	if p.y<height_at(p.x,p.z)+0.20: return true
	if grottes!=null and grottes.blocks(p): return true
	if tors!=null and tors.blocks(p):return true
	var a=passage_at(p)
	if a!=null and p.y<0.19+crown_pos(a,p.x,p.z) and p.y>ceiling_pos(a,p.x,p.z)-0.16: return true
	if forest.is_empty(): return false
	var k=Vector2i(floori(p.x/4),floori(p.z/4))
	if forest.has(k):
		for t in forest[k]:
			if p.y>t.p.y and p.y<t.p.y+4.5 and Vector2(t.p.x-p.x,t.p.z-p.z).length_squared()<pow(t.radius+0.24,2): return true
	return false

func trail_x(z:float)->float:
	var u=clampf((Z0-z)/CELL,0.0,NZ-0.0001)
	return lerpf(path[int(u)],path[int(u)+1],u-int(u))

func height_at(x:float,z:float)->float:
	var fx=clampf((x-X0)/CELL,0.0,NX-0.0001)
	var fz=clampf((Z0-z)/CELL,0.0,NZ-0.0001)
	var i=int(fx)+int(fz)*STRIDE
	var a=fx-int(fx)
	var b=fz-int(fz)
	if a+b<=1.0:
		return values[i]+a*(values[i+1]-values[i])+b*(values[i+STRIDE]-values[i])
	return values[i+STRIDE+1]+(1-a)*(values[i+STRIDE]-values[i+STRIDE+1])+(1-b)*(values[i+1]-values[i+STRIDE+1])

func normal_at(x:float,z:float)->Vector3:
	var fx=clampf((x-X0)/CELL,0.0,NX-0.0001)
	var fz=clampf((Z0-z)/CELL,0.0,NZ-0.0001)
	var i=int(fx)+int(fz)*STRIDE
	if fx-int(fx)+fz-int(fz)<=1.0:
		return Vector3(values[i]-values[i+1],CELL,values[i+STRIDE]-values[i]).normalized()
	return Vector3(values[i+STRIDE]-values[i+STRIDE+1],CELL,values[i+STRIDE+1]-values[i+1]).normalized()

func point(x:float,z:float)->Vector3:
	return Vector3(x,height_at(x,z),z)
func place(x:float,z:float,radius:float=4.0)->Vector3:
	var p=point(x,z)
	var best=normal_at(x,z).y
	for i in range(13):
		if best>0.96: break
		var a=TAU*(i*0.382)
		var q=point(x+cos(a)*(i+1)*radius/13.0,z+sin(a)*(i+1)*radius/13.0)
		var score=normal_at(q.x,q.z).y-0.009*i
		if score>best:
			p=q
			best=score
	return p

func _annotate():
	var choices=[1,1,1,1,2,2,3,3,5,6,6,7,7,8,9,10,11,12,13,13,14,15,16]+LOCAL_LOOT[biome]+LOCAL_LOOT[biome]
	stamps=0
	for i in range(end+1):
		rows.append([])
		var z=z_of(i)
		var cx=trail_x(z)
		var k=i%length
		var region=mini(3,i/length)
		var primary=place(cx,z,1.9)
		var kind="rock"
		if k==0:
			primary=point(cx,z)
			kind="camp"
		elif (k==14 or (k==4 and (biome!=0 or region>0))) and absf(-z-walls[region].d)>20.0: kind="spring"
		elif biome==3 and i%3!=0: kind="ice"
		elif weather==2: kind="wet" 
		var loot=0
		if k in [3,8,14] or weather==4 and k==11: loot=choices[rng.randi()%choices.size()]
		if stage==0 and i==3: loot=1
		if stage==0 and i==8: loot=2
		if stage==0 and i==1: loot=17
		if stage>0 and k==3 and region==0: loot=LOCAL_LOOT[biome][0]
		var t=add_tile(primary,5.1 if kind=="camp" else 1.9,3.8 if kind=="camp" else 1.9,i,0,kind,loot)
		t["sign"]=k in [2,7,14] and (stage>0 or i>3) and absf(-z-walls[region].d)>18
		main.append(t)
		if kind=="camp":
			camps.append(t)
			continue
		if t.sign: posts.append(t.id)
		if kind=="spring":
			airways.append(t.id)
		var sec=k/float(length)
		var d=-z
		var offsets=[-float(_dirs[region])*(40.0+16*cos(d*0.048+_wave2)),float(_dirs[region])*(46.0+10.0*sin(d*0.047+_wave))]
		for lane in 2:
			var x=cx+offsets[lane]*sin(sec*PI)
			if biome==0 and i<=6:
				x=lerpf(0.0,passages[0].x if lane==0 else -signf(passages[0].x)*(passages[0].rim+1.5),smoothstep(0.0,3.2,k))
			var a=place(x,z,3.5)
			var gift=k==(8+region%4) and lane==region%2
			var item=0
			if k in [4,9,13,16] or rng.randf()<0.125: item=choices[rng.randi()%choices.size()]
			if gift:
				item=4
				stamps+=1
				if biome==0 and region==0: a=point(-signf(passages[0].x)*(passages[0].rim+1.5),-40)
				if a.y<main[region*length].p.y-18.0 or normal_at(a.x,a.z).y<0.7 or roof(a)<a.y+2.0:
					a=good_perch(a,region)
			elif biome==0 and lane==0 and k==4 and region==0: item=18
			elif biome==0 and lane==1 and k==3 and region==0: item=2
			var at=add_tile(a,1.8,1.8,i,lane*2-1,"rock",item)
			at["sign"]=k in [5,12]
			branch.append(at.id)
			if at.sign: posts.append(at.id)
			if k==9: outposts.append(at.id)
		if k in [4,7,10,13,16]:
			for side in [-1,1]:
				var x=clampf(cx+side*rng.randf_range(60,94),-110,110)
				var point_far=place(x,z,5.0)
				if point_far.y<main[region*length].p.y-32 or roof(point_far)<point_far.y+2: continue
				if biome==0 and point_far.y< -1.5: continue
				var far=add_tile(point_far,2,2,i,side*2,"cache",choices[rng.randi()%choices.size()])
				viewpoints.append(far.id)
		if k in [6,11,15] and (stage>0 or i>10) and absf(-z-walls[region].d)>10.0:
			var p=place(cx+rng.randf_range(-1.6,1.6),z,2.2)
			var risk=add_tile(p,2.8,2.8,i,0,"hazard",0)
			hazards.append({"id":risk.id,"phase":risk.phase,"kind":biome,"dir":1 if rng.randf()>0.5 else -1})
		if k==8 or k==13:
			var risk=rows[i][1+(i%2)]
			hazards.append({"id":risk.id,"phase":risk.phase,"kind":biome,"dir":1 if rng.randf()>0.5 else -1})
	for a in passages:
		for i in range(3):
			var item=LOCAL_LOOT[biome][(i+a.area+dress)%6]
			if i==1: item=3 if a.area==0 else (2 if a.area==1 else 5)
			var p=point(a.x+2.9*(1 if i%2 else -1),a.z+(i-1)*a.l*0.62)
			var row=row_of(p.z)
			var t=add_tile(p,1.4,1.4,row,3,"cache",item)
			t["sign"]=false
			viewpoints.append(t.id)
	for w in walls:
		var p=point(shelf_x(w,w.d-11),-w.d+11)
		var foot=add_tile(p,2.1,2.1,row_of(p.z),4,"ledge",1 if w.k%2==0 else 3)
		foot["sign"]=false
		edges.append(foot.id)
	_position_supplies()
	if crossings!=null:
		crossings.dock(self)
		walls[0]["main_ids"]=main.map(func(t):return t.id)
	_make_crossings()
	_rebuild_cache()

func good_perch(p:Vector3,k:int)->Vector3:
	var best=point(trail_x(p.z),p.z)
	var score=-1.0e6
	for j in range(40):
		var x=lerpf(p.x,trail_x(p.z),j/39.0)
		var a=place(x,p.z,5)
		if roof(a)<a.y+2.0: continue
		var w=normal_at(a.x,a.z).y*13-j*0.14+clampf(a.y-_camp_y[k],-30,5)*0.19
		if w>score:
			best=a
			score=w
	return best

var sealed_pickups={}
func loot_near(p:Vector3,taken:Dictionary)->int:
	var k=Vector2i(floori(p.x/5),floori(p.z/5))
	var best=1.9*1.9
	var id=-1
	for dx in range(-1,2):
		for dz in range(-1,2):
			var list=cache_map.get(k+Vector2i(dx,dz))
			if list==null: continue
			for t in list:
				if taken.has(t) or sealed_pickups.has(t): continue
				var dist=p.distance_squared_to(tiles[t].p)
				if dist<=best:
					if has_meta("drift") and not preload("res://lan_paths.gd").pickup(self,p,tiles[t].p):continue
					best=dist
					id=t
	return id

func _position_supplies():
	# A deterministic constraint pass. Work on game anchors only, never on
	# art mesh vertices. Camps, weather and occupied areas affect placement.
	var busy=[]
	var items=[]
	var search=RandomNumberGenerator.new()
	search.seed=terrain_seed*17+889
	for t in tiles:
		if t.item==4: items.push_front(t)
		elif t.item>0: items.append(t)
	for t in items:
		var ideal=t.p
		var best=ideal
		var top=-100000.0
		var moveable=t.lane!=0 or t.kind=="cache"
		for j in range(24 if moveable else 12):
			var angle=TAU*(search.randf()+j*0.382)
			var radius=0.0 if j==0 else (0.38*j if moveable else 0.19*j)
			var test=point(ideal.x+cos(angle)*radius,ideal.z+sin(angle)*radius)
			if absf(test.x)>122 or test.z< -DEPTH+5. or test.z> -2.5: continue
			if test.y<main[camp_at(t.row)].p.y-36.0: continue
			if biome==0 and test.y< -0.42: continue
			if roof(test)<test.y+1.85: continue
			var n=normal_at(test.x,test.z).y
			if n<0.69: continue
			var clear=true
			for u in busy:
				if test.distance_squared_to(u)<7.25:
					clear=false
					break
			if not clear: continue
			for risk in hazards:
				if test.distance_squared_to(tiles[risk.id].p)<6.25:
					clear=false
					break
			if not clear: continue
			var score=n*8.3-0.74*radius-0.5*absf(ideal.y-test.y)
			if score>top:
				best=test
				top=score
			if top>=7.48: break
		if top< -9000.0 and t.item!=4:
			t.item=0
			continue
		if best.distance_squared_to(ideal)>0.01 and t.lane==0:
			var extra=add_tile(best,1.6,1.6,row_of(best.z),3,"cache",t.item)
			extra["sign"]=false
			t.item=0
		else: t.p=best
		busy.append(best)
func _rebuild_cache():
	cache_map.clear()
	for t in tiles:
		if t.item>0:
			var k=Vector2i(floori(t.p.x/5),floori(t.p.z/5))
			if not cache_map.has(k): cache_map[k]=[]
			cache_map[k].append(t.id)

func _make_crossings():
	# Span actual gaps. Only keep crossings with a walkable grade, clear sky
	# above both landings, and a meaningful drop beneath the centre.
	for k in range(4):
		if walls[k].has("basin_kind"):continue
		var pool=[]
		for row in range(k*length+4,k*length+16):
			if (biome==0 and row<10) or absf(main[row].p.z+walls[k].d)<14: continue
			var a=main[row]
			for i in [1,2]:
				var b=rows[row][i]
				var delta=b.p-a.p
				var l=absf(delta.x)
				if l<14 or absf(delta.y)>l*0.46: continue
				if roof(a.p)<1000 or roof(b.p)<1000: continue
				var score=0.0
				var covered=false
				var span={"a":b.id,"b":a.id,"from":b.p,"to":a.p,"row":row,"sag":minf(2.8,l*0.044),"fragile":false}
				for j in range(1,14):
					var q=bridge_point(span,j/14.0)
					var h=q.y-height_at(q.x,q.z)
					if h< -0.64 or roof(q)<q.y+1.9: covered=true
					score+=maxf(0,h)
				if covered or score<17: continue
				span["score"]=score
				pool.append(span)
		pool.sort_custom(func(a,b):return a.score>b.score)
		var last_row=-10
		for b in pool:
			if absi(b.row-last_row)<6: continue
			last_row=b.row
			if stage>0 and (k+biome)%3==1:
				b.fragile=true
				main[b.row].kind="crack"
			bridges.append(b)
			for row in range(maxi(b.row-3,0),mini(b.row+4,end+1)):
				if not bridge_cells.has(row): bridge_cells[row]=[]
				bridge_cells[row].append(b)
			if stage<2 or pool.size()<4 or b.fragile: break

func bridge_here(p:Vector3,row:int):
	if not bridge_cells.has(row): return null
	for b in bridge_cells[row]:
		if broken.has(b.b): continue
		var u=(p.x-b.from.x)/(b.to.x-b.from.x)
		if u<0 or u>1: continue
		if absf(p.z-lerpf(b.from.z,b.to.z,u))<1.04: return b
	return null

func row_of(z:float)->int:
	var k=_area(-z)
	return clampi(k*length+roundi(_phase(k,-z)*length),0,end)
func bridge_point(b:Dictionary,t:float)->Vector3:
	var p=b.from.lerp(b.to,t)
	p.y+=0.09-sin(t*PI)*b.sag
	return p
func bridge_y(p:Vector3,row:int)->float:
	var b=bridge_here(p,row)
	if b!=null:
		var u=(p.x-b.from.x)/(b.to.x-b.from.x)
		var h=bridge_point(b,u).y
		if h<p.y+0.55:return maxf(h,letter_floor(p))
	return letter_floor(p)

func letter_floor(p:Vector3)->float:
	if zone==3 and has_meta("icepass"):return get_meta("icepass").height(p)
	if zone==2 and has_meta("rainway"):return get_meta("rainway").floor_at(p)
	if has_meta("windpost"):return get_meta("windpost").floor_at(p)
	return -10000.

func get_tile(p:Vector3,close=0.0)->int:
	var i=row_of(p.z)
	var t=main[i]
	var best=(p-t.p).length_squared()
	for row in range(maxi(0,i-1),mini(end,i+1)+1):
		for a in rows[row]:
			var d=(p-a.p).length_squared()
			if a.kind=="camp" and d<28: return a.id
			if d<best:
				t=a
				best=d
	if close>0 and best>close*close: return -1
	return t.id

func fog_grace()->float:
	return 30.0 if mode==1 else 13.0
func fog_rate()->float:
	if mode==1:return 0.34+minf(0.06,stage*0.006)
	return 0.47+minf(0.12,stage*0.01)
func fog_depth()->float:
	if mode==1: return 28.0
	return 18.0 if rank>=4 else 22.0
# On a long solo pitch the courier must survey the face without a
# second scout. Crossing basins have their own clock. Keep their tide
# and all harder difficulties unchanged.
func scout_grace(cp:int)->float:
	if mode!=1 or not voyage_live or not has_meta("solo_field") or cp>=end:return 0.
	var part=clampi(cp/length,0,3)
	if walls[part].has("basin_kind"):return 0.
	var span=segment_z[part+1]-segment_z[part]
	var gain=camps[part+1].p.y-camps[part].p.y
	return clampf(maxf(0.,span-128.)*.36+maxf(0.,gain-50.)*.62,0.,62.)

func fog_line(clock:float,cp:int)->float:
	if mode==0 or (mode==1 and not voyage_live): return -9999.0
	var upper=main[mini(cp+length,end)].p.y-2.0
	if crossings!=null and cp<end and walls[cp/length].has("basin_kind"):
		upper=minf(upper,main[cp].p.y-3.)
	return minf(upper,main[cp].p.y-fog_depth()+maxf(0,clock-fog_grace()-scout_grace(cp))*fog_rate())

func register_forest(list):
	forest.clear()
	for t in list:
		var radius=t.radius+0.25
		for x in range(floori((t.p.x-radius)/4),floori((t.p.x+radius)/4)+1):
			for z in range(floori((t.p.z-radius)/4),floori((t.p.z+radius)/4)+1):
				var k=Vector2i(x,z)
				if not forest.has(k): forest[k]=[]
				forest[k].append(t)
func push_trees(pos:Vector3)->Vector3:
	if forest.is_empty(): return pos
	var k=Vector2i(floori(pos.x/4),floori(pos.z/4))
	if not forest.has(k): return pos
	for t in forest[k]:
		var diff=pos-t.p
		if diff.y>3.6 or diff.y< -1.0: continue
		diff.y=0
		var radius=t.radius+0.24
		if diff.length_squared()<radius*radius:
			if diff.is_zero_approx(): pos.x+=radius
			else: pos+=diff.normalized()*(radius-diff.length())
	return pos

# Charted routes use a compact field (1/64 m) and the checked play anchors.
# A six-entry seek table allows a phone to stream just the current terrain.
const BANK_MAGIC=0x574D3031
const BAKE_KEYS=["code","stage","biome","weather","length","end","title","wind_phase","peak","drift","tiles","stamps","hazards","bridges","terrain_seed","_wave","_wave2","_dirs","_camp_y","_bend","layers","canyons","cliffs","posts","outposts","airways","edges","viewpoints","branch","shelf_spots","walls","segment_z","segment_y","path","heights","contour","notches","dress","chapter_seed","local_word","route_length","pilot_seconds","tested_pass"]
func packed_region()->PackedByteArray:
	var state={}
	for k in BAKE_KEYS: state[k]=get(k)
	state["passages"]=passages
	var packed=PackedByteArray()
	packed.resize(values.size()*2)
	var last=0
	for i in values.size():
		var n=roundi(values[i]*64)
		var delta=n-last
		if delta< -32768 or delta>32767: return PackedByteArray()
		packed.encode_s16(i*2,delta)
		last=n
	state["field"]=packed
	var raw=var_to_bytes(state)
	var buffer=PackedByteArray()
	buffer.resize(4)
	buffer.encode_u32(0,raw.size())
	buffer.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	return buffer

func _read_bank(file:String,region:int,variant:int=-1)->bool:
	if not FileAccess.file_exists(file): return false
	var stream=FileAccess.open(file,FileAccess.READ)
	if not stream or stream.get_32()!=BANK_MAGIC: return false
	stream.seek(4+(variant if variant>=6 else region)*8)
	var offset=stream.get_32()
	var size=stream.get_32()
	if offset<(92 if variant>=6 else 52) or size<8 or size>900000 or offset+size>stream.get_length(): return false
	stream.seek(offset)
	var uncompressed=stream.get_32()
	if uncompressed<10000 or uncompressed>2000000: return false
	var state=bytes_to_var(stream.get_buffer(size-4).decompress(uncompressed,FileAccess.COMPRESSION_ZSTD))
	if not state is Dictionary or state.get("stage",-1)!=region: return false
	var field:PackedByteArray=state.field
	_dimensions(field.size()==225*457*2)
	if field.size()!=STRIDE*(NZ+1)*2: return false
	for k in BAKE_KEYS: set(k,state[k])
	rugged=walls.size()==4 and walls[0].has("course")
	grottes=null
	tors=null
	crossings=null
	citadel=-1
	special=walls[0].get("variant",-1) if rugged else -1
	for w in walls:
		if w.get("citadel",false):citadel=w.k
	if special>=8:crossings=Bay.new()
	if special!=variant:return false
	zone=biome if special<6 else special
	values.resize(STRIDE*(NZ+1))
	var last=0
	for i in values.size():
		last+=field.decode_s16(i*2)
		values[i]=last*(1.0/64.0)
	rows.clear()
	forest.clear()
	camps.clear()
	main.clear()
	bridge_cells.clear()
	passages.clear()
	_under_arch.clear()
	broken={}
	live_time=0.0
	for j in end+1: rows.append([])
	for tile in tiles:
		rows[tile.row].append(tile)
	if rugged and walls[0].has("main_ids"):
		for i in rows.size():
			var station=tiles[walls[0].main_ids[i]]
			rows[i].erase(station)
			rows[i].push_front(station)
	for row in rows:
		main.append(row[0])
		if row[0].kind=="camp": camps.append(row[0])
	for a in state.passages: _add_passage(a)
	for b in bridges:
		for row in range(maxi(b.row-3,0),mini(b.row+4,end+1)):
			if not bridge_cells.has(row): bridge_cells[row]=[]
			bridge_cells[row].append(b)
	_setup_noise()
	_rebuild_cache()
	_itinerary()
	return true
