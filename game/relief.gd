extends RefCounted
# The arch mesh and ceiling use the same parametric roof on a second layer.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
var pal=[]
var zone:int
var r
var sky
var mat
var rng=RandomNumberGenerator.new()
var lowres
var far_scarp
var arch_lod=[]
func build(terrain,world,owner):
	r=terrain
	zone=world.zone
	pal=world.pal
	mat=world.geology_mat
	rng.seed=r.terrain_seed*191+304
	for a in r.passages:
		var cap=Batch.new()
		_arch(a,cap)
		var face=_weathered(cap,owner,world.terrain_mat,"Arch")
		var distant=Batch.new()
		_arch(a,distant,true)
		var horizon=_weathered(distant,owner,world.terrain_mat,"ArchSilhouette")
		horizon.visible=false
		arch_lod.append([face,Vector3(a.x,a.y,a.z),horizon])
	_shelter(owner)
	if r.biome<5: _continuation(owner)

func _weathered(m,owner,stone,title:String):
	# A suspended roof must sample rock colour in 3D. Sampling tree shadows
	# on the valley floor underneath makes a recognisable projected decal.
	for i in m.colors.size():
		var color=m.colors[i]
		color.a=.055
		m.colors[i]=color
	var n=m.emit(owner,stone,title)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return n

func _top(a,dx,dz):
	var x=a.x+dx*a.w
	var z=a.z+dz*a.l
	return Vector3(x,r.crown_pos(a,x,z),z)
func _under(a,dx,dz):
	var x=a.x+dx*a.w
	var z=a.z+dz*a.l
	return Vector3(x,r.ceiling_pos(a,x,z),z)
func _arch(a,m,simple=false):
	if r.vaults.has(a.area):
		r.vaults[a.area].draw(m,r,pal,zone,simple)
		return
	var sun=pal[5].lerp(Color("d89665"),0.16)
	var shade=pal[6]
	var ceiling=shade*0.63
	var grass=pal[7]
	var cliff=pal[5].lerp(shade,0.19)
	var coast:bool=r.biome==0
	var n=10 if simple else 16
	var zcount=9 if simple else 18
	var yinc=2.0/zcount
	for i in n:
		var u=2.0*i/n-1.0
		var v=2.0*(i+1)/n-1.0
		for j in zcount:
			var t=j*yinc-1
			var p=_top(a,u,t)
			var q=_top(a,v,t)
			var g=_top(a,v,t+yinc)
			var h=_top(a,u,t+yinc)
			var tint=grass.lerp(sun,0.18+0.13*sin(0.5*i-0.3*j))
			if coast:tint=grass.lerp(sun,.33+.18*sin(5.3*u-3.*t)+.13*sin(11.*t-4.9*u))
			m.band(p,q,g,h,tint,tint*1.035)
			var s=ceiling.lerp(shade,absf(t))
			var far_shade=s*.92
			if coast:
				var weather=.93+.085*sin(13.*u+2.4*t)+.055*sin(7.6*t-4.2*u)
				s*=weather
				far_shade=ceiling.lerp(shade,absf(t+yinc))*weather
			m.band(_under(a,u,t),_under(a,v,t),_under(a,v,t+yinc),_under(a,u,t+yinc),s,far_shade)
			if i==0 or i==n-1:
				var x=u if i==0 else v
				m.band(_under(a,x,t),_under(a,x,t+yinc),_top(a,x,t+yinc),_top(a,x,t),shade,sun)
			if not simple and j%3==0 and i%4==0:
				var rock=_under(a,u,t)
				m.pole(rock+U*0.08,rock-U*rng.randf_range(0.15,0.74),rng.randf_range(0.1,0.29),0.025,ceiling,5)
		for edge in [-1.0,1.0]:
			var p=_under(a,u,edge)
			var q=_under(a,v,edge)
			var g=_top(a,v,edge)
			var h=_top(a,u,edge)
			var line=Vector3.BACK*edge
			var stone=cliff*(0.92+0.12*cos(i*2.17))
			if coast:
				# Keep the playable crown and inner ceiling fixed. The band
				# between them shows the jagged bedding of the coastal rock.
				var phase=a.z*.38+edge
				var left=.39+.13*sin(6.7*u+phase)+.067*cos(19.*u)
				var right=.39+.13*sin(6.7*v+phase)+.067*cos(19.*v)
				var l=p.lerp(h,left)+line*(.13+.09*sin(15.*u))
				var b=q.lerp(g,right)+line*(.13+.09*sin(15.*v))
				var s=l.lerp(h,.15+.12*cos(12.*u-phase))-line*.086
				var t=b.lerp(g,.15+.12*cos(12.*v-phase))-line*.086
				var lip=h.lerp(l,.28+.18*cos(11.*u+phase)+.07*sin(19.*u))+line*.09
				var tip=g.lerp(b,.28+.18*cos(11.*v+phase)+.07*sin(19.*v))+line*.09
				var ochre=cliff.lerp(sun,.32+.22*sin(9.*u+phase))
				var lichen=grass.lerp(cliff,.76+.18*sin(12.*u))
				m.band(p,q,b,l,shade,stone*.94)
				m.band(l,b,t,s,stone*.83,ochre*.82)
				m.band(s,t,tip,lip,cliff*.91,ochre)
				m.band(lip,tip,g,h,lichen,grass.lerp(sun,.35))
			else:
				var l=p.lerp(h,0.42)+line*(0.08+sin(i*2)*0.07)
				var b=q.lerp(g,0.42)+line*(0.08+sin((i+1)*2)*0.07)
				m.band(p,q,b,l,shade,stone*0.9)
				m.band(l,b,g,h,stone,sun)
				m.tri(l+line*0.012,b+line*0.012,b.lerp(g,0.12)+line*0.015,shade)
			var root=p.lerp(q,0.5)
			var size=0.23+rng.randf_range(0,0.59)
			if not simple and edge>0:
				if coast:
					# Small fans of wind-bent leaves in the seams. Reuse the
					# existing size draw so lanterns farther on do not move.
					if size>.61 and absf(u)<.82:
						var point=h.lerp(g,size)-line*(.18+size*.41)-U*.085
						for f in 7:
							var turn=2.4*f+size*7.+i
							var ray=Vector3(cos(turn),0.,sin(turn))
							var bend=point+ray*size*.7+U*size*(.53+.31*sin(3.*turn))
							var tip=bend+ray*size*.76+Vector3(.24,-.18+.32*sin(turn),-.12)
							var side=ray.cross(U)*.185
							var leaf=grass.lerp(pal[6],.31+.18*cos(turn))
							m.band(point,bend-side,tip,bend+side,leaf*.78,leaf*1.17)
				elif i%3==0:m.stone(h.lerp(g,0.5)-U*0.24,Vector3(size,0.65,size*0.72),stone,6)
			if not simple and i%4==2:
				var pt=root+line*0.09
				m.pole(pt,pt-U*0.78,0.021,0.018,Color("674536"))
				m.stone(pt-U*0.9,Vector3(0.12,0.23,0.12),Color("ffde72"))
	if simple: return
	# Cyan barnacles and warm old lanterns lead the eye through the passage.
	for edge in [-1,1]:
		for j in 15:
			var p=r.point(a.x+a.w*edge*rng.randf_range(0.38,0.66),a.z+rng.randf_range(-a.l,a.l))
			for d in 3:
				var ray=Vector3(0.29*rng.randf_range(-1,1),rng.randf_range(0.18,0.92),0.32*rng.randf_range(-1,1))
				var tint=pal[11] if d==0 else pal[10]
				if zone in [1,3,5,7,9]: tint=pal[8] if d>0 else pal[5]
				m.pole(p-U*0.041,p+ray,0.13,0.0,tint,5,false)
		for side in [-1,1]:
			var p=r.point(a.x+side*a.w*0.38,a.z+edge*(a.l+1.23))
			m.pole(p-U*0.18,p+U*1.93,0.10,0.08,Color("694538"))
			m.pole(p+U*1.43,p+U*1.88,0.19,0.19,Color("ffdd71"),8)
			m.pole(p+U*1.88,p+U*2.11,0.30,0.035,Color("c24337"))
func _shelter(owner):
	var batch=Batch.new()
	for w in r.walls:
		# A quartz seam, scuffed ledge and worn rope loops act as diegetic clues.
		for j in (0 if r.rugged or r.has_meta("drift") else w.cuts.size()):
			var color=pal[8].lerp(Color("f5dfb9"),0.59)
			var x=r.shelf_x(w,w.cuts[j])
			var z=-w.cuts[j]+1.76
			for k in 6:
				var u=0.42+k*0.20
				var a=r.point(x+u*2.8,z-0.35*k)
				batch.stone(a+U*0.055,Vector3(0.17,0.13,0.12),color,5)
			var root=r.point(x+w.side*2.3,-w.cuts[j]-2.03)
			for k in 3:
				batch.stone(root+U*(0.145+0.21*k),Vector3(0.31-k*0.065,0.15,0.23-k*0.04),pal[5].lerp(pal[4],k*0.25))
			batch.pole(root+U*0.47,root+U*0.56,0.22,0.196,Color("ff7a47"))
		for j in range(32):
			var x=w.x+rng.randf_range(-24,24)
			if abs(x-r.shelf_x(w,w.d))<6: continue
			var p=r.point(x,-w.d+rng.randf_range(-2.2,2.1))
			var normal=r.normal_at(p.x,p.z)
			if normal.y>0.63: continue
			var edge=p+normal*0.037
			var width=normal.cross(U).normalized()*rng.randf_range(0.21,0.73)
			var uphill=width.cross(normal).normalized()*0.086
			batch.tri(edge-width,edge+width,edge+uphill,pal[6]*0.79)
	batch.emit(owner,mat,"TraceQuartz")
func _continuation(owner):
	var m=Batch.new()
	var last=[]
	var peak=r.camps.back().p
	# A rolling saddle seen from the true end of the playable segment.
	for j in range(17):
		var z=peak.z-7.5-j*10.5
		var row=PackedVector3Array()
		for i in range(-16,17):
			var x=peak.x+i*10.0
			var noise=r.terrain_noise.get_noise_2d(x,z)
			var h=peak.y-5.2+j*4.25+(noise*32.0+sin(i*0.75)*13)*minf(1,j*0.16)
			if j<2: h=peak.y-8-(1-j)*10+noise*4
			h-=pow(absf(i)/16.0,2)*60
			row.append(Vector3(x,h,z))
		if j>0:
			for i in range(32):
				var a=last[i]
				var b=last[i+1]
				var c=row[i+1]
				var d=row[i]
				var amount=clampf(0.28+j*0.035,0,0.93)
				var color=pal[5].lerp(pal[2],amount)
				var shade=0.8+0.18*(b-a).cross(d-a).normalized().dot(Vector3(0.6,0.77,0.16))
				m.band(a,b,c,d,color*shade,color*shade*1.035)
		last=row
	far_scarp=m.emit(owner,mat,"NextWatershed")

func tick(p,low):
	for v in arch_lod:
		var d2=v[1].distance_squared_to(p)
		v[0].visible=d2<(5329 if low else 11664)
		v[2].visible=not v[0].visible and d2<(65000 if low and r.biome!=0 else 300000)
	if is_instance_valid(far_scarp): far_scarp.visible=p.z<208.-r.DEPTH
