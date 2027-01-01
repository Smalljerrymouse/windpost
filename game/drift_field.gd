extends RefCounted
## Wind-torn headlands. Sample the surface and grow a broken family from
## each exposed joint. No authored lanes, route data or per-level positions.
const Stone=preload("res://tor.gd")
const Field=preload("res://tor_field.gd")
const Cache=preload("res://drift_store.gd")
const U=Vector3.UP
const H=Vector3(1,0,1)
const SPAN=18.
var dice=RandomNumberGenerator.new()
var r
var field
var reserved={}
var sites=[]
var recipe=[]
var trials=[]
var kinds={}
var bounds=[]
var biome=0
var fails=[0,0,0,0,0]
var empty=[]

func _random(a:float,b:float)->float:
	return dice.randf_range(a,b)

func _grid(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/SPAN),floori(p.z/SPAN))

func _reserve(p:Vector3,d:float,head:=3.2):
	var key=_grid(p)
	if not reserved.has(key):reserved[key]=[]
	reserved[key].append([p,d,head])

func _keep(j):
	for c in r.camps:_reserve(c.p,4.92,16.1)
	for t in r.tiles:
		if t.item or t.kind in ["spring","hazard","crack"] or t.get("sign",false):
			_reserve(t.p,1.78 if t.item else 2.13,3.65)
	for h in r.hazards:_reserve(r.tiles[h.id].p,2.7,4.35)
	for a in r.passages:
		_reserve(Vector3(a.x,a.y,a.z),minf(15.,maxf(a.l,a.w)+2.),5.7)
	for b in r.bridges:
		var n=maxi(2,ceili(b.from.distance_to(b.to)/1.55))
		for i in n+1:_reserve(r.bridge_point(b,float(i)/n),2.,4.1)
	for f in r.refuges+r.squalls:_reserve(f.p,f.radius+.55)
	for letter in j.express:_reserve(letter.p,2.45)
	for h in j.wild.hazards:
		_reserve(h.root,2.1)
		for pos in [h.a,h.p,h.b]:_reserve(pos,h.radius+1.5,4.3)
	for site in r.get_meta("risk_sites",[]):_reserve(site.p,3.12)
	for step in r.get_meta("wind_cut",{}).get("steps",[]):_reserve(step.p,1.03)
	for group in r.forest.values():
		for tree in group:_reserve(tree.p,tree.radius+.61,4.5)
	if r.grottes!=null:
		for g in r.grottes.roofs:_reserve(g.p,g.radius+.28,4.)

# Start with a horizontal bound. Only sample the actual underside if a
# protection cylinder could touch the rock. Air above a parcel can form a
# useful roof. Do not reserve the entire column above an interaction.
func _inside(at:Vector3,w:float,d:float)->bool:
	var extent=1.24*maxf(w,d)
	if absf(at.x)+extent> -r.X0-2.6 or -at.z+extent>r.DEPTH-4.:return false
	return -at.z-extent>=(25. if r.shore() else -2.)

func _blocked(t,p:Vector3,radius:float,head:float)->bool:
	var delta=(t.center-p)*H
	var rr=radius+.17
	if delta.length_squared()>pow(t.bound+rr,2.):return false
	var point=p+delta.limit_length(rr)
	var sample=t.span(point)
	if sample.y>=p.y-.6 and sample.x<=p.y+head:return true
	if sample.y< -9000.:
		# Convex hull. A disk that misses the hull cannot touch its roof.
		var gap2=INF
		var closest=Vector3.ZERO
		var a=t.top[t.edge[-1]]*H
		var ground=p*H
		for i in t.edge:
			var b=t.top[i]*H
			var v=Geometry3D.get_closest_point_to_segment(ground,a,b)
			if v.distance_squared_to(ground)<gap2:
				gap2=v.distance_squared_to(ground)
				closest=v
			a=b
		if gap2>rr*rr:return false
		sample=t.span(closest.lerp(t.center*H,.008))
		if sample.y>=p.y-.6 and sample.x<=p.y+head:return true
	for direction in RING:
		var band=t.span(p+direction*rr)
		if band.y>=p.y-.6 and band.x<=p.y+head:return true
	var s=t.span(p)
	return s.y>=p.y-.6 and s.x<=p.y+head

const RING=[Vector3(1,0,0), Vector3(.707,0,.707), Vector3(0,0,1),Vector3(-.707,0,.707),
	Vector3(-1,0,0),Vector3(-.707,0,-.707),Vector3(0,0,-1),Vector3(.707,0,-.707)]

func _open(t,h:float)->bool:
	var at=t.center
	var reach=t.bound+17.
	var near=_grid(at-Vector3(reach,0,reach))
	var far=_grid(at+Vector3(reach,0,reach))
	for x in range(near.x,far.x+1):
		for z in range(near.y,far.y+1):
			for note in reserved.get(Vector2i(x,z),empty):
				var v=note[0]-at
				if v.y>1.65*h+.65 or v.y< -3.21*h-note[2]:continue
				if _blocked(t,note[0],note[1],note[2]):return false
	return true

func _weight(t)->bool:
	var contact=0
	var exposed=0
	var floor=0
	for j in t.edge:
		var a=t.top[j]
		var b=t.bottom[j]
		var high=r.height_at(a.x,a.z)
		if high>b.y+.32:contact+=1
		if a.y>high+.63:
			exposed+=1
			if a.y>high+2.:floor+=1
	if contact<2 or exposed<t.edge.size()*.45:return false
	if floor<2 and t.bound>4.3:return false
	var crown=t.top[0]
	var y=r.height_at(crown.x,crown.z)
	if crown.y<y+.38:return false
	var inside=0
	for i in t.edge.size():
		var mid=t.bottom[i+1+t.edge.size()]
		var rock=r.height_at(mid.x,mid.z)
		if rock>mid.y+.25:inside+=1
	if inside<1:return false
	for b in field.nearby(crown):
		if t.center.distance_squared_to(b.center)<pow(.33*(b.bound+t.bound),2.):return false
		if b.span(crown).y>crown.y-.48:return false
	return true

func _stone(at:Vector3,w:float,d:float,h:float,yaw:float,kind:String,rank:int,socket:Vector3=Vector3.INF):
	if not _inside(at,w,d):
		fails[0]+=1
		return null
	var t=Stone.new()
	var seed_id=dice.randi_range(101,61000871)
	t.build(at,w,d,h,yaw,seed_id,INF,kind,INF,r)
	if socket.is_finite():
		var join=t.span(socket)
		if join.y<socket.y+.08 or join.x>socket.y-.14:return null
	if not _open(t,h):
		fails[2]+=1
		return null
	if not _weight(t):
		fails[1]+=1
		return null
	if preload("res://drift_pinch.gd").plugs(r,t):
		fails[3]+=1
		return null
	field.append(t,kind)
	recipe.append([at,w,d,h,yaw,seed_id,kind,rank])
	return t

func _in_approach(rank:int,p:Vector3)->bool:
	return (p-r.camps[rank].p).length_squared()<255.

func _quarry(p:Vector3,n:Vector3,rank:int,k:int,scale_:float=1.):
	var out=(n*H).normalized()
	if out.length_squared()<.5:out=Vector3.BACK.rotated(U,_random(-1.7,1.7))
	var side=U.cross(out)
	var slope=1.-n.y
	var tag="block"
	var w=_random(3.,6.5)
	var d=_random(2.4,5.6)
	var h=_random(2.2,5.4)
	var roll=dice.randf()
	if slope<.29:
		tag="talus" if roll<.66 else "wedge"
		w*=_random(.63,1.22)
		d*=.92
		h*=_random(.55,.89)
	elif slope>.50 and roll<.33:
		tag="eave"
		w*=_random(1.04,1.7)
		d*=1.32
		h*=_random(.58,.79)
	elif roll<.51:
		tag="fin"
		w*=.67
		h*=1.33
	elif roll<.74:
		tag="wedge"
	if biome in [1,7]:
		if tag in ["block","eave"]:
			w*=1.44
			d*=1.25
			h*=.83
		elif tag=="fin":
			tag="needle"
			h*=1.47
	elif biome==3:
		d*=1.21
		if tag!="talus":h*=1.18
	elif biome in [2,4]:
		if tag=="fin":h*=1.22
		if tag=="block":w*=1.12
	elif biome in [0,6]:
		if tag=="talus":
			d*=1.29
			w*=1.3
	var w0=w*scale_
	var d0=d*scale_
	var h0=h*scale_
	var angle=atan2(out.x,out.z)+_random(-.51,.51)
	var push=_random(.07,.55) if slope>.32 else _random(-.05,.19)
	if _in_approach(rank,p):
		w0*=.72
		d0*=.68
		h0*=.83
		push*=.83
	var seat=_random(-.24,.52) if slope>.32 else _random(-.19,.28)
	var center=p+out*d0*push+U*seat*h0
	var root=_stone(center,w0,d0,h0,angle,tag,rank)
	if root==null:return false
	# Neighbouring flakes share a dip and a strike. Some shear away on
	# the sides, others break off and come to rest at the base.
	var children=dice.randi_range(1,4) if scale_>.78 else dice.randi_range(0,2)
	var swing=1 if dice.randf()<.5 else -1
	for i in children:
		var size=_random(.42,.83)
		var s=side*_random(.67,1.73)*w0*swing
		if dice.randf()<.72:swing*=-1
		var ray=p+s+out*d0*_random(-.45,1.43)
		var support=r.point(ray.x,ray.z)
		if absf(support.y-center.y)>13.:continue
		var type="talus" if support.y<p.y-1.13 else ("wedge" if dice.randf()<.47 else "block")
		var q=support+out*(d0*size*_random(.14,.49))+U*h0*size*_random(-.29,.21)
		_stone(q,w0*size,d0*size,h0*size*_random(.73,1.14),angle+_random(-.72,.72),type,rank)
	return true

# Sample steep faces by their surface area, not their footprint. Random
# ray intervals are much shorter on a cliff than on the approach. Include
# hidden slabs behind the first lip, especially in the lee of the chutes.
func _scarp(k:int,front:float,back:float,limit:int):
	var start=recipe.size()
	var eye=r.camps[k].p+U*1.46
	var side=eye.x
	var targets=[]
	var strike=_random(-.63,.63)
	var density=_random(.66,1.32)
	var pocket=signf(_random(-1.,1.))*_random(.24,.87)
	for column in 50:
		var x=side+(column+_random(-.46,.46)-24.5)*2.33
		if absf(x)> -r.X0-9.:continue
		var z=-front-_random(.0,1.5)
		var prev=r.point(x,z)
		while z> -back:
			z-=2.1
			var next=r.point(x,z)
			var rise=next.y-prev.y
			if absf(rise)>1.35:
				var n=mini(6,ceili(absf(rise)*.31))
				for band in n:
					var q=prev.lerp(next,(band+_random(.05,.95))/n)
					var p=r.point(q.x,q.z)
					var normal=r.normal_at(p.x,p.z)
					if normal.y>.68:continue
					var delta=p-eye
					var dist=delta.length()
					var aspect=maxf(0.,-normal.dot(delta.normalized()))
					var w=.36+.54*aspect
					if dist<67. and aspect>.04:
						var sight=true
						for i in [2,4,6,7,8,9]:
							var s=eye+delta*(i*.096)
							if r.height_at(s.x,s.z)>s.y+.28:
								sight=false
								break
						if sight:w+=pow(51./maxf(11.,dist),1.8)*(1.17+aspect)*2.1
					var noise=r.local_noise.get_noise_2d(p.x*2.35+p.y*.83,p.z*2.+p.y*.95)
					w*=clampf(1.+noise*density+pocket*signf(delta.x),.22,2.4)
					targets.append([log(maxf(.00001,dice.randf()))/w,p,normal])
			prev=next
	targets.sort_custom(func(a,b):return a[0]>b[0])
	var occupied=[]
	var visits=0
	for entry in targets:
		if recipe.size()-start>=limit or visits>=limit*4:break
		var p=entry[1]
		var scale_=_random(.86,1.43)
		if visits>limit*2:scale_*=.76
		var spaced=true
		for known in occupied:
			if p.distance_squared_to(known)<pow(scale_*4.85,2.):
				spaced=false
				break
		if not spaced:continue
		visits+=1
		var v=Vector3(r.height_at(p.x-2.,p.z)-r.height_at(p.x+2.,p.z),0.,
			r.height_at(p.x,p.z-2.)-r.height_at(p.x,p.z+2.)).normalized()
		var normal=(v*.62+entry[2]*.38).normalized()
		normal=normal.rotated(U,strike*.32)
		if _quarry(p,normal,k,k,scale_):occupied.append(p)

func _district(k:int):
	if k<r.walls.size() and r.walls[k].has("basin_kind"):return
	var coast=k==0 and r.shore()
	var front=r.segment_z[k]+(28. if coast else 6.3)
	var back=r.segment_z[k+1]-3.3
	var width=118. if r.rugged else 102.
	var span=back-front
	if span<8.:return
	var limit=dice.randi_range(62,95) if r.rugged else dice.randi_range(94,133)
	var start=recipe.size()
	_scarp(k,front,back,int(limit*_random(.38,.58)))
	var sortlist=[]
	var focus=r.camps[k].p.x
	var stretch=dice.randf_range(.85,1.33)
	var scatter=dice.randf_range(.54,1.37)
	var n=int(span*6.)+340
	for i in n:
		var dx=_random(-width,width)
		var along=_random(front,back)
		# Make the first exposed wall count even when the approach is short.
		if i%4==0:
			dx=clampf(focus+_random(-40.,40.),-width,width)
			along=_random(front,front+.52*span)
		var normal=r.normal_at(dx,-along)
		var slope=1.-normal.y
		var p=r.point(dx,-along)
		var q=.1+pow(slope,stretch)*3.4
		var noise=r.local_noise.get_noise_2d(3.2*dx,along*3.2)
		q*=clampf(1.+noise*scatter,.23,1.9)
		if absf(dx-focus)<32. and along-front<.42*span:q*=1.55
		sortlist.append([log(maxf(.000001,dice.randf()))/q,p,normal])
	sortlist.sort_custom(func(a,b):return a[0]>b[0])
	var occupied=[]
	var attempts=0
	for entry in sortlist:
		if recipe.size()-start>=limit or attempts>limit*4:break
		var scale_=_random(.82,1.48)*(.71 if attempts>limit*2.5 else 1.)
		var p:Vector3=entry[1]
		var available=true
		var gap=5.12*scale_
		for used in occupied:
			if p.distance_squared_to(used)<gap*gap:
				available=false
				break
		if not available:continue
		attempts+=1
		if _quarry(p,entry[2],k,k,scale_):occupied.append(p)

# Fracture a vertical face under selected caps. The new spur must emerge
# through the hillside, overlap its parent in 3D, and leave other windows
# intact. Individual needles can break off at either flank of the spur.
func _root_spurs(k:int,start:int,head:int):
	var count=recipe.size()-start
	var limit=recipe.size()+int(count*_random(.18,.31))
	var cursor=dice.randi_range(0,maxi(0,count-1))
	for i in count:
		if recipe.size()>=limit:break
		var at=(i+cursor)%count
		var a=recipe[start+at]
		var stone=field.list[head+at]
		if stone.bound<3.2 or a[6]=="talus":continue
		if stone.center.distance_squared_to(r.camps[k].p)<175.:continue
		if a[6]=="eave" and dice.randf()<.42:continue
		var n=stone.edge.size()
		var side=dice.randi_range(0,n-1)
		for offset in mini(n,6):
			var j=stone.edge[(side+offset*(3 if n==10 else 5))%n]
			var edge=stone.bottom[j]
			var outward=((edge-stone.center)*H).normalized()
			var along=U.cross(outward)
			var toe=edge+outward*_random(.46,1.47)
			var floor=r.height_at(toe.x,toe.z)
			var top=minf(stone.top[j].y-.14,edge.y+_random(.52,1.65))
			var gap=top-floor
			if gap<3.16 or gap>17.2:continue
			var unit=clampf(stone.bound*_random(.51,.84),2.05,5.28)
			var w=unit*_random(.72,1.29)
			var d=unit*_random(.84,1.36)
			var h=gap*_random(.53,.68)
			var yaw=atan2(outward.x,outward.z)+_random(-.53,.53)
			var p=Vector3(toe.x,top-h,toe.z)
			# Touch the parent below its lip even if the crown has an
			# acute slope. Do not produce a crack too small for a courier.
			if p.y+h*.80<edge.y-.04:continue
			var style="block" if dice.randf()<.45 else ("needle" if biome in [1,7] else "fin")
			var leg=_stone(p,w,d,h,yaw,style,k,edge)
			if leg==null:continue
			if dice.randf()<.71:
				var z=toe+along*_random(.84,1.26)*w*(1. if dice.randf()<.5 else -1.)+outward*d*.57
				var q=r.point(z.x,z.z)
				if absf(q.y-floor)<5.7:
					var radius=_random(.59,.87)
					var lift=clampf((top-q.y)*_random(.19,.37),1.14,4.03)
					_stone(q+U*lift*.6,w*radius,d*radius,lift,yaw+_random(-.53,.53),"talus",k)
			break

# Generate then measure. Only the already built shapes are inspected.
# A failed pour is removed atomically, including its spatial index.
func _district_pass(k:int):
	if r.walls[k].has("basin_kind"):return
	var mark=recipe.size()
	var head=field.list.size()
	var key=r.terrain_seed*1748243+4349+r.visible_code(r.code)*71+biome*1701+383*k
	var tested=[]
	for attempt in 3:
		dice.seed=key+attempt*24593
		_district(k)
		_root_spurs(k,mark,head)
		var outcome=preload("res://drift_sieve.gd").new().inspect(r,k,[40.,46.,61.][attempt],[78.,83.,92.][attempt])
		outcome["blocks"]=recipe.size()-mark
		tested.append(outcome)
		if outcome.ok:break
		field.rewind(head)
		recipe.resize(mark)
	if recipe.size()==mark:
		# A false negative is preferable to sealing a district. Check the
		# underlying fold again without any additional foreground solids.
		tested.append(preload("res://drift_sieve.gd").new().inspect(r,k,74.,98.))
	trials.append({"district":k,"tries":tested})

func _start(j):
	r=j.r
	if r.tors==null:r.tors=Field.new()
	field=r.tors
	biome=r.zone
	_keep(j)
	preload("res://drift_vault.gd").install(j)
	return Cache.stamp(r,reserved)

# This path builds only primitive recipe data, with its own isolated
# region. No writes, mesh construction or mutations of live bodies.
func preview(j)->Array:
	var key=_start(j)
	if not Cache.read(Cache.path_for(r),key).is_empty():return []
	for k in 4:_district_pass(k)
	return [key,recipe,trials,fails]

func scatter(j,draft:Array=[]):
	if not j.r.has_meta("solo_field") or j.r.has_meta("drift") or j.r.stage<0:return
	var t0=Time.get_ticks_usec()
	var first=j.r.tors.list.size() if j.r.tors!=null else 0
	var key=_start(j)
	var file=Cache.path_for(r)
	# Only an exact match on terrain, prior solids and all reservations
	# is safe. Changing a voyage or resuming a modified leg is a miss.
	var warm=draft.size()==4 and draft[0]==key
	var cached=draft if warm else Cache.read(file,key)
	if warm:Cache.save(file,key,draft[1],draft[2],draft[3])
	if cached.is_empty():
		for k in 4:_district_pass(k)
		Cache.save(file,key,recipe,trials,fails)
	else:
		recipe=cached[1]
		trials=cached[2]
		fails=cached[3]
		for a in recipe:
			var rock=Stone.new()
			rock.build(a[0],a[1],a[2],a[3],a[4],a[5],INF,a[6],INF,r)
			field.append(rock,a[6])
	for info in recipe:kinds[info[6]]=kinds.get(info[6],0)+1
	r.set_meta("drift",{"first":first,"prepared":warm,"reused":not cached.is_empty(),"types":kinds,"ms":(Time.get_ticks_usec()-t0)/1000.,"fail":fails,"recipe":recipe,"trials":trials})
