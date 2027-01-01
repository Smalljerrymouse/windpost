extends RefCounted
## Scree caught at the wall foot, paired blades and loose tufts. One small
## draw per nearby cleft. A shared mesh bends at its base, so the tip shows
## the wind direction; no route signs and no physics in the visual layer.
const Batch=preload("res://alpine_mesh.gd")
const Air=preload("res://lee_air.gd")
const Colors=preload("res://wind_garden.gd").COLORS
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var patches=[]
var route
var rng=RandomNumberGenerator.new()

func _head(w):
	var m=Batch.new()
	var dry=w.zone in [3,7,9,10]
	var tones=Colors[w.zone]
	var root=Color(tones[0]).darkened(.23)
	var tip=Color(tones[2])
	var crest=Color(tones[3]).lerp(Color("fff1c2"),.21)
	for i in 6:
		var dir=X.rotated(Y,2.399*i)
		var cross=Y.cross(dir)
		var p=Y*(.096+.042*(i%3))+dir*.072
		var h=.195+.049*(i%4)
		var strip=cross*(.024+.013*(i%2))
		var end=p+dir*(.13+.03*(i%3))+Y*(.064 if dry else h*.46)
		m.band(-strip*.31-Y*.052,strip*.31-Y*.052,p+strip,p-strip,root,tip)
		m.wash(p-strip,p+strip,end,tip,tip,crest if dry else tip)
	for i in 2:
		var u=X.rotated(Y,2.18*i)
		var b=u*.10+Y*(.29+.12*i)
		var hi=b+Y*.22+u*.058
		m.pole(-Y*.031,b,.012,.008,tip,4,false)
		for axis in [X,Z]:
			var side=axis*(.026 if dry else .034)
			var mid=b.lerp(hi,.42)
			m.wash(b,mid-side,mid+side,tip,crest,crest)
			m.wash(mid-side,mid+side,hi,crest,crest,crest.lightened(.23))
	var n=m.emit(w.animations,w.geology_mat,"Oats")
	var mesh=n.mesh
	n.free()
	return mesh

func install(w):
	route=w.route
	var cuts=route.get_meta("lee_cuts",[])
	if cuts.is_empty():return
	var mesh=_head(w)
	rng.seed=route.terrain_seed*5711+route.zone
	var batch=Batch.new()
	var tones=Colors[w.zone]
	var shale=Color(tones[0]).lerp(Color("50555a"),.41)
	for cut in cuts:
		var bank=[]
		for i in 2:
			var stone=route.tors.list[cut.first+i]
			for j in 20:
				var ray=X.rotated(Y,TAU*(j+rng.randf_range(-.35,.35))/20.)
				var lip=stone.rim(stone.center+ray)
				var q=lip+stone.outward*rng.randf_range(.14,.41)
				q=route.point(q.x,q.z)
				if absf((q-cut.p).dot(Y.cross(cut.axis)))<.64 or route.normal_at(q.x,q.z).y<.70:continue
				if route.camera_blocked(q+Y*.37) or route.camera_blocked(q+Y*.72):continue
				var size=rng.randf_range(.38,1.22)
				var tint=shale.lerp(Color(tones[1]),rng.randf_range(.06,.49))
				batch.stone(q-Y*.036,Vector3(.24,.15,.18)*size,tint,5,rng.randf()*TAU)
				if j%3==0:
					batch.stone(q-stone.outward*.113,Vector3(.21,.205,.14)*size,tint.lightened(.13),6,j)
				if j%4==0 or bank.size()>=21:continue
				var scale=rng.randf_range(.48,1.21)
				if w.zone in [3,7,9,10]:scale*=.72
				bank.append([q-cut.p,scale,rng.randf()*TAU,Air.exposure(route,q+Y*.36,1.),Air.exposure(route,q+Y*.36,-1.)])
		if bank.is_empty():continue
		var instance=MultiMeshInstance3D.new()
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=mesh
		m.instance_count=bank.size()
		m.custom_aabb=AABB(Vector3(-12.,-13.,-12.),Vector3(24.,26.,24.))
		instance.name="WindBent"
		instance.multimesh=m
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.position=cut.p
		w.animations.add_child(instance)
		patches.append([instance,bank])
	batch.emit(w.mid,w.geology_mat,"CleftShale")

func tick(t:float,eye:Vector3,gust:float,low:bool):
	for row in patches:
		var inst=row[0]
		inst.visible=inst.position.distance_squared_to(eye)<(24.*24. if low else 48.*48.)
		if not inst.visible:continue
		var m=inst.multimesh
		var count=ceili(row[1].size()*.56) if low else row[1].size()
		m.visible_instance_count=count
		for i in count:
			var a=row[1][i]
			var local=gust*(a[3] if gust>0. else a[4])
			var flutter=sin(4.1*t+a[2])*.051+cos(2.3*t+a[0].z)*.038
			var tilt=clampf(-local*.27+flutter,-.94,.94)
			var basis=Basis(Z,tilt)*Basis(Y,a[2])
			m.set_instance_transform(i,Transform3D(basis.scaled(Vector3.ONE*a[1]),a[0]))
