extends "res://drift_cache.gd"
## One aim gesture, up to three loose items and a separate letter.  The
## player, a wildling and the camp stove all compete for the same slot.
const Food=preload("res://item_routes.gd")
const Cold=[17,28,33,34,42,49]
const Hot=[6,32,43,45,54]
const Sweet=[1,7,19,21,30,37,40,51,52,55,56]
const Clean=[26,32,34,41,53]
const Cooked=Kitchen.COOKED
var scree=preload("res://scree_field.gd").new()
var letter=preload("res://drift_letter.gd").new()
var front=preload("res://wind_harvest.gd").new()
var fieldwork=preload("res://drift_contact.gd").new()
var _arc=PackedVector3Array()
var _eye=Vector3.INF
var _aim=Vector3.INF
var _updated=-1.
var _held=0
var _strength=1.
var follow_through=0.
var release_yaw=0.
var flying:bool:
	get:
		for s in slots:
			if s.body.item!=0 and not s.body.grounded and not s.body.wet and s.pan<0:return true
		return false

func visible()->bool:return aiming or not scree.warnings.is_empty() or not scree.stones.is_empty() or not slots.is_empty() or not flashes.is_empty() or not colour_zones.is_empty()

func ready(j,id:int)->bool:
	if not throwable(id) or j.dispatch==null or j.dispatch.bait!=self or j.aboard or not j.running or not room() or j.pending_piton or j.pending_gift:return false
	var p=j.me
	if id==2 and (line!=null or j.pending_piton or p.stam<=5.):return false
	return not j.cables.riding and not j.pending_gift and p.count(id)>0 and p.solo_footwork and p.ground>=0 and p.wall<0 and p.rope<0 and not p.sling.active and p.down<=0. and not p.lost and not p.did_finish and not p.carried_by and not p.passenger and not p.exhausted and p.state in ["run","idle"] and not j.dispatch.cast.aiming

func can_send(j,d)->bool:return d==j.dispatch and ready(j,item)

# Local launch control. Peers still receive the actual physical body, and
# touch throws use exactly the original full-power velocity by default.
func set_strength(amount:float):
	var level=clampf(amount,0.,1.) if is_finite(amount) else 1.
	if _strength==level:return
	_strength=level
	_held=-1 # also invalidate the cached trajectory when aiming stays still

func _launch(look:Vector3)->Vector3:
	var dir=(look*Flat).normalized()
	if not look.is_finite() or dir.length_squared()<.5:return Vector3.ZERO
	var pitch=clampf(.32+.83*asin(clampf(look.normalized().y,-1.,1.)),-.95,1.42)
	var speed=11.8 if item in [17,27,31,44,50,52,54,57] else 14.2
	if _strength<1.:
		pitch=lerpf(-.64,pitch,_strength)
		speed=lerpf(2.05,speed,_strength)
	return (dir*cos(pitch)+Up*sin(pitch))*speed

func arc(j,look:Vector3)->PackedVector3Array:
	var q=Cast.hand(j.me)
	if _held!=item or j.clock-_updated>=.061 or q!=_eye or _aim.distance_squared_to(look)>.000005:
		_held=item
		_updated=j.clock
		_eye=q
		_aim=look
		_arc=Body.preview(j,item,q,_launch(look))
	return _arc

func send(j,d,look:Vector3)->bool:
	if not aiming or not can_send(j,d):return false
	# A hand drop leaves a loose pin. Only a throw deploys its retriever.
	var tether=item==2 and _strength>0.
	var v=_launch(look)
	set_strength(1.)
	var q=Cast.hand(j.me)
	if v.is_zero_approx() or not Body.Field.clear(j.r,q+v.normalized()*.17):return false
	var prior=[j.book.slot,j.autosave,j.me.stam,_serial,_next]
	var s=release(j,item,q,v)
	if s==null:return false
	aiming=false
	_serial+=1
	j.me.add(item,-1)
	if tether:
		line=preload("res://drift_line.gd").new(s)
		j.me.stam-=5.
	if not j.persist():
		if tether:line=null
		slots.erase(s)
		j.me.add(item)
		j.book.slot=prior[0]
		j.autosave=prior[1]
		j.me.stam=prior[2]
		_serial=prior[3]
		_next=prior[4]
		return false
	release_yaw=atan2(-v.x,-v.z)
	follow_through=.38
	j.sound.emit("post_throw")
	j.refresh.emit()
	return true

func scoop(j,id:int)->bool:
	if not hands(j):return false
	var s=by_id(id)
	if s==null or not can_touch(j,s):return false
	return collect(j,s)

func collect(j,s)->bool:
	if s.body.item==0:return letter.collect(j,self,s)
	return _grant(j,s)

func _scent(s)->bool:
	var b=s.body
	# A drifting envelope cannot take a paw print until it beaches.
	if b.item==0:
		if letter.stamp or not b.grounded:return false
	elif not Food.is_food(b.item):return false
	if s.pinned or s.pan>=0 or b.lost or b.submerged or b.lava or b.velocity.length_squared()>14.44:return false
	if line!=null and line.hook==s.id:return false
	return b.grounded or b.floating

func foraging(j)->Array:
	var result=[]
	for s in slots:
		if not _scent(s):continue
		var b=s.body
		result.append({"id":s.id,"p":b.point,"item":b.item,"age":s.held,"v":b.velocity,"cooked":b.item in Cooked})
	return result

func claim(j,id:int,slot:int)->bool:
	if j.wildlings==null or j.dispatch==null or j.dispatch.bait!=self or not j.running or j.aboard:return false
	var s=by_id(id)
	if s==null or not _scent(s):return false
	var q=s.body.point
	for animal in j.wildlings.sites:
		if animal.slot!=slot or not animal.animal:continue
		if (animal.at+Up*.35).distance_squared_to(q)>.91*.91 or not unobstructed(j.r,animal.at+Up*.43,q+Up*.05):return false
		if s.body.item==0:return letter.pin(j,self,s)
		if not j.wildlings.available(animal,true):return false
		_remove(s)
		cue(j,"feast" if s.body.item in Cooked else "feed",q,"nest_fed")
		return true
	return false

static func settles(id:int,z:int)->bool:
	match z:
		1,9:return id in Cold
		2,8:return id in Clean
		3:return id in Hot
		4:return id in Sweet or id==29
		7:return id in [7,31,35,50,52]
	return false

func _probe(j,s)->bool:
	var field=j.wild
	if field==null:return false
	var b=s.body
	for h in field.hazards:
		if h.solved or h.phase==3 or not field._near(j.r,h,b.point,.09):continue
		var quiet=settles(b.item,h.kind)
		if not quiet and h.phase!=0:continue
		var t=j.clock
		if quiet:t-=field.DELAY[h.kind]+field.ACTIVE[h.kind]+.02
		s.probed=true
		if quiet:_remove(s)
		if j.get("crew")!=null:
			j.command("impact",{"trap":h.id,"serial":h.serial,"point":b.point,"item":b.item})
		else:j._broadcast(j.id,"wild_begin",{"trap":h.id,"serial":h.serial+1,"start":t,"lure":false})
		cue(j,"rest" if quiet else "trip",b.point,"stamp" if quiet else "click")
		_dirty=true
		return true
	return false

# A real fruit can land in an open, stationary basket. Reserve the bite
# before either a local forager or a second touch tries to claim it.
func _share(j,s,prev:Vector3)->bool:
	var d=j.dispatch
	if d.active_kind()!=d.NEST or not d.nest.hungry or d.integrity<=0. or d.cast.state!=d.cast.LANDED:return false
	if line!=null and line.hook in [0,s.id]:return false
	var x=s.body
	if x.item not in d.nest.FRUIT or x.lava or x.submerged:return false
	var beak=d.cast.point+Up*.132
	var q=Geometry3D.get_closest_point_to_segment(beak,prev,x.point)
	if q.distance_squared_to(beak)>.53*.53 or not unobstructed(j.r,q,beak):return false
	_remove(s)
	d.nest.on_item(j,d,x.item)
	cue(j,"feed",beak)
	_wait=0.
	return true

# Relay a stranded parcel around a lip. A heavy fruit can be recovered,
# a spring mushroom is actually spent on the high lob.
func _relay(j,s,old:Vector3)->bool:
	var d=j.dispatch
	var c=d.cast
	var x=s.body
	if c.state!=c.LANDED or x.item not in [8,17,38,44] or x.wet or s.get("relayed",false):return false
	if line!=null and s.id in [line.anchor,line.hook]:return false
	var speed=x.velocity.length()
	if speed<2.15 or x.point.distance_squared_to(c.point)>2.25:return false
	var q=Geometry3D.get_closest_point_to_segment(c.point,old,x.point)
	if q.distance_squared_to(c.point)>.44*.44 or (c.point-old).dot(x.velocity)<=0.:return false
	if not unobstructed(j.r,q+Up*.055,c.point+Up*.055):return false
	var spring=x.item==8
	var push=(x.velocity*Flat).normalized()
	var impulse=push*minf(speed*.63,7.4)+Up*(9.2 if spring else clampf(speed*.36,1.5,4.7))
	if not c.nudge(j,d,impulse):return false
	s.relayed=true
	_dirty=true
	if spring:
		_remove(s)
		cue(j,"mushroom",q,"spring",9)
		return true
	x.kick(Up*1.49-x.velocity*1.17)
	cue(j,"bump",q,"lid_tap",8)
	return false

func _advance(j,s,dt:float):
	var b=s.body
	if s.pan>=0 or s.pinned:return
	var q=b.point
	var was=b.hits
	b.tick(j,dt)
	if b.lost or b.age>EXPIRE:
		_remove(s)
		return
	if b.hits>was and was==0 and b.item>0 and j.r.zone==4 and j.relay!=null:
		j.relay.strike(j,b.contact,b.item,b.impact)
	if _share(j,s,q) or fieldwork.lid(j,self,s,q) or _relay(j,s,q):return
	if j.get("crew")!=null and j.crew.hands.contact(j,s,q):return
	front.brush(j,self,s,q)
	if b.grounded or b.hits>was:
		front.touch(j,self,s)
		if not s in slots:return
	if b.grounded or b.floating:s.held+=dt
	if b.hits>was:
		if was==0 or b.impact>3.:
			var kind={"bridge":"wood","tree":"wood","wall":"rock","roof":"rock","water":"wet","pad":"wood"}.get(b.surface,b.surface)
			if b.item==2:kind="metal"
			var sound="tap_"+kind if kind in ["sand","rock","wood","ice","wet","grass","metal"] else "post_drop"
			cue(j,b.surface,b.contact,"spring" if b.item==8 else sound)
		if b.item!=0 and not s.probed and _probe(j,s) and not slots.has(s):return

func tick(j,dt:float):
	if dt<=0. or j.aboard:return
	follow_through=maxf(0.,follow_through-dt)
	_advance_fx(dt)
	# A fruit can hit both the clip and the sheet it frees. Interleave
	# those two contacts at the body clock only near the occupied peg.
	var by_clip=false
	if dt>Body.STEP+1.e-7 and letter.mode==letter.HUNG and not slots.is_empty():
		var rack=letter.rack()
		if not rack.is_empty():
			var range_=Body.SPEED_LIMIT*dt+.61
			for s in slots:
				if s.pan<0 and not s.body.resting and s.body.point.distance_squared_to(rack.clip)<range_*range_:
					by_clip=true
					break
	if not slots.is_empty():
		# Free bodies have their own fixed clock. Interleave the small
		# overlapping set so a slow render frame cannot skip a collision.
		var n=1
		if by_clip or line!=null or slots.size()>1:
			for s in slots:
				if s.pan<0 and not s.pinned and not s.body.resting:
					n=clampi(ceili(dt*120.),1,30)
					break
		var h=dt/n
		for sub in n:
			for s in slots.duplicate():
				s.from=s.body.point
				if s in slots:_advance(j,s,h)
			if line!=null:line.tick(j,self,h)
			fieldwork.contacts(j,self,h)
			if by_clip:letter.tick(j,self,h)
	if not colour_zones.is_empty():fieldwork.patches(j,self,dt)
	front.tick(j,self,dt)
	if not by_clip:letter.tick(j,self,dt)
	scree.tick(j,self,dt)
	_checkpoint(j,dt)
