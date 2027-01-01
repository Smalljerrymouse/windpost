extends RefCounted
## A swaddled egg keeps its cargo strap. When the snap hook catches a
## fixed lip, only the visible free end can be grabbed. No pin is placed.
## 0 is local and ephemeral. Ordinary anchors use 1..160.
const Paths=preload("res://lan_paths.gd")
const REACH=4.84
const COST=7.
const U=Vector3.UP
const XZ=Vector3(1,0,1)
var ribbon=PackedVector3Array()
var serial=-1
var home=Vector3.INF
var revision=0
var tied=false
var _tried=Vector3.INF
var _line={}

func clear():
	if serial==-1:return
	ribbon.clear()
	serial=-1
	home=Vector3.INF
	_tried=Vector3.INF
	_line.clear()
	tied=false
	revision+=1

func _drop(r,back:Vector3)->PackedVector3Array:
	var pt=home+U*.315
	var path=PackedVector3Array([pt])
	var remaining=REACH
	# Go across the rim first, then let the fabric fall. Each new edge
	# pays for the actual diagonal it covers, including a sloping lip.
	for step in 28:
		if remaining<.03:break
		var down=pt-U*minf(.245,remaining)
		var q=down
		if step==0 or r.camera_blocked(down):
			q=pt+back*.215
			var surface=maxf(r.height_at(q.x,q.z),r.upper_floor(q))
			if surface>pt.y-.102:break
			q.y=clampf(surface+.244,pt.y-.176,pt.y+.036)
		q=pt.move_toward(q,remaining)
		if r.camera_blocked(q) or r.camera_blocked(pt.lerp(q,.5)):
			q.y=pt.y
			if r.camera_blocked(q) or r.camera_blocked(pt.lerp(q,.5)):break
		var paid=pt.distance_to(q)
		if paid<.002:break
		remaining-=paid
		path.append(q)
		pt=q
	return path

func _fixed(d)->bool:
	var c=d.cast
	return d.active_kind()==d.NEST and not d.nest.live() and c.state==c.LANDED and not c._bridge and not c._pad and d.integrity>0.

func _same(d)->bool:
	return serial==d.cast.serial() and _fixed(d) and home.distance_squared_to(d.cast.point-U*d.cast.RAD)<.000001

func update(j,d):
	if not _fixed(d):
		clear()
		return
	if _same(d):return
	clear()
	if d.integrity<COST+1.:return
	serial=d.cast.serial()
	home=d.cast.point-U*d.cast.RAD
	revision+=1
	if not Paths.footing(j.r,home):return
	var aim=(j.me.p-home)*XZ
	if aim.length_squared()<.01:aim=Vector3(sin(d.cast.bearing),0.,cos(d.cast.bearing))
	var best=-INF
	for angle in [0.,-.38,.38,-.81,.81]:
		var trial=_drop(j.r,aim.normalized().rotated(U,angle))
		var descent=home.y-trial[-1].y
		if descent<.68:continue
		var score=descent*.42-trial[-1].distance_to(j.me.p+U*.9)-absf(angle)
		if score>best:
			best=score
			ribbon=trial

func visible_line(d)->bool:
	return not ribbon.is_empty() and _same(d) and (tied or d.integrity>=COST+1.)

func available(j,d)->bool:
	if not visible_line(d) or d.integrity<COST+1. or j.me.sling.active:return false
	var from:Vector3=j.me.p
	var gap=home.y-from.y
	var span=from.distance_to(home)
	if gap<.84 or span>REACH:return false
	if _tried==from:return not _line.is_empty()
	_tried=from
	_line.clear()
	var reach=from+U*1.08
	for i in range(ribbon.size()-1,0,-1):
		var goal=ribbon[i]
		if goal.distance_squared_to(reach)>1.24*1.24:continue
		if not Paths.line(j.r,reach,goal):continue
		if j._rope_detour(from,home,span,REACH)<0:return false
		_line[0]={"p":home,"length":REACH}
		if j._route_turn.is_finite():_line[0].via=j._route_turn
		return true
	return false

func clip(j,d):
	if not available(j,d):return
	tied=true
	d._damage(j,COST)
	j.persist()

func rider(d)->Dictionary:
	return _line if tied and visible_line(d) else {}
