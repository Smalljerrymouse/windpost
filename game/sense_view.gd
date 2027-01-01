extends Node3D
## One depth-tested atlas quad per contact. Reuse voices, including on mobile.
const Check=preload("res://drift_cache.gd")
const BANK={
	"warn":["hazard",11,.72,-8.], "settle":["hazard",11,.52,-10.],
	"bind":["grip",7,.19,-14.], "shear":["grip",7,.22,-12.],
	"strain":["mail",4,.31,-13.], "guard":["mail",4,.30,-13.],
	"moments":["crew",10,.46,-11.]
}
static var _cache={}
var fx=[]
var voices=[]
var drawn=0
var _hidden=false

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED:
		_hidden=true
		silence()
	elif what==NOTIFICATION_APPLICATION_RESUMED:_hidden=false

func silence():
	for player in voices:
		if player.playing:player.stop()

func _resource(path):
	if not _cache.has(path):_cache[path]=load(path)
	return _cache[path]

func _sound(clip,q,db,limit,alert):
	var voice=null
	for i in mini(voices.size(),limit):
		if not voices[i].playing:
			voice=voices[i]
			break
	if not voice and voices.size()<limit:
		voice=AudioStreamPlayer3D.new()
		voice.unit_size=1.85
		voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		voice.max_distance=17.
		add_child(voice)
		voices.append(voice)
	if not voice:
		if not alert:return
		voice=voices[0]
		voice.stop()
	voice.stream=clip
	voice.global_position=q
	voice.max_db=db
	voice.volume_db=db
	voice.play()

func _tile(i):
	if i==fx.size():
		var node=Sprite3D.new()
		node.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible=false
		add_child(node)
		fx.append({"sprite":node,"age":1.,"span":.2,"col":0,"q":Vector3.ZERO,"rise":0.,"alert":false})
	return fx[i]

func _start(v,e,limit,hear):
	var cam=v.cam
	var j=v.sim
	var spec=BANK[e.bank]
	var path="res://sense_"+spec[0]+"/"+e.bank
	var q=e.q
	var width=spec[2]
	var alert=e.bank=="warn"
	var close_contact=spec[0]=="grip"
	var offset=.035
	if e.bank=="moments" and e.col in [6,7]:q.y+=.09 if e.col==6 else .18
	if spec[0]=="mail":
		var flight=v.post_art._flight if is_instance_valid(v.post_art) else null
		if j.dispatch!=null and j.dispatch.active_kind()==e.col+1 and not j.dispatch.cast.away():
			# A raised package follows its actual mesh. A stowed roll stays on the back.
			if flight and flight._kind==e.col+1 and flight._parcel.is_visible_in_tree():
				q=flight._parcel.to_global(Vector3(.11,.16,.06))
				if cam.global_position.distance_to(q)<.4:width*=.25
			else:q+=Vector3(.16,.12,.21).rotated(Vector3.UP,j.me.face)
		offset=width*.45
	elif close_contact:
		width=[.16,.14,.17,.19,.18,.18,.17][e.col]+(.03 if e.bank=="shear" else .0)
	elif e.bank=="moments":
		offset=.13 if e.col in [0,2,6,7,8,9] else .03
	var eye=cam.global_position-q
	var distance=eye.length()
	if distance>17. or distance<.055:return
	var blocked=distance>.72 and not Check.unobstructed(j.r,cam.global_position,q+eye.normalized()*.13)
	if hear:
		var clip=_resource(path+"_%02d.wav"%e.col)
		if clip:_sound(clip,q,spec[3]-(16. if blocked else 0.),limit,alert)
	if blocked or distance>(11. if limit==2 else 16.):return
	var slot=null
	for i in limit:
		var candidate=_tile(i)
		if not candidate.sprite.visible:
			slot=candidate
			break
		if not candidate.alert and (not slot or candidate.age>slot.age):slot=candidate
	if slot==null:return
	var s=slot.sprite
	s.texture=_resource(path+".png")
	s.hframes=spec[1]
	s.vframes=4
	s.pixel_size=minf(width,distance*.48)/128.
	slot.q=q+eye.normalized()*minf(distance*.10,offset)
	slot.col=e.col
	slot.age=0.
	slot.alert=alert
	slot.span=.20 if close_contact else (.31 if alert else .37)
	slot.rise=-.06 if e.bank=="shear" else (.012 if close_contact else .054)
	s.visible=true

func tick(v,dt):
	var app=v.get_parent()
	var j=v.sim
	var paused=_hidden or ("audio" in app and (app.audio.hidden or app.audio._paused(j)))
	var limit=2 if v.book.prefs.low else 4
	var hear=v.book.prefs.sound and not paused
	if not hear:silence()
	for i in voices.size():
		if i>=limit and voices[i].playing:voices[i].stop()
	for i in fx.size():
		var f=fx[i]
		f.age+=dt
		if paused or i>=limit or f.age>=f.span:f.sprite.visible=false
	for e in j.senses.pending:
		if not paused and j.clock-e.when<.30:_start(v,e,limit,hear)
	j.senses.pending.clear()
	drawn=0
	for f in fx:
		var s=f.sprite
		if not s.visible:continue
		var t=f.age/f.span
		s.global_position=f.q+Vector3.UP*(t*f.rise)
		s.frame=f.col+s.hframes*mini(3,int(t*4.))
		s.modulate.a=1.-smoothstep(.70,1.,t)
		drawn+=1
