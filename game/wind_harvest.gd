extends RefCounted
## A cut fruit is removed from the live shrub, just like a hand harvest.
## The shrub and dropped fruit live in a single Journey snapshot. Nothing
## here consults a prepared route, resets a picked bit or rolls stage RNG.
const U=Vector3.UP
const SIDE=Vector3(1,0,1)
const TOSS_LIMIT=30.
var shaken=-1
var delay=0.
var _scan=.25
var _spent=0
# At most one successful report per harvested plant, scoped to this leg.
var _struck={}

func restore(data):
	if not data is Dictionary:return
	if data.get("seen") is int and data.seen>=0 and data.seen<16:_spent=data.seen

func snapshot()->Dictionary:return {"seen":_spent}

func shed(j,b,s,gust:bool):
	# A fall should never draw a second fruit flying to someone's hand.
	s.gather=0.
	s.detached_at=j.clock
	if gust:_spent|=1<<int(s.slot/3)
	if shaken==s.slot:shaken=-1
	b.cue(j,"pluck",s.root_hit,"twig")

func _detach(j,b,s,impulse:Vector3,gust:=false)->bool:
	if j.get("crew")!=null and j.id!=1:return false
	var w=j.wildlings
	if not b.room() or not w.available(s,false):return false
	var q=s.root_hit
	var id=w.CROP[w.zone]
	var x=b.release(j,id,q,impulse)
	if x==null:return false
	x.bruised=true
	# The host owns the loose fruit. The existing harvest serialises
	# removal of the crop against a hand, another strike or a gust.
	b._dirty=true
	if j.get("crew")!=null:
		j._broadcast(1,"gather",{"key":s.slot*2,"seal":false,"point":q,"startle":gust})
	else:
		w.mask|=1<<(s.slot*2)
		shed(j,b,s,gust)
	return true

# A swept hit can lie between two ordinary pictures 100 ms apart. Use
# the thrower's picture at the moment of contact, including the short
# segment's nearest point. The normal snapshot remains unchanged.
func confirm(j,who:int,view,hit):
	if j.id!=1 or who==1 or not j.players.has(who) or not hit is Array or hit.size()!=3:return
	if not hit[0] is int or not hit[1] is int or not j._vec(hit[2]):return
	var b=j.dispatch.bait
	var s=j.wildlings._by_slot.get(hit[0])
	var point:Vector3=hit[2]
	if s==null or not j.wildlings.available(s,false) or not b.room():return
	if point.distance_squared_to(s.root_hit)>.43*.43 or not b.unobstructed(j.r,point,s.root_hit):return
	var uid=(who<<32)|hit[1]
	if _struck.has(uid) or j.crew._busy.has(uid):return
	for row in view[5]:
		if row[0]!=hit[1] or row[1]<=0 or row[6]:continue
		var v:Vector3=row[3]
		if v.length_squared()<5.76 or v.length_squared()>1024.1 or row[5]>3.2:continue
		if row[2].distance_squared_to(point)>1.74*1.74 or not b.unobstructed(j.r,row[2],point):continue
		if _detach(j,b,s,v.limit_length(5.)*.38+U*2.12):_struck[uid]=true
		break

func brush(j,b,x,from:Vector3):
	if x.bruised or x.woken or not b.room() or j.wildlings==null:return
	var body=x.body
	if body.item<=0 or body.age>3.2 or body.velocity.length_squared()<5.76:return
	for s in j.wildlings.sites:
		if not j.wildlings.available(s,false) or absf(s.root_hit.z-body.point.z)>1.7:continue
		var q=Geometry3D.get_closest_point_to_segment(s.root_hit,from,body.point)
		if q.distance_squared_to(s.root_hit)>.43*.43 or not b.unobstructed(j.r,q,s.root_hit):continue
		if j.get("crew")!=null and j.id!=1:
			j.crew._emit(j,1,"trail",{"view":j.crew._picture(j),"brush":[s.slot,x.id,q]},true)
		elif not _detach(j,b,s,body.velocity.limit_length(5.)*.38+U*2.12):continue
		x.bruised=true
		body.kick(-body.velocity*.48+U*.83)
		break

func _force(j)->float:
	var r=j.r
	if r.weather in [2,9]:return 1.
	if r.weather in [1,5,8]:return clampf(absf(r.wind(j.clock))*.66+.37,0.,1.)
	return 0.

func _observer(j,s,part:int,pos:Vector3,cp:int,sight:bool)->bool:
	if int(cp/j.r.length)!=part:return false
	var gap=pos.distance_squared_to(s.root)
	if gap<1.5*1.5 or gap>7.4*7.4:return false
	return not sight or j.dispatch.bait.unobstructed(j.r,s.root_hit,pos+U)

func _ripe(j,w,s,sight:=false)->bool:
	var part=int(s.slot/3)
	if _spent&(1<<part) or not w.available(s,false):return false
	var p=j.me
	var here=p.down<=0. and not p.lost and not p.did_finish and _observer(j,s,part,p.p,p.cp,sight)
	if not here and j.get("crew")!=null:
		for who in j.players:
			if who==j.id:continue
			var a=j.players[who]
			if not a.down and not a.lost and not a.done and _observer(j,s,part,a.p,a.cp,sight):
				here=true
				break
	return here and j.r.roof(s.root_hit)>=s.root_hit.y+80.

func tick(j,b,dt:float):
	var w=j.wildlings
	if w==null:return
	_scan-=dt
	if shaken<0 and _scan>0.:return
	var gust=_force(j)
	if shaken>=0:
		var found=false
		for s in w.sites:
			if s.slot!=shaken:continue
			if gust<.37 or not _ripe(j,w,s):break
			found=true
			delay-=dt
			if delay<=0.:
				var wind=preload("res://lee_air.gd").flow(j.r,s.root_hit,j.r.wind(j.clock))
				var impulse=Vector3(wind,1.65,cos(s.phase)*.78)
				_detach(j,b,s,impulse,true)
				found=false
			break
		if not found:
			shaken=-1
			_scan=2.3
		return
	_scan=.27
	if not b.room() or gust<.77 or j.r.mode==0:return
	for s in w.sites:
		var wave=fposmod(j.clock*.17+s.phase,1.)
		if wave>.175 or not _ripe(j,w,s,true):continue
		if j.r.weather not in [2,9] and preload("res://lee_air.gd").exposure(j.r,s.root_hit,j.r.wind(j.clock))<.46:continue
		shaken=s.slot
		delay=1.46
		b.cue(j,"leaf",s.root_hit,"nf_leaf")
		break

func _season(j,b,x,a,with_id:int,source:String)->bool:
	var land=j.r.living
	if a.until>j.clock:return false
	var food=b.mix(x.body.item,with_id,source)
	if food==0:return false
	var dough=b.Body.new()
	dough.launch(j,food,x.body.point,U*1.96)
	if dough.lost:return false
	var result=b._empty(b._uid(),dough)
	result.bruised=true
	result.swept=true
	b.slots[b.slots.find(x)]=result
	land._wake(a,j.clock,32.)
	a.change=1.
	b._dirty=true
	j.book.mark("cook")
	b.cue(j,"frost" if source=="snow" else "cook",dough.point,"sizzle" if source=="ember" else "pour")
	return true

func touch(j,b,x):
	var land=j.r.living
	if land==null or x.swept:return
	var body=x.body
	if body.item==0 or body.lava:return
	if b.line!=null and x.id==b.line.hook:return
	# An untouched shelf cannot change under a sleeping object. Waking
	# the body invalidates the negative lookup before any new collision.
	if body.resting and x.rest_site==body.point:return
	x.rest_site=body.point if body.resting else Vector3.INF
	var area=land._find(j.r,body.point,b.Body.HEIGHT)
	if area<0:return
	var a=land.sites[area]
	var t=j.clock
	var id=body.item
	x.swept=true
	match j.r.zone:
		0,6,7:
			# Dry salt beds and the cool mouth of a desert salt cave
			# supply one pinch, then need the next crystallisation cycle.
			if body.wet or not land.dry(j.r,a,t):return
			if j.r.zone==7 and j.r.weather in [6,8] and not land.in_shadow(j.r,a.p):
				if not b.fieldwork.near(b,j,"dew",body.point):return
			if _season(j,b,x,a,18,"ember"):return
			if j.r.zone==6 and land.rise(j.r,a,t)>.51:
				body.kick(U*6.35)
				b.cue(j,"splash",body.point,"pour")
		1:
			if _season(j,b,x,a,21,"snow"):return
			if body.grounded and j.r.weather not in [6,8]:
				body.kick(-body.velocity)
				b.cue(j,"wax",body.point,"nf_wax")
		2:
			a.change=1.
			land._charge(a,t,6.25)
			b.cue(j,"leaf",body.point,"nf_leaf")
			if j.r.weather in [2,9] and id==26:_season(j,b,x,a,25,"ember")
		3:
			if a.until>t:return
			var severe=body.impact>10. or id in [2,17,27,44,50,52,54,57] and body.impact>5.85
			if not severe and _season(j,b,x,a,28,"snow"):return
			if severe or id in [2,27,44,50,52,54,57]:
				land._wake(a,t,17.)
				a.stress=1.
				body.kick(U*1.25)
				b.cue(j,"snow",body.point,"nf_collapse")
				b._dirty=true
		4:
			if id in [29,47,48]:
				land._charge(a,t,13.)
				b._remove(x)
				b.cue(j,"dawn",body.point,"post_chime")
		5:
			if id in [5,22,47] or land.rise(j.r,a,t)>.66:
				land._charge(a,t,5.)
				body.kick(Vector3(j.r.wind(t)*.62,6.8,0))
				b.cue(j,"wind",body.point,"kite_snap")
		8:
			land._charge(a,t,6.4)
			body.kick(U*6.1)
			b.cue(j,"mushroom",body.point,"nf_cap")
		9:
			if id in b.Cold and a.until<=t:
				a.pulse=t+7.8
				land._wake(a,t,17.)
				b._remove(x)
				b.cue(j,"steam",body.point,"nf_quench")
		10:
			if id in [2,48]:
				land._charge(a,t,5.45)
				b.cue(j,"storm",body.point,"nf_spark")
				if id==48:b._remove(x)
