extends RefCounted
## One small, non-owning mind per companion. The site owns all touch and
## reward state. Decisions run more slowly than feet and animation.
const Walk=preload("res://forage_walk.gd")
const Paths=preload("res://lan_paths.gd")
const Habitat=preload("res://wildling_layout.gd")
const LAND=preload("res://post_cast.gd").LANDED
const U=Vector3.UP
const H=Vector3(1,0,1)
# Crab, bee, frog, stoat, moth, martin, octopus, gecko, hare, armadillo,
# glider. Interest in local ingredients affects range and order, not rewards.
const TREATS=[
	[17,18,31,33,35,50],[7,19,21,30,36,51],[26,32,34,41,53],
	[6,14,32,43,54],[21,29,30,40,51],[5,40,47,48,56],
	[17,33,34,35,49,50],[17,34,37,38,52],[8,26,39,41,53],
	[28,42,43,44,45,54],[5,46,47,48,56]]
const PACE=[1.01,1.71,1.18,1.45,1.26,1.69,.99,1.4,1.63,.96,1.67]
const SHY=[2.35,2.92,2.62,3.31,2.63,3.48,2.42,2.74,3.63,2.25,3.1]
const RANGE=[1.15,1.84,1.39,1.58,1.69,2.13,1.06,1.6,1.93,1.29,2.]
const DIP=[.014,.066,.024,.065,.094,.139,.055,.026,.061,.012,.144]
var walk
var den
var intent="rest"
var face=Vector3.ZERO
var lift=0.
var motion=0.
var alarm=0.
var attentive=false
var dipping=0.
var _pause=0.
var _target=Vector3.INF
var _hide=false
var _turn=0
var _scan=0.
var _attend=0.
var _fear_ready=0.
var _flee=Vector3.INF
var _hunt=null
var _urgent=false
var _effort={}
var _bite=0.
var _stamp=0.
var _rest=0.
var _home=false
var _mark=Vector3.INF
var _greeting=0.
var tending=false

func _init(s):
	walk=Walk.new(s)
	den=preload("res://forage_den.gd").new(s)
	face=walk.toward
	_pause=.27+.47*(1.+sin(s.phase))

func _sight(j,w,s,target:Vector3)->bool:
	return w.clear_path(j.r,s.pet_hit,target) and Paths.line(j.r,s.pet_hit,target)

# Food on a plate is private. Only a released, reachable serving can
# leave a scent. Its settled time is already shared by solo and room play.
const Air=preload("res://lee_air.gd")
const Kitchen=preload("res://drift_kitchen.gd")
func _aroma(j,s,a,dist:float)->float:
	if not a.cooked or dist<.1:return 0.
	var fresh=Kitchen.aroma(j.r,a.item,a.get("age",0.))
	if fresh<=0.:return 0.
	var gust:float=j.r.wind(j.clock)
	var downstream=(s.at.x-a.p.x)*signf(gust)/dist
	if downstream<.48 or absf(gust)<.35:return 0.
	var wake=minf(Air.exposure(j.r,a.p+U*.32,gust),Air.exposure(j.r,s.at+U*.45,gust))
	return smoothstep(.48,.94,downstream)*smoothstep(.35,1.78,absf(gust))*wake*fresh

# Exposed paper outranks a snack when the next gust or shower can
# take it away. A protected sheet can wait until after the meal.
func _need(j,s,a)->float:
	var weather=j.r.weather
	if a.item==0:
		var rain=weather in [2,9]
		var wind=0. if rain else j.r.wind(j.clock)
		if not rain and absf(wind)<1.15:return 0.
		if j.r.roof(a.p)<a.p.y+80.:return 0.
		if rain or absf(Air.flow(j.r,a.p+U*.14,wind))>1.06:return 27.
		return 0.
	if not a.cooked:return 0.
	# A cold drink on a scorching day, a warm meal in a cold snap.
	# Once cooled or warmed through, ordinary local tastes win again.
	var cold=weather in [6,8] and a.item in Kitchen.COLD
	var hot=weather in [2,5,9] and a.item in Kitchen.HOT
	if not cold and not hot:return 0.
	if weather!=5 and j.r.roof(s.at+U*.4)<s.at.y+80.:return 0.
	return (1.-smoothstep(5.,18.,a.get("age",0.)))*3.55

func _notice(j,w,s,offers:Array):
	var person=j.me if w.focus==null else w.focus
	attentive=s.at.distance_squared_to(person.p)<5.35*5.35 and _sight(j,w,s,person.p+U*1.07)
	# Keep one short memory per actual object. Losing sight behind a lip,
	# or spotting a second object, must not restart a fruitless pursuit.
	if not _effort.is_empty():
		for id in _effort.keys():
			var live=false
			for a in offers:
				if a.id==id and a.item==_effort[id].item and a.p.distance_squared_to(_effort[id].mark)<.72*.72:
					live=true
					break
			if not live:
				_effort.erase(id)
				if _hunt==id:_bite=0.
	var next=null
	var hurry=false
	var best=-INF
	var hungry=w.available(s,true) and s.get("fed_until",0.)<=j.clock
	for a in offers:
		var letter=a.item==0
		if not letter and not hungry:continue
		var favorite=a.item in TREATS[w.zone]
		var dist=s.at.distance_to(a.p)
		var radius=6.5 if letter else (6.95+float(a.cooked)*1.05+float(favorite)*1.26)
		if dist>9.4 or walk.home.distance_squared_to(a.p)>10.*10.:continue
		var scent=0. if letter else _aroma(j,s,a,dist)
		if dist>radius+1.38*scent:continue
		var attempt=_effort.get(a.id)
		if attempt!=null and j.clock<attempt.until:continue
		var need=_need(j,s,a)
		var value=(0. if letter else 14.)-dist+float(a.cooked)*.55+float(favorite)*2.35+1.45*scent+need
		if a.id==_hunt:value+=.46
		# A protruding berry can be spotted above a shallow lip. Contact
		# still casts to its centre, from both the head and the paws.
		if value<=best:continue
		# One head bob may hide the target. Remember the last glimpse for
		# two scans only. The next step and the bite still require clearance.
		if _sight(j,w,s,a.p+U*.137):
			if attempt==null:
				attempt={"item":a.item,"mark":a.p,"best":INF,"idle":0.,"wait":4.,"until":0.,"last":j.clock}
				_effort[a.id]=attempt
			attempt.seen=j.clock
		elif a.id!=_hunt or attempt==null or j.clock-attempt.seen>.29:continue
		best=value
		next=a.id
		hurry=letter and need>0.
	_urgent=hurry
	if next!=_hunt:
		_bite=0.
		_hunt=next

func _pass(j,attempt,point:Vector3):
	# A moving or freshly thrown snack gets its own attempt immediately.
	# A second miss in the same place warrants a longer breather.
	attempt.mark=point
	attempt.until=j.clock+attempt.wait
	attempt.wait=minf(34.,attempt.wait*3.)
	attempt.best=INF
	attempt.idle=0.
	_hunt=null
	_bite=0.
	_scan=0.
	_home=true
	walk.turn_back()

func _eat(j,w,s,a)->bool:
	# Ask for the same physical object after the nose has actually reached
	# it. A throw picked back up or swept away while sniffing never counts.
	if not _sight(j,w,s,a.p+U*.05):return false
	if a.has("owner"):
		j.crew.bite(j,s,a)
		return true
	if not j.dispatch.bait.claim(j,a.id,s.slot):return false
	feast(j,s,a)
	return true

func feast(j,s,a):
	_effort.erase(a.id)
	_hunt=null
	_bite=0.
	s.crumb=a.p
	s.startle=false
	s.response=.77
	if a.item==0:
		_stamp=3.4
		intent="stamp"
	else:
		if a.cooked or a.item in TREATS[j.r.zone]:j.wildlings.traces.invite(s)
		den.offered(a.cooked)
		s.fed_until=j.clock+(24. if a.cooked else 10.)
		if a.cooked:s.feast_until=s.fed_until
		s.calm=1.
		intent="eat"
	_home=true
	j.persist()

func _follow(j,w,s,offers:Array,dt:float)->bool:
	if _hunt==null or _rest>0.:return false
	for a in offers:
		if a.id!=_hunt:continue
		if a.item!=0 and (not w.available(s,true) or s.get("fed_until",0.)>j.clock):break
		intent="track" if a.item==0 else "seek"
		var delta=(a.p-s.at)*H
		var attempt=_effort[a.id]
		var gap=a.p.distance_to(s.at+U*.2)
		var elapsed=j.clock-attempt.last
		# Count brief losses of sight. A real interruption or a retreat to
		# take the other side begins a fresh approach from the new position.
		if elapsed>.84 or gap<attempt.best-.14:
			attempt.best=gap
			attempt.idle=0.
		else:
			attempt.idle+=maxf(dt,elapsed)
			if attempt.idle>1.72:
				_pass(j,attempt,a.p)
				return false
		attempt.last=j.clock
		face=delta.normalized()
		# The courier's boots and the stem are solid. Reach round them
		# instead of endlessly circling an offering underfoot.
		var crowded=((a.p-s.root)*H).length_squared()<.35*.35 or walk.crowded(j,a.p,.46*.46)
		var reach=.765 if crowded else .52
		var high=absf(a.p.y-s.at.y-.2)>.31
		if high and delta.length_squared()<.04*.04:break
		if delta.length_squared()>reach*reach or high:
			_bite=0.
			walk.travel(j,s,a.p,PACE[w.zone]*(2.02 if _urgent else 1.48),dt)
		else:
			walk.halt()
			if a.v.length_squared()>1.85:
				_bite=0.
				return true
			_bite+=dt
			if _bite>=.24 and not _eat(j,w,s,a):break
		return true
	_hunt=null
	_bite=0.
	return false

func _package(j,w,s,dt:float)->bool:
	var d=j.dispatch if w.nearby_mail==null else w.nearby_mail
	var point=d.cast.point
	tending=d.cast.state==LAND and d.active_kind()>0 and point.is_finite() and point.distance_squared_to(den.center+U*.22)<.84*.84
	if d.cast.state!=LAND or not point.is_finite() or not w.available(s,true) or d.integrity<=0. or d.wrap>0. or d.active_kind()<=0:
		_mark=Vector3.INF
		return false
	if point.distance_squared_to(walk.home)>2.17*2.17 and point.distance_squared_to(s.at)>2.17*2.17:
		_mark=Vector3.INF
		return false
	if _mark!=point:
		if not _sight(j,w,s,point+U*.14):
			return false
		_mark=point
		_greeting=1.14
		# Mail can land beside a moving creature or back at its nest.
		# Survey the relevant end so the return never stops on the parcel.
		var guest=j.me if w.focus==null else w.focus
		var near_hand=(guest.p+U*1.07).distance_squared_to(s.pet_hit)<2.34*2.34
		var nest=point.distance_squared_to(walk.home)<2.17*2.17
		s.veer=walk.home if nest and (not near_hand or point.distance_squared_to(s.at)>2.08*2.08) else s.at
		if point.distance_squared_to(s.veer)<.94*.94:
			var here=s.duplicate()
			here.pet=s.veer
			s.veer=Habitat.yield_space(j,here,point)
		walk.halt()
	_greeting=maxf(0.,_greeting-dt)
	# Greet the parcel once. A basket laid beside the nest invites new
	# work; waiting for a tap forever would prevent its own incubation.
	# The seal itself is still checked at the instant of touch.
	if w._scent(j,s,d):s.calm=1.
	if _greeting<=0. and ((tending and den.unfinished()) or w.traces.pending.has(s.slot) or _hunt!=null or _stamp>0. or s.response>0.):return false
	intent="seal"
	face=((point-s.at)*H).normalized()
	if s.at.distance_squared_to(s.veer)>.003:
		var retreat=s.at.distance_squared_to(walk.home)>2.45*2.45 and s.veer.distance_squared_to(walk.home)<1.45*1.45
		walk.travel(j,s,s.veer,3.32,dt,retreat and not walk.steps.is_empty())
	else:walk.halt()
	return true

func _cover(j,z:int)->bool:
	var rain=j.r.weather
	if rain==9:return true
	if rain==2:return z not in [0,2,6]
	if rain==5:return z not in [3,9]
	if rain in [6,8]:return z not in [5,9,10]
	return absf(j.r.wind(j.clock))>1.55 and z in [1,4,8]

# Choose a real pocket beside home. Travel still tests each footstep.
# A crosswind reversing while we are sheltered invalidates that decision.
var _seeking_side=0.
func _lee(j,s,wind:float,span:float)->Vector3:
	var best=Vector3.INF
	var rank=.59
	for turn in 9:
		var q:Vector3=s.at if turn==0 else walk.home+Vector3.BACK.rotated(U,(turn-1)*TAU/8.)*span
		q=walk._ground(j.r,s,q)
		if ((q-s.root)*H).length_squared()<.72*.72 or absf(q.y-s.at.y)>1.22:continue
		if not Habitat._open(j.r,int(s.slot/3),q,s.islet,.805,1.72):continue
		var wake=Air.exposure(j.r,q+U*.46,wind)
		var score=wake+s.at.distance_to(q)*.053
		if score>=rank:continue
		best=q
		rank=score
	return best

func _outing(j,w,s,dt:float):
	var z=w.zone
	var hide=_cover(j,z)
	var gust=j.r.wind(j.clock)
	var seek=signf(gust) if hide and absf(gust)>1.06 else 0.
	if hide and seek==0.:seek=_seeking_side
	if hide!=_hide or seek!=_seeking_side:
		_seeking_side=seek
		walk.halt()
		_target=Vector3.INF
		_pause=0.
		_hide=hide
	if _pause>0.:
		_pause-=dt
		intent="cover" if hide else "rest"
		walk.halt()
		face=((s.root-s.at)*H).normalized()
		return
	if not _target.is_finite():
		_turn+=1
		var theta=s.phase+_turn*2.38+sin(j.clock*.64+s.phase)*.31
		var dir=Vector3.BACK.rotated(U,theta)
		var wind=gust
		var reach=RANGE[z]*(.82+.18*sin(theta*2.))
		if hide:
			# Pick the leeward side of the plant. Prefer a nearby real roof
			# or cast shadow when a rock or rain leaf offers one.
			var lee=Vector3.RIGHT*signf(wind) if absf(wind)>.18 else ((walk.home-s.root)*H).normalized()
			_target=s.root+lee.rotated(U,.43*sin(theta))*.98
			for offset in [dir,-dir,lee]:
				var q=walk.home+offset*reach
				var cover=j.r.shelter_at(q)
				if cover>=0 and (cover!=7 or j.r.weather in [6,8]):
					_target=q
					break
			if seek!=0. and j.r.weather not in [2,5,6,8]:
				var pocket=_lee(j,s,wind,reach)
				if pocket.is_finite():_target=pocket
		else:
			if z in [0,6]:
				reach*=clampf(-j.r.sea_level(j.clock)*.59,.64,1.42)
			elif z==2 and j.r.weather==2:reach*=1.41
			elif z in [5,10]:dir=(dir+Vector3.RIGHT*wind*.44).normalized()
			_target=walk.home+dir*reach
		_attend=j.clock+3.86
	intent="cover" if hide else "roam"
	face=((_target-s.at)*H).normalized()
	if ((_target-s.at)*H).length_squared()<.085*.085 or j.clock>_attend:
		walk.halt()
		_target=Vector3.INF
		_pause=(2.1 if hide else .73)+.52*(1.+sin(_turn*1.72+s.phase))
		return
	walk.travel(j,s,_target,PACE[z]*(.97 if hide or z==2 and j.r.weather==2 else .72),dt)

func _rush(j,w,s,person,watch:bool,scan:bool)->Vector3:
	var gap=(s.at-person.p)*H
	var range2=SHY[w.zone]*SHY[w.zone]
	if watch and person.p.distance_squared_to(s.at)<range2 and (person.v*H).length_squared()>2.66*2.66 and person.v.dot(gap.normalized())>1.35:
		return gap.normalized()
	# A still visitor can stand closest while a running teammate barges
	# past. Check the others on the slower sight clock, including walls.
	if not scan or j.get("crew")==null:return Vector3.ZERO
	for who in j.players:
		var body=j.players[who]
		if body.lost or body.down or body.done or body.p.distance_squared_to(s.at)>=range2:continue
		if (body.v*H).length_squared()<=2.66*2.66:continue
		var away=((s.at-body.p)*H).normalized()
		if body.v.dot(away)>1.35 and _sight(j,w,s,body.p+U*1.07):return away
	return Vector3.ZERO

# One short checked step to the side leaves a visitor's hands in reach.
# Keep the old trail, so the animal can return when the way clears.
var _passing=false
var _retry=0.
func _make_room(j,w,s,dt:float)->bool:
	if _passing:
		if walk._next.is_finite():
			walk.travel(j,s,walk._next,2.52,dt)
			face=walk.toward
			intent="roam"
			return true
		_passing=false
	_retry-=dt
	if _retry>0. or walk.steps.size()>=68:return false
	var boot=Walk.Space.nearest(j,s,.115)
	if not boot.is_finite():return false
	_retry=.16
	var away=((s.at-boot)*H).normalized()
	if away.is_zero_approx():away=walk.toward
	var a=s.at
	for turn in [1.12,-1.12,.58,-.58,0.]:
		var dir=away.rotated(U,walk._side*turn)
		if (a+dir*Walk.STEP).distance_squared_to(walk.home)>99.:continue
		var b=walk._step(j,s,dir,Walk.STEP)
		if not b.is_finite():continue
		walk._remember(a)
		walk._retreat=false
		walk._next=b
		walk.toward=dir
		walk.stuck=0.
		walk._blocked=Vector3.ZERO
		_passing=true
		face=dir
		intent="roam"
		walk.travel(j,s,b,2.52,dt)
		return true
	return false

func _act(j,w,s,offers:Array,still:bool,dt:float):
	var p=j.me if w.focus==null else w.focus
	var z=w.zone
	var gap=(p.p-s.at)*H
	var dist=p.p.distance_squared_to(s.at)
	var fed=s.get("fed_until",0.)>j.clock
	var gift=w.available(s,true)
	_scan-=dt
	_rest=maxf(0.,_rest-dt)
	alarm=maxf(0.,alarm-dt)
	_stamp=maxf(0.,_stamp-dt)
	var scan=_scan<=0.
	if scan:
		_scan=.125 if dist<25. or not offers.is_empty() else .27
		_notice(j,w,s,offers)
	if _make_room(j,w,s,dt):return
	if _package(j,w,s,dt):return
	if _stamp>0. or (fed and gift and s.response>0.):
		intent="stamp" if _stamp>0. else "eat"
		walk.halt()
		face=((s.crumb-s.at)*H).normalized() if s.response>0. or not attentive else gap.normalized()
		return
	if gift:
		if fed:s.calm=1.
		elif attentive and dist<3.28*3.28 and (still or w._friendly(j)) and alarm<=0.:
			var speed=3.2 if w._friendly(j) else 1.
			if w.variation==2:speed*=1.3
			elif w.variation==3:speed*=.86
			s.calm=minf(1.,s.calm+dt*speed/w.PATIENCE[z])
		else:s.calm=maxf(0.,s.calm-dt*1.7)
	var away=_rush(j,w,s,p,attentive,scan) if not fed and j.clock>=_fear_ready else Vector3.ZERO
	if not away.is_zero_approx():
		alarm=.78+.18*sin(s.phase)
		_fear_ready=j.clock+2.7
		_flee=s.at+away*(1.67+PACE[z]*.43)
		_home=true
		s.calm=0.
		walk.halt()
	if alarm>0.:
		intent="flee"
		face=((_flee-s.at)*H).normalized()
		walk.travel(j,s,_flee,PACE[z]*2.26,dt)
		return
	if walk.stuck>.13 or walk.steps.size()>68:
		_home=true
		_rest=2.7
		_hunt=null
		walk.turn_back()
	# Finish leading the courier before chasing a newly windblown
	# envelope. Leaving halfway through a dig used to uncover it remotely.
	if w.traces.step(j,w,s,self,dt):return
	if _follow(j,w,s,offers,dt):return
	if den.work(j,w,s,self,dt,gift,dist):return
	# The notice ray already used this hand and these eyes. Actual touches
	# always recast in reachable(), even in the interval between scans.
	# Let a nod finish without toggling between an approach and a gift
	# every frame. Both radii are still inside the hand's real reach.
	var reach=2.36 if intent in ["watch","offer"] else 2.30
	if gift and attentive and (still or s.calm>=.92) and (p.p+U*1.07).distance_squared_to(s.pet_hit)<reach*reach:
		intent="offer" if s.calm>=.92 else "watch"
		face=gap.normalized()
		walk.halt()
		return
	if gift and attentive and (fed or w._friendly(j) or s.calm>=.92) and dist<5.3*5.3 and dist>2.05*2.05 and _rest<=0.:
		intent="approach"
		face=gap.normalized()
		walk.travel(j,s,p.p,PACE[z],dt)
		return
	if (gift and still and p.p.distance_squared_to(walk.home)<3.26*3.26) or _home or walk.steps.size()>43:
		if s.at.distance_squared_to(walk.home)>.003 and not walk.steps.is_empty():
			intent="return"
			_home=true
			walk.travel(j,s,walk.home,PACE[z]*1.36,dt,true)
			face=walk.toward
			return
		_home=false
		walk.steps.clear()
		_pause=.89
	if gift and attentive and dist<4.36*4.36:
		intent="watch"
		face=gap.normalized()
		walk.halt()
	else:_outing(j,w,s,dt)

func tick(j,w,s,offers:Array,still:bool,dt:float):
	den.flight=maxf(0.,den.flight-dt)
	_act(j,w,s,offers,still,dt)
	var z=w.zone
	motion=move_toward(motion,minf(1.,walk.speed/PACE[z]),dt*7.)
	var bend=clampf(_bite/.22,0.,1.)
	if intent=="dig":bend=.76+.24*sin(j.clock*19.)
	if intent in ["pluck","weave"]:bend=minf(1.,den.tuck*5.)*(.84-.16*cos(den.tuck*19.))
	if s.response>0. and intent in ["stamp","eat"]:bend=smoothstep(.0,.65,s.response/.77)
	dipping=move_toward(dipping,bend,dt*5.2)
	var hop=0.
	if z in [2,8]:hop=(.18 if z==2 else .26)*maxf(0.,sin(walk.stride)) * motion
	elif z in [5,10]:hop=(.15+.04*sin(walk.stride))*motion
	else:hop=.029*absf(sin(walk.stride))*motion
	# Only hovering species descend as a whole. Ground animals bow from
	# their neck, so a bite never drives their heels below the rock.
	lift=hop
	if z==1:lift-=.49*dipping
	elif z==4:lift-=.445*dipping
	s.pet_hit=s.at+U*(w.HEIGHT[z]+lift-DIP[z]*dipping)
	# A chase or a hop can cross the edge of sealing range during this
	# tick. Show exactly the hand-off that a tap will perform now.
	s.bond=w.available(s,true) and w._scent(j,s)
