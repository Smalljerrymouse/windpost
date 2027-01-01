extends RefCounted
## The fruit is the same physical pickup as the one in the bag. Only its
## parent pads remain behind after it has been plucked.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const FRUIT=.684

static func _paddle(m,a,b,side,width,tint):
	var f=(b-a).normalized()
	var front=side.cross(f).normalized()
	var s=f.cross(front).normalized()
	var length=a.distance_to(b)
	var prev=[]
	for j in 6:
		var u=[0.,.21,.48,.72,.905,1.][j]
		var w=width*[.195,.728,1.,1.,.67,.15][j]
		var center=a+f*(u*length)
		var ring=[]
		for i in 9:
			var angle=TAU*i/9.
			ring.append(center+(s*sin(angle)+front*cos(angle)*.378)*w)
		if j:
			for i in ring.size():
				var k=(i+1)%ring.size()
				var c=tint.lightened(.056*j).darkened((1.-sin(i*1.14))*.085)
				m.band(prev[i],prev[k],ring[k],ring[i],c.darkened(.10),c)
				if j in [2,3,4] and (i+j)%2==1:
					var spine=ring[i].lerp(ring[k],.55)
					var tip=spine+(spine-center).normalized()*.032+U*.026
					m.tri(spine-s*.011,tip,spine+s*.011,Color("f5d58e"))
		prev=ring
	for j in 9:m.tri(b,prev[j],prev[(j+1)%9],tint.lightened(.3))

static func _plant(m,p:Vector3,seed_id:int):
	var a=sin(seed_id*39.2)*.84
	var side=X.rotated(U,a)
	var n=Z.rotated(U,a)
	var base=Color("22635a")
	var sage=Color("399476")
	_paddle(m,p-U*.087,p+U*.368,side,.158,base)
	_paddle(m,p+U*.261,p+U*(FRUIT+.063),side.rotated(U,-.24),.158,sage)
	for s in [-1.,1.]:
		var t=1.0+.19*sin(a*7.17+s)
		var root=p+U*.216+side*s*.056
		var end=root+(side*s*.319+U*.197+n*s*.103)*t
		_paddle(m,root,end,side,.13,Color("277967"))
		var peak=end+side*s*.024+U*(.236*t)
		_paddle(m,end-U*.057,peak,side.rotated(U,s*.67),.086,sage)
		for j in 5:
			var dir=X.rotated(U,j*1.257)
			var e=peak+dir*.059+U*.056
			var across=dir.cross(U)*.027
			m.tri(peak, e+across,e-across,Color("ffa844"))
		m.stone(peak+U*.043,Vector3(.036,.035,.039),Color("fff0b2"),5)
	m.stone(p+U*.015,Vector3(.22,.13,.175),Color("824f42"),7,a)
	for j in 5:
		var dir=X.rotated(U,j*1.257+a)
		m.stone(p+dir*.215,Vector3(.1,.088,.106),Color("af7547"),5,j*.861)
		var end=p+dir*.37+U*(.154+.07*sin(j*2.15))
		var wing=dir.cross(U)*.079
		m.wash(p+wing,end,p-wing,base,sage,base)

static func install(w):
	if not w.route.has_meta("wind_wash") or w.route.zone!=7:return
	# Each pad has its own culling centre at the base. A whole range of
	# plants has a distant midpoint even when a ripe fruit is arm's length.
	for t in w.route.tiles:
		if not t.get("wash",false) or t.item!=36:continue
		var m=Batch.new()
		_plant(m,Vector3.ZERO,t.seed)
		var node=m.emit(w.mid,w.geology_mat,"ShelteredPears")
		node.position=t.p
		node.visibility_range_end=62.
