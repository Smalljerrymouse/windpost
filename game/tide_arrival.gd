extends RefCounted
## A camp's tent, fire, mailbox, luggage and arriving party share one frame.
## These positions are in the open aisle between the solid props, in metres.
# Start on the seaward side so the fire and pack both frame the path at eye height.
const SOLO=Vector2(0.,3.47)
const COAST=[Vector2(-.82,SOLO.y),Vector2(.82,SOLO.y),Vector2(-2.46,3.62),Vector2(2.46,3.62)]
const CAMP=[Vector2(-.74,-1.53),Vector2(.86,-1.53),Vector2(-.68,1.57),Vector2(.92,1.57)]
# These last four candidates are over 2 x 1.48m apart. Three stationary
# teammates cannot block all four by standing between the normal spots.
const COAST_SPARE=[Vector2(-2.46,-2.),Vector2(2.46,-2.),Vector2(-2.46,1.8),Vector2(2.46,1.8)]
const CAMP_SPARE=[Vector2(-.68,-4.14),Vector2(.74,-1.38),Vector2(-.68,1.38),Vector2(.74,4.14)]

static func station_yaw(route,t)->float:
	if t.row==0:
		if route.shore(): return 0.0
		var a=route.safe_line[2]-t.p
		return atan2(-a.x,-a.z)*0.85
	if t.row>=route.end: return 0.0
	if route.rugged:
		var next=route.safe_line.find(t.p)
		if next!=-1:
			var onward=route.safe_line[mini(next+3,route.safe_line.size()-1)]-t.p
			return atan2(-onward.x,-onward.z)*0.85
	for i in range(route.safe_line.size()):
		if route.safe_line[i].z<t.p.z-0.1:
			var d=route.safe_line[mini(i+2,route.safe_line.size()-1)]-t.p
			return atan2(-d.x,-d.z)*0.85
	return 0.0

# A returning player can find their regular spot occupied. First move
# farther along their own lane without displacing the other assigned slots.
static func alternatives(slot:int,coast:bool)->Array:
	if slot<0:return [SOLO,Vector2.ZERO] if coast else [Vector2.ZERO]
	var a=COAST[slot] if coast else CAMP[slot]
	var side=signf(a.x)
	if coast:
		var other_z=-1.95 if slot>=2 else -1.7
		return [a,Vector2(a.x,other_z),Vector2(a.x,0. if slot<2 else 1.8),Vector2(a.x,-3.5),
			Vector2(.82*side,1.7),Vector2(-.82*side,-1.7),Vector2(-.82*side,1.7)]+COAST_SPARE
	var along=signf(a.y)
	var lateral=-.62 if side<0 else .94
	return [a,Vector2(a.x,3.23*along),Vector2(lateral,-.03),
		Vector2(-a.x,3.23*along),Vector2(a.x,-3.23*along),
		Vector2(-a.x,-3.23*along),Vector2(0,4.36*along),Vector2.ZERO]+CAMP_SPARE

static func ground(route,t,slot:int,others:Array)->Vector3:
	var coast=t.row==0 and route.shore()
	var turn=Basis(Vector3.UP,station_yaw(route,t))
	var selected=t.p
	var best=-1.
	for v in alternatives(slot,coast):
		var q=t.p+turn*Vector3(v.x,0.,v.y)
		q.y=route.height_at(q.x,q.z)
		if absf(q.y-t.p.y)>.95 or route.normal_at(q.x,q.z).y<.76:continue
		if route.get_tile(q)!=t.id or route.roof(q)<q.y+1.8:continue
		var clearance=100.
		for p in others:
			if absf(p.y-q.y)>1.95:continue
			clearance=minf(clearance,Vector2(q.x-p.x,q.z-p.z).length_squared())
		if clearance>best:
			best=clearance
			selected=q
		if clearance>=1.48*1.48:break
	return selected
