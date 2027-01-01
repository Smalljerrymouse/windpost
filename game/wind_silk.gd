extends RefCounted
## Plume grass bends around a sheltered split in the rock. The small,
## detached winged seeds are the only moving geometry in the updraft.
const Batch=preload("res://alpine_mesh.gd")
const TONES=preload("res://wind_garden.gd").COLORS
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const GRAINS=24
const SPARSE=13
var clouds=[]
var plumes=PackedVector3Array()
var base_tone:Color
var tip_tone:Color
var straw:Color
var plume:Color

func _root(r,p):
	var h=maxf(r.height_at(p.x,p.z),r.upper_floor(p+Y*.63))
	p.y=h
	return p

func _panicle(m,p,lean,q,size):
	var a=p-Y*.093
	var b=p+Y*size*.48+lean*.09
	var stem=p+Y*size*.81+lean*.24
	m.pole(a,b,.018,.014,base_tone,4,false)
	m.pole(b,stem,.014,.011,tip_tone,4,false)
	var mid=p+Y*size*.99+lean*.38
	plumes.append(mid)
	var tip=p+Y*size*1.22+lean*.50
	var axis=(tip-stem).normalized()
	var side=axis.cross(q).normalized()
	for d in [side,axis.cross(side)]:
		var w=d*size*.078
		m.wash(stem,mid-w,mid+w,tip_tone,straw,plume)
		m.wash(mid-w,mid+w,tip,straw,plume,plume)
		m.tri(stem.lerp(mid,.65),mid-w*1.41+axis*.088,mid,straw)
		m.tri(stem.lerp(mid,.43),mid+w*1.4+axis*.064,mid,plume)

func _patch(m,r,s,rng):
	var axis=s.face
	var side=axis.cross(Y)
	# Uneven heather on two banks. Keep the player's feet and the gap
	# between the clumps clear. Each base follows the local cap or slope.
	for k in 11:
		var sign_x=-1. if k<6 else 1.
		var v=side*sign_x*rng.randf_range(.44,1.34)+axis*rng.randf_range(-.85,.74)
		var p=_root(r,s.p+v)
		if absf(p.y-s.p.y)>.8:continue
		var angle=rng.randf_range(-.32,.32)
		var scale=rng.randf_range(.66,1.29)
		var lean=(axis*angle+side*sign_x*rng.randf_range(.39,.80)).rotated(Y,rng.randf_range(-.94,.94))
		var tone=base_tone.lerp(Color("3b3940"),.39)
		m.stone(p-Y*.042,Vector3(.23,.17,.29)*scale,tone,5,angle)
		for j in 7:
			var length=rng.randf_range(.16,.52)*scale
			var shoot=X.rotated(Y,TAU*j/7.+angle)
			var ed=shoot.cross(Y)*rng.randf_range(.037,.08)
			var b=p+shoot*.12+Y*length*.7
			m.band(p-ed-Y*.048,p+ed-Y*.048,b+ed*.7,b-ed*.7,base_tone,tip_tone)
			m.wash(b-ed*.7,b+ed*.7,p+shoot*.34+Y*length,tip_tone,tip_tone,straw)
		_panicle(m,p,lean,side,rng.randf_range(.53,.99)*scale)
		if k%2==1:_panicle(m,p+side*.085,lean.rotated(Y,1.64),axis,.57*scale)

func _seed(w):
	var m=Batch.new()
	var copper=Color("c87c36")
	for s in [-1.,1.]:
		var tip=Vector3(.166*s,.026,.036)
		var mid=Vector3(.072*s,.016,.0)
		var near=Vector3(.028*s,-.023,.014)
		m.wash(near,mid-Z*.068,mid+Z*.067,copper,straw,plume)
		m.wash(mid-Z*.068,mid+Z*.067,tip,straw,plume,plume)
		m.wash(near,mid-Z*.061,X*s*.14+Y*.022-Z*.067,straw,plume,straw)
	m.tri(-X*.031+Y*.012,X*.031+Y*.012,-Y*.081,straw)
	m.tri(-Z*.021+Y*.012,Z*.021+Y*.012,-Y*.081,copper)
	var source=m.emit(w.animations,w.geology_mat,"Samara")
	var mesh=source.mesh
	source.free()
	return mesh

func install(w):
	if not w.route.has_meta("rising_air"):return
	var r=w.route
	var colors=TONES[w.zone]
	base_tone=Color(colors[0]).lerp(Color("384951"),.25)
	tip_tone=Color(colors[2]).lerp(Color("aebe87"),.39)
	straw=Color("ffbb60") if w.zone in [2,3,4,8,10] else Color("ffde89")
	plume=Color("fffbe2")
	var mist=_seed(w)
	var roots=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=119695+r.terrain_seed*28561
	for site in r.get_meta("rising_air"):
		_patch(roots,r,site,rng)
		var part=MultiMesh.new()
		part.transform_format=MultiMesh.TRANSFORM_3D
		part.mesh=mist
		part.instance_count=GRAINS
		part.custom_aabb=AABB(Vector3(-2.9,-.7,-2.9),Vector3(5.8,site.height+2.5,5.8))
		var node=MultiMeshInstance3D.new()
		node.multimesh=part
		node.name="GorgeWind"
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position=site.p
		w.animations.add_child(node)
		clouds.append([site,node])
	roots.emit(w.mid,w.geology_mat,"PlumeGrass")

# The same instant, without any physics look-ahead, is sampled by the
# offline renderer. The full set wraps outside the player's eye line.
static func grain(site,i:int,t:float)->Transform3D:
	var phase=site.phase+float(i)*2.4
	var u=fposmod(i*.38193+t*(1.67+.36*sin(phase*4.))/site.height+site.phase,1.)
	var a=phase+u*5.65+.4*sin(7.65*u+phase)+t*.44
	var radius=.38+(.54+.25*sin(phase))*(.48+u)+.23*sin(phase-t*1.63)
	var p=Vector3(cos(a)*radius,.39+u*site.height,sin(a)*radius)
	var roll=.65*sin(t*3.4+phase)+.4
	var tilt=.64*cos(t*2.76-phase)-.41
	var s=(.83+.38*cos(phase))*smoothstep(.0,.088,u)*(1.-smoothstep(.84,1.,u))
	var b=Basis(Y,a+t*2.3)*Basis(X,tilt)*Basis(Z,roll)
	return Transform3D(b.scaled(Vector3.ONE*maxf(.01,s)),p)

func fly(t:float,p:Vector3,low:bool):
	for a in clouds:
		var part=a[1]
		part.visible=part.position.distance_squared_to(p)<(52. if low else 79.)**2
		if not part.visible:continue
		var count=SPARSE if low else GRAINS
		if part.multimesh.visible_instance_count!=count:part.multimesh.visible_instance_count=count
		for i in count:part.multimesh.set_instance_transform(i,grain(a[0],i,t))
