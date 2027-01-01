extends RefCounted
## Short, local steps. A creature knows only its footing and the places it
## actually visited. Walking back reuses those steps, never a chart search.
const Habitat=preload("res://wildling_layout.gd")
const U=Vector3.UP
const H=Vector3(1,0,1)
const Space=preload("res://wildling_space.gd")
const STEP=.285
const STRIDE=[.43,.76,.69,.55,.88,.92,.53,.49,.85,.52,1.03]
const WIND=[.03,.29,.04,.07,.27,.21,.03,.06,.08,.04,.25]
var home:Vector3
var steps=PackedVector3Array()
var toward=Vector3.ZERO
var speed=0.
var stride=0.
var stuck=0.
var _side=1.
var _next=Vector3.INF
var _normal=U
var _retreat=false
var _blocked=Vector3.ZERO

func _init(s):
	home=s.at
	_side=1. if sin(s.phase)>0. else -1.
	toward=Vector3.BACK.rotated(U,s.yaw)
	stride=s.phase

func _ground(r,s,q:Vector3)->Vector3:
	return Habitat._point(r,int(s.slot/3),q,s.islet)

# The decision belongs to the host, but every courier has boots.
# A step away from an overlapping foot is always allowed.
static func _crowds(foot:Vector3,q:Vector3,r2:float,old:Vector3)->bool:
	var gap=foot.distance_squared_to(q)
	return gap<r2 and gap<foot.distance_squared_to(old)

func crowded(j,q:Vector3,r2:float,old:Vector3=Vector3.INF)->bool:
	if _crowds(j.me.p,q,r2,old):return true
	if j.get("crew")==null:return false
	for who in j.players:
		if who==j.id:continue
		var actor=j.players[who]
		if not actor.lost and not actor.done and _crowds(actor.p,q,r2,old):return true
	return false

func _step(j,s,dir:Vector3,span:float)->Vector3:
	var r=j.r
	var a=s.at
	var b=_ground(r,s,a+dir*span)
	# No stepping onto the roof of a cave, over a void or into a tree.
	if absf(b.y-a.y)>.78*span+.015 or ((b-s.root)*H).length_squared()<.71*.71:return Vector3.INF
	if Space.blocked(j,s,b):return Vector3.INF
	if not Habitat._open(r,int(s.slot/3),b,s.islet,.805,1.72):return Vector3.INF
	var mid=a.lerp(b,.5)
	var sole=_ground(r,s,mid)
	if absf(sole.y-mid.y)>.068 or r.footing(sole).y<.805 or r.camera_blocked(mid+U*.35) or r.camera_blocked(mid+U*1.05):return Vector3.INF
	var n=r.footing(b)
	# Paws need support on both sides of the turn, including the lip of
	# small basin rocks. Also test the path a low head would sweep.
	var side=U.cross(dir)
	for offset in [side*.31,-side*.31,dir*.31,-dir*.27]:
		var foot=_ground(r,s,b+offset)
		if absf(n.dot(foot-b))>.123 or r.camera_blocked(foot+U*.31):return Vector3.INF
	_normal=n
	return b

func _remember(q:Vector3):
	# Erase a loop when passing a previously visited point.
	for i in range(steps.size()-1,-1,-1):
		if steps[i].distance_squared_to(q)<.035*.035:
			steps.resize(i+1)
			return
	steps.append(q)

func _choose(j,s,target:Vector3,back:bool,dt:float)->bool:
	if back:
		while not steps.is_empty() and s.at.distance_squared_to(steps[-1])<.000004:
			steps.resize(steps.size()-1)
		if steps.is_empty():return false
		# Don't start a return step whose end is occupied, then yield and
		# retry the same step while the visitor stands still.
		if Space.blocked(j,s,steps[-1]):
			halt()
			return false
		_next=steps[-1]
		_normal=j.r.footing(_next)
	else:
		var delta=(target-s.at)*H
		var span=minf(STEP,delta.length())
		if span<.025:return false
		var dir=delta.normalized()
		for turn in [0.,.67,-.67,1.19,-1.19,1.53,-1.53]:
			var guess=dir if turn==0. else dir.rotated(U,_side*turn)
			if guess.dot(_blocked)>.93:continue
			_next=_step(j,s,guess,span)
			if _next.is_finite():
				if turn<0.:_side=-_side
				break
		if not _next.is_finite():
			stuck+=dt
			return false
		_remember(s.at)
	stuck=0.
	_blocked=Vector3.ZERO
	_retreat=back
	toward=((_next-s.at)*H).normalized()
	return true

func halt():
	_next=Vector3.INF
	speed=0.

func turn_back():
	# If a ledge stops us, try the other side after a rest.
	stuck=0.
	_side=-_side
	_blocked=Vector3.ZERO
	halt()

func travel(j,s,target:Vector3,pace:float,dt:float,back=false):
	if pace<=0.:
		halt()
		return
	if _retreat!=back:_next=Vector3.INF
	if not _next.is_finite() and not _choose(j,s,target,back,dt):
		speed=0.
		return
	var slope=clampf((_next.y-s.at.y)/maxf(.01,_next.distance_to(s.at)),-.5,.5)
	var wind=clampf(preload("res://lee_air.gd").flow(j.r,s.at+U*.46,j.r.wind(j.clock))*toward.x,-2.1,2.1)
	var rate=pace*clampf(1.+wind*WIND[j.r.zone]-.51*slope,.53,1.43)
	speed=move_toward(speed,rate,dt*11.4)
	var a=s.at
	var q=a.move_toward(_next,speed*dt)
	var ground=_ground(j.r,s,q)
	# A very narrow ridge can fall between otherwise safe probes.
	if absf(ground.y-q.y)>.079 or j.r.footing(ground).y<.805 or Space.blocked(j,s,ground):
		_blocked=toward
		_next=Vector3.INF
		speed=0.
		stuck+=dt
		return
	s.at=ground
	# Adjacent terrain triangles can differ by just a few float bits.
	# Interpolating the unit normals directly has no unstable tiny axis.
	s.tilt=s.tilt.lerp(_normal,1.-exp(-dt*15.)).normalized()
	stride=fposmod(stride+TAU*a.distance_to(s.at)/STRIDE[j.r.zone],TAU)
	if s.at.distance_squared_to(_next)<.000004:
		s.at=_next
		_next=Vector3.INF
