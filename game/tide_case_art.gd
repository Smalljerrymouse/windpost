extends Node3D
## A two-sided postal case. One draw at range. Only the selected lid moves.
## Local Y=0 is the ground, +Z is the approach, -X is the named parcel.
const Art=preload("res://courier_mesh.gd")
const Parcel=preload("res://parcels.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const NAVY=Color("143954")
const DARK=Color("182937")
const ORANGE=Color("fd7524")
const RUSSET=Color("c84d22")
const TEAL=Color("08968c")
const PINE=Color("086360")
const MINT=Color("6cf7df")
const PAPER=Color("fff6db")
const WAX=Color("e23246")
const GOLD=Color("ffbf46")
const RIM=Color("fac86f")
const BRASS=Color("a55f32")
const CREAM=Color("ffe6a1")
const BAY=.292
const HINGE=Vector3(0,.492,-.333)
const TAG=Vector3(-.253,.651,0)
const TAG_ANGLE=.135
const DURATION=.84
const NEAR_RANGE=17.
const BOUNDS=AABB(Vector3(-.62,0,-.38),Vector3(1.24,.81,.76))
static var _cache={}
static var _atlas:Texture2D
var _rack:Node3D
var _body:MeshInstance3D
var _far:MeshInstance3D
var _lid:MeshInstance3D
var _sparks:MeshInstance3D
var _ticket:Sprite3D
var _prize:Node3D
var _prize_turn=PI
var _prize_scale=1.
var _side=0
var _elapsed=-1.

func _init():
	set_process(false)

# Sections run from the foot up and over the mouth, then down the lining.
# Each is (half width, height, half depth, corner radius). The same tooling
# cuts the thin raised fittings by working in the plane of a side wall.
static func _form(m,p:Vector3,profiles:Array,colors:Array,basis:=Basis.IDENTITY,round_edges:=false,base:=false,cap:=true):
	var last=PackedVector3Array()
	for j in profiles.size():
		var r:Vector4=profiles[j]
		var ring=PackedVector3Array()
		for sign_z in [-1.,1.]:
			for k in [1.,-1.]:
				var sign_x=sign_z*k
				var corner=Vector3(r.x*sign_x,r.y,r.z*sign_z)
				var a=X*sign_x*r.w
				var b=Z*sign_z*r.w
				ring.append(p+basis*(corner-(b if k>0 else a)))
				if round_edges:ring.append(p+basis*(corner-(a+b)*.293))
				ring.append(p+basis*(corner-(a if k>0 else b)))
		var end=j==profiles.size()-1
		var center=p+basis.y*r.y
		for i in ring.size():
			var nxt=(i+1)%ring.size()
			if j>0:m.quad(last[i],last[nxt],ring[nxt],ring[i],colors[j-1])
			if j==0 and base:m.tri(center,ring[nxt],ring[i],colors[0])
			if end and cap:m.tri(center,ring[i],ring[nxt],colors[-1])
		last=ring

# A flush domed rivet with a single specular facet. Also used for the eyelet.
static func _stud(m,p:Vector3,out:Vector3,r:float,c:Color):
	var u=out.cross(Y if absf(out.y)<.9 else Z)*r
	var v=out.cross(u)
	var prev=p+u
	for i in range(1,9):
		var a=TAU*i/8.
		var q=p+u*cos(a)+v*sin(a)
		m.tri(prev,p+out*r*.36,q,c.lightened(.34) if i==3 else c)
		prev=q

# Four points of a compass pressed into a slightly uneven lip of sealing wax.
static func _seal(m,p:Vector3,out:Vector3,r:float):
	var v=Y if out!=Y else -Z
	var u=v.cross(out)
	var last=p+u*r
	var prev=p+u*r*.78+out*r*.21
	var center=p+out*r*.16
	for i in range(1,17):
		var a=TAU*i/16.
		var d=u*cos(a)+v*sin(a)
		var rim=p+d*r*(.94 if i%2 else 1.)
		var inner=p+d*r*.78+out*r*.21
		m.quad(last,prev,inner,rim,WAX if i%2 else Color("ff4b51"))
		m.tri(prev,center,inner,Color("b32342"))
		last=rim
		prev=inner
	var q=center+out*r*.073
	for i in 4:
		var tip=[v,u,-v,-u][i]*r
		var corner=out.cross(tip)
		var peak=q+tip*(.72 if i%2==0 else .58)
		var pivot=q+out*r*.085
		m.tri(peak,q+(tip+corner)*.19,pivot,CREAM)
		m.tri(peak,pivot,q+(tip-corner)*.19,GOLD)

static func _stamp(m,p:Vector3,side:int,out:Vector3):
	var u=Y.cross(out)
	if side<0:
		# Folded edges stand proud of the leather letter pocket.
		_form(m,p,[Vector4(.169,0,.107,.028),Vector4(.157,.016,.096,.02)],
			[NAVY,Color("edc077")],Basis(u,out,-Y))
		var a=p+out*.018
		var b=a-Y*.023+out*.007
		var ink=out*.002
		for s in [-1,1]:
			var w=u*s
			m.tri(a+w*.152+Y*.079,a+w*.152-Y*.08,b,CREAM)
			m.quad(a+w*.153+Y*.078+ink,a+w*.153+Y*.051+ink,b-Y*.018+ink,b+ink,NAVY)
		m.tri(a-u*.148-Y*.086,a+u*.148-Y*.086,b-Y*.022,PAPER)
		m.tri(a-u*.151+Y*.081,a+u*.151+Y*.081,b+out*.002,PAPER)
		_stud(m,b+out*.004,out,.038,WAX)
	else:
		var ribbon=p+out*.003
		for s in [-1,1]:
			var edge=ribbon+u*.083*s-Y*.143
			var notch=edge+Y*.025
			m.quad(ribbon,ribbon+u*.066*s,edge+u*.034*s,notch,CREAM)
			m.tri(ribbon,notch,edge-u*.034*s,GOLD)
		_seal(m,ribbon+out*.002,out,.125)

# An arched, brass-edged leather strap continues over the crown of each lid.
static func _strap(m,p:Vector3):
	var path=[Vector3(0,.002,.326),Vector3(0,.065,.326),Vector3(0,.119,.295),
		Vector3(0,.155,.234),Vector3(0,.155,-.234),Vector3(0,.119,-.295),
		Vector3(0,.065,-.326),Vector3(0,.002,-.326)]
	var w=X*.032
	var na=Z*.004
	for i in range(1,path.size()):
		var a=p+path[i-1]
		var b=p+path[i]
		var nb=X.cross(path[mini(i+1,path.size()-1)]-path[i-1]).normalized()*.004
		m.quad(a-w,b-w,b+w,a+w,RIM if i!=4 else GOLD)
		m.quad(a-w*.59+na,b-w*.59+nb,b+w*.59+nb,a+w*.59+na,BRASS)
		for edge in [w,-w]:
			m.quad(a+edge,b+edge,b+edge-nb*4.,a+edge-na*4.,BRASS)
		na=nb
	for z in [-.189,.189]:_stud(m,p+Y*.16+Z*z,Y,.019,CREAM)

static func _cover(m,side:int,origin:Vector3,raised:=false):
	var p=origin+X*BAY*side
	var c=TEAL if side>0 else ORANGE
	var trim=PINE if side>0 else RUSSET
	_form(m,p,[Vector4(.259,0,.322,.066),Vector4(.259,.058,.322,.066),
		Vector4(.249,.11,.291,.065),Vector4(.222,.144,.231,.058)],
		[trim,c,c.lightened(.16),c.lightened(.08)],Basis.IDENTITY,true)
	_strap(m,p+X*.168*side)
	if side<0:
		# A punched luggage label, threaded to the outer strap.
		var mat=Basis(Y,TAG_ANGLE)
		var q=origin+TAG-Y*HINGE.y
		_form(m,q,[Vector4(.133,-.015,.17,.042),Vector4(.13,-.006,.166,.04)],
			[BRASS,PAPER],mat)
		var eye=q-mat.z*.136-Y*.005
		_stud(m,eye,Y,.02,BRASS)
		m.tube(eye+Y*.006,p-X*.168+Y*.168-Z*.189,.0065,CREAM,5)
	else:
		var q=p-X*.026+Y*.145
		var d=Vector3(.044,0,.23)
		var w=Vector3(.037,0,-.007)
		m.quad(q-d-w,q-d+w,q+d+w,q+d-w,PAPER)
		_seal(m,q+Y*.002,Y,.115)
	if raised:
		# The closed lid occludes its back. Add the recessed leather panel and
		# stitched gull only on the moving part, with the hinge at the far edge.
		_form(m,p,[Vector4(.259,0,.322,.066),Vector4(.227,0,.283,.055),
			Vector4(.213,-.018,.265,.053),Vector4(.187,-.02,.24,.05)],
			[trim,RIM,NAVY,Color("25526a")],Basis(X,-Y,-Z),true)
		var center=p+Y*.019
		for s in [-1,1]:
			var shoulder=center+X*.074*s+Z*.047
			var tip=center+X*.152*s+Z*.021
			m.quad(center-Z*.044,center+Z*.011,shoulder,shoulder-Z*.022,PAPER)
			m.tri(shoulder,tip,shoulder-Z*.022,PAPER)

static func _fittings(m,side:int):
	var p=X*BAY*side
	for out in [Z,-Z]:
		_stamp(m,X*.258*side+Y*.294+out*.311,side,out)
		var strap=p+X*.168*side+out*.319
		var w=X*.032
		var a=strap+Y*.119
		var b=strap+Y*.488
		m.quad(a-w,b-w,b+w,a+w,RIM)
		var n=out*.003
		m.quad(a-w*.59+n,b-w*.59+n,b+w*.59+n,a+w*.59+n,BRASS)
		_stud(m,strap+Y*.161+out*.005,out,.015,CREAM)
	# The narrow hasp ends at the parting line. The knuckle turns on the back.
	var hasp=p+X*.168*side+Y*.432+Z*.321
	_form(m,hasp,[Vector4(.047,0,.059,.014),Vector4(.039,.017,.05,.016)],
		[BRASS,RIM],Basis(X,Z,-Y))
	_stud(m,hasp+Z*.019,Z,.022,NAVY)
	var pivot=HINGE+p
	m.tube(pivot-X*.151,pivot+X*.151,.022,NAVY,7)
	for s in [-1,1]:m.tube(pivot+X*.071*s,pivot+X*.145*s,.028,RIM,7)
	# Recessed handholds on the ends with real space behind the hanging grips.
	var out=X*side
	var well=X*.543*side+Y*.302
	_form(m,well,[Vector4(.174,0,.099,.046),Vector4(.163,.012,.085,.042),
		Vector4(.145,.008,.069,.039)],[RIM,NAVY,DARK],Basis(-Z*side,out,-Y))
	var bar=well+out*.052-Y*.023
	m.tube(bar-Z*.105,bar+Z*.105,.023,BRASS,6)
	for s in [-1,1]:
		var pin=well+Z*.104*s+Y*.044
		m.tube(pin,bar+Z*.104*s,.015,GOLD,5)
		_stud(m,pin+out*.016,out,.022,CREAM)

static func _case(m,open_side:int):
	_form(m,O,[Vector4(.497,0,.272,.062),Vector4(.558,.045,.324,.092),
		Vector4(.558,.105,.324,.092),Vector4(.551,.125,.318,.085),
		Vector4(.545,.138,.31,.085)],[DARK,NAVY,GOLD,BRASS],Basis.IDENTITY,true,true)
	for side in [-1,1]:
		var p=X*BAY*side
		var c=TEAL if side>0 else ORANGE
		var trim=PINE if side>0 else RUSSET
		var rings=[Vector4(.245,.124,.303,.062),Vector4(.252,.179,.311,.065),
			Vector4(.252,.448,.311,.065),Vector4(.256,.463,.317,.065),
			Vector4(.256,.48,.317,.065),Vector4(.251,.492,.312,.065)]
		var shades=[trim,c,c.lightened(.14),trim,DARK]
		if side==open_side:
			# Roll the lip over the cut edge and down to a padded, shadowed floor.
			rings.append_array([Vector4(.219,.492,.279,.057),Vector4(.204,.47,.264,.055),
				Vector4(.193,.261,.248,.056),Vector4(.169,.222,.223,.051)])
			shades.append_array([RIM,NAVY,Color("21445a"),DARK,Color("325568")])
		else:_cover(m,side,Y*HINGE.y)
		_form(m,p,rings,shades,Basis.IDENTITY,true,false,side==open_side)
		_fittings(m,side)
	# One central spine between the two independently opening shells.
	_form(m,O,[Vector4(.046,.124,.323,.019),Vector4(.04,.39,.323,.019),
		Vector4(.029,.563,.297,.015),Vector4(.029,.582,.22,.015)],
		[NAVY,DARK,NAVY])
	for s in [-1,1]:
		_stud(m,Z*.325*s+Y*.363,Z*s,.028,GOLD)
		var a=Z*.181*s+Y*.566
		var b=Z*.161*s+Y*.686
		var c=Z*.107*s+Y*.731
		m.tube(a,b,.023,NAVY,6)
		m.tube(b,c,.023,BRASS,6)
		m.tube(c,c-Z*.029*s,.034,GOLD,7)
	m.tube(Y*.731-Z*.089,Y*.731+Z*.089,.036,NAVY,8)

static func _far_case(m):
	_form(m,O,[Vector4(.546,0,.313,.076),Vector4(.546,.125,.313,.076)],
		[NAVY],Basis.IDENTITY,false,true)
	for side in [-1,1]:
		var p=X*side*.286
		var c=TEAL if side>0 else ORANGE
		_form(m,p,[Vector4(.267,.12,.32,.065),Vector4(.267,.563,.32,.065),
			Vector4(.216,.638,.239,.045)],[c,c.lightened(.12)])
		for face in [-1,1]:
			var a=p+Y*.292+Z*.324*face
			m.quad(a-X*.128-Y*.087,a-X*.128+Y*.087,a+X*.128+Y*.087,a+X*.128-Y*.087,WAX if side>0 else PAPER)
		var q=p+Y*.64
		m.quad(q-X*.106-Z*.101,q+X*.106-Z*.101,q+X*.106+Z*.101,q-X*.106+Z*.101,WAX if side>0 else PAPER)
	m.tube(Y*.705-Z*.142,Y*.705+Z*.142,.046,NAVY,6)

static func _confetti(m,side:int):
	for i in 9:
		var a=TAU*i/9.
		var radial=X*cos(a)+Z*sin(a)
		var p=radial*(.22+.076*(i%3))+Y*(.146*(i%4))
		var heading=Y.rotated(radial,a*.18)
		var right=radial*.042
		var tint=RIM if i%2 else (MINT if side>0 else PAPER)
		m.quad(p-right,p+heading*.083,p+right,p-heading*.07,tint)

static func _mesh(key:String,side:=0)->ArrayMesh:
	var id=key+str(side)
	if _cache.has(id):return _cache[id]
	var m=Art.new()
	if key=="far":_far_case(m)
	elif key=="cover":_cover(m,side,-Z*HINGE.z,true)
	elif key=="confetti":_confetti(m,side)
	else:_case(m,side)
	_cache[id]=preload("res://drift_craft.gd").new().trunk(m,key,side)
	return _cache[id]

func _piece(key:String,side:=0)->MeshInstance3D:
	var m=MeshInstance3D.new()
	m.mesh=_mesh(key,side)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rack.add_child(m)
	return m

func build(item:int):
	if is_instance_valid(_rack):_rack.free()
	if is_instance_valid(_prize):_prize.free()
	_prize=null
	_lid=null
	_sparks=null
	_elapsed=-1.
	set_process(false)
	_rack=Node3D.new()
	add_child(_rack)
	_body=_piece("body")
	_far=_piece("far")
	_body.custom_aabb=BOUNDS
	_far.custom_aabb=BOUNDS
	_body.visibility_range_end=NEAR_RANGE
	_far.visibility_range_begin=NEAR_RANGE
	_ticket=null
	if item<1 or item>64:return
	if not _atlas and ResourceLoader.exists("res://loot.png"):_atlas=load("res://loot.png")
	if not _atlas or _atlas.get_width()!=512 or _atlas.get_height()<(1+(item-1)/4)*128:return
	_ticket=Sprite3D.new()
	_ticket.texture=_atlas
	_ticket.region_enabled=true
	_ticket.region_rect=Rect2(((item-1)%4)*128,((item-1)/4)*128,128,128)
	_ticket.pixel_size=.002
	_ticket.position=TAG
	_ticket.rotation=Vector3(-PI*.5,TAG_ANGLE,0.)
	_ticket.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	_ticket.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ticket.visibility_range_end=14.
	_rack.add_child(_ticket)

func reveal(hidden:bool,item:int=0):
	if _elapsed>=0. or not is_instance_valid(_rack):return
	_side=1 if hidden else -1
	_elapsed=0.
	set_process(true)
	var camera=get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera:
		# A distant teammate's pickup keeps the single-draw proxy until it retires.
		if camera.global_position.distance_squared_to(to_global(BOUNDS.get_center()))>NEAR_RANGE*NEAR_RANGE:return
		var view=to_local(camera.global_position)
		_prize_turn=PI+atan2(view.x,view.z)
	_far.visible=false
	_body.mesh=_mesh("body",_side)
	_body.visibility_range_end=0.
	_lid=_piece("cover",_side)
	_lid.position=HINGE
	if _ticket and not hidden:
		_ticket.reparent(_lid,false)
		_ticket.position-=HINGE
	if item>=1 and item<=64:
		# Reuse the real pickup, including its roll, cached mesh and material.
		# Keep the reward outside the rack so it can linger as the case leaves.
		var parcel=Parcel.new()
		parcel.build(item)
		if parcel.distant:parcel.distant.visible=false
		parcel.model.visibility_range_end=0.
		var extent=parcel.model.mesh.get_aabb().size
		_prize_scale=.56/extent[extent.max_axis_index()]
		_prize=parcel
		_prize.visible=false
		add_child(_prize)
	_sparks=_piece("confetti",_side)
	_sparks.visible=false
	_sparks.position.x=_side*BAY

func _process(dt:float):
	_elapsed+=dt
	var t=clampf(_elapsed/DURATION,0.,1.)
	# Tension, hinge travel, one rebound against the stop, then rest.
	var release=smoothstep(.038,.36,t)
	var settle=smoothstep(.36,.465,t)-.28*smoothstep(.465,.548,t)+.07*smoothstep(.548,.62,t)
	if _lid:_lid.rotation.x=-1.97*release+.146*settle
	if _prize:
		var lift=smoothstep(.172,.53,t)
		var clear=smoothstep(.275,.527,t)
		var linger=smoothstep(.53,.85,t)
		_prize.visible=t>.155 and t<.996
		_prize.position=Vector3(_side*(BAY+.14*clear),.337+.828*lift-.08*linger,.063*clear)
		_prize.rotation.y=_prize_turn+_side*(-.82+.62*lift+.52*linger)
		_prize.scale=Vector3.ONE*_prize_scale*(.19+.81*clear)*maxf(.001,1.-smoothstep(.832,.996,t))
	if _sparks:
		_sparks.visible=t>.294 and t<.91
		_sparks.position.y=.57+.39*sin((t-.294)*4.15)
		_sparks.scale=Vector3.ONE*maxf(.001,smoothstep(.294,.51,t)*(1.-smoothstep(.62,.91,t)))
		_sparks.rotation.y=t*1.45
	var press=.022*sin(PI*minf(1.,t/.128))
	_rack.scale=Vector3(1.,1.-press,1.)*maxf(.001,1.-smoothstep(.704,.994,t))
	if t>=1.:
		set_process(false)
		queue_free()
