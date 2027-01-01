extends RefCounted
## Natural chimney. The player has to supply the jump, steering and real
## hand holds. Only the portion between opposed faces gets leg support.
const AXES=[
	Vector3(.72,0,0),Vector3(0,0,.72),
	Vector3(.5091,0,.5091),Vector3(-.5091,0,.5091),
	Vector3(.6652,0,.2755),Vector3(-.6652,0,.2755),
	Vector3(.2755,0,.6652),Vector3(-.2755,0,.6652)]
var last=Vector3.INF
var axis=Vector3.ZERO
var still=0.
var carrying=false
var rising=false

func clear():
	last=Vector3.INF
	axis=Vector3.ZERO
	still=0.
	carrying=false
	rising=false

static func span(r,p:Vector3)->Vector3:
	# Opposite sides must rise above the ankles, within the spread of
	# both legs. Test halfway as well, so a gap beside a pillar fails.
	var best=Vector3.ZERO
	var score=.265
	for side in AXES:
		var a=p+side
		var b=p-side
		var da=r.height_at(a.x,a.z)-p.y
		if da<score:continue
		var db=r.height_at(b.x,b.z)-p.y
		if db<score:continue
		if minf(r.height_at(p.x+side.x*.6,p.z+side.z*.6),r.height_at(p.x-side.x*.6,p.z-side.z*.6))<p.y+.081:continue
		# A rise measured in world Y alone gives false footholds on a
		# steep face. Inspect the normals beside the actual feet. Both
		# walls must face the climber and form a real corner. Keep the
		# distant shoulder test above, so a tiny bump can't hold a body.
		var axis_=side.normalized()
		var u=r.normal_at(p.x+side.x*.45,p.z+side.z*.45)
		var v=r.normal_at(p.x-side.x*.45,p.z-side.z*.45)
		if u.dot(axis_)>-.32 or v.dot(axis_)<.32 or u.dot(v)>.64:continue
		best=side
		score=minf(da,db)
	return best.normalized()

func press(a,r,dt:float,steady:bool)->bool:
	carrying=false
	if a.grip_count!=2 or a.skill_dash>0. or a.p.y<a.fog_floor or a.exhausted or a.stam<=.25:
		still=0.
		return false
	if last.distance_squared_to(a.p)>.0064 or (steady and not last.is_equal_approx(a.p)):
		last=a.p
		axis=span(r,last)
	if axis==Vector3.ZERO:
		still=0.
		return false
	carrying=true
	if not steady:
		still=0.
		return false
	var waiting=still<.28
	still+=dt
	if still<.28:return false
	if waiting:a.action.emit("stem",a.p)
	var limit=minf(48.,a.max_stam()*.7)
	if a.stam<limit:
		a.stam=minf(limit,a.stam+dt*(12. if a.powder>0. else 9.))
	return true
