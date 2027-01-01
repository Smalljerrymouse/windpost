extends RefCounted
## A retriever has one metal head. Reeling only applies a bounded velocity
## change. The same collision solver runs in both directions. Cutting a line
## leaves the head on the ground. It never spawns a replacement in the bag.
const UP=Vector3.UP
const REACH=11.4
const LIMIT=13.2
var anchor:int
# Positive IDs are loose objects, zero is a physical consignment. A live
# cast is settled by the expedition save and is never copied into inventory.
var hook=-1
var _mail=-1
var reel=false
var drag=0.
var stalled=0.
var previous=100.
var start=Vector3.ZERO
var last=Vector3.ZERO

func _init(s):
	anchor=s.id
	start=s.body.point
	last=start

func snapshot()->Dictionary:
	return {"anchor":anchor,"hook":hook,"reel":reel,"drag":drag}

# Journey resumes at camp. Only resume a close, genuinely unobstructed
# tether there. A load never sweeps the distance back from another cliff.
static func resume(j,b,data):
	if not data is Dictionary or not data.get("anchor") is int or not data.get("hook") is int:return null
	var pin=b.by_id(data.anchor)
	if pin==null or pin.body.item!=2 or pin.body.age>3.6 or pin.body.lava:return null
	if not data.get("reel") is bool or not b._safe_count(data.get("drag"),3.6):return null
	var hand=b.Cast.hand(j.me)-UP*.12
	var q=pin.body.point
	if hand.distance_squared_to(q)>LIMIT*LIMIT or not b.unobstructed(j.r,hand,q):
		pin.body.kick(-pin.body.velocity)
		return null
	var cord=new(pin)
	cord.start=hand
	cord.reel=data.reel
	cord.drag=float(data.drag)
	var x=b.by_id(data.hook)
	if x!=null and cord.reel and not x.pinned and cord._catchable(x) and q.distance_squared_to(x.body.point)<=2.1*2.1 and b.unobstructed(j.r,q,x.body.point+UP*.03):
		cord.hook=x.id
	return cord

func _catchable(x)->bool:
	return x.pan<0 and not x.body.lost and not x.body.lava and not x.body.submerged and x.body.item!=2

func _snag(j,b,end:Vector3):
	var pick=null
	var best=.78*.78
	for x in b.slots:
		if not _catchable(x):continue
		var q=x.body.point
		var near=Geometry3D.get_closest_point_to_segment(q,last,end)
		var dist=q.distance_squared_to(near)
		if dist>=best or not b.unobstructed(j.r,q+UP*.04,near):continue
		pick=x
		best=dist
	var d=j.dispatch
	var c=d.cast
	if c.state==c.LANDED and j.me.rope!=0 and d.integrity>0. and d.active_kind()>0:
		var center=c.point+UP*.05
		var near=Geometry3D.get_closest_point_to_segment(center,last,end)
		if center.distance_squared_to(near)<best and b.unobstructed(j.r,center,near):
			hook=0
			_mail=c.serial()
			reel=true
			b.cue(j,"hook",end,"rope")
			return
	if pick!=null:
		hook=pick.id
		if pick.pinned:b.letter.mode=b.letter.LOOSE
		pick.pinned=false
		reel=true
		b.cue(j,"hook",end,"rope")

func _steer(x,dest:Vector3,dt:float,max_speed:float):
	var delta:Vector3=dest-x.point
	var speed=minf(max_speed,delta.length()*11.+1.)
	# A small lift clears the bevel at the lip of a terrace. It cannot
	# lift the catch through an overhang, a tree or the side of a rock.
	var target=delta.normalized()*speed+UP*(2.2 if delta.length_squared()>1.5 else .28)
	x.kick((target-x.velocity).limit_length(132.*dt))

func tick(j,b,dt:float):
	var pin=b.by_id(anchor)
	var a=b.Cast.hand(j.me)-UP*.12
	start=a
	if pin==null or j.me.down>0. or j.me.lost or j.me.did_finish or j.cables.riding or j.me.carried_by:
		b.line=null
		return
	var body=pin.body
	var q=body.point
	var dist=q.distance_to(a)
	if dist>LIMIT or body.age>3.6 or body.lava or not b.unobstructed(j.r,a,q):
		b.line=null
		b.cue(j,"snap",q,"crack")
		return
	if hook<0:_snag(j,b,q)
	last=q
	if not reel and (body.hits>0 or body.wet or dist>REACH or body.age>.91):
		reel=true
		j.sound.emit("rope")
	if not reel:return
	drag+=dt
	if dist>=previous-.002:stalled+=dt
	else:stalled=maxf(0.,stalled-2.*dt)
	previous=dist
	if stalled>.42:
		b.line=null
		b.cue(j,"snap",q,"crack")
		return
	if hook==0:
		var c=j.dispatch.cast
		if c.serial()!=_mail or c.state not in [c.LANDED,c.FLYING] or j.me.rope==0:
			hook=-1
		elif q.distance_squared_to(c.point)>2.2*2.2 or not b.unobstructed(j.r,q,c.point+UP*.04):
			hook=-1
			b.cue(j,"snap",q,"crack")
		else:
			# The strap absorbs an outgoing head's momentum at first contact.
			# Leave the head at its actual point and steer it normally from there.
			if c.state==c.LANDED and body.velocity.dot(q-a)>0.:
				body.kick(-body.velocity)
			c.tow(q,a,dt)
			_mail=c.serial()
	var held=b.by_id(hook)
	if held!=null:
		var x=held.body
		if q.distance_squared_to(x.point)>2.1*2.1 or not b.unobstructed(j.r,q,x.point+UP*.03):
			hook=-1
			held=null
		else:_steer(x,q.lerp(a,.29),dt,13.4)
	if dist<=.62 and drag>.04:
		if hook==0 and j.dispatch.cast.point.distance_squared_to(a)>1.13*1.13 and drag<1.72:
			_steer(body,a,dt,4.)
			return
		if held!=null and held.body.point.distance_to(a)>1.33 and drag<1.75:
			_steer(body,a,dt,4.)
			return
		b.line=null
		# Each transfer is independently durable. A full pack or a failed
		# write leaves the corresponding object at the player's feet.
		body.kick(-body.velocity)
		if held!=null:held.body.kick(-held.body.velocity)
		b._grant(j,pin)
		if held!=null and b.within(j,held.body.point) and _catchable(held):
			b.collect(j,held)
		return
	_steer(body,a,dt,8.6 if hook==0 else (11.2 if held==null else 9.6))
