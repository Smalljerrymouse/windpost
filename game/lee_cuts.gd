extends RefCounted
## A fracture crossing the prevailing wind, not another row of ledges.
## One high tooth and one weathered shoulder, offset along the fault.
## Reject the whole pair when the walk-through or either seat is buried.
const U=Vector3.UP
const Air=preload("res://lee_air.gd")
const Form=preload("res://rock_form.gd")
const Grip=preload("res://tor_motion.gd")

static func _space(r,at:Vector3,axis:Vector3)->bool:
	var side=U.cross(axis)
	var prev=-INF
	for k in [-2.,-1.,0.,1.,2.]:
		var pos=at+axis*k
		var pad=r.point(pos.x,pos.z)
		if is_finite(prev) and absf(prev-pad.y)>.79:return false
		prev=pad.y
		for d in [-.36,0.,.36]:
			var q=pos+side*d
			q=r.point(q.x,q.z)
			if absf(pad.y-q.y)>.37 or r.normal_at(q.x,q.z).y<.721 or not Grip.clear(r,q,true):return false
			if r.camera_blocked(q+U*.55) or r.camera_blocked(q+U*1.25):return false
	return true

static func _cut(f,at:Vector3,axis:Vector3)->bool:
	var r=f.r
	var across=U.cross(axis)
	var bed=f.BED[f.zone]
	var left=1. if f.random.randi()%2 else -1.
	var offset=f.f(.65,1.76)
	var gap=f.f(.77,1.13)
	var prefix=f.field.list.size()
	var noses=[]
	for i in 2:
		var side=left if i==0 else -left
		var width=f.f(1.12,2.12)
		var depth=f.f(2.26,3.65)
		var q=at+side*(across*(width+gap)+axis*offset)
		q=r.point(q.x,q.z)
		if absf(q.y-at.y)>1.42 or f.field.highest(q.x,q.z)>q.y+.36:return false
		var height=clampf(bed[2]*f.f(.70,1.08),4.11,8.53) if i==0 else f.f(2.68,4.03)
		var crown=maxf(at.y+2.32,q.y+height)
		var h=(crown-q.y+.91)*.5
		var style=bed[6][i] if i==0 or f.zone in [1,3,7,10] else "wedge"
		var yaw=atan2(axis.x,axis.z)+f.f(-.16,.16)
		var dip=side*across*f.f(.14,.44)-axis*f.f(.05,.31)
		var rock=f._shape(Vector3(q.x,crown-h,q.z),width,depth,h,yaw,style,dip,Form.Shape.OUTCROP)
		if not f._accepted(rock):return false
		var lip=rock.rim(at)
		if lip.y<at.y+1.18 or absf(lip.x-at.x)>3.12:return false
		for k in [-2.,-1.,0.,1.,2.]:
			for margin in [-.46,.46]:
				var pos=at+axis*k+across*margin
				if rock.span(pos).y>r.height_at(pos.x,pos.z)+.04:return false
		noses.append([rock,style])
	for a in noses:f._append(a[0],a[1])
	for a in noses:
		var top=a[0].center
		top.y=a[0].span(top).y
		if not Grip.clear(r,top,true):
			f.field.rewind(prefix)
			return false
	if maxf(Air.exposure(r,at+U*.92,1.),Air.exposure(r,at+U*.92,-1.))>.74 or not _space(r,at,axis):
		f.field.rewind(prefix)
		return false
	return true

static func raise_pairs(f):
	var r=f.r
	var groups=[]
	r.set_meta("lee_cuts",groups)
	for k in 4:
		if r.walls[k].has("basin_kind"):continue
		var front=maxf(r.segment_z[k]+10.,77. if r.shore() else 11.)
		var back=r.segment_z[k+1]-10.
		if back<=front:continue
		var camp=r.camps[k].p
		f.random.seed=r.terrain_seed*91801+3307*k+1907*f.zone
		for attempt in 145:
			var d=f.f(front,lerpf(front,back,.73) if attempt<42 else back)
			var sign_x=1. if f.random.randi()%2 else -1.
			var side=lerpf(camp.x,r.trail_x(-d),.58)+sign_x*f.f(5.7,22. if attempt<45 else 32.)
			var at=r.point(side,-d)
			if r.normal_at(side,-d).y<.79 or f.field.highest(side,-d)>at.y+.04:continue
			if not f.guard.district(at,6.) or f.guard.room(at,at.y-2.,at.y+9.,6.5)<2.8:continue
			var axis=Vector3.BACK.rotated(U,f.f(-.42,.42))
			if not _space(r,at,axis):continue
			var first=f.field.list.size()
			if _cut(f,at,axis):
				groups.append({"p":at,"axis":axis,"first":first})
				break
