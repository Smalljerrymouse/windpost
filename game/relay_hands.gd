extends RefCounted
## Collision belongs to the thrower. Only an open hand, facing the flight,
## can turn a contact into a transfer. The host makes the one ledger entry.
const U=Vector3.UP
const H=Vector3(1.,0.,1.)
const Kitchen=preload("res://drift_kitchen.gd")
var ready=false
var yaw=0.
var squeeze=0.
var caught_item=0
var _stamp=0
var _seen={}
var _stop={}
var _open={}

func leave(id):
	_seen.erase(id)
	_stop.erase(id)
	_open.erase(id)

func tick(j,grab,dt):
	squeeze=maxf(0.,squeeze-dt)
	if squeeze<=0.:caught_item=0
	var p=j.me
	var d=j.dispatch
	ready=grab and d!=null and p.state in ["idle","run"] and p.ground>=0 and p.wall<0 and p.rope<0 and p.stam>.5 and not p.exhausted and not p.sling.active and not j.laughs.has(j.id) and d.bait.line==null and d.bait.hands(j) and d.cast.release_left<=0. and d.bait.follow_through<=0.
	if j.id==1:
		remember(j,1,j.my_data())

func remember(j,id,body):
	if body.get("palm",false):_open[id]=[j.clock,body.p,body.f]

static func _legal(j,id,body):
	return body.g>=0 and body.s in ["idle","run"] and not body.down and not body.lost and not body.done and not j.rides.has(id) and not j.rides.values().has(id) and not j.cables.busy(id)

static func _palm(pos,f):
	return pos+U*1.14+Vector3.FORWARD.rotated(U,f)*.46

# One swept sphere per nearby teammate. The second (smaller) sphere
# simulates a glancing bounce off the pack. Never impart force to a player.
func contact(j,s,old:Vector3)->bool:
	var x=s.body
	if x.item<=0 or x.item in Kitchen.GEAR or x.grounded or x.wet or x.hits>1 or x.age>3.2 or x.velocity.length_squared()<3.24 or x.point.distance_squared_to(x._origin)<.85:return false
	if s.get("touched",false):return false
	var b=j.dispatch.bait
	if b.line!=null and s.id in [b.line.hook,b.line.anchor]:return false
	var best=INF
	var winner=0
	var touch=Vector3.ZERO
	var palm=false
	for who in j.players:
		if who==j.id:continue
		var peer=j.players[who]
		if peer.p.distance_squared_to(x.point)>9. or not _legal(j,who,peer):continue
		var forward=Vector3.FORWARD.rotated(U,peer.f)
		var open=peer.get("palm",false) and forward.dot(x.velocity.normalized())<-.08
		var hand=peer.p+U*1.14
		var center=hand+forward*(.46 if open else -.13)
		var q=Geometry3D.get_closest_point_to_segment(center,old,x.point)
		if open and q.distance_squared_to(center)>.64*.64:continue
		if not open and (s.bruised or x.hits>0 or q.distance_squared_to(center)>.435*.435):continue
		if (center-old).dot(x.velocity)<=0. or not b.unobstructed(j.r,hand,q):continue
		var weight=q.distance_squared_to(old)+q.distance_squared_to(center)*.025
		if weight<best or (weight==best and who<winner):
			winner=who
			touch=q
			palm=open
			best=weight
	if winner==0:return false
	s.touched=true
	if not palm:
		var n=(touch-j.players[winner].p-U*1.14).normalized()
		if x.velocity.dot(n)<0.:
			x.kick(x.velocity.bounce(n)*.46+U*1.35-x.velocity)
			b.cue(j,"bump",touch,"lid_tap")
			if j.id==1:report_bump(j,1,{"target":winner,"q":touch})
			else:j.crew._emit(j,1,"brush_pack",{"target":winner,"q":touch},true)
		return false
	# Negative IDs are local to this thrower. Positive tokens are owned by
	# the host's two-phase ground/pan transfers. Both use the same backup.
	_stamp+=1
	var token=-_stamp
	var d={"token":token,"key":s.id,"item":x.item,"q":touch,"target":winner,"v":x.velocity}
	b.slots.erase(s)
	b.reserved[token]=s
	j.crew._escrow_age[token]=j.crew._time
	if j.id==1:accept(j,1,d)
	else:j.crew._emit(j,1,"snatch",d,true)
	return true

func report_bump(j,who,d):
	var target=d.get("target")
	if not target is int or target==who or not j.players.has(target) or not j._vec(d.get("q")):return
	if (j.players[target].p+U*1.14).distance_squared_to(d.q)>1.8:return
	j.crew._emit(j,0,"brush_echo",{"actor":who,"q":d.q},true)
	if who!=1:echo(j,d)

func echo(j,d):
	if d.get("actor")!=j.id and j._vec(d.get("q")):j.dispatch.bait.cue(j,"bump",d.q,"lid_tap")

func accept(j,owner,d):
	var token=d.get("token")
	if not token is int or token>=0 or token<=-100000000 or token>=_seen.get(owner,0):return
	_seen[owner]=token
	if _can_take(j,owner,d):
		_stop[d.target]=j.clock+.23
		var remove=j._op(0,0,"ground")
		remove.merge({"key":d.key,"stage":j.r.stage,"token":token,"toss":true})
		j._broadcast(owner,"handover",{"target":d.target,"key":d.key,"caught":d.q},{owner:remove,d.target:j._op(d.item,1,"receive")})
	elif owner==1:j.crew._debit(j,token,true)
	else:j.crew._emit(j,owner,"refund",{"token":token},true)

func _can_take(j,owner,d):
	if not d.get("target") is int or not d.get("item") is int or not d.get("key") is int or d.key<1 or d.key>100000000:return false
	if not Kitchen.throwable(d.item) or d.item in Kitchen.GEAR or not j._vec(d.get("q")) or not j._vec(d.get("v")):return false
	if d.v.length_squared()<3.23 or d.v.length_squared()>1024.1:return false
	var id=d.target
	if id==owner or not j.players.has(id) or not j.players.has(owner) or not _open.has(id) or _stop.get(id,0.)>j.clock:return false
	var actor=j.my_data() if id==1 else j.players[id]
	var qty=j._qty(id,d.item)
	if not _legal(j,id,actor) or qty<0 or qty>=99:return false
	if j.crew._busy.has((owner<<32)|d.key):return false
	var recent=_open[id]
	if j.clock-recent[0]>.24 or actor.p.distance_squared_to(recent[1])>1.44:return false
	var palm_at=_palm(recent[1],recent[2])
	if d.q.distance_squared_to(palm_at)>.99*.99 or d.q.distance_squared_to(actor.p+U*1.14)>1.58*1.58:return false
	if Vector3.FORWARD.rotated(U,recent[2]).dot(d.v.normalized())>0.:return false
	return j.dispatch.bait.unobstructed(j.r,actor.p+U*1.14,d.q)
