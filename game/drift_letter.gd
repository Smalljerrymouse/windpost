extends RefCounted
## The pegged wind letter belongs to a single stretch between two camps.
## It never occupies the paid parcel slot. No postmark is credited at pickup.
const Layout=preload("res://windrack_layout.gd")
const UP=Vector3.UP
enum {HUNG,LOOSE,PINNED,HELD,STRANDED}
var part=0
var mode=HUNG
var uid=0
var stamp=false
var damp=0.
var receipts={}
var sites=[]
var strength=0.
var wind=Vector3.ZERO
var _leg=[]
var _wait=0.
var _watch=0.
var _warned=false
var _calm=false
var _cast=-1
var _near=false
var _dry_left=0.

func rack()->Dictionary:
	for s in sites:
		if s.part==part:return s
	return {}

func mass()->int:return (2 if damp>=.52 else 1) if mode==HELD else 0

func _clear():
	mode=HUNG
	stamp=false
	uid=0
	damp=0.
	strength=0.
	wind=Vector3.ZERO
	_warned=false
	_calm=false
	_watch=0.
	_wait=0.
	_dry_left=0.

func snapshot()->Dictionary:
	return {"leg":_leg.duplicate(),"part":part,"receipts":receipts.duplicate(),"uid":uid,"mode":mode,"damp":damp,"stamp":stamp,"wait":_wait}

func restore(j,b,data):
	part=int(j.me.cp/j.r.length)
	_leg=b._leg.duplicate()
	if data is Dictionary and data.get("leg")==_leg and data.get("part")==part:
		var notes=data.get("receipts")
		if notes is Dictionary:
			for i in part:
				if notes.get(i) is int and notes[i] in [1,2,3,4]:receipts[i]=notes[i]
		if part<4 and data.get("mode") is int:
			var paper=b.by_id(data.uid) if data.get("uid") is int else null
			if paper!=null and paper.body.item==0 and data.mode in [LOOSE,PINNED]:
				uid=paper.id
				mode=PINNED if paper.pinned and data.mode==PINNED else LOOSE
				paper.pinned=mode==PINNED
			elif data.mode==HELD and data.get("uid")==0:mode=HELD
			elif data.mode==STRANDED:
				mode=STRANDED
				_wait=float(data.wait) if b._safe_count(data.get("wait"),12.) else 4.
			if mode!=HUNG:
				stamp=mode==PINNED or mode in [HELD,LOOSE] and data.get("stamp")==true
				if b._safe_count(data.get("damp"),1.):damp=float(data.damp)
	# A missing physical owner is never recreated in a courier's bag.
	for i in range(b.slots.size()-1,-1,-1):
		var s=b.slots[i]
		if s.body.item==0 and s.id!=uid:b.slots.remove_at(i)

func place(j):
	sites=Layout.plan(j)
	_cast=j.dispatch.cast.serial()

func _let_go(j,b,s,v:Vector3)->bool:
	if mode!=HUNG or s.part!=part:return false
	var page=b.release(j,0,s.clip,v)
	if page==null:return false
	uid=page.id
	mode=LOOSE
	b.cue(j,"loose",s.clip,"paper_wing")
	b._dirty=true
	return true

func take(j,b,index:int)->bool:
	var s=rack()
	if mode!=HUNG or s.is_empty() or part!=index or not b.hands(j) or not b.within(j,s.clip):return false
	return _carry(j,b,null,s.clip)

func collect(j,b,x)->bool:
	if x.id!=uid or x.body.item!=0 or mode not in [PINNED,LOOSE] or not b.within(j,x.body.point):return false
	if j.me.lost or j.me.down>0. or j.me.did_finish or j.me.carried_by:return false
	return _carry(j,b,x,x.body.point)

func _carry(j,b,x,at:Vector3)->bool:
	var d=j.dispatch
	var prior=[uid,mode,d.wrap,j.me.stam,j.book.slot,j.autosave]
	var slot=b.slots.find(x) if x!=null else -1
	if x!=null:
		if slot<0:return false
		b.slots.remove_at(slot)
	mode=HELD
	uid=0
	if stamp and d.active_kind() and not d.cast.away() and d.integrity>0.:d.wrap=maxf(16.,d.wrap)
	d.refresh(j)
	if j.me.max_stam()<=0. or not j.persist():
		uid=prior[0]
		mode=prior[1]
		d.wrap=prior[2]
		if slot>=0:b.slots.insert(slot,x)
		d.refresh(j)
		j.me.stam=prior[3]
		j.book.slot=prior[4]
		j.autosave=prior[5]
		return false
	b.cue(j,"seal" if stamp else "gather",at,"stamp" if stamp else "post_catch")
	j.refresh.emit()
	return true

func pin(j,b,s)->bool:
	if mode!=LOOSE or uid!=s.id or stamp or s.pinned or not s.body.grounded:return false
	s.pinned=true
	s.body.velocity=Vector3.ZERO
	stamp=true
	mode=PINNED
	b.cue(j,"mark",s.body.point,"paw")
	return true

func _lost(j,b):
	var x=b.by_id(uid)
	if x!=null:b._remove(x)
	uid=0
	mode=STRANDED
	stamp=false
	_wait=9.
	b._dirty=true

func arrive(j,b,row:int):
	if part>=4 or row!=(part+1)*j.r.length or j.me.cp!=row:return
	if mode==HELD and not receipts.has(part):
		receipts[part]=1+int(damp>=.52)+2*int(stamp)
		var z=str(j.r.zone)
		j.book.best("wind_read"+z,1)
		if stamp:j.book.best("wind_paw"+z,1)
		if damp>=.52:j.book.best("wind_rain"+z,1)
		j.sound.emit("paw" if stamp else "post_chime")
		b.cue(j,"mark" if stamp else "seal",j.me.p+UP*1.25)
	var paper=b.by_id(uid)
	if paper!=null:b._remove(paper)
	part+=1
	_clear()
	j.dispatch.refresh(j)

func _carry_weather(j,b,dt:float):
	var p=j.me
	if p.down>0. or p.lost or p.did_finish:return
	var was=mass()
	var at=p.p+UP*.63
	var dry=p.under_ledge or p.climate_cover>=0 and p.climate_cover!=7
	var covered=(j.dispatch.wrap>0. and not j.dispatch.cast.away()) or p.climate_guard>0.
	var spray=j.r.living!=null and j.r.living.springs.wet
	var heat=b.kitchen.hearth(at,1.83)>=0 or b.fieldwork.near(b,j,"hearth",at)
	var rate=0.
	if p.water>.08 or p.basin_time>.08:rate=.74
	elif heat:rate=-.53
	elif spray:rate=.24
	elif not dry and j.r.weather in [2,9]:rate=.062 if p.powder<=0. else .016
	elif dry or j.r.weather in [6,8] or p.warm>35.:rate=-.084
	else:rate=-.019
	if rate>0. and covered:rate=0.
	damp=clampf(damp+dt*rate,0.,1.)
	if was!=mass():
		j.dispatch.refresh(j)
		b.cue(j,"splash" if mass()>1 else "steam",at,"paper_wing" if mass()>1 else "nest_tap")
		j.refresh.emit()

func _on_ground(j,b,dt:float):
	var page=b.by_id(uid)
	if page==null or page.body.lost or page.body.lava:
		_lost(j,b)
		return
	var body=page.body
	if body.wet:damp=1.
	elif b.fieldwork.near(b,j,"hearth",body.point):damp=maxf(0.,damp-dt*.56)
	# A stamped corner holds against both wind and the next shower.
	# The print seals the present moisture in, never dries past damage.
	elif mode!=PINNED and j.r.weather in [2,9] and j.r.roof(body.point)>body.point.y+80.:damp=minf(1.,damp+dt*.096)
	if mode==PINNED or (b.line!=null and b.line.hook==page.id):return
	if not body.grounded or body.hits==0 or body.wet or body.age<1.4:return
	# A second gust catches an exposed edge. A paw print holds the corner.
	if strength<.4:_calm=true
	if _calm and strength>.89 and _near and body.age>4. and j.r.roof(body.point)>body.point.y+80.:
		_calm=false
		body.kick(wind*.72+UP*1.7)
		b.cue(j,"loose",body.point,"paper_wing")

func _watch_clip(j,b,s,dt:float):
	var cast=j.dispatch.cast
	if cast.away() and cast.serial()!=_cast and cast.point.distance_squared_to(s.clip)<.64 and b.unobstructed(j.r,s.clip,cast.point):
		_cast=cast.serial()
		if _let_go(j,b,s,s.launch+cast.velocity.limit_length(3.)*.32):return
	for x in b.slots:
		var body=x.body
		if body.item==0 or x.pan>=0 or body.velocity.length_squared()<2.25 or body.point.distance_squared_to(s.clip)>.48*.48:continue
		if not b.unobstructed(j.r,s.clip,body.point):continue
		if _let_go(j,b,s,s.launch+body.velocity.limit_length(5.)*.49):
			body.kick(-body.velocity*.57+UP*.55)
			return
	if not _near:
		_calm=false
		_warned=false
		_watch=0.
		return
	_watch+=dt
	if strength<.38:
		_calm=true
		_warned=false
	if _calm and strength>.48 and not _warned:
		_warned=true
		b.cue(j,"rustle",s.clip,"paper_wing")
	if _calm and _watch>3. and strength>.86:
		_calm=false
		_let_go(j,b,s,s.launch+wind*.46)

func tick(j,b,dt:float):
	if part>=4:return
	if mode==HELD:
		_carry_weather(j,b,dt)
		return
	var s=rack()
	_near=not s.is_empty() and not j.me.lost and j.me.down<=0. and j.me.p.distance_squared_to(s.p)<7.3*7.3
	if not s.is_empty() and j.me.p.distance_squared_to(s.p)<38.*38.:
		var pulse=Layout.pulse(j,s,j.clock)
		strength=pulse.strength
		wind=pulse.velocity
	else:strength=0.
	match mode:
		HUNG:
			if not s.is_empty():_watch_clip(j,b,s,dt)
		STRANDED:
			_wait-=dt
			if _wait<=0.:
				_clear()
				damp=.79
				if _near:b.cue(j,"loose",s.clip,"post_call")
				b._dirty=true
		LOOSE,PINNED:_on_ground(j,b,dt)
