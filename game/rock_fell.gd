extends RefCounted
## Local, deterministic, physical geology. Run once per solo route, AFTER
## permanent chart anchors, optional hazards, wind pockets and local finds.
## Only append a suffix. The atlas, shared recipe and old IDs stay untouched.
const Reserve=preload("res://rock_reserve.gd")
const Block=preload("res://rock_form.gd")
const Pinch=preload("res://drift_pinch.gd")
const Region=preload("res://natural_region.gd")
const U=Vector3.UP
const H=Vector3(1.,0.,1.)
const ROCK=["rock","fin","block","needle","eave","wedge","talus"]
const MAX_SOLIDS=148
var random=RandomNumberGenerator.new()
var r
var field
var guard
var first:int
var variant:int
var zone:int
var joins=[]
var windows=[]
var clusters=[]
var near_piers={}
var bias=0.

func f(a:float,b:float)->float:return random.randf_range(a,b)

func scatter(j,saved_ropes:Variant={}):
	r=j.r
	if r.stage<0 or not r.get_meta("solo_field",false) or not r.has_meta("drift") or r.has_meta("rock_fell"):return
	if r.tors==null:return
	var start=Time.get_ticks_usec()
	field=r.tors
	first=field.list.size()
	zone=r.zone
	variant=Region.variant(r)
	guard=Reserve.new()
	guard.collect(j)
	var protected_seats=guard.prior_seats(saved_ropes)
	var seed_id=r.terrain_seed*991237+r.visible_code(r.code)*277+zone*4297+variant*4973
	random.seed=seed_id
	bias=f(-.66,.66)
	var exposed=[[],[],[],[]]
	for i in first:
		var t=field.list[i]
		if field.tags[i] not in ROCK or t.bound<2.12:continue
		var k=r._area(-t.center.z)
		if r.walls[k].has("basin_kind"):continue
		if r.shore() and -t.center.z<68.:continue
		_hang(t,exposed[k],k)
	for k in 4:
		if r.walls[k].has("basin_kind"):continue
		var list=exposed[k]
		list.sort_custom(func(a,b):return a.score>b.score)
		var count=0
		var anchored={}
		random.seed=seed_id+7301*(1+k)
		for offer in list:
			if count>=18 or field.list.size()-first>=MAX_SOLIDS:break
			var supported=_seat(offer) or _socket(offer)
			if supported:
				anchored[offer.stone.idx]=true
				count+=1
			if count<19 and offer.near<34. and offer.stone.bound>4.2:
				if (not supported or offer.near<24.) and _haunch(offer,supported):
					anchored[offer.stone.idx]=true
					count+=1
		# A face may already touch an uphill bank while presenting a
		# long horizontal void to the valley. On broad exposed ledges
		# seek a second, lower buttress without blocking the path below.
		if zone==7:continue
		var passes=0
		random.seed=seed_id+18329*(k+1)
		for offer in list:
			if count>=21 or passes>=8:break
			if offer.near<=26. or offer.near>85. or offer.stone.bound<3.6:continue
			passes+=1
			if _spur(offer.stone,r.camps[k].p):
				count+=1
			elif offer.stone.bound>4.55 and not anchored.has(offer.stone.idx) and _haunch(offer,false):
				count+=1
	# Only a pier jointed to an existing overhang can approach the
	# inland starting apron. New outcrops and windows stay farther away.
	if not r.shore():guard._reserve(r.camps[0].p,10.,38.)
	var braced=Time.get_ticks_usec()
	for k in 4:
		if r.walls[k].has("basin_kind"):continue
		random.seed=seed_id+564997*(1+k)
		_district(k)
	_recess()
	var skipped=_protect_anchors(protected_seats)
	r.set_meta("rock_fell",{"first":first,"omitted":skipped,"count":field.list.size()-first,"variant":variant,
		"joins":joins,"windows":windows,"clusters":clusters,
		"brace_ms":(braced-start)*.001,"ms":(Time.get_ticks_usec()-start)*.001})
	if r.has_meta("lee"):preload("res://lee_cuts.gd").raise_pairs(self)

# Resolve the rare old-save conflict only after every seeded choice.
# New anchors and old anchors that still work must not reshuffle the
# mountain. Treat a bridge as one unit so no unsupported beam remains.
func _protect_anchors(seats:PackedVector3Array)->int:
	if seats.is_empty():return 0
	var skip=guard.covered_seats(seats,first)
	if skip.is_empty():return 0
	for bridge in windows:
		var i=bridge.first
		if skip.has(i) or skip.has(i+1) or skip.has(i+2):
			for id in range(i,i+3):skip[id]=true
	var blocks=field.list.slice(first)
	var tags=field.tags.slice(first)
	field.rewind(first)
	var new_id={}
	for i in blocks.size():
		if skip.has(first+i):continue
		new_id[first+i]=field.list.size()
		field.append(blocks[i],tags[i])
	for i in range(joins.size()-1,-1,-1):
		var id=joins[i][1]
		if skip.has(id):joins.remove_at(i)
		else:joins[i][1]=new_id[id]
	for i in range(windows.size()-1,-1,-1):
		var id=windows[i].first
		if skip.has(id):windows.remove_at(i)
		else:windows[i].first=new_id[id]
	for i in range(clusters.size()-1,-1,-1):
		var section=clusters[i]
		var start=-1
		var size=0
		for id in range(section[0],section[0]+section[1]):
			if skip.has(id):continue
			if start<0:start=new_id[id]
			size+=1
		if size>0:clusters[i]=[start,size]
		else:clusters.remove_at(i)
	return skip.size()

func _spur(t,valley:Vector3)->bool:
	var toward=((valley-t.center)*H).normalized().lerp(Vector3.BACK,.23).normalized()
	var options=[]
	var open=0
	for tilt in [0.,.49,-.49,.94,-.94]:
		var axis=toward.rotated(U,tilt)
		var cross=Vector2(axis.x,axis.z)
		var extent=.01
		for plane in t._plane:extent=maxf(extent,plane.dot(cross))
		for part in [.72,.38]:
			var q=t.center+axis*part/extent
			var band=t.span(q)
			var floor_y=r.height_at(q.x,q.z)
			var drop=band.x-floor_y
			if drop<1.85 or drop>24. or band.y-band.x<.5:continue
			var check=Vector3(q.x,band.x-1.63,q.z)
			if r.roof(check)<check.y+.85 or field.upper(check)>check.y-1.02:continue
			open+=1
			var high=minf(band.x+2.16,band.y-.16)
			var room=guard.room(q,floor_y-1.3,high,6.81)
			if room<maxf(1.84,drop*.194):continue
			var merit=room*.81+minf(7.,drop)*.48-absf(tilt)*1.31+.75*part
			options.append([merit,q,floor_y,high,room,axis])
	if open<4:return false
	options.sort_custom(func(a,b):return a[0]>b[0])
	for i in mini(3,options.size()):
		var hit=options[i]
		var q=hit[1]
		var h=(hit[3]-hit[2]+1.1)*.5
		var axis=hit[5]
		q.y=hit[3]-h
		var tilt=atan2(axis.x,axis.z)+f(-.47,.47)
		var width=minf(hit[4]*.75,t.bound*f(.37,.67))
		var depth=minf(hit[4]*.88,t.bound*f(.67,.94))
		var style="wedge" if h<depth else ("block" if zone in [0,2,3] else "fin")
		var leg=_shape(q,width,depth,h,tilt,style,-axis*f(.34,.72))
		if leg==null or not _joint(t,leg,q) or not _accepted(leg):continue
		_append(leg,style)
		joins.append([t.idx,leg.idx])
		return true
	return false

# A block may already touch a steep bank at the rear, while three
# quarters of its front edge hover over a void. Rank the apparent shelf,
# not the centre of the stone or a hand-placed line up the mountain.
func _hang(t,list:Array,k:int):
	var best=0.
	var lip=Vector3.ZERO
	var open=0
	var weight=0.
	for i in t.edge:
		var q=t.bottom[i]
		var at=q.lerp(t.center,.13)
		var gap=q.y-r.height_at(at.x,at.z)
		if gap<1.44:continue
		at.y=q.y-.69
		var cap=field.upper(at)
		if cap>-9000.:gap=minf(gap,q.y-cap)
		if gap<1.44:continue
		open+=1
		var dir=((q-t.center)*H).normalized()
		var merit=minf(14.,gap)*.21+dir.z*.74+minf(7.,((q-t.center)*H).length())*.37
		weight+=minf(10.,gap)
		if merit>best:
			best=merit
			lip=q
	if open<2 or best<1.36:return
	var front=float(open)/t.edge.size()
	var belly=t.bottom[0]
	var daylight=belly.y-r.height_at(belly.x,belly.z)
	if daylight>1.:
		var below=Vector3(belly.x,belly.y-.85,belly.z)
		daylight=minf(daylight,belly.y-field.upper(below))
	var score=front*6.3+minf(10.,t.bound)*.17+weight*.025+clampf(daylight*.68,0.,4.4)
	if field.tags[t.idx]=="eave":score+=2.15
	score-=minf(1.,absf(t.center.x-r.camps[k].p.x)*.012)
	var approach=minf(t.center.distance_to(r.camps[k].p),t.center.distance_to(r.camps[k+1].p))
	score+=clampf(1.-approach/54.,0.,1.)*3.72+clampf(1.-approach/28.,0.,1.)*4.3
	list.append({"stone":t,"lip":lip,"score":score+.29*best+f(0.,.79),"near":approach})

func _seat(offer)->bool:
	var t=offer.stone
	var best=((offer.lip-t.center)*H).normalized()
	var turn=f(-.23,.23)
	var spread=clampf(t.bound*f(.52,.81),1.74,7.31)
	var u=random.randi_range(0,t.edge.size()-1)
	for i in range(-1,t.edge.size()):
		var rim=offer.lip if i<0 else t.bottom[t.edge[(u+i)%t.edge.size()]]
		var axis=(rim-t.center)*H
		var out=axis.normalized()
		if i>=0 and out.dot(best)<-.35:continue
		var side=U.cross(out)
		var q=t.center+axis*f(.43,.82)+side*turn*t.bound
		turn*=-.69
		var band:Vector2=t.span(q)
		if band.y< -9000.:continue
		var low:float=r.height_at(q.x,q.z)
		var drop=band.x-low
		if drop<1.71 or drop>27.:continue
		var check=Vector3(q.x,band.x-.71,q.z)
		if field.upper(check)>check.y-1.54:continue
		var high=minf(band.x+f(1.28,2.75),band.y-.23)
		if high-band.x<.42:continue
		var room=guard.room(q,low-2.,high,spread*1.53)
		if room<maxf(1.19,drop*.154):continue
		if offer.near>26. and room<maxf(1.82,drop*.203):continue
		var w=minf(maxf(spread*1.17,drop*.21),room*.86)
		var d=minf(maxf(f(.97,1.36)*spread,drop*.241),room*.91)
		var h=(high-low)*.5+f(.26,.73)
		q.y=high-h
		var yaw=atan2(out.x,out.z)+f(-.72,.72)
		var style="fin" if drop>spread*1.48 else "block"
		if zone in [1,4,10] and drop>3.2:style="needle"
		if zone==9:style="isle"
		var dip=-out*f(.31,.77)+side*f(-.29,.29)
		var leg=_shape(q,w,d,h,yaw,style,dip)
		if leg==null or not _joint(t,leg,q):continue
		if not _accepted(leg):continue
		_append(leg,style)
		joins.append([t.idx,leg.idx])
		return true
	return false

# Shallow lips near an existing landing may have room for a single
# exposed shoulder at the side, but no safe central pier. Search around
# the full footprint, retaining the same clearance around all equipment.
func _socket(offer)->bool:
	var t=offer.stone
	if offer.near>85. and t.bound<7.2:return false
	var side=((offer.lip-t.center)*H).normalized()
	var options=[]
	for id in t.edge:
		var radial=(t.bottom[id]-t.center)*H
		var out=radial.normalized()
		for part in ([.847,.598,.344,.135] if offer.near>23. else [.847,.598]):
			var q=t.center+part*radial
			var band=t.span(q)
			var floor_y=r.height_at(q.x,q.z)
			var drop=band.x-floor_y
			if drop<.83 or drop>21.4:continue
			var head=band.x+minf(1.65,band.y-band.x-.17)
			if offer.near<23. and drop<5.3:head=band.y+minf(1.92,.36*t.bound)
			if head-band.x<.41:continue
			var width=guard.room(q,floor_y-1.11,head,5.23) if offer.near>23. else guard.room(q,floor_y-2.,head,4.71)
			if width<maxf(1.04,.123*drop):continue
			if offer.near>26. and width<maxf(1.68,drop*.221):continue
			var v=Vector3(q.x,band.x-.46,q.z)
			if field.upper(v)>v.y-.47:continue
			var score=out.dot(side)*1.67+minf(4.1,width)+minf(5.,drop)*.28
			if offer.near>23.:score+=.43*(1.-part)+minf(2.6,drop*.065)
			options.append([score,q,floor_y,head,width,out])
	options.sort_custom(func(a,b):return a[0]>b[0])
	for i in mini(3,options.size()):
		var option=options[i]
		var h=(option[3]-option[2]+.83)*.5
		var q:Vector3=option[1]
		q.y=option[3]-h
		var size=minf(t.bound*.76,option[4]*(.63 if i>0 else .74)) if offer.near>23. else minf(t.bound*.6,option[4]*.78)
		var out=option[5]
		var tag="wedge" if h<=1.95 else "fin"
		var leg=_shape(q,size,size*1.12,h,atan2(out.x,out.z)+f(-.52,.52),tag,-out*f(.13,.37))
		if leg==null or not _joint(t,leg,q) or not _accepted(leg):continue
		_append(leg,tag)
		joins.append([t.idx,leg.idx])
		return true
	return false

# A taller buttress may intersect a low lip at the side. Offset the
# bedrock seat from the joint so that the exposed face angles back into
# the cliff. This also leaves the centre of the original underpass open.
func _haunch(offer,supported:bool)->bool:
	var t=offer.stone
	var near=offer.near
	var existing=field.list[-1].center if supported else Vector3.INF
	var distal=near>=34.
	var options=[]
	for j in t.edge.size()*3:
		var i=j/3
		var a=t.bottom[t.edge[i]]
		var b=t.bottom[t.edge[i-1]]
		var contact=a.lerp(b,[.22,.5,.79][j%3]).lerp(t.center,.168 if distal else .114)
		var delta=(contact-t.center)*H
		var v=delta.normalized()
		if supported and ((existing-contact)*H).length_squared()<(t.bound*.87)**2:continue
		var site=t.span(contact)
		var drop=site.x-r.height_at(contact.x,contact.z)
		if drop<.79 or drop>22.7 or site.y-site.x<.53:continue
		if guard.room(contact,site.x-.37,site.y+.21,1.3)<.39:continue
		var basis=clampf(t.bound*.71,3.17,4.12) if distal else clampf(t.bound*.33,1.54,3.58)
		for offset in ([0.,.65,-.65] if distal else [-.48,.24,.83]):
			var out=v.rotated(U,offset)
			var q=contact+out*basis*.77
			var floor_y=r.height_at(q.x,q.z)
			var height=site.y+(1.43 if distal else clampf(.58*basis+.24*drop,.91,3.05))
			if floor_y>site.x-.42 or site.x-floor_y>25.:continue
			var width=guard.room(q,floor_y-1.25,height,6.) if distal else guard.room(q,floor_y-2.,height,3.86)
			if width<maxf(1.27,basis*.61):continue
			if distal and width<maxf(2.87,(height-floor_y)*.175):continue
			if not distal and field.highest(q.x,q.z)>height-.36:continue
			var score=width+.71*minf(5.8,drop)+.44*v.z
			if distal:
				score=minf(width*.68,t.bound*.63)+.46*minf(drop,8.)+.18*minf(height-floor_y,14.)+.98*out.z+.21*clampf(q.z-t.center.z,-3.,3.)
			options.append([score,contact,q,width,basis,out,height,floor_y])
	options.sort_custom(func(a,b):return a[0]>b[0])
	for i in mini(4,options.size()):
		var offer_=options[i]
		var q=offer_[2]
		var d=(offer_[4]*.77+1.18) if distal else offer_[4]*1.21
		var w=minf(offer_[3]*.67,offer_[4]*.84)
		var h=(offer_[6]-offer_[7]+1.14)*.5
		q.y=offer_[6]-h
		var out=offer_[5]
		var style="block" if near<28. or distal else ("fin" if h>w*1.17 else "wedge")
		var leg=_shape(q,w,d,h,atan2(out.x,out.z),style,-out*.49)
		var touch=offer_[1]
		if leg==null or not _joint(t,leg,touch) or not _accepted(leg):continue
		_append(leg,style)
		joins.append([t.idx,leg.idx,touch])
		return true
	return false

# Every joint needs actual overlapping volume across a disc. A barely
# kissing vertex is not a pier. The lower member always reaches bedrock.
func _joint(a,b,q:Vector3)->bool:
	for delta in [Vector3.ZERO,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var p=q+delta*.32
		var x:Vector2=a.span(p)
		var y:Vector2=b.span(p)
		if minf(x.y,y.y)<maxf(x.x,y.x)+.145:return false
	return true

func _shape(q:Vector3,w:float,d:float,h:float,yaw:float,style:String,dip:Vector3,role=Block.Shape.PIER):
	if not guard.district(q,maxf(w,d)):return null
	var stone=Block.new()
	var salt=random.randi_range(16513,26474861)
	stone.cut(r,q,w,d,h,yaw,salt,style,dip,role)
	if role==Block.Shape.PIER and not r.shore() and absf(q.x-r.camps[0].p.x)<6.:
		if ((q-r.camps[0].p)*H).length()<11.+stone.bound and minf(w,d)>1.62:
			near_piers[stone]=[w,d,h,yaw,salt,style,dip]
	return stone

# Do not let a valley-facing strut fill the first view of the ravine.
# Erode it towards its uphill corner, entirely inside its old footprint.
# After all rolls, keep the original support and all IDs if the narrower
# joint fails. Never move an atlas stone, bridge, or intended overhang.
func _recess():
	if near_piers.is_empty():return
	var camp=r.camps[0].p
	var near={}
	for pair in joins:
		var t=field.list[pair[1]]
		if pair.size()==2 and near_piers.has(t):near[t.idx]=pair[0]
	if near.is_empty():return
	var suffix=field.list.slice(first)
	var labels=field.tags.slice(first)
	field.rewind(first)
	for i in suffix.size():
		var t=suffix[i]
		if near.has(t.idx):
			var profile=near_piers[t]
			var axis=((t.center-camp)*H).normalized()
			var pivot=t.center
			var front=INF
			for id in t.edge:
				var q=t.top[id]
				front=minf(front,(q-camp).dot(axis))
				if (q-pivot).dot(axis)>0.:pivot=q
			var span=(pivot-camp).dot(axis)-front
			var cut=minf(.29,1.-maxf(1.37,profile[2]*.149)/minf(profile[0],profile[1]))
			cut=minf(cut,(11.32-front)/maxf(1.,span))
			if cut>.065:
				# A first cut can open a head-sized crevice. Try a
				# shallower break once before retaining the old seat.
				for amount in [cut,.84*cut]:
					var at=t.center+(pivot-t.center)*H*amount
					var b=Block.new()
					b.cut(r,at,profile[0]*(1.-amount),profile[1]*(1.-amount),profile[2],
						profile[3],profile[4],profile[5],profile[6],Block.Shape.PIER)
					if _joint(field.list[near[t.idx]],b,at) and _accepted(b):
						t=b
						break
		field.append(t,labels[i])

func _accepted(t)->bool:
	return t!=null and guard.clear(t) and not Pinch.plugs(r,t)

func _append(t,style:String):
	field.append(t,"block" if style in ["isle","shoulder"] else style)

# Width and depth of a typical core, exposed height, strike scatter,
# fraction worn off each flanking block and relative arch frequency.
# A region has a family of forms, never a fixed arrangement of rocks.
const BED=[
	[4.2,3.9,5.5,.69,.59,.94,["block","wedge","talus"]], # wave-cut sandstone
	[2.8,5.4,10.6,.19,.74,.36,["fin","needle","block"]], # upright joint sets
	[6.3,3.5,6.8,.42,.63,.87,["wedge","block","shoulder"]], # runoff shelves
	[5.2,5.8,9.4,.32,.81,.71,["block","block","wedge"]], # shattered seracs
	[2.6,4.3,8.8,.63,.72,.64,["needle","fin","wedge"]], # fluted breaches
	[4.1,4.6,9.2,.74,.56,.48,["wedge","fin","talus"]], # radial summit ribs
	[3.2,4.1,7.7,.35,.67,1.,["fin","block","shoulder"]], # perforated sea stacks
	[5.7,4.2,9.6,.26,.49,.73,["block","shoulder","wedge"]], # tabular sandstone
	[4.8,5.1,5.3,.84,.69,.88,["talus","wedge","block"]], # rolled footslope
	[2.6,2.9,8.1,.17,.86,.42,["isle","isle","fin"]], # basalt joints
	[3.2,5.,11.7,.46,.82,.54,["needle","wedge","fin"]]] # opposing teeth

func _district(k:int):
	var bed=BED[zone]
	var front=maxf(r.segment_z[k]+9.,79. if r.shore() else 9.)
	var back=r.segment_z[k+1]-9.
	if back<=front:return
	var camp=r.camps[k].p
	var gorge=[]
	var scarp=[]
	var shift=f(-.36,.36)
	# Lamination is local: a change in climate teases out different joints.
	# Neither the route markers nor a requested player path enter sampling.
	var pace=[1.,1.08,.91,1.17][variant]
	var cap=mini(MAX_SOLIDS,field.list.size()-first+16)
	for i in 165:
		var d=f(front,back)
		var x=clampf(camp.x+f(-68.,68.),-121.,121.)
		var p=r.point(x,-d)
		var normal=r.normal_at(x,-d)
		if normal.y<.24 or field.highest(x,-d)>p.y+.64:continue
		if not guard.district(p,6.):continue
		var room=guard.room(p,p.y-2.,p.y+bed[2],9.)
		if room<2.3:continue
		var distance=((p-camp)*H).length()
		var view_score=f(.05,2.48)-minf(1.,distance/79.)*.96-absf(camp.x-x)*.021
		var turbulence=r.local_noise.get_noise_2d(x*2.8,p.z*2.8)
		var score=view_score+room*.23+turbulence*1.37
		if normal.y>.86 and room>4.1:
			gorge.append([score+normal.y,p])
		if normal.y<.93 or f(0.,1.)<.27:
			var yaw=atan2(normal.x,normal.z)+bias*.52+shift+f(-bed[3],bed[3])
			scarp.append([score+1.-absf(normal.y-.68)*1.62,p,yaw,room])
	# Inspect hollow ground first. Use a separate stream so a change in
	# one possible opening cannot reshuffle all the weathered outcrops.
	var prior=random.state
	var quantity=2 if zone in [0,6] or (variant==3 and zone in [2,3,7,8]) else 1
	if f(0.,1.)<bed[5]:
		_arch_sites(k,front,back,gorge,quantity)
	random.state=prior
	scarp.sort_custom(func(a,b):return a[0]>b[0])
	var chosen=[]
	for i in mini(scarp.size(),27):
		if field.list.size()-first>=cap-1 or chosen.size()>=5:break
		var site=scarp[i]
		var near=false
		for q in chosen:
			if site[1].distance_squared_to(q)<16.*16.:
				near=true
				break
		if near:continue
		if _cluster(site[1],site[2],minf(site[3]/maxf(bed[0],bed[1]),f(.78,1.24)*pace),cap):
			chosen.append(site[1])

func _cluster(p:Vector3,yaw:float,scale_:float,limit:int)->bool:
	var bed=BED[zone]
	var w=bed[0]*scale_
	var d=bed[1]*scale_
	var height=bed[2]*clampf(scale_,.76,1.19)
	var side=Vector3(cos(yaw),0.,-sin(yaw))
	var downhill=Vector3(-side.z,0.,side.x)
	var dip=side*f(-.37,.37)-downhill*f(.08,.43)
	if zone in [7,9]:dip*=.19
	if zone in [1,10]:dip*=1.68
	var prefix=field.list.size()
	var direction=-1. if random.randi()%2 else 1.
	var count=random.randi_range(3,5)
	if zone==9:count+=2
	for i in count:
		if field.list.size()-first>=limit:break
		var center=p
		var strength=f(.91,1.22)
		var strike=yaw
		var size=1.
		var style=bed[6][0]
		var grade=dip
		if i>0:
			var swing=direction*(1. if i%2 else -1.)
			var reach=f(.89,1.85) if i<=2 else f(1.64,2.5)
			var slip=f(-.84,1.34) if i<=2 else f(.1,1.55)
			var offset=side*w*swing*reach+downhill*d*slip
			if zone in [5,8]:offset=offset.rotated(U,f(-.86,.86))
			if zone==9:offset=side*w*swing*f(1.,1.47)*(1+i/2)+downhill*d*f(-.85,.85)
			center=r.point(p.x+offset.x,p.z+offset.z)
			if absf(center.y-p.y)>height*.87+1.43:continue
			size=clampf(f(.55,1.23)*bed[4]+.13,.45,1.14)
			strength=f(.55,1.31)*bed[4]
			strike+=f(-bed[3],bed[3])
			if zone==10 and swing<0.:grade=-dip
			style=bed[6][random.randi_range(0,2)]
		# A common slope is fractured unevenly rather than stepping upward.
		var crown=center.y+height*strength
		var h=(height*strength+f(.64,1.39))*.5
		center.y=crown-h
		var width=w*size*f(.87,1.23)
		var depth=d*size*f(.78,1.18)
		if field.highest(center.x,center.z)>=crown-.63 or guard.room(center,center.y-h,crown,.98)<.9:
			if i==0:return false
			continue
		var t=_shape(center,width,depth,h,strike,style,grade,Block.Shape.OUTCROP)
		if not _accepted(t):
			if i==0:return false
			continue
		_append(t,style)
	if field.list.size()-prefix<2:
		field.rewind(prefix)
		return false
	clusters.append([prefix,field.list.size()-prefix])
	return true

func _arch_sites(k:int,front:float,back:float,gorge:Array,quantity:int):
	var camp=r.camps[k].p
	# Try both central hollows and the much less obvious sides of gullies.
	for i in 524:
		var x=clampf(camp.x+f(-76.,76.),-123.,123.)
		var z=-f(front,back)
		if r.normal_at(x,z).y<.84:continue
		var p=r.point(x,z)
		if field.highest(x,z)>p.y+.16 or not guard.district(p,6.):continue
		var space=guard.room(p,p.y-1.1,p.y+10.,8.5)
		if space<4.6:continue
		gorge.append([f(.86,2.8)+space*.24-p.distance_to(camp)*.014,p])
	gorge.sort_custom(func(a,b):return a[0]>b[0])
	var choices=0
	for i in mini(gorge.size(),68):
		var p=gorge[i][1]
		# Most openings follow the contour. A scoured gully can also cut
		# straight uphill if its floor is gentle enough.
		var v=r.normal_at(p.x,p.z)
		var yaw=atan2(v.x,v.z)-PI*.5
		if random.randi()%2:yaw+=PI
		if v.y>.974 or random.randi()%5==0:yaw=bias+f(-.86,.86)
		var depth=f(1.63,2.73)
		var run=depth*1.24+.93
		var axis=Vector3(sin(yaw),0.,cos(yaw))
		var along=U.cross(axis)
		var open=true
		var level=p.y
		for j in [-1.,1.,-.54,.54]:
			var at=p+axis*run*j
			var y=r.height_at(at.x,at.z)
			if absf(y-p.y)>2.36 or r.normal_at(at.x,at.z).y<.757:
				open=false
				break
			level=maxf(level,y)
		if not open:continue
		var width=f(5.03,8.81)
		var a=p+along*width*.6
		var b=p-along*width*.6
		var left=r.height_at(a.x,a.z)
		var right=r.height_at(b.x,b.z)
		var land=maxf(left,right)
		if land>p.y+5.79 or minf(left,right)<p.y-6.96:continue
		var rise=maxf(level+3.14,land+2.4)-p.y+f(.2,1.69)
		if zone in [6,10,1]:rise+=1.32
		choices+=1
		if _vault(p,yaw,width,depth,rise,run):
			quantity-=1
			if quantity<=0:break
		if choices>=9:break

# A failed lintel is discarded with both legs. Only keep a real void with
# a continuous walkable floor, a clear shoulder width and a reachable exit.
func _vault(p:Vector3,yaw:float,w:float,d:float,rise:float,run:float)->bool:
	var h=f(1.16,2.43)
	if zone in [3,7,9]:h*=1.32
	var side=Vector3(cos(yaw),0.,-sin(yaw))
	var backward=Vector3(-side.z,0.,side.x)
	var grade=side*f(-.22,.22)+backward*f(-.21,.21)
	var at=p+U*(h+rise)
	var beam=_shape(at,w,d,h,yaw,"eave",grade,Block.Shape.LINTEL)
	if not _accepted(beam):return false
	var legs=[]
	var portals=[beam]
	var heavy=-1. if random.randi()%2 else 1.
	for sign_ in [-1.,1.]:
		var offset=side*w*f(.56,.69)*sign_+backward*d*f(-.27,.27)
		var q=r.point(p.x+offset.x,p.z+offset.z)
		var band=beam.span(q)
		if band.y< -9000.:return false
		var height=minf(band.x+f(1.09,1.83),band.y-.18)-q.y
		# One side is still part of the crag. Break through the top on
		# that side rather than balancing a slab on matching columns.
		if sign_==heavy:height=band.y+f(.39,2.87)-q.y
		if height<1.82 or height>13.8:return false
		var spread=w*(f(.32,.46) if sign_==heavy else f(.24,.37))
		var half=(height+.88)*.5
		var style="wedge" if sign_==heavy else ("block" if zone in [0,3,7,8] else "fin")
		if zone==9:style="isle"
		q.y+=height-half
		var leg=_shape(q,spread,d*f(1.13,2.04),half,yaw+f(-.56,.56),style,grade-side*sign_*.23,Block.Shape.OUTCROP)
		if leg==null or not _joint(leg,beam,q) or not _accepted(leg):return false
		legs.append([leg,style])
		portals.append(leg)
	for i in 13:
		var q=p+backward*lerpf(-run,run,float(i)/12.)
		for step in [-.56,0.,.56]:
			var pt=q+side*step
			pt.y=r.height_at(pt.x,pt.z)
			if absf(pt.y-p.y)>rise-1.95 or r.normal_at(pt.x,pt.z).y<.757:return false
			if r.roof(pt)<pt.y+2.16 or r.upper_floor(pt)>pt.y+.09:return false
			for t in portals:
				var span=t.span(pt)
				if span.x<pt.y+2.16 and span.y>pt.y-.13:return false
	var prefix=field.list.size()
	for pair in legs:_append(pair[0],pair[1])
	_append(beam,"eave")
	windows.append({"p":p,"axis":backward,"run":run,"first":prefix})
	guard._strand(p-backward*run,p+backward*run,1.35,rise+2.2)
	return true
