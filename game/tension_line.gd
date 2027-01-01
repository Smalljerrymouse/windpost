extends RefCounted
## The feet travel on the exact path checked by the line selector. Particles
## use local coordinates along that path (x = metres down the line, y and z
## = sag and crosswind). The last mass slides along x only. This lets a load
## tighten the line without a side impulse throwing its rider through a wall.
const STEP=1./120.
const HANDLE=.18
const MAX_LINKS=14
var points=PackedVector3Array()
var particles=PackedVector3Array()
var previous=PackedVector3Array()
var path=PackedVector3Array()
var walked=PackedFloat64Array()
var paid=0.
var total=0.
var slack=0.
var rate=0.
var tension=0.
var carry=0.
var count=0
var pivot=-1.
var axis=Vector3.ZERO
var face=0.

func _path_to(a,r,end:Vector3,step:float)->bool:
	var p=path[-1]
	var limit=ceili((2.*p.distance_to(end)+2.)/step)+8
	for i in limit:
		var next:Vector3=a.rope_step(r,p,end,step)
		if not next.is_finite():return false
		if next.distance_squared_to(end)<.000001:next=end
		total+=p.distance_to(next)
		walked.append(total)
		path.append(next)
		if next.distance_squared_to(end)<.000001:return true
		p=next
	return false

func _bind(a,r,hook:Dictionary)->bool:
	var anchor:Vector3=hook.p
	var stride:float=a.ROPE_SPEED/Engine.physics_ticks_per_second
	path.append(a.p)
	walked.append(0.)
	if hook.has("via"):
		if not _path_to(a,r,hook.via,stride):return false
		pivot=total
	if not _path_to(a,r,anchor,stride) or total<.01:return false
	var toward=(anchor-a.p).slide(Vector3.UP)
	face=atan2(-toward.x,-toward.z) if toward.length_squared()>.001 else a.face
	axis=Vector3.RIGHT.rotated(Vector3.UP,face)
	count=clampi(ceili(total/.79),4,MAX_LINKS)
	paid=total+minf(.24,maxf(0.,hook.length-total))
	for i in count+1:
		var u=float(i)/count
		particles.append(Vector3(total*u,-sin(PI*u)*minf(.18,(paid-total)*.7),0.))
	previous=particles.duplicate()
	return true

func _at(down:float)->Vector3:
	var up=total-down
	if up<=0.:return path[0]
	if up>=total:return path[-1]
	var k=walked.bsearch(up)
	return path[k-1].lerp(path[k],(up-walked[k-1])/maxf(.000001,walked[k]-walked[k-1]))

func _feet(r,down:float)->Vector3:
	var q=_at(down)
	q.y=maxf(q.y,maxf(r.height_at(q.x,q.z),r.upper_floor(q)))
	return q

# Unilateral constraints only. A rope cannot push its rider away. The
# initial point has zero inverse mass and no moment arm about the pin.
func _limit(i:int,j:int,span:float,load:float):
	var d=particles[j]-particles[i]
	var ds=d.length_squared()
	if ds<=span*span:return
	var wa=0. if i==0 else 1.
	var wb=load if j==count else 1.
	var fix=d*((1.-span/sqrt(ds))/(wa+wb))
	if i:particles[i]+=fix*wa
	if j==count:particles[j].x-=fix.x*wb
	else:particles[j]-=fix

func _project(link:float,end:float):
	# While loose, each joint must fit two spheres: one link from the
	# previous knot, and at most the remaining line from the rider.
	# Sequential projection onto their lens makes the worst stretch
	# independent of iteration count even when braking a heavy load.
	for i in range(1,count):
		if slack<.0001:
			particles[i]=Vector3(end*i/count,0.,0.)
			continue
		var origin=particles[i-1]
		var goal=particles[count]
		var left=link*(count-i)
		var p=origin+(particles[i]-origin).limit_length(link)
		if p.distance_squared_to(goal)>left*left:
			p=goal+(p-goal).limit_length(left)
			if p.distance_squared_to(origin)>link*link:
				var span=goal-origin
				var d=span.length()
				if d>.00001:
					var dir=span/d
					var x=clampf((link*link-left*left+d*d)/(2.*d),-link,link)
					var side=(p-origin).slide(dir).limit_length(sqrt(maxf(0.,link*link-x*x)))
					p=origin+dir*x+side
				else:p=origin
		particles[i]=p

func _solve(speed:float,mass:float,wind:float):
	rate=move_toward(rate,speed,STEP*(31. if speed>rate else 40.))
	paid=maxf(0.,paid-rate*STEP)
	var g=Vector3(1.8,-9.81,clampf(wind,-4.,4.))*STEP*STEP
	for i in range(1,count):
		var p=particles[i]
		particles[i]=p+(p-previous[i])*.955+g
		previous[i]=p
	var body=particles[count].x
	# Catch the rider's weight when the initial slack is gone. Limit sudden
	# reversals of the winch, including the first frame after a long pause.
	var speed_down=clampf((body-previous[count].x)/STEP,-rate,3.)
	var next=minf(total,body+(speed_down*.96+9.81*STEP)*STEP)
	previous[count].x=body
	particles[count].x=next
	var link=paid/count
	var inv=1./mass
	for k in 2:
		# Skip constraints propagate changes past several light links before
		# resolving neighbours. This remains bounded with a heavy pack.
		for i in range(4,count+1):_limit(i-4,i,link*4.,inv)
		for i in range(count,0,-1):_limit(i-1,i,link,inv)
		for i in range(count):_limit(i,i+1,link,inv)
	# The entire pin-to-rider span is a hard upper bound regardless of mass.
	var end=clampf(particles[count].x,maxf(0.,minf(body-rate*STEP,paid)),minf(total,paid))
	particles[count]=Vector3(end,0.,0.)
	slack=paid-end
	tension=move_toward(tension,clampf((next-end)*mass/(STEP*STEP*70.),0.,1.),STEP*13.)
	_project(link,end)

func _positions(a,r):
	var hand=a.p+Vector3.UP*1.075
	var fwd=Vector3.FORWARD.rotated(Vector3.UP,a.face)
	for reach in [.30,.21,.12]:
		var q=hand+fwd*reach
		if not r.camera_blocked(q) and not r.camera_blocked(q+Vector3.UP*HANDLE):
			hand=q
			break
	var upper=hand+Vector3.UP*HANDLE
	var end=particles[count].x
	points.clear()
	points.append(path[-1]+Vector3.UP*.86)
	for i in range(1,count):
		var p=particles[i]
		var u=clampf(p.x/maxf(end,.0001),0.,1.)
		var at=_at(p.x)
		var q=at+Vector3.UP*(.86+minf(total,1.)*.09+p.y)+axis*p.z
		q=q.lerp(upper,smoothstep(.0,1.,u)*smoothstep(.0,.6,1.-minf(1.,end-p.x)))
		if r.camera_blocked(q):q=at+Vector3.UP*.89
		points.append(q)
	points.append(upper)
	points.append(hand)

func tick(a,r,hook:Dictionary,dt:float,move:Vector3,grab:bool,wind:float)->bool:
	if count==0 and not _bind(a,r,hook):return false
	var pack:float=a.load_cost()/28.
	var loaded:float=8.+12.*pack
	var pace:float=a.ROPE_SPEED*(1.-.22*pack)
	# The existing rope button starts a haul. Hold grip with the stick
	# centred to hang, let go to continue. Jump detaches in Pilot.
	if grab and move.length_squared()<.01:pace=0.
	var before=particles[count].x
	carry+=clampf(dt,0.,.1)
	while carry+1.e-8>=STEP:
		_solve(pace,loaded,wind)
		carry-=STEP
	var end=particles[count].x
	if pivot>=0. and total-before<pivot and total-end>=pivot:
		end=total-pivot
	# Interpolation across two triangles can clip a narrow crest. If floor
	# projection adds travel, give that bit of rope back to the rider.
	var next=_feet(r,end)
	var budget=absf(before-end)+.0001
	# A valid attachment can start up to 8.5 cm inside the contact skin of
	# an overlapping cap. Resolve it before the slack runs out.
	if before>=total-.00001 and a.p.y<next.y and end>=total-.00001:
		next=a.p.move_toward(next,dt*a.ROPE_SPEED)
		budget=maxf(budget,dt*a.ROPE_SPEED+.0001)
	if a.p.distance_squared_to(next)>budget*budget:
		var low=before
		var high=end
		for k in 11:
			var trial=(low+high)*.5
			var probe=_feet(r,trial)
			if a.p.distance_squared_to(probe)<=budget*budget:
				low=trial
				next=probe
			else:high=trial
		if absf(low-before)<.00001:return false
		end=low
	if pivot>=0. and total-end>=pivot-.00001:pivot=-1.
	if end>particles[count].x:
		var extra=end-particles[count].x
		paid+=extra
		for i in range(1,count+1):
			particles[i].x+=extra*i/count
			previous[i].x+=extra*i/count
	if r.roof(next)<next.y+1.42:return false
	a.v=(next-a.p)/maxf(dt,STEP)
	a.p=next
	a.face=lerp_angle(a.face,face,1.-exp(-15.*dt))
	a.spend(dt*(1.9+1.0*pack)+maxf(0.,before-end)*(.82+.35*pack))
	_positions(a,r)
	return true
