extends Node3D
## Echo light rides the existing per-vertex haze and postlight. Gently bring
## the visible range forward without adding a fullscreen effect, mobile
## fragment branches, screen copy, shadow pass or markers through rock.
const Quality=preload("res://field_quality.gd")
const Owl=preload("res://nightway_owl.gd")
const U=Vector3.UP
const Z=Vector3.BACK
const SMOKE=Vector3(.109,.129,.226)
const FOAM=Color("8bead9")
const WAX=Color("ffe795")
const RUST=Color("f38648")
const COPPER_TIP=Color("f8b264")
const MAX_MOTES=128
var _bird:Node3D
var _wings=[]
var _dots:MultiMesh
var _used=0
var _lamplit=false
var _night_on=false
var _previous_span=Vector2.ZERO
var _centre=Vector3.ZERO

func setup(_sim,_view):
	name="NightMail"
	_bird=Node3D.new()
	_bird.name="LanternOwl"
	add_child(_bird)
	for side in [0,-1,1]:
		var piece=MeshInstance3D.new()
		piece.mesh=Owl.new().carve(side)
		piece.position=Vector3(.157*side,.048,-.08) if side else Vector3.ZERO
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bird.add_child(piece)
		if side:_wings.append(piece)
	_bird.visible=false
	_dots=MultiMesh.new()
	_dots.transform_format=MultiMesh.TRANSFORM_3D
	_dots.use_colors=true
	_dots.instance_count=MAX_MOTES
	_dots.visible_instance_count=0
	var grain=PrismMesh.new()
	grain.size=Vector3(1.,1.,1.)
	var glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo=true
	glow.vertex_color_is_srgb=true
	glow.cull_mode=BaseMaterial3D.CULL_DISABLED
	grain.material=glow
	_dots.mesh=grain
	var dust=MultiMeshInstance3D.new()
	dust.name="ChimePollen"
	dust.multimesh=_dots
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)

func _paint(mat,span:Vector2,mist:Vector3,light:Vector3):
	mat.set_shader_parameter("haze",span)
	mat.set_shader_parameter("mist",mist)
	mat.set_shader_parameter("daylight",light)

func _sky(j,v,f,dt:float):
	var w=v.world
	var paint=w.climate.paint
	if paint.size()<6:return
	var lit=f.clarity
	var native=w.haze_span(j.book.prefs.low)
	var span=Vector2(minf(native.x,4.8+6.2*lit),minf(native.y,20.7+32.6*lit))
	var mist=SMOKE.lerp(paint[1],.18+.41*lit)
	var light=paint[3]*Vector3(.815+.17*lit,.842+.14*lit,.945+.05*lit)
	var edge=SMOKE.lerp(paint[2],.45+.12*lit)
	# Climate and quality changes can rewrite haze even when perfectly
	# still. Check the actual parameter, so no update is lost on a swap.
	if span!=_previous_span or w.terrain_mat.get_shader_parameter("haze")!=span:
		_previous_span=span
		for mat in [w.geology_mat,w.terrain_mat,w.pm]:
			_paint(mat,span,mist,light)
		for mat in w.foliage.materials:
			_paint(mat,span,mist,light)
		w.terrain_mat.set_shader_parameter("sky_edge",edge)
		w.sky_ink.set_shader_parameter("horizon",edge)
	# Player-bought lamplight keeps precedence. NaturalResponse grants
	# orchids a tiny lamp timer; use that timer to lift light gently.
	if j.me.lamp>.16:
		_lamplit=false
		return
	if f.flash<=.001 and not _lamplit:return
	if not _lamplit or f.beacon.distance_squared_to(_centre)>16.:_centre=f.beacon
	else:_centre=_centre.lerp(f.beacon,1.-exp(-dt*8.))
	_lamplit=f.flash>.001
	var q=_centre
	var lumen=Vector4(q.x,q.y,q.z,.73*f.flash)
	for mat in [w.geology_mat,w.terrain_mat,w.pm]:
		mat.set_shader_parameter("postlight",lumen)

func _grain(q:Vector3,scale_:Vector3,c:Color,angle=0.):
	if _used>=MAX_MOTES or scale_.x<.001:return
	var axes=Basis(U,angle)*Basis.from_scale(scale_)
	_dots.set_instance_transform(_used,Transform3D(axes,q))
	_dots.set_instance_color(_used,c)
	_used+=1

func _flight(j,f,eye:Vector3):
	var t=j.clock
	var age=t-f.retreat_at
	var flying=f.hunting or age<.84
	var q=f.owl_pos
	var range_=q.distance_to(eye)
	_bird.visible=flying and range_>.76 and range_<37. and not j.r.camera_blocked(q)
	if not _bird.visible:return
	var flap=t*15.06
	var forward=f.swoop_to-f.swoop_from if f.hunting else eye-q
	var swivel=atan2(forward.x,forward.z)
	_bird.rotation=Vector3(.215 if f.hunting else -.31,swivel,.093*sin(4.1*t))
	_bird.position=q+U*(.061*sin(flap))
	var size=smoothstep(.76,1.61,range_)
	if not f.hunting:size*=1.-smoothstep(.19,.84,age)
	_bird.scale=Vector3.ONE*maxf(.005,size)
	for i in 2:
		var side=-1. if i==0 else 1.
		_wings[i].rotation=Vector3(.143*cos(flap),.27*side*(.5+.5*sin(flap)),side*(.11+.72*sin(flap)))
	for i in 5:
		var a=t*2.81+TAU*i/5.
		var offset=Vector3(.27*sin(a),-.12-.23*fposmod(a,1.),.21*cos(a))
		_grain(q+offset,Vector3(.033,.081,.022)*size,COPPER_TIP,t)

func _pollen(j,f,eye:Vector3,q:int):
	var t=j.clock
	for s in j.r.living.sites:
		if s.pulse<=t:continue
		var dist=eye.distance_to(s.p)
		if dist>36. or dist<.23:continue
		var fade=minf(1.,s.pulse-t)*(1.-smoothstep(23.,36.,dist))
		var count=6+q*3
		for i in count:
			var k=float(i)/count
			var a=t*1.93+k*TAU+s.heading
			var v=fposmod(t*.49+k*3.17,1.)
			var tip=s.p+Vector3(cos(a)*.75,.52+v*.97,sin(a)*.75)
			var scale_=fade*(1.+dist*.034)*sin(PI*v)
			_grain(tip,Vector3(.029,.088,.035)*scale_,WAX if i%3 else FOAM,a)
	var age=t-f.ripple_at
	if age<.81 and t>=f.ripple_at and f.ripple_from.distance_to(eye)<31.:
		var count=12+q*4
		var colour=FOAM.lerp(WAX,minf(1.,f.noise*.54))
		if f.noise>2.38:colour=colour.lerp(RUST,smoothstep(2.38,3.55,f.noise))
		for i in count:
			var a=TAU*i/count
			var radial=Z.rotated(U,a)
			var pos=f.ripple_from+radial*f.ripple_size*(.12+age)+U*(age*.57+.18*sin(3.*a+age*8.))
			_grain(pos,Vector3(.113,.061,.034)*sin(age*3.83),colour,a)
	if f.hunting:
		# Two descending feather arcs give the same warning with sound off.
		var k=clampf((t-f.swoop_at)/f.SWOOP,0.,1.)
		for i in 24:
			var a=i*TAU/24.+t*2.
			var pos=f.swoop_to+Z.rotated(U,a)*(1.42-k*.73)+U*(1.04-.72*k+.16*cos(3.*a))
			if pos.distance_squared_to(eye)<.27:continue
			_grain(pos,Vector3(.061,.123,.037),RUST if i%3 else WAX,a)

func tick(j,v,dt:float):
	var f=j.relay
	if f==null:return
	if j.me.did_finish or j.me.lost:
		# Return the vista to the usual climate for the summit celebration.
		if _night_on:
			_night_on=false
			v.world.climate.refresh_air()
			_bird.visible=false
			_dots.visible_instance_count=0
			if _lamplit:
				for mat in [v.world.geology_mat,v.world.terrain_mat,v.world.pm]:
					mat.set_shader_parameter("postlight",Vector4.ZERO)
				_lamplit=false
		return
	_night_on=true
	var eye=v.cam.global_position
	_sky(j,v,f,dt)
	_used=0
	_flight(j,f,eye)
	_pollen(j,f,eye,Quality.level(j.book))
	_dots.visible_instance_count=_used
