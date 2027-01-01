extends RefCounted
## A pressure-fed lily can only grow under a real, open lip. The inlet
## follows the visible outcrop, not the route graph or the camera.
const U=Vector3.UP
const XZ=Vector3(1.,0.,1.)
const RADIUS=1.06
const ALLOT=6
const Region=preload("res://natural_region.gd")

static func plan(r)->Array:
	var chosen=[]
	if r.zone!=2 or r.tors==null or r.living==null:return chosen
	var mouths=[[],[],[],[]]
	var source=r.living.springs.fault
	for face in source.sectors:
		mouths[face.part].append(face)
	# First use mapped waterfalls. Supplement their dry margins with
	# smaller catchments selected from the actual shape of the rim.
	var rng=RandomNumberGenerator.new()
	for t in r.tors.list:
		if t.bound<1.82 or t.edge.size()<4 or absf(t.center.x)>108.:continue
		if t.center.z> -7. or t.center.z< -r.DEPTH+2.:continue
		if r.tors.tags[t.idx] in ["trunk","spire","cap","isle","sail"]:continue
		var k=r._area(-t.center.z)
		var start=r.camps[k].p
		if t.center.y<start.y-15.:continue
		var next=r.camps[k+1].p
		var toward=((start-t.center)*XZ).normalized()
		var line=lerpf(start.x,next.x,clampf(inverse_lerp(start.z,next.z,t.center.z),.0,1.))
		rng.seed=Region.field_seed(r,1491)+t.idx*17
		var pick={}
		var rank=-999.
		for i in t.edge.size():
			var a=t.top[t.edge[i]]
			var b=t.top[t.edge[(i+1)%t.edge.size()]]
			var side=(b-a)*XZ
			var w=side.length()
			if w<.84:continue
			var mid=(a+b)*.5
			var n=U.cross(side/w)
			if n.dot(mid-t.center)<0.:n=-n
			var exposure=n.dot(toward)*.8+n.z*.48
			if exposure<.04:continue
			var score=exposure+minf(w*.07,.38)+rng.randf()*.38-absf(line-mid.x)*.032
			if score<=rank and score<.0:continue
			rank=score
			pick={"id":t.idx,"at":mid,"n":n,"t":side/w,"w":w,"power":0.,
				"part":k,"key":rng.randi(),"rank":rank}
			mouths[k].append(pick)
	for faces in mouths:
		faces.sort_custom(func(a,b):
			if a.power!=b.power:return a.power>b.power
			if a.rank!=b.rank:return a.rank>b.rank
			return a.id<b.id)
		var n=0
		for face in faces:
			if n>=ALLOT:break
			if not _room(r,chosen,face):continue
			var site=_jet(r,face)
			if site.is_empty():continue
			chosen.append(site)
			n+=1
	return chosen

static func _room(r,others,face)->bool:
	if face.at.z> -7. or face.at.z< -r.DEPTH+3.:return false
	for camp in r.camps:
		if ((face.at-camp.p)*XZ).length_squared()<68.:return false
	for b in r.bridges:
		if Geometry3D.get_closest_point_to_segment(face.at*XZ,b.from*XZ,b.to*XZ).distance_to(face.at*XZ)<4.45:return false
	for a in others:
		if a.id==face.id or ((a.q-face.at)*XZ).length_squared()<144.:return false
	return true

static func _floor(r,q:Vector3)->float:
	return maxf(r.height_at(q.x,q.z),r.upper_floor(q))

static func _jet(r,f)->Dictionary:
	var lip=f.at
	var dry=lip-f.n*.71
	var h=_floor(r,dry+U*.42)
	if absf(h-lip.y)>.32:return {}
	dry.y=h
	if r.footing(dry).y<.73 or r.camera_blocked(dry+U*1.3) or r.roof(dry)<h+1.97:return {}
	if r.living.occupied(dry,.41):return {}
	var mouth=lip+f.n*.19
	if r.camera_blocked(mouth-U*.48):return {}
	for reach in [1.34,1.68,1.95,2.20]:
		var p=lip+f.n*reach
		p.y=_floor(r,p-U*.45)
		var rise=lip.y-p.y
		if rise<2.86 or rise>14.4:continue
		if r.footing(p).y<.728 or r.in_waterway(p):continue
		if r.living.occupied(p,.81) and f.power<=.0:continue
		if not _clear(r,p,lip,f.n):continue
		# The visible spout is allowed to splash on a slope, but never
		# discharge right through a second stone or across a cave roof.
		var sink=mouth
		sink.y=_floor(r,mouth-U*.5)
		if sink.y>lip.y-1.64 or sink.y<p.y-8. or r.roof(sink)<mouth.y-.23:continue
		return {"p":p,"q":lip,"run":dry,"n":f.n,"mouth":mouth,"sink":sink,"part":f.part,
			"key":f.key,"id":f.id,"river":f.power>0.,"height":rise,"creek":_runoff(r,sink,f.n)}
	return {}

# Trace at the actual rock height. Stop at the pool rim, another drop
# or a reverse grade; never bridge a void with a flat blue strip.
static func _runoff(r,start:Vector3,n:Vector3)->PackedVector3Array:
	var out=PackedVector3Array([start])
	var heading=n
	for step in 15:
		var p=out[-1]
		var best=.0
		var chosen=p
		var forward=heading
		for a in [.0,-.54,.54,-1.16,1.16]:
			var steer=heading.rotated(U,a)
			var q=p+steer*.34
			q.y=_floor(r,q+U*.05)
			var dy=p.y-q.y
			if dy<.001 or dy>.52:continue
			var weight=dy-.012*absf(a)
			if weight<=best or r.camera_blocked(q+U*.26):continue
			var mid=p.lerp(q,.5)
			if absf(mid.y-_floor(r,mid))>.057:continue
			best=weight
			chosen=q
			forward=steer
		if best<=.0:break
		heading=forward
		out.append(chosen)
	return out

static func _clear(r,p:Vector3,lip:Vector3,n:Vector3)->bool:
	if r.camera_blocked(p+U*1.44) or r.roof(p)<lip.y+2.15:return false
	# Probe the disk's rim, not just its centre. Require one walk-in edge.
	for i in 10:
		var e=p+n.rotated(U,i*TAU*.10)*(RADIUS+.04)
		var h=_floor(r,e+U*.33)
		if h>p.y+.77 or (i==0 and absf(h-p.y)>.56):return false
		e.y=maxf(h,p.y)
		if r.roof(e)<lip.y+2.15 or r.camera_blocked(e+U*1.31):return false
		if r.camera_blocked(Vector3(e.x,lip.y+.63,e.z)):return false
	return true
