extends RefCounted
## 夜灯天阶 · 回声邮路.  Simulation listens to actual game events, never
## playback, camera, visibility, volume or the route planner. No new buttons.
const Cast=preload("res://post_cast.gd")
const CHIME=3
const U=Vector3.UP
const ALERT=3.55
const SWOOP=2.85
const RADIUS=4.65
const RING_GAP=4.6
var noise=0.
var clarity=0.
var gleam=0.
var beacon=Vector3.ZERO
var flash=0.
var ripple_at=-10.
var ripple_from=Vector3.ZERO
var ripple_size=0.
var swoop_at=-10.
var swoop_to=Vector3.ZERO
var swoop_from=Vector3.ZERO
var owl_pos=Vector3.ZERO
var retreat_at=-10.
var retreat_from=Vector3.ZERO
var snuffed_at=-10.
var diverted=false
var hunting=false
var _last_sound=-10.
var _hush_until=-10.
var _spent_until=-10.
var _step=0.
var _event=0.
var _cast_ref:WeakRef
var _impact=Vector3.INF
var _landed=-1
var _next_chime=INF
var _pulses=[]
var _home=0.

func setup(j,saved:Dictionary):
	# A plain callable is automatically disconnected on release. No parent
	# reference is stored; repeated stage switches cannot retain this field.
	_cast_ref=weakref(j.dispatch.cast)
	j.sound.connect(_listen)
	if saved.get("key")!=j.r.terrain_seed or saved.get("camp")!=j.me.cp:return
	noise=_value(saved.get("noise"),ALERT)
	_hush_until=j.clock+_value(saved.get("hush"),4.)
	_spent_until=j.clock+_value(saved.get("rest"),8.)
	# Save only real activated flowers; parcels, sound origins and pursuing
	# birds never follow a player who resumes in the safety of a camp.
	var remaining=saved.get("orchids")
	if remaining is Dictionary:
		for s in j.r.living.sites:
			var time=_value(remaining.get(s.seed),13.)
			if time>0.:s.pulse=j.clock+time

static func _value(v,limit:float)->float:
	return clampf(v,0.,limit) if (v is float or v is int) and is_finite(float(v)) else 0.

func snapshot(j)->Dictionary:
	var remaining={}
	for s in j.r.living.sites:
		if s.pulse>j.clock:remaining[s.seed]=s.pulse-j.clock
	return {"key":j.r.terrain_seed,"camp":j.me.cp,"noise":noise,
		"hush":maxf(0.,_hush_until-j.clock),"rest":maxf(0.,_spent_until-j.clock),"orchids":remaining}

func _listen(key:String):
	# Every input in a single physics tick counts once. A whistle also
	# emits a ping. A tossed package is counted separately at actual impact.
	match key:
		"ping","signal","shell_low","shell_up":_event=maxf(_event,1.42)
		"land","post_call","spring","crack":_event=maxf(_event,.81)
		"jump","vault":_event=maxf(_event,.45)
		"grip","rope":_event=maxf(_event,.31)
		"post_chime","post_drop":
			# PostCast._hit also fires on a real ricochet without landing.
			# Ignore replies, flower sounds and the unattended bell.
			var c=_cast_ref.get_ref()
			if c!=null and c.state==Cast.FLYING:_impact=c.point

func _awake(j)->bool:
	var p=j.me
	return p.down<=0. and not p.lost and not p.did_finish and not p.carried_by and not j.cables.riding

func _adjacent(r,src:Vector3,dst:Vector3)->bool:
	# Sound can pass a small lip, but not a solid ridge. Called on impulses
	# only and never on the full landscape.
	var count=clampi(ceili(src.distance_to(dst)/1.15),2,22)
	for i in range(1,count):
		var f=float(i)/count
		if r.camera_blocked(src.lerp(dst,f)+U*(.94*4.*f*(1.-f))):return false
	return true

func _ignite(j,origin:Vector3,reach:float,life:float,bell:bool):
	var t=j.clock
	var sites=j.r.living.sites
	for s in sites:
		var dist=origin.distance_to(s.p)
		if dist>reach or not _adjacent(j.r,origin,s.p+U*.63):continue
		s.pulse=maxf(s.pulse,t+life)
		# Only a clear bell can carry an echo across a paired crevice.
		if bell and s.peer>=0:
			var peer=sites[s.peer]
			peer.pulse=maxf(peer.pulse,t+life*.81)

func _sound(j,q:Vector3,power:float,parcel:bool,bell:bool):
	var t=j.clock
	_last_sound=t
	var reach=(24. if bell else 17.) if parcel else lerpf(4.,18.,minf(1.,power/1.42))
	var life=(11.5 if bell else 6.1) if parcel else 2.35+power*2.
	if t>=_hush_until or parcel:
		_ignite(j,q,reach,life,bell)
		# Keep a short history so a faint footfall never replaces the
		# brighter remote pool, and glass can act as a detached beacon.
		if _pulses.size()==8:_pulses.pop_front()
		_pulses.append([q,t,life if parcel else 1.43+power,1. if parcel else minf(.78,.51*power),parcel])
		ripple_from=q
		ripple_at=t
		ripple_size=3.45 if bell else (2.25 if parcel else minf(2.,power*2.))
	if _home>.9 and not parcel:return
	noise=minf(ALERT,noise+power)
	if hunting:
		# Lock onto the last package, not the courier who throws it.
		if parcel and not diverted and q.distance_to(j.me.p)>RADIUS:
			diverted=true
			swoop_from=owl_pos
			swoop_at=t
			swoop_to=q
		return
	if t<_spent_until or noise<ALERT:return
	diverted=parcel and q.distance_to(j.me.p)>RADIUS
	hunting=true
	swoop_at=t
	swoop_to=q
	swoop_from=_roost(j,q)
	owl_pos=swoop_from
	j.sound.emit("chirp")

# Loose impacts have their own world position and do not count as chimes.
# A heavy head or coconut can lure the owl; small snacks only wake orchids.
func strike(j,q:Vector3,id:int,speed:float):
	if not _awake(j) or speed<2.7 or q.distance_squared_to(j.me.p)>30.*30.:return
	var loud=id in [2,17,27,44,50,52,54,57]
	var power=clampf(speed*(.124 if loud else .042),.16,1.35)
	_sound(j,q,power,loud,false)

func _roost(j,q:Vector3)->Vector3:
	# Pick an open side of the actual ledge. The arc is clipped again at
	# render time if a remote throw takes the owl around a corner.
	var initial=Vector3.FORWARD.rotated(U,j.clock)
	for i in 8:
		var start=q+initial.rotated(U,TAU*i/8.)*3.45+U*3.3
		if j.r.camera_blocked(start):continue
		if _adjacent(j.r,q,start):return start
	return q+U*1.67

func _flee(j):
	hunting=false
	retreat_from=owl_pos
	retreat_at=j.clock
	_spent_until=j.clock+7.
	noise=0.

func _hunt(j):
	var t=j.clock
	if not hunting:
		if t-retreat_at<.88:owl_pos=retreat_from+U*(3.2*(t-retreat_at))
		return
	var remain=clampf((t-swoop_at)/SWOOP,0.,1.)
	var u=smoothstep(.16,1.,remain)
	owl_pos=swoop_from.lerp(swoop_to+U*.49,u)+U*(.75*sin(PI*u)+.083*sin(t*8.4))
	# Resting quietly on real footing makes the owl pass by. A remote
	# decoy keeps its attention even if the player has already moved.
	if not diverted and j.me.quiet_stance>=.55 and t-_last_sound>=1.07:
		_flee(j)
		return
	if remain<1.:return
	for s in j.r.living.sites:
		if s.p.distance_to(swoop_to)<RADIUS:s.pulse=0.
	for i in range(_pulses.size()-1,-1,-1):
		if _pulses[i][0].distance_to(swoop_to)<RADIUS:_pulses.remove_at(i)
	var p=j.me
	var at=p.p+U*.7
	if at.distance_to(swoop_to)<RADIUS and _home<.9 and _adjacent(j.r,at,swoop_to):
		# Snuff only borrowed light. Food, the player's own lantern,
		# stamina and carried mail are never forcibly removed.
		j.r.living.lit_until=-1.
		_hush_until=t+3.7
	snuffed_at=t
	j.sound.emit("post_throw")
	_flee(j)

func tick(j,dt:float):
	# NaturalResponse resets grip every step. Standing by a singing
	# orchid makes the next reach easier, including the edge just above it.
	var living=j.r.living
	if not _awake(j):return
	var p=j.me
	var t=j.clock
	var resonance=0.
	var best=0.
	for s in living.sites:
		if s.pulse<=t:continue
		var d2=s.p.distance_squared_to(p.p)
		if d2>19.*19.:continue
		var fade=minf(1.,s.pulse-t)
		if d2<5.8*5.8 and _adjacent(j.r,p.p+U*.71,s.p+U*.63):
			resonance=maxf(resonance,fade*(1.-smoothstep(2.2,5.8,sqrt(d2))))
		var radiance=fade*(1.-smoothstep(5.,19.,sqrt(d2)))
		if radiance>best:
			best=radiance
			beacon=s.p+U*.35
	var hush=t<_hush_until
	if not hush:
		if living.lit_until>t:resonance=maxf(resonance,minf(.83,(living.lit_until-t)*.43))
		living.grip*=1.-.14*resonance
	for i in range(_pulses.size()-1,-1,-1):
		var pulse=_pulses[i]
		var age=t-pulse[1]
		if age>=pulse[2]:
			_pulses.remove_at(i)
			continue
		var glow=pulse[3]*(1.-smoothstep(pulse[2]*.44,pulse[2],age))
		glow*=1.-smoothstep(6.,23. if pulse[4] else 10.,p.p.distance_to(pulse[0]))
		if glow>best:
			best=glow
			beacon=pulse[0]
	_home=1.-smoothstep(4.2,10.2,p.p.distance_to(j.r.main[p.cp].p))
	gleam=best*(.24 if hush else 1.)
	var lamp=minf(1.,p.lamp*1.65)
	var adaptation=maxf(_home*.63,minf(1.,p.quiet_stance*1.44)*.31)
	var target=maxf(maxf(gleam,lamp),adaptation*(.55 if hush else 1.))
	clarity=move_toward(clarity,target,dt*(2.4 if target>clarity else .73))
	flash=move_toward(flash,gleam,dt*(4.7 if gleam>flash else 1.57))

func after(j,dt:float):
	var t=j.clock
	var p=j.me
	var event=_event
	var bounce=_impact
	_impact=Vector3.INF
	_event=0.
	if not _awake(j):
		noise=0.
		_step=0.
		if hunting:_flee(j)
		return
	var still=p.quiet_stance>.35
	noise=maxf(0.,noise-dt*(1.64 if still else .22))
	var speed=Vector2(p.v.x,p.v.z).length()
	if p.ground>=0 and p.wall<0 and p.rope<0 and speed>3.32:
		_step+=speed*dt
		if _step>3.56:
			_step=0.
			event=maxf(event,.37 if p.parcel_weight>0 else .29)
	elif still:_step=0.
	if event>0.:_sound(j,p.p+U*.62,event,false,false)
	var d=j.dispatch
	var c=d.cast
	if c.state==Cast.FLYING and bounce.is_finite():
		# A wall tap gives a short glint, never a stationary light or lure.
		_sound(j,bounce,.66,false,false)
	if c.state==Cast.LANDED and d.integrity>0. and d.active_kind()>0:
		var bell=d.active_kind()==CHIME
		if _landed!=c.serial():
			_landed=c.serial()
			_next_chime=t+RING_GAP
			_sound(j,c.point+U*.16,1.74 if bell else 1.16,true,bell)
		elif bell and t>=_next_chime and c.point.distance_to(p.p)<23.:
			_next_chime=t+RING_GAP
			_sound(j,c.point+U*.16,1.23,true,true)
			j.sound.emit("post_chime")
	_hunt(j)
