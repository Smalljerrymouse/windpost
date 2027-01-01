extends Node3D
## Small contact particles and the physical return line share two batches.
## Neither uses lights, textures, the terrain RNG nor one node per splash.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK={
	"trip":"f77f43","rest":"5afbdd","feed":"fff0a0","feast":"f8b4c8","cook":"ffcf75","gather":"ffcf6b",
	"frost":"b3f3ff","water":"a8ebff","splash":"7dd8f3","wind":"c3eba9","powder":"fff9e1","steam":"eafaff",
	"hearth":"ff934d","dew":"c799f0","mark":"ffd36d","seal":"ffec92","hook":"fcaa53","snap":"d47a54",
	"loose":"ffdfa0","snow":"dfebfd","rock":"c7a082","bump":"e8cc99","crumble":"d9b48d","storm":"d9fbff"}
var relay=preload("res://relay_media.gd").new()
var talus=preload("res://scree_paint.gd").new()
var shade
var spots
var rope
var n=0
var paint

func _batch(mesh,mat,count:int):
	var o=MultiMeshInstance3D.new()
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material=mat
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.mesh=mesh
	m.instance_count=count
	m.visible_instance_count=0
	o.multimesh=m
	add_child(o)
	return m

func setup(mat):
	relay.visuals()
	add_child(talus)
	shade=mat.duplicate()
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paint=mat
	var ball=SphereMesh.new()
	ball.radial_segments=6
	ball.rings=3
	ball.radius=1.
	ball.height=2.
	spots=_batch(ball,mat,210)
	var tube=CylinderMesh.new()
	tube.radial_segments=5
	tube.rings=1
	tube.top_radius=1.
	tube.bottom_radius=1.
	tube.height=2.
	tube.cap_top=false
	tube.cap_bottom=false
	rope=_batch(tube,mat,29)

func _dot(at:Vector3,c:Color,size:Vector3,axis:Basis=Basis.IDENTITY):
	if n>=spots.instance_count:return
	spots.set_instance_color(n,c)
	spots.set_instance_transform(n,Transform3D(axis.scaled_local(size),at))
	n+=1

func _dust(at:Vector3,normal:Vector3,seed_:float,kind:String,t:float,fade:float,count:int):
	var col=Color(INK.get(kind,"e8c49c"))
	var axis=normal.cross(Z if absf(normal.z)<.83 else X).normalized()
	var plane=Basis(axis,normal,axis.cross(normal))
	for i in count:
		var f=i*.61803399
		var a=f*TAU+seed_
		var r=.18+fposmod(f*7.13,1.)*.78
		var v=clampf(fposmod(t*(.71+.21*r)+f,1.),0.,1.)
		var h=sin(v*PI)
		var w=.024*fade
		var shape=Vector3.ONE*w
		var alt=v*.39
		match kind:
			"hearth":
				r*=.45
				alt*=2.57
				a+=sin(t*4.7+f)*.45+v
				shape=Vector3(.027,.068,.027)*fade
			"wind":
				r=.5+v*.64
				alt=v*1.68
				a+=t*3.17
				shape=Vector3(.024,.028,.14)*fade
			"steam":
				r*=.24
				alt+=.12
				shape=Vector3(.025,.06,.025)*fade
			"powder":
				alt*=.45
				r*=1.26
				shape=Vector3(.081,.021,.048)*fade
			"dew":
				alt*=1.2
				r*=1.19
				shape=Vector3(.047,.056,.047)*fade
		var hit=at+plane*Vector3(cos(a)*r,alt,sin(a)*r)
		_dot(hit,col if i%3 else Color("fff1c1"),shape*h,plane*Basis(U,-a))

func _cord(j,b,cam,fp):
	if b.line==null:
		rope.visible_instance_count=0
		return
	var end=b.by_id(b.line.anchor)
	if end==null:
		rope.visible_instance_count=0
		return
	var tip:Vector3=end.body.point
	var start:Vector3=b.line.start
	if fp:
		var palm=cam.global_transform*Vector3(-.128 if j.book.prefs.left else .128,-.112,-.238)
		if palm.distance_squared_to(tip)>.048 and b.unobstructed(j.r,palm,start) and b.unobstructed(j.r,palm,tip):start=palm
	var length=start.distance_to(tip)
	var flex=minf(.135,length*.043)*(.15 if b.line.reel else 1.)
	var p=start
	# Shorter pieces near the knuckles keep the cord round in perspective.
	# Only one MultiMesh draw even with the extra hook connector.
	var count=18 if j.book.prefs.low else 28
	for i in count:
		var a=(i+1.)/count
		var f=a*(.19+.81*a) if fp else a
		var q=start.lerp(tip,f)-U*(4.*f*(1.-f)*flex)
		var d:Vector3=q-p
		var up=d.normalized()
		if up.is_zero_approx():up=U
		var right=up.cross(Z if absf(up.z)<.85 else X).normalized()
		var range_=((p+q)*.5).distance_to(cam.global_position)
		var width=(.00167 if fp else .0047)+minf(.0145,range_*.00215)
		var rot=Basis(right,up,right.cross(up)).scaled_local(Vector3(width,d.length()*.51,width))
		rope.set_instance_transform(i,Transform3D(rot,(p+q)*.5))
		rope.set_instance_color(i,Color("af5037") if i%5==3 else (Color("ecd599") if i%2==0 else Color("d7b576")))
		p=q
	if b.line.hook>=0:
		var hooked=b.by_id(b.line.hook)
		var catch_at=Vector3.INF
		if b.line.hook==0 and j.dispatch.cast.state in [j.dispatch.cast.LANDED,j.dispatch.cast.FLYING]:
			catch_at=j.dispatch.cast.point
		elif hooked!=null:catch_at=hooked.body.point
		if catch_at.is_finite() and catch_at.distance_squared_to(tip)<2.21*2.21 and b.unobstructed(j.r,tip,catch_at+U*.027):
			var delta=catch_at-tip
			if delta.length_squared()>.016:
				var along=delta.normalized()
				var side=along.cross(X if absf(along.z)>.8 else Z).normalized()
				var basis_=Basis(side,along,side.cross(along)).scaled_local(Vector3(.011,delta.length()*.5,.011))
				rope.set_instance_transform(count,Transform3D(basis_,tip+delta*.5))
				rope.set_instance_color(count,Color("e29a45"))
				count+=1
	rope.visible_instance_count=count

func tick(j,b,cam,fp):
	n=0
	var low=j.book.prefs.low
	var t=j.clock
	talus.tick(j,b,self,shade,cam)
	if b.aiming:
		var arc=b.arc(j,-cam.global_basis.z)
		for i in arc.size():_dot(arc[i],Color("ffdc83"),Vector3.ONE*(.013+.004*i))
	relay.begin()
	for fx in b.flashes:
		var progress=1.-fx.time/.56
		if relay.show_fx(self,cam,fx,progress,low):continue
		var tint=Color(INK.get(fx.name,"efc484"))
		if fx.name=="catch":tint=Color("fff5c4")
		elif fx.name=="sniff":tint=Color("dce8b9")
		elif fx.name=="rustle":tint=Color("f77950")
		var count=7 if low else 13
		if fx.name in ["sand","rock","grass","bump","wet","wall","lid","ice","pad","bridge"]:count=4
		if fx.name in ["sniff","catch"]:count=3
		var small=.38 if count<=4 else 1.
		for i in count:
			var dir=X.rotated(U,i*2.4)
			var q=fx.at+small*(dir*progress*(.38+.09*(i%5))+U*progress*(1.42+.15*(i%4)-1.62*progress))
			if fx.name=="catch":q=fx.at+dir*(1.-progress)*.2+U*.07*sin(progress*PI)
			if fx.name=="sniff":q=fx.at+dir*(1.-progress)*.13+U*.09*sin(progress*TAU)
			var size=Vector3(.054,.038,.026)*((1.-progress)*small)
			_dot(q,tint if i%3 else Color("ffeecc"),size,Basis(U,i+progress*4.))
	relay.finish()
	for f in b.colour_zones:
		if cam.global_position.distance_squared_to(f.p)>21.*21.:continue
		_dust(f.p,f.n,f.p.z,f.type,t,minf(1.,f.left*1.8),11 if low else 24)
	for s in b.slots:
		if s.pan>=0:_dust(s.body.point,U,.21,"steam",t,1.,4 if low else 8)
		elif cam.global_position.distance_squared_to(s.body.point)<144. and b._scent(s):
			var fresh=b.Kitchen.aroma(j.r,s.body.item,s.held)
			if fresh<=.04:continue
			var q=s.body.point+U*.135
			var wind=preload("res://lee_air.gd").flow(j.r,q+U*.185,j.r.wind(t))
			# Let the plumes lean toward a downwind nose; no marker on the animal.
			for i in (3 if low else 6):
				var f=fposmod(t*.91+float(i)*.321+s.body.item*.836,1.)
				var side=sin(f*6.+i*2.4)
				var at=q+U*f*.41+X*(wind*f*f*.247+side*.056)+Z*.045*cos(i+f*3.)
				var size=.023*fresh*sin(f*PI)
				_dot(at,Color("ffefcd"),Vector3(.8,1.65,.8)*size,Basis(Z,-wind*f*.55))
	spots.visible_instance_count=n
	_cord(j,b,cam,fp)
