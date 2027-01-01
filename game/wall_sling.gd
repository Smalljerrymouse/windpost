extends RefCounted
## A temporary foothold. Anchor position comes from the same triangle test
## as the fingers. Never save a hanging pose or create a permanent rope.
const SET_TIME=.64
const REST_TIME=2.4
const Holds=preload("res://climb_holds.gd")
var active=false
var loaded=false
var progress=0.
var anchor=Vector3.INF
var normal=Vector3.ZERO
var index=1
var _origin=Vector3.INF
var _edge=-1
var _last=Vector3.INF
var _released=false
var _budget=0.
# Unweight the first upward step off a loaded stirrup. This has a fixed
# distance, not an addition to stamina. Moving away or taking a sideways
# push releases the same heel. A fresh or abandoned pin gives no credit.
var step_left=0.
var step_time=0.

func clear():
	step_left=0.
	step_time=0.
	active=false
	loaded=false
	progress=0.
	anchor=Vector3.INF

func return_to_camp():
	clear()
	_last=Vector3.INF

func can_set(a)->bool:
	if active or a.wall<0 or a.ground>=0 or a.state!="climb" or a.grip_count<1:return false
	if not a.can_grip_rope() or a.count(2)<1 or a.p.distance_squared_to(_last)<2.25:return false
	return a.grip_points[0].is_finite() or a.grip_points[1].is_finite()

func begin(a,r)->bool:
	if not can_set(a):return false
	step_time=0.
	step_left=0.
	a.heel_push=0.
	a.heel_spent=false
	# Prefer the higher hand at a sloped lip. On a tie favour the right.
	index=1
	if not a.grip_points[1].is_finite() or (a.grip_points[0].is_finite() and a.grip_points[0].y>a.grip_points[1].y+.06):
		index=0
	_edge=a.tor_grip
	_origin=a.p
	anchor=a.grip_points[index]
	normal=-a.slope_dir if _edge>=0 else r.footing(anchor)
	active=true
	loaded=false
	_released=false
	progress=0.
	a.buffered=0.
	a.kick_time=0.
	a.skill_dash=0.
	a.pull_speed=0.
	return true

func _attached(a,r)->bool:
	if a.p.distance_squared_to(_origin)>.0001 or a.tor_grip!=_edge or a.ground>=0 or a.wall<0 or a.grip_count<1:return false
	if _edge>=0:
		if r.tors==null or _edge>=r.tors.list.size() or not Holds.edge(a,r,r.tors.list[_edge],a.p):return false
	else:
		var cap=null
		if r.tors!=null and r.tors.upper(a.p)>r.height_at(a.p.x,a.p.z):cap=r.tors.underfoot(a.p)
		if not Holds.slope(a,r,a.p,cap):return false
	return anchor.distance_squared_to(a.grip_points[index])<.0036

# The heel must actually take the weight. One short lateral push is
# possible after stepping out, only in a low rock pocket.
func _step_out(a,r):
	var solid=a.solo_footwork and a.grip_count==2 and loaded and progress<=.60 and a.stam>3.
	if solid and _edge<0:
		var traverse=preload("res://wall_traverse.gd")
		if traverse.under(r,a.p):
			a.heel_push=traverse.WINDOW
			a.heel_spent=false
	clear()
	if solid:
		step_time=1.28
		step_left=1.13

func press(a,dt:float)->float:
	if step_left<=0. or step_time<=0.:return 1.
	if a.grip_count!=2 or a.heel_spent or a.skill_dash>0. or a.v.y<-.22 or a.p.distance_squared_to(_origin)>1.56*1.56:
		step_left=0.
		return 1.
	var rise:float=a.v.y*dt
	if rise<=.00001:return 1.
	var used=minf(step_left,rise)
	step_left-=used
	a.heel_push=0.
	return 1.-.78*used/rise

# Return true while the stirrup owns movement. A deliberate jump or a
# fresh push after neutral passes input back to the normal climber.
func tick(a,r,dt:float,move:Vector3,tap:bool,cost:float)->bool:
	if a.stam<=.25 or not _attached(a,r):
		clear()
		if a.wall>=0:a._release_grip()
		return true
	var moving=move.length_squared()>.009
	if tap or (loaded and _released and moving) or (not loaded and a.count(2)<1):
		if tap:clear()
		else:_step_out(a,r)
		return false
	if not moving:_released=true
	a.v=Vector3.ZERO
	a.fall_from=a.p.y
	a.buffered=0.
	if not loaded:
		var step=minf(dt,(1.-progress)*SET_TIME)
		a.spend(step*cost*(3.6 if a.grip_count==1 else 2.8))
		if a.stam<=.25:
			a._release_grip()
			return true
		progress+=step/SET_TIME
		if progress>=.99999:
			loaded=true
			progress=1.
			_budget=30. if a.grip_count==1 else 40.
			_last=a.p
			a.add(2,-1)
			a.action.emit("sling",index)
	else:
		var step=minf(dt,progress*REST_TIME)
		a.stam=minf(a.max_stam(),a.stam+step*_budget/REST_TIME)
		progress-=step/REST_TIME
		if progress<.00001:_step_out(a,r)
	return true
