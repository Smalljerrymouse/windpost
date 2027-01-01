extends RefCounted
## Contact and art use the same shoreline. Intersect it with each of the
## terrain's actual triangles so it follows creases without bridging gaps.
const Batch=preload("res://alpine_mesh.gd")
const Sites=preload("res://risk_site.gd")
const U=Vector3.UP
const BASE=[Color("4e3037"),Color("3689b2"),Color("70325a")]
const EDGE=[Color("bc5031"),Color("95e0eb"),Color("c96883")]
const LINE=[Color("ff5224"),Color("26729d"),Color("b8736d")]
const LIGHT=[Color("ffdc6a"),Color("ddffff"),Color("eec871")]

static func build(parent,r,mat):
	if not r.has_meta("risk_sites"):return
	var wash=mat.duplicate()
	wash.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	for site in r.get_meta("risk_sites"):
		var m=Batch.new()
		_surface(m,r,site)
		m.emit(parent,wash,"WildGround").visibility_range_end=52.
		m=Batch.new()
		_fissures(m,r,site)
		_edge(m,r,site)
		m.emit(parent,mat,"Seams").visibility_range_end=52.

static func _surface(m,r,s):
	var c=Vector2(s.p.x,s.p.z)
	var dx=Vector2(r.CELL,0.)
	var dz=Vector2(0.,-r.CELL)
	var origin=Vector2(r.X0,r.Z0)
	var ix=floori((c.x-r.X0)/r.CELL)
	var iz=floori((r.Z0-c.y)/r.CELL)
	for x in range(ix-3,ix+4):
		for z in range(iz-3,iz+4):
			var a=origin+x*dx+z*dz
			for face in [PackedVector2Array([a,a+dx,a+dz]),PackedVector2Array([a+dx+dz,a+dz,a+dx])]:
				for poly in Geometry2D.intersect_polygons(face,s.bank):
					var tris=Geometry2D.triangulate_polygon(poly)
					var shade=.98+.095*cos(x*12.31+z*4.31+face[0].x)
					for i in tris:
						var q=poly[i]
						var edge=smoothstep(.46,.95,c.distance_to(q)/s.radius)
						var tint=BASE[s.kind].lerp(EDGE[s.kind],edge)*shade
						tint.a=.88-.60*edge
						m.vertices.append(r.point(q.x,q.y)+U*.012)
						m.colors.append(tint)

static func _point(r,q:Vector2,h:float)->Vector3:
	return r.point(q.x,q.y)+U*h

static func _vein(m,r,s,a:Vector2,b:Vector2,width:float,taper:float):
	var count=ceili(a.distance_to(b)/.18)
	var w=(b-a).orthogonal().normalized()*width
	var ink=LINE[s.kind]
	var fine=LIGHT[s.kind]
	var lo=_point(r,a-w,.025)
	var hi=_point(r,a+w,.025)
	var mid=_point(r,a,.029)
	for i in range(1,count+1):
		var u=i/float(count)
		var span=w*lerpf(1.,taper,u)*(.86+.23*sin(i*1.91+a.x))
		var q=a.lerp(b,u)+span*(sin(i*4.71)*.43 if i<count else 0.)
		var l=_point(r,q-span,.025)
		var h=_point(r,q+span,.025)
		var t=_point(r,q+span*.22,.029)
		m.band(lo,l,t,mid,ink*.78,ink)
		m.band(mid,t,h,hi,fine,fine.lerp(ink,.44))
		lo=l
		hi=h
		mid=t

static func _fissures(m,r,s):
	# A fault crosses the shelf. Short tributaries fork at the bends and
	# taper towards the shore. Spores grow in the smaller offshoots.
	var c=Vector2(s.p.x,s.p.z)
	var edge=s.bank
	var w=[.104,.058,.048][s.kind]
	var spine=[edge[1],c.lerp(edge[0],.65),c.lerp(edge[2],.37),
		c.lerp(edge[6],.18),c.lerp(edge[10],.46),c.lerp(edge[9],.59),edge[10]]
	for i in range(1,spine.size()):
		_vein(m,r,s,spine[i-1],spine[i],w,.31 if i==6 else .84)
	for arm in [[1,16,15],[2,3,4],[3,6,5],[4,12,13],[5,8,7]]:
		var start=spine[arm[0]]
		var bend=c.lerp(edge[arm[1]],.73)
		var fork=start.lerp(bend,.56)
		var tip=edge[arm[2]]
		var cut=c.lerp(edge[arm[1]+1],.76)
		_vein(m,r,s,start,bend,w*.76,.64)
		_vein(m,r,s,bend,tip,w*.47,.04)
		_vein(m,r,s,fork,cut,w*.43,.05)

static func _edge(m,r,s):
	var c=Vector2(s.p.x,s.p.z)
	for i in s.bank.size():
		var a=s.bank[i]
		var u=(c-a).normalized()
		var q=_point(r,a,0.)
		var axis=Vector3(u.x,0.,u.y)
		var k=.8+.25*sin(i*31.47+s.p.x)
		match s.kind:
			Sites.ICE:
				m.stone(q,Vector3(.31,.13,.24)*k,Color("d5f3f8"),5)
				if i%3==0:
					for j in 3:
						var root=q+axis.cross(U)*.18*(j-1)
						var tip=root+U*k*(.79 if j==1 else .46)+axis*.21*(j-1)
						m.pole(root-U*.08,tip,.141,.01,Color("9ae9f7"),5)
						m.pole(root+axis*.09,tip,.05,.0,Color("e1f9ff"),4)
			Sites.HEAT:
				m.stone(q,Vector3(.29,.21,.34)*k,Color("5b3941"),6)
				if i%2==1:
					var hot=_point(r,a+u*.32,.033)
					m.stone(hot,Vector3(.17,.12,.14),Color("ff8524"),5)
					m.stone(hot+U*.09,Vector3(.105,.048,.091),Color("ffdd68"),5)
			Sites.SPORES:
				for j in 3:
					var p=_point(r,a+u*(.32+j*.53),.02)
					var h=(.23 if j==0 and i%2 else .09)*k
					m.stone(p,Vector3(h,h*1.24,h),Color("c55c88"),6)
					m.stone(p+U*h,Vector3(.66,.48,.66)*h,Color("ffe28e"),5)
