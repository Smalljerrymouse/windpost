extends RefCounted
## A courier may harvest a plant, approach its companion quietly, or
## land a letter beside the nest. The same gift cannot be packed AND
## used for sealing. In a room the host records each shared harvest.
const Mind=preload("res://forage_mind.gd")
const Habitat=preload("res://wildling_layout.gd")
const Region=preload("res://natural_region.gd")
const Paths=preload("res://lan_paths.gd")
const U=Vector3.UP
const LAND=preload("res://post_cast.gd").LANDED
const BLUE=1
const ICE=2
const GLASS=3
const CROP=[17,22,26,42,29,47,33,37,39,45,48]
const GIFT=[18,21,25,28,8,40,34,38,41,44,25]
const FAVOUR=[BLUE,GLASS,BLUE,ICE,GLASS,GLASS,BLUE,ICE,BLUE,ICE,GLASS]
const PATIENCE=[1.18,1.51,1.32,1.86,1.66,1.38,1.58,1.68,1.44,1.95,1.68]
const HEIGHT=[.39,.94,.41,.47,1.04,.68,.43,.39,.50,.43,.71]
const FOOD=[Vector3(.08,.87,.225),Vector3(.06,.89,.18),Vector3(.03,.51,.16),
	Vector3(-.09,.96,.21),Vector3(.01,.84,.19),Vector3(-.05,.82,.17),
	Vector3(.06,.78,.19),Vector3(.08,.99,.18),Vector3(.06,.76,.115),
	Vector3(.02,.77,.18),Vector3(.04,.95,.18)]
const EFFECTS=["stam","heat","chill","bloom","warm","lamp","poison","ration","boost","powder","antidote","feather"]
var zone=0
var variation=0
var sites=[]
var mask=0
var focus
var nearby_mail
var _key=[]
var _by_slot={}
var _wicker={}
var traces=preload("res://relay_roots.gd").new()
var _trace_seed={}

func setup(j,saved):
	zone=j.r.zone
	variation=Region.variant(j.r)
	_key=[j.r.code,j.r.stage,zone]
	# IDs depend on the part and niche, never on array order or quality.
	# A dropped optional plant in a later map revision cannot shift a claim.
	mask=0
	if saved is Dictionary and saved.get("leg") is Array and saved.leg==_key:
		var bits=saved.get("picked")
		if bits is int and bits>=0 and bits<1<<24:mask=bits
	sites=Habitat.scatter(j,variation)
	_wicker.clear()
	if saved is Dictionary and saved.get("leg")==_key and saved.get("nests") is Dictionary:
		for s in sites:
			if s.animal:_wicker[s.slot]=saved.nests.get(s.slot,0)
	_register(j)
	if saved is Dictionary and saved.get("leg")==_key and saved.get("trail") is Dictionary:
		_trace_seed=saved.trail
		traces.restore(j,self,_trace_seed)
	if saved is Dictionary and saved.get("leg")==_key and saved.get("fed") is Dictionary:
		for s in sites:
			var until=saved.fed.get(s.slot)
			if not s.animal or not available(s,true) or not until is Array or until.size()!=2:continue
			if not j._number(until[0]) or not j._number(until[1]):continue
			if until[0]<=j.clock or until[0]>j.clock+24.01:continue
			s.fed_until=until[0]
			s.feast_until=clampf(until[1],0.,until[0])
			s.calm=1.

func _register(j):
	_by_slot.clear()
	for s in sites:
		s.at=s.pet
		s.crumb=s.at
		if s.animal:
			s.mind=Mind.new(s)
			s.mind.den.settle(j.r,s)
			s.mind.den.restore(_wicker.get(s.slot,0))
		s.veer=s.pet
		s.tilt=s.normal
		s.calm=0.
		s.bond=false
		s.response=0.
		s.seal=Vector3.INF
		s.gather=0.
		s.startle=false
		s.root_hit=s.root+Basis(U,s.yaw)*FOOD[zone]
		s.pet_hit=s.at+U*HEIGHT[zone]
		_by_slot[s.slot]=s

# Trunk colliders are installed once by the world, after the journey and
# before control is returned. Re-evaluate only on a real overlap. Networked
# routes and the common obstacle layout are untouched.
func settle_trees(j):
	if j.r.forest.is_empty():return
	var blocked={}
	var kept=[]
	for s in sites:
		if not Habitat.tree_clear(j.r,s.root) or not Habitat.tree_clear(j.r,s.stand) or (s.animal and not Habitat.tree_clear(j.r,s.pet)):
			blocked[s.slot]=true
		else:kept.append(s)
	if blocked.is_empty():
		for s in sites:
			if s.animal and not Habitat.tree_clear(j.r,s.mind.den.center):
				s.mind.den.center=s.pet
				s.mind.den.normal=s.normal
				s.mind.den.settle(j.r,s)
		return
	# The original exclusions also seed tree placement on rebuild. Keep
	# them immutable. Only the blocked slot may move, around later objects.
	var marks=j.r.living.keepouts.duplicate() if j.r.living!=null else []
	for s in sites:
		marks.erase([s.root,.88])
		marks.erase([s.stand,.65])
		if s.animal:marks.erase([s.pet,1.03])
	for k in range(1,4):
		var future=preload("res://reply_layout.gd").field(j,k)
		if not future.is_empty():marks.append([future.p,1.58])
	if j.replies!=null:
		for station in j.replies.stations:
			if not station.rest.is_empty():marks.append([station.rest.p,1.58])
	for a in sites:
		if a.animal:_wicker[a.slot]=a.mind.den.snap()
	var next=[]
	for s in sites:
		if not blocked.has(s.slot):
			next.append(s)
			continue
		var patch=Habitat.find_patch(j,s.slot,s.animal,kept,marks)
		if patch.is_empty():continue
		if s.has("fed_until") and s.fed_until>j.clock:
			patch.fed_until=s.fed_until
			patch.feast_until=s.get("feast_until",0.)
		next.append(patch)
		kept.append(patch)
	sites=next
	_register(j)
	# A trunk can move a site after the route first reads its save.
	# Recheck old finds against the final site; retain claims by valley.
	traces.reseat(j,self,_trace_seed)
	_trace_seed={}
	for s in sites:
		if s.get("fed_until",0.)>j.clock:s.calm=1.

func snapshot()->Dictionary:
	var data={"leg":_key.duplicate(),"picked":mask}
	if traces.claimed or not traces.open.is_empty() or not traces.pending.is_empty():data.trail=traces.snapshot()
	var built={}
	var fed={}
	for s in sites:
		if s.animal and s.mind.den.snap():built[s.slot]=s.mind.den.snap()
		if s.has("fed_until") and available(s,true):fed[s.slot]=[s.fed_until,s.get("feast_until",0.)]
	if not built.is_empty():data.nests=built
	if not fed.is_empty():data.fed=fed
	return data

# A finished nest protects only an actual grounded parcel. Small
# differences in terrain height matter even at the same x and z.
func shelters(j,q:Vector3)->bool:
	for s in sites:
		if not s.animal or s.mind.den.level<2:continue
		var home=s.mind.den.center+U*.22
		if home.distance_squared_to(q)>.84*.84 or absf(home.y-q.y)>.39:continue
		# Camera clearance pads the ground by 20 cm. Cast its tree ray
		# above the basket and keep a second exact terrain ray at the mail.
		if clear_path(j.r,home+U*.144,q+U*.144) and Paths.line(j.r,home,q):return true
	return false

func available(s,pet:bool)->bool:
	var key=s.slot*2+int(pet)
	return (not pet or s.animal) and (mask&(1<<key))==0

func _valid(j)->bool:
	var p=j.me
	return j.running and j.wildlings==self and not j.aboard and j.dispatch!=null and not j.dispatch.cast.aiming and not j.cables.riding and p.down<=0. and not p.lost and not p.did_finish and not p.carried_by

static func clear_path(r,a:Vector3,b:Vector3)->bool:
	var n=maxi(1,ceili(a.distance_to(b)/.135))
	for i in range(1,n):
		if r.camera_blocked(a.lerp(b,float(i)/n)):return false
	return true

func reachable(j,s,pet:bool)->bool:
	if not _valid(j) or not available(s,pet):return false
	var pos=s.pet_hit if pet else s.root_hit
	var hand=j.me.p+U*1.07
	if hand.distance_squared_to(pos)>2.38*2.38:return false
	return clear_path(j.r,hand,pos) and Paths.line(j.r,hand,pos)

func _scent(j,s,source=null)->bool:
	var d=j.dispatch if source==null else source
	# Never promise a seal while the mail is flying, returning or already
	# protected. Dropping a second parcel at a spent nest gives nothing.
	if d.cast.state!=LAND or d.integrity<=0. or d.wrap>0. or d.active_kind()<=0:return false
	var pt=d.cast.point
	if not pt.is_finite() or s.at.distance_squared_to(pt)>2.17*2.17:return false
	return clear_path(j.r,s.pet_hit,pt+U*.14) and Paths.line(j.r,s.pet_hit,pt+U*.14)

func _friendly(j)->bool:
	if focus is Dictionary:return focus.friendly
	var p=j.me
	var rain=j.r.weather
	match zone:
		0:return j.r.sea_level(j.clock)<(-1.47 if variation==0 else -2.58) or p.powder>0.
		1:return p.feather>0. or p.ration>0.
		2:return rain==2 or p.water>.02
		3:return p.under_ledge or p.warm>35. or p.climate_cover>=0
		4:return p.lamp>0.
		5:return p.feather>0. or absf(j.r.wind(j.clock))<.24
		6:return p.water>.02 or p.basin_time>0.
		7:return p.climate_cover in [0,3,5,7] or p.under_ledge
		8:return p.antidote>0. or p.bloom>15.
		9:return p.climate_guard>0. or p.heat>13.
		10:return p.under_ledge or p.climate_cover==4 or p.climate_guard>0.
	return false

func tick(j,dt:float):
	if not _valid(j):return
	var p=j.me
	var still=p.ground>=0 and p.wall<0 and p.v.length_squared()<.48*.48
	var bait=j.dispatch.bait
	var offers=bait.foraging(j) if bait.has_method("foraging") else []
	for s in sites:
		s.gather=maxf(0.,s.gather-dt)
		s.response=maxf(0.,s.response-dt)
		if not s.animal:continue
		# A stretched throw can still be interesting after the courier
		# walks away. Otherwise leave distant colonies asleep.
		if s.at.distance_squared_to(p.p)>17.*17.:
			var near=j.dispatch.cast.state==LAND and s.at.distance_squared_to(j.dispatch.cast.point)<9.
			for a in offers:
				if s.at.distance_squared_to(a.p)<9.4*9.4:
					near=true
					break
			if not near:
				s.calm=0.
				s.bond=false
				continue
		s.mind.tick(j,self,s,offers,still,dt)

func _benefit(p):
	match zone:
		0:p.powder=maxf(p.powder,7.)
		1:p.feather=maxf(p.feather,9.)
		2:p.poison=maxf(0.,p.poison-4.)
		3:
			p.warm=maxf(p.warm,15.)
			p.chill=maxf(p.chill-14.,0.)
		4:p.lamp=maxf(p.lamp,16.)
		5:p.stam=minf(p.max_stam(),p.stam+11.)
		6:p.heat=maxf(0.,p.heat-16.)
		7:p.ration=maxf(p.ration,13.)
		8:p.bloom=maxf(0.,p.bloom-18.)
		9:p.chill=maxf(0.,p.chill-22.)
		10:p.boost=maxf(3.5,p.boost)

func _startle(j):
	var p=j.me
	if p.climate_guard>0.:return
	var d=j.dispatch
	var held=d.active_kind() if not d.cast.away() else 0
	var factor=(.63 if p.mode==0 else 1.)*(1.2 if variation==3 else 1.)
	match zone:
		0,6:
			p.heat=maxf(0.,p.heat-8.)
			if p.powder<=0. and not p.goggles:
				p.spend((5. if zone==0 else 9.)*factor)
				if held==BLUE:d._wear(j,4.*factor)
		1:
			if p.antidote<=0. and p.poison<10.:p.poison=minf(10.,p.poison+2.6*factor)
		2:
			if p.antidote<=0.:p.bloom=minf(100.,p.bloom+15.*factor)
			if held==BLUE and not p.goggles:d._wear(j,3.*factor)
		3:
			if p.warm<=0. and 6 not in p.perks:p.chill=minf(100.,p.chill+17.*factor)
			else:p.spend(5.*factor)
		4:
			if p.lamp>0.:p.lamp=maxf(0.,p.lamp-6.*factor)
			else:p.spend(8.*factor)
		5,10:
			p.spend((8. if zone==5 else 13.)*factor)
			if held==GLASS:d._wear(j,4.*factor)
		7,9:
			p.heat=minf(100.,p.heat+(13. if zone==7 else 18.)*factor)
			if held==ICE:d._wear(j,3.5*factor)
		8:
			if p.antidote<=0.:p.bloom=minf(100.,p.bloom+19.*factor)

# Encode the intended action in the touch token. If a courier walks
# forward and catches a package between finger down and up, cancelling
# the seal must not take the animal's food by mistake (or vice versa).
func token(j,s,pet:bool)->int:
	return s.slot*2+int(pet)+(24 if pet and _scent(j,s) else 0)

func take(j,key:int)->bool:
	if key>=48 and key<60:return traces.take(j,self,key-48)
	if key<0 or key>=48:return false
	var expected_seal=key>=24
	key%=24
	var s=_by_slot.get(int(key/2))
	var pet=(key%2)==1
	if s==null or not reachable(j,s,pet):return false
	var p=j.me
	var d=j.dispatch
	var item=GIFT[zone] if pet else CROP[zone]
	var polish=pet and _scent(j,s)
	if polish!=expected_seal or (not polish and p.count(item)>=99):return false
	# No remote pickup. No automatic collection on brushing a nest. A quick
	# hand can still take the fruit, even if the companion is startled.
	if j.get("crew")!=null:return j.command("gather",{"key":key+(24 if polish else 0),"kind":d.active_kind(),"point":d.cast.point if polish else Vector3.ZERO})
	var prior_slot=j.book.slot
	var prior_autosave=j.autosave
	var before=[]
	for field in EFFECTS:before.append(p.get(field))
	var letter=[d.integrity,d.wrap,d.strain]
	var startled=pet and not polish and s.calm<.92
	if polish:d.wrap=29. if d.active_kind()==FAVOUR[zone] else 17.
	else:
		p.add(item)
		if startled:_startle(j)
		elif pet:
			_benefit(p)
			# A cooked offering earns a fresh seal on the parcel in hand.
			if s.get("feast_until",0.)>j.clock and not d.cast.away() and d.active_kind()>0 and d.integrity>0.:
				d.wrap=maxf(d.wrap,21.)
	mask|=1<<key
	p.stam=minf(p.stam,p.max_stam())
	# The inventory, any effect, the exact parcel and the claim bit must
	# commit together. A failed save leaves the fruit on its original stem.
	if p.max_stam()<=0. or not j.persist():
		mask&=~(1<<key)
		if not polish:p.add(item,-1)
		for i in EFFECTS.size():p.set(EFFECTS[i],before[i])
		d.integrity=letter[0]
		d.wrap=letter[1]
		d.strain=letter[2]
		j.book.slot=prior_slot
		j.autosave=prior_autosave
		return false
	if pet:
		s.response=.77
		s.startle=startled
		s.seal=d.cast.point if polish else Vector3.INF
		s.bond=false
	else:s.gather=.49
	j.sound.emit("stamp" if polish else ("crack" if startled else "pickup"))
	j.refresh.emit()
	return true
