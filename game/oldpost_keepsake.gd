extends RefCounted
## Oldpost Pack D: 11 Biome Wordless Old-Postal-Route Relics (山里递过信的人).
## API: OldpostKeepsake.new().model(zone: int, low: bool) -> ArrayMesh
## Contract:
## - Single-surface static ArrayMesh with built-in vertex-color StandardMaterial3D
## - Origin at bottom center (0, 0, 0), +Y up, +Z front
## - Horizontal radius <= 0.62 m, height <= 0.78 m, embeddable skirt >= -0.12 m
## - Sloped/irregular/broken silhouettes that NEVER look standable and NEVER copy interactive props
## - High (low=false) <= 1200 tris, Low (low=true) <= 380 tris.

const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

const WOOD_OLD=Color("7b543b")
const WOOD_PALE=Color("a8815b")
const WOOD_CHAR=Color("443230")
const BRASS_WORN=Color("c69645")
const IRON_RUST=Color("584d4a")
const IRON_DARK=Color("353e47")
const SALT_CRUST=Color("d6ccb6")
const STONE_WARM=Color("7d6a5c")
const STONE_SLATE=Color("53626d")
const ICE_BLOCK=Color("8bc5de")
const ICE_LIGHT=Color("d4f0fb")
const LEATHER_OLD=Color("73442e")
const CLOTH_FADED=Color("c9624c")
const MOSS_OLD=Color("486e4c")
const FUNGI_ROOT=Color("7c5b6e")
const WAX_OLD=Color("ead8b0")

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
		_mat.roughness=0.89
	return _mat

func _clamp_v(p:Vector3)->Vector3:
	var r=Vector2(p.x, p.z).length()
	var x=p.x; var z=p.z
	if r>0.61:
		var s=0.61/r; x*=s; z*=s
	return Vector3(x, clampf(p.y, -0.115, 0.77), z)

func _v(p:Vector3, n:Vector3, c:Color):
	var q=_clamp_v(p)
	var light=clampf(.86+.11*n.y+.14*n.dot(Vector3(-.62,.52,.54)), .66, 1.03)
	_verts.append(q)
	_norms.append(n)
	_cols.append(Color(c.r*light, c.g*light, c.b*light, 1.0))

func _tri(a:Vector3, b:Vector3, c:Vector3, col:Color):
	var n=(c-a).cross(b-a).normalized()
	if n.length_squared()<0.001: n=U
	var i0=_verts.size()
	_v(a, n, col); _v(b, n, col); _v(c, n, col)
	_idx.append_array([i0, i0+1, i0+2])

func _quad(a:Vector3, b:Vector3, c:Vector3, d:Vector3, col:Color):
	_tri(a, b, c, col); _tri(a, c, d, col)

func _box(c:Vector3, sz:Vector3, rot:Vector3, col:Color):
	var b=Basis.from_euler(rot)
	var hx=sz.x*0.5; var hy=sz.y*0.5; var hz=sz.z*0.5
	var p=[
		c+b*Vector3(-hx,-hy,-hz), c+b*Vector3(hx,-hy,-hz), c+b*Vector3(hx,-hy,hz), c+b*Vector3(-hx,-hy,hz),
		c+b*Vector3(-hx,hy,-hz),  c+b*Vector3(hx,hy,-hz),  c+b*Vector3(hx,hy,hz),  c+b*Vector3(-hx,hy,hz)
	]
	_quad(p[0],p[3],p[2],p[1],col*0.65)
	_quad(p[4],p[5],p[6],p[7],col*1.08)
	_quad(p[0],p[1],p[5],p[4],col*0.85)
	_quad(p[1],p[2],p[6],p[5],col*0.95)
	_quad(p[2],p[3],p[7],p[6],col*0.90)
	_quad(p[3],p[0],p[4],p[7],col*0.78)

func _cyl(a:Vector3, b_:Vector3, ra:float, rb:float, n:int, col:Color):
	var d=(b_-a).normalized()
	if d.length_squared()<0.01: d=U
	var x=d.cross(X if absf(d.x)<0.75 else Z).normalized()
	var z=d.cross(x)
	var pa=[]; var pb=[]
	for i in n:
		var t=TAU*i/n
		var v=x*cos(t)+z*sin(t)
		pa.append(a+v*ra); pb.append(b_+v*rb)
	for i in n:
		var j=(i+1)%n
		_quad(pa[i], pb[i], pb[j], pa[j], col*(0.88+0.12*(i%2)))
	for i in range(1, n-1):
		_tri(pb[0], pb[i+1], pb[i], col*1.08)
		_tri(pa[0], pa[i], pa[i+1], col*0.72)

func _rock(c:Vector3, sz:Vector3, yaw:float, col:Color, sides:int=5):
	var b=Basis(U, yaw)
	var top=c+b*Vector3(-sz.x*0.12, sz.y, sz.z*0.08)
	var bot=c-U*0.09
	var ring=[]
	for i in sides:
		var a=TAU*i/sides
		ring.append(c+b*Vector3(cos(a)*sz.x, sz.y*0.25*(i%2), sin(a)*sz.z))
	for i in sides:
		var j=(i+1)%sides
		_tri(ring[i], ring[j], top, col*(0.92+0.10*(i%2)))
		_quad(bot+b*Vector3(cos(TAU*i/sides)*sz.x*0.9,0,sin(TAU*i/sides)*sz.z*0.9), bot+b*Vector3(cos(TAU*j/sides)*sz.x*0.9,0,sin(TAU*j/sides)*sz.z*0.9), ring[j], ring[i], col*0.74)

func _ring(c:Vector3, rot:Vector3, r_out:float, r_in:float, thick:float, n:int, col:Color):
	var b=Basis.from_euler(rot)
	var h=thick*0.5
	for i in n:
		var a0=TAU*i/n; var a1=TAU*(i+1)/n
		var o0=c+b*Vector3(cos(a0)*r_out, h, sin(a0)*r_out)
		var o1=c+b*Vector3(cos(a1)*r_out, h, sin(a1)*r_out)
		var i0=c+b*Vector3(cos(a0)*r_in, h, sin(a0)*r_in)
		var i1=c+b*Vector3(cos(a1)*r_in, h, sin(a1)*r_in)
		_quad(o0, o1, i1, i0, col)
		_quad(o0-b*Vector3(0,thick,0), o1-b*Vector3(0,thick,0), o1, o0, col*0.80)
		var lower=b.y*thick
		_quad(o0-lower,i0-lower,i1-lower,o1-lower,col*.59)
		_quad(i0,i1,i1-lower,i0-lower,col*.69)

# The broken enamel uses the same die as the camp post. Fold the letter
# and wings into the existing vertex buffer; there is no pickup attached.
func _die(o:Vector3, b:Basis, size:float, low:bool):
	var m=preload("res://alpine_mesh.gd").new()
	preload("res://depot_mail.gd").letter(m,Vector3.ZERO,size,Z,0 if low else 1)
	for i in range(0,m.vertices.size(),3):
		var tint=m.colors[i].lerp(Color("b8905a"),.27)
		var a=o+b*m.vertices[i]
		var c=o+b*m.vertices[i+1]
		var d=o+b*m.vertices[i+2]
		if (d-a).cross(c-a).dot(b.z)<0.:
			_tri(a,d,c,tint)
		else:_tri(a,c,d,tint)

func _board(low:bool):
	var o=Vector3(0.,.227,0.)
	var rot=Vector3(-.26,.14,-.34)
	var b=Basis.from_euler(rot)
	_box(o,Vector3(.76,.308,.067),rot,WOOD_PALE)
	_box(o+b.z*.036,Vector3(.673,.241,.016),rot,BRASS_WORN)
	_box(o+b.z*.046,Vector3(.641,.216,.012),rot,Color("296175"))
	# The dull timber sits in the ballast even on a rising bank.
	for i in [-1.,1.]:
		var foot=o+b*Vector3(i*.221,-.025,-.058)
		_cyl(Vector3(foot.x,-.094,foot.z-.02),foot,.051,.045,5,WOOD_OLD)
		var pin=o+b*Vector3(i*.302,0.,.053)
		_cyl(pin-b.z*.012,pin+b.z*.019,.018,.014,5,BRASS_WORN*1.23)
		for k in (2 if low else 3):
			var q=o+b*Vector3(i*.161,.048-.045*k,.054)
			_box(q,Vector3(.174-.043*k,.018,.009),rot,Color("e7c881") if k!=1 else BRASS_WORN)
			if not low:
				var patina=o+b*Vector3(i*(.076+k*.097),.129*i,.038)
				_cyl(patina-b.x*.036,patina+b.x*.047,.003,.006,4,WOOD_OLD)
	_die(o+b.z*.058,b,.192,low)
	if not low:
		for k in 5:
			_rock(Vector3(.042+k*.048,.028,.066),Vector3(.049,.051+(k%2)*.028,.059),.77*k,SALT_CRUST,4)

func _details(z:int,low:bool):
	match z:
		1:
			# The edges of old dividers, still held by two rivets.
			for i in (2 if low else 3):
				var p=Vector3(.04,.18+i*.16,-.04-i*.04)
				var rot=Vector3(.28,.08,-.22)
				var b=Basis.from_euler(rot)
				_box(p+b.z*.067,Vector3(.487,.039,.021),rot,BRASS_WORN)
				if not low:
					for j in [-1.,1.]:
						var pin=p+b*Vector3(j*.163,0.,.083)
						_cyl(pin-b.z*.017,pin+b.z*.002,.011,.009,5,IRON_DARK)
			_die(Vector3(.052,.423,-.054),Basis.from_euler(Vector3(.28,.08,-.22)),.118,low)
		2:
			# The old brass rain gauge has lost alternate graduations.
			for i in range(5 if low else 9):
				var t=.42+.056*i
				var p=Vector3(.16,-.06,.08).lerp(Vector3(.22,.44,.02),t)+Z*.069
				_box(p,Vector3(.072 if i%3==0 else .036,.012,.012),Vector3(.1,0,-.12),BRASS_WORN*1.16)
			_cyl(Vector3(.22,.449,.02),Vector3(.22,.458,.02),.053,.053,seg_count(low),Color("336473"))
		3:
			# Edges of the ice cap catch pale light along the buckle.
			_rock(Vector3(.068,.025,.202),Vector3(.149,.222,.131),.55,ICE_LIGHT,5)
			if not low:
				_rock(Vector3(.266,.012,.11),Vector3(.094,.132,.102),.17,ICE_BLOCK,4)
				_cyl(Vector3(.065,.286,.19),Vector3(.121,.362,.182),.022,.018,6,BRASS_WORN)
		4:
			_ring(Vector3(.02,.235,-.026),Vector3(-.12,0,-.14),.076,.038,.026,6,BRASS_WORN)
			if not low:
				for i in 3:_cyl(Vector3(.07,.103+i*.022,.204),Vector3(.135,.177,.124),.012,.022,5,WAX_OLD*.9)
		5:
			for i in 2:_ring(Vector3(.075,.512+i*.083,-.061),Vector3(-.109,0,-.126),.055,.033,.039,6,BRASS_WORN)
			if not low:_die(Vector3(.233,.624,-.022),Basis.from_euler(Vector3(.12,-.18,-.24)),.096,true)
		6:
			_ring(Vector3(.061,.535,.036),Vector3(.11,0,-.15),.116,.085,.044,seg_count(low),IRON_RUST)
			_cyl(Vector3(.096,.313,.122),Vector3(.245,.161,.016),.024,.022,5,WOOD_PALE)
			if not low:_cyl(Vector3(.245,.161,.016),Vector3(.157,.045,.171),.022,.018,5,WOOD_PALE)
		7:
			var rot=Vector3(.14,.22,-.26)
			var b=Basis.from_euler(rot)
			var mark=Vector3(-.04,.28,0.)
			_box(mark+b.y*.198,Vector3(.166,.108,.123),rot,CLOTH_FADED)
			_die(mark+b.y*.198+b.z*.069,b,.129,low)
			for i in 4:
				_box(mark+b*Vector3(-.008,.092-i*.049,.057),Vector3(.095 if i%2==0 else .058,.01,.007),rot,WOOD_PALE)
			_box(mark+b.y*.348,Vector3(.162,.027,.116),rot,WOOD_PALE*.94)
		8:
			var rot=Vector3(.38,.12,-.24)
			var b=Basis.from_euler(rot)
			_box(Vector3(0.,.22,0.)+b.z*.087,Vector3(.675,.034,.03),rot,BRASS_WORN*.84)
			if not low:
				for i in 3:
					_cyl(Vector3(-.168+.09*i,.112,.135),Vector3(-.172+.09*i,.207,.164),.029,.038,6,Color("b18c52"))
					_cyl(Vector3(-.172+.09*i,.199,.164),Vector3(-.172+.09*i,.234,.164),.072,.027,6,Color("955039"))
		9:
			var rot=Vector3(-.28,-.32,-.22)
			var b=Basis.from_euler(rot)
			var hinge=Vector3(.14,.30,.06)
			_die(hinge+b.z*.027,b,.184,low)
			for i in [-1.,1.]:
				_box(hinge+b*Vector3(.0,i*.138,.022),Vector3(.216,.016,.018),rot,BRASS_WORN*.84)
		10:
			var c=Vector3(.03,.44,.06)
			var rot=Vector3(1.22,.24,-.32)
			var b=Basis.from_euler(rot)
			_cyl(c-b.y*.091,c+b.y*.097,.064,.058,seg_count(low),BRASS_WORN)
			for k in 3:
				var t=TAU*(k+.48)/3.
				var d=b*Vector3(cos(t)*.173,0.,sin(t)*.173)
				_cyl(c,c+d,.016,.019,4,IRON_RUST)
			_cyl(c+b.y*.067,c+b.y*.108,.034,.027,5,IRON_DARK)

func seg_count(low:bool)->int:
	return 6 if low else 9

func model(zone:int, low:bool=false)->ArrayMesh:
	_verts.clear(); _norms.clear(); _cols.clear(); _idx.clear()
	var z=clampi(zone, 0, 10)
	var seg=5 if low else 7

	match z:
		0: # 00 晴潮海岸: 潮线下带铜钉的破船名板（半埋入盐沙中，斜插不可站）
			_rock(Vector3(-0.18, 0.0, 0.08), Vector3(0.28, 0.14, 0.24), 0.3, SALT_CRUST, 5)
			_rock(Vector3(0.22, 0.0, -0.06), Vector3(0.22, 0.11, 0.20), 1.2, STONE_WARM, 5)
			_board(low)

		1: # 01 琥珀断崖: 岩缝里留下的磨平旧分拣架（斜靠岩块，断木槽）
			_rock(Vector3(-0.24, 0.0, -0.05), Vector3(0.26, 0.26, 0.24), 0.4, Color("7e4c3a"), 5)
			_rock(Vector3(0.24, 0.0, 0.06), Vector3(0.22, 0.18, 0.20), 1.4, Color("633b30"), 5)
			# Leaning weathered sorting rack frame (non-horizontal)
			_cyl(Vector3(-0.22, -0.10, -0.02), Vector3(-0.14, 0.68, -0.16), 0.035, 0.028, seg, WOOD_OLD)
			_cyl(Vector3(0.22, -0.10, 0.04), Vector3(0.28, 0.54, -0.10), 0.035, 0.026, seg, WOOD_OLD)
			for i in (2 if low else 3):
				var h=0.18+i*0.16
				_box(Vector3(0.04, h, -0.04-i*0.04), Vector3(0.50, 0.03, 0.14), Vector3(0.28, 0.08, -0.22), WOOD_PALE if i%2==0 else WOOD_OLD)
			if not low:
				_box(Vector3(-0.04, 0.37, -0.06), Vector3(0.025, 0.14, 0.12), Vector3(0.28, 0.08, -0.22), WOOD_OLD)
				_box(Vector3(0.14, 0.33, -0.07), Vector3(0.025, 0.14, 0.12), Vector3(0.28, 0.08, -0.22), WOOD_OLD)

		2: # 02 紫晶雨谷: 长满苔藓的歪斜铁雨量筒与里程石桩
			_rock(Vector3(0.0, 0.0, 0.0), Vector3(0.36, 0.18, 0.32), 0.6, STONE_SLATE, 6)
			_cyl(Vector3(-0.10, -0.10, 0.02), Vector3(-0.02, 0.64, -0.06), 0.095, 0.065, seg, STONE_SLATE*0.9)
			_cyl(Vector3(0.16, -0.06, 0.08), Vector3(0.22, 0.44, 0.02), 0.065, 0.072, seg, IRON_RUST)
			_ring(Vector3(0.22, 0.44, 0.02), Vector3(0.18, 0.0, -0.14), 0.085, 0.058, 0.03, seg, BRASS_WORN)
			if not low:
				for k in 4:
					_rock(Vector3(-0.14+k*0.09, 0.16+0.04*(k%2), 0.08), Vector3(0.09, 0.06, 0.08), k*0.9, MOSS_OLD, 4)

		3: # 03 白鲸冰脊: 冻在尖棱蓝冰块里的古铜邮袋搭扣与半截皮带
			_rock(Vector3(0.0, 0.0, 0.0), Vector3(0.42, 0.56, 0.34), 0.5, ICE_BLOCK, 6)
			_rock(Vector3(-0.22, 0.0, 0.12), Vector3(0.22, 0.32, 0.20), 1.3, ICE_LIGHT, 5)
			# Frozen brass buckle + torn leather strap peeking from sloped ice facet
			_box(Vector3(0.06, 0.30, 0.14), Vector3(0.26, 0.055, 0.09), Vector3(0.32, -0.25, -0.45), LEATHER_OLD)
			_ring(Vector3(0.12, 0.38, 0.18), Vector3(0.95, 0.2, -0.35), 0.095, 0.058, 0.032, seg, BRASS_WORN)
			if not low:
				_cyl(Vector3(0.08, 0.34, 0.18), Vector3(0.16, 0.42, 0.20), 0.014, 0.012, 5, BRASS_WORN*1.1)
				_rock(Vector3(0.24, 0.0, -0.08), Vector3(0.18, 0.22, 0.16), 2.1, ICE_LIGHT, 5)

		4: # 04 夜灯天阶: 倾裂的旧路灯石座、弯铁挂钩与凝固残蜡
			_rock(Vector3(0.0, 0.0, 0.0), Vector3(0.36, 0.22, 0.34), 0.2, STONE_SLATE, 6)
			_cyl(Vector3(0.0, -0.08, 0.0), Vector3(0.08, 0.58, -0.06), 0.042, 0.030, seg, IRON_DARK)
			_cyl(Vector3(0.08, 0.58, -0.06), Vector3(0.26, 0.68, 0.06), 0.026, 0.022, seg, IRON_DARK)
			_cyl(Vector3(0.26, 0.68, 0.06), Vector3(0.28, 0.54, 0.10), 0.020, 0.015, 5, BRASS_WORN)
			# Melted wax puddle on stone step
			_rock(Vector3(0.14, 0.14, 0.12), Vector3(0.12, 0.045, 0.10), 0.7, WAX_OLD, 5)
			if not low:
				_ring(Vector3(0.28, 0.52, 0.10), Vector3(0.4, 0.2, 0.3), 0.055, 0.032, 0.02, 6, BRASS_WORN)

		5: # 05 朝阳之巅: 乱石堆压住的斜风向标木桩与褪色残布条
			for k in (3 if low else 5):
				var a=TAU*k/5.0+0.3
				_rock(Vector3(cos(a)*0.22, 0.0, sin(a)*0.20), Vector3(0.18, 0.14+0.03*(k%2), 0.16), a, STONE_WARM, 5)
			_cyl(Vector3(0.0, -0.10, 0.0), Vector3(0.10, 0.74, -0.08), 0.042, 0.028, seg, WOOD_PALE)
			# Torn wind-bent pennant strips (angled downwind, not upright UI sign)
			_box(Vector3(0.24, 0.62, -0.04), Vector3(0.32, 0.075, 0.015), Vector3(0.12, -0.18, -0.24), CLOTH_FADED)
			if not low:
				_box(Vector3(0.20, 0.52, -0.02), Vector3(0.24, 0.055, 0.014), Vector3(0.18, -0.25, -0.32), WAX_OLD)
				_cyl(Vector3(0.06, 0.68, -0.07), Vector3(0.18, 0.70, -0.05), 0.016, 0.012, 5, BRASS_WORN)

		6: # 06 海蚀群岛: 盐渍系船旧木桩与断麻绳圈、铜铆钉
			_rock(Vector3(0.0, 0.0, 0.0), Vector3(0.40, 0.14, 0.36), 0.8, STONE_SLATE, 6)
			_cyl(Vector3(-0.04, -0.10, 0.0), Vector3(0.06, 0.58, 0.04), 0.12, 0.095, seg, WOOD_PALE*0.92)
			# Beveled worn dome cap so it never looks flat/standable
			_cyl(Vector3(0.06, 0.58, 0.04), Vector3(0.09, 0.66, 0.05), 0.095, 0.03, seg, SALT_CRUST)
			_ring(Vector3(0.02, 0.28, 0.02), Vector3(0.18, 0.0, -0.15), 0.155, 0.11, 0.045, seg, Color("9a7e56"))
			if not low:
				_ring(Vector3(0.03, 0.35, 0.02), Vector3(0.14, 0.0, -0.12), 0.145, 0.105, 0.04, seg, Color("ad9166"))
				_cyl(Vector3(-0.04, 0.44, 0.10), Vector3(-0.04, 0.44, 0.15), 0.02, 0.016, 5, BRASS_WORN)

		7: # 07 赤岩荒漠: 晒裂倾斜的旧木里程桩、风蚀刻痕与红沙坡
			_rock(Vector3(0.12, 0.0, 0.04), Vector3(0.38, 0.16, 0.32), 0.4, Color("c78446"), 5)
			_box(Vector3(-0.04, 0.28, 0.0), Vector3(0.15, 0.72, 0.11), Vector3(0.14, 0.22, -0.26), WOOD_OLD)
			# Weathered faded red-painted distance band + split splinter
			if not low:
				_box(Vector3(0.18, 0.08, 0.12), Vector3(0.28, 0.05, 0.08), Vector3(0.08, 0.65, 0.15), WOOD_PALE)

		8: # 08 巨菌密林: 被菌根半吞没的旧木邮槽
			_rock(Vector3(0.0, 0.0, 0.0), Vector3(0.42, 0.16, 0.34), 0.5, MOSS_OLD, 6)
			# Tilted half-buried hollowed cedar chute trough (V-shaped, never flat)
			_box(Vector3(0.0, 0.22, 0.0), Vector3(0.70, 0.04, 0.18), Vector3(0.38, 0.12, -0.24), WOOD_OLD)
			_box(Vector3(0.0, 0.26, -0.09), Vector3(0.70, 0.14, 0.035), Vector3(0.38, 0.12, -0.24), WOOD_PALE)
			# Curling fungal roots wrapping over the trough
			for k in (2 if low else 4):
				var ox=-0.22+k*0.16
				_cyl(Vector3(ox, -0.08, 0.22), Vector3(ox+0.04, 0.34, -0.04), 0.048, 0.026, seg, FUNGI_ROOT)
				_cyl(Vector3(ox+0.04, 0.34, -0.04), Vector3(ox+0.08, 0.12, -0.22), 0.026, 0.018, 5, FUNGI_ROOT*0.88)

		9: # 09 熔火山谷: 高温烤弯的铸铁路标牌卡在焦黑玄武岩缝里
			_rock(Vector3(-0.18, 0.0, 0.02), Vector3(0.28, 0.24, 0.24), 0.3, WOOD_CHAR, 5)
			_rock(Vector3(0.20, 0.0, -0.04), Vector3(0.24, 0.19, 0.22), 1.5, IRON_DARK, 5)
			# Heat-warped cast-iron route plate (two angled halves)
			_box(Vector3(-0.08, 0.34, 0.0), Vector3(0.32, 0.38, 0.04), Vector3(-0.18, 0.18, -0.15), IRON_RUST)
			_box(Vector3(0.14, 0.30, 0.06), Vector3(0.28, 0.34, 0.04), Vector3(-0.28, -0.32, -0.22), IRON_DARK)
			if not low:
				_ring(Vector3(-0.06, 0.38, 0.04), Vector3(1.38, 0.18, -0.15), 0.08, 0.05, 0.02, 6, BRASS_WORN*0.8)

		10: # 10 雷暴浮峰: 跨峡旧缆残损绞轮与断缆轴架（压在青石下，绝不仿现役绳锚）
			_rock(Vector3(-0.14, 0.0, -0.06), Vector3(0.34, 0.22, 0.30), 0.4, STONE_SLATE, 6)
			# Leaning A-frame iron bracket
			_cyl(Vector3(-0.20, -0.10, 0.06), Vector3(0.02, 0.56, 0.0), 0.036, 0.026, seg, IRON_DARK)
			_cyl(Vector3(0.22, -0.10, 0.08), Vector3(0.04, 0.54, 0.02), 0.036, 0.026, seg, IRON_DARK)
			# Tilted antique winch wheel
			_ring(Vector3(0.03, 0.44, 0.06), Vector3(1.22, 0.24, -0.32), 0.20, 0.135, 0.045, seg+2, BRASS_WORN*0.88)
			_cyl(Vector3(-0.04, 0.44, 0.02), Vector3(0.10, 0.44, 0.12), 0.045, 0.045, 5, IRON_RUST)
			if not low:
				for k in 3:
					var a=TAU*k/3.0
					_cyl(Vector3(0.03, 0.44, 0.06), Vector3(0.03+cos(a)*0.16, 0.44+sin(a)*0.15, 0.08), 0.018, 0.016, 4, IRON_RUST)

	_details(z,low)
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
