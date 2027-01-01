extends RefCounted
## Coastal joints and wave-cut recesses. The 1.5 m grid drives both the
## visible triangles and player contact. Only projecting lips need a second
## surface, built with the same Tor mesh/underside queries as inland cliffs.
const Field=preload("res://tor_field.gd")
const Stone=preload("res://tor.gd")
const LIMIT=84.
const EXTENT=76.
const FREE=8.
var clear=PackedFloat32Array()
var dice=RandomNumberGenerator.new()
var stride:int
var cell:float
var x0:float
var z0:float
var rows:int

func _guard(p:Vector3,radius:float):
	var span=radius+FREE
	if -p.z>LIMIT+span or absf(p.x)>EXTENT+span:return
	var fx=(p.x-x0)/cell
	var fz=(z0-p.z)/cell
	var n=span/cell
	for iz in range(maxi(0,ceili(fz-n)),mini(rows,floori(fz+n))+1):
		var dz=(iz-fz)*cell
		for ix in range(maxi(0,ceili(fx-n)),mini(stride-1,floori(fx+n))+1):
			var dx=(ix-fx)*cell
			var id=iz*stride+ix
			clear[id]=minf(clear[id],sqrt(dx*dx+dz*dz)-radius)

func _reserve(r):
	# Leave a full cell diagonal around the protected area so interpolation
	# on a triangle that straddles the boundary still gives the original y.
	clear.resize((rows+1)*stride)
	clear.fill(FREE)
	for c in r.camps:_guard(c.p,10.)
	for t in r.tiles:_guard(t.p,1.55 if t.item or t.kind!="rock" or t.get("sign",false) else .45)
	for h in r.hazards:_guard(r.tiles[h.id].p,2.5)
	var prev:Vector3=r.camps[0].p
	for p:Vector3 in r.safe_line:
		if maxf(p.z,prev.z)> -LIMIT-14.:
			var n=maxi(1,ceili(prev.distance_to(p)/1.5))
			for i in n:_guard(prev.lerp(p,i/float(n)),3.75)
		prev=p
	for b in r.bridges:
		if maxf(b.from.z,b.to.z)< -LIMIT-12.:continue
		var n=maxi(1,ceili(b.from.distance_to(b.to)/1.35))
		for i in n+1:_guard(r.bridge_point(b,i/float(n)),2.3)
	if r.grottes!=null:
		for a in r.grottes.roofs:_guard(a.p,a.radius+.6)
	if r.tors!=null:
		for a in r.tors.list:_guard(a.center,a.bound+.45)
	for a in r.passages:
		if a.z+a.l< -LIMIT-FREE:continue
		for iz in range(maxi(0,floori((z0-a.z-a.l-FREE)/cell)),mini(rows,ceili((z0-a.z+a.l+FREE)/cell))+1):
			var dz=maxf(0.,absf(z0-iz*cell-a.z)-a.l)
			for ix in range(maxi(0,floori((a.x-a.w-FREE-x0)/cell)),mini(stride-1,ceili((a.x+a.w+FREE-x0)/cell))+1):
				var dx=maxf(0.,absf(x0+ix*cell-a.x)-a.w)
				var id=iz*stride+ix
				clear[id]=minf(clear[id],sqrt(dx*dx+dz*dz))

func carve(r):
	stride=r.STRIDE
	cell=r.CELL
	x0=r.X0
	z0=r.Z0
	rows=floori((LIMIT+z0)/cell)
	_reserve(r)
	dice.seed=r.terrain_seed*13267+9157
	var stone=FastNoiseLite.new()
	stone.seed=dice.randi()&0x7fffffff
	stone.frequency=.089
	stone.fractal_octaves=2
	var old:PackedFloat32Array=r.values
	var field=old.duplicate()
	var groups=[[],[],[],[]]
	for iz in range(ceili((z0+8.)/cell),rows):
		var d=iz*cell-z0
		var envelope=smoothstep(8.,15.,d)*(1.-smoothstep(61.,LIMIT,d))
		for ix in range(ceili((-EXTENT-x0)/cell),floori((EXTENT-x0)/cell)+1):
			var i=iz*stride+ix
			var h=old[i]
			if h<.85 or clear[i]<=2.16:continue
			var x=x0+ix*cell
			var dx=(old[i+1]-old[i-1])/(2.*cell)
			var dz=(old[i+stride]-old[i-stride])/(2.*cell)
			var slope=sqrt(dx*dx+dz*dz)
			if slope<.34:continue
			# An inclined seam bends around the headland. Elongated ribs
			# split into smaller wedges where the second joint cuts across.
			var fault=stone.get_noise_3d(x*.46,d*.58,h*.43)
			var cut=stone.get_noise_3d(x*.86-h*.27,1.13*d+h*.51,31.+h*.58)
			var rib=1.-smoothstep(.04,.49,absf(cut+.22*fault))
			var wear=envelope*smoothstep(2.16,4.85,clear[i])*smoothstep(.85,3.5,h)
			wear*=smoothstep(.34,1.16,slope)*(1.-smoothstep(58.,EXTENT,absf(x)))
			var delta=clampf(3.8*fault+3.45*(rib-.56),-3.4,3.5)*wear
			field[i]=snappedf(maxf(.6,h+delta),1./64.)
			# Keep the first ford and its climbing face free of overhangs.
			# The exposed upper banks beyond it can support projecting rock.
			if d<22. or wear<.29 or d>65. or h<2.2:continue
			# Sample each side of the tidal channel independently. The
			# existing bank nearest the mouth gets a few smaller broken lips.
			var slot=0 if x*r.passages[0].x>0 else 1
			if d>32. or absf(x)>29.:slot+=2
			groups[slot].append(i)
	r.values=field
	var lips=[]
	for slot in groups.size():
		_outcrops(r,groups[slot],[4,4,8,8][slot],lips)
	# A few thin, fractured seams above the first ford. Only the strongest
	# exposed joint on each bank receives a cluster. No regular terraces.
	for side in [-1,1]:_joint(r,side,lips)

func _joint(r,side:int,lips:Array):
	var best=1.45
	var root=Vector3.INF
	for iz in range(ceili((z0+19.)/cell),floori((z0+22.)/cell)+1):
		for step in range(4,23):
			var ix=(stride-1)/2+step*side
			var id=iz*stride+ix
			if minf(clear[id],clear[id+side])<3.2:continue
			var rise=(r.values[id+side]-r.values[id])/cell
			if rise<1.25 or r.values[id]<1.4:continue
			var wall=Vector3(x0+(ix+.5*side)*cell,0,z0-iz*cell)
			wall.y=r.height_at(wall.x,wall.z)
			var score=rise-.046*step+dice.randf_range(-.15,.15)
			if score>best:
				root=wall
				best=score
	if not root.is_finite():return
	for n in 3:
		var p=root
		if n>0:
			p.x+=side*dice.randf_range(.23,.64)*(1 if n==1 else -1)
			p.z+=dice.randf_range(.38,.74)*(1 if n==2 else -1)
			p.y=r.height_at(p.x,p.z)
		if p.y<1.25:continue
		var normal:Vector3=r.normal_at(p.x,p.z)
		if normal.y>.72:continue
		var angle=atan2(normal.x,normal.z)+dice.randf_range(-.29,.29)
		var width=dice.randf_range(.85,1.09) if n==0 else dice.randf_range(.42,.73)
		var h=width*dice.randf_range(.34,.64)
		var t=Stone.new()
		t.build(p-Vector3.UP*.12*h,width,width*.71,h,angle,dice.randi())
		if p.z+t.bound> -18.0:continue
		var id=roundi((z0-p.z)/cell)*stride+roundi((p.x-x0)/cell)
		if clear[id]<t.bound+1.12:continue
		var hidden=false
		for a in lips:
			var contact:Vector2=a.span(p)
			if contact.x<p.y and contact.y>p.y+h*.67:hidden=true;break
		if hidden:continue
		if r.tors==null:r.tors=Field.new()
		r.tors.append(t,"shore")
		lips.append(t)

func _outcrops(r,sites:Array,limit:int,lips:Array):
	var placed=0
	for attempt in mini(sites.size(),limit*10):
		if placed==limit:break
		var pick=dice.randi_range(attempt,sites.size()-1)
		var i:int=sites[pick]
		sites[pick]=sites[attempt]
		var q=Vector3(x0+(i%stride)*cell,r.values[i],z0-(i/stride)*cell)
		var outer=absf(q.x)>29. or q.z< -32.
		var w=dice.randf_range(1.5,3.35)*(1.47 if outer else 1.)
		var depth=w*dice.randf_range(.44,.83)
		var height=minf(q.y*.53,w*dice.randf_range(.38,1.06))
		if height<.72 or w>clear[i]-.15:continue
		var near=false
		for t in lips:
			if q.distance_squared_to(t.center)<pow((w+t.bound)*.83,2):near=true;break
		if near:continue
		var n:Vector3=r.normal_at(q.x,q.z)
		if n.y>.89:continue
		var turn=atan2(n.x,n.z)+dice.randf_range(-.52,.52)
		# The centre penetrates the bank. Require both rock embedded in
		# the face and enough open cap to offer a genuine foothold.
		var lip=Stone.new()
		lip.build(q-Vector3.UP*.19*height,w,depth,height,turn,dice.randi())
		if lip.bound+.12>clear[i]:continue
		var roots=0
		var bare=0
		for j in lip.edge:
			var v:Vector3=lip.top[j]
			var base:float=r.height_at(v.x,v.z)
			if base>v.y:roots+=1
			if lip.bottom[j].y>base+.34:bare+=1
		if roots<2 or bare<2:continue
		if r.tors==null:r.tors=Field.new()
		r.tors.append(lip,"shore")
		lips.append(lip)
		placed+=1
