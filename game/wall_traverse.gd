extends RefCounted
## A sideways step under a real overhang. Follow a contour only for as long
## as the stick points along it. Both hands and the original wall still have
## to be within reach. The pitch overhead is never used to choose a side.
const Hands=preload("res://climb_holds.gd")
const U=Vector3.UP
const WINDOW=1.18
const MAX_CEILING=4.5

static func under(r,p:Vector3)->bool:
	var roof=r.roof(p)-p.y
	return roof>=1.555 and roof<MAX_CEILING

static func _free(r,q:Vector3)->bool:
	if r.roof(q)-q.y<1.56 or r.upper_floor(q)>q.y+.01:return false
	if r.push_trees(q).distance_squared_to(q)>.000004:return false
	return true

# Project one foot stride back to the local height contour on each new
# triangle. A hollow, a sharp fold or an opposite surface cancels the step.
static func _next(r,p:Vector3,tangent:Vector3,side:Vector3,d:float)->Vector3:
	var q=p+tangent*d
	for i in 3:
		var h=r.height_at(q.x,q.z)
		if absf(h-p.y)<.002:break
		var n=r.normal_at(q.x,q.z)
		var across=Vector3(n.x,0.,n.z)
		if across.length_squared()<.12:break
		q+=across*((h-p.y)*n.y/across.length_squared())
	q.y=r.height_at(q.x,q.z)
	var rel=q-p
	if absf(rel.y)>d*.22+.001 or rel.dot(tangent)<.22*d or rel.length()>d*1.12+.001:return Vector3.INF
	var n=r.normal_at(q.x,q.z)
	if n.y<.74 and n.dot(side)<.23:return Vector3.INF
	var mid=(q+p)*.5
	mid.y=r.height_at(mid.x,mid.z)
	if absf(mid.y-p.y)>d*.52+.008 or not _free(r,q) or not _free(r,mid):return Vector3.INF
	return q

static func shift(a,r,dt:float,move:Vector3,cost:float)->bool:
	if a.grip_count<2 or a.skill_dash>0. or a.exhausted or a.stam<=.25 or move.length_squared()<.051:return false
	var p:Vector3=a.p
	var n=r.normal_at(p.x,p.z)
	if n.y>.722 or absf(p.y-r.height_at(p.x,p.z))>.025:return false
	var side=Vector3(n.x,0.,n.z).normalized()
	var tangent=U.cross(side)
	var across=tangent.dot(move)
	if absf(across)<move.length()*.76:return false
	var braced=a.heel_push>0.
	if not braced and not under(r,p):return false
	tangent*=signf(across)
	var speed=a._pull_limit()*minf(1.,move.length())*(1.30 if braced else 1.)
	var d=minf(.128,dt*speed)
	if d<.0001:return false
	var q=_next(r,p,tangent,side,d)
	if not q.is_finite():return false
	if not Hands.slope(a,r,q,null) or a.grip_count<2:
		Hands.slope(a,r,p,null)
		return false
	var into=r.normal_at(q.x,q.z)
	a.v=(q-p)/dt
	a.p=q
	a.slope_dir=Vector3(-into.x,0.,-into.z).normalized()
	a.climbing_skin=-a.slope_dir*.20
	a.face=lerp_angle(a.face,atan2(-a.slope_dir.x,-a.slope_dir.z),1.-exp(-23.*dt))
	a.wall=r.get_tile(q)
	a.ground=-1
	a.state="climb"
	a.coy=0.
	a.on_bridge=false
	a.pull_speed=minf(a.v.length(),a._pull_limit())
	a.fall_from=q.y
	if braced and not a.heel_spent:
		a.heel_spent=true
		a.action.emit("sidestep",p)
	a._grip_effort(dt,cost*(.52 if braced else 1.),minf(1.,a.v.length()/a._pull_limit()))
	return true
