extends Node3D
## Short-lived chips, sea spray, warm lamplight and rescue signals.
## One draw for all particles; placement is local and never changes the route.
const MAX_SPARKS=192
const CREAM=Color("fff2ad")
const GOLD=Color("ffb63c")
const CORAL=Color("ff5036")
const M=preload("res://alpine_mesh.gd")
var mesh:MultiMesh
var sparks:MultiMeshInstance3D
var used=0
var events=[]
var sim
var route
var light_on=false
var next_step=0.0
var foot=1.0
var last_grip=0.0
var world
var low=false
var steam:MeshInstance3D
var viewpoint=Vector3.INF
var grit=Color("d2bb90")

var parcels={}
var ledges=[]

func bind(j,w,material,drops={}):
	sim=j
	route=j.r
	parcels=drops
	ledges.clear()
	if route.has_meta("solo_field"):
		ledges.append_array(route.get_meta("wind_veins",[]))
		for group in route.get_meta("wind_seams",{}).values():ledges.append_array(group)
	var zone=route.special if route.special>=0 else route.biome
	grit=[Color("baaa88"),Color("d69061"),Color("b4a7d1"),Color("c1edff"),Color("9d8bbe"),Color("efa380"),Color("9db6ac"),Color("e89d66"),Color("739991"),Color("ad7061"),Color("91ace1")][clampi(zone,0,10)]
	world=w
	var shape=M.new()
	for i in 4:
		var a=Vector3.RIGHT.rotated(Vector3.UP,PI*0.5*i)
		var b=a.rotated(Vector3.UP,PI*0.5)
		shape.tri(a,b,Vector3.UP,Color.WHITE)
		shape.tri(b,a,Vector3.DOWN,Color("eacfc2"))
	var shard=shape.emit(self,material,"Glint")
	mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=shard.mesh
	mesh.instance_count=MAX_SPARKS
	mesh.visible_instance_count=0
	shard.queue_free()
	sparks=MultiMeshInstance3D.new()
	sparks.multimesh=mesh
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visible=false
	add_child(sparks)
	sim.me.action.connect(_contact)
	_build_steam(material)

# One thin, translucent mesh for the closest pot. Taper both ends of each
# ribbon so there is no hard cutoff as the steam disperses in the air.
func _build_steam(material):
	var shape=M.new()
	for side in [-1,1]:
		var last=Vector3.ZERO
		var width=Vector3.ZERO
		var tint=Color(1.,.955,.84,0.)
		for k in 13:
			var t=k/12.
			var p=Vector3(side*(.173-.047*t)+sin(t*7.5+side)*(.019+t*.034),t*(.329+.078*side),0.)
			var w=Vector3.RIGHT*(.009+t*.024)
			var c=Color(1.,.955,.84,.47*sin(PI*pow(t,.63)))
			if k:
				shape.band(last-width,last+width,p+w,p-w,tint,c)
			last=p
			width=w
			tint=c
	var mist=material.duplicate()
	mist.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
	mist.billboard_keep_scale=true
	steam=shape.emit(self,mist,"KettleSteam")
	steam.visible=false
	steam.extra_cull_margin=.65

func _simmer(p:Vector3,t:float):
	steam.visible=false
	for hearth in world.stoves.values():
		var d=p.distance_squared_to(hearth)
		var reach=5. if low else 10.
		if d>=reach*reach:continue
		var f=1.-smoothstep(reach-2.,reach,sqrt(d))
		steam.position=hearth+Vector3.UP*.982
		steam.scale=Vector3(1.+.17*sin(2.7*t),maxf(.002,(.95+.19*sin(3.9*t)+.093*cos(1.37*t))*f),1.)
		steam.visible=true
		break

func _puff(kind,p):
	if events.size()<16: events.append([sim.clock,kind,p])

func _contact(kind,data):
	if kind=="land" and not sim.me.carried_by:
		_puff("land",sim.me.p)
	elif kind=="grip" and sim.clock-last_grip>0.28:
		_puff("chip",sim.me.p+Vector3.UP*1.13)
		last_grip=sim.clock
	elif kind=="sidestep":_puff("chip",data+Vector3.UP*.23)
	elif kind=="stem":
		for side in [-1.,1.]:
			var shoe=data+sim.me.brace.axis*side*.22
			var at=route.point(shoe.x,shoe.z)
			if absf(at.y-data.y)<.59:_puff("step",at+Vector3.UP*.032)
	elif kind in ["dew","spore_step"]:_puff(kind,data)
	elif kind in ["spring","jump","vault","tide"]:
		if kind=="jump" and not events.is_empty() and events.back()[1]=="spring" and events.back()[0]==sim.clock: return
		_puff(kind,sim.me.p)
	elif kind in ["camp","revived","guard"]: _puff("camp",sim.me.p+Vector3.UP*0.32)

func collect(p:Vector3,is_stamp:bool):
	if p.distance_squared_to(sim.me.p)<900: _puff("stamp" if is_stamp else "item",p)

func _spark(p:Vector3,w:float,h:float,col:Color,axis=Vector3.UP):
	if used>=MAX_SPARKS or w<0.001 or h<0.001: return
	var b=Basis.IDENTITY
	if axis!=Vector3.UP: b=Basis(Quaternion(Vector3.UP,axis.normalized()))
	var tr=Transform3D(b.scaled_local(Vector3(w,h,w)),p)
	mesh.set_instance_transform(used,tr)
	mesh.set_instance_color(used,col)
	used+=1

func _burst(t:float,kind:String,p:Vector3):
	var wet=kind=="tide" or (route.biome==0 and p.z> -51.0 and p.y<route.sea_level(sim.clock)+0.25)
	var celebration=kind in ["stamp","camp","item"]
	var chip=kind=="chip"
	var step=kind=="step"
	var spores=kind=="spore_step"
	var fresh=kind=="dew"
	var duration=.72 if spores or fresh else 0.9 if celebration else (0.26 if step else (0.53 if wet else 0.39))
	if t>duration: return false
	if t<0: return true
	var life=t/duration
	var size=1-life
	var n=3 if step else (10 if kind=="land" else (16 if celebration else 7))
	if low: n=maxi(2,n*2/3)
	var dirt=[Color("ffdc90"),Color("ffb178"),Color("a9f7c8"),Color("e8fbff"),Color("b4a7e2"),Color("fbc4b1")][route.biome]
	for i in n:
		var side=Vector3.RIGHT.rotated(Vector3.UP,2.39996*i+p.z*7.1)
		var off=side*(0.061+t*(0.8+0.22*(i%5)))
		var h=0.05+life*(1-life)*(0.32+0.14*(i%4))
		var color=dirt if i%3 else Color("fff1d7")
		var scale_=0.043 if step else 0.07
		if wet:
			h*=2.3
			color=Color("68f3ff") if i%3 else Color.WHITE
		if celebration:
			h=0.18+sin(life*2.07)*(0.7+i%4*0.32)
			off*=0.74
			color=[CREAM,GOLD,Color("78ffdd"),Color.WHITE][i%4]
		elif spores or fresh:
			h=.09+life*(1.-life)*(2.32+i%4*.41)
			off*=1.84 if spores else 1.24
			color=(Color("f2b649") if i%2 else Color("fbec99")) if spores else (Color("9ff9dc") if i%3 else Color.WHITE)
			scale_=.076 if spores else .053
		elif chip:
			h=t*.87-7.5*t*t
			off*=.79
			color=grit.lerp(Color("f9e7c9"),.25 if i%3 else .06)
			scale_=.034
		elif kind=="spring" or kind=="vault":
			h*=2.3
			color=GOLD if i%2 else CREAM
		elif step:
			off*=0.48
			h*=0.62
		var point=p+off+Vector3.UP*h
		var f=scale_*size
		# A pebble passing the lens shouldn't fill a quarter of the view.
		# Always use this frame's final camera, including a sideways look.
		if viewpoint.is_finite() and point.distance_squared_to(viewpoint)<1.21:
			f*=smoothstep(.38,1.1,point.distance_to(viewpoint))
		_spark(point,f,f*(2.3 if wet or celebration else 1.26),color,side*0.3+Vector3.UP)
	return true

func _flare(t:float,p:Vector3):
	if t<0 or t>12: return
	var a=clampf(t/0.98,0.0,1.0)
	var drift=Vector3(2.2,0.0,-1.15)
	var point=p+Vector3.UP*(1.45+17.5*(1-(1-a)*(1-a)))+drift*a
	if t<1.07:
		_spark(point,0.25,0.55,CREAM)
		for i in 13:
			var b=maxf(0.0,a-i*.022)
			var q=p+Vector3.UP*(1.4+17.5*(1-(1-b)*(1-b)))+drift*b
			_spark(q,0.083,0.42,(GOLD if i%2 else CORAL) if i>1 else Color.WHITE)
	var b=t-0.94
	if b<=0: return
	if b<2.1:
		for i in (18 if low else 34):
			var dir=Vector3(cos(i*2.4),0.93-1.86*(i%17)/16.0,sin(i*2.4)).normalized()
			var v=dir*(1.7+5.2*exp(-2.6*b))-Vector3.UP*(b*2.6)
			var pos=point+dir*(2.45*(1-exp(-2.6*b))+1.7*b)-Vector3.UP*(1.3*b*b)
			var f=1.0-b/2.1
			_spark(pos,0.14*f,0.6*f,[CORAL,CREAM,GOLD][i%3],v)
			_spark(pos-v*0.12,0.078*f,0.16*f,CREAM,v)
	var scale_=clampf(12.0-t,0,1)
	var ember=point+Vector3(sin(t*2.3)*0.27,-0.83*b,0.0)
	_spark(ember,0.24*scale_,0.52*scale_,Color.WHITE)
	for i in 12:
		var v=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)
		var size=(0.06+0.032*sin(8.0*t+i))*scale_
		_spark(ember+v*0.33,size,size*2.28,CORAL if i%2 else GOLD,v)
	for i in 6:
		var f=fposmod(t+i/6.0,1)
		_spark(ember+Vector3(0.23*sin(i),-3.15*f,0.14*cos(i)),0.084*scale_*(1-f),0.23*(1-f),GOLD)

func _lamp(p:Vector3):
	var center=p+Vector3.UP*1.2
	var t=sim.clock
	var fade=clampf(sim.me.lamp,0,1)
	if fade>0 or light_on:
		var light=Vector4(center.x,center.y,center.z,fade*(0.95+0.05*sin(t*5.0)))
		for material in [world.geology_mat,world.terrain_mat,world.pm]:
			material.set_shader_parameter("postlight",light)
		light_on=fade>0
	if not light_on: return
	for i in 8:
		var a=i*TAU/8+t*1.03
		var mote=Vector3(0.87*cos(a),sin(a*3.0-t)*0.56,0.82*sin(a))
		var size=fade*(0.012+0.025*(0.5+0.5*cos(t*3.1+i)))
		if sim.me.solo_footwork:
			size*=.58*smoothstep(.52,1.08,viewpoint.distance_to(center+mote))
		_spark(center+mote,size,size*2.32,CREAM if i%2 else GOLD)

# Reflections stay on the object in world space. The same depth-tested
# shard mesh handles light, dust and spray; never draw labels through rock.
func _glint(at:Vector3,d:float,t:float,gain:float):
	var width=(.049+.0116*d)*gain*(.55+.45*pow(.5+.5*sin(t),2.))
	var across=(at-viewpoint).cross(Vector3.UP)
	if across.length_squared()>.0001:
		_spark(at,width*.22,width*.75,GOLD,across)
	_spark(at,width*.31,width,CREAM)

func _pollen(at:Vector3,t:float,gain:float):
	var n=2 if low else 4
	var d=at.distance_to(viewpoint)
	if d>26. or d<.68:return
	var width=(.016+.0022*d)*smoothstep(.68,1.75,d)*(1.-smoothstep(21.,26.,d))*gain
	for i in n:
		var a=t*1.45+TAU*i/n
		var f=fposmod(t*.51+i/float(n),1.)
		var pos=at+Vector3(cos(a)*.37,.21+.62*f,sin(a)*.37)
		var size=width*sin(f*PI)
		_spark(pos,size,size*1.57,CORAL if i%2 else Color("ff9236"))

func _reflections(t:float):
	var a=sim.me
	if a.down>0. or a.lost or a.did_finish or not viewpoint.is_finite():return
	var lamp=clampf(a.lamp,0.,1.)
	var lens=clampf(a.scope,0.,1.)
	var limit=mini(MAX_SPARKS,used+(34 if low else 68))
	if lamp>0.:
		for i in sim.hazard_data.size():
			var h=sim.hazard_data[i]
			if not h.warning or sim.fallen.has(route.hazards[i].id):continue
			_pollen(Vector3(h.pos.x,h.surface,h.pos.z),t+.29*i,lamp)
			if used>=limit-3:return
		if route.voyage_live:
			for h in sim.wild.hazards:
				if h.solved:continue
				_pollen(h.root,t+h.root.x,lamp)
				if used>=limit-3:return
	for k in parcels:
		var stamp=route.tiles[k].item==4
		if lens<=0. and not stamp:continue
		var node=parcels[k]
		if not node.visible:continue
		var cap=51. if stamp else 26.
		var at=node.position+node.basis.y*.75
		if not sim.cargo.crates.has(k):
			var box=node.model.transform*node.model.mesh.get_aabb()
			at=node.transform*(box.get_center()+Vector3.UP*(box.size.y*.5+.034))
		at+=at.direction_to(viewpoint)*.046
		var d=at.distance_to(viewpoint)
		if d>=cap or d<1.6:continue
		var gain=maxf(lamp,lens) if stamp else lens
		gain*=smoothstep(1.6,4.,d)*(1.-smoothstep(cap-4.,cap,d))
		_glint(at,d,t*2.86+k*.79,gain)
		if used>=limit-1:return
	if lamp<=0. or used>limit-3:return
	for s in ledges:
		var d=s.p.distance_to(viewpoint)
		if d>17. or d<.96:continue
		var w=lamp*(.026+.0032*d)*smoothstep(.96,2.,d)*(1.-smoothstep(13.,17.,d))
		for i in [-1,0,1]:
			var pt=s.line[s.line.size()/2+i] if s.has("line") else s.p+s.side*s.half*.52*i
			var pos=pt+s.out*(.203 if s.has("line") else .238)+Vector3.UP*.009
			var r=w*(.62+.38*sin(2.4*t-.7*i+pt.y))
			_spark(pos,r,r*1.7,Color("c5f3eb"),s.side)
		if used>=limit-2:return

func tick(p,eco:bool,eye:Vector3=Vector3.INF):
	viewpoint=eye
	used=0
	low=eco
	var t=sim.clock
	_simmer(p,t)
	if sim.me.state=="run" and sim.me.ground>=0 and t>next_step and (not eco or route.biome in [0,3]):
		foot=-foot
		next_step=t+0.266
		_puff("step",p+Vector3(foot*0.16,0.026,0.13).rotated(Vector3.UP,sim.me.face))
	for call in sim.calls.values():
		if call.get("flare",false): _flare(12.0-(call.end-t),call.p)
	for i in range(events.size()-1,-1,-1):
		var ev=events[i]
		if not _burst(t-ev[0],ev[1],ev[2]): events.remove_at(i)
	if sim.me.lamp>0 or light_on: _lamp(p)
	if sim.me.solo_footwork and (sim.me.lamp>0. or sim.me.scope>0.):_reflections(t)
	if mesh.visible_instance_count!=used: mesh.visible_instance_count=used
	sparks.visible=used>0
