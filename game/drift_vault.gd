extends RefCounted
## Natural bridges. Erode their mouths into independent wings while
## keeping the floor and the through opening. The same triangular prisms
## are used for contacts, occlusion and both visual detail settings.
const U=Vector3.UP
const H=Vector3(1,0,1)
const OUT=Vector2(10000.,-10000.)
var top=PackedVector3Array()
var bottom=PackedVector3Array()
var tri=PackedInt32Array()
var edge=PackedInt32Array()
var mins=PackedFloat32Array()
var stride=0
var rows=0
var cols=0
var left=0.
var step=0.
var step_z=PackedFloat32Array()
var cached=Vector2.INF
var band=OUT
var normal=U

static func install(j):
	var r=j.r
	r.vaults.clear()
	for a in r.passages:
		# The tide gate carries a reef and separately fitted shells.
		if a.has("tide_width"):continue
		var arch=new()
		arch.build(r,a)
		if arch.clear_of(j,a):r.vaults[int(a.area)]=arch

func clear_of(j,a)->bool:
	var checks=[]
	for t in j.r.tiles:
		if t.item>0 or t.kind in ["spring","camp","hazard","crack"]:checks.append(t.p)
	for c in j.express:checks.append(c.p)
	for h in j.wild.hazards:checks.append_array([h.a,h.b,h.p,h.root])
	for p in checks:
		if absf(p.x-a.x)>a.w+.21 or absf(p.z-a.z)>a.l+.21:continue
		# Keep an existing delivery on a roof in its original place.
		if p.y>j.r.ceiling_pos(a,p.x,p.z)-.48:return false
	return true

func build(r,a):
	cols=maxi(16,ceili(a.w*1.85))
	rows=maxi(14,ceili(a.l*1.56))
	stride=cols+1
	step=2.*a.w/cols
	left=a.x-a.w
	var rng=RandomNumberGenerator.new()
	rng.seed=r.terrain_seed*2171+a.area*127+502
	var phi=rng.randf()*TAU
	var tilt=rng.randf_range(-.27,.27)
	var bite_at=rng.randf_range(-.42,.48)
	var nick=1 if rng.randi()%2 else -1
	var split=rng.randf_range(-.56,.51)
	var length_scale=rng.randf_range(.73,1.08)
	for i in cols+1:
		var u=2.*i/cols-1.
		var ends=[]
		for direction in [-1,1]:
			var tooth=.287*(1.-smoothstep(.04,.38,absf(u-bite_at))) if direction==nick else .0
			var s=sin(6.3*u+phi*direction)+.58*sin(13.3*u+phi+2.3*direction)
			var fringe=.79+.085*s+.132*u*u+direction*(u*tilt-.11)-tooth+rng.randf_range(-.046,.046)
			ends.append(a.z+direction*a.l*clampf(fringe,.32,1.))
		mins.append(ends[0])
		step_z.append((ends[1]-ends[0])/rows)
	for zrow in rows+1:
		for i in cols+1:
			var u=2.*i/cols-1.
			var v=2.*zrow/rows-1.
			var x=left+i*step
			var z=mins[i]+step_z[i]*zrow
			var ridge=sin(4.11*(v+u*split)+phi)+.51*sin(8.41*v-2.37*u-phi)
			var grain=r.local_noise.get_noise_2d(x*2.16,z*2.16)
			var shell=1.-smoothstep(.76,1.,absf(v))
			var height=a.lift*(.036+.109*ridge+.132*grain+.081*shell)*length_scale
			var under=r.ceiling_pos(a,x,z)
			var crown=maxf(under+1.28,r.crown_pos(a,x,z)+height)
			top.append(Vector3(x,crown,z))
			bottom.append(Vector3(x,under,z))
			var b=zrow*stride+i
			if i<cols and zrow<rows:
				tri.append_array(PackedInt32Array([b,b+1,b+stride+1,b+stride+1,b+stride,b]))
	for i in cols:edge.append(i)
	for z in rows:edge.append(z*stride+cols)
	for i in cols:edge.append(rows*stride+cols-i)
	for z in rows:edge.append((rows-z)*stride)

func span(x:float,z:float)->Vector2:
	var point=Vector2(x,z)
	if point==cached:return band
	cached=point
	band=OUT
	var fx=(x-left)/step
	if fx<-.000015 or fx>cols+.000015:return band
	var ix=clampi(floori(fx),0,cols-1)
	var t=clampf(fx-ix,0.,1.)
	var row=lerpf(mins[ix],mins[ix+1],t)
	var dy=lerpf(step_z[ix],step_z[ix+1],t)
	var fraction=(z-row)/dy
	if fraction<-.000055 or fraction>rows+.000055:return band
	var iz=clampi(floori(fraction),0,rows-1)
	var k=ix+stride*iz
	var l=k+1
	var dz=clampf((fraction-iz)*dy,0.,dy)
	var s=minf(t,dz/step_z[ix+1])
	var v=maxf(0.,(dz-t*step_z[ix+1])/step_z[ix])
	var h0=lerpf(bottom[k].y,bottom[l].y,t)+(bottom[l+stride].y-bottom[l].y)*s+(bottom[k+stride].y-bottom[k].y)*v
	var h1=lerpf(top[k].y,top[l].y,t)+(top[l+stride].y-top[l].y)*s+(top[k+stride].y-top[k].y)*v
	var hand=top[l] if v==0. else top[k+stride]
	normal=(hand-top[k]).cross(top[l+stride]-top[k]).normalized()
	if normal.y<0.:normal=-normal
	band=Vector2(h0,h1)
	return band

func draw(m,r,pal,zone:int,simple:bool):
	var tint=PackedColorArray()
	var bed=pal[6].lerp(pal[5],.44)
	var seam=pal[8]
	var frost=pal[7]
	if zone==2:
		frost=Color("509e8a")
		bed=Color("3e426f")
	elif zone==3:
		frost=Color("daeffa")
		bed=Color("45769a")
	elif zone in [1,7]:
		bed=Color("9f5133")
		frost=Color("e69a54")
	var underside=pal[6].lerp(Color("202035"),.23)
	var l=Vector3(.44,.51,-.83).normalized()
	for p in top:
		var grain=r.local_noise.get_noise_2d(2.45*p.x,2.45*p.z)
		tint.append(frost.lerp(seam,clampf(.36+.71*grain,.03,.8)))
	for i in range(0,tri.size(),3):
		var a=tri[i]
		var b=tri[i+1]
		var c=tri[i+2]
		var n=(top[c]-top[a]).cross(top[b]-top[a]).normalized()
		var light=clampf(.86+.285*n.dot(l),.61,1.1)
		var rock=1.-smoothstep(.61,.97,n.y)
		m.wash(top[a],top[c],top[b],tint[a].lerp(bed,rock)*light,tint[c].lerp(bed,rock)*light,tint[b].lerp(bed,rock)*light)
		m.tri(bottom[a],bottom[b],bottom[c],underside*(.78+.066*sin(top[a].x*.87+top[c].z*.41)))
	var rng=RandomNumberGenerator.new()
	rng.seed=r.terrain_seed+int(top[0].y*6199.)
	var scab=[]
	var flare=[]
	for i in edge:
		var p=top[i]
		var split=clampf(.52+.14*sin(.68*p.x+.41*p.z)+.071*cos(1.32*p.x-1.1*p.z),.22,.74)
		scab.append(p.lerp(bottom[i],split))
		flare.append(p.lerp(bottom[i],split+.074))
	for i in edge.size():
		var a=edge[i-1]
		var b=edge[i]
		var n=(bottom[a]-top[a]).cross(top[b]-top[a]).normalized()
		var value=clampf(.88+.31*n.dot(l)+.04*sin(i),.54,1.12)
		var low=bed.lerp(underside,.45)*value
		var mineral=bed.lerp(seam,.41)*value
		m.band(top[a],top[b],scab[i],scab[i-1],bed.lerp(tint[b],.32)*value,bed*value)
		m.band(scab[i],scab[i-1],flare[i-1],flare[i],mineral,bed*value)
		m.band(flare[i],flare[i-1],bottom[a],bottom[b],low*.94,underside)
		if not simple and rng.randf()<.34:
			var dir=(top[b]-top[a]).normalized()
			var p=bottom[a].lerp(bottom[b],rng.randf_range(.06,.94))
			var tip=p-U*rng.randf_range(.17,.59)
			var hue=seam if zone==3 else underside
			m.wash(p+dir*.14+U*.05,p-dir*.19+U*.05,tip,hue*.83,hue*.62,hue)
			m.wash(p+dir*.14+U*.05,p+n*.19,tip,hue*.83,hue,hue*.77)
	if simple:return
	for i in range(1,cols):
		if rng.randf()>.54:continue
		var k=i+stride*rng.randi_range(1,rows-1)
		var p=top[k]
		var shell=span(p.x,p.z)
		if shell.y<r.height_at(p.x,p.z) or normal.y<.84:continue
		m.stone(p-U*.052,Vector3(.26,.16,.32),bed.lerp(seam,.3),5,rng.randf()*6.1)
