extends Node3D
# Frost crests, melt tracks and a paired set of old post-office catchers.
# No arrow or permanent trail marker. The ice itself darkens before a fall.
const Field=preload("res://icepass_field.gd")
const Batch=preload("res://alpine_mesh.gd")
const UP=Vector3.UP
const FROST=Color("dcf7ff")
const GLASS=Color("64c9dc")
const SHALE=Color("20516f")
const SLATE=Color("296b88")
const BRASS=Color("e2b574")
const WOOD=Color("784539")
const RED=Color("c55439")
var parts=[]
var g=RandomNumberGenerator.new()

func setup(sim,view):
	sim.relay.check_trees(sim.r)
	parts.resize(Field.PER_LEG*4)
	# Build close spans in advance. Remaining ones stream into the mist.
	tick(sim,view,0.)

func _at(s,u:float,x:float=0.,y:float=0.)->Vector3:
	return s.a.lerp(s.b,u)+s.side*x+UP*y

func _line(m,s,t0,t1,x,w,high,c):
	m.quad(_at(s,t0,x-w,high),_at(s,t1,x-w,high),_at(s,t1,x+w,high),_at(s,t0,x+w,high),c)

func _shelf(m,s,start:float,stop:float,thin:bool):
	var n=ceili((stop-start)*s.length/.67)
	var dye=GLASS if thin else GLASS.lerp(FROST,.37)
	var deep=.23 if thin else .39
	for i in n:
		var a=lerpf(start,stop,float(i)/n)
		var b=lerpf(start,stop,float(i+1)/n)
		var mid=(a+b)*.5
		var slab=dye.lerp(FROST,g.randf_range(.09,.3))
		m.band(_at(s,a,-1.04),_at(s,b,-1.04),_at(s,b,1.04),_at(s,a,1.04),slab,dye)
		m.band(_at(s,a,-.29,.005),_at(s,b,-.29,.005),_at(s,b,.29,.005),_at(s,a,.29,.005),SLATE,GLASS)
		m.band(_at(s,a,-.88,-deep),_at(s,b,-.88,-deep),_at(s,b,.88,-deep),_at(s,a,.88,-deep),SHALE,SLATE)
		for side in [-1.,1.]:
			var ice=a if side<0. else b
			var bevel=_at(s,mid,side*g.randf_range(1.05,1.17),-deep*.47)
			var l=_at(s,a,1.04*side)
			var r=_at(s,b,1.04*side)
			var k=_at(s,b,.88*side,-deep)
			var h=_at(s,a,.88*side,-deep)
			m.wash(l,r,bevel,FROST,slab,GLASS)
			m.wash(r,k,bevel,slab,SHALE,GLASS)
			m.wash(l,bevel,h,slab,GLASS,SHALE)
			m.wash(h,k,bevel,SHALE,SHALE,GLASS)
			# Uneven snow lips leave a continuous blue trough between them.
			m.tri(l,r,_at(s,mid,side*g.randf_range(.54,.93),g.randf_range(.037,.12)),FROST)
			m.band(_at(s,a,.29*side,.006),_at(s,b,.29*side,.006),_at(s,b,.34*side,.077),_at(s,a,.34*side,.077),GLASS,FROST)
			m.band(_at(s,a,.34*side,.077),_at(s,b,.34*side,.077),_at(s,b,.454*side,.006),_at(s,a,.454*side,.006),FROST,slab)
			_line(m,s,mid,ice,.20*side,.014,.009,FROST)
			# Vary the overhanging rime but keep it well out of the footpath.
			if g.randf()<(.18 if thin else .68):
				m.pole(bevel,bevel-UP*g.randf_range(.24,.61),.083,.0,GLASS,5,false)
			if g.randf()<.46:
				m.stone(_at(s,mid,side*.924,.04),Vector3(.12,.065,.09),FROST,4,ice)
	for u in [start,stop]:
		var shift=.002 if u==start else -.002
		m.band(_at(s,u+shift,-.88,-deep),_at(s,u+shift,.88,-deep),_at(s,u,1.04),_at(s,u,-1.04),SHALE,GLASS)

func _receiver(m,s,end:int):
	var sign_=1. if end==0 else -1.
	var u=end+sign_*.17/s.length
	var front=s.dir*sign_
	for side in [-1.,1.]:
		var x=side*.74
		var foot=_at(s,u,x,-.21)
		var top=foot+UP*.58
		m.pole(foot,top,.099,.076,WOOD,7)
		m.pole(top-UP*.11,top-UP*.048,.087,.087,BRASS,7)
		m.pole(top,top+UP*.065,.079,.055,FROST,6)
		var knee=_at(s,u+sign_*.59/s.length,x,.025)
		m.pole(knee,top-UP*.14,.045,.059,WOOD,6)
		m.pole(top-UP*.08,top-UP*.14,.085,.085,RED,7)
		m.pole(knee-UP*.042,knee+UP*.045,.065,.051,BRASS,6)
		var lip=_at(s,u,.43*side,.088)
		m.pole(lip,top-UP*.17,.031,.041,BRASS,5)
		m.pole(lip,_at(s,u,.12*side,.072),.037,.037,WOOD,5)
	# The small enamel catch plate has a real brass rim and folded corners.
	var h=_at(s,u,0.,.135)
	var w=s.side*.188
	var up=UP*.092
	m.pole(h-front*.02,h+front*.02,.162,.162,BRASS,8)
	for face in [-1.,1.]:
		var at=h+front*.027*face
		m.quad(at-w-up,at+w-up,at+w+up,at-w+up,RED)
		var v=at+front*.008*face
		m.tri(v-w*.84+up*.76,v+w*.84+up*.76,v-up*.29,FROST)
		m.tri(v-w*.84-up*.76,v+w*.84-up*.76,v-up*.48,BRASS)
		m.tri(v-w*.84+up*.55,v-w*.84-up*.68,v-w*.19-up*.25,FROST)
		m.tri(v+w*.84+up*.55,v+w*.84-up*.68,v+w*.19-up*.25,FROST)

func _seam(m,s,u:float,wide:float,shade:Color,y:float):
	var t=u
	var last=_at(s,t,-1.,y)
	for i in 10:
		var next=clampf(u+g.randf_range(-.14,.14)/s.length,Field.EDGE+.003,1.-Field.EDGE-.003)
		var p=_at(s,next,-.8+.2*i,y)
		var delta=s.dir*wide
		m.quad(last-delta,last+delta,p+delta,p-delta,shade)
		m.tri(last+delta,p+delta,p+delta*1.62,FROST)
		if i==2 or i==7:
			m.tri(p+delta,p-delta,p+s.dir*.208+s.side*.088,SLATE)
		last=p

func _build(sim,view,s):
	var base=Batch.new()
	var middle=Batch.new()
	var crack=Batch.new()
	var split=Batch.new()
	g.seed=sim.r.terrain_seed+1117*s.idx
	_shelf(base,s,0.,Field.EDGE,false)
	_shelf(base,s,1.-Field.EDGE,1.,false)
	_shelf(middle,s,Field.EDGE,1.-Field.EDGE,true)
	_receiver(base,s,0)
	_receiver(base,s,1)
	for u in [.324,.59,.676]:
		_seam(middle,s,u,.011,SLATE,.014)
	for u in [.375,.47,.648]:
		_seam(crack,s,u,.019,SHALE,.019)
	for u in [.342,.441,.537,.611]:
		_seam(split,s,u,.042,Color("102e46"),.023)
	var holder=Node3D.new()
	add_child(holder)
	var mat=view.world.pm
	base.emit(holder,mat,"Shoals")
	var bridge=middle.emit(holder,mat,"Floe")
	var first=crack.emit(holder,mat,"Craquelure")
	var last=split.emit(holder,mat,"Fissure")
	var fragments=[]
	for i in 3:
		var falling=Batch.new()
		for k in 5:
			var v=s.dir*g.randf_range(-.54,.54)+s.side*g.randf_range(-.8,.8)
			falling.stone(v,Vector3(.28,.147,.34)*g.randf_range(.53,1.23),GLASS.lerp(FROST,g.randf()),4,g.randf()*TAU)
		fragments.append(falling.emit(holder,mat,"Shard"))
	return {"base":holder,"middle":bridge,"first":first,"last":last,"shards":fragments}

func tick(sim,view,_dt):
	if sim.relay==null:return
	var eye=view.cam.global_position
	var reach=88. if view.book.prefs.low else 137.
	for s in sim.relay.spans:
		var p=parts[s.idx]
		if s.mid.distance_squared_to(eye)>reach*reach:
			if p!=null:p.base.visible=false
			continue
		if p==null:
			p=_build(sim,view,s)
			parts[s.idx]=p
		p.base.visible=true
		p.middle.visible=s.broken<=0.
		p.first.visible=s.broken<=0. and s.stress>=.24
		p.last.visible=s.broken<=0. and s.stress>=.64
		var age=Field.FREEZE-s.broken
		for i in p.shards.size():
			var piece=p.shards[i]
			piece.visible=age<.82
			if not piece.visible:continue
			piece.position=s.mid+s.dir*((i-1.)*(s.length*.13+age*.61))+s.side*(i-1.)*age*.58-UP*(.13+age*.55+9.4*age*age)
			piece.rotation=Vector3(age*(i+.81),age*(1.-i),age*2.9)
			piece.scale=Vector3.ONE*(1.-smoothstep(.58,.82,age))
