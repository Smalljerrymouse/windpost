extends RefCounted
const R = preload("res://ridge.gd")
const Exposure=preload("res://exposure.gd")
signal action(kind:String, data:Variant)

var p = Vector3.ZERO
var v = Vector3.ZERO
var face:float = 0.0
var state = "idle"
var ground = 0
var wall = -1
var tor_grip=-1
const EdgeGrip=preload("res://tor_motion.gd")
var last = 0
var safe = 0
var cp = 0
# The original save field "hp" stores layers of injury, not remaining lives.
# Keep it for existing camp saves, first aid and the old LAN pose layout.
var hp = 0
var stam = 100.0
var heat=0.0
var chill=0.0
var bloom=0.0
var elevation_rank=0
var climate_cover=-1
var shelter_kind=-1
var front_clock=0.0
var storm_clock=0.0
var field_warning=""
var field_time=0.0
var last_ailment=0.0
var last_climate=-1
var climate_seen={}
var burst_lock=0.0
var env_cool=0.0
var tonic=0.0
var food = 100.0
var poison = 0.0
var warm = 0.0
var boost = 0.0
var shield = false
var goggles = false
var spring = false
var balloon = 0.0
var kite = 0.0
var perks = []
var pack = {}
var down = 0.0
var invul = 0.0
var wave = 0.0
var coy = 0.0
var grace = 0.0
var buffered = 0.0
var _air_push=0.
var mantle = 0.0
var carried_by = 0
var passenger = 0
var rope = -1
var rope_regrip=0.
var line=preload("res://tension_line.gd").new()
var fall_from = 0.0
var jumped = false
var hang = 0.0
var auto_grab = true
var solo_footwork=false
var reach_yaw:float=INF
var mode = 1
var did_finish = false
var ledge = Vector3.ZERO
var recovering = 0.0
var hurt = 0.0
var bonus_stam = 0.0
var run_time = 0.0
var anchor = -1
var force_glide = false
var reach_time=0.0
var assist_time=0.0
var rescue_origin=Vector3.ZERO
var rescue_goal=Vector3.ZERO
var powder=0.0
# Distance pulled since last taking weight off the hands. It is local
# to a climb and is never carried to the next spawn or checkpoint.
var chalk_rise=0.
var _coat_time=0.

func hand_chalk()->float:
	if not solo_footwork or powder<=0.:return 0.
	return (1.-.81*smoothstep(3.,9.,chalk_rise))*clampf(powder*2.,0.,1.)
var feather=0.0
var thermal=0.0
var step_guard=false
var scope=0.0
var antidote=0.0
var lamp=0.0
var ration=0.0
var slip_timer=0.0
var breath=0.0
var deck_move=Vector3.ZERO
var kit_weight=0
var parcel_weight=0
var nest_wind
var post_kit=0
const PostKit=preload("res://post_kit.gd")
var base_mass=0
var loose_stock:WeakRef
var neighbours:WeakRef
var camp_mass=0
var faultless=0.0
var squall=0.0
var glide_air=0.0
var dash=0.0
var arch=0.0
var water=0.0
var basin_time=0.
var edge_pause=0.
var seam_pressure=0.
var gust_time=0.
var gust_spent=false
var thermal_id=-1
var thermal_used=false
var cap_power=false
var spore_rush=0.
var dew_touch=false
var crack_lock=0.0
var takeoff=0.0
var deployed=0.0
var slip_origin=Vector3.INF
var blocked_seconds=0.0
var bracing=0.0
var brace=preload("res://wall_brace.gd").new()
var quiet_stance=0.
var under_ledge=false
var toe_level=INF
var toe_seconds=0.
var fog_floor=-9999.
const SAVE_FIELDS=["heat","chill","bloom","tonic","hp","food","perks","shield","spring","goggles","cp","did_finish","step_guard","powder","thermal","boost","warm","scope","antidote","feather","lamp","ration","poison","climate_guard","slow_release","locker"]

func init(r, save_data:Dictionary={}):
	mode = r.mode
	elevation_rank=R.rank_of(r.code)
	pack = {1:2,2:2,3:1}
	if mode == 0: pack[16]=1
	warm = 35.0
	if not save_data.is_empty():
		for key in SAVE_FIELDS:
			if save_data.has(key): set(key,save_data[key])
		pack.clear()
		for key in save_data.get("pack",{}):
			if int(key)>0 and int(key)<R.ITEMS.size() and int(key)!=4: pack[int(key)] = clampi(int(save_data.pack[key]),0,99)
	_mass()
	cp=clampi(cp,0,r.end)
	stam = max_stam()
	spawn(r.main[cp])
	invul = 2.0

func save_data():
	var result={"pack":pack.duplicate()}
	for key in SAVE_FIELDS:
		result[key]=get(key)
	result.perks=perks.duplicate()
	return result

func _mass():
	base_mass=0
	for i in pack:
		if i>=0 and i<R.MASS.size(): base_mass+=R.MASS[i]*int(pack[i])

func load_cost()->float:
	if feather>0:return 0.
	if mode==0:return float(parcel_weight)
	return minf(22.0,maxf(0,base_mass+kit_weight-16)*0.74)+(6 if passenger else 0)+parcel_weight


func spawn(t):
	chalk_rise=0.
	_coat_time=0.
	brace.clear()
	sling.return_to_camp()
	under_ledge=false
	quiet_stance=0.
	spore_rush=0.
	dew_touch=false
	p=t.p
	front_clock=0.
	storm_clock=0.
	climate_cover=-1
	field_warning=""
	field_time=0.
	assist_time=0
	slip_timer=0
	breath=0
	dash=0
	water=0
	basin_time=0.
	gust_time=0.
	gust_spent=false
	thermal_id=-1
	thermal_used=false
	cap_power=false
	takeoff=0
	deployed=0
	slip_origin=Vector3.INF
	blocked_seconds=0.0
	bracing=0.0
	coy=0
	stable=p
	on_bridge=false
	exhausted=false
	_reset_wall()
	v=Vector3.ZERO
	fall_from=p.y
	ground=t.id
	last=t.id
	safe=t.id
	wall=-1
	rope=-1
	rope_regrip=0.
	kite=0.0
	balloon=0.0
	down=0.0
	face=0
	hang=0
	invul=2.0
	recovering=0
	stam=max_stam()
	state="idle"
	jumped=false
	mantle=0.0
	buffered=0
	anchor=-1
	grace=0
	action.emit("cut",0)

func count(item:int) -> int:
	return pack.get(item,0)

func add(item:int,n:int=1):
	pack[item] = clampi(count(item)+n,0,99)
	if pack[item]==0: pack.erase(item)
	_mass()

func base_stamina() -> float:
	return (125.0 if mode==0 else 100.0) + (18 if 2 in perks else 0)

# Each lasting condition reserves a slice of the same capacity. Instant
# effects (fall, shock, etc.) still use spend(). Keep these functions pure:
# they are also called by the HUD, checkpoint restore and the item preview.
enum Cost { INJURY, HUNGER, POISON, HEAT, COLD, SPORES, LOAD, COUNT }

func blocked_by(kind:int)->float:
	match kind:
		Cost.INJURY:return maxf(0.,hp)*(12.5 if mode==0 else (28. if elevation_rank>=3 else 25.))
		Cost.HUNGER:
			var missing=clampf(100.-food,0.,100.)
			return minf(60.,missing)*.06+maxf(0.,missing-60.)*.46
		Cost.POISON:return clampf(poison/10.,0.,1.)*16.
		Cost.HEAT:return clampf(heat,0.,100.)*.18
		Cost.COLD:return clampf(chill,0.,100.)*.18
		Cost.SPORES:return clampf(bloom,0.,100.)*.18
		Cost.LOAD:return load_cost()
	return 0.

func max_stam() -> float:
	var free=base_stamina()
	for i in Cost.COUNT:free-=blocked_by(i)
	return maxf(0.,free) if free>.001 else 0.

func check_capacity(reason:String="力尽"):
	if down>0 or did_finish or lost or carried_by:return
	var usable=max_stam()
	stam=clampf(stam,0.,usable)
	if usable>0.:return
	if rescue_window>0.:
		_down_for_rescue("down",reason)
	else:
		down=12.
		state="down"
		v=Vector3.ZERO
		rope=-1
		_reset_wall()
		action.emit("down",reason)

func _stabilize():
	# Never make a rescue loop back into collapse on the very next tick.
	# A rescue doesn't refill food, erase backpack weight or grant stamina perks.
	hp=clampi(hp,0,2)
	if max_stam()<28.:
		poison=0.
		heat=0.
		chill=0.
		bloom=0.
		while hp>0 and max_stam()<28.:hp-=1
	exhausted=false

# Provision timers are part of the same checkpoint as a ration or powder.
var climate_guard:float=0.
var slow_release:float=0.
var locker:Dictionary={}:
	set(value):
		locker=preload("res://inventory_store.gd").clean(value)

func provisions_tick(dt:float):
	if climate_guard>0.: climate_guard=maxf(0.,climate_guard-dt)
	if slow_release>0.:
		var elapsed=minf(slow_release,dt)
		stam=minf(max_stam(),stam+elapsed*3.)
		slow_release-=elapsed

func use(item:int,region=null) -> bool:
	if count(item)<1 or down>0 or carried_by or did_finish or lost: return false
	if region!=null and region.stage<0: return false
	if item in [10,16,22,60,64]:
		if assist_time>0. or passenger or balloon>0. or kite>0.: return false
		if (item in [60,64] and region==null) or (region!=null and region.roof(p)<p.y+2.62): return false
	match item:
		1:
			stam+=48
			food+=15
			if 4 in perks: hp-=1
		2:
			if ground<0 or (passenger!=0 and state=="sit"): return false
			action.emit("piton",ground)
		3:
			hp-=1
			bloom=0.
			poison=0
		5: boost+=12
		6:
			warm+=75
			chill=maxf(0.,chill-28.)
			food+=25
		7:
			food=100
			stam+=30
		8:
			if spring: return false
			spring=true
		9:
			if shield: return false
			shield=true
		10:
			kite=5
			ground=-1
			_reset_wall()
			rope=-1
			grace=0.18
			v.y=5.2
		11:
			if goggles: return false
			goggles=true
		12: action.emit("flare",0)
		13:
			food+=40
			stam+=80
			if antidote<=0 and randf()<0.42:
				poison=35
				action.emit("sick",0)
		14:
			food=100
			hp-=1
			stam=200
		15:
			hp=0
			bloom=0.
			poison=0
		16:
			balloon=5
			ground=-1
			_reset_wall()
			rope=-1
		17:
			heat=maxf(0.,heat-24.)
			food+=35
			stam+=40
		18: food+=10
		19: feather+=60
		20: powder+=40
		21:
			stam+=55
			powder+=15
		22:
			dash=3.0
			kite=3.0
			v.y=3.8
			ground=-1
			rope=-1
			_reset_wall()
			grace=0.16
		23:
			action.emit("whistle",0)
			stam+=30
		24: scope+=60
		25:
			bloom=0.
			poison=0.0
			antidote+=30
		26:
			hp-=1
			food+=12
		27:
			step_guard=true
			warm+=120
		28:
			heat=maxf(0.,heat-40.)
			food+=25
			if warm>0: warm=maxf(0,warm-15)
		29: lamp+=60
		30:
			feather+=18
			boost+=18
		31:
			food=100
			ration+=60
		32:
			hp=0
			poison=0.0
			warm+=90
			food=100.0
		33:
			food+=22.
			stam+=26.
			heat=maxf(0.,heat-18.)
		34:
			poison=0.
			heat=maxf(0.,heat-35.)
			food+=12.
		35:
			food+=38.
			ration+=25.
		36:
			hp-=1
			food+=16.
			stam+=25.
		37:
			food+=22.
			slow_release+=15.
		38:
			food+=28.
			feather+=35.
		39:
			if spring: return false
			food+=32.
			spring=true
			if climate_guard<=0. and antidote<=0.: bloom=minf(100.,bloom+18.)
		40:
			stam+=58.
			food+=27.
		41:
			bloom=maxf(0.,bloom-60.)
			food+=22.
			antidote+=12.
		42:
			heat=maxf(0.,heat-70.)
			food+=24.
			if climate_guard<=0.: chill=minf(100.,chill+12.)
		43:
			chill=maxf(0.,chill-30.)
			warm+=40.
			food+=25.
		44:
			food+=55.
			ration+=45.
		45:
			boost+=8.
			warm+=50.
			if climate_guard<=0.: heat=minf(100.,heat+22.)
		46:
			stam+=35.
			food+=18.
			powder+=20.
		47:
			food+=16.
			feather+=8.
			boost+=8.
		48:
			food+=18.
			climate_guard+=10.
		49:
			heat=0.
			stam+=65.
			food+=25.
		50:
			food=100.
			ration+=90.
		51:
			hp-=1
			slow_release+=30.
		52:
			food+=75.
			feather+=90.
			stam+=35.
		53:
			bloom=0.
			poison=0.
			antidote+=80.
			food+=55.
		54:
			chill=0.
			warm+=120.
			food+=70.
		55:
			if step_guard: return false
			step_guard=true
			food+=45.
			stam+=45.
		56:
			hp-=2
			food+=40.
			boost+=15.
		57,58,59:
			preload("res://item_routes.gd").share(self,item)
			action.emit("share",item)
		60,64:
			# Leave any previous anchor cleanly. The normal flight loop handles
			# ceilings and landings. Neither item teleports the pilot.
			ground=-1
			rope=-1
			_reset_wall()
			grace=.159
			buffered=0.
			coy=0.
			dash=0.
			fall_from=p.y
			jumped=true
			if item==60:
				v.y=11.86
				action.emit("spring",0)
			else:
				v.y=3.55
				balloon=1.949
				kite=4.949
		61:
			if wall<0 or assist_time>0. or skill_dash>.4: return false
			skill_dash=1.4
			stam+=30.
			powder+=8.
			action.emit("vault",0)
		62:
			scope+=90.
			lamp+=90.
		63:
			heat=0.
			chill=0.
			bloom=0.
			climate_guard+=35.
		_: return false
	add(item,-1)
	food=minf(food,100)
	hp=maxi(0,hp)
	stam=minf(max_stam(),stam)
	return true

func spend(n:float):
	if boost>0: return
	stam=maxf(0,stam-n*(0.66 if mode==0 else 1.0)*(1.24 if passenger else 1.0))

# Zero preserves the original six-leg rules. Journey supplies the party
# size and rescue window for new voyages; its host resolves each incident.
var rescue_window:float=0.0
var rescue_solo:bool=true
var lost:bool=false
var lost_left:float=0.0

func _down_for_rescue(kind:String,detail:Variant):
	down=minf(rescue_window,4.0) if rescue_solo else rescue_window
	stam=0.
	state="down"
	v=Vector3.ZERO
	rope=-1
	assist_time=0
	_reset_wall()
	action.emit(kind,detail)

func become_gull(seconds:float):
	lost=true
	lost_left=maxf(0.001,seconds)
	down=0.0
	state="lost"
	ground=-1
	on_bridge=false
	v=Vector3.ZERO
	rope=-1
	assist_time=0
	passenger=0
	carried_by=0
	_reset_wall()

func rescue_cost(rations:float):
	# A return never grants food. Keep a little reserve only if it was there.
	food=maxf(minf(12.0,food),food-rations)
	hp=clampi(hp,1,2)
	_stabilize()
	stam=minf(stam,max_stam())

func rally_at(r,row:int):
	lost=false
	lost_left=0.0
	down=0.0
	cp=clampi(row,0,r.end)
	passenger=0
	carried_by=0
	spawn(r.main[cp])
	invul=4.0
	if cp==r.end:
		did_finish=true
		state="cheer"
	action.emit("return",0)

func injury(reason:String):
	if lost or invul>0 or down>0 or did_finish or carried_by!=0: return
	if step_guard:
		step_guard=false
		invul=2.75
		action.emit("guard",0)
		return
	hurt=0.52
	invul=2.75
	hp+=1
	check_capacity(reason)
	action.emit("hurt",reason)

func fail(r,reason:String):
	if lost or did_finish: return
	var t = r.tiles[safe] if safe>=0 and safe<r.tiles.size() else r.main[cp]
	var old = shield
	if mode==0 or shield:
		shield=false
		spawn(t)
	else:
		spawn(t)
		invul=0
		injury(reason)
		if rescue_window>0:
			if down<=0.0: _down_for_rescue("downed",reason)
		else:
			stam=0.
			if down<=0.0: down=7.0
			state="down"
			action.emit("downed",reason)
	action.emit("fall",old)

func recover(r,revived:bool):
	if rescue_window>0 and not revived:
		action.emit("return_request",0)
		return
	if lost: return
	if revived:
		down=0
		_stabilize()
		stam=max_stam()
		invul=4
		state="idle"
		action.emit("revived",0)
	else:
		hp=mini(hp,2)
		food=maxf(food,50)
		poison=0
		_stabilize()
		spawn(r.main[cp])
		action.emit("return",0)

func camp(r,row:int):
	camp_mass=base_mass+kit_weight
	cp=row
	hp=0 if 6 in perks else maxi(0,hp-1)
	food=minf(100,food+45)
	warm=maxf(warm,32.0)
	poison=0
	if R.is_extended(r.code):
		if row<r.end:
			var field=loose_stock.get_ref() if loose_stock!=null else null
			var loose=field.at_halt(self,r) if field!=null else {}
			preload("res://leg_supply.gd").at_camp(self,loose)
	else:
		add(2,2 if 3 in perks else 1)
		if count(1)<2 and elevation_rank<6: add(1)
	heat=0.
	chill=0.
	bloom=0.
	stam=max_stam()
	if row==r.end:
		did_finish=true
		state="cheer"
		v=Vector3.ZERO
	action.emit("camp",row)

func land(t,r):
	var drop = fall_from-p.y
	ground=t.id
	last=t.id
	wall=-1
	rope=-1
	hang=0
	balloon=0
	kite=0
	if t.kind!="crack": safe=t.id
	if drop>(10.0 if 5 in perks else 6.0) and v.y<-10: injury("落地太重")
	if t.kind=="camp" and t.row==cp+r.length and down<=0:
		camp(r,t.row)
	if t.kind=="crack": action.emit("crack",t.id)
	if jumped or v.y<-3: action.emit("land",drop)
	jumped=false
	v.y=0
	fall_from=p.y

const ROPE_SPEED=5.85

# Used by both the rope selector and the rider. A non-finite result means
# the next step would go through rock or make no progress.
static func rope_step(r,origin:Vector3,top:Vector3,stride_max:float) -> Vector3:
	var aim=origin.move_toward(top,stride_max)
	aim.y=maxf(aim.y,maxf(r.height_at(aim.x,aim.z),r.upper_floor(aim)))
	# Follow the rock rather than projecting directly through its face.
	if origin.distance_squared_to(aim)>stride_max*stride_max+0.00001:
		var projected=origin.move_toward(top,stride_max)
		var lo=0.0
		var hi=1.0
		aim=origin
		for i in 8:
			var f=(lo+hi)*0.5
			var candidate=origin.lerp(projected,f)
			candidate.y=maxf(candidate.y,maxf(r.height_at(candidate.x,candidate.z),r.upper_floor(candidate)))
			if origin.distance_squared_to(candidate)<=stride_max*stride_max:
				aim=candidate
				lo=f
			else: hi=f
	if r.roof(aim)<aim.y+1.42 or aim.y>top.y+0.3 or aim.distance_to(top)>origin.distance_to(top)+0.025 or (origin.distance_squared_to(aim)<0.00000001 and origin.distance_to(top)>0.01):
		return Vector3.INF
	return aim

# Hazards can remove the final usable stamina after motion has resolved.
# Recheck here without advancing physics a second time.
func settle_exposure():
	check_capacity()
	if down>0. or carried_by or lost or did_finish or stam>.25:return
	if rope>=0:_release_rope(true)
	elif wall>=0:_release_grip()

func can_grip_rope()->bool:
	return not (rope_regrip>0. or down>0. or lost or exhausted or stam<=.25 or rope>=0 or did_finish or carried_by or assist_time>0.)

func join_rope(id):
	if not can_grip_rope():return
	ground=-1
	_reset_wall()
	rope=id
	line=preload("res://tension_line.gd").new()
	buffered=0.
	coy=0.
	v=Vector3.ZERO
	grace=0
	balloon=0
	kite=0
	action.emit("rope",id)

func _release_rope(tired:bool):
	rope=-1
	buffered=0.
	fall_from=p.y
	grace=.34 if tired else .2
	rope_regrip=grace
	state="fall"
	v=v.limit_length(2.)
	v.y=minf(0.,v.y)
	if tired:
		exhausted=true
		action.emit("tired",0)

func start_pull(dest:Vector3):
	if carried_by or down>0 or did_finish: return
	rescue_origin=p
	rescue_goal=dest
	assist_time=0.62
	rope=-1
	kite=0
	balloon=0
	ground=-1
	_reset_wall()
	invul=maxf(invul,1.35)
	state="pulled"

func _rescue(r,dt):
	assist_time=maxf(0.0,assist_time-dt)
	var t=1.0-assist_time/0.62
	var time_x=smoothstep(0.13,1.0,t)
	var time_y=smoothstep(0,0.70,t)
	var q=rescue_origin.lerp(rescue_goal,time_x)
	q.y=lerpf(rescue_origin.y,rescue_goal.y,time_y)+0.77*sin(t*PI)
	if r.stage<0: q=r.clamp_deck(q)
	var h=r.floor_at(q) if r.stage<0 else r.height_at(q.x,q.z)
	if r.stage>=0:
		h=maxf(h,r.bridge_y(q,r.row_of(q.z)))
		h=maxf(h,r.upper_floor(q))
		var ceiling=r.roof(q)
		if ceiling<h+1.5:
			assist_time=0.0
			q=p
			h=r.height_at(q.x,q.z)
		else: q.y=minf(q.y,ceiling-1.54)
	q.y=maxf(q.y,h)
	v=(q-p)/maxf(dt,0.001)
	p=q
	state="pulled"
	fall_from=p.y
	if assist_time<=0.0:
		stam=minf(max_stam(),stam+10)
		exhausted=false
		v=Vector3.ZERO
		if r.stage<0:
			p.y=h
			ground=r.get_tile(p)
			state="idle"
		elif p.y<=h+0.28: _set_ground(r,h,false)
		action.emit("pulled",0)

func step_deck(dt,r,move,tap,grab):
	run_time+=dt
	wave=maxf(0,wave-dt)
	if tap: buffered=0.14
	else: buffered=maxf(0,buffered-dt)
	var active=move.length_squared()>0.012
	if active: wave=0.
	var speed=3.05 if r.in_pool(p) else 5.3
	var flat=Vector3(v.x,0,v.z).move_toward(move*speed,dt*38)
	if active: face=lerp_angle(face,atan2(-move.x,-move.z),1-exp(-17*dt))
	if ground>=0 and buffered>0:
		buffered=0
		ground=-1
		v.y=7.55
		action.emit("jump",0)
	if wall>=0:
		if tap:
			v.y=8.0
			buffered=0
			action.emit("vault",0)
		var back=active and move.dot(deck_move)<-0.21
		if back or (not grab and not auto_grab):
			wall=-1
			v.y=-2.3
		else:
			var top=r.floor_at(ledge)
			v.y=maxf(2.9,v.y-12*dt)
			# Grip holds position. Only a push or a vault raises the body.
			if active or v.y>3:
				p.y+=v.y*dt
			else:
				v=Vector3.ZERO
			state="climb"
			if p.y>=top:
				p=ledge
				p.y=top
				ground=r.get_tile(p)
				last=ground
				stable=p
				wall=-1
				v=Vector3.ZERO
				state="idle"
			return
	var q=r.clamp_deck(p+flat*dt)
	var h=r.floor_at(q)
	if h>p.y+0.11:
		if (grab or (auto_grab and active)) and v.y>-12:
			deck_move=flat.normalized()
			ledge=r.clamp_deck(q+deck_move*0.21)
			if r.floor_at(ledge)<h-0.15: ledge=q
			wall=r.get_tile(q)
			ground=-1
			state="climb"
			v=Vector3.ZERO
			action.emit("grip",0)
			return
		q=p
		h=r.floor_at(p)
	v.x=(q.x-p.x)/dt
	v.z=(q.z-p.z)/dt
	v.y=maxf(-18,v.y-20.8*dt)
	q.y=p.y+v.y*dt
	if r.in_museum(p) and not r.on_stairs(p) and q.y> -2.15:
		q.y=-2.15
		v.y=minf(0.0,v.y)
	if q.y<=h or (ground>=0 and h>=p.y-0.11):
		if v.y< -4: action.emit("land",0)
		q.y=h
		v.y=0
		ground=r.get_tile(q)
		last=ground
		stable=q
		state=("carry" if passenger else "run") if active else ("reach" if reach_time>0 else ("wave" if wave>0 else "idle"))
	else:
		state="jump" if v.y>0 else "fall"
		ground=-1
	p=q

var on_bridge=false
var stable=Vector3.ZERO
var ceiling=0.0
const Holds=preload("res://climb_holds.gd")
# Reuse the hand casts and bounded surface steps on a natural bridge.
# Its span takes x/z rather than Vector3. Keep the adapter per climber.
class VaultContact:
	var arch
	var normal:Vector3:
		get:return arch.normal
	func span(pos:Vector3)->Vector2:return arch.span(pos.x,pos.z)
var vault_contact=VaultContact.new()
var grip_points=[Vector3.INF,Vector3.INF]
var grip_count=0
const Underhang=preload("res://wall_traverse.gd")
var heel_push=0.
var heel_spent=false
var sling=preload("res://wall_sling.gd").new()
var pull_speed=0.
var kick_time=0.
var skill_dash=0.0
var slope_dir=Vector3.ZERO
var slide=0.0
var stride=0.0
var last_count=0
var exhausted=false
var rewind=0.0
var climbing_skin=Vector3.ZERO

# A wedged climber can push against two close, opposing walls. An open
# incline, a low arch and the moving part of a slide never qualify.
func _chimney(r)->bool:
	if not solo_footwork or ground<0 or wall>=0 or bracing<=0.:return false
	if exhausted or stam<10.5 or jumped or down>0. or water>.37:return false
	if r.roof(p)<p.y+3.2 or on_bridge:return false
	for side in [Vector3(.81,0.,0.),Vector3(0.,0.,.81),Vector3(.57,0.,.57),Vector3(.57,0.,-.57)]:
		var a=p+side
		var b=p-side
		if minf(r.height_at(a.x,a.z),r.height_at(b.x,b.z))>p.y+.61:return true
	return false

func _jump(r,chimney=false):
	var pad=ground>=0 and r.tiles[ground].kind=="spring" and p.distance_to(r.tiles[ground].p)<2.4
	if stam<6 and not pad and not spring and not cap_power: return
	if solo_footwork and r.special==8:preload("res://dew_caps.gd").takeoff(self,r)
	v.y=(14.8 if pad or spring else (13.32 if cap_power else (13.13 if chimney else 7.55)))*(1.13 if 1 in perks else 1.0)
	if solo_footwork and r.living!=null and not (pad or spring or cap_power or chimney):
		var speed=r.living.jump(self,r)
		if speed>v.y:
			v.y=speed
			action.emit("spring",0)
	if spring or pad or cap_power: action.emit("spring",0)
	brace.rising=chimney and not spring and not pad and not cap_power
	cap_power=false
	spring=false
	coy=0
	grace=0.095
	ground=-1
	jumped=true
	buffered=0
	_air_push=0.
	spend(10. if chimney else 7.)
	action.emit("jump",0)

func _reset_wall():
	_air_push=0.
	brace.clear()
	heel_push=0.
	heel_spent=false
	toe_seconds=0.
	toe_level=INF
	sling.clear()
	edge_pause=0.
	seam_pressure=0.
	tor_grip=-1
	slope_dir=Vector3.ZERO
	wall=-1
	Holds.clear(self)
	pull_speed=0.
	kick_time=0.
	skill_dash=0
	climbing_skin=Vector3.ZERO

func _release_grip():
	if stam<=.25:
		stam=0.
		exhausted=true
		action.emit("tired",0)
	grace=.34
	ground=-1
	buffered=0.
	coy=0.
	on_bridge=false
	v=-slope_dir*2.7+Vector3.DOWN*1.25
	fall_from=p.y
	_reset_wall()
	state="fall"

func _kick(direction:Vector3,tap:bool)->Vector3:
	# A tap while hanging launches one short push. Steering takes over
	# immediately. Holding grab by itself never keeps climbing.
	if wall<0 or grip_count==0:return direction
	if tap and stam>=14. and skill_dash<=0.:
		skill_dash=.24
		kick_time=.24
		spend(13.)
		action.emit("vault",0)
		buffered=0.
	if direction.length_squared()>.009:kick_time=0.
	return slope_dir if kick_time>0. else direction

func _pull_limit()->float:
	return 6.85 if skill_dash>0 else (2.74 if 8 in perks else 2.4)

func _pull_speed(dt:float,input:float)->float:
	# Apply stick travel along the surface. On near-vertical rock a tiny
	# push must not become a full-speed ascent as the grade increases.
	var top=_pull_limit()
	if grip_count==1:top*=.81
	pull_speed=move_toward(pull_speed,top*minf(1.,input),dt*(61. if skill_dash>0 else 36.))
	return pull_speed

func _grip_effort(dt:float,cost:float,exertion:float):
	var work=clampf(exertion,0.,1.)
	if solo_footwork and powder>0. and v.y>0. and work>.05:
		# Fresh chalk helps on the first pitch. As it rubs off, lifting
		# the torso costs more, while crossing and lowering stay cheap.
		# Use actual height gained so stick feathering cannot extend it.
		var ascent=v.y/maxf(v.length(),.001)
		var worn=smoothstep(3.,9.,chalk_rise+.5*dt*v.y)
		cost*=lerpf(1.,.92/.63,worn*smoothstep(.15,.85,ascent))
		chalk_rise=minf(9.,chalk_rise+v.y*dt)
	if solo_footwork and grip_count==2 and skill_dash<=0. and v.length_squared()>.09 and work>.13:
		# Price the actual movement of the feet, not the stick angle. A
		# traverse between two sound holds is cheaper than lifting the body.
		# No discount for a one-handed catch, a kick, or a stationary hang.
		var rise=v.y/v.length()
		var leverage=.37*(1.-smoothstep(.02,.67,rise))+.14*(1.-smoothstep(-.8,0.,rise))
		work*=1.-leverage
	var effort=5.6+12.4*work
	if solo_footwork:
		var heel=sling.press(self,dt) if sling.step_time>0. else 1.
		effort*=minf(heel,.37 if brace.carrying and grip_count==2 and skill_dash<=0. else 1.)
	spend(dt*cost*effort*(1.12 if grip_count==1 else 1.))
	if stam<=.25:_release_grip()

const TideFoot=preload("res://tide_foot.gd")

func _set_ground(r,h:float,bridge:bool):
	thermal_id=-1
	thermal_used=false
	if ground==-1 and v.y<-4:
		if fall_from-h>(12.0 if 5 in perks else 7.25) and v.y< -13.6: injury("落地太重")
		action.emit("land",fall_from-h)
	if wall>=0: action.emit("mantle",0)
	_reset_wall()
	fall_from=h
	p.y=h
	v.y=0
	on_bridge=bridge
	ground=r.get_tile(p)
	var t=r.tiles[ground]
	var temporary=(r.aid_pad.is_finite() and TideFoot.on_pad(r,p)) or (bridge and solo_footwork and r.has_method("letter_floor") and absf(r.letter_floor(p)-h)<.045)
	if temporary and t.kind in ["camp","spring"]:
		# Report a plausible ground id over LAN without borrowing a spring
		# or a camp's effects from the permanent terrain under the buoy.
		var idx=t.row+(-1 if t.row>1 else 1)
		if idx%r.length==0: idx=t.row+1
		ground=r.main[idx].id
		t=r.tiles[ground]
	elif t.kind=="camp" and (p-t.p).length_squared()>29.0:
		# Camp identities should never turn a distant hillside into a safe zone.
		var idx=clampi(t.row+(1 if p.z<t.p.z else -1),0,r.end)
		if idx%r.length==0: idx=t.row+(-1 if t.row>0 else 1)
		ground=r.main[idx].id
		t=r.tiles[ground]
	if not temporary:
		last=ground
		safe=ground
	jumped=false
	if not temporary and t.kind=="camp" and t.row==cp+r.length and down<=0:
		camp(r,t.row)
	elif not temporary and t.kind=="camp" and t.row>cp+r.length and rewind<=0 and down<=0:
		action.emit("missed",0)
		rewind=4.0
	if bridge and crack_lock<=0:
		var crossing=r.bridge_here(p,r.row_of(p.z))
		if crossing!=null and crossing.fragile and crossing.to.distance_squared_to(p)<14:
			action.emit("crack",crossing.b)
			crack_lock=3.2
	if not temporary and not bridge and (r.crossings==null or r.crossings.stable(r,p)) and r.footing(p).y>0.79 and absf(p.x)<-r.X0-6. and p.z<22 and p.z> -r.DEPTH-24. and (r.biome!=0 or p.y>=-0.48) and p.y>r.main[cp].p.y-38.0:
		stable=p
	if down>0: state="down"
	elif did_finish: state="cheer"
	elif passenger: state="carry"
	else: state="run" if Vector2(v.x,v.z).length()>0.38 else ("reach" if reach_time>0 else ("wave" if wave>0 else "idle"))

func _fall(r,reason):
	var checkpoint=stable
	fail(r,reason)
	if not checkpoint.is_finite() or checkpoint.y<r.main[cp].p.y-36 or absf(checkpoint.x)>-r.X0-4. or checkpoint.z>23 or checkpoint.z< -r.DEPTH-24.:
		checkpoint=r.main[cp].p
	if rescue_window>0 and r.biome==0 and r.sea_level(r.live_time)>checkpoint.y+0.45:
		# Leave an approachable position for a rescuer as the tide rises.
		checkpoint=r.main[cp].p
	p=checkpoint
	ground=r.get_tile(p)
	stable=checkpoint
	fall_from=p.y
	_reset_wall()

func _clock(dt,r,move,tap):
	run_time+=dt
	hurt=maxf(0,hurt-dt)
	if solo_footwork:
		# Regrip on a real support. A split-second release and an
		# ordinary dead hang must not renew the coating.
		if powder<=0. or powder>_coat_time+.001 or quiet_stance>=.46 or sling.loaded or toe_seconds>=.46 or brace.still>=.46:
			chalk_rise=0.
	powder=maxf(0,powder-dt)
	_coat_time=powder
	feather=maxf(0,feather-dt)
	scope=maxf(0,scope-dt)
	antidote=maxf(0,antidote-dt)
	lamp=maxf(0,lamp-dt)
	ration=maxf(0,ration-dt)
	dash=maxf(0,dash-dt)
	crack_lock=maxf(0,crack_lock-dt)
	squall=maxf(0,squall-dt)
	takeoff=maxf(0,takeoff-dt)
	slip_timer=maxf(0,slip_timer-dt)
	wave=maxf(0,wave-dt)
	poison=maxf(0,poison-dt)
	warm=maxf(0,warm-dt)
	boost=maxf(0,boost-dt)
	invul=maxf(0,invul-dt)
	grace=maxf(0,grace-dt)
	rope_regrip=maxf(0.,rope_regrip-dt)
	coy=maxf(0,coy-dt)
	buffered=maxf(0,buffered-dt)
	balloon=maxf(0,balloon-dt)
	kite=maxf(0,kite-dt)
	skill_dash=maxf(0,skill_dash-dt)
	kick_time=maxf(0.,kick_time-dt)
	rewind=maxf(0,rewind-dt)
	# On rock, jump is a grip push. A refused push (low energy or
	# cooldown) must not reappear as a ground jump over the next lip.
	# _air_push owns the short pre-contact request independently.
	if wall>=0:buffered=0.
	elif tap:buffered=.16
	provisions_tick(dt)
	if solo_footwork:
		spore_rush=maxf(0.,spore_rush-dt)
		if ground<0 or on_bridge:dew_touch=false
		if ground>=0 and wall<0 and down<=0 and not lost and not tap and not on_bridge and move.length_squared()<.01 and water<=.0 and not exhausted and v.length_squared()<.58:
			quiet_stance=minf(.63,quiet_stance+dt)
		else:
			quiet_stance=0.
			under_ledge=false
	if r.voyage_live or r.has_meta("risk_sites") or (solo_footwork and r.has_meta("drift")): Exposure.tick(self,r,dt)
	var cold=r.weather==5 and warm<=0 and 6 not in perks and climate_cover<0 and not under_ledge and climate_guard<=0
	var resting=ground>=0 and r.tiles[ground].kind=="camp" and p.distance_squared_to(r.tiles[ground].p)<29.0
	if mode!=0 and not resting:
		food=maxf(0,food-dt*(1.17 if elevation_rank>=1 else 1.0)*(0.43 if ration>0 else 1.0)*((0.42 if move.length_squared()>0.02 or wall>=0 else 0.09)+(0.5 if cold else 0.0)+(0.26 if poison>0 else 0.0)))
	check_capacity()
	if down>0 or lost:return
	if boost>0: stam=max_stam()
	if cold and not resting: spend(dt*2.4)
	if exhausted and (stam>=minf(18.,max_stam()*.85) or boost>0):exhausted=false

func step(dt:float,r,move:Vector3,tap:bool,held:bool,grab:bool,fallen:Dictionary,ropes:Dictionary,wind:float,fog:float):
	fog_floor=fog
	if not brace.carrying:brace.still=0.
	brace.carrying=false
	if brace.rising and (v.y<2.6 or not jumped or ground>=0 or wall>=0):brace.rising=false
	if not is_finite(toe_level):toe_seconds=0.
	toe_level=INF
	reach_time=maxf(0,reach_time-dt)
	if not grab or carried_by or did_finish or assist_time>0. or r.stage<0 or lost or down>0.:_air_push=0.
	if carried_by:
		assist_time=0
		state="sit"
		return
	if did_finish:
		state="cheer"
		return
	if assist_time>0:
		_rescue(r,dt)
		return
	if r.stage<0:
		step_deck(dt,r,move,tap,grab)
		return
	if lost:
		lost_left=maxf(0.001,lost_left-dt)
		state="lost"
		return
	if down>0:
		down-=dt
		state="down"
		if rescue_window>0:
			# Keep the posture until a reliable decision from the host. This
			# closes the race between a last-frame rescue and auto-return.
			down=maxf(0.001,down)
		elif down<=0: recover(r,false)
		return
	# A thumb can get to jump one simulation tick before a real hold.
	# Keep the request for 90 ms only while the other finger stays down.
	# The usual wall latch, contact probes, dash lock and cost still apply.
	var buffered_push=false
	_air_push=maxf(0.,_air_push-dt)
	if _air_push>0.:
		if not grab or ground>=0 or wall<0 and state not in ["jump","fall"] or rope>=0 or carried_by or assist_time>0 or lost or down>0. or did_finish:
			_air_push=0.
		elif wall>=0:
			if grip_count>0 and not exhausted and stam>=14. and skill_dash<=0. and not sling.active:buffered_push=true
			_air_push=0.
	if solo_footwork and grab and tap and ground<0 and wall<0 and rope<0 and coy<=0. and not exhausted and stam>=14. and skill_dash<=0. and state in ["jump","fall"] and not sling.active:
		_air_push=.09
	_clock(dt,r,move,tap)
	if down>0 or lost: return
	var resting=ground>=0 and r.tiles[ground].kind=="camp" and p.distance_squared_to(r.tiles[ground].p)<29.0
	var on_aid=ground>=0 and r.aid_pad.is_finite() and TideFoot.on_pad(r,p)
	if r.biome==0:
		water=maxf(0,r.sea_level(r.live_time)-p.y)
		if water>0.45 and invul<=0 and rope<0:
			if breath==0: action.emit("tide",0)
			breath+=dt
			spend(dt*15.7)
			if breath>2.65 or water>1.92:
				_fall(r,"被浪卷走")
				return
		else: breath=0
	if r.crossings!=null:
		gust_time=maxf(0.,gust_time-dt)
		if ground>=0:
			gust_spent=false
			gust_time=0.
		if not held:gust_time=0.
		if r.crossings.check(self,r,dt):return
		cap_power=ground>=0 and not on_aid and r.special==8 and r.crossings.bloom(p)
		if r.special==10 and not gust_spent and held and v.y<0. and wall<0 and ground<0 and stam>0. and rope<0:
			if r.crossings.gust(p):
				gust_time=.82
				gust_spent=true
				action.emit("spring",0)
	if p.y<fog and not resting and invul<=0:
		_fall(r,"被云潮卷走")
		return
	if absf(p.x)>-r.X0-2. or p.z>28 or p.z< -r.DEPTH-28. or p.y<r.main[cp].p.y-48:
		_fall(r,"滑出了山脊")
		return
	if rope>=0:
		if not ropes.has(rope) or tap or stam<=.25:
			_release_rope(stam<=.25)
			return
		else:
			var top=ropes[rope].p
			if not line.tick(self,r,ropes[rope],dt,move,grab,wind):
				_release_rope(false)
				action.emit("rope_blocked",0)
				return
			fall_from=p.y
			state="rope"
			if p.distance_to(top)<0.001:
				rope=-1
				p=top
				v=Vector3.ZERO
				_set_ground(r,top.y,false)
			elif stam<=.25:_release_rope(true)
			return
	var active=move.length_squared()>0.009
	if active: wave=0.
	var was_wall=wall>=0
	var normal=Vector3.UP if on_aid else r.footing(p)
	var rise=Vector3(-normal.x,0,-normal.z).normalized()
	var motion=move
	var walk=(5.12 if mode==0 else 4.44)*(1.14 if 8 in perks else 1.0)*(0.81 if passenger else 1.0)
	if water>0: walk*=clampf(1-water*0.54,0.39,1.0)
	var ice=ground>=0 and r.zone==3 and not goggles and powder<=0 and not resting and not on_bridge and not on_aid
	var floor_y=r.height_at(p.x,p.z)
	var cap_y=r.upper_floor(p)
	var crown=not on_aid and cap_y>floor_y
	if crown: floor_y=cap_y
	if on_aid: floor_y=r.aid_pad.y
	if ground>=0 and on_bridge: floor_y=maxf(floor_y,r.bridge_y(p,r.row_of(p.z)))
	var energy_factor=(0.82 if 0 in perks else 1.0)*(1.29 if r.weather==2 and not goggles and powder<=0 and climate_cover<0 and climate_guard<=0 else 1.0)*(1.08 if elevation_rank>=2 else 1.0)
	if powder>0: energy_factor*=0.63
	if solo_footwork and r.living!=null:
		energy_factor*=r.living.grip
		walk*=r.living.pace
	heel_push=maxf(0.,heel_push-dt)
	sling.step_time=maxf(0.,sling.step_time-dt)
	if sling.active and sling.tick(self,r,dt,move,tap,energy_factor):return
	if tor_grip>=0:
		if wall!=-1 and r.tors!=null and tor_grip<r.tors.list.size():
			EdgeGrip.tick(self,r,dt,move,tap or buffered_push,grab,energy_factor)
			return
		tor_grip=-1
	var cap_stone=null
	if crown and r.tors!=null and r.tors.upper(p)>=cap_y and (ground>=0 or wall>=0):
		cap_stone=r.tors.underfoot(p)
	var on_vault=false
	if solo_footwork and crown and cap_stone==null and (ground>=0 or wall>=0) and not r.vaults.is_empty():
		var passage=r.passage_at(p)
		if passage!=null and r.vaults.has(passage.area):
			vault_contact.arch=r.vaults[passage.area]
			cap_stone=vault_contact
			on_vault=true
	var flat_ok=normal.y>0.724 or (crown and cap_stone==null) or on_bridge or resting
	# A foot can get pinched at the V-shaped intersection of two unwalkable
	# faces. Require sustained lack of downhill motion before allowing a rest.
	bracing=maxf(0.0,bracing-dt)
	if ground>=0 and not flat_ok and (exhausted or slip_timer>0 or stam<=0.4):
		if not slip_origin.is_finite() or slip_origin.distance_squared_to(p)>0.53 or p.y<slip_origin.y-0.46:
			slip_origin=p
			blocked_seconds=0.0
		else: blocked_seconds+=dt
		if blocked_seconds>0.82:
			bracing=1.16
			blocked_seconds=0.0
			slip_origin=p
	elif solo_footwork and ground<0 and wall<0 and exhausted and slip_origin.is_finite() and not jumped and v.y<=.01 and p.y-floor_y<.47 and slip_origin.distance_squared_to(p)<.43:
		# A convex cap can alternate between the cap and the slope a few
		# cm below it. Don't erase a foot brace on that frame. Count no
		# airborne time and never restore stamina until ground contact.
		bracing=0.
	elif ground<0 or flat_ok:
		blocked_seconds=0.0
		bracing=0.0
		slip_origin=Vector3.INF
	if bracing>0. and ground>=0 and buffered>0. and _chimney(r):
		buffered=0.
		bracing=0.
		blocked_seconds=0.
		slip_origin=Vector3.INF
		slip_timer=0.
		_jump(r,true)
	elif bracing>0 and ground>=0:
		# A hungry or injured climber may have less than 29 usable points.
		# Wait for a recoverable level, then honour the next push or grip.
		var capacity=max_stam()
		if stam<minf(29.,capacity*.85) or (not active and not grab):
			v=Vector3.ZERO
			state="idle"
			stam=minf(capacity,stam+dt*30.0*Exposure.regen(self,r))
			slip_timer=0.12
			fall_from=p.y
			return
		bracing=0.
		blocked_seconds=0.
		slip_origin=Vector3.INF
	var latch=ground>=0 and not flat_ok and grab and not active and not exhausted and grace<=0 and stam>0.25
	if latch:
		if Holds.slope(self,r,p,cap_stone):
			wall=r.get_tile(p)
			ground=-1
			coy=0.
			on_bridge=false
			slope_dir=rise
			climbing_skin=-rise*.2
			v=Vector3.ZERO
			state="climb"
			action.emit("grip",r.row_of(p.z))
			_grip_effort(dt,energy_factor,0.)
			return
		latch=false
	var slipping=ground>=0 and not flat_ok and not latch and (exhausted or grace>0 or not active or not auto_grab and not grab)
	if slipping:
		motion=-rise
		walk=3.4
		slip_timer=0.14
	if ground>=0:
		if flat_ok:
			coy=0.118
			var regen=10.5 if active else 31.0
			if mode==0: regen+=11.0
			if resting: regen+=12.0
			elif under_ledge and not active:regen+=7.0
			if solo_footwork and r.special==8 and cap_stone!=null and not on_vault and not on_bridge and not on_aid:
				regen=preload("res://dew_caps.gd").recover(self,r,cap_stone,dt,active,regen)
			else:dew_touch=false
			if p.y>=fog: stam=minf(max_stam(),stam+dt*regen*Exposure.regen(self,r))
		fall_from=p.y
	if was_wall:
		var drop=not grab and (not auto_grab or (active and move.dot(slope_dir)<-0.53))
		if drop or stam<=0.25:
			_release_grip()
			return
		if not active and flat_ok and absf(p.y-floor_y)<.14:
			_set_ground(r,floor_y,false)
			return
		tap=tap or buffered_push
		if not active or tap:
			if not Holds.slope(self,r,p,cap_stone):
				_release_grip()
				return
		if solo_footwork and not tap and grab and cap_stone==null and Underhang.shift(self,r,dt,move,energy_factor):
			return
		motion=_kick(move,tap)
		active=motion.length_squared()>.009
		if not active:
			v=Vector3.ZERO
			pull_speed=0.
			state="climb"
			if solo_footwork and cap_stone==null:
				if preload("res://wind_seam.gd").hillside(self,r,dt):return
				if brace.press(self,r,dt,true):return
			_grip_effort(dt,energy_factor,0.)
			return
	if buffered>0 and coy>0 and not was_wall: _jump(r)
	var lift=preload("res://wind_lift.gd").engage(self,r,held) if solo_footwork else 0.
	if solo_footwork and r.living!=null and r.zone==10:
		lift=maxf(lift,r.living.updraft(self,r.live_time,held))
	var jet=Vector3.ZERO
	if solo_footwork and r.zone in [5,10] and r.has_meta("windpost"):
		jet=r.get_meta("windpost").slipstream(self,held)
		lift=maxf(lift,jet.y)
	var beat=Vector3.ZERO
	if solo_footwork and nest_wind!=null:
		beat=nest_wind.wind(self,r,dt,motion,held and not was_wall and lift<=0. and gust_time<=0. and glide_air<=0. and kite<=0. and balloon<=0. and dash<=0.)
		lift=maxf(lift,beat.y)
	var flying=(held and (v.y<0 or gust_time>0. or lift>0.) and ground<0 and not was_wall and stam>0) or kite>0
	# The ledge keeps the ice slippery. The ceiling cuts the gust until
	# the courier goes back out over the lip.
	if solo_footwork and climate_cover==5 and ground>=0 and r.has_meta("drift"):wind*=.12
	elif solo_footwork and wind!=0. and (ground<0 or ice):
		wind=preload("res://lee_air.gd").flow(r,p+Vector3.UP*.95,wind)
	if post_kit:wind*=PostKit.wind(post_kit)
	var lateral=wind*(0.26 if 7 in perks else 1.0)*(1.0 if ground<0 and not was_wall else (0.48 if ice else 0.0))
	if lift>0.:lateral*=.36 if feather>0. else .67
	if flying: walk*=1.37
	var target=motion*walk+Vector3.RIGHT*lateral
	if beat.y>0.:target+=beat*Vector3(1.,0.,1.)
	if dash>0: target=(motion if active else Vector3(-sin(face),0,-cos(face)))*11.1
	elif kite>0 and not active and lift<=0.: target+=Vector3(-sin(face),0,-cos(face))*6.35
	if r.biome==1 and flying and ground<0:
		var col=r.get_tile(p)
		if col in r.airways and Vector2(r.tiles[col].p.x-p.x,r.tiles[col].p.z-p.z).length()<2.5 and p.y<r.tiles[col].p.y+10:
			glide_air=1.28
	glide_air=maxf(0,glide_air-dt)
	if jet.y>0. and dash<=0.:
		target=target*.42+jet*Vector3(1.,0.,1.)
	var flat=Vector3(v.x,0,v.z).move_toward(target,dt*(6.45 if ice else (20.0 if ground<0 else 41.0)))
	if was_wall:
		flat=motion*(3.12 if 8 in perks else 2.7)
		if skill_dash>0: flat*=2.4
	if active: face=lerp_angle(face,atan2(-motion.x,-motion.z),1.0-exp(-17*dt))
	if neighbours!=null and ground>=0 and wall<0 and not was_wall and not slipping and not on_bridge and not on_aid and not flying and flat.length_squared()>.000001:
		var animals=neighbours.get_ref()
		if animals!=null:flat=preload("res://wildling_space.gd").slide(animals,p,flat,dt)
	v.x=flat.x
	v.z=flat.z
	var approach_y=v.y
	if not flying: deployed=0.0
	if balloon>0:
		v.y=3.55
		fall_from=p.y
	elif flying:
		# A late one-frame tap cannot erase an entire fall. Slow down over
		# time, then treat the fully opened canopy as a safe descent.
		deployed+=dt
		var limit=-1.3 if 1 in perks else -1.85
		if v.y<limit: v.y=move_toward(v.y,limit,dt*(48.0 if kite>0 else 34.0))
		else: v.y=maxf(v.y-19.0*dt,limit)
		if glide_air>0: v.y=4.3
		if gust_time>0.:v.y=move_toward(v.y,5.7,dt*45.)
		if lift>0.:v.y=move_toward(v.y,lift,dt*43.)
		if kite<=0: spend(dt*(6.1 if 7 in perks else 13.2)*PostKit.glide(post_kit))
		if v.y>=limit-0.01 and deployed>=0.1: fall_from=p.y
	elif not was_wall: v.y=maxf(v.y-20.8*dt,-32.0)
	var q=r.push_trees(p+flat*dt)
	if r.tors!=null:
		var blocker=r.tors.wall_at(q)
		if blocker!=null and blocker!=cap_stone and not slipping and EdgeGrip.latch(self,r,blocker,q,move,grab):
			return
		if blocker==null and solo_footwork and grab and not was_wall and ground<0 and not flying and dash<=0. and not slipping and EdgeGrip.reach(self,r,dt,energy_factor,approach_y):
			return
	if cap_stone!=null:
		var high=cap_stone.span(q).y
		if high>p.y+.355:q.y=high
	var h=r.height_at(q.x,q.z)
	var over=r.upper_floor(q)
	var top_limit=r.roof(q)-1.55
	if top_limit<maxf(q.y,maxf(h,over))-.001:
		# Try both unblocked components. Discard the blocked velocity too:
		# a diagonal push into a low arch must still slide along the edge.
		var intended_x=q.x
		q.x=p.x
		q.y=p.y
		h=r.height_at(q.x,q.z)
		top_limit=r.roof(q)-1.55
		if top_limit<maxf(q.y,maxf(h,r.upper_floor(q)))-.001:
			q.x=intended_x
			q.z=p.z
			v.z=0.
			h=r.height_at(q.x,q.z)
			top_limit=r.roof(q)-1.55
			if top_limit<maxf(q.y,maxf(h,r.upper_floor(q)))-.001:
				q=p
				v.x=0.
				h=r.height_at(q.x,q.z)
				top_limit=r.roof(q)-1.55
		else:v.x=0.
		over=r.upper_floor(q)
	if over>h: h=over
	else: over=-10000.
	var by=r.bridge_y(q,r.row_of(q.z))
	var bridge=by>h and q.y>=by-0.24
	if bridge: h=by
	# A soft ring catches feet descending from above. A shallow edge can
	# also be stepped onto from shore. Never snap up a cliff from below.
	var pad=r.aid_pad
	var on_ring=pad.is_finite() and pad.y>h and pad.y<=top_limit and v.y<=0. and p.y>=pad.y-(.235 if ground>=0 else .002) and TideFoot.over_pad(pad,q)
	if on_ring:
		h=pad.y
		bridge=false
	var dist=Vector2(q.x-p.x,q.z-p.z).length()
	var delta_h=h-floor_y
	var across=was_wall and normal.y<0.724 and (grab or motion.dot(slope_dir)>-0.35) and active
	# Cross-cutting an otherwise unwalkable face from a standing start
	# also requires grips. A real descent and a walkable lip remain free.
	if solo_footwork and ground>=0 and not flat_ok and not slipping and (not crown or on_vault) and normal.y<.68 and active and dist>.001 and delta_h>=-.11*dist:
		across=true
	var rock_step=false
	if on_vault:
		rock_step=over> -999 and cap_stone.span(q).y>=over
		# The ground below a lip is not another grip on the same face.
		if not rock_step and delta_h<-.24:across=false
	elif over> -999 and cap_stone!=null:
		rock_step=r.tors.underfoot(q)==cap_stone
	var steep=not on_ring and not bridge and (over< -999 or rock_step) and ((delta_h>dist*0.98 and delta_h>0.0005) or across)
	var push=was_wall or (ground!=-1 or h>=p.y+v.y*dt-0.012)
	var catchable=grab or (auto_grab and active and motion.dot(flat)>0.05)
	# The prospective ground height can be far below the feet on steep
	# downclimbs. A held grip gets the short, speed-limited probe below.
	# Keep the 24 cm catch window for new contacts and free falls.
	var within_reach=p.y<h+.24 or (was_wall and grab and across)
	if steep and push and within_reach and (balloon<=0 or h>p.y+v.y*dt):
		var n=r.footing(q) if rock_step else r.normal_at(q.x,q.z)
		rise=Vector3(-n.x,0,-n.z).normalized()
		# Keep the take-off impulse in a chimney. A nearby wall still
		# blocks horizontal travel, but must not cancel an upward kick.
		if catchable and not slipping and not brace.rising and balloon<=0 and not exhausted and stam>0.25 and grace<=0 and v.y> -18:
			var max_step=dt*_pull_speed(dt,motion.length())
			var step_d=Vector2(dist,delta_h).length()
			var mult=minf(1.0,max_step/maxf(0.0001,step_d))
			var nxt=p.lerp(q,mult)
			nxt.y=EdgeGrip.step_height(r,nxt,cap_stone)
			if r.roof(nxt)<nxt.y+1.555:
				nxt=p
			# While falling, find the first contact along this tick's swept
			# path. A climbing stride measured from the surface below an
			# airborne foot can lock the player a few centimetres above it.
			var intercept=not was_wall and ground<0 and v.y<0. and p.y>floor_y+.014
			if intercept:
				var end=q+Vector3.UP*(v.y*dt)
				var low=0.
				var high=1.
				for i in 6:
					var t=(low+high)*.5
					var sample=p.lerp(end,t)
					if sample.y>EdgeGrip.step_height(r,sample,cap_stone):low=t
					else:high=t
				nxt=p.lerp(end,high)
				nxt.y=EdgeGrip.step_height(r,nxt,cap_stone)
			# Crossing a grid diagonal can change the normal inside one step.
			# A descending face can get much steeper on the other side
			# of a crease. Shorten that step too instead of pinning the
			# player in place until the grip runs out. Falling contacts
			# retain their time of impact rather than walking the step.
			var fit_down=solo_footwork and was_wall and not intercept and (cap_stone==null or on_vault) and nxt.y<p.y-max_step-.002
			if fit_down or nxt.y>p.y+max_step+0.002:
				var target_climb=nxt
				var lower=0.0
				var upper=1.0
				nxt=p
				for i in 6:
					var f=(lower+upper)*0.5
					var b=p.lerp(target_climb,f)
					b.y=EdgeGrip.step_height(r,b,cap_stone)
					if b.y<=p.y+max_step and (not fit_down or b.distance_squared_to(p)<=max_step*max_step):
						lower=f
						nxt=b
					else: upper=f
			var descent=maxf(max_step,-v.y*dt) if intercept else max_step
			if r.roof(nxt)<nxt.y+1.555 or nxt.y<p.y-descent-.034:nxt=p
			if was_wall and r.footing(nxt).y>.724 and absf(nxt.y-p.y)<.14:
				p=nxt
				_set_ground(r,nxt.y,false)
				return
			if not Holds.slope(self,r,nxt,cap_stone):
				# Do not continue to climb on an old tangent when the next
				# face is out of reach. Stay on the last grip to traverse.
				if was_wall:
					if not Holds.slope(self,r,p,cap_stone):
						_release_grip()
						return
					v=Vector3.ZERO
					pull_speed=0.
					_grip_effort(dt,energy_factor,.12)
					return
				# A short lip under the feet is a walkable mantle.
				pull_speed=0.
				if r.footing(nxt).y>.724 and absf(nxt.y-p.y)<.14:
					p=nxt
					_set_ground(r,nxt.y,false)
				else:
					v.x=0.
					v.z=0.
					if ground<0:
						p.y=maxf(floor_y,p.y+v.y*dt)
						if p.y<=floor_y:_set_ground(r,floor_y,false)
				return
			# A reach can end before the tentative probe crosses a crease,
			# or before the edge of a tilted cap. Face the actual contact.
			var planted=r.footing(nxt)
			if planted.y<.9999:
				rise=Vector3(-planted.x,0.,-planted.z).normalized()
			if not was_wall:action.emit("grip",r.row_of(q.z))
			v=(nxt-p)/dt
			p=nxt
			wall=r.get_tile(p)
			ground=-1
			on_bridge=false
			coy=0
			kite=0
			slope_dir=rise
			climbing_skin=rise*-0.20
			state="climb"
			face=lerp_angle(face,atan2(-rise.x,-rise.z),1-exp(-23*dt))
			fall_from=p.y
			if solo_footwork and cap_stone==null:brace.press(self,r,dt,false)
			_grip_effort(dt,energy_factor,v.length()/_pull_limit())
			return
		else:
			q=p
			h=floor_y
			top_limit=r.roof(p)-1.55
			v.x=0
			v.z=0
			if exhausted and normal.y<0.73:
				# A tired slide is a new motion. The downhill point can be
				# inside the adjacent overhang even when the input was clear.
				# Keep the same collision layers on departure and landing.
				var away=r.push_trees(p-rise*dt*3.66)
				var downhill=EdgeGrip.step_height(r,away,cap_stone)
				var room=r.roof(away)-1.55
				if downhill<floor_y and room>=p.y:
					q=away
					h=downhill
					top_limit=room
					v.y=-6.0
	if was_wall:
		v.y=0
		_reset_wall()
	v.y=clampf(v.y,-32.0,24.0)
	q.y=p.y+v.y*dt
	if q.y>top_limit:
		q.y=top_limit
		v.y=minf(0,v.y)
		balloon=0.0
		glide_air=0
	fall_from=maxf(fall_from,p.y)
	if q.y<=h+0.014 or ((ground>=0 or was_wall) and h>=p.y-maxf(0.07,dist*1.04)):
		p=q
		_set_ground(r,h,bridge)
		if slipping and not did_finish and down<=0: state="slide"
	else:
		p=q
		ground=-1
		state="glide" if flying or balloon>0 else ("jump" if v.y>0 else "fall")
	if fall_from-p.y>18.0 and (state=="fall" or state=="glide" and v.y< -12.0):
		_fall(r,"坠下山崖")

