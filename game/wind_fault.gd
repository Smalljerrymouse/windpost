extends RefCounted
## Shear the height mesh along faults. Select joints on large gradients,
## intercept them at an angle and drag some pieces inward. A younger,
## more fragmented fan is attached later by drift_field.gd. The erosion
## and the landings use the same height buffer as body, hands and terrain.
var rng=RandomNumberGenerator.new()
var joints=[]
var delta=PackedFloat32Array()
var touched=PackedInt32Array()
var ridge
var bank
var s=0
var cell=0.
var x0=0.
var z0=0.
var nx=0
var nz=0
var low=-10000.
var high=10000.

func _f(a:float,b:float)->float:
	return rng.randf_range(a,b)

func _fracture(origin:Vector3,normal:Vector3,length:float,width:float,breakage:float,dip:float,slack:float):
	var face=Vector2(normal.x,normal.z).normalized().rotated(dip)
	var axis=Vector2(face.y,-face.x)
	var crest=Vector2(origin.x,origin.z)
	var shift=_f(-1.,1.)
	var swing=_f(.63,1.66)
	var echo=_f(-.98,.98)
	var radius=length+width*.58
	var left=maxi(4,floori((origin.x-x0-radius)/cell))
	var right=mini(nx-4,ceili((origin.x-x0+radius)/cell))
	var near=maxi(4,ceili((z0-origin.z-radius)/cell))
	var far=mini(nz-4,floori((z0-origin.z+radius)/cell))
	var count=0
	for iz in range(near,far+1):
		var z=z0-iz*cell
		if -z<low or -z>high:continue
		for ix in range(left,right+1):
			var i=iz*s+ix
			if bank.protected[i]:continue
			var x=x0+ix*cell
			var v=Vector2(x,z)-crest
			var u=v.dot(axis)/length
			if absf(u)>1.:continue
			var t=v.dot(face)/width
			var b=t-.42*u*shift-.21*sin(swing*3.7*u+echo)
			if absf(b)>1.2:continue
			if not bank._clear(ridge,ix,iz):continue
			var grain=ridge.local_noise.get_noise_2d(x*1.42,z*1.57)
			var d=u*u+pow(absf(b),1.63)+grain*.18
			if d>1.:continue
			# Movement tapers to zero at the edge and also near protected
			# features. This avoids lifting the sole vertex beside a parcel.
			var amp=1.-smoothstep(.046,.99,d)
			if amp<.025:continue
			if bank.protected[i+1] or bank.protected[i-1] or bank.protected[i+s] or bank.protected[i-s]:
				amp*=.29
			elif bank.protected[i+2] or bank.protected[i-2] or bank.protected[i+2*s] or bank.protected[i-2*s]:
				amp*=.67
			var scalar=breakage*amp*(.89+grain*.32)
			var offset=face*scalar+axis*(shift*.51*absf(scalar))
			var original=ridge.values[i]
			var pull=ridge.height_at(x-offset.x,z-offset.y)-original
			var drag=clampf(pull,-absf(scalar)*2.4,absf(scalar)*2.4)
			var jump=drag*.67+scalar*(slack+.37*echo*u)
			if absf(jump)<.08:continue
			if is_zero_approx(delta[i]):touched.append(i)
			if absf(jump)>absf(delta[i]):delta[i]=jump
			if absf(jump)>1.6:count+=1
	if count>=4:joints.append([origin,face,length,width,breakage])

func _district(k:int):
	if ridge.walls[k].has("basin_kind"):return
	rng.seed=ridge.terrain_seed*956097+ridge.visible_code(ridge.code)*739+k*83+1049
	low=ridge.segment_z[k]+(29. if k==0 and ridge.shore() else 5.)
	high=ridge.segment_z[k+1]-5.
	var span=high-low
	if span<18.:return
	# Some ranges have an open bowl between tilted fins, others are cut
	# by a row of short oblique faults or one large thrust with satellites.
	var turn=_f(-.66,.66)
	var grit=_f(.71,1.51)
	var region=_f(.74,1.35)
	var width=_f(.83,1.22)
	var wear=_f(.36,.65)
	var source=ridge.camps[k].p.x
	var tops=[]
	var attempts=int(span*1.47)
	for i in attempts:
		var x=clampf(_f(-118.,118.) if i%3 else source+_f(-34.,34.),-120.,120.)
		var z=-_f(low+2.4,high-2.41)
		var n=ridge.normal_at(x,z)
		if n.y>.79:continue
		var p=ridge.point(x,z)
		var scarp=absf(ridge.height_at(x-3.*n.x,z-3.*n.z)-ridge.height_at(x+3.*n.x,z+3.*n.z))
		if scarp<3.8:continue
		var rank=.35*minf(scarp,24.)+_f(0.,5.)+1.3*maxf(0.,n.z)
		if absf(x-source)<32.:rank+=1.96
		tops.append([rank,p,n])
	tops.sort_custom(func(a,b):return a[0]>b[0])
	var best=[]
	var limit=clampi(int(span*.22/region),12,34)
	for q in tops:
		if best.size()>=limit:break
		var ok=true
		for b in best:
			if q[1].distance_squared_to(b)<pow(region*14.,2.):
				ok=false
				break
		if not ok:continue
		var v=q[1]
		var n=q[2]
		var size=_f(9.2,18.6)*region
		var fat=_f(6.8,12.35)*width
		var side=-1. if rng.randf()<wear else 1.
		var intensity=_f(3.4,8.4)*grit
		var spin=turn+_f(-.34,.34)
		_fracture(v,n,size,fat,side*intensity,spin,_f(.29,.58))
		var tangent=Vector3.UP.cross(n).normalized()
		if rng.randf()<.7:
			var foot=v+tangent*size*_f(.52,1.02)*side+n*Vector3(1,0,1)*fat*_f(-.29,.33)
			_fracture(foot,n,size*.77,fat*.69,-side*intensity*_f(.48,.91),spin*.85,_f(.37,.64))
		best.append(v)

func break_up(r,cut)->Dictionary:
	ridge=r
	bank=cut
	s=r.STRIDE
	nx=r.NX
	nz=r.NZ
	cell=r.CELL
	x0=r.X0
	z0=r.Z0
	delta.resize(r.values.size())
	for k in 4:_district(k)
	var loss=0.
	var rise=0.
	var n=0
	for i in touched:
		var d=clampf(delta[i],-12.2,14.76)
		if absf(d)>2.:n+=1
		if d>0.:rise+=d
		else:loss-=d
		bank._set_height(i,r.values[i]+d)
	return {"cut":loss,"lift":rise,"joints":joints,"steep":n,"modified":touched.size()}
