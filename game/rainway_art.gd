extends Node3D
## World-space cues only. The pressure gauge is the corolla itself; when
## the sepals wilt and the cup spills the leaf is about to fall.
const Bloom=preload("res://rainway_bloom.gd")
const Field=preload("res://rainway_field.gd")
const U=Vector3.UP
var _parts={}
var _beds=[]
var _low=false

func setup(j,v):
	if j.relay==null:return
	j.relay.prepare(j.r)
	var beds=Bloom.new()
	for s in j.relay.sites:
		var base=Node3D.new()
		add_child(base)
		base.position=s.p
		base.rotation.y=atan2(s.n.x,s.n.z)
		var cap=Node3D.new()
		base.add_child(cap)
		var meshes={}
		for k in ["root","stem","leaf","sepals","seal","rill","stream","foam","pearls"]:
			if s.river and (k=="stream" or k=="rill" or k=="foam"):continue
			var m=MeshInstance3D.new()
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			meshes[k]=m
			if k in ["leaf","sepals","seal"]:
				cap.add_child(m)
			else:
				base.add_child(m)
				if k in ["stream","rill","foam","pearls"]:
					var at=s.sink if k=="foam" or k=="rill" else s.q
					m.position=base.transform.affine_inverse()*at
		var creek=beds.rivulet(s.creek,self)
		_beds.append({"s":s,"node":base,"cap":cap,"meshes":meshes,"creek":creek})
	_detail(v.book.prefs.low)
	tick(j,v,.0)

func _detail(low:bool):
	_low=low
	if not _parts.has(low):
		var b=Bloom.new()
		var data={}
		for k in ["root","stem","leaf","sepals","seal","stream","rill","foam","pearls"]:
			data[k]=b.bake(k,low)
		_parts[low]=data
	for bed in _beds:
		for k in bed.meshes:bed.meshes[k].mesh=_parts[low][k]

func tick(j,v,_dt:float):
	if j.relay==null or not is_instance_valid(v.cam):return
	if v.book.prefs.low!=_low:_detail(v.book.prefs.low)
	var wet=j.relay.wet
	var eye=v.cam.global_position
	var range2=49.*49. if _low else 76.*76.
	for bed in _beds:
		var s=bed.s
		var d=eye.distance_squared_to(s.p+U*s.height*.5)
		bed.node.visible=d<range2
		if bed.creek!=null:bed.creek.visible=bed.node.visible and wet>.25 and not s.mail
		if not bed.node.visible:continue
		var m=bed.meshes
		var t=j.clock+s.series*4.
		var rise=s.y-s.p.y
		var fill=s.load
		var lift=s.mode==Field.RISE
		bed.cap.position.y=rise
		bed.cap.rotation.y=s.series*TAU
		m.stem.scale.y=maxf(.031,rise-.113)
		m.root.scale.y=clampf(rise*1.7,.17,1.)
		m.seal.visible=s.mail
		m.seal.scale=Vector3.ONE*(1.+s.cue*.27)
		m.sepals.scale.y=.056+fill*(.91+.045*sin(t*3.56))
		m.sepals.rotation.y=fill*.114
		var near=d<(18.*18. if _low else 35.*35.)
		m.pearls.visible=near
		if not s.river:
			var flow=.61+.54*wet+.08*cos(t*3.)+(.17 if lift else .0)
			if s.mail:flow*=.54
			m.rill.scale=Vector3(flow,s.mouth.y-s.sink.y-.025,flow)
			m.foam.scale=Vector3.ONE*(flow+.1*sin(7.*t))
		if near:
			var gap=s.mouth.y-s.sink.y
			m.pearls.position.y=s.height-1.21-fposmod(t*(2.88+wet*1.43),gap-1.17)
			m.pearls.position.z=(s.mouth-s.p).dot(s.n)+.029*cos(t*5.)
			m.pearls.scale.y=.45+.44*wet
