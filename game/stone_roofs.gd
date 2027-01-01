extends RefCounted
## Solid, double-sided cliff spurs. The underside and the tread have exactly
## the same triangulation. A small 2D index is shared by feet, head and camera.
## Rebuilt from quantised chart heights and course positions on each device.
const SIZE=16
const RADII=[0.35,0.68,0.875,1.0]
const RAYS=[Vector2(0,1),Vector2(.383,.924),Vector2(.707,.707),Vector2(.924,.383),
	Vector2(1,0),Vector2(.924,-.383),Vector2(.707,-.707),Vector2(.383,-.924),
	Vector2(0,-1),Vector2(-.383,-.924),Vector2(-.707,-.707),Vector2(-.924,-.383),
	Vector2(-1,0),Vector2(-.924,.383),Vector2(-.707,.707),Vector2(-.383,.924)]
const EMPTY=Vector2(10000.,-10000.)
const BUCKET=2.5
const RESERVE=16.
var roofs=[]
var _index={}
var _occupied={}
var _rng=RandomNumberGenerator.new()
var _last=Vector2.INF
var _height=EMPTY
var _incline=Vector3.UP

func ceiling(p:Vector3)->float:
	var h=span(p)
	return h.x if p.y<h.y-0.37 else 10000.

func upper(p:Vector3)->float:
	var h=span(p)
	return h.y if p.y>=h.y-0.37 else -10000.

func normal(p:Vector3)->Vector3:
	var h=span(p)
	return _incline if p.y>=h.y-0.37 else Vector3.UP

func blocks(p:Vector3)->bool:
	var h=span(p)
	return p.y>h.x-.16 and p.y<h.y+.19

func span(p:Vector3)->Vector2:
	if p.x==_last.x and p.z==_last.y:return _height
	_last=Vector2(p.x,p.z)
	_height=EMPTY
	_incline=Vector3.UP
	var key=Vector2i(floori(p.x/BUCKET),floori(p.z/BUCKET))
	if not _index.has(key):return EMPTY
	for tri in _index[key]:
		var dx=p.x-tri[0]
		var dz=p.z-tri[1]
		var u=dx*tri[2]+dz*tri[3]
		if u<-.000025 or u>1.000025:continue
		var v=dx*tri[4]+dz*tri[5]
		if v<-.000025 or u+v>1.000025:continue
		_height=Vector2(tri[6]+u*tri[7]+v*tri[8],tri[9]+u*tri[10]+v*tri[11])
		_incline=Vector3(tri[12],tri[13],tri[14])
		break
	return _height

func _put(a:Vector3,b:Vector3,c:Vector3,top_a:float,top_b:float,top_c:float):
	var e=b-a
	var f=c-a
	var det=e.x*f.z-e.z*f.x
	var du=Vector2(f.z,-f.x)/det
	var dv=Vector2(-e.z,e.x)/det
	var slope=du*(top_b-top_a)+dv*(top_c-top_a)
	var n=Vector3(-slope.x,1.,-slope.y).normalized()
	var tri=PackedFloat32Array([a.x,a.z,du.x,du.y,dv.x,dv.y,a.y,e.y,f.y,top_a,top_b-top_a,top_c-top_a,n.x,n.y,n.z])
	var x0=floori((minf(a.x,minf(b.x,c.x))-.001)/BUCKET)
	var x1=floori((maxf(a.x,maxf(b.x,c.x))+.001)/BUCKET)
	var z0=floori((minf(a.z,minf(b.z,c.z))-.001)/BUCKET)
	var z1=floori((maxf(a.z,maxf(b.z,c.z))+.001)/BUCKET)
	for iz in range(z0,z1+1):
		for ix in range(x0,x1+1):
			var key=Vector2i(ix,iz)
			if not _index.has(key):_index[key]=[]
			_index[key].append(tri)

# Keep collisions independent of all weather, foliage and graphics options.
# Margin includes the space between the samples on each protected segment.
func _protect(p:Vector3,radius:float):
	var size=radius+10.
	var disc=Vector3(p.x,radius,p.z)
	for z in range(floori((p.z-size)/RESERVE),floori((p.z+size)/RESERVE)+1):
		for x in range(floori((p.x-size)/RESERVE),floori((p.x+size)/RESERVE)+1):
			var key=Vector2i(x,z)
			if not _occupied.has(key):_occupied[key]=[]
			_occupied[key].append(disc)

func _line(a:Vector3,b:Vector3,margin:float):
	var n=maxi(1,ceili(Vector2(a.x-b.x,a.z-b.z).length()/2.6))
	for i in n:_protect(a.lerp(b,float(i)/n),margin+.2)

func _vacant(p:Vector2,size:float)->bool:
	var key=Vector2i(floori(p.x/RESERVE),floori(p.y/RESERVE))
	if not _occupied.has(key):return true
	for a in _occupied[key]:
		var x=p.x-a.x
		var z=p.y-a.z
		if x*x+z*z<(a.y+size)*(a.y+size):return false
	return true

func seed_cliffs(r):
	roofs.clear()
	_index.clear()
	_occupied.clear()
	_last=Vector2.INF
	_height=EMPTY
	if not r.rugged or r.safe_line.is_empty():return
	_rng.seed=r.terrain_seed*74537+25679
	var prev:Vector3=r.camps[0].p
	for p in r.safe_line:
		_line(prev,p,5.1)
		prev=p
	for tile in r.tiles:_protect(tile.p,2.5)
	for camp in r.camps:_protect(camp.p,9.)
	for a in r.passages:_protect(Vector3(a.x,a.y,a.z),Vector2(a.w,a.l).length()+2.7)
	for b in r.bridges:_line(b.from,b.to,3.5)
	for hazard in r.hazards:_protect(r.tiles[hazard.id].p,4.8)
	# Inspect real cliff faces within walking distance of each piece of the
	# route. Favour side-facing lips which a traveller will see from below.
	var stride=_rng.randi_range(10,14)
	for k in range(0,r.safe_line.size(),stride):
		var best={}
		var score=0
		for j in range(k,mini(k+stride,r.safe_line.size())):
			var path:Vector3=r.safe_line[j]
			if r.walls[r._area(-path.z)].has("basin_kind"):continue
			if path.z>(-61. if r.biome==0 else -13.) or path.z<11.-r.DEPTH:continue
			var next:Vector3=r.safe_line[mini(j+1,r.safe_line.size()-1)]
			var last:Vector3=r.safe_line[maxi(j-1,0)]
			var across=Vector2(next.z-last.z,last.x-next.x).normalized()
			for side in [-1,1]:
				for i in 7:
					var d=side*(_rng.randi_range(10,14)+3*(i%4))
					var shift=Vector2(d,_rng.randi_range(-10,10))
					if i>=4:shift=across*d
					var p=Vector2(snappedf(path.x+shift.x,.75)+.32,snappedf(path.z+shift.y,.75)+.32)
					if p.x<r.X0+19. or p.x>r.X0+r.NX*r.CELL-19. or p.y<8.-r.DEPTH:continue
					if r.walls[r._area(-p.y)].has("basin_kind"):continue
					var n:Vector3=r.normal_at(p.x,p.y)
					if n.y>.69:continue
					var wide=_rng.randf_range(3.98,6.3 if i>=4 else 9.15)
					var deep=_rng.randf_range(4.13,5.8 if i>=4 else 7.3)
					var radius=maxf(wide,deep)+.2
					if not _vacant(p,radius):continue
					var out=Vector2(snappedf(n.x/n.y,.01),snappedf(n.z/n.y,.01)).normalized()
					var probe=p+out*(deep*.56)
					var grade:Vector3=r.normal_at(probe.x,probe.y)
					if grade.y<.68:continue
					var foot:Vector3=r.point(probe.x,probe.y)
					if r.biome==0 and foot.y<.75:continue
					var anchor=p-out*(deep*.60)
					var rear=r.height_at(anchor.x,anchor.y)
					var rise=rear-foot.y
					if rise<6.8 or rise>21.6:continue
					# Check intermediate spikes too. A shelf fixed just below a
					# needle can be unreachable from above without a glider.
					var ridge_ok=true
					for step in 6:
						var sample=anchor.lerp(probe,(step+1.)/7.)
						if r.height_at(sample.x,sample.y)-foot.y>21.6:
							ridge_ok=false
							break
					if not ridge_ok:continue
					var outer=p+out*(deep*1.05)
					var lip=r.height_at(outer.x,outer.y)
					if lip-foot.y>1.55 or foot.y-lip>4.3:continue
					var towards=Vector2(path.x-p.x,path.z-p.y).normalized()
					var facing=out.dot(towards)
					var grade_score=roundi(48.*grade.y+27.*facing+8.*out.y+minf(13.,rise)+.85*wide-absf(d)*.44)
					if grade_score+107<=score:continue
					var rank=grade_score
					var opening=foot+Vector3.UP*3.24
					var view=_view(r,opening,out,j)
					var visible=view.is_finite()
					if visible:rank+=99
					else:view=path
					if absf(lip-foot.y)<1.29:rank+=8
					if rank<=score:continue
					score=rank
					best={"p":Vector3(p.x,foot.y,p.y),"out":out,"radius":radius,"wide":wide,"deep":deep,
						"probe":foot,"rise":rise,"entry":Vector3(outer.x,lip,outer.y),"path":view,"visible":visible}
		if not best.is_empty():
			_sculpt(r,best)
			_protect(best.p,best.radius+2.)
			roofs.append(best)
	_occupied.clear()

func _view(r,opening:Vector3,out:Vector2,j:int)->Vector3:
	for shift in [0,-2,2,-5,5,-8,8]:
		var id=j+shift
		if id<0 or id>=r.safe_line.size():continue
		var path:Vector3=r.safe_line[id]
		var offset=Vector2(path.x-opening.x,path.z-opening.z)
		if offset.length_squared()>25.*25. or out.dot(offset)<.32:continue
		var look=path+Vector3.UP*1.59
		var visible=true
		for sample in range(1,14):
			var q=look.lerp(opening,sample/14.)
			if r.height_at(q.x,q.z)>q.y-.27:
				visible=false
				break
		if visible:return path
	return Vector3.INF

func _sculpt(r,q:Dictionary):
	var out:Vector2=q.out
	var lateral=Vector2(out.y,-out.x)
	var bottom=PackedVector3Array()
	var top=PackedVector3Array()
	var idx=PackedInt32Array()
	var mouth=minf(_rng.randf_range(3.9,6.6),q.rise-2.6)
	var thick=minf(_rng.randf_range(2.2,5.75),q.rise-mouth-.3)
	var slant=_rng.randf_range(-.26,.26)
	var fangs=_rng.randf_range(.71,1.64)
	var skew=_rng.randf_range(-.49,.49)
	var stronger=1. if _rng.randf()>.5 else -1.
	var bridge=1. if _rng.randf()>.42 else .45
	var jaw=_rng.randf_range(.34,.76)
	var pitch=lerpf(.02,.36,inverse_lerp(.34,.76,jaw))
	var pinch=lerpf(.72,.89,inverse_lerp(.71,1.64,fangs))
	var ridge=_rng.randf_range(.94,2.17)
	var rim=PackedFloat32Array()
	for i in SIZE:rim.append(_rng.randf_range(.78,1.) if i%8 else 1.)
	bottom.append(q.p+Vector3.UP*(mouth+.46))
	top.append(q.p+Vector3.UP*(mouth+thick))
	for layer in RADII.size():
		var radius=RADII[layer]
		for i in SIZE:
			var dir:Vector2=RAYS[i]
			var spread=lerpf(_rng.randf_range(.94,1.),rim[i],radius)
			var x=dir.x*radius*spread
			var z=dir.y*radius*spread
			var lateral_shift=q.wide*x*(1.-skew*z*.41)
			var delta=out*(q.deep*z*(1. if z>0 else .82))+lateral*lateral_shift
			if delta.length()>q.radius-.1:delta=delta.normalized()*(q.radius-.1)
			var position=q.p+Vector3(delta.x,0,delta.y)
			var rake=slant*lateral_shift-.51*z
			var fang=fangs*x*x
			var lower=mouth+.47-fang-.62*z*z+rake+_rng.randf_range(-.23,.21)
			var upper=mouth+thick-fang*.73+rake-.41*radius+_rng.randf_range(-.33,.34)
			# Grow thick weathered cheeks into the real hillside. One
			# shoulder can be broken off, leaving an oblique window.
			var flank=1. if x*stronger>0. else bridge
			var wing=smoothstep(.14+pitch*.32,pinch,absf(x+skew*z*.16)+pitch*z*.69)*flank
			var edge=smoothstep(.47,1.,absf(x))*flank
			var bed=r.height_at(position.x,position.z)-q.p.y
			var toe=clampf(bed-.93,-3.21,.34)
			lower=lerpf(lower,minf(lower,toe),wing)
			# Each brow is thinner and irregular at the mouth. Beyond
			# the vaulted interior the crown breaks into tilted facets.
			var spine=smoothstep(.23,.71,x*stronger+.11*z)*(1.-smoothstep(.79,.99,radius))
			upper+=ridge*spine*1.28
			var wear=smoothstep(.61,1.,radius)
			var exposed=clampf(z*.91+.27-absf(x)*.46,0.,1.)
			var taper=wear*(.45+.49*exposed)*(1.-.75*wing)
			lower+=(upper-lower)*taper*jaw
			upper-=(upper-lower)*taper*.81
			upper-=edge*clampf(upper-toe,0.,5.29)*.69
			bottom.append(position+Vector3.UP*lower)
			top.append(position+Vector3.UP*maxf(upper,lower+.72))
			var a=1+layer*SIZE+i
			var b=1+layer*SIZE+(i+1)%SIZE
			if layer==0:idx.append_array(PackedInt32Array([0,a,b]))
			elif i%2==0:idx.append_array(PackedInt32Array([a-SIZE,a,b,a-SIZE,b,b-SIZE]))
			else:idx.append_array(PackedInt32Array([a-SIZE,a,b-SIZE,b-SIZE,a,b]))
	q["base"]=bottom
	q["cap"]=top
	q["tri"]=idx
	for j in range(0,idx.size(),3):
		var a=idx[j]
		var b=idx[j+1]
		var c=idx[j+2]
		_put(bottom[a],bottom[b],bottom[c],top[a].y,top[b].y,top[c].y)
