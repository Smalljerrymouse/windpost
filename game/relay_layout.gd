extends RefCounted
## Pair two independently walkable lips on the finished terrain. Never use
## the authored main line, the blind explorer's results or the level RNG.
const U=Vector3.UP
const H=Vector3(1.,0.,1.)
const HELP={0:0,1:1,2:0,3:3,4:4,6:6,7:6,8:8,9:0,10:10}

static func path(a:Vector3,b:Vector3,u:float,arch:float)->Vector3:
	return a.lerp(b,u)+U*(.085+4.*arch*u*(1.-u))

static func _clear(r,p:Vector3,head:float)->bool:
	if r.height_at(p.x,p.z)>p.y+.033 or r.roof(p)<p.y+head:return false
	if r.tors!=null and (r.tors.blocks(p+U*.25) or r.tors.blocks(p+U*1.32)):return false
	return not r.camera_blocked(p+U*.67)

static func _lip(r,p:Vector3)->bool:
	if r.footing(p).y<.785 or not _clear(r,p,2.1):return false
	for v in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var q=p+v*.56
		var h=maxf(r.upper_floor(q),r.height_at(q.x,q.z))
		if absf(h-p.y)>.32 or not _clear(r,Vector3(q.x,h,q.z),1.82):return false
	return true

static func _probe(r,a:Vector3,b:Vector3,kind:int)->float:
	var run=((b-a)*H).length()
	var side=(b-a).cross(U).normalized()
	var arch=clampf(.12*run,.59,1.32)
	if kind in [0,4]:arch=minf(.52,run*.062)
	if kind in [8,9]:
		var intervals=maxi(3,roundi(run/2.56))
		# Leave headroom for a regular loaded jump, even without a spring.
		arch=minf(arch,(1.075-absf(b.y-a.y)/intervals)*intervals/(4.*(1.-1./intervals)))
		if arch<.12:return -1.
	if kind==7:arch=0.
	if kind==10 and b.y<a.y-2.5:return -1.
	var n=ceili(run/(.246 if kind in [1,3,6] else .437))
	var air=0.
	for i in range(1,n):
		var u=i/float(n)
		var p=path(a,b,u,arch)
		var h=maxf(r.height_at(p.x,p.z),r.upper_floor(p))
		if i%4==1:
			for camp in r.camps:
				if camp.p.distance_squared_to(p)<121.:return -1.
		if kind in [0,1,3,4,6] and h>p.y-.046:return -1.
		if i%5==1 and (r.living.occupied(p,.59) or (r.bridge_here(p,r.row_of(p.z))!=null and absf(r.bridge_y(p,r.row_of(p.z))-p.y)<2.4)):return -1.
		if kind==7:
			if absf(h-p.y)>.64 or r.footing(Vector3(p.x,h,p.z)).y<.725 or not _clear(r,Vector3(p.x,h,p.z),3.15):return -1.
			continue
		if p.y-h>1.32:air+=1.
		var head=3.45 if kind in [8,10] else (3.16 if kind==1 else 2.22)
		if not _clear(r,p,head):return -1.
		for sign_ in [-.65,.65]:
			var q=p+side*sign_
			if not _clear(r,q+U*.12,head):return -1.
		if kind in [8,10] and r.camera_blocked(p+U*2.88):return -1.
	if kind!=7 and air<2. and b.y-a.y<1.7 and not (kind==0 and a.y<-.65):return -1.
	return arch

static func _spacing(routes:Array,a:Vector3,b:Vector3)->bool:
	for s in routes:
		if absf(a.z-s.a.z)>32.:continue
		if s.a.distance_squared_to(a)<118. or s.b.distance_squared_to(a)<36. or s.a.distance_squared_to(b)<36. or s.b.distance_squared_to(b)<64.:return false
	return true

static func _options(r,a:Vector3,rocks:Array,kind:int)->Array:
	var pts=[]
	var steep=kind==1
	var ceiling=7.45 if steep else (3.35 if kind in [0,4,7,8,9] else (5.92 if kind==10 else 4.65))
	var bias=2.0 if steep else (-4.2 if kind==10 else -1.88)
	for b:Vector3 in rocks:
		if absf(b.x-a.x)>15. or b.z>a.z+2. or b.z<a.z-15.:continue
		var rise=b.y-a.y
		if rise<bias or rise>ceiling:continue
		var length=((b-a)*H).length()
		if length<5.4 or length>14.8 or rise>length*(.455 if kind in [0,4,7,8,9] else .85):continue
		pts.append([rise*(1.72 if steep else .55)+.61*(a.z-b.z)-.32*absf(length-10.),b])
	if pts.size()<5 or kind==7:
		for i in 16:
			var dir=Vector3.FORWARD.rotated(U,(i%8-3.5)*.39)
			var b=a+dir*(7.2 if i<8 else 11.8)
			b.y=r.height_at(b.x,b.z)
			if r._area(-b.z)!=r._area(-a.z):continue
			if b.y-a.y<bias or b.y-a.y>ceiling:continue
			pts.append([.4*(a.z-b.z)+.4*(b.y-a.y)-1.,b])
	pts.sort_custom(func(x,y):return x[0]>y[0])
	return pts

func plan(j)->Array:
	var r=j.r
	var routes=[]
	var aid=j.lineage.keys()
	if r.zone==5 and aid.is_empty():return routes
	aid.sort()
	var rocks=[[],[],[],[]]
	var takeoffs=[[],[],[],[]]
	for s in r.living.sites:
		# Do not put an idle deck on nectar, vents or a native jump.
		for n in 4:
			var q=s.p+Vector3.RIGHT.rotated(U,n*PI*.5+.34)*(s.radius+2.68)
			q.y=maxf(r.height_at(q.x,q.z),r.upper_floor(q))
			if absf(q.y-s.p.y)<1.76 and r._area(-q.z)==s.part:
				takeoffs[s.part].append(q)
				rocks[s.part].append(q)
	if r.tors!=null:
		for t in r.tors.list:
			if t.bound<1.26 or r.tors.tags[t.idx] in ["spire","trunk"]:continue
			var q=t.top[0]
			if q.z> -8. or q.z< -r.DEPTH+6. or absf(q.x)>109.:continue
			var k=r._area(-q.z)
			if q.y<r.camps[k].p.y-9. or q.y<r.height_at(q.x,q.z):continue
			rocks[k].append(q)
			if q.y<r.camps[k+1].p.y+3.:
				takeoffs[k].append(q)
	for k in 4:
		var start=routes.size()
		var maximum=5 if r.zone!=5 else mini(4,1+int(aid.size()/2))
		var attempts=0
		for a:Vector3 in takeoffs[k]:
			if routes.size()-start>=maximum or attempts>=110:break
			if a.distance_squared_to(r.camps[k].p)<80. or not _spacing(routes,a,a):continue
			attempts+=1
			if r.living.occupied(a,1.06) or not _lip(r,a):continue
			var sender=r.zone if r.zone!=5 else aid[routes.size()%aid.size()]
			var kind=r.zone if r.zone!=5 else HELP[sender]
			var candidates=_options(r,a,rocks[k],kind)
			for i in mini(7,candidates.size()):
				var b=candidates[i][1]
				if not _spacing(routes,a,b) or r.living.occupied(b,1.06) or not _lip(r,b):continue
				if b.distance_squared_to(r.camps[k+1].p)<80. or b.distance_squared_to(r.camps[k].p)<80.:continue
				if kind in [8,9,10] and r.zone!=5 and r.walls[k].has("water"):
					var basin=r.walls[k]
					if a.y<basin.water+.12 or b.y<basin.water+.12:continue
				var arch=_probe(r,a,b,kind)
				if arch<0:continue
				var direction=((b-a)*H).normalized()
				var length_=(H*(b-a)).length()
				var pads=[]
				var count=maxi(2,roundi(length_/2.56)-1)
				for n in count:pads.append(path(a,b,(n+1.)/(count+1.),arch))
				routes.append({"a":a,"b":b,"step":k,"span":length_,"dir":direction,"arch":arch,
					"kind":kind,"sender":sender,"gift":r.zone==5,"pads":pads,"phase":fposmod(absf(a.x+a.z)*.213,1.),
					"until":-100.,"start":-100.,"pos":a,"u":0.,"light":0.,"held":false,
					"chain":-1,"stride":1,"mask":0})
				break
	return routes
