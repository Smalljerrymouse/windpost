extends RefCounted
## A good delivery leaves real, local signs of the recipient's work. All
## records are projections of PostRoute's validated camp receipts. Do not
## save a second ledger, issue inventory, or touch the generation stream.
const Sites=preload("res://reply_layout.gd")
const TITLE="reply_awnings"
const TONES=[1.,.91,1.18,.79,.94,1.31,.82,.96,.75,1.42]
var stations=[]
var _seen=-1
var _fold=0.

static func shelter(p,r,base:int)->int:
	return cover_at(p.p,r,base) if p.solo_footwork else base

static func cover_at(point:Vector3,r,base:int)->int:
	# Existing shelter, terrain shade and regional effects take precedence.
	if base!=-1 or not r.has_meta(TITLE):return base
	for q:Vector3 in r.get_meta(TITLE):
		var off:Vector3=point-q
		if absf(off.y)<.91 and off.x*off.x+off.z*off.z<=1.02*1.02:return 1
	return base

func setup(j):
	# Also support reusing a prebuilt chart on loading, without preserving
	# the last courier's awnings or treating restored receipts as arrivals.
	stations.clear()
	_seen=-1
	_fold=0.
	if j.r.has_meta(TITLE):j.r.remove_meta(TITLE)
	_sync(j,false)

func _sync(j,live:bool):
	var d=j.dispatch
	if d==null or j.aboard:return
	var here=mini(4,int(j.me.cp/j.r.length))
	var roofs=PackedVector3Array()
	for s in stations:
		if s.kind==d.PLAN and not s.rest.is_empty():roofs.append(s.rest.p)
	for i in here:
		var row=d.receipts.get(i)
		# Reinstate only accepted, usable goods, matching reply()'s threshold.
		if not row is Array or row.size()!=2 or not row[0] is int or not row[1] is int:continue
		if row[1]<70 or row[1]>100 or not d.offers(i).has(row[0]):continue
		if row[0]==d.NEST:continue # The living parcel has its own perch.
		var exists=false
		for old in stations:
			if old.part==i+1:exists=true
		if exists:continue
		var rest=Sites.field(j,i+1)
		var item={"part":i+1,"kind":row[0],"camp":Sites.camp(j.r,i+1),"rest":rest,
			"arrived":j.clock if live else -10.,"using":false,"warning":false,
			"strike":-25.,"alert":-1,"pitch":1.,"from_rest":false}
		stations.append(item)
		if row[0]==d.PLAN and not rest.is_empty():roofs.append(rest.p)
	if not roofs.is_empty():j.r.set_meta(TITLE,roofs)
	_seen=d.receipts.size()

static func _beside(p,place:Dictionary)->bool:
	if place.is_empty():return false
	var d:Vector3=p.p-place.p
	return absf(d.y)<=.72 and d.x*d.x+d.z*d.z<=place.radius*place.radius

func tick(j,dt:float):
	var d=j.dispatch
	if d==null or j.aboard:return
	if _seen!=d.receipts.size():_sync(j,true)
	if stations.is_empty():return
	for s in stations:s.using=false
	var p=j.me
	if p.did_finish or p.lost or p.carried_by or p.down>0. or j.cables.riding:
		_fold=0.
		return
	var part=int(p.cp/j.r.length)
	var idle=p.ground>=0 and p.wall<0 and p.rope<0 and not p.on_bridge and p.quiet_stance>.55 and p.water<=.02 and p.basin_time<=0.
	var preparing=false
	for s in stations:
		if s.part!=part:continue
		if s.kind==d.CHIME:
			_listen(j,s)
			continue
		if not idle:continue
		var local=_beside(p,s.camp)
		if s.kind==d.PLAN:
			# The camp workbench prepares a single fold for the next parcel.
			# The trail canopy goes through Exposure and the usual rest check.
			if local and d.origin==part and not d.cast.away() and not d.ready and d.integrity>0. and d.wrap<=0. and d.cooldown<=0.:
				if not d._last_fold.is_finite() or d._last_fold.distance_squared_to(s.camp.p)>36.:
					preparing=true
					_fold+=dt
					s.using=true
					if _fold>=2.45:
						d.ready=true
						d._last_fold=s.camp.p
						j.sound.emit("stamp")
		elif s.kind==d.ICE and (local or _beside(p,s.rest)):
			# Drinking only while stationary. No spare bottles, no repair or
			# standing immunity. Cooling a spent wrap shortens the remaining
			# wait, without prolonging protection or changing a mail reward.
			s.using=true
			p.heat=maxf(0.,p.heat-10.*dt)
			if d.origin==part and not d.cast.away() and d.wrap<=0. and d.integrity>0.:
				d.cooldown=maxf(0.,d.cooldown-dt)
	if not preparing:_fold=0.

func _listen(j,s):
	var r=j.r
	var camp=j.me.p.distance_squared_to(s.camp.p)
	var rest=INF if s.rest.is_empty() else j.me.p.distance_squared_to(s.rest.p)
	var distance=minf(camp,rest)
	s.from_rest=rest<camp
	if distance>18.*18.:
		s.alert=-1
		s.warning=false
		return
	var next=r.forecast if r.front_length>0. and r.change_in<=6. and r.forecast!=r.weather else -1
	# A coast still has a tide even on a chart without rotating fronts.
	if next<0 and r.shore() and r.sea_level(j.clock+2.)>-1.05 and r.sea_level(j.clock)<-1.05:next=4
	var rush=absf(r.wind(j.clock+1.6))
	if next<0 and rush>1.42 and rush>absf(r.wind(j.clock))+.32:next=1
	s.warning=next>=0
	var event=s.warning and s.alert!=next
	var elapsed=j.clock-s.strike
	if (event and elapsed>=1.25) or (distance<11.*11. and elapsed>=15.):
		s.strike=j.clock
		s.alert=next
		s.pitch=TONES[next if s.warning else r.weather]*(1.14 if s.warning else .94)
	elif not s.warning:s.alert=-1
