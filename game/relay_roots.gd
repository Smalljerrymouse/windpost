extends RefCounted
## A postrunner's old waybill. One optional find per valley, shared by the
## seated party. No waypoint, global search, or changes to the mountain.
const Habitat=preload("res://wildling_layout.gd")
const Paths=preload("res://lan_paths.gd")
const AID=[18,20,25,27,29,22,34,28,26,28,22]
const U=Vector3.UP
const H=Vector3(1.,0.,1.)
const OFFSET=48
var open={}
var pending={}
var claimed=0
var _motion={}

func snapshot():
	return {"claimed":claimed,"open":open.duplicate(true),"pending":pending.duplicate()}

func restore(j,w,data):
	if not data is Dictionary:return
	var bits=data.get("claimed",0)
	if bits is int and bits>=0 and bits<16:claimed=bits
	for slot in w._by_slot:
		var site=w._by_slot[slot]
		if not site.animal or _busy(slot):continue
		if data.get("open") is Dictionary and data.open.has(slot):
			var entry=data.open[slot]
			if entry is Array and entry.size()==2 and valid(j,w,slot,entry[0],entry[1]):
				open[slot]=entry.duplicate()
				continue
		if data.get("pending") is Dictionary and data.pending.get(slot)==true:pending[slot]=true

func reseat(j,w,saved):
	for k in pending.keys():
		if not w._by_slot.has(k):pending.erase(k)
	for k in open.keys():
		var x=open[k]
		if not valid(j,w,k,x[0],x[1]):
			open.erase(k)
			if w._by_slot.has(k) and w._by_slot[k].animal:pending[k]=true
	# The initial layout may reject an old find far from the pre-tree
	# burrow. Never replace live marks or undo a claim on a later retune.
	if saved.get("open") is Dictionary:
		restore(j,w,{"claimed":claimed,"open":saved.open})

func _busy(slot):
	var leg=int(slot/3)
	if claimed&(1<<leg):return true
	for key in open:
		if int(key/3)==leg:return true
	for key in pending:
		if int(key/3)==leg:return true
	return false

func invite(s):
	if not _busy(s.slot):pending[s.slot]=true

func valid(j,w,slot,q,aid):
	if not slot is int or slot<0 or slot>=12 or not w._by_slot.has(slot) or not w._by_slot[slot].animal or not j._vec(q):return false
	if not aid is int or aid not in AID:return false
	var site=w._by_slot[slot]
	if q.distance_squared_to(site.pet)>9.*9.:return false
	var ground=Habitat._point(j.r,int(slot/3),q,site.islet)
	return absf(ground.y-q.y)<.11 and j.r.footing(ground).y>.73

# We only choose a bearing. ForageWalk still owns every step, including
# blocked turns and the trail home. Prefer a flank, away from a headwind.
func _bearing(j,s,turn):
	var d=((s.pet-s.root)*H).normalized()
	if d.length_squared()<.9:d=Vector3.BACK
	var wind=clampf(j.r.wind(j.clock),-2.,2.)
	var sign_side=-1. if sin(s.phase+float(turn)*1.3)<0. else 1.
	if absf(wind)>.42 and turn==0:sign_side=signf(d.z*wind)
	var ray=d.rotated(U,sign_side*(1.22+.39*sin(s.phase*2.1)+turn*.65))
	return (ray+Vector3.RIGHT*wind*.25).normalized()

func _spot(j,s,dir:Vector3):
	var r=j.r
	var leg=int(s.slot/3)
	for turn in [0.,.92,-.92,1.86,-1.86]:
		var q=Habitat._point(r,leg,s.at+dir.rotated(U,turn)*.52,s.islet)
		if absf(q.y-s.at.y)>.22 or q.distance_squared_to(s.root)<1.44 or q.distance_squared_to(s.mind.den.center)<.91:continue
		if not Habitat._open(r,leg,q,s.islet,.81,1.96):continue
		if not Paths.line(r,s.at+U*.43,q+U*.34):continue
		if not _safe(j,s,q):continue
		return q
	return Vector3.INF

func _safe(j,s,q):
	for parcel in j.dispatch.bait.slots:
		if parcel.body.item==0 and parcel.body.point.distance_squared_to(q)<.81:return false
	var n=j.r.footing(q)
	for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		var foot=Habitat._point(j.r,int(s.slot/3),q+axis*.26,s.islet)
		if absf(n.dot(foot-q))>.079 or j.r.camera_blocked(foot+U*.33):return false
	for h in j.wild.hazards:
		if h.p.distance_squared_to(q)<pow(h.radius+.85,2.):return false
	for mark in j.r.get_meta("risk_sites",[]):
		if q.distance_squared_to(mark.p)<2.25:return false
	return true

func _found(j,s,m,q):
	var aid=AID[j.r.zone]
	# A stormproof packet or a cooling drink can replace the normal cache.
	if j.r.weather in [2,9] and j.r.zone in [0,1,2,5,8]:aid=20
	elif j.r.weather in [6,8] and j.r.zone in [0,6,7,9]:aid=28
	m.walk.halt()
	m._home=true
	m._pause=.68
	_motion.erase(s.slot)
	j._broadcast(1,"unearthed",{"slot":s.slot,"at":q,"aid":aid})

func step(j,w,s,m,dt):
	if not pending.has(s.slot) or m.tending:return false
	var k=s.slot
	if not _motion.has(k):
		_motion[k]={"age":0.,"turn":0,"dig":0.,"dir":_bearing(j,s,0),"at":Vector3.INF,"next":.14,"best":Vector3.INF,"dist":0.}
		m.walk.halt()
		j.dispatch.bait.cue(j,"sniff",s.pet_hit,"paw")
	var a=_motion[k]
	a.age+=dt
	if a.at.is_finite() and (a.at.distance_squared_to(s.at)>1.25 or not Paths.line(j.r,s.at+U*.43,a.at+U*.34)):
		a.dig=0.
		a.at=Vector3.INF
		a.next=0.
	if a.at.is_finite():
		m.intent="dig"
		m.walk.halt()
		m.face=((a.at-s.at)*H).normalized()
		a.dig+=dt
		if a.dig>=.84:_found(j,s,m,a.at)
		return true
	if a.age>a.next:
		a.next=a.age+.22
		var q=_spot(j,s,a.dir)
		if q.is_finite() and valid(j,w,k,q,AID[w.zone]):
			var gap=(q-s.pet).length()
			if gap>a.dist:
				a.dist=gap
				a.best=q
			if gap>=2.67+.86*(1.+sin(s.phase)) or a.age>4.1 and gap>1.18:
				a.at=q
				return true
	if m.walk.stuck>.085 or a.age>1.58*(a.turn+1):
		a.turn+=1
		a.dir=_bearing(j,s,a.turn)
		m.walk.turn_back()
	if a.age>6.5 or m.walk.steps.size()>51 or s.at.distance_squared_to(s.pet)>7.*7.:
		# A tight islet may only have room close to the existing nest.
		# Never spawn a cache at a rejected point or keep blocking gifts.
		if a.best.is_finite() and a.best.distance_squared_to(s.at)<1.25 and Paths.line(j.r,s.at+U*.43,a.best+U*.34):
			a.at=a.best
			return true
		_motion.erase(k)
		pending.erase(k)
		m.walk.turn_back()
		m._home=true
		j.persist()
		return false
	m.intent="lead"
	m.face=a.dir
	m.walk.travel(j,s,s.at+a.dir,m.PACE[w.zone]*1.25,dt)
	return true

func reveal(j,w,d):
	var k=d.get("slot")
	if not valid(j,w,k,d.get("at"),d.get("aid")) or claimed&(1<<int(k/3)) or open.has(k):return false
	pending.erase(k)
	open[k]=[d.at,d.aid]
	j.dispatch.bait.cue(j,"rustle",d.at+U*.24,"post_chime")
	return true

func target(slot):
	return open[slot][0]+U*.118

func clear(j,w,origin,q):
	# Camera rays include a 20 cm floor margin. A letter lies below
	# that margin; still test the full solid line to the real seal.
	return w.clear_path(j.r,origin,q+U*.135) and Paths.line(j.r,origin,q)

func reaches(j,w,slot,feet):
	if not open.has(slot) or not w._by_slot.has(slot):return false
	var hand=feet+U*1.07
	var q=target(slot)
	return hand.distance_squared_to(q)<=2.38*2.38 and clear(j,w,hand,q)

func picked(j,k):
	if not open.has(k):return false
	claimed|=1<<int(k/3)
	var q=target(k)
	open.erase(k)
	j.dispatch.bait.cue(j,"seal",q)
	return true

func authorize(j,w,who,d):
	var slot=d.key-OFFSET
	var actor=d.get("body",j.players[who])
	if actor.down or actor.done or actor.lost or j.rides.has(who) or not reaches(j,w,slot,actor.p):return false
	var item=open[slot][1]
	if j._qty(who,item)>=99 or not d.get("kind") is int or d.kind<0 or d.kind>4:return false
	var op=j._op(item,1,"gather")
	op.merge({"wrap":21. if d.kind else 0.,"kind":d.kind,"stage":j.r.stage,"pet":false,"startle":false})
	j._broadcast(who,"gather",{"key":d.key},{who:op})
	return true

func take(j,w,k):
	if not w._valid(j) or not reaches(j,w,k,j.me.p):return false
	var d=j.dispatch
	var item=open[k][1]
	var kind=d.active_kind() if not d.cast.away() else 0
	if j.me.count(item)>=99:return false
	if j.crew!=null:return j.command("gather",{"key":k+OFFSET,"kind":kind})
	var before=[j.book.slot,j.autosave,j.me.stam,d.wrap,open[k],claimed]
	var q=target(k)
	j.me.add(item)
	if kind and d.integrity>0.:d.wrap=maxf(d.wrap,21.)
	open.erase(k)
	claimed|=1<<int(k/3)
	if j.me.max_stam()<=0. or not j.persist():
		j.me.add(item,-1)
		j.book.slot=before[0]
		j.autosave=before[1]
		j.me.stam=before[2]
		d.wrap=before[3]
		open[k]=before[4]
		claimed=before[5]
		return false
	d.bait.cue(j,"seal",q,"stamp")
	j.refresh.emit()
	return true
