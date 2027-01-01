extends Node3D
## Receiver-side work. No collision proxy, interactive prompt, or global
## route marker. One common timber batch and a few small hinged pieces.
const Frame=preload("res://reply_frame.gd")
const Crest=preload("res://reply_crest.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var _canvas:Material
var _shade:StandardMaterial3D
var _parts={}
var _records=[]
var _built=0
var _audio
var _voices=[]
var _echo={}
var _stamp=-100.

func setup(j,mat):
	_canvas=mat
	_shade=StandardMaterial3D.new()
	_shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_shade.vertex_color_use_as_albedo=true
	_shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_shade.cull_mode=BaseMaterial3D.CULL_DISABLED
	var owner_=j.get_parent()
	if owner_!=null:_audio=owner_.get("audio")
	_install(j)

func _contact(r,place,root_,kind):
	# Feathered contact patch follows the actual face instead of a flat disc.
	var m=Frame.new()
	if kind==1:
		_shadow(m,r,place,Vector3.ZERO,Vector3(1.325,0.,1.074),.28)
		_shadow(m,r,place,Frame.POST+X*2.07,Vector3(.427,0.,.387),.52)
	if kind==2:_shadow(m,r,place,Frame.Layout.BASE,Vector3(.604,0.,.537),.58)
	_shadow(m,r,place,Frame.POST,Vector3(.53,0.,.51),.57)
	_shadow(m,r,place,Vector3(-.91,0.,.23),Vector3(.668,0.,.607),.29)
	if not m.vertices.is_empty():m.emit(root_,_shade,"Shade")

func _shadow(m,r,place,centre:Vector3,radius:Vector3,alpha:float):
	var dark=Color(.045,.09,.15,alpha)
	var clear=Color(dark,0.)
	centre.y=Frame.foot(r,place,centre)+.028
	var b=centre+X*radius
	b.y=Frame.foot(r,place,b)+.018
	for i in 14:
		var a=b
		b=centre+X.rotated(U,TAU*(i+1)/14.)*radius
		b.y=Frame.foot(r,place,b)+.018
		if maxf(absf(a.y-centre.y),absf(b.y-centre.y))>.32:continue
		var l=centre.lerp(a,.416)
		var q=centre.lerp(b,.416)
		var mid=Color(dark,.68*alpha)
		m.wash(centre,l,q,dark,mid,mid)
		m.wash(l,a,b,mid,clear,clear)
		m.wash(l,b,q,mid,clear,mid)

func _cache(key:String,zone:int,kind:int,holder:Node3D)->MeshInstance3D:
	var id=key+str(kind)
	if not _parts.has(id):
		if key=="Emblem":_parts[id]=Crest.new().emblem(zone,kind)
		elif key=="Bells":_parts[id]=Crest.new().glass()
		else:
			var batch=Frame.new()
			match key:
				"Awning":batch.canvas(zone)
				"Current":batch.stream()
				"Ripples":batch.ripple()
				"Signed":batch._letter(Vector3.ZERO)
			var part=batch.emit(holder,_canvas,key)
			_parts[id]=part.mesh
			return part
	var node=MeshInstance3D.new()
	node.mesh=_parts[id]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name=key
	holder.add_child(node)
	return node

func _assemble(j,s,site):
	var frame=Node3D.new()
	frame.name=("Workshop" if site.camp else "Wayside")+str(site.part)
	frame.position=site.p
	frame.rotation.y=site.yaw
	add_child(frame)
	var kind=s.kind
	var batch=Frame.new()
	batch.build(j.r,site,kind)
	batch.emit(frame,_canvas,"Carpentry")
	_contact(j.r,site,frame,kind)
	var emblem=_cache("Emblem",j.r.zone,kind,frame)
	emblem.position=(Frame.SHELF+Z*.069 if kind==2 else Frame.QUAY+Z*.031)+U*.014
	emblem.rotation.y=.12
	var envelope=_cache("Signed",j.r.zone,kind,frame)
	var peg=Frame.POST+U*1.747+Z*.473 if kind==2 else Frame.QUAY-U*.194+Z*.269
	envelope.position=peg
	var desk=frame.to_local(j.dispatch.positions[site.part]+U*2.37)
	var from=peg+(desk-peg).limit_length(2.01)+U*.48
	var d={"s":s,"site":site,"root":frame,"mark":emblem,"letter":envelope,"peg":peg,"origin":from}
	match kind:
		1:
			d.sail=_cache("Awning",j.r.zone,kind,frame)
			d.sail.position=-Z*1.04
		2:
			d.jet=_cache("Current",j.r.zone,kind,frame)
			d.jet.position=Frame.FLASH+X*.109+U*.294
			d.wave=_cache("Ripples",j.r.zone,kind,frame)
			d.wave.position=Frame.FLASH+X*.105+U*.025+Z*.021
		3:
			d.bells=_cache("Bells",j.r.zone,kind,frame)
			d.bells.position=Frame.HOOK
	frame.visible=false
	_records.append(d)

func _install(j):
	if j.replies==null:return
	var sites=j.replies.stations
	while _built<sites.size():
		var record=sites[_built]
		_build_one(j,record)
		_built+=1

func _build_one(j,s):
	_assemble(j,s,s.camp)
	if not s.rest.is_empty():_assemble(j,s,s.rest)

func _strike(point:Vector3,pitch:float,volume:float,index:int):
	if not is_instance_valid(_audio) or not _audio.sounds.has("post_chime"):return
	while _voices.size()<=index:
		var voice=AudioStreamPlayer3D.new()
		voice.stream=_audio.sounds["post_chime"]
		voice.unit_size=4.5
		voice.max_distance=29.
		add_child(voice)
		_voices.append(voice)
	var now=_voices[index]
	now.position=point
	now.pitch_scale=pitch
	now.volume_db=volume
	now.play()

func _silence():
	_echo.clear()
	for v in _voices:
		if v.playing:v.stop()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED:_silence()

func _ring(j):
	var enabled=j.book.prefs.sound and is_instance_valid(_audio) and _audio.score_ready and not _audio.hidden
	if not enabled:_silence()
	if not _echo.is_empty() and j.clock>=_echo.at:
		_strike(_echo.point,_echo.pitch,-19.,1)
		_echo.clear()
	for s in j.replies.stations:
		if s.kind!=3 or s.strike<=_stamp:continue
		_stamp=s.strike
		if not enabled or j.clock-s.strike>.35 or s.strike<0.:continue
		var here=s.rest if s.from_rest else s.camp
		var p=here.p+U*2.
		_strike(p,s.pitch,-12. if s.warning else -16.,0)
		if not s.rest.is_empty():
			# The answering note comes from the uphill frame, never from
			# the summit or a hidden route. Limit only the sound's distance.
			var other=s.camp if s.from_rest else s.rest
			var relative=other.p-j.me.p
			_echo={"point":j.me.p+relative.limit_length(7.5)+U*1.8,"at":j.clock+(.26 if s.warning else .44),
				"pitch":s.pitch*(.88 if s.warning else .98)}

func tick(j,eye:Vector3,low:bool):
	visible=j.dispatch!=null and j.replies!=null
	if not visible:
		_silence()
		return
	_install(j)
	if _records.is_empty():return
	_ring(j)
	var t=j.clock
	var wind=j.r.wind(t)
	for d in _records:
		var distance=eye.distance_squared_to(d.site.p)
		d.root.visible=distance<(3600. if low else 10404.)
		if not d.root.visible:continue
		var s=d.s
		var age=t-s.arrived if d.site.camp else 10.
		var drop=smoothstep(.08,.87,age)
		d.mark.visible=distance<(484. if low else 1600.)
		d.letter.visible=d.mark.visible
		# The final seal lands on the clerk's stamp plate. Motion stays
		# near the timber so a player by the postbox can still look around.
		d.letter.position=d.origin.lerp(d.peg,drop)+(U*.487+Z*.52)*sin(drop*PI)
		d.letter.rotation.z=sin(drop*TAU)*.42
		d.letter.rotation.y=sin(drop*PI)*.73
		d.letter.scale=Vector3.ONE*(.57+.43*drop)
		match s.kind:
			1:
				var unroll=smoothstep(.05,.94,age)
				d.sail.scale.z=.053+.947*unroll
				d.sail.rotation.x=sin(t*1.62+d.site.part)*.006+sin(t*3.51)*wind*.004
				if s.using and d.site.camp:
					d.letter.rotation.x=.205*absf(sin(t*5.))
					d.letter.position+=Z*.041
				else:d.letter.rotation.x=0.
			2:
				var use=s.using and eye.distance_squared_to(d.site.p)<14.
				d.jet.scale.x=.92+.12*sin(t*8.3)+(.26 if use else .0)
				d.jet.scale.y=.015+.985*smoothstep(.37,.68,age)
				var a=fposmod(t*(2.9 if use else 1.77),1.)
				d.wave.scale=Vector3.ONE*(.28+a*1.11)
				d.wave.visible=age>.669 and distance<460. and a<.9
			3:
				var elapsed=t-s.strike
				var impact=exp(-maxf(0.,elapsed)*3.)*sin(elapsed*12.)
				d.bells.rotation.z=sin(t*2.9)*.068+wind*.089+impact*(.52 if s.warning else .33)
				d.bells.rotation.x=sin(t*2.37)*.049+impact*.081
				d.bells.rotation.y=sin(t*1.3)*.145
