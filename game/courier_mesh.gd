extends RefCounted
## Procedural geometry for Windpost. The entire rigid part is one surface/draw.
## All artwork in this module is generated from original coordinates.
var verts := PackedVector3Array()
var colors := PackedColorArray()
var normals := PackedVector3Array()
var indices := PackedInt32Array()
static var material: StandardMaterial3D

func finish() -> ArrayMesh:
	if not material:
		material = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.85
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,material)
	return mesh

func vertex(p:Vector3, n:Vector3, c:Color):
	verts.append(p)
	normals.append(n)
	colors.append(c)

func tri(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var n = (c-a).cross(b-a).normalized()
	var i=verts.size()
	vertex(a,n,tint)
	vertex(b,n,tint)
	vertex(c,n,tint)
	indices.append_array([i,i+1,i+2])

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color):
	var n=(c-a).cross(b-a).normalized()
	var i=verts.size()
	vertex(a,n,tint)
	vertex(b,n,tint)
	vertex(c,n,tint)
	vertex(d,n,tint)
	indices.append_array([i,i+1,i+2,i,i+2,i+3])

# Rounded facets. Flattened poles use hand-painted shading to retain the silhouette.
func egg(p:Vector3,r:Vector3,col:Color,sides:=10,rows:=6,rot:=Vector3.ZERO,soft:=0.73):
	var matrix=Basis.from_euler(rot)
	var nb=verts.size()
	var grid=PackedVector3Array()
	var ns=PackedVector3Array()
	for j in range(rows+1):
		var t=PI*(float(j)/rows-0.5)
		for i in sides:
			var a=TAU*i/sides
			var dir=Vector3(cos(a)*cos(t),sin(t),sin(a)*cos(t))
			grid.append(p+matrix*(dir*r))
			ns.append(matrix*((dir/r).normalized()))
	for j in rows:
		for i in sides:
			var a=i+j*sides
			var b=(i+1)%sides+j*sides
			var c=b+sides
			var d=a+sides
			var n=(ns[a]+ns[b]+ns[c]+ns[d]).normalized()
			var shade=col.darkened(0.09*(1.0-float(j)/rows))
			if soft>=0.999:
				continue
			for k in [a,b,c,d]: vertex(grid[k],n.lerp(ns[k],soft).normalized(),shade)
			if j!=0: indices.append_array([nb,nb+1,nb+2])
			if j!=rows-1: indices.append_array([nb,nb+2,nb+3])
			nb+=4
	if soft>=0.999:
		for k in grid.size(): vertex(grid[k],ns[k],col)
		for j in rows:
			for i in sides:
				var a=nb+i+j*sides
				var b=nb+(i+1)%sides+j*sides
				if j!=0: indices.append_array([a,b,b+sides])
				if j!=rows-1: indices.append_array([a,b+sides,a+sides])

# Lathe about the given local Y, each ring is (radius X, height, radius Z).
func lathe(p:Vector3, rings:Array, shades:Array, sides:=10, mat:=Basis.IDENTITY):
	var old=PackedVector3Array()
	for j in rings.size():
		var r:Vector3=rings[j]
		var now=PackedVector3Array()
		for k in sides:
			var ang=TAU*(k+0.5)/sides
			now.append(p+mat*Vector3(cos(ang)*r.x,r.y,sin(ang)*r.z))
		if j>0:
			for k in sides:
				var l=(k+1)%sides
				quad(old[k],old[l],now[l],now[k],shades[mini(shades.size()-1,j-1)])
		if j==0 or j==rings.size()-1:
			var center=p+mat*Vector3(0,r.y,0)
			var tint=shades[0] if j==0 else shades[-1]
			for k in sides:
				var l=(k+1)%sides
				if j==0: tri(center,now[l],now[k],tint)
				else: tri(center,now[k],now[l],tint)
		old=now

func tube(a:Vector3,b:Vector3,r:float,color:Color,n:=8,r2:=-1.0):
	var up=(b-a).normalized()
	var across=up.cross(Vector3.FORWARD if absf(up.z)<0.99 else Vector3.RIGHT).normalized()
	if r2<0: r2=r
	lathe(a,[Vector3(r,0,r),Vector3(r2,a.distance_to(b),r2)],[color],n,Basis(across,up,across.cross(up)))

func box(p:Vector3,r:Vector3,c:Color,rot:=Vector3.ZERO,bevel:=0.18):
	var basis=Basis.from_euler(rot)
	var pts=[Vector2(-1,-1+bevel),Vector2(-1+bevel,-1),Vector2(1-bevel,-1),Vector2(1,-1+bevel),Vector2(1,1-bevel),Vector2(1-bevel,1),Vector2(-1+bevel,1),Vector2(-1,1-bevel)]
	var prev=PackedVector3Array()
	for j in 4:
		var rim=j==0 or j==3
		var y=[-1.0, -1.0+bevel,1.0-bevel,1.0][j]
		var rr=(1.0-bevel*0.5) if rim else 1.0
		var next=PackedVector3Array()
		for q in pts:
			next.append(p+basis*(Vector3(q.x*rr,y,q.y*rr)*r))
		for i in 8:
			var k=(i+1)%8
			if j>0: quad(prev[i],prev[k],next[k],next[i],c)
			if j==0: tri(p+basis*Vector3(0,-r.y,0),next[k],next[i],c)
			if j==3: tri(p+basis*Vector3(0,r.y,0),next[i],next[k],c)
		prev=next

# A soft-edged, pointed outline for crests, ears or leaves, facing -Z.
func leaf(a:Vector3,b:Vector3,width:float,depth:float,col:Color,front:=Vector3.FORWARD):
	var up=(b-a).normalized()
	var dx=front.cross(up).normalized()
	if dx.length_squared()<0.01: dx=Vector3.RIGHT
	var dz=dx.cross(up).normalized()
	var len=a.distance_to(b)
	lathe(a,[Vector3(width*0.14,0,depth*0.24),Vector3(width,len*0.35,depth),Vector3(width*0.69,len*0.73,depth*0.68),Vector3(width*0.06,len,depth*0.05)],[col.darkened(0.1),col,col.lightened(0.08)],8,Basis(dx,up,dz))
