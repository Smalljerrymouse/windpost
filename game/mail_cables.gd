extends RefCounted
## A single winch runs both ways. The host resolves requests and tells the
## party the start time and direction. Each peer samples that same curve.
## No physics nodes, per-tick requests or airborne saves are required.
const R=preload("res://ridge.gd")
const Paths=preload("res://lan_paths.gd")
const Ground=preload("res://island_ground.gd")
const LIFT=.45
const HEIGHT=3.20
const CARRIER=2.20
const SAG=.60
const RANGE=2.45
const SPEED=6.15
const RETURN_SPEED=21.
var list:Array=[]
var riding=false
var progress=0.
var _owner
var _seats={}
var _request=-1
var _waiting=-1.
var _again=-1.
var prompt:String:
	get:
		var id=nearby()
		if id<0:return ""
		var h=list[id]
		var at_b=_side(h,_owner.get_ref().me.p)==1
		if not h.open:return "架设邮索" if at_b else "查看邮索"
		if h.rider:return "邮索在途"
		return "坐索返回" if at_b else "坐索过谷"

static func _side(h:Dictionary,p:Vector3)->int:
	if p.distance_squared_to(h.a)<=RANGE*RANGE:return 0
	if p.distance_squared_to(h.b)<=RANGE*RANGE:return 1
	return -1

static func _end(h:Dictionary,side:int)->Vector3:
	return h.b if side==1 else h.a

static func _safe_station(r,part:int,p:Vector3)->bool:
	if not Paths.footing(r,p) or r.footing(p).y<.8 or r.roof(p)<p.y+3.65:return false
	if not Ground.basin(r,part):return true
	return Ground.usable(r,part,p) and Ground.fits(r,part,p,1.15,10)

static func _sag(r,a:Vector3,b:Vector3)->float:
	# A rising cable may pass just over the near lip of the higher cap.
	# Tension it until all three sweeps have at least 11 cm of clearance.
	var n=ceili(a.distance_to(b)/.14)
	var side=Vector3.UP.cross(b-a).normalized()*.55
	var sag=SAG
	for i in range(n+1):
		var f=float(i)/n
		var p=a.lerp(b,f)
		var shape=4.*f*(1.-f)
		for s in [-1,0,1]:
			var q=p+side*s
			var ground=r.height_at(q.x,q.z)
			if r.tors!=null:ground=maxf(ground,r.tors.highest(q.x,q.z))
			var free=q.y+HEIGHT-CARRIER-ground-.11
			if free<0.:return -1.
			if shape>.0001:sag=minf(sag,free/shape)
			if r.roof(q+Vector3.UP*(HEIGHT-CARRIER-SAG*shape))<q.y+HEIGHT+.38:return -1.
	return floorf(sag*100.)*.01

static func _plan(r,part:int,id:int,source:Dictionary)->Dictionary:
	var a=source.get("a")
	var b=source.get("b")
	if not a is Vector3 or not b is Vector3:return {}
	if not Paths.inside_map(r,a) or not Paths.inside_map(r,b):return {}
	var distance=a.distance_to(b)
	if distance<7. or distance>48. or absf(a.y-b.y)>distance*.5:return {}
	if not _safe_station(r,part,a) or not _safe_station(r,part,b):return {}
	var sag=_sag(r,a,b)
	if sag<0.:return {}
	return {"id":id,"part":part,"a":a,"b":b,"sag":sag,"distance":distance,
		"seconds":distance/SPEED,"open":false,"rider":0,"serial":0,
		"at":-10.,"from":1.,"side":1,"wait":0.,"origin":b,"age":0.}

func setup(j,state:Variant):
	_owner=weakref(j)
	list=[]
	_seats.clear()
	riding=false
	progress=0.
	_request=-1
	_waiting=-1.
	_again=-1.
	if j.aboard or not R.is_extended(j.r.code):return
	for k in j.r.walls.size():
		var source=j.r.walls[k].get("mail_cable",{})
		if not source is Dictionary or source.is_empty():continue
		var h=_plan(j.r,k,list.size(),source)
		if h.is_empty():continue
		list.append(h)
	if not state is Array or state.size()>4:return
	for row in state:
		if not row is Array or row.size()!=3 and row.size()!=9:continue
		if not row[0] is int or row[1] not in [0,1] or not row[2] is int or row[2]<0:continue
		for h in list:
			if h.part!=row[0] or h.open:continue
			h.open=true
			h.side=row[1]
			h.from=float(h.side)
			h.serial=row[2]
			if row.size()==9 and j.id!=1:
				var who=row[3]
				if not who is int or who==j.id or who<0 or _seats.has(who):continue
				if not j._number(row[4]) or not j._number(row[5]) or row[5]<0. or row[5]>1.:continue
				if not j._vec(row[6]) or row[7] not in [0,1] or not j._number(row[8]):continue
				if row[8]<0. or row[8]>3. or row[4]>j.clock+.2 or row[4]<j.clock-15.:continue
				if who>0 and _side(h,row[6])!=row[7]:continue
				_begin(h,who,row[4],row[5],row[6],row[7],row[8])

func snapshot(live:bool=false)->Array:
	var state=[]
	for h in list:
		if not h.open:continue
		var row=[h.part,h.side if not h.rider else 0,h.serial]
		if live and (h.rider or h.age<h.wait):
			row.append_array([h.rider,h.at,h.from,h.origin,h.side,h.wait])
		state.append(row)
	return state

func busy(who:int)->bool:
	return _seats.has(who)

func _begin(h:Dictionary,who:int,when:float,from:float,p:Vector3,side:int,wait:float):
	h.rider=who
	h.at=when
	h.from=from
	h.side=side
	h.wait=wait
	h.origin=p
	h.age=0.
	if who:_seats[who]=h.id

func forget(who:int):
	if not busy(who):return
	var h=list[_seats[who]]
	_seats.erase(who)
	var j=_owner.get_ref()
	var now=j.clock if j!=null else h.at+h.age
	var from=position_on(h)
	_begin(h,0,now,from,h.a,0,h.distance*from/RETURN_SPEED)
	if j!=null and who==j.id:
		riding=false
		progress=0.

static func _free(j,who:int,actor:Dictionary)->bool:
	if actor.is_empty() or actor.down or actor.done or actor.get("lost",false) or actor.get("bridge",false):return false
	if actor.s in ["sit","climb","pulled","rope","slide"] or j.rescue.awaiting(who) or j._occupied(who):return false
	return j._stable(actor)

static func _boarding_path(r,origin:Vector3,dock:Vector3)->bool:
	if not Paths.hands(r,origin,dock):return false
	for i in range(1,22):
		var u=i/21.
		var p=origin.lerp(dock,u)+Vector3.UP*(HEIGHT-CARRIER)*u
		if not Paths.clear_feet(r,p) or r.roof(p)<p.y+1.81:return false
	return true

func nearby()->int:
	if list.is_empty() or riding or _owner==null:return -1
	var j=_owner.get_ref()
	if j==null or not j.running or j.aboard or j.clock<_waiting or j.me.down>0 or j.me.lost or j.me.did_finish or j.me.carried_by or j.me.assist_time>0.:return -1
	for h in list:
		if _side(h,j.me.p)>=0:return h.id
	return -1

func declined(req:int):
	if req!=_request:return
	_request=-1
	_waiting=-1.

func interact(id:int=-1)->bool:
	var n=nearby()
	if n<0 or (n!=id and id!=-1):return false
	var j=_owner.get_ref()
	if _again>j.clock:return false
	_again=j.clock+.27
	var h=list[n]
	var side=_side(h,j.me.p)
	if not h.open and side!=1:
		j.notice.emit("对岸的锁扣还没解开")
		return false
	if h.rider:
		j.notice.emit("等队友落地后，再呼叫滑车")
		return false
	if j.me.passenger:
		j.notice.emit("请先放下背上的队友，邮索每次坐一人")
		return false
	if not _free(j,j.id,j.my_data()):
		j.notice.emit("请在邮索桩旁站稳")
		return false
	if j.id!=1:
		_waiting=j.clock+1.6
		_request=j._request+1
	var ok=j.command("cable",{"line":n,"side":side,"unlock":not h.open,"serial":h.serial})
	if not ok:declined(_request)
	return ok

func allow(j,who:int,d:Dictionary)->bool:
	var index=d.get("line")
	var side=d.get("side")
	if not index is int or index<0 or index>=list.size() or side not in [0,1]:return j._reject(who,d)
	var h=list[index]
	if h.rider or h.serial!=d.get("serial") or d.get("unlock")!=not h.open:
		return j._reject(who,d,"邮索状态已更新，等滑车停稳后再试")
	if not h.open and side!=1:return j._reject(who,d,"邮索还没架好")
	var person=j.players[who]
	var submitted=d.get("body",person)
	if not _free(j,who,person) or not _free(j,who,submitted) or _side(h,submitted.p)!=side or _side(h,person.p)!=side:
		return j._reject(who,d,"在邮索桩旁站稳，每次只坐一人")
	var dock=_end(h,side)
	if not _boarding_path(j.r,submitted.p,dock):
		return j._reject(who,d,"靠近两根桩之间的踏板再试")
	var take_side=side if h.open else 0
	var from=position_on(h)
	var data={"line":index,"at":j.clock,"from":from,"p":submitted.p,"side":take_side,"serial":h.serial+1,"req":d.get("req",0)}
	j._broadcast(who,"cable_ride" if h.open else "cable_open",data)
	return true

func apply(j,d:Dictionary)->bool:
	var idx=d.get("line")
	if not idx is int or idx<0 or idx>=list.size() or d.get("side") not in [0,1]:return false
	if not j._number(d.get("at")) or not j._number(d.get("from")) or d.from<0. or d.from>1.:return false
	if not j._vec(d.get("p")) or not d.get("serial") is int:return false
	var h=list[idx]
	var opening=d.event=="cable_open"
	if d.serial<=h.serial or opening==h.open or _side(h,d.p)!=(1 if opening else d.side):return false
	if h.rider:
		# A late local clock must not leave the last courier hovering above
		# the landing when the host accepts a new departure.
		_land(j,h)
	if d.actor==j.id:declined(d.get("req",-1))
	h.serial=d.serial
	h.open=true
	var delay=h.distance*absf(d.from-d.side)/RETURN_SPEED
	_begin(h,0 if opening else d.actor,d.at,d.from,d.p,d.side,delay)
	if opening:
		j.detail.emit(j.player_name(d.actor)+" 架好了邮索 · 两岸都可呼叫滑车")
		j.sound.emit("stamp")
		if j.id==1:j.persist()
	else:
		j.offers.erase(d.actor)
		for peer in j.offers.keys():
			if j.offers[peer].actor==d.actor:j.offers.erase(peer)
		if d.actor==j.id:
			if j.me.lost or j.me.down>0. or j.me.carried_by or j.me.did_finish or j.me.p.distance_squared_to(d.p)>9.:
				j.command("cable_cancel",{"line":idx,"serial":h.serial})
				forget(j.id)
				return false
			riding=true
			progress=0.
			_attach(j.me)
			j.sound.emit("rope")
			j.detail.emit("滑车正在过来" if delay>.22 else ("乘邮索返回" if h.side else "坐稳了，出发"))
	j.refresh.emit()
	return true

func cancel(j,who:int,d:Dictionary)->bool:
	if not busy(who):return false
	var h=list[_seats[who]]
	if d.get("line")!=h.id or d.get("serial")!=h.serial:return false
	j._broadcast(who,"cable_cancel",{"serial":h.serial})
	return true

func release(j,who:int,serial:Variant):
	if not busy(who):return
	var h=list[_seats[who]]
	if h.serial!=serial:return
	forget(who)
	if who==j.id:j.notice.emit("未能登座，请重新靠近邮索桩")

static func _attach(p):
	p._reset_wall()
	p.ground=-1
	p.wall=-1
	p.on_bridge=false
	p.rope=-1
	p.reach_time=0.
	p.assist_time=0.
	p.kite=0.
	p.balloon=0.
	p.mantle=0.
	p.coy=0.
	p.buffered=0.
	p.basin_time=0.
	p.fall_from=p.p.y
	p.state="sit"
	p.v=Vector3.ZERO

static func position_on(h:Dictionary)->float:
	if h.wait>.001 and h.age<h.wait:
		return lerpf(h.from,float(h.side),smoothstep(0.,h.wait,h.age))
	if not h.rider:return float(h.side)
	var t=smoothstep(0.,h.seconds,h.age-h.wait-LIFT)
	return (1.-t) if h.side else t

static func wire(h:Dictionary,t:float)->Vector3:
	return h.a.lerp(h.b,t)+Vector3.UP*(HEIGHT-h.sag*4.*t*(1.-t))

static func rider_pos(h:Dictionary)->Vector3:
	var t=h.age-h.wait
	if t<LIFT:
		var target=_end(h,h.side)+Vector3.UP*(HEIGHT-CARRIER)
		return h.origin.lerp(target,smoothstep(0.,LIFT,t))
	if t>LIFT+h.seconds:
		var f=smoothstep(0.,LIFT,t-LIFT-h.seconds)
		return _end(h,1-h.side)+Vector3.UP*(HEIGHT-CARRIER)*(1.-f)
	return wire(h,position_on(h))-Vector3.UP*CARRIER

static func _facing(h:Dictionary)->float:
	var delta=_end(h,1-h.side)-_end(h,h.side)
	return atan2(-delta.x,-delta.z)

func _land(j,h:Dictionary):
	var who=h.rider
	if not who:return
	var point=_end(h,1-h.side)
	var facing=_facing(h)
	_seats.erase(who)
	h.rider=0
	h.side=1-h.side
	h.from=float(h.side)
	h.wait=0.
	if who==j.id:
		var p=j.me
		riding=false
		progress=1.
		_again=j.clock+.42
		if p.lost or p.down>0 or p.carried_by:return
		p.p=point
		p.p.y=maxf(j.r.height_at(point.x,point.z),j.r.upper_floor(point))
		p.face=facing
		p.fall_from=p.p.y
		p.v=Vector3.ZERO
		p.basin_time=0.
		p.slip_timer=0.
		p.invul=maxf(p.invul,1.25)
		p._set_ground(j.r,p.p.y,false)
		p.stable=p.p
		j.sound.emit("land")
		j.send_pose(true)
		j.refresh.emit()
	elif j.players.has(who):
		var body=j.players[who]
		if body.down or body.get("lost",false) or body.done:return
		body.p=point
		body.v=Vector3.ZERO
		body.s="idle"
		body.f=facing
		body.g=j.r.get_tile(point)

func step(j,dt:float)->bool:
	if list.is_empty():return false
	var handled=riding
	for h in list:
		if not h.open or (not h.rider and h.age>=h.wait):continue
		h.age=maxf(h.age,j.clock-h.at)
		if not h.rider:continue
		var who=h.rider
		var local=who==j.id
		if local:
			var pilot=j.me
			if pilot.lost or pilot.down>0 or pilot.carried_by:
				j.command("cable_cancel",{"line":h.id,"serial":h.serial})
				forget(who)
				continue
			pilot.invul=maxf(pilot.invul,dt+.11)
			pilot._clock(dt,j.r,Vector3.ZERO,false)
			pilot.field_warning=""
			pilot.field_time=0.
			progress=clampf((h.age-h.wait)/(h.seconds+LIFT*2.),0.,1.)
		if h.age>=h.wait+h.seconds+LIFT*2.:
			_land(j,h)
			continue
		var pos=rider_pos(h)
		var face=_facing(h)
		if local:
			var pilot=j.me
			pilot.v=((pos-pilot.p)/maxf(dt,.001)).limit_length(15.)
			pilot.p=pos
			pilot.face=face
			pilot.state="sit"
			pilot.fall_from=pos.y
		if j.players.has(who):
			var avatar=j.players[who]
			avatar.v=((pos-avatar.p)/maxf(dt,.001)).limit_length(15.)
			avatar.p=pos
			avatar.s="sit"
			avatar.f=face
			avatar.g=-1
	return handled
