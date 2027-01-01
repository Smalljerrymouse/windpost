extends Node3D
## Owned by Trail.pieces. Only the visible satchel is mounted to the
## puppet. Network state, reach tests and the inventory stay in Journey.
const Shape=preload("res://tide_post_mesh.gd")
const Arrival=preload("res://tide_arrival.gd")
const SHORE=Vector3(2.71,.844,-.51)
const DECK=Vector3(0,1.129,-7.9)
const TYPES=["gull","shell","float","meal"]
const SHELF=[Vector3(-.123,.314,.016),Vector3(.126,.309,.036),Vector3(-.151,-.05,.134),Vector3(.142,-.055,.154)]
const SIZES=[1.08,1.24,1.06,1.17]
static var _models={}

var _display:Node3D
var _bag:MeshInstance3D
var _harness:MeshInstance3D
var _gifts={}
var _steam:MeshInstance3D
var _waves:MeshInstance3D
var _carrier:Node3D
var _hand:Node3D
var _palm:MeshInstance3D
var _raised:MeshInstance3D
var _hand_waves:MeshInstance3D
var _preview=false
var _station=-1
var _rack=Transform3D.IDENTITY

static func _model(key:String) -> ArrayMesh:
	if _models.has(key):return _models[key]
	var m=Shape.new()
	match key:
		"pouch","worn","front":m.pouch(key!="pouch",key=="front")
		"far":m.distant()
		"harness":m.harness()
		"belt":
			# Low canvas sling under a collar or medal. The pouch changes
			# sides during rescue, the leather tabs stay on the courier.
			for side in [-1,1]:
				var line=[]
				for i in 13:
					var angle=lerpf(.56,PI,i/12.)
					line.append(Vector3(side*.344*sin(angle),-.101,.310*cos(angle)-.351))
				m._cord(line,.018,Shape.HARBOR)
			m.box(Vector3(0,-.101,-.669),Vector3(.048,.031,.012),Shape.GOLD)
			m.box(Vector3(0,-.101,-.682),Vector3(.031,.016,.004),Shape.ORANGE)
		"palm":m.palm()
		"gull","flap":m.gull(key=="flap")
		"shell":m.shell()
		"float":m.life_ring()
		"rope":m.spare_rope()
		"meal":m.meal()
		"steam":m.steam()
		"waves":m.sounding()
	_models[key]=preload("res://drift_craft.gd").new().toy(m,key)
	return _models[key]

func _prop(parent:Node3D,key:String)->MeshInstance3D:
	var node=MeshInstance3D.new()
	node.name=key
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh=_model(key)
	parent.add_child(node)
	return node

func _create(preview:bool):
	_display=Node3D.new()
	_display.name="DeckSamples" if preview else "DriftMail"
	add_child(_display)
	_preview=preview
	_gifts.clear()
	if not preview:
		_bag=_prop(_display,"pouch")
		_harness=_prop(_display,"harness")
	for key in TYPES:
		if not preview or key in ["gull","shell"]:
			_gifts[key]=_prop(_display,key)
	if not preview:_steam=_prop(_gifts.meal,"steam")
	_waves=_prop(_gifts.shell,"waves")

func _restore():
	if is_instance_valid(_carrier):_carrier.fit_pouch(0)
	_carrier=null

func _exit_tree():
	_restore()
	if is_instance_valid(_display) and _display.get_parent()!=self:
		_display.queue_free()

func _mount(parent:Node3D):
	if _display.get_parent()==parent:return
	_restore()
	_display.reparent(parent,false)


func _hide():
	_restore()
	if is_instance_valid(_display):
		_mount(self)
		_display.visible=false

func _animate_gull(gull,base:Vector3,t:float,remaining:float,held:bool=false):
	var lift=clampf(remaining*3.6,0.,1.)
	var beat=sin(t*18.)
	gull.mesh=_model("flap" if lift>0 and beat>-.28 else "gull")
	var hop=.007+.006*beat if held else .11+.023*beat
	gull.position=base+Vector3(0,lift*hop,0. if held else .036*lift)
	gull.rotation.y+=.185*sin(t*2.4)+.33*lift*sin(t*7.)
	gull.rotation.z=.053*sin(3.*t)+.17*lift*cos(t*11.)

func _animate_shell(shell,waves,t:float,remaining:float):
	waves.visible=remaining>0.
	if not waves.visible:return
	var octave=sin(t*12.)
	shell.position.y+=.025+.009*octave
	shell.rotation.z+=.17*octave
	waves.scale=Vector3.ONE*(1.12+.21*octave)

# The normal first-person camera hides its own courier. Briefly raise just
# the toy in use, clear of the crosshair, then recover the full view.
func _in_hand(view,flap:float,echo:float):
	if is_instance_valid(_hand):_hand.visible=false
	if maxf(flap,echo)<=0.:return
	var show_gull=flap>=echo
	if not is_instance_valid(_hand):
		_hand=Node3D.new()
		add_child(_hand)
		_palm=_prop(_hand,"palm")
		_raised=_prop(_hand,"gull")
		_hand_waves=_prop(_raised,"waves")
	_hand.visible=true
	var lift=clampf(maxf(flap,echo)*5.,0.,1.)
	var side=-1. if view.book.prefs.left else 1.
	# Mirror only the hand. The toy and its postmark keep their handedness.
	_palm.basis=Basis.from_scale(Vector3(side,1.,1.))
	var screen=get_viewport().get_visible_rect().size
	var depth=.455*clampf(screen.y/720.,1.,1.33)
	var p=Vector3(.124*side,-.41+.258*lift+.004*lift*sin(view.age*2.1+side*.32),-depth)
	_hand.transform=view.cam.global_transform*Transform3D(Basis.from_euler(Vector3(-.32,-.42*side,0.)).scaled(Vector3.ONE*.57),p)
	_raised.rotation=Vector3.ZERO
	_raised.position=Vector3.ZERO
	_hand_waves.visible=false
	if show_gull:_animate_gull(_raised,Vector3.ZERO,view.age,flap*.67,true)
	else:
		_raised.mesh=_model("shell")
		_raised.position=Vector3(.012,-.04,0.)
		_animate_shell(_raised,_hand_waves,view.age,echo)
		_hand_waves.scale*=.548

func _deck(t:float,flap:float,echo:float):
	_display.position=DECK
	var gull=_gifts.gull
	var shell=_gifts.shell
	gull.scale=Vector3.ONE*2.61
	gull.rotation=Vector3(-.06,.26,0.)
	_animate_gull(gull,Vector3(-.817,.258,0),t,flap)
	# Roll about the low foot / the end of the shell while they are
	# resting on the chart. Explicit jumps and echoes still lift them.
	gull.position.y+=.086*absf(sin(gull.rotation.z))
	shell.scale=Vector3.ONE*2.65
	shell.rotation=Vector3(-.23,-.3,.08*sin(t*2.2))
	shell.position=Vector3(.815,.219+.069*sin(shell.rotation.z),0)
	_animate_shell(shell,_waves,t,echo)

func _contents(j,pouch,worn:bool,t:float,flap:float,echo:float,near:bool):
	var mail=j.get("dispatch")
	var fetching=mail!=null and mail.cast.with_gull and mail.cast.state==mail.cast.RETURNING
	for i in TYPES.size():
		var key=TYPES[i]
		var node=_gifts[key]
		var slot=pouch.slots.find(key) if worn else i
		node.visible=near and slot>=0 and not (fetching and key=="gull")
		if not node.visible:continue
		var p=SHELF[i]
		var scale_=SIZES[i]
		if worn:
			p=Vector3((slot-(pouch.slots.size()-1)*.5)*.154,-.053,.156)
			scale_=[.762,.91,.78,.85][i]
		node.scale=Vector3.ONE*scale_
		node.position=p
		node.rotation=Vector3(-.11,p.x*.67,.055*sin(t*2.+i))
		match key:
			"gull":_animate_gull(node,p,t,flap)
			"shell":_animate_shell(node,_waves,t,echo)
			"float":node.mesh=_model("rope" if worn and pouch.reload_at>j.clock else "float")
			"meal":
				_steam.visible=not worn or pouch.filling>0
				_steam.position.y=.014+.014*sin(t*3.2)
				_steam.rotation.z=.087*cos(t*3.2)

func _nearest_rack(route,eye:Vector3)->Vector3:
	# There is one shared bag, not one for every rest stop. Show a single
	# model at the nearest station, wherever the camera is following a crew.
	var nearest=route.camps[0]
	var distance=eye.distance_squared_to(nearest.p)
	for t in route.camps:
		var d=eye.distance_squared_to(t.p)
		if d<distance:
			nearest=t
			distance=d
	if nearest.row!=_station:
		_station=nearest.row
		if route.shore() and _station==0:
			_rack=Transform3D(Basis(Vector3.UP,-.39).scaled(Vector3.ONE*1.38),SHORE+Vector3.UP*.282)
		else:
			# World._trek_gear has a single .42m parcel beside the postbox.
			var turn=Basis(Vector3.UP,Arrival.station_yaw(route,nearest))
			var point=nearest.p+turn*Vector3(2.68,.674,.47)
			_rack=Transform3D((turn*Basis(Vector3.UP,-.6)).scaled(Vector3.ONE*1.24),point)
	return _rack.origin

func hand_visible()->bool:
	return is_instance_valid(_hand) and _hand.visible

func lower_hand():
	if is_instance_valid(_hand):_hand.visible=false

func tick(view):
	lower_hand()
	var j=view.sim
	var pouch=j.get("pouch")
	var deck=view.aboard
	if not deck and (pouch==null or j.r.camps.is_empty()):
		_hide()
		return
	var owner_id=0 if deck or not pouch.live else pouch.owner(j)
	var worn=owner_id>0
	var avatar=view.avatars.get(owner_id) if worn else null
	if worn and not is_instance_valid(avatar):
		_hide()
		return
	if is_instance_valid(_display) and _preview!=deck:
		_restore()
		_display.queue_free()
		_display=null
	if not is_instance_valid(_display):_create(deck)
	var flap=0. if pouch==null else float(pouch.flap)
	var echo=0. if pouch==null else float(pouch.echo)
	var t=view.age
	var low=view.book.prefs.low
	var center=avatar.position if worn else (DECK if deck else _nearest_rack(j.r,view.cam.position))
	var dist=view.cam.position.distance_squared_to(center)
	_mount(avatar.chest if worn else self)
	if worn:
		_carrier=avatar
		avatar.fit_pouch(2 if j.rides.has(owner_id) else 1)
	_display.visible=dist<(2500. if worn else 784.) and (worn or dist>.29)
	if not _display.visible:return
	if deck:
		_deck(t,flap,echo)
		return
	var near=dist<(144. if low else 361.)
	# Layered outfits already carry shoulder ties. Avoid a second pair
	# crossing the collar, folded cape and strap on the same chest.
	_harness.visible=worn and near and avatar.gear_id not in [7,9,11]
	if _harness.visible:
		_harness.mesh=_model("belt" if avatar.gear_id in [2,4,8,10] else "harness")
	if worn:
		if owner_id==j.id and view.book.prefs.fp and not view.watcher and view.landfall<=0 and not j.me.lost and j.me.down<=0 and not j.me.did_finish and not j.me.carried_by:
			if j.me.ground>=0 and j.me.wall<0 and j.me.rope<0 and j.me.state not in ["climb","rope","slide","pulled","glide","fall","jump"]:
				var mail=j.get("dispatch")
				if mail==null or (not mail.cast.aiming and not mail.cast.with_gull and mail.cast.catch_left<=0. and mail.cast.release_left<=0.):
					_in_hand(view,flap,echo)
		# Glider spars open at shoulder level. A second courier occupies the
		# whole back during a rescue, so swing the pouch around to the front.
		var rescue=j.rides.has(owner_id)
		var glide=0. if rescue else avatar.unfold
		_display.rotation=Vector3(0,PI if rescue else 0,0)
		_display.position=Vector3(0,.28,-.348) if rescue else Vector3(0,.32-.098*glide,.351)
		_display.scale=Vector3.ONE*(.84 if rescue else 1.-.15*glide)
		_harness.transform=_display.transform.affine_inverse()*Transform3D(Basis.IDENTITY,Vector3(0,.32,.351))
		_bag.mesh=_model(("front" if rescue else "worn") if near else "far")
	else:
		_display.transform=_rack
		_bag.mesh=_model("pouch" if near else "far")
	_contents(j,pouch,worn,t,flap,echo,near)

# Pick the moving models in their rendered positions, including a hopping gull.
func screen_pick(cam:Camera3D,point:Vector2,deck:bool)->String:
	if not is_instance_valid(_display) or not _display.is_visible_in_tree() or deck!=_preview:return ""
	if not deck:
		var loc=_display.global_position
		if not cam.is_position_behind(loc) and cam.unproject_position(loc).distance_to(point)<56.:return "kit"
		# Up close, the cap and shell extend well past the centre target.
		# Test the visible models in their own moving local coordinates.
		var eye=cam.project_ray_origin(point)
		var end=eye+cam.project_ray_normal(point)*cam.far
		for prop in [_bag,_gifts.gull,_gifts.shell,_gifts.float,_gifts.meal]:
			if not prop.is_visible_in_tree():continue
			if prop.get_aabb().intersects_segment(prop.to_local(eye),prop.to_local(end))!=null:return "kit"
		return ""
	var best=INF
	var target=""
	for key in ["gull","shell"]:
		var gift=_gifts[key]
		if not gift.is_visible_in_tree():continue
		var loc=gift.to_global(gift.get_aabb().get_center())
		if cam.is_position_behind(loc):continue
		var pos=cam.unproject_position(loc)
		var radius=pos.distance_to(cam.unproject_position(loc+cam.global_basis.x*.34))
		var d=point.distance_to(pos)
		if d<=maxf(radius,27.) and d<best:
			best=d
			target="pact|chirp" if key=="gull" else "pact|low"
	return target
