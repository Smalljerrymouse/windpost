extends RefCounted
## Region-specific camps and a single batch of world-space lantern halos.
## The red postbox, envelope and orange wind marker are common to every stop.
const Batch=preload("res://alpine_mesh.gd")
const FireCraft=preload("res://campfire_craft.gd")
const FloraCraft=preload("res://flora_craft.gd")
const EmblemCraft=preload("res://emblem_craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WOOD=Color("81523c")
const RED=Color("d94e39")
const BRASS=Color("98603a")
const INK=Color("2a344b")
const PALE=Color("fff4c9")
const GOLD=Color("ffc054")
const TENT=Vector3(-2.55,0,-0.32)
const FIRE=Vector3(-1.81,0,1.48)
const MAIL=Vector3(2.21,0,-0.21)
# Glazes stay cool against the flames, even at the red canvas stations.
const GLAZE=["36afa3","67c390","818fea","2989cb","52cba3","3794b9",
	"3186bc","73beb8","91c75f","3a7391","8e85df"]
const GLOW="""
shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, cull_disabled, depth_draw_never;
varying vec2 q;
varying float intensity;
uniform float phase;
void vertex(){
	vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.0);
	float index=floor(COLOR.a*3.0+0.5);
	q=vec2(mod(index,2.0),floor(index*0.5))*2.0-1.0;
	float size=(0.90+0.06*sin(phase*2.9+VERTEX.x))*clamp(-eye.z*0.038,1.0,2.3);
	intensity=1.0-smoothstep(71.0,165.0,-eye.z);
	eye.xy+=q*size;
	eye.z+=0.28;
	POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
	float w=1.0-smoothstep(0.0,1.0,length(q));
	ALBEDO=COLOR.rgb;
	ALPHA=0.41*w*w*intensity;
}
"""
var biome:int
var zone:int
var pal
var rng=RandomNumberGenerator.new()
var halos=Batch.new()
var frame=Transform3D.IDENTITY
var lamps:MeshInstance3D
var warmth:ShaderMaterial

func setup(w):
	biome=w.biome
	zone=w.zone
	pal=w.pal
	rng.seed=w.route.terrain_seed*251+1165

func lantern(p:Vector3,c:Color):
	p=frame*p
	var a=Color(c.r,c.g,c.b,0.0)
	var b=Color(c.r,c.g,c.b,0.333333)
	var d=Color(c.r,c.g,c.b,0.666667)
	var e=Color(c.r,c.g,c.b,1.0)
	halos.wash(p,p,p,a,b,d)
	halos.wash(p,p,p,b,d,e)

func finish(w):
	if halos.vertices.is_empty(): return
	var shader=preload("res://shader_depot.gd").take(GLOW)
	warmth=ShaderMaterial.new()
	warmth.shader=shader
	lamps=halos.emit(w,warmth,"CampLight")
	lamps.extra_cull_margin=2.5
	halos=null

func tick(t:float,low:bool):
	if lamps:
		lamps.visible=not low or biome in [2,4]
		if lamps.visible: warmth.set_shader_parameter("phase",t)

# Geometry local to the camp. A single reusable furnishing batch per level
# replaces the old flat layers. No new registration or physical surfaces.
const Mail=preload("res://depot_mail.gd")
const Tent=preload("res://depot_tent.gd")
const Stove=preload("res://depot_stove.gd")
const Quality=preload("res://field_quality.gd")
const LAMP=Vector3(-1.45,.011,.18)
const RACK=Vector3(2.68,0,.47)
var models={}
var station_sets=[]

# The beach stove is part of a separate short-range shore batch.
static func hearth(m,fire:Vector3,accent:Color):
	Stove.hearth(m,fire,accent,1)

func _assets(level:int)->ArrayMesh:
	if models.has(level):return models[level]
	var m=Batch.new()
	Tent.build(m,TENT,zone,level)
	Mail.mailbox(m,MAIL,zone,level)
	Mail.parcel(m,RACK,1.,Color("cb834b"),level)
	Mail.satchel(m,TENT+Vector3(1.19,.004,-.36),level)
	Stove.hearth(m,FIRE,Color(GLAZE[zone]),level)
	Stove.lamp(m,LAMP,level)
	var buffers=[]
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX]=m.vertices
	buffers[Mesh.ARRAY_COLOR]=m.colors
	var model=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
	models[level]=model
	return model

func kit(w,m,decor,t):
	var p:Vector3=t.p
	var last=t.row==w.route.end
	var ground=pal[7].lerp(Color("d5bb88"),.31)
	w._print_shadow(m,p+TENT-X*.16,1.23,1.38,ground,.41)
	var fire=p+FIRE
	w._print_shadow(m,fire,.63,.58,ground)
	# Preserve exact 5 historical w.rng draws before building handcrafted hearth & flame
	for i in 5:
		w.rng.randf_range(.39,.68)
	FireCraft.hearth_bed(m,fire,pal[6],pal[5],WOOD,Color("614037"),t.row*97+zone*13+int(roundf(p.x*11.)))
	var ember=FireCraft.build_flame(w.animations,fire+U*.14,t.row*97+zone*13,"Ember")
	w.flames.append([ember,t.phase])
	w._tree(m,p+Vector3(-3.1,0,-1.74),3.28,pal[10],pal[9],biome==3,true)
	w._tree(m,p+Vector3(3.3,0,-1.46),2.43,pal[10],pal[9],biome==3,true)
	w._print_shadow(m,p+MAIL-X*.20,.75,.53,ground)
	var mast=w._camp_mast(t)
	var h=5.2 if last else 3.57
	Mail.mast(m,mast,h,zone)
	var cloth=Batch.new()
	w._token(cloth,Color("ffd249") if last else Color("ee5132"))
	var flag=cloth.emit(w.animations,w.terrain_mat,"WindFlag")
	flag.position=mast+U*(h-.17)
	w.fabric.append([flag,t.phase])
	if last:w._beacon(m,p+Vector3(0,0,-1.84),5.8)
	grounds(decor,p,ground)
	w._print_shadow(decor,p+Vector3(-1.52,0,-.79),.54,.41,ground)
	w._print_shadow(decor,p+LAMP,.25,.18,ground,.26)
	w._print_shadow(decor,p+RACK,.57,.37,ground)
	var props=MeshInstance3D.new()
	props.name="StationKit"
	props.mesh=_assets(0)
	props.material_override=w.pm
	props.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.transform=Transform3D(frame.basis,p)
	w.add_child(props)
	station_sets.append([props,p,0])
	if zone in [2,4,5,8,9,10]:
		lantern(fire+U*.49,Color("ff7d2c"))
	if zone in [2,4,8,9,10]:
		lantern(p+LAMP+Vector3(.21,.60,0.),Color("ffbc63"))

func select_detail(eye:Vector3,low:bool):
	var tier=Quality.level_from_low(low)
	for e in station_sets:
		var d2=eye.distance_squared_to(e[1])
		e[0].visible=d2<(22500. if low else 51529.)
		if not e[0].visible:continue
		var l=0
		if tier>0 and d2<(1600. if e[2]>0 else 1296.):l=1
		if tier>1 and d2<(529. if e[2]>1 else 400.):l=2
		if tier>2 and d2<(256. if e[2]>2 else 196.):l=3
		if e[2]!=l:
			e[0].mesh=_assets(l)
			e[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if l>=2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			e[2]=l

func emblem(m,p:Vector3,h:float):
	match biome:
		1: EmblemCraft.cactus(m,p,h)
		2: EmblemCraft.crystals(m,p,h,Callable(self,"lantern"))
		4: EmblemCraft.lantern_shrine(m,p,h,Callable(self,"lantern"))
		5: EmblemCraft.bell_shrine(m,p,h)

func grounds(m,p:Vector3,ground:Color):
	FloraCraft.camp_grounds(m,p,ground,zone,biome,pal,rng)
