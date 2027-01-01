extends RefCounted
## Oldpost Pack C: Species-specific lived-in den rims for Windpost (11 zones x 2 variants).
## API: OldpostDen.new().rim(zone: int, variant: int) -> ArrayMesh
## Contract:
## - Single-surface static ArrayMesh with built-in vertex-color StandardMaterial3D
## - Origin at den bottom center (0, 0, 0), +Y up, +Z front
## - Clear inner radius >= 0.44 m, outer radius <= 0.69 m, height <= 0.10 m
## - Open footstep gap along +Z front (|atan2(x, z)| >= 0.50 rad)
## - Triangle count strictly <= 160 per variant; never drifts with animal movement.

const U=Vector3.UP
const MIN_R=0.455
const MAX_R=0.675
const MAX_Y=0.095
const FRONT_GAP=0.54 # radians clear on each side of +Z

static var _mat:StandardMaterial3D
var _verts=PackedVector3Array()
var _norms=PackedVector3Array()
var _cols=PackedColorArray()
var _idx=PackedInt32Array()

func _material()->StandardMaterial3D:
	if _mat==null:
		_mat=StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo=true
		_mat.vertex_color_is_srgb=true
		_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		_mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
		_mat.roughness=0.92
	return _mat

func _clamp_pt(p:Vector3)->Vector3:
	var r=Vector2(p.x, p.z).length()
	var x=p.x; var z=p.z
	if r<0.0001:
		x=0.0; z=-MIN_R; r=MIN_R
	var ang=atan2(x, z) # 0 = +Z front
	if absf(ang)<FRONT_GAP:
		ang=FRONT_GAP if ang>=0.0 else -FRONT_GAP
		x=sin(ang)*r; z=cos(ang)*r
	var cr=clampf(r, MIN_R, MAX_R)
	if absf(cr-r)>0.0001:
		x*=cr/r; z*=cr/r
	return Vector3(x, clampf(p.y, 0.0, MAX_Y), z)

func _v(p:Vector3, n:Vector3, c:Color):
	var q=_clamp_pt(p)
	var light=clampf(0.78+0.20*n.y+0.10*n.dot(Vector3(-0.62, 0.51, 0.54)), 0.54, 0.98)
	_verts.append(q)
	_norms.append(n)
	_cols.append(Color(c.r*light, c.g*light, c.b*light, 1.0))

func _tri(a:Vector3, b:Vector3, c:Vector3, col:Color):
	var n=(c-a).cross(b-a).normalized()
	if n.length_squared()<0.01: n=U
	var i0=_verts.size()
	_v(a, n, col); _v(b, n, col); _v(c, n, col)
	_idx.append_array([i0, i0+1, i0+2])

func _quad(a:Vector3, b:Vector3, c:Vector3, d:Vector3, col:Color):
	_tri(a, b, c, col); _tri(a, c, d, col)

func _pebble(c:Vector3, rx:float, ry:float, rz:float, yaw:float, col:Color):
	# Compact 8-triangle faceted low-poly pebble / shell / clod
	var b=Basis(U, yaw)
	var top=c+U*ry
	var pts=[]
	for i in 4:
		var a=TAU*i/4.0+0.35
		pts.append(c+b*Vector3(cos(a)*rx, 0.0, sin(a)*rz))
	for i in 4:
		var j=(i+1)%4
		_tri(pts[i], pts[j], top, col*(0.92+0.12*(i%2)))

func _flake(c:Vector3, len_:float, wid:float, h:float, yaw:float, col:Color, tip_col:Color):
	# 4-triangle folded leaf / wax scale / cracked shell / bark chip
	var b=Basis(U, yaw)
	var p0=c+b*Vector3(-len_*0.5, 0.005, 0.0)
	var p1=c+b*Vector3(len_*0.5, h, 0.0)
	var ml=c+b*Vector3(0.0, h*0.65, wid*0.5)
	var mr=c+b*Vector3(0.0, h*0.55, -wid*0.5)
	_tri(p0, ml, p1, col)
	_tri(p0, p1, mr, tip_col)

func _twig(c:Vector3, len_:float, rad:float, lift:float, yaw:float, col:Color):
	# 6-triangle slender dry twig / stalk / root bit
	var b=Basis(U, yaw)
	var p0=c+b*Vector3(-len_*0.5, 0.008, 0.0)
	var p1=c+b*Vector3(len_*0.5, 0.008+lift, 0.0)
	var s=b*Vector3(0.0, 0.0, rad)
	var u=U*rad
	_quad(p0-s, p1-s, p1+u, p0+u, col)
	_quad(p0+u, p1+u, p1+s, p0+s, col*0.82)

func _spiral_shell(c:Vector3, s:float, yaw:float, col:Color, rim_col:Color):
	# 10-triangle miniature polished spiral shell
	var b=Basis(U, yaw)
	var apex=c+b*Vector3(s*0.65, s*0.62, 0.0)
	var mouth=c+b*Vector3(-s*0.55, s*0.18, 0.0)
	var pts=[]
	for i in 5:
		var a=TAU*i/5.0
		pts.append(c+b*Vector3(cos(a)*s*0.48, maxf(0.004, s*0.28+sin(a)*s*0.24), sin(a)*s*0.42))
	for i in 5:
		var j=(i+1)%5
		_tri(pts[i], pts[j], apex, col if i%2==0 else rim_col)
		_tri(pts[j], pts[i], mouth, rim_col*0.84)

func rim(zone:int, variant:int=0)->ArrayMesh:
	_verts.clear(); _norms.clear(); _cols.clear(); _idx.clear()
	var z=clampi(zone, 0, 10)
	var v=posmod(variant, 2)
	var rng=RandomNumberGenerator.new()
	rng.seed=104729 + z*997 + v*313

	# Place 5-7 grounded clusters strictly outside front gap (angles from +0.62..TAU-0.62)
	var count=6 if v==0 else 5
	for i in count:
		var u=float(i)/maxf(1.0, float(count-1))
		var ang=lerpf(0.68, TAU-0.68, u)+rng.randf_range(-0.12, 0.12)
		var rad=lerpf(0.51, 0.62, (i%2)*0.65+rng.randf()*0.35)
		var pos=Vector3(sin(ang)*rad, 0.0, cos(ang)*rad)
		var yaw=ang+rng.randf_range(-0.6, 0.6)
		match z:
			0: # 寄居蟹: polished spiral shell + cracked bivalve rim + wet sand grit
				if i in [1, 4]: _spiral_shell(pos, 0.068, yaw, Color("e8c49b"), Color("b86f56"))
				else: _flake(pos, 0.11, 0.075, 0.032, yaw, Color("f0e2c8"), Color("b97b62"))
				_pebble(pos+Vector3(0.03,0,-0.02), 0.032, 0.024, 0.028, yaw, Color("9c8668"))
			1: # 蜂: fallen amber beeswax scales + tiny pollen pellets
				_flake(pos, 0.095, 0.07, 0.024, yaw, Color("e8b954"), Color("c98d32"))
				_flake(pos+Vector3(0.025,0,0.02), 0.065, 0.05, 0.018, yaw+1.1, Color("f5d57a"), Color("d19a3e"))
				_pebble(pos+Vector3(-0.02,0,0.02), 0.025, 0.022, 0.025, yaw, Color("e2a634"))
			2: # 蛙: pressed wet broad-leaf folds + damp dark river pebbles
				_flake(pos, 0.14, 0.095, 0.026, yaw, Color("2e6e58"), Color("5ea06d"))
				_pebble(pos+Vector3(0.02,0,-0.02), 0.042, 0.028, 0.036, yaw+0.5, Color("47545c"))
			3: # 鼬: scuffed snow-crust chips + pale frosted ice flakes
				_pebble(pos, 0.065, 0.048, 0.055, yaw, Color("d4e6f2"))
				_flake(pos+Vector3(0.03,0,0.02), 0.09, 0.055, 0.03, yaw+0.8, Color("eef7fc"), Color("9fc4dc"))
			4: # 蛾: fallen scale-dusted dry bark chips + curled pale lavender petals
				_flake(pos, 0.12, 0.07, 0.028, yaw, Color("72545d"), Color("9b7a85"))
				_flake(pos+Vector3(-0.02,0,0.025), 0.075, 0.06, 0.025, yaw+1.4, Color("c8b2d4"), Color("e8d6ec"))
			5: # 燕: tucked dry golden straw sprigs + smooth wind-worn cliff pebbles
				_twig(pos, 0.13, 0.014, 0.022, yaw, Color("cfa460"))
				_twig(pos+Vector3(0.02,0,-0.015), 0.10, 0.012, 0.018, yaw+0.7, Color("b38446"))
				_pebble(pos+Vector3(-0.02,0,0.02), 0.038, 0.026, 0.032, yaw, Color("8e8a80"))
			6: # 章鱼: sorted smooth tide stones + cracked sea-shell edge
				_pebble(pos, 0.058, 0.042, 0.048, yaw, Color("4c6f78") if i%2==0 else Color("8b9c9e"))
				_flake(pos+Vector3(0.03,0,0.02), 0.095, 0.065, 0.028, yaw+0.9, Color("e6d4be"), Color("c48472"))
			7: # 壁虎: sun-warmed flat sandstone chips + tiny red grit mounds
				_flake(pos, 0.12, 0.08, 0.022, yaw, Color("b86e42"), Color("d9985a"))
				_pebble(pos+Vector3(0.025,0,-0.02), 0.045, 0.030, 0.038, yaw+0.4, Color("8c4d2e"))
			8: # 野兔: chewed dry grass stalks + kicked earthy soil pellets
				_twig(pos, 0.12, 0.013, 0.025, yaw, Color("8ca354"))
				_twig(pos+Vector3(0.02,0,0.02), 0.095, 0.012, 0.020, yaw-0.9, Color("b89658"))
				_pebble(pos+Vector3(-0.025,0,-0.015), 0.035, 0.025, 0.030, yaw, Color("664a3a"))
			9: # 犰狳: dug scoria gravel clods + dry charred root chips
				_pebble(pos, 0.062, 0.046, 0.052, yaw, Color("5c4246") if i%2==0 else Color("825244"))
				_twig(pos+Vector3(0.025,0,0.02), 0.10, 0.016, 0.024, yaw+0.6, Color("6e4a3c"))
			10: # 滑翔伙伴: crisp lichen-frosted twigs + wind-pinned dry leaves
				_twig(pos, 0.13, 0.014, 0.026, yaw, Color("6a5c6e"))
				_flake(pos+Vector3(0.02,0,-0.02), 0.10, 0.065, 0.024, yaw+0.8, Color("88a6a4"), Color("c2d6e0"))

	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=_verts
	arr[Mesh.ARRAY_NORMAL]=_norms
	arr[Mesh.ARRAY_COLOR]=_cols
	arr[Mesh.ARRAY_INDEX]=_idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, _material())
	return mesh
