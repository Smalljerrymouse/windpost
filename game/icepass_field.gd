extends RefCounted
# A suspended, natural ice flume. All coordinates are feet in world metres.
# The threaded world build must not own this solo-only runtime object.
const FLAT=Vector3(1,0,1)
const HALF=1.04
const EDGE=.29
const NO_FLOOR=-10000.
const PER_LEG=5
const FREEZE=18.
var spans=[]
var stats={}
var slide={}
var _bins={}
var _trees_checked=false

func setup(j,saved:Dictionary):
	spans.clear()
	_bins.clear()
	_trees_checked=false
	slide.clear()
	var r=j.r
	if r.zone!=3 or r.tors==null:return
	var start=Time.get_ticks_usec()
	stats={}
	var pairs=[[],[],[],[]]
	var cells={}
	for b in r.tors.list:
		if b.top.is_empty():continue
		var bp:Vector3=b.top[0]
		var key=Vector2i(floori(bp.x/32.),floori(bp.z/32.))
		for x in range(key.x-1,key.x+2):
			for z in range(key.y-1,key.y+2):
				for a in cells.get(Vector2i(x,z),[]):
					var ap:Vector3=a.top[0]
					if absf(bp.y-ap.y)>5.5 or ap.distance_squared_to(bp)>1024.:continue
					var line=(bp-ap)*FLAT
					var gap=(b.rim(ap)-a.rim(bp))*FLAT
					if gap.dot(line)<0. or gap.length_squared()<7. or gap.length_squared()>238.:continue
					var side=Vector3(line.z,0,-line.x)
					for drift in [0.,.34,-.34]:
						var shift=side*drift
						var start_p=_bank(a,a.rim(bp+shift))
						var end_p=_bank(b,b.rim(ap+shift))
						if not start_p.is_finite() or not end_p.is_finite():continue
						if start_p.z<end_p.z:
							var swap=start_p
							start_p=end_p
							end_p=swap
						var delta=(end_p-start_p)*FLAT
						var width=delta.length()
						if width<5.6 or width>15.4 or absf(end_p.y-start_p.y)>width*.27:continue
						var mid=start_p.lerp(end_p,.5)
						var leg=r._area(-mid.z)
						if mid.z>-7. or mid.z<-r.segment_z[-1]+7.:continue
						var offset=absf(r._trail(-mid.z)-mid.x)
						if minf(start_p.y,end_p.y)<r._camp_y[leg]-4.:continue
						var score=offset*.21+absf(width-10.)*.62+delta.z*.41-maxf(0.,end_p.y-start_p.y)
						var forward=delta/width
						pairs[leg].append({"a":start_p,"b":end_p,"mid":mid,"dir":forward,"side":Vector3(forward.z,0,-forward.x),
							"length":width,"leg":leg,"score":score,"stress":0.,"broken":0.,"idx":-1})
		if not cells.has(key):cells[key]=[]
		cells[key].append(b)
	var counts=[]
	for group in pairs:
		group.sort_custom(func(a,b):return a.score<b.score)
		var kept=0
		for d in group:
			if not _safe(r,d):continue
			_reserve(d)
			kept+=1
			if kept>=PER_LEG:break
		counts.append([kept,group.size()])
	stats.legs=counts
	stats.ms=(Time.get_ticks_usec()-start)/1000.
	r.set_meta("icepass",self)
	_restore(r,saved)

func _reserve(d):
	if d.idx<0:
		d.idx=spans.size()
		spans.append(d)
	for z in range(floori((d.b.z-HALF)/8.),floori((d.a.z+HALF)/8.)+1):
		if not _bins.has(z):_bins[z]=[]
		_bins[z].append(d)

# Trees register their trunk collisions in massif_world, after journey
# setup. Check all of them before either the first mesh or the first step.
# Preserve the original indices so a saved fracture cannot change spans.
func check_trees(r):
	if _trees_checked or r.forest.is_empty():return
	_trees_checked=true
	var kept=[]
	_bins.clear()
	for d in spans:
		var clear=true
		var n=ceili(d.length/.23)
		for i in n+1:
			var p=d.a.lerp(d.b,float(i)/n)
			for offset in [0.,-.58,.58,-1.,1.]:
				var q=p+d.side*offset
				if r.push_trees(q).distance_squared_to(q)>.000001:
					clear=false
					break
			if not clear:break
		if clear:
			kept.append(d)
			_reserve(d)
	stats.skipped=spans.size()-kept.size()
	spans=kept

func _bank(t,rim:Vector3)->Vector3:
	var q=rim.move_toward(t.top[0],1.)
	q.y=t.span(q).y+.17
	if q.y<-9000. or t.normal.y<.77:return Vector3.INF
	return q

func _safe(r,d)->bool:
	for s in spans:
		if ((s.mid-d.mid)*FLAT).length()<maxf(14.,(s.length+d.length)*.5+3.):return false
	for c in r.camps:
		if d.mid.distance_to(c.p)<d.length*.5+7.:return false
	for b in r.bridges:
		if Geometry3D.get_closest_point_to_segment(d.mid*FLAT,b.from*FLAT,b.to*FLAT).distance_to(d.mid*FLAT)<d.length*.5+3.:return false
	var n=ceili(d.length/.68)
	for i in n+1:
		var u=float(i)/n
		var p=d.a.lerp(d.b,u)
		if r.living!=null and r.living.occupied(p,HALF+.2):return false
		for offset in [0.,-.91,.91]:
			var q=p+d.side*offset
			var clearance=.214 if offset==0. else (.289 if u>=EDGE and u<=1.-EDGE else .56)
			if r.camera_blocked(q+Vector3.UP*clearance) or r.roof(q)<q.y+2.:
				var fail="exterior" if u<EDGE or u>1.-EDGE else "interior"
				stats[fail]=stats.get(fail,0)+1
				return false
			if u>=EDGE and u<=1.-EDGE:
				var drop=q.y-maxf(r.upper_floor(q),r.height_at(q.x,q.z))
				if drop<1.55:
					stats.drop=stats.get("drop",0)+1
					return false
	# A sharp lip can bisect a package while still clearing the courier.
	# Sample the much smaller package at the two catches and between them.
	var probe=ceili((d.length-.98)/.086)
	for i in probe+1:
		var u=lerpf(.49/d.length,1.-.49/d.length,float(i)/probe)
		var center=d.a.lerp(d.b,u)
		if r.camera_blocked(center+Vector3.UP*.167) or r.roof(center)<center.y+1.82:return false
	return true

func _under(q:Vector3):
	var key=floori(q.z/8.)
	if not _bins.has(key):return null
	for d in _bins[key]:
		var offset=q-d.a
		if absf(offset.dot(d.side))>HALF:continue
		var u=offset.dot(d.dir)/d.length
		if u<.0 or u>1.:continue
		if d.broken>0. and u>=EDGE and u<=1.-EDGE:continue
		return d
	return null

func height(q:Vector3)->float:
	var d=_under(q)
	if d==null:return NO_FLOOR
	var y=lerpf(d.a.y,d.b.y,(q-d.a).dot(d.dir)/d.length)
	return y if y<q.y+.55 else NO_FLOOR

# A delivery on the flume is still the very same thrown parcel. The normal
# pickup test, condition, recall price and save-on-leave settlement all apply.
func _restore(r,saved:Dictionary):
	if saved.get("ice_seed",-1)!=r.terrain_seed:return
	var rows=saved.get("ice",null)
	if not rows is Array:return
	for row in rows:
		if not row is Array or row.size()!=3:continue
		if not (row[0] is int or row[0] is float):continue
		var idx=int(row[0])
		if idx<0 or idx>=PER_LEG*4:continue
		if not (row[1] is float or row[1] is int) or not (row[2] is float or row[2] is int):continue
		if not is_finite(row[1]) or not is_finite(row[2]):continue
		for d in spans:
			if d.idx!=idx:continue
			d.stress=clampf(row[1],0.,1.)
			d.broken=clampf(row[2],0.,FREEZE)
			break

func snapshot(j)->Dictionary:
	var rows=[]
	for d in spans:
		if d.stress>0. or d.broken>0.:rows.append([d.idx,d.stress,d.broken])
	return {"ice_seed":j.r.terrain_seed,"ice":rows}

func catch_mail(j,c,next:Vector3,floor_y:float)->bool:
	if c.velocity.y>0.:return false
	var d=_under(next)
	if d==null:return false
	var u=(next-d.a).dot(d.dir)/d.length
	var y=lerpf(d.a.y,d.b.y,u)
	if floor_y>=y or next.y>y+c.RAD or c.point.y<y+c.RAD-.06:return false
	var target=Vector3(next.x,y+c.RAD,next.z)
	if j.r.camera_blocked(target):return false
	var forward=c.velocity.dot(d.dir)
	# Shallow throws run on the glazed groove. A toss sideways or straight
	# down lands normally rather than being auto-aimed to the upper side.
	if absf(forward)>3. and absf(c.velocity.dot(d.side))<absf(forward)*.85:
		var destination=1.-.49/d.length if forward>0. else .49/d.length
		slide={"span":d,"u":u,"to":destination,"speed":clampf(absf(forward)*.77,5.6,10.),
			"lateral":(next-d.a).dot(d.side),"serial":c.serial()+1}
	else:
		slide={"span":d,"u":u,"to":u,"serial":c.serial()+1}
	c._surface(j,j.dispatch,Vector3.UP,target,false)
	return true

func _glide(j,dt:float):
	if slide.is_empty():return
	var c=j.dispatch.cast
	if c.state!=c.LANDED or c.serial()!=slide.serial:
		slide.clear()
		return
	var d=slide.span
	var moving=slide.u!=slide.to
	if moving:
		slide.u=move_toward(slide.u,slide.to,slide.speed*dt/d.length)
		slide.lateral=move_toward(slide.lateral,0.,dt*4.7)
		var next=d.a.lerp(d.b,slide.u)+Vector3.UP*c.RAD+d.side*slide.lateral
		if j.r.camera_blocked(next):
			# A wide miss must stay on the accessible side of a stone tooth.
			slide.u=(c.point-d.a).dot(d.dir)/d.length
			slide.to=slide.u
		else:c.point=next
	if d.broken>0. and slide.u>=EDGE and slide.u<=1.-EDGE:
		c.state=c.FLYING
		c.elapsed=0.
		c.velocity=d.dir*(signf(slide.to-slide.u)*3.5)+Vector3.DOWN
		c._serial+=1
		slide.clear()
	elif slide.u==slide.to and (slide.u<EDGE or slide.u>1.-EDGE):
		slide.clear()

func tick(j,dt:float):
	check_trees(j.r)
	var p=j.me
	var load=_under(p.p) if p.on_bridge and p.ground>=0 and p.wall<0 else null
	for d in spans:
		if d.broken>0.:
			d.broken=maxf(0.,d.broken-dt)
			if d.broken==0.:
				# Do not re-form solid ice across a courier climbing out.
				var here=p.p-d.a
				var t=here.dot(d.dir)/d.length
				if absf(here.dot(d.side))<HALF+.36 and t>EDGE-.05 and t<1.-EDGE+.05 and absf(lerpf(d.a.y,d.b.y,t)-p.p.y)<1.8:
					d.broken=.25
				else:d.stress=0.
			continue
		var u=(p.p-d.a).dot(d.dir)/d.length if d==load else -1.
		if u<EDGE or u>1.-EDGE:
			d.stress=maxf(0.,d.stress-dt*.39)
			continue
		# Empty-handed crossings have ~50% spare time at walking speed.
		# The satchel uses the real carried mass, including the current kit.
		var weight=1.+minf(2.4,p.parcel_weight*.23)+minf(.34,maxf(0.,p.load_cost()-p.parcel_weight)*.02)
		var before=d.stress
		d.stress=minf(1.,before+dt*weight/(d.length*(1.-2.*EDGE)/3.))
		if before<.24 and d.stress>=.24:j.sound.emit("nf_fissure")
		if d.stress>=1.:
			d.broken=FREEZE
			j.sound.emit("nf_collapse")
	_glide(j,dt)

func after(_j,_dt):
	pass
