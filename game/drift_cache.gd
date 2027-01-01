extends RefCounted
## The ground is an inventory owner. A slot has exactly one physical body.
## IDs, rather than array indices, survive sorting, cooking and touch-up.
const Body=preload("res://kinetic_body.gd")
const Kitchen=preload("res://drift_kitchen.gd")
const Cast=preload("res://post_cast.gd")
const PathCheck=preload("res://lan_paths.gd")
const Up=Vector3.UP
const Flat=Vector3(1,0,1)
const LIMIT=3
const MAX_ID=100000000
const EXPIRE=85.
var kitchen=Kitchen.new()
var slots=[]
var reserved={}
var _serial=0
var _leg=[]
var _next=0
var _dirty=false
var _wait=0.
var _gap=0.
var puff=0.
var effect=""
var contact_sound=""
var spot=Vector3.ZERO
var flashes=[]
var colour_zones=[]
var aiming=false
var item=0
var line=null

func serial()->int:return _serial
static func throwable(i:int)->bool:return Kitchen.throwable(i)
static func mix(a:int,b:int,source:String)->int:return Kitchen.mix(a,b,source)

func by_id(key:int):
	for slot in slots:
		if slot.id==key:return slot
	return null

func room()->bool:
	var n=0
	for slot in slots:
		if slot.body.item!=0:n+=1
	return n+reserved.size()<LIMIT

func _uid()->int:
	_next=_next%MAX_ID+1
	while by_id(_next)!=null:_next=_next%MAX_ID+1
	return _next

func _empty(key:int,b)->Dictionary:
	return {"id":key,"body":b,"held":0.,"pan":-1,"probed":false,"bruised":false,
		"woken":false,"touched":false,"relayed":false,"pinned":false,"heated":0.,"soak":0.,"swept":false,"rest_site":Vector3.INF,"pair":0.,"peer":-1,"from":b.point}

func release(j,i:int,q:Vector3,v:Vector3):
	if i>0 and (not throwable(i) or not room()):return null
	if i==0:
		for s in slots:
			if s.body.item==0:return null
	var b=Body.new()
	b.launch(j,i,q,v)
	if b.lost:return null
	var s=_empty(_uid(),b)
	slots.append(s)
	return s

func _safe_count(x,upper:float)->bool:
	return (x is int or x is float) and is_finite(x) and x>=0. and x<=upper

func setup(j,saved):
	kitchen.setup(j.r)
	_leg=[j.r.code,j.r.stage,j.r.terrain_seed]
	if not saved is Dictionary or saved.get("leg")!=_leg or saved.get("version")!=1:return
	if saved.get("next") is int and _safe_count(saved.next,MAX_ID):_next=saved.next
	if saved.get("serial") is int and _safe_count(saved.serial,MAX_ID):_serial=saved.serial
	var batch=saved.get("items")
	if batch is Array and batch.size()<=LIMIT+1:
		for row in batch:_load_one(j,row)
	line=preload("res://drift_line.gd").resume(j,self,saved.get("line"))
	var patches=saved.get("patches")
	if patches is Array and patches.size()<=4:
		for x in patches:
			if not x is Dictionary or not x.get("type") in ["powder","hearth","wind","dew"]:continue
			if not x.get("p") is Vector3 or not Body.Field.inside(j.r,x.p):continue
			if not _safe_count(x.get("left"),22.) or not x.get("n") is Vector3 or not x.n.is_finite() or absf(x.n.length_squared()-1.)>.015:continue
			colour_zones.append({"type":x.type,"p":x.p,"n":x.n,"left":float(x.left)})

func _load_one(j,row):
	if not row is Dictionary or not row.get("id") is int or row.id<1 or row.id>MAX_ID or by_id(row.id)!=null:return
	if not row.get("body") is Dictionary:return
	var b=Body.new()
	if not b.restore(j,row.body):return
	if b.item==0:
		for other in slots:
			if other.body.item==0:return
	elif not throwable(b.item) or not room() or b.age>EXPIRE:return
	var s=_empty(row.id,b)
	for key in ["held","heated","soak"]:
		if _safe_count(row.get(key),99999.):s[key]=float(row[key])
	for key in ["probed","bruised","woken","swept","touched","relayed"]:s[key]=row.get(key)==true
	s.pinned=b.item==0 and row.get("pinned")==true and (b.grounded or b.resting)
	var pan=row.get("pan")
	# Raw tools bypass the lid. A hot recipe may itself yield a tool (chalk).
	var plated=b.item not in Kitchen.GEAR or s.bruised and b.item in Kitchen.HOT
	if pan is int and pan>=0 and pan<kitchen.fires.size() and b.item>0 and plated and b.point.distance_squared_to(kitchen.fires[pan]+Up*1.13)<.09:
		for old in slots:
			if old.pan==pan:return
		s.pan=pan
	slots.append(s)

func snapshot()->Dictionary:
	var items=[]
	for s in slots+reserved.values():
		var packed=s.body.save()
		if packed.is_empty():continue
		var rec={"body":packed,"id":s.id}
		for key in ["held","heated","soak","probed","bruised","woken","pinned","pan","swept","touched","relayed"]:rec[key]=s[key]
		items.append(rec)
	return {"leg":_leg.duplicate(),"version":1,"serial":_serial,"next":_next,"line":line.snapshot() if line!=null else {},"items":items,"patches":colour_zones.duplicate(true)}

func _remove(s):
	if line!=null:
		if s.id==line.anchor:line=null
		elif s.id==line.hook:line.hook=-1
	slots.erase(s)
	_dirty=true

func cue(j,name:String,at:Vector3,noise:String="",moment:int=-1):
	if j.me.p.distance_squared_to(at)>32.*32.:return
	spot=at
	effect=name
	puff=.56
	# Keep the gameplay contact marker, but play only the specific layer.
	if moment>=0 and "senses" in j:
		j.senses.crew(j,moment,at)
		return
	if flashes.size()>=6:flashes.pop_front()
	flashes.append({"name":name,"at":at,"time":.56})
	if not noise.is_empty() and (_gap<=0. or noise in ["nf_fissure","nf_collapse"] or name in ["feed","feast","mark","cook","seal","gather","catch","rustle"]):
		contact_sound=name
		j.sound.emit(noise)
		contact_sound=""
		_gap=.11

func _advance_fx(dt:float):
	puff=maxf(0.,puff-dt)
	_gap=maxf(0.,_gap-dt)
	_wait=maxf(0.,_wait-dt)
	while not flashes.is_empty() and flashes.front().time<=dt:flashes.pop_front()
	for f in flashes:f.time-=dt

func _checkpoint(j,dt:float):
	# Consecutive environmental changes share a single disk write. Pickups,
	# throws, animal rewards and camp saves always commit immediately.
	if _dirty and _wait<=0. and j.running and not j.aboard:
		_wait=1.3
		if j.persist():_dirty=false

static func unobstructed(r,a:Vector3,b:Vector3)->bool:
	if not a.is_finite() or not b.is_finite() or a.distance_squared_to(b)>17.*17.:return false
	if not PathCheck.line(r,a,b):return false
	var n=ceili(a.distance_to(b)/.13)
	for k in range(1,n):
		if r.camera_blocked(a.lerp(b,float(k)/n)):return false
	return true

func hands(j)->bool:
	if not j.running or j.aboard or j.dispatch==null or j.dispatch.bait!=self or j.cables.riding or aiming or j.dispatch.cast.aiming:return false
	var p=j.me
	return p.solo_footwork and p.down<=0. and not p.lost and not p.did_finish and not p.carried_by and not p.passenger and not j.pending_gift

func within(j,q:Vector3)->bool:
	var a=Cast.hand(j.me)-Up*.09
	if a.distance_squared_to(q)>2.42*2.42:return false
	return unobstructed(j.r,a,q+Up*.052)

# Never top up an item that is already on the courier's line or on
# the same camp apron. Burned, sunken or inaccessible supplies are lost.
func at_halt(p,r)->Dictionary:
	var supplies={}
	var hand=Cast.hand(p)-Up*.09
	for s in slots:
		var b=s.body
		if b.item not in [1,2] or b.lost or b.lava or b.submerged:continue
		var tied=line!=null and s.id in [line.anchor,line.hook]
		if not tied and hand.distance_squared_to(b.point)>3.55*3.55:
			var delta=b.point-r.main[p.cp].p
			if absf(delta.y)>1.8 or (delta*Flat).length_squared()>5.6*5.6:continue
		if unobstructed(r,hand,b.point+Up*.052):supplies[b.item]=1+supplies.get(b.item,0)
	return supplies

func can_touch(j,s)->bool:
	var b=s.body
	if b.lost or b.lava or b.submerged or (line!=null and s.id in [line.hook,line.anchor]):return false
	if s.pan<0 and not s.pinned and not (b.grounded or b.floating or (b.hits>0 and b.velocity.length_squared()<8.)):return false
	return within(j,b.point)

func _grant(j,s)->bool:
	var p=j.me
	var id:int=s.body.item
	if id<=0 or p.count(id)>=99:return false
	var before=[p.stam,j.book.slot,j.autosave]
	var index=slots.find(s)
	if index<0:return false
	p.add(id)
	slots.remove_at(index)
	if p.max_stam()<=0. or not j.persist():
		p.add(id,-1)
		p.stam=before[0]
		j.book.slot=before[1]
		j.autosave=before[2]
		slots.insert(index,s)
		return false
	cue(j,"gather",s.body.point,"pickup")
	j.refresh.emit()
	return true
