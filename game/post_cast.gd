extends RefCounted
## A single piece of mail can leave the courier's hands. It never becomes
## inventory or a new world pickup. Only Dispatch can sign for it.
const Kit=preload("res://post_kit.gd")
const Basin=preload("res://basin.gd")
const Sites=preload("res://risk_site.gd")
const Foot=preload("res://tide_foot.gd")
const PLAN=1
const ICE=2
const CHIME=3
const NEST=4
const EGG_LOB=10.3
const UP=Vector3.UP
const XZ=Vector3(1,0,1)
const RAD=.215
const RANGE=19.
const GRAVITY=18.
const SPEED=[0.,16.1,13.8,15.,14.7]
const DRIFT=[0.,1.18,.14,.43,.62]
enum { HELD, FLYING, LANDED, RETURNING }
var state=HELD
var aiming=false
var point=Vector3.ZERO
var velocity=Vector3.ZERO
var spin=0.
var bearing=0.
var elapsed=0.
var age=0.
var separated=false
var release_left=0.
var catch_left=0.
var return_from=Vector3.ZERO
var returning_for=.0
var _return_lift=2.05
var with_gull=false
var _impact_delay=0.
var _shade_clock=0.
var _shelter=-1
var _hot=false
var _bridge=false
var _pad=false
var _serial=0

func away()->bool:return state!=HELD
func serial()->int:return _serial
func price(j)->int:
	return 4 if has_friend(j) else 12

func has_friend(j)->bool:
	return j.pouch.live and j.pouch.carrier==j.id and "gull" in j.pouch.slots

func clear():
	aiming=false
	state=HELD
	_serial+=1
	velocity=Vector3.ZERO
	point=Vector3.ZERO
	spin=0.
	elapsed=0.
	age=0.
	release_left=0.
	catch_left=0.
	_impact_delay=0.
	_shade_clock=0.
	_bridge=false
	_pad=false
	separated=false
	with_gull=false

func can_send(j,d)->bool:
	if away() or d.active_kind()==0 or d.integrity<1. or not j.running or j.aboard:return false
	var p=j.me
	return p.solo_footwork and p.down<=0 and not p.lost and not p.did_finish and not p.carried_by and not p.passenger and p.ground>=0 and p.rope<0 and p.wall<0 and not j.cables.riding and not p.sling.active and not p.exhausted and p.slip_timer<=.01 and p.state in ["run","idle"] and d.origin==int(p.cp/j.r.length)

static func hand(p)->Vector3:
	return p.p+UP*1.16

static func impulse(aim:Vector3,kind:int)->Vector3:
	var forward=(aim*XZ).normalized()
	if not aim.is_finite() or forward.length_squared()<.5:return Vector3.ZERO
	var pitch=clampf(.44+.76*asin(clampf(aim.normalized().y,-1.,1.)),-.45,1.465)
	return (forward*cos(pitch)+UP*sin(pitch))*SPEED[kind]

const Field=preload("res://kinetic_field.gd")
static func force(j,d,clock:float,at:Vector3=Vector3.INF)->Vector3:
	var wind=Field.breeze(j.r,clock,Field.climate(j.r,clock))
	if wind!=0. and at.is_finite():wind=preload("res://lee_air.gd").flow(j.r,at,wind)
	return Vector3(wind*DRIFT[d.active_kind()]*Kit.wind(d._kit),-GRAVITY,0.)

# A short visible arc. Stop at the first solid contact. No landing marker,
# future terrain check, automatic target choice or suggested direction.
static func throw_velocity(d,aim:Vector3)->Vector3:
	var kind=d.active_kind()
	var shot=impulse(aim,kind)
	if kind==NEST and not d.nest.live():shot*=EGG_LOB/SPEED[NEST]
	return shot

func arc(j,d,aim:Vector3)->PackedVector3Array:
	var pts=PackedVector3Array()
	var v=throw_velocity(d,aim)
	var q=hand(j.me)
	if v.is_zero_approx() or j.r.camera_blocked(q):return pts
	for k in 40:
		v+=force(j,d,j.clock+(k+1)/60.,q)/60.
		var next=q+v/60.
		if j.r.camera_blocked((q+next)*.5) or j.r.camera_blocked(next):break
		q=next
		if k%5==4:pts.append(q)
	return pts

func send(j,d,aim:Vector3)->bool:
	if not can_send(j,d) or not aim.is_finite():return false
	var launch=throw_velocity(d,aim)
	if launch.is_zero_approx():return false
	var at=hand(j.me)
	if j.r.camera_blocked(at) or j.r.camera_blocked(at+launch.normalized()*.13):return false
	clear()
	state=FLYING
	point=at
	velocity=launch
	bearing=atan2(-aim.x,-aim.z)
	release_left=.43
	d.refresh(j)
	j.sound.emit("post_throw")
	j.persist()
	return true

func _floor(r,q:Vector3)->float:
	return maxf(r.height_at(q.x,q.z),r.upper_floor(q))

func _can_catch(j)->bool:
	var at=hand(j.me)
	var delta=point-at
	if (delta*XZ).length_squared()>1.48*1.48 or delta.y< -1.66 or delta.y>1.06:return false
	# A thin partition, a low overhang and the far side of a ledge all
	# matter even when the shortcut in straight-line distance is tiny.
	var n=maxi(1,ceili(delta.length()/.095))
	for k in range(1,n):
		if j.r.camera_blocked(at.lerp(point,float(k)/n)):return false
	return true

func _catch(j,d,show:bool):
	clear()
	d.refresh(j)
	if show:
		catch_left=.58 if j.me.ground>=0 and j.me.wall<0 and j.me.rope<0 else 0.
		j.sound.emit("post_catch")
		j.persist()

func _lift(r,goal:Vector3)->float:
	# Clear a protruding lip. Under a roof the bird only has room for a
	# shallow arc. An occluded middle section stays out of the camera.
	var rise=1.32
	var limit=5.
	var count=clampi(ceili(return_from.distance_to(goal)/.34),5,64)
	for k in range(1,count):
		var t=float(k)/count
		var q=return_from.lerp(goal,smoothstep(.14,1.,t))
		var h=sin(PI*t)
		rise=maxf(rise,(r.height_at(q.x,q.z)+RAD+.16-q.y)/h)
		var roof=r.roof(q)
		if roof>q.y+.55:limit=minf(limit,(roof-.55-q.y)/h)
	return clampf(minf(limit,rise),.17,5.)

# A recall is a paid rescue even when the mail is wrapped. Paid once at
# departure. Loading a checkpoint never leaves an item on a previous cliff.
func recall(j,d)->bool:
	if j.me.rope==0:return false
	if state!=FLYING and state!=LANDED:return false
	with_gull=has_friend(j)
	d._damage(j,price(j))
	state=RETURNING
	_serial+=1
	return_from=point
	_return_lift=_lift(j.r,hand(j.me))
	returning_for=clampf(.66+point.distance_to(hand(j.me))*.067,.88,1.95)
	elapsed=0.
	velocity=Vector3.ZERO
	release_left=0.
	spin=0.
	j.sound.emit("post_call")
	j.persist()
	return true

func settle_account(j,d):
	if not away():return
	if state!=RETURNING and not _can_catch(j):d._damage(j,price(j))
	_catch(j,d,false)

func pending(j)->int:
	return price(j) if state==LANDED or state==FLYING else 0

func _hit(j,d,speed:float):
	if _impact_delay>0.:return
	_impact_delay=.35
	var fragile=d.active_kind()==CHIME
	var damage=clampf((speed-(7.3 if fragile else 14.))*(3.25 if fragile else 1.2),0.,30.)
	if damage>0.:d._wear(j,damage)
	if speed>2.4:j.sound.emit("post_chime" if fragile else "post_drop")

func nudge(j,d,impulse:Vector3)->bool:
	if state!=LANDED or d.active_kind()==0 or d.active_kind()==NEST or d.integrity<=0.:return false
	if d.bait.line!=null and d.bait.line.hook==0:return false
	if j.r.camera_blocked(point+UP*.12):return false
	# Ice boxes are dense, paper rolls travel farther. Fragile loads
	# still use the normal impact and fall rules, including wax seals.
	var mass=[1.,.95,1.52,1.17,1.]
	velocity=(impulse/sqrt(mass[d.active_kind()])).limit_length(12.)
	state=FLYING
	elapsed=0.
	_serial+=1
	_pad=false
	_bridge=false
	_shade_clock=0.
	return true

# A snag is a force on the existing parcel. It remains a loose parcel until
# the same physical catch/return checks used by a regular throw succeed.
func tow(tip:Vector3,hand_pos:Vector3,dt:float):
	if state==LANDED:
		state=FLYING
		_serial+=1
		elapsed=0.
		_bridge=false
		_pad=false
		_shade_clock=0.
		# Lift the cloth off its support before pulling sideways. The hook
		# solves more often than the parcel on slow render frames.
		velocity=UP*2.10
	var delta=tip.lerp(hand_pos,.24)-point
	var speed=minf(11.3,delta.length()*9.+.84)
	var goal=delta.normalized()*speed+UP*(2.1 if delta.length_squared()>.75 else .46)
	velocity=velocity.move_toward(goal,97.*dt)

func _surface(j,d,n:Vector3,q:Vector3,deck:bool):
	var hit=maxf(0.,-velocity.dot(n))
	_hit(j,d,hit*.34 if _pad else hit)
	var tangent=velocity.slide(n)
	point=q
	if n.y>=.715:
		# The soft mailbag folds on contact. It must be resting on an
		# actual exposed face, never fixed to the middle of a cliff.
		velocity=Vector3.ZERO
		spin=0.
		_bridge=deck
		state=LANDED
		_serial+=1
		_shade_clock=0.
	else:
		velocity=tangent*.89+n*minf(1.55,hit*.24)

func _solid_bridge(r,q:Vector3)->float:
	var b=r.bridge_here(q,r.row_of(q.z))
	if b==null:return -10000.
	return r.bridge_point(b,(q.x-b.from.x)/(b.to.x-b.from.x)).y

func _supported(r)->bool:
	if absf(_solid_bridge(r,point)-point.y+RAD)<.095:return true
	if r.has_meta("icepass"):return false
	return absf(r.letter_floor(point)-point.y+RAD)<.095

func _advance(j,d,dt:float):
	var r=j.r
	velocity+=force(j,d,j.clock,point)*dt
	velocity.y=maxf(velocity.y,-30.)
	var steps=maxi(1,ceili(velocity.length()*dt/.085))
	var h=dt/steps
	for k in steps:
		var next=point+velocity*h
		var floor_y=_floor(r,next)
		var deck=false
		if r.has_meta("icepass") and r.get_meta("icepass").catch_mail(j,self,next,floor_y):return
		if not r.bridges.is_empty() or r.has_meta("windpost") or r.has_meta("rainway"):
			var y=r.bridge_y(next,r.row_of(next.z)) if not r.has_meta("icepass") else _solid_bridge(r,next)
			if y>floor_y and point.y>=y+RAD-.06 and velocity.y<=0.:
				floor_y=y
				deck=true
		# A floating anchor already catches the courier. Its fabric can
		# also break a parcel's fall until the actual pad is hauled in.
		var pad=r.aid_pad
		var on_net=pad.is_finite() and pad.y>floor_y and velocity.y<=0. and point.y>=pad.y+RAD-.001 and Foot.over_pad(pad,next)
		if on_net:floor_y=pad.y
		if next.y<=floor_y+RAD and floor_y<=point.y+.015:
			var top=Vector3(next.x,floor_y+RAD,next.z)
			if not r.camera_blocked(top):
				_pad=on_net
				var n=UP if deck or on_net else r.footing(top)
				_surface(j,d,n,top,deck and not on_net)
				return
		if r.camera_blocked(next) or next.y<floor_y+RAD:
			# Resolve side and underside independently and stay on the
			# incident side. A failed throw should fall back, not tunnel.
			var horizontal=Vector3(next.x,point.y,next.z)
			if r.camera_blocked(horizontal) or horizontal.y<_floor(r,horizontal)+RAD:
				_hit(j,d,(velocity*XZ).length())
				velocity.x*=-.29
				velocity.z*=-.29
				velocity.y=minf(velocity.y,1.25)
			else:
				_hit(j,d,absf(velocity.y))
				velocity.y=-absf(velocity.y)*.23
			return
		point=next
	spin+=dt*(5.1 if d.active_kind()==PLAN else 3.6)

func _exposure(j,d,dt:float):
	var r=j.r
	var kind=d.active_kind()
	_shade_clock-=dt
	if _shade_clock<=0.:
		_shade_clock=.18 if state==LANDED else .075
		_shelter=r.shelter_at(point) if r.voyage_live else r.classic_shelter(point)
		_shelter=preload("res://reply_field.gd").cover_at(point,r,_shelter)
		_hot=false
		if state==LANDED and r.has_meta("risk_sites") and absf(point.y-RAD-r.height_at(point.x,point.z))<.21:
			for s in r.get_meta("risk_sites"):
				if s.kind==Sites.HEAT and absf(point.z-s.p.z)<=Sites.RADIUS and absf(point.x-s.p.x)<=Sites.RADIUS and Geometry2D.is_point_in_polygon(Vector2(point.x,point.z),s.bank):
					_hot=true
					break
	var flood=r.sea_level(j.clock) if r.shore() else -10000.
	var lava=false
	if r.crossings!=null:
		var spot=r.crossings.spot(r,point)
		if spot!=null:
			flood=Basin.water_level(spot,j.clock)
			lava=spot.basin_kind==9
	if point.y<flood+.07:
		d._wear(j,24. if lava or kind==PLAN else 5.)
		recall(j,d)
		return
	var cover=_shelter>=0 and _shelter!=7
	if not cover and state==LANDED and j.wildlings!=null:cover=j.wildlings.shelters(j,point)
	if kind==PLAN and not cover and r.weather in [2,9]:
		var dry=state==LANDED and d.bait.fieldwork.near(d.bait,j,"powder",point)
		d._wear(j,(.17 if dry else .77)*dt)
	if kind==ICE:
		var shaded=cover or (r.weather==6 and _shelter==7)
		var melt=0. if shaded or r.weather==5 else (.88 if r.weather in [6,8] else .15)
		if lava:melt+=maxf(0.,2.55-(point.y-flood))*1.9
		if _hot:melt+=2.8
		if state==LANDED and not d.bait.colour_zones.is_empty():
			if d.bait.fieldwork.near(d.bait,j,"hearth",point):melt+=.72
			if d.bait.fieldwork.near(d.bait,j,"dew",point):melt*=.21
		d._wear(j,melt*dt)

func tick(j,d,dt:float):
	release_left=maxf(0.,release_left-dt)
	catch_left=maxf(0.,catch_left-dt)
	if not away():return
	var p=j.me
	if p.down>0 or p.lost or p.did_finish or j.cables.riding:
		settle_account(j,d)
		return
	elapsed+=dt
	age+=dt
	_impact_delay=maxf(0.,_impact_delay-dt)
	if state==RETURNING:
		var f=minf(1.,elapsed/returning_for)
		point=return_from.lerp(hand(p),smoothstep(.14,1.,f))+UP*(_return_lift*sin(PI*f))
		if f>=1.:_catch(j,d,true)
		return
	if state==FLYING:
		_advance(j,d,dt)
	elif (_bridge and not _supported(j.r)) or (_pad and not Foot.on_pad(j.r,point-UP*RAD)):
		_bridge=false
		_pad=false
		elapsed=0.
		state=FLYING
		_serial+=1
	if point.distance_squared_to(hand(p))>1.85*1.85:separated=true
	var free_hands=p.wall<0 and p.rope<0 and not p.sling.active and p.ground>=0
	if free_hands and (age>=.46 or (separated and state==LANDED)) and _can_catch(j):
		_catch(j,d,true)
		return
	if point.distance_squared_to(p.p)>RANGE*RANGE or point.y<j.fog or (state==FLYING and elapsed>4.):
		recall(j,d)
		return
	_exposure(j,d,dt)
