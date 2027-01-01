extends "res://courier_mesh.gd"
## Surface tools for the mail office. Unmapped vertices carry a material code
## in UV.x <= 0. Mapped patches share a single opaque, guttered material atlas.
const O=Vector3.ZERO
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const SNOW=Color("f1f5f7")
const SHINE=Color("edf6ff")
const STEEL=Color("a7bed3")
const RIM=Color("6989a6")
const DARK=Color("233344")
const BLUE=Color("284a75")
const OPAL=Color("55bcea")
const INK=Color("122e4a")
const IVORY=Color("fff0d3")
const TWILL=Color("183963")
const RED=Color("bc2429")
const BRONZE=Color("be855c")
const SILK=Color("dfcdb1")
const VELLUM=Rect2(5,5,406,406)
const MAP=Rect2(423,6,408,405)
const NAVY=Rect2(842,7,407,405)
const ACANTHUS=Rect2(5,421,406,201)
const BRAID=Rect2(9,426,400,21)
const SEAL=Rect2(421,420,410,411)
const HIDE=Rect2(841,425,402,400)
const ICE=Rect2(6,843,401,403)
const ROSE=Rect2(418,837,416,415)
const WOOD=Rect2(844,843,402,404)
const SIZE=1254.
var coordinates=PackedVector2Array()
static var patina:ShaderMaterial
var surface_kind=0

func adopt(m):
	verts=m.verts
	normals=m.normals
	indices=m.indices
	colors=m.colors
	_pad()
func _pad():
	var n=coordinates.size()
	if n==verts.size():return
	coordinates.resize(verts.size())
	if surface_kind:
		for k in range(n,verts.size()):coordinates[k]=Vector2(-surface_kind,0)
func kind(k):
	_pad()
	surface_kind=k

func _uv(p,n,color,src,s,t):
	vertex(p,n.normalized(),color)
	coordinates.append((src.position+src.size*Vector2(s,1.-t))/SIZE)

func _strip(start,n):
	for i in n:
		var a=start+i
		var b=a+n+1
		indices.append_array([a,b,b+1,a,b+1,a+1])

func panel(p,a,b,src,tint=Color.WHITE):
	_pad()
	var n=a.cross(b).normalized()
	var j=verts.size()
	_uv(p-a-b,n,tint,src,0.,0.)
	_uv(p+a-b,n,tint,src,1.,0.)
	_uv(p-a+b,n,tint,src,0.,1.)
	_uv(p+a+b,n,tint,src,1.,1.)
	_strip(j,1)

# A turned, textured sleeve between two elliptical rings. v=1 at the second.
func band(p,q,a,b,r0,r1,src,n=20,repeats=1,tint=Color.WHITE,offset=-PI*.5):
	_pad()
	var along=(q-p).normalized()
	var slope=(r0-r1)/maxf(.0001,p.distance_to(q))
	for k in repeats:
		var j=verts.size()
		for v in 2:
			for i in n+1:
				var s=float(i)/n
				var phi=offset+TAU*(s+k)/repeats
				var d=a*cos(phi)+b*sin(phi)
				var point=(p if not v else q)+d*(r0 if not v else r1)
				_uv(point,d+along*slope,tint,src,s,float(v))
		_strip(j,n)

# Actual convex centre and two ridges, including a visible side profile.
func jewel(p,front,up,r,src,n=16,rim=STEEL,height=.15,tint=Color.WHITE):
	var right=up.cross(front).normalized()
	var h=r*height
	tube(p-front*h*.18,p+front*h*.47,r,rim,n,r*.966)
	_pad()
	var base=verts.size()
	_uv(p+front*h,front,tint,src,.5,.5)
	for ring in 2:
		for i in n+1:
			var phi=TAU*i/n
			var d=right*cos(phi)+up*sin(phi)
			var t=.73 if ring==0 else .97
			var pos=p+d*r*t+front*h*(.76 if ring==0 else .47)
			_uv(pos,front+d*(.12 if ring==0 else .42),tint,src,.5+cos(phi)*t*.513,.5+sin(phi)*t*.513)
	for i in n:indices.append_array([base,base+2+i,base+1+i])
	_strip(base+1,n)

func loop(p,a,b,minor,tint,n=16,sides=5):
	var north=a.cross(b).normalized()
	var first=verts.size()
	for j in n:
		var angle=TAU*j/n
		var d=a*cos(angle)+b*sin(angle)
		for i in sides:
			var t=i*TAU/sides
			var normal=d.normalized()*cos(t)+north*sin(t)
			vertex(p+d+normal*minor,normal,tint)
	for j in n:
		for i in sides:
			var k=first+j*sides
			var l=first+(j+1)%n*sides
			var z=(i+1)%sides
			indices.append_array([k+i,l+i,l+z,k+i,l+z,k+z])

func pin(p,r,col):
	egg(p,Vector3.ONE*r,col,7,4,Vector3.ZERO,1.)

func fitted(lo:Vector3,hi:Vector3):
	# Match the previous item extents, including the asymmetric seal.
	var box=AABB(verts[0],O)
	for pt in verts:box=box.expand(pt)
	var ratio=(hi-lo)/box.size
	for k in verts.size():
		verts[k]=lo+(verts[k]-box.position)*ratio
		normals[k]=(normals[k]/ratio).normalized()

func metalwork():
	_pad()
	assert(coordinates.size()==verts.size())
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_INDEX]=indices
	data[Mesh.ARRAY_TEX_UV]=coordinates
	if not patina:
		patina=ShaderMaterial.new()
		patina.shader=preload("res://oilskin.gdshader")
		patina.set_shader_parameter("cloth",preload("res://saddler.png"))
		patina.set_shader_parameter("pantry",preload("res://outfitter.png"))
	var out=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	out.surface_set_material(0,patina)
	return out
