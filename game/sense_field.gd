extends RefCounted
## Ephemeral local contacts. Never part of a save, random stream or packet.
const U=Vector3.UP
var pending=[]
var _last={}
var _hand=Vector3.INF
var _surface=0
var _sliding=false
var _loaded=false
var _knot=Vector3.INF
var _wear_at=-10.
var _wear_key=-1

func mark(j,bank:String,col:int,q:Vector3,interval:float=.19):
	if not q.is_finite() or j.aboard or q.distance_squared_to(j.me.p)>21.*21.:return
	var key=bank+str(col)
	var now=j.clock
	if now-_last.get(key,-100.)<interval and now>=_last.get(key,-100.):return
	_last[key]=now
	if pending.size()>=10:pending.pop_front()
	pending.append({"bank":bank,"col":col,"q":q,"when":now})

func crew(j,col:int,q:Vector3):
	mark(j,"moments",col,q,.46 if col in [4,5] else .20)

func mail(j,d,safe:bool,impact:bool=false):
	var col=d.active_kind()-1
	if col<0 or col>=4 or d.integrity<=0.:return
	# Continuous wetting is one contact, even at 120 physics substeps/s.
	var key=col+int(safe)*4+int(d.cast.away())*8
	var fresh=key!=_wear_key or j.clock-_wear_at>.58 or j.clock<_wear_at
	_wear_at=j.clock
	_wear_key=key
	if not fresh and not impact:return
	var q=d.cast.point if d.cast.away() else j.me.p+U*.96
	mark(j,"guard" if safe else "strain",col,q,.72)

static func surface(r,p,wall:bool)->int:
	if r.zone==3:return 4 if wall and p.tor_grip>=0 or not wall and p.slip_timer>0. else 3
	if p.water>.02 or (r.weather in [2,9] and not p.under_ledge and p.climate_cover<0):return 2
	if r.zone in [2,8]:return 5
	if r.zone in [1,9]:return 6
	if r.zone in [0,6,7]:return 0
	return 1

func step(j,grab:bool,tap:bool):
	var p=j.me
	if p.lost or p.down>0. or p.did_finish or p.carried_by or j.cables.riding:
		_hand=Vector3.INF
		_sliding=false
		_loaded=false
		return
	var q=Vector3.INF
	if p.wall>=0 and p.grip_count>0:
		for pt in p.grip_points:
			if pt.is_finite():
				q=pt+p.climbing_skin.normalized()*.028
				break
	var slipping=p.state=="slide"
	if q.is_finite():
		_surface=surface(j.r,p,true)
		if not _hand.is_finite():mark(j,"bind",_surface,q,.38)
	elif _hand.is_finite():
		if not tap and p.rope<0 and p.assist_time<=0. and (p.exhausted or (grab and (slipping or p.state=="fall" and p.v.y<0.))):
			mark(j,"shear",_surface,_hand,.48)
	elif slipping and not _sliding and p.ground>=0 and not tap:
		mark(j,"shear",surface(j.r,p,false),p.p+U*.065,.48)
	_hand=q
	_sliding=slipping
	# Hysteresis around the load threshold keeps a trembling line quiet.
	if p.rope>=0 and not p.line.points.is_empty():
		_knot=p.line.points[-1]
		if not _loaded and p.line.tension>=.44:
			crew(j,4,_knot)
			_loaded=true
	if _loaded and (p.rope<0 or p.line.tension<.12):
		crew(j,5,_knot)
		_loaded=false
