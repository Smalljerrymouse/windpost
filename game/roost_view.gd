extends RefCounted
## A branch is carried on the moving rig. The ring stays on the ground,
## independently of the body or its current render quality.
const Maker=preload("res://wicker_home.gd")
const U=Vector3.UP
const H=Vector3(1,0,1)
const BEAK=[
	Vector3(0,.003,.151),Vector3(0,-.042,.195),Vector3(-.078,-.035,.204),
	Vector3(-.039,-.058,.205),Vector3(0,-.037,.141),Vector3(-.056,-.007,.158),
	Vector3(0,-.091,.264),Vector3(0,-.039,.218),Vector3(-.068,-.072,.187),
	Vector3(0,-.102,.249),Vector3(-.043,-.071,.177)]
# Animals with full paws catch one end in the corner of their mouth.
# Swing the free end clear instead of dragging it through the offering.
const SIDE=[false,false,true,true,false,true,false,false,true,false,true]
var _art=Maker.new()
var _cache={}

func _node(a,name_:String):
	var node=MeshInstance3D.new()
	node.name=name_
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.grove.add_child(node)
	return node

func _mesh(z:int,k:int):
	var key=z*5+k
	if not _cache.has(key):
		if k==4:_cache[key]=preload("res://windletter_art.gd").new().ribbon(z)
		else:_cache[key]=_art.twig(z) if k==3 else _art.nest(z,k)
	return _cache[key]

func show_patch(a,z:int,eye:Vector3,t:float,quality:int):
	var s=a.site
	var m=s.mind
	var d=m.den
	var radius=[15.,20.,24.,27.][quality]
	var sits=d.level>0 and eye.distance_squared_to(d.center)<radius*radius
	if sits:
		if not a.has("basket"):
			a.basket=_node(a,"Nest")
			var side=(s.stand-d.center)*H
			a.basket.position=d.center-s.root
			a.basket.quaternion=Quaternion(U,d.normal)*Quaternion(U,atan2(side.x,side.z))
			a.woven=0
		if a.woven!=d.level:
			a.woven=d.level
			a.basket.mesh=_mesh(z,d.level-1)
		a.basket.show()
		var dip=d.flight/.38
		a.basket.scale=Vector3(1.,1.-dip*.19+.12*sin(PI*dip),1.)
	elif a.has("basket"):a.basket.hide()
	if not ((d.loaded or m.intent in ["fetch","pluck"]) and eye.distance_squared_to(s.at)<144.):
		if a.has("twig"):a.twig.hide()
		if a.has("tie"):a.tie.hide()
		return
	if not a.has("twig"):
		a.twig=_node(a,"Sprig")
		a.twig.mesh=_mesh(z,3)
	var here=a.head.to_global(BEAK[z])
	var basis_=a.head.global_basis.orthonormalized()*Basis(Vector3.FORWARD,.106*sin(3.5*t))
	# Flying insects pass the sprig forward over the underside cargo.
	var side_arc=a.back.global_basis.z*.356 if z in [1,4] else Vector3.ZERO
	if SIDE[z]:
		basis_=basis_*Basis(U,.27)*Basis(Vector3.FORWARD,.15)
		here-=basis_.x*.11
		side_arc=-a.back.global_basis.x*.22+a.back.global_basis.z*.175
	if not d.loaded:
		var f=smoothstep(.05,.38,d.tuck) if m.intent=="pluck" else 0.
		here=d.branch.lerp(here,f)+(U*(-.143 if z==0 else .074)+side_arc)*sin(f*PI)
		basis_=Basis(U,s.yaw).slerp(basis_,f)
	elif m.intent=="weave":
		var f=smoothstep(.12,.68,d.tuck)
		var target=d.center+d.normal*(.075+.023*d.level)
		# Start the wrap on the far rim, clear of the paws on this side.
		var away=(d.center-s.at).slide(d.normal)
		if (SIDE[z] or z in [1,4]) and away.length_squared()>.08:target+=away.normalized()*.19
		here=here.lerp(target,f)+(U*.109+side_arc)*sin(f*PI)
		basis_=basis_.slerp(Basis(U,s.yaw+1.35*d.level),f)
	a.twig.show()
	a.twig.global_transform=Transform3D(basis_,here)
	# Feed a cooked parcel and the resident saves its red paper band.
	if d.loaded and d.fabric and d.level==2:
		if not a.has("tie"):
			a.tie=_node(a,"Ribbon")
			a.tie.mesh=_mesh(z,4)
		a.tie.show()
		var trail=basis_*Basis(Vector3.FORWARD,.51+.21*sin(t*6.))*Basis(Vector3.RIGHT,.47)
		a.tie.global_transform=Transform3D(trail.scaled_local(Vector3(.57,.63,.61)),here+basis_.x*.027)
	elif a.has("tie"):a.tie.hide()
