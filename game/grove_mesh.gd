extends RefCounted
## One indexed opaque surface per group, including carved solids and clipped foliage.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WIND=preload("res://grove_wind.gdshader")
const FIBRES=preload("res://grove_field.png")
const SPRAYS=preload("res://grove_sprays.png")
const PALM=0
const BARK=1
const WOOD=2
const BLADE=3
const RIB=4
const NET=5
const DRY=6
const MOSS=7
const CAP=8
const PINE=0
const FROST=1
const ALDER=2
const LAUREL=3
const FERN=4
const REED=5
const BLOOM=6
const MAPLE=7
const WILLOW=8
# The sources are hand-painted. The attachment point is the cut stem,
# not necessarily the middle of the rectangle.
const CELLS=[
	Rect2(10,2,396,392),Rect2(431,2,384,392),Rect2(836,5,416,389),
	Rect2(4,411,406,383),Rect2(422,408,390,385),Rect2(818,402,432,391),
	Rect2(4,809,370,410),Rect2(381,806,391,413),Rect2(799,811,453,408)]
const AXIL=[222.,621.,996.,217.,614.,1017.,178.,561.,974.]
var v=PackedVector3Array()
var n=PackedVector3Array()
var c=PackedColorArray()
var tex=PackedVector2Array()
var mode=PackedVector2Array()
var ix=PackedInt32Array()

static func material(w,grouped:bool=false,coast:bool=false)->ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=WIND
	mat.set_shader_parameter("fibres",FIBRES)
	mat.set_shader_parameter("sprays",SPRAYS)
	if coast:mat.set_shader_parameter("feather",load("res://grove_pinna.png"))
	mat.set_shader_parameter("grouped",grouped)
	mat.set_shader_parameter("mist",w._rgb(w.pal[2]))
	mat.set_shader_parameter("haze",w.high_range)
	mat.set_shader_parameter("key_direction",w.sun_position)
	return mat

static func axis(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

static func uv(id:int,x:float,y:float)->Vector2:
	# y grows from root toward tip. The gutters stay inside the colour field.
	if id<0:return Vector2.ZERO
	return (Vector2(id%3,floorf(id/3.0))+Vector2(.024+.952*x,.976-.952*y))*.33333333

func pt(p:Vector3,normal:Vector3,tint:Color,wind:float,st:Vector2=Vector2.ZERO,style:Vector2=Vector2(3,0)):
	v.append(p)
	n.append(normal)
	c.append(Color(tint.r,tint.g,tint.b,wind))
	tex.append(st)
	mode.append(style)

func face(a:int,b:int,d:int):
	ix.append(a)
	ix.append(b)
	ix.append(d)

func quad(a:int,b:int,d:int,e:int):
	face(a,b,d)
	face(a,d,e)

func tri(a:Vector3,b:Vector3,d:Vector3,tint:Color,wind:float=0.,light:float=1.):
	var j=v.size()
	var normal=(b-a).cross(d-a).normalized()
	if normal.is_zero_approx(): return
	if normal.y<0.: normal=-normal
	pt(a,normal,tint*.79,wind)
	pt(b,normal,tint,wind)
	pt(d,normal,tint*light,wind)
	face(j,j+1,j+2)

# Frustum with aligned fibres. Closed only where the cut end is visible.
func stem(base:Vector3,end:Vector3,r0:float,r1:float,dye:Color,tile:int=BARK,sides:int=6,tip:bool=false,amount:float=.47,wind:float=0.,tip_wind:float=0.,offset:float=0.,lo:float=0.,hi:float=1.):
	var j=v.size()
	var along=(end-base).normalized()
	if along.is_zero_approx():return
	var a=along.cross(U if absf(along.y)<.91 else Z).normalized()
	var b=a.cross(along)
	var style=Vector2(-1 if wind==0. and tip_wind==0. else 0,amount) if tile>=0 else Vector2(3,0)
	for k in sides+1:
		var f=float(k)/sides
		var ang=f*TAU+offset
		var out=a*cos(ang)+b*sin(ang)
		pt(base+out*r0,out,dye*.83,wind,uv(tile,f,lo),style)
		pt(end+out*r1,out,dye,tip_wind,uv(tile,f,hi),style)
		if k:
			var q=j+2*k
			quad(q-2,q,q+1,q-1)
		if tip and k>1 and k<sides:face(j+1,j+2*k-1,j+2*k+1)

func seed(p:Vector3,extent:Vector3,dye:Color,tile:int=DRY,sides:int=6,lean:Vector3=Vector3.ZERO,wind:float=0.,amount:float=.25):
	var j=v.size()
	var style=Vector2(0,amount) if tile>=0 else Vector2(3,0)
	pt(p-U*extent.y-lean,Vector3.DOWN,dye*.49,wind,uv(tile,.5,.01),style)
	pt(p+U*extent.y+lean,U,dye*1.2,wind,uv(tile,.5,.99),style)
	for k in sides+1:
		var f=float(k)/sides
		var d=axis(f*TAU)
		pt(p+d*extent*.89-U*extent.y*.36-lean*.36,d*.95-U*.312,dye*.73,wind,uv(tile,f,.31),style)
		pt(p+d*extent+U*extent.y*.25+lean*.25,d*.95+U*.312,dye,wind,uv(tile,f,.63),style)
		if k:
			var q=j+k*2
			quad(q,q+2,q+3,q+1)
			face(q+2,q,j)
			face(q+1,q+3,j+1)

## One side-shoot, creased along the real stem. Never turns to face the camera.
## The two halves can twist through the wind without detaching from the bough.
func spray(p:Vector3,end:Vector3,w:Vector3,tile:int,dye:Color,amount:float=.64,wind:float=.8,fold:float=.21,start_wind:float=0.,simple:bool=false):
	var j=v.size()
	var rect:Rect2=CELLS[tile]
	var t:float=(AXIL[tile]-rect.position.x)/rect.size.x
	var dir=end-p
	var normal=dir.cross(w).normalized()
	if normal.is_zero_approx():return
	if normal.y<0.:normal=-normal
	var style=Vector2(1,amount)
	var a=rect.position/Vector2(1254,1254)
	var b=rect.end/Vector2(1254,1254)
	# Avoid pulling neighbouring pigments onto distant shoots.
	var anchor=lerpf(a.x,b.x,t)
	var bow=normal*fold*w.length()
	if simple:bow=Vector3.ZERO
	var left=w*(2.*t)
	var right=w*(2.-2.*t)
	pt(p-left-bow,normal,dye*.66,start_wind,Vector2(a.x,b.y),style)
	pt(end-left-bow*.57,normal,dye*.93,wind,Vector2(a.x,a.y),style)
	pt(p+right-bow,normal,dye*.73,start_wind,Vector2(b.x,b.y),style)
	pt(end+right-bow*.57,normal,dye*1.07,wind,Vector2(b.x,a.y),style)
	if simple:quad(j,j+1,j+3,j+2)
	else:
		pt(p,normal,dye*.78,start_wind,Vector2(anchor,b.y),style)
		pt(end+bow*.12,normal,dye*1.17,wind,Vector2(anchor,a.y),style)
		quad(j,j+1,j+5,j+4)
		quad(j+4,j+5,j+3,j+2)

## Folded, curved blade with taper. The surface has volume at grazing angles.
func leaf(p:Vector3,d:Vector3,lift:Vector3,width:Vector3,tile:int,dye:Color,amount:float=.41,wind:float=.77,nodes:int=4,crease:float=.24,skew:float=.1,start_wind:float=0.):
	var side=width.normalized()
	var normal=d.cross(side).normalized()
	if normal.is_zero_approx():return
	if normal.y<0.:normal=-normal
	var style=Vector2(0,amount) if tile>=0 else Vector2(3,0)
	var fold=normal*width.length()*crease
	for k in nodes+1:
		var t=float(k)/nodes
		var belly=sin(t*PI)
		var f=belly*(1.12-.31*t)+.021
		if tile in [NET,DRY]: f=sqrt(maxf(0.,belly))*(.76+.43*t)+.013
		if tile==BLADE:f=(1.-t*t)*(.77+.23*belly)+.01
		var centre=p+d*t+lift*(4.*t*(1.-t))+width*(skew*t*t)
		var span=width*f
		var b=lerpf(start_wind,wind,t)
		var tint=dye*(.57+.51*sqrt(t))
		var j=v.size()
		pt(centre-span-fold*f,(normal-side*.39).normalized(),tint*.88,b,uv(tile,.03,t),style)
		pt(centre,normal,tint*1.11,b,uv(tile,.5,t),style)
		pt(centre+span-fold*(f*.89),(normal+side*.39).normalized(),tint*.78,b,uv(tile,.97,t),style)
		if k:
			quad(j-3,j-2,j+1,j)
			quad(j-2,j-1,j+2,j+1)

# Compact the coast's coarse index set once. The near surface retains its
# own arrays. An idle detail level never references unused vertex records.
func subset(source,indices:PackedInt32Array):
	var redirect=PackedInt32Array()
	redirect.resize(source.v.size())
	redirect.fill(-1)
	for old in indices:
		if redirect[old]<0:
			redirect[old]=v.size()
			v.append(source.v[old])
			n.append(source.n[old])
			c.append(source.c[old])
			tex.append(source.tex[old])
			mode.append(source.mode[old])
		ix.append(redirect[old])

func mesh(mat:ShaderMaterial)->ArrayMesh:
	if ix.is_empty():return null
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_TEX_UV2]=mode
	a[Mesh.ARRAY_INDEX]=ix
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	result.surface_set_material(0,mat)
	return result
