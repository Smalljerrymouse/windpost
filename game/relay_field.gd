extends RefCounted
## A local dispatch rack always has a real near lip and a real far lip.
## Mechanisms are reversible. No CP, paid item, package or trophy is issued
## by stepping on them. Only a signed receipt survives a change of chart.
const Layout=preload("res://relay_layout.gd")
const Cast=preload("res://post_cast.gd")
const H=Vector3(1.,0.,1.)
const U=Vector3.UP
const VOID=-10000.
const MOVERS=[1,3,6]
var routes=[]
var near=[]
var time=0.
var next_note=0.
var zone=-1

func setup(j,_saved:Dictionary):
	zone=j.r.zone
	routes=Layout.new().plan(j)
	j.r.set_meta("windpost",self)
	time=j.clock
	for s in routes:
		# On the peak the sender provides the power, including to an empty bag.
		if s.gift:s.until=INF
		_position(s,j.r)
		_update(s)
	_index(j)

func snapshot(_j)->Dictionary:
	# A resume returns to camp. Do not restore moving decks, stale weight,
	# or a thrown parcel. Their positions follow the restored region clock.
	return {}

static func near_end(q:Vector3,point:Vector3,radius:float)->bool:
	var d=q-point
	return absf(d.y)<.73 and d.x*d.x+d.z*d.z<=radius*radius

func _index(j):
	near.clear()
	var q=j.me.p
	var box=j.dispatch.cast
	for s in routes:
		if absf(q.z-s.a.z)<41. and absf(q.x-s.a.x)<41. or box.away() and box.point.distance_squared_to(s.a)<625.:
			near.append(s)

func _position(s,r):
	if s.kind==1:
		# The counterweight is latched by a landed bag. Jump aboard to
		# release it. It waits at the upper stop and returns under gravity.
		var f=time-s.start
		s.u=smoothstep(.45,3.68,f)-smoothstep(6.5,9.85,f)
	elif s.kind in [3,6,7]:
		var f=fposmod(time/(13.6 if s.kind==3 else 10.8)+s.phase,1.)
		if s.kind==6:
			# The two ends dwell as the swell turns. Ballast trims the hull.
			f=fposmod(f+r.sea_level(time)*.018,1.)
		s.u=smoothstep(.13,.50,f)-smoothstep(.63,1.,f)
	else:return
	s.pos=Layout.path(s.a,s.b,s.u,s.arch)
	if s.kind==7:s.pos.y=maxf(r.upper_floor(s.pos+U*.31),r.height_at(s.pos.x,s.pos.z))+.01

func _update(s):
	s.mask=0
	var live=s.until>time
	s.light=clampf((s.until-time)*1.3,.0,1.)
	match s.kind:
		0,4:
			# Planks unroll from the near drum. A lamplighter's path on
			# the last ridge is permanent after a good night delivery.
			s.u=1. if s.gift else (smoothstep(.0,1.65,time-s.start)*s.light)
		8:
			# Each planted foot wakes the next cap. A missed beat loses the
			# chain, but a parcel in the cup can restart it from either side.
			for k in s.pads.size():
				if live and (s.gift or absi(k-s.chain)<=1):s.mask|=1<<k
		9:
			for k in s.pads.size():
				var rank=k if s.stride>0 else s.pads.size()-1-k
				if live and time-s.start>.29*(rank+1) and s.until-time>.31*rank:s.mask|=1<<k

static func on_board(s,q:Vector3,offset:float)->bool:
	if absf(q.y-s.pos.y-offset)>.105:return false
	return ((q-s.pos)*H).length_squared()<=width(s)*width(s)

func _ride(j,s,carrier:bool):
	var p=j.me
	var cast=j.dispatch.cast
	var old:Vector3=s.pos
	var player=carrier and p.on_bridge and on_board(s,p.p,0.)
	var freight=cast.state==Cast.LANDED and cast._bridge and on_board(s,cast.point,Cast.RAD)
	if s.kind==1 and player and s.until>time and time-s.start>10.:
		s.start=time
		_sound(j,"stamp")
	_position(s,j.r)
	var delta:Vector3=s.pos-old
	if delta.length_squared()>.71:return
	# Move the rider before Pilot resolves their walking and jumping.
	if player:
		var q=p.p+delta
		if not j.r.camera_blocked(q+U*.55) and j.r.roof(q)>q.y+1.63:
			p.p=q
			p.fall_from=q.y
	if freight and not j.r.camera_blocked(cast.point+delta):cast.point+=delta

func _sound(j,note):
	if time>=next_note:
		next_note=time+.32
		j.sound.emit(note)

static func _touch(r,q:Vector3,lip:Vector3,radius:float)->bool:
	if not near_end(q,lip,radius):return false
	# Both need the same clear side of the lip, including through an arch.
	for t in [.24,.5,.76]:
		if r.camera_blocked(q.lerp(lip,t)+U*.43):return false
	return true

func tick(j,_dt:float):
	time=j.clock
	var p=j.me
	var d=j.dispatch
	var cast=d.cast
	var carrier=not (p.lost or p.down>0 or p.carried_by or p.did_finish or j.cables.riding) and p.wall<0 and p.rope<0 and p.ground>=0
	var kind=d.active_kind() if d.integrity>0. else 0
	var parked=kind>0 and cast.state==Cast.LANDED
	var hand=kind>0 and not cast.away()
	_index(j)
	for s in near:
		var back=s.kind in [8,9] and p.p.distance_squared_to(s.b)<p.p.distance_squared_to(s.a)
		var near_pad=carrier and hand and d.origin==s.step and _touch(j.r,p.p,s.b if back else s.a,1.04)
		var posted=parked and d.origin==s.step and (_touch(j.r,cast.point,s.a,1.19) or (s.kind in [1,8,9] and _touch(j.r,cast.point,s.b,1.19)))
		var on_foot=near_pad and hand
		var awake=false
		var seconds=7.
		match s.kind:
			0:
				awake=posted or on_foot and kind==d.PLAN
				seconds=8.8 if kind==d.PLAN else 5.75
			1:
				awake=posted
				seconds=8. if kind==d.ICE else 5.
			6:
				awake=posted or on_foot or (carrier and d.origin==s.step and on_board(s,p.p,0.) and hand)
				seconds=4.
			7:
				awake=posted or on_foot and kind==d.ICE
				seconds=9.5
			8:
				awake=posted or on_foot
				seconds=3.5 if posted else 2.2
			9:
				awake=posted or on_foot and kind==d.ICE
				seconds=8.8 if kind==d.ICE else 4.3
			10:
				awake=posted or on_foot and kind==d.CHIME
				seconds=6.5 if kind==d.CHIME else 3.15
		if not s.gift and awake:
			if s.until<=time or (s.kind==8 and near_pad and ((s.stride>0 and back and s.chain==s.pads.size()-1) or (s.stride<0 and not back and s.chain==0))):
				if s.kind!=1:s.start=time
				s.stride=-1 if back else 1
				s.chain=s.pads.size() if back else -1
				_sound(j,"nf_quench" if s.kind==9 else ("spring" if s.kind==8 else "post_chime"))
			s.until=time+seconds
		s.held=posted
		if s.kind in MOVERS:_ride(j,s,carrier)
		elif s.kind==7:_position(s,j.r)
		_update(s)

func after(j,_dt:float):
	var p=j.me
	if p.ground<0 or not p.on_bridge or p.wall>=0 or p.down>0. or p.lost:return
	for s in near:
		if s.kind!=8 or s.gift:continue
		for i in s.pads.size():
			if s.mask&(1<<i) and near_end(p.p,s.pads[i],.85) and s.stride*(i-s.chain)>0:
				s.chain=i
				s.until=time+2.28
				_sound(j,"spring")
				_update(s)

func shade_at(q:Vector3)->bool:
	for s in near:
		if s.kind!=7:continue
		var offset:Vector3=q-s.pos
		if absf(offset.y)<2.2 and (offset*H).length_squared()<pow(1.77+1.48*s.light,2.):return true
	return false

static func width(s)->float:
	return 1.2+(.62*s.light if s.kind==6 else 0.)

static func pad_size(s)->float:
	return .84 if s.kind==8 else .91

static func surface(s,q:Vector3)->float:
	if s.kind in MOVERS:
		if ((q-s.pos)*H).length_squared()<=width(s)*width(s):return s.pos.y
	elif s.kind in [0,4] and s.u>.005:
		var u=(q-s.a).dot(s.dir)/s.span
		if u<0. or u>s.u or absf((q-s.a).dot(s.dir.cross(U)))>.87:return VOID
		return Layout.path(s.a,s.b,u,s.arch).y
	elif s.kind in [8,9] and s.mask:
		for k in s.pads.size():
			if s.mask&(1<<k) and ((q-s.pads[k])*H).length_squared()<=pad_size(s)*pad_size(s):return s.pads[k].y
	return VOID

func floor_at(q:Vector3)->float:
	var floor_y=VOID
	for s in near:
		if absf(q.z-s.a.z)>18. or absf(q.x-s.a.x)>18.:continue
		var h=surface(s,q)
		if h<=q.y+.24:floor_y=maxf(h,floor_y)
	return floor_y

# A charged pair of vanes adds an along-wind component only while the
# player holds glide. Let go to drop, or steer sideways to leave the lane.
func slipstream(p,held:bool)->Vector3:
	if not held or p.ground>=0 or p.wall>=0 or p.rope>=0 or p.stam<1. or p.exhausted:return Vector3.ZERO
	for s in near:
		if s.kind!=10 or time>=s.until or p.v.y< -10.:continue
		var u=(p.p-s.a).dot(s.dir)/s.span
		if u<-.115 or u>.98 or absf((p.p-s.a).dot(s.dir.cross(U)))>1.66:continue
		var h=Layout.path(s.a,s.b,u,s.arch).y
		if p.p.y<h-1.28 or p.p.y>h+3.:continue
		var vy=clampf(8.4*(s.b.y-s.a.y)/s.span+(h+1.4-p.p.y)*4.,.25,6.)
		return s.dir*8.4+U*vy
	return Vector3.ZERO

func clear_trunks(j):
	# The world registers physical tree trunks after station placement.
	# Discard occupied spans once, before first input, independent of LOD.
	var clear=[]
	var r=j.r
	for s in routes:
		var valid=true
		var n=ceili(s.span/.42)
		for i in range(n+1):
			var q=Layout.path(s.a,s.b,float(i)/n,s.arch)
			if s.kind==7:q.y=maxf(r.upper_floor(q+U*.31),r.height_at(q.x,q.z))
			for offset in [-.41,0.,.41]:
				var sample_=q+U.cross(s.dir)*offset
				if r.push_trees(sample_)!=sample_:
					valid=false
					break
			if not valid:break
		if valid:clear.append(s)
	routes=clear
	_index(j)
