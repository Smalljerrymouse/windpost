extends RefCounted
## Tiny faceted mesh builder. All colors are authored in sRGB. One draw per batch.
var vertices = PackedVector3Array()
var colors = PackedColorArray()
const SUN = Vector3(0.69,0.68,0.25)

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	vertices.push_back(a)
	vertices.push_back(b)
	vertices.push_back(c)
	colors.push_back(col)
	colors.push_back(col)
	colors.push_back(col)

func wash(a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color):
	vertices.push_back(a)
	vertices.push_back(b)
	vertices.push_back(c)
	colors.push_back(ca)
	colors.push_back(cb)
	colors.push_back(cc)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
	tri(a,b,c,col)
	tri(c,d,a,col)

func band(a:Vector3,b:Vector3,c:Vector3,d:Vector3,lo:Color,hi:Color):
	wash(a,b,c,lo,lo,hi)
	wash(c,d,a,hi,hi,lo)

func emit(parent:Node3D, mat:Material, title:String="Alpine") -> MeshInstance3D:
	if vertices.is_empty(): return null
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vertices
	arr[Mesh.ARRAY_COLOR]=colors
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	m.surface_set_material(0,mat)
	var node=MeshInstance3D.new()
	node.mesh=m
	node.name=title
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sun-casting geometry, never the sky, the sea, FX or the marker quads.
	if title in ["LivingRock","RockShelter","Trailhead","WindwardPalms","PalmTrunks","CoastalGrove","LandingRack","Camp","OldGrowth","NaturalCrag","RockRib","CanopyGrove"]:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(node)
	return node

func box(p:Vector3, size:Vector3, col:Color, yaw:float=0.0):
	var r=Vector3(cos(yaw),0,-sin(yaw))*size.x*0.5
	var z=Vector3(-r.z,0,r.x)*(size.z/size.x)
	var u=Vector3.UP*size.y
	var a=p-r-z-u*0.5
	var b=a+2*r
	var c=b+2*z
	var d=c-2*r
	quad(a,b,c,d,col*0.58)
	quad(a+u,b+u,c+u,d+u,col*1.1)
	quad(a,b,b+u,a+u,col*0.82)
	quad(b,c,c+u,b+u,col*1.01)
	quad(c,d,d+u,c+u,col*0.92)
	quad(d,a,a+u,d+u,col*0.7)

func disk(p:Vector3, x:float, z:float, col:Color, n:int=9, angle:float=0):
	var a = Vector3(x*cos(angle),0,z*sin(angle))+p
	for i in range(1,n+1):
		var t=angle+TAU*i/n
		var b=Vector3(x*cos(t),0,z*sin(t))+p
		tri(a,b,p,col)
		a=b

func pole(p:Vector3,q:Vector3,ra:float,rb:float,col:Color,n:int=6,cap:bool=true,low:float=0.86):
	var d=(q-p).normalized()
	var x=d.cross(Vector3.RIGHT if absf(d.x)<0.75 else Vector3.BACK).normalized()
	var z=d.cross(x)
	var a=x
	for i in range(1,n+1):
		var t=TAU*i/n
		var b=x*cos(t)+z*sin(t)
		var shade=0.89+0.20*(a+b).normalized().dot(SUN)
		if rb<0.0001:
			wash(p+a*ra,p+b*ra,q,col*shade*low,col*shade*low,col*shade)
		else:
			band(p+a*ra,p+b*ra,q+b*rb,q+a*rb,col*shade*low,col*shade)
			if cap: tri(q+a*rb,q+b*rb,q,col*1.09)
		a=b

func stone(p:Vector3, size:Vector3, col:Color, sides:int=6, angle:float=0.0, shade:float=0.8):
	var hi = p+Vector3(-size.x*0.18,size.y,0.12*size.z)
	var lo = p-Vector3.UP*size.y
	var a = Vector3(cos(angle),-0.22,sin(angle))*size+p
	var c = Vector3(0.74*cos(angle+0.46),0.68,0.74*sin(angle+0.46))*size+p
	for i in range(1,sides+1):
		var t=TAU*i/sides+angle
		var b=Vector3(cos(t),-0.22,sin(t))*size+p
		var d=Vector3(0.74*cos(t+0.46),0.68,0.74*sin(t+0.46))*size+p
		var f=0.88+0.12*cos(t-0.8)
		var cc=col*f
		wash(a,lo,b,cc*shade,cc*shade*0.91,cc*shade)
		wash(a,b,c,cc*shade,cc*shade,cc)
		wash(c,d,b,cc*1.04,cc*1.04,cc*shade*1.04)
		tri(c,d,hi,col*(1.02+0.064*cos(t)))
		a=b
		c=d
