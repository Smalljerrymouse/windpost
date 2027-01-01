extends RefCounted
## One piton, one length of webbing and one stirrup. A convex lip can use
## extra instances of the same tape mesh. The climbing solver owns the pose.
const MeshKit=preload("res://alpine_mesh.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const NAVY=Color("15374c")
const OCEAN=Color("08779a")
const SURF=Color("30c7d4")
const ORANGE=Color("ff7924")
const GOLD=Color("ffc353")
const BRASS=Color("bd622c")
const LINEN=Color("fff3cf")
const EYE=Vector3(.138,.076,.056)
const CLIP=EYE-U*.081
const FORK=Vector3(0.,.286,0.)
var _root:Node3D
var _pin:MeshInstance3D
var _tape:MeshInstance3D
var _loop:MeshInstance3D
var _spans:Array[MeshInstance3D]=[]
var _bends:Array[Vector2]=[]
var _last_foot=Vector3.INF
var _last_pin=Vector3.INF
var _stand=0.
var _heel=Vector3.ZERO
var _settled=false

func clear():
	if _spans.is_empty():return
	if is_instance_valid(_root):
		_root.hide()
		_root.queue_free()
	_root=null
	_spans.clear()
	_bends.clear()
	_last_foot=Vector3.INF
	_settled=false

func _make(parent:Node3D):
	_root=Node3D.new()
	_root.name="MailStirrup"
	_root.top_level=true
	parent.add_child(_root)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var m=MeshKit.new()
	# Local +X points towards the sternum on either hand. The steel shank
	# enters the support point, the eye extends clear of the planted fingers.
	m.pole(-Z*.132,Z*.028,.009,.023,NAVY,8)
	m.pole(Z*.004,Z*.017,.035,.033,BRASS,10)
	m.pole(Z*.015,EYE-Z*.014,.019,.022,NAVY,7)
	m.pole(Z*.027,EYE-Z*.004,.010,.012,OCEAN,7)
	# A brass D-ring and blue screw gate, with the tape over the bottom bar.
	var ring=[Vector3(-.019,-.009,0.),Vector3(-.039,-.036,0.),Vector3(-.039,-.068,0.),
		Vector3(-.027,-.081,0.),Vector3(.027,-.081,0.),Vector3(.039,-.068,0.),
		Vector3(.039,-.036,0.),Vector3(.019,-.009,0.)]
	for i in range(1,ring.size()):
		var a=EYE+ring[i-1]
		var b=EYE+ring[i]
		var lap=(b-a).normalized()*.002
		m.pole(a-lap,b+lap,.009,.009,GOLD,7,false)
	m.pole(EYE+ring[5],EYE+ring[6],.012,.012,SURF,8)
	m.pole(EYE+ring[5]+U*.003,EYE+ring[5]+U*.008,.0125,.0125,OCEAN,8)
	m.pole(EYE-Z*.024,EYE+Z*.009,.037,.039,NAVY,10)
	m.pole(EYE+Z*.009,EYE+Z*.016,.037,.032,GOLD,10)
	m.pole(EYE+Z*.016,EYE+Z*.019,.029,.028,OCEAN,10)
	# Sealed letter inset in the enamel head.
	var seal=EYE+Z*.020
	var l=seal-X*.020+U*.013
	var r=seal+X*.020+U*.013
	var point=seal-U*.005
	m.quad(l,r,r-U*.026,l-U*.026,LINEN)
	m.tri(l+Z*.0006,r+Z*.0006,point+Z*.0006,GOLD)
	for corner in [l,r]:m.pole(corner+Z*.001,point+Z*.001,.0014,.0014,BRASS,4,false)
	m.pole(point+Z*.001,point+Z*.003,.0048,.0048,Color("e94324"),7)
	# Inset silver screw head, ridged gate and a milled rim.
	var steel=Color("b9d3e4")
	for i in 16:
		var d=X.rotated(Z,TAU*i/16.)
		var q=EYE+d*.033+Z*.014
		m.pole(q,q+Z*.003,.0019,.0014,steel,5)
		if i%4==0:
			var t=EYE+d*.026+Z*.019
			m.pole(t,t+Z*.002,.0028,.0022,LINEN,6)
	for i in 3:
		var q=EYE+ring[5]+U*(.012+i*.006)
		m.pole(q,q+U*.003,.0125,.0125,steel,8,false)
	_pin=m.emit(_root,mat,"LetterPin")

	m=MeshKit.new()
	# A unit length in -Y lets us pay out the woven tape without rebuilding it.
	m.box(-U*.5,Vector3(.042,1.,.009),BRASS)
	m.box(-U*.5+Z*.002,Vector3(.036,1.,.008),ORANGE)
	for i in [-1,1]:
		m.box(-U*.5+X*(.014*i)+Z*.006,Vector3(.003,1.,.001),GOLD)
	for offset in [0.,.86]:
		var cuff=-U*(offset+.07)
		m.box(cuff,Vector3(.044,.14,.016),OCEAN)
		for stripe in [.032,-.032]:
			var mid=cuff+U*stripe+Z*.0085
			for side in [-1,1]:
				var tip=mid+X*(.020*side)+U*.021
				m.quad(mid,tip,tip-U*.016,mid-U*.016,LINEN)
		m.box(cuff+U*.060,Vector3(.045,.017,.017),SURF)
	for i in 14:
		for s in [-1,1]:
			var p=Vector3(.014*s,-.18-i*.049,.007)
			m.box(p,Vector3(.0027,.028,.001),LINEN)
	_tape=m.emit(_root,mat,"MailWebbing")
	_spans.append(_tape)

	m=MeshKit.new()
	# A broad non-slip tread sits below the webbed foot. The two sides
	# diverge to leave room for the ankle.
	for side in [-1,1]:
		var x=X*side
		var path=[FORK,FORK-U*.040+x*.023,U*.11+x*.095,U*.036+x*.106,x*.088]
		for i in range(1,path.size()):
			var a:Vector3=path[i-1]
			var b:Vector3=path[i]
			var lap=(b-a).normalized()*.004
			m.pole(a-lap,b+lap,.013,.013,ORANGE,7,false)
			if i==2:
				m.pole(a.lerp(b,.16),a.lerp(b,.34),.014,.0145,LINEN,7)
		m.box(x*.086,Vector3(.025,.027,.084),GOLD)
	m.box(Vector3.ZERO,Vector3(.167,.021,.094),NAVY)
	m.box(U*.009,Vector3(.16,.01,.084),OCEAN)
	for i in range(-3,4):
		m.box(X*(i*.021)+U*.014,Vector3(.008,.004,.073),SURF)
	m.pole(FORK-U*.046,FORK+U*.008,.033,.028,NAVY,8)
	m.pole(FORK-U*.035,FORK-U*.016,.034,.033,GOLD,8)
	for s in [-1,1]:
		var stud=X*.086*s+Z*.042
		m.pole(stud,stud+Z*.002,.009,.008,steel,8)
		m.pole(stud+Z*.002,stud+Z*.003,.005,.005,OCEAN,6)
		var lock=FORK+X*.022*s-U*.031
		m.pole(lock,lock+U*.009,.016,.014,steel,8)
	_loop=m.emit(_root,mat,"Stirrup")

func _frame(out:Vector3,index:int)->Basis:
	var up=U.slide(out).normalized()
	if up.is_zero_approx():up=Vector3.FORWARD
	var inward=up.cross(out)*(1. if index==0 else -1.)
	return Basis(inward,up,out)

func _clearance(r,point:Vector3,direction:Vector3,limit:float=.068)->float:
	var face:Vector3=r.normal_at(point.x,point.z)
	var gap=(point.y-r.height_at(point.x,point.z))*face.y
	return clampf((.012-gap)/maxf(.25,face.dot(direction)),0.,limit)

# The height field is linear inside each triangle. Only its X, Z and X-Z
# boundaries can deflect a taut strap. Keep the upper convex chain of the
# profile, expressed as (fraction paid out, extra vertical clearance).
func _trace(r,pad:Vector3,shoe:Basis):
	_bends.clear()
	_stand=0.
	_heel=Vector3.ZERO
	_pin.basis=Basis.IDENTITY
	if r==null:return
	# At a re-entrant corner the shoulder side may be solid rock. Swivel the
	# bracket around the same shank before extending it any further out.
	for twist in [0.,1.18,-1.18,PI]:
		var turn=Basis(Z,twist)
		var reach=_clearance(r,_root.to_global(turn*CLIP),_root.global_basis.z)
		reach=maxf(reach,_clearance(r,_root.to_global(turn*EYE),_root.global_basis.z))
		if twist==0. or reach<_stand:
			_stand=reach
			_pin.basis=turn
		if _stand<.045:break
	# Slide the tread across the sole, never lift the shoe off its support.
	var at=_root.to_global(pad)
	var frame=_root.global_basis
	var slide:Vector3=r.normal_at(at.x,at.z).slide(frame*shoe.y).normalized()
	_heel=frame.transposed()*slide*_clearance(r,at,slide,.16)
	var a=_root.to_global(_pin.basis*CLIP+Z*_stand)
	var b=_root.to_global(pad+_heel+shoe*FORK)
	var bounds=Vector3(r.X0,0.,r.Z0)
	var cuts:Array[float]=[]
	for axis in [X,Z,X-Z]:
		var x:float=(a-bounds).dot(axis)/r.CELL
		var y:float=(b-bounds).dot(axis)/r.CELL
		for edge in range(floori(minf(x,y))+1,ceili(maxf(x,y))):
			var f=inverse_lerp(x,y,float(edge))
			if f>.001 and f<.999:cuts.append(f)
	cuts.sort()
	_bends.append(Vector2.ZERO)
	for f in cuts:
		var p=a.lerp(b,f)
		var lift:float=r.height_at(p.x,p.z)+.04-p.y
		if lift>0.:_support(Vector2(f,lift))
	_support(Vector2.RIGHT)
	_bends.pop_back()
	_bends.pop_front()

func _support(v:Vector2):
	while _bends.size()>1 and (_bends[-1]-_bends[-2]).cross(v-_bends[-1])>=0.:
		_bends.pop_back()
	_bends.append(v)

func _span(i:int,start:Vector3,finish:Vector3):
	if i==_spans.size():
		var extra=MeshInstance3D.new()
		extra.mesh=_tape.mesh
		extra.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(extra)
		_spans.append(extra)
	var along=start-finish
	var strip=_spans[i]
	strip.visible=along.length_squared()>.000001
	if strip.visible:
		var width=X.slide(along.normalized()).normalized()
		if width.is_zero_approx():width=Z
		strip.transform=Transform3D(Basis(width,along,width.cross(along).normalized()),start)

func update(parent:Node3D,anchor:Vector3,normal:Vector3,foot:Vector3,progress:float,loaded:bool,index:int=1,foot_normal:Vector3=Vector3.ZERO,terrain=null):
	if not is_instance_valid(parent) or not anchor.is_finite() or not foot.is_finite() or not normal.is_finite() or normal.is_zero_approx():
		clear()
		return
	if not is_instance_valid(_root) or _root.get_parent()!=parent:
		clear()
		_make(parent)
	var out=normal.normalized()
	var frame=_frame(out,index)
	_root.global_transform=Transform3D(frame,anchor)
	# courier_climb.toe() is the web tip. Support the middle of the splayed
	# foot, following its own triangle across a seam in the rock.
	var shoe=Basis.IDENTITY
	if foot_normal.is_finite() and not foot_normal.is_zero_approx():
		shoe=frame.transposed()*_frame(foot_normal.normalized(),index)
	var pad=_root.to_local(foot)+shoe*Vector3(.062,-.035,.120)
	var top=_root.to_global(CLIP)
	var bottom=_root.to_global(pad+shoe*FORK)
	if _last_foot.distance_squared_to(bottom)>.000004 or _last_pin.distance_squared_to(top)>.000004:
		_trace(terrain,pad,shoe)
		_last_foot=bottom
		_last_pin=top
	elif loaded and _settled:
		# The simulation counts down while resting. Leave taut hardware alone.
		return
	_settled=loaded
	pad+=_heel
	var t=1. if loaded else clampf(progress,0.,1.)
	var drive=smoothstep(.06,.47,t)
	_pin.position=Z*lerpf(.087,_stand,drive)
	var start=_pin.transform*CLIP
	_loop.visible=t>.31
	if not _loop.visible:
		for span in _spans:span.visible=false
		return
	var drop=smoothstep(.31,.99,t)
	var unfold=lerpf(.15,1.,smoothstep(.31,.68,t))
	_loop.basis=shoe.scaled_local(Vector3(unfold,unfold,1.))
	var knot=_loop.basis*FORK
	var end=pad+shoe*FORK
	var finish=start.lerp(end,drop)-U*(.011*(1.-drop))
	if not loaded:finish+=Z*lerpf(.036,.013,drop)-U*(drop*.011)
	var prev=start
	var count=0
	if not _bends.is_empty():
		var vertical=frame.transposed()*U
		var last=Vector2.ZERO
		var next=Vector2.RIGHT
		for bend in _bends:
			if bend.x>=drop:
				next=bend
				break
			var q=start.lerp(end,bend.x)+vertical*bend.y
			_span(count,prev,q)
			prev=q
			last=bend
			count+=1
		finish+=vertical*remap(drop,last.x,next.x,last.y,next.y)
	_loop.position=finish-knot
	_span(count,prev,finish)
	for i in range(count+1,_spans.size()):_spans[i].visible=false
