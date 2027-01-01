extends RefCounted
## A second silhouette against the distant ridges. Fixed reefs use world
## coordinates. Floating rocks and distant silhouettes belong to the sky.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SAND=Color("df9470")
const SALT=Color("fff2c9")
const AQUA=Color("69ebe1")
const IRON=Color("323857")
const CORAL=Color("ea6858")
const EMBER=Color("ff8d38")
var rand=RandomNumberGenerator.new()
var pal
var motion
var zone:int
var detail
var reefs

func build(w):
	zone=w.zone
	pal=w.pal
	rand.seed=w.route.terrain_seed*5011+957
	strata.seed=w.route.terrain_seed*379+2389
	var m=Batch.new()
	var fine=Batch.new()
	if zone in [0,6]: _archipelago(w)
	if zone==4: _stars(m)
	if zone in [1,5]: _migrants(w)
	if zone in [0,4,5,6]:
		if not m.vertices.is_empty(): m.emit(w.panorama,w.backdrop_mat,"StarMap")
		return
	var n=18 if zone==10 else 13
	for j in n:
		var theta=j*TAU/n+rand.randf_range(-0.09,0.09)
		var dir=_axis(theta)
		var dist=rand.randf_range(324,437)
		var center=dir*dist
		var s=rand.randf_range(0.71,1.42)
		var height=dist*rand.randf_range(0.27,0.49)
		if dir.z< -0.94: height*=0.39
		match zone:
			1,7: _mesa(m,center,s,height*(0.86 if zone==7 else 0.72))
			2: _quartz(m,center,s,height)
			3: _icefall(m,center,s,height*0.95)
			8: _grove(m,center,s,height)
			9:
				if j%4==1 or j==10:_caldera(m,fine,center,s,height)
				else:_ash_spurs(m,center,s,height)
			10: _sky_isle(m,fine,center+U*height,s)
	if zone==10:
		motion=m.emit(w.panorama,w.horizon.hills.material,"FloatingPeaks")
	else:
		m.emit(w.panorama,w.horizon.hills.material,"DistantRim")
	if not fine.vertices.is_empty():
		detail=fine.emit(w.panorama,w.backdrop_mat,"CloudScars")

static func _axis(a:float):
	return Vector3(cos(a),0,sin(a))

func _archipelago(w):
	var m=Batch.new()
	for j in range(15 if zone==6 else 5):
		var a=PI*(j+0.46)/(15.0 if zone==6 else 5.0)
		var p=_axis(a)*rand.randf_range(198,311)-U*8.7
		if zone==6 and j not in [1,4,6,9,10,13]:
			var axis=_axis(a+PI*.5)
			var count=rand.randi_range(1,3)
			var width=rand.randf_range(13.2,30.6)
			var peak=rand.randf_range(28.6,95.)
			if j%3==1:peak*=.72
			var slide=_axis(a)*rand.randf_range(-13.,17.)
			_stack(m,p,peak,width,slide)
			for k in range(1,count):
				var q=p+axis*width*(.69+.51*k)*(-1. if k%2 else 1.)+_axis(a)*rand.randf_range(-9.,6.)
				var small=peak*rand.randf_range(.34,.73)
				_stack(m,q,small,width*rand.randf_range(.38,.68),slide*.38)
			if j in [2,8,12]:
				var target=p+axis*(width+29.)
				_stack(m,target,peak*.68,15.4,slide*.3)
				var first=p+U*peak*.53
				var next=target+U*peak*.43
				var apex=first.lerp(next,.47)+U*11.2
				m.pole(first,apex,8.48,4.91,Color("738983"),6,false)
				m.pole(apex,next,4.96,7.85,Color("5a8081"),6,false)
		if j%3!=0 and zone==6: continue
		var hull=p*Vector3(0.67,0,0.67)-U*2.05+Z*24
		var mast=hull+U*(8.83+float((j*4)%7))+X*sin(a*5.6)*1.46
		m.pole(hull-U*0.49,hull+U*1.35,3.79,5.16,IRON,8)
		m.pole(hull,mast,0.139,0.128,IRON,6)
		for side in [-1,1]:
			var edge=hull+X*side*5.28+U*2.47
			var bend=edge.lerp(mast,0.47)+Z*1.15
			m.tri(hull+U*1.94,mast,bend,SALT if side==1 else CORAL)
			m.tri(hull+U*1.94,edge,bend,CORAL if side==1 else SALT)
	reefs=m.emit(w,w.geology_mat,"KarstReefs" if zone==6 else "FarSails")
	reefs.visibility_range_end=446.0

func _stack(m,origin:Vector3,h:float,w:float,lean:Vector3):
	# Broken limestone stacks. The sea cuts an asymmetrical notch at
	# water level, while the upper rock keeps slanted shoulders and trees.
	var n=9
	var start=rand.randf_range(0.,TAU)
	var ochre=Color("887d67").lerp(Color("4d6875"),rand.randf())
	var side=Color("5c7777").lerp(pal[2],rand.randf_range(.11,.47))
	var green=Color("37664d").lerp(Color("78aa58"),rand.randf())
	var seam=side.lerp(Color("ddcca2"),.34)
	var crown=origin+U*h+lean
	var last=[]
	var first=[]
	var rock=rand.randf_range(.47,.86)
	for j in range(n+1):
		var a=start+TAU*j/n
		var direction=_axis(a)
		var amount=w*rand.randf_range(.81,1.19)
		var orbit=direction*amount
		var break_=rand.randf_range(.48,.84)
		var head=crown+orbit*rock+U*h*(.11*sin(a*2.21)+rand.randf_range(-.14,.11))
		var slab=[
			origin+orbit*1.56,
			origin+orbit*.91+U*rand.randf_range(8.61,10.2),
			origin+orbit*1.12+U*rand.randf_range(11.3,13.2),
			origin+orbit*rand.randf_range(.72,1.01)+lean*.51+U*h*break_,
			head-U*minf(2.51,h*.12),
			head,
			crown+U*2.68
		]
		if j==0:first=slab
		if j==n:slab=first
		if last:
			var b=.79+.32*maxf(0.,direction.dot(Vector3(.71,.31,-.63)))+rand.randf_range(-.07,.07)
			var stone=[ochre*.67,seam,side*.76,side,side.lerp(green,.26),green,green*1.13]
			for i in range(6):
				var c=stone[i]*b
				var d=stone[i+1]*b
				m.wash(last[i],slab[i],slab[i+1],c,c*.926,d)
				m.wash(last[i],slab[i+1],last[i+1],c,d*.83,d*.86)
			if j%2==1 and h>32.:
				var v=slab[5].lerp(crown,.32)
				var r=rand.randf_range(1.6,4.68)
				m.stone(v+U*.57*r,Vector3(r,.83*r,.77*r),green*.9,5)
		last=slab
	for i in 3:
		var stone=origin+_axis(start+.68*i)*w*1.47+U*5.
		m.stone(stone,Vector3(5.69,rand.randf_range(5.3,12.),7.73),side,5)

# All these formations are beyond playable space. Their layers use the
# same erosion, wind shadow and haze material as the background range.
# Ribs are shared across rings, so the strata follow the same fault.
var strata=RandomNumberGenerator.new()
func _mix(a:float,b:float)->float:return strata.randf_range(a,b)

# A section has height fraction, local radius and exposed mineral fraction.
# Cuts tilt consistently from base to tip, including projecting cap rock.
func _loft(m,base:Vector3,top:Vector3,r:float,rings:Array,dark:Color,light:Color,n:int,rag:float,slant:float,slim:float=1.):
	var phi=_mix(-PI,PI)
	var along=_axis(phi)
	var across=along.cross(U)
	var twist=along*_mix(-.27,.29)*r
	var lean=_mix(-PI,PI)
	var last=[]
	var first=[]
	var count=rings.size()
	for j in range(n+1):
		var meridian=[]
		if j==n:
			meridian=first
		else:
			var theta=(TAU/n)*(j+_mix(-.145,.145))
			var out=along*cos(theta)+across*sin(theta)*slim
			var axis=out*r*(1.+_mix(-rag,rag))
			var rise=slant*r*(sin(theta+lean)*.81+_mix(-.48,.5))
			var sheen=_mix(.82,1.073)
			for k in count:
				var step:Vector3=rings[k]
				var weight=step.x
				var d=base.lerp(top,weight)
				var radius=step.y*(1.+rag*_mix(-.29,.29))
				d+=axis*radius+twist*(4.*weight*(1.-weight))
				d+=U*rise*minf(radius*1.6,1.)*smoothstep(.12,.63,weight)
				var c=dark.lerp(light,step.z)*sheen
				c.a=clampf(.16+.57*weight+.18*step.z,.08,.96)
				meridian.append([d,c])
			if j==0:first=meridian
		if not last.is_empty():
			for k in range(count-1):
				var a=last[k]
				var b=meridian[k]
				var c=meridian[k+1]
				var d=last[k+1]
				if a[0]!=b[0]:m.wash(a[0],b[0],c[0],a[1],b[1],c[1])
				if c[0]!=d[0]:m.wash(a[0],c[0],d[0],a[1],c[1],d[1])
			var u=meridian[count-1]
			var v=last[count-1]
			if u[0]!=v[0]:
				var cap=dark.lerp(light,rings[-1].z)
				cap.a=.92
				m.wash(v[0],u[0],top,v[1],u[1],cap)
		last=meridian

func _mesa(m,p,s,h):
	var width=s*_mix(28.,48.)
	var rock=pal[3].lerp(Color("884943") if zone==1 else Color("bc7542"),.55)
	var cut=Color("ffbb7c").lerp(pal[2],.21)
	var dir=_axis(_mix(0.,TAU))
	var cap=p+U*h+dir*width*_mix(-.38,.41)
	var ledge=_mix(.48,.72)
	var abut=_mix(.56,.89) if zone==7 else _mix(.33,.72)
	var stack=[Vector3(0.,1.9,.09),Vector3(.36,1.24,.22),Vector3(ledge,1.,.21),
		Vector3(ledge+.048,1.04,.59),Vector3(ledge+.09,.87,.25),
		Vector3(.898,abut,.17),Vector3(.934,abut+.11,.73),Vector3(.967,abut+.12,.31),Vector3(1.,abut,.61)]
	_loft(m,p-U*90.,cap,width,stack,rock,cut,10,.21,.16 if zone==7 else .31,_mix(.62,.94))
	for j in range(2+int(strata.randf()>.51)):
		var fork=dir.rotated(U,1.93*j+_mix(-.7,.53))
		var top=cap+fork*width*_mix(.72,1.29)-U*h*_mix(.08,.43)
		var thick=_mix(.22,.61)
		_loft(m,p+fork*width*.94-U*101.,top,width*thick,[Vector3(0,2.2,.14),
			Vector3(.55,1.27,.31),Vector3(.79,.83,.13),Vector3(.92,.73,.13),
			Vector3(.951,.95,.69),Vector3(1.,.77,.33)],rock,cut,6,.27,.38,.72)

func _shard(m,base:Vector3,tip:Vector3,r:float,shade:Color,edge:Color):
	var stop=_mix(.57,.84)
	var corner=_mix(.027,.43)
	_loft(m,base,tip,r,[Vector3(0.,1.16,.067),Vector3(stop*.79,1.04,.29),
		Vector3(stop,1.,.42),Vector3(.94,.67,.82),Vector3(1.,corner,.96)],
		shade,edge,5,.18,.7,.82)

func _quartz(m,p,s,h):
	var body=pal[3].lerp(Color("3e416b"),.52)
	var vein=pal[11].lerp(pal[2],.38)
	var ledge=p+U*h*.64
	var tilt=_axis(_mix(-PI,PI))
	_loft(m,p-U*85.,ledge,46.*s,[Vector3(0.,1.71,.06),Vector3(.65,1.,.21),
		Vector3(.84,.87,.13),Vector3(.94,.72,.28),Vector3(1.,.41,.33)],body,vein,9,.29,.52,.82)
	var accent=Color("d4aeff").lerp(vein,_mix(.08,.82))
	var pivot=tilt*_mix(7.,22.)*s
	_shard(m,p-U*11.,p+U*h+pivot,16.*s,body,vein.lerp(accent,.5))
	for k in strata.randi_range(3,6):
		var ray=tilt.rotated(U,k*2.38+_mix(-.46,.46))
		var base=p+ray*_mix(8.,23.)*s
		var tip=p+U*h*_mix(.56,1.04)+pivot*.5+ray*_mix(22.,54.)*s
		_shard(m,base-U*21.,tip,s*_mix(6.5,13.4),body,accent.lerp(vein,_mix(.13,.83)))

func _icefall(m,p,s,h):
	var light=pal[4].lerp(Color("c5edfb"),.48)
	var cold=pal[3].lerp(Color("285973"),.41)
	var flank=_axis(_mix(0.,TAU))
	for i in range(4):
		var q=p+flank.rotated(U,2.34*i)*i*16.*s
		var r=s*(52.-i*5.)
		var peak=q+U*h*(1.-.112*i+_mix(-.10,.12))+flank*r*_mix(-.47,.48)
		var shoulder=_mix(.57,.79)
		var top_radius=_mix(.048,.39)
		_loft(m,q-U*84.,peak,r,[Vector3(0.,1.69,.03),Vector3(.39,1.1,.15),Vector3(shoulder,.71,.30),
			Vector3(shoulder+.06,.69,.64),Vector3(.93,.39,.39),Vector3(.99,top_radius+.059,.91),Vector3(1.,top_radius,1.)],
			cold,light,7,.29,.57,.72)

func _grove(m,p,s,h):
	var ink=pal[3].lerp(Color("214655"),.41)
	var dark=pal[3].lerp(pal[2],.27)
	var light=Color("87be89").lerp(pal[2],.17)
	var fan=_axis(_mix(0.,TAU))
	for j in range(strata.randi_range(2,4)):
		var dir=fan.rotated(U,2.39*j)
		var q=p+dir*j*17.
		var width=s*_mix(32.,51.)*(1.-.097*j)
		var brim=q+U*h*(1.-j*.17)+dir*width*.26
		var cap=brim+U*width*_mix(.29,.64)+dir*width*_mix(-.14,.14)
		_loft(m,q-U*70,brim,width,[Vector3(0.,.49,.21),Vector3(.77,.12,.4),Vector3(.94,.16,.22),Vector3(1.,.43,.69)],
			ink,light,6,.21,.06)
		_loft(m,brim-U*width*.096,cap,width,[Vector3(0.,.21,.33),Vector3(.13,.91,.79),
			Vector3(.23,1.,.7),Vector3(.53,.88,.22),Vector3(.87,.52,.39),Vector3(1.,.19,.57)],
			dark,light,9,.089,.155,.89)
		for i in range(3):
			var starts=brim+_axis(i*2.33)*width*_mix(.47,.74)+U*width*.09
			var hangs=starts-U*width*_mix(.26,.64)
			m.pole(starts,hangs,.81,.26,ink,4,false)

func _ash_spurs(m,p,s,h):
	var ash=Color("433644").lerp(pal[2],.18)
	for k in strata.randi_range(2,5):
		var d=_axis(k*2.4+_mix(-.73,.73))
		var tip=p+U*h*_mix(.33,.97)+d*(23.+9.*k)*s
		var root=p+d*23.*s-U*87.
		var face=pal[5].lerp(EMBER,.26)
		_loft(m,root,tip,s*_mix(23.,38.),[Vector3(0.,1.79,.1),Vector3(.51,1.19,.18),
			Vector3(.72,.74,.15),Vector3(.84,.71,.33),Vector3(.887,.58,.07),Vector3(1.,_mix(.057,.33),.29)],
			ash,face,7,.34,.63,.79)

func _caldera(m,fine,p,s,h):
	var mouth=p+U*h
	var tone=pal[3].lerp(pal[2],0.41)
	var lava=Color("ff9d51").lerp(pal[2],0.19)
	var center=mouth-U*3.53
	_loft(m,p-U*62.,center,78.*s,[Vector3(0.,1.67,.04),Vector3(.44,.91,.13),
		Vector3(.67,.52,.17),Vector3(.78,.51,.13),Vector3(.904,.32,.17),Vector3(1.,.26,.36)],
		Color("4d3443"),tone.lerp(EMBER,.46),11,.16,.069)
	m.pole(center-U*2.14,mouth,19.77*s,18.99*s,lava,10)
	for i in 3:
		var d=_axis(1.19+i*2.4)
		var start=mouth+d*19.0*s
		var a=start
		for k in 5:
			var b=mouth+d*s*(22.2+k*5.37)-U*(6.2+(h+62.)*k*.082)+d.cross(U)*s*sin(k*1.41)*3.41
			m.pole(a,b,1.46*s,1.63*s,lava,5,false)
			a=b
	var wind=rand.randf_range(5.3,10.)
	for j in range(7):
		var q=mouth+U*(8.3+j*8.97)+X*(wind*j+6.4*sin(j*2.43))
		var cloud=Color("5d3748").lerp(pal[2],.21+j*.072)
		fine.stone(q,Vector3(10.1+j*3.72,10.6+j*1.38,11.3+j*3.8)*s,cloud,6)
		fine.stone(q-X*(7.6+4.7*j)+U*(9.-1.67*j),Vector3(8.1+j*2.78,7.1+j*1.34,8.7+j*2.1)*s,cloud*.91,5)

func _sky_isle(m,fine,p,s):
	var tone=pal[3].lerp(Color("1f3252"),.26)
	var pale=Color("99daeb").lerp(pal[2],.34)
	var side=_axis(_mix(-PI,PI))
	var width=_mix(21.,34.)*s
	var bottom=p-U*_mix(40.,72.)*s+side*width*_mix(-.41,.42)
	_loft(m,bottom,p,width,[Vector3(0.,0.,.16),Vector3(.18,.34,.23),
		Vector3(.42,.66,.14),Vector3(.68,.79,.32),Vector3(.82,1.,.24),
		Vector3(.91,.97,.44),Vector3(1.,.75,.52)],tone,pale,9,.26,.29,.81)
	var eye=p-U*width*.12
	_shard(m,eye,eye+U*width*_mix(.76,1.42)+side*width*.28,width*.34,tone,pale)
	for i in range(strata.randi_range(2,4)):
		var dir=side.rotated(U,i*2.4+.65)
		var tip=eye+dir*width*_mix(.56,.98)+U*width*_mix(.26,.87)
		_shard(m,eye+dir*.31*width-U*.25*width,tip,width*_mix(.145,.271),tone,pale)
		var rock=bottom+dir*width*_mix(.49,1.36)+U*width*_mix(-.18,.81)
		m.stone(rock,Vector3(3.95,6.36,5.31)*s,tone.lerp(pal[2],.29),5)
	# A single torn, braided cable breaks the silhouette of the keel.
	var last=bottom
	for j in range(4):
		var q=bottom-U*(4+j*6.1)+X*(1.84*sin(j*1.36))
		fine.pole(last,q,.71,.7,IRON,4,false)
		last=q
	fine.stone(last,Vector3(1.61,2.56,1.56),AQUA,5)

func _stars(m):
	var pearl=Color("efffff")
	for j in range(8):
		var d=_axis(j*PI/4+0.19)
		var across=d.cross(U)
		var start=(d+U*rand.randf_range(0.42,0.73)).normalized()*615
		var last=start
		for k in range(8):
			var v=start+across*k*22.97+U*(24.92*sin(1.21*k+j)+rand.randf_range(-11,8))
			if k>0: m.quad(last-U*0.59,v-U*0.59,v+U*0.59,last+U*0.59,Color("534886"))
			var size=3.21 if k%3 else 5.45
			m.tri(v-U*size,v+U*size,v+across*1.63,pearl)
			m.tri(v-U*size,v+U*size,v-across*1.63,pearl)
			last=v

func _migrants(w):
	var m=Batch.new()
	for j in 17:
		var q=Vector3(-121+14.3*j,147.0+11.8*sin(j*0.91),-358.0+5.6*absf(j-8.1))
		for i in [-1,1]:
			var wing=q+X*i*6.9+U*(1.82+2.28*sin(1.7*j))
			m.tri(q-Z*1.27,q+Z*1.42,wing,IRON)
			m.tri(wing,q+Z*1.42,wing+X*i*5.45-U*2.99,Color("ac5e55") if zone==5 else IRON)
	motion=m.emit(w.panorama,w.backdrop_mat,"DawnFlight")

func tick(t:float,low:bool):
	if detail: detail.visible=not low
	if motion:
		if zone==10:
			var drift=4.8*sin(t*0.26)
			motion.position.y=drift
			detail.position.y=drift
		else: motion.rotation.y=-t*0.0213+0.17
