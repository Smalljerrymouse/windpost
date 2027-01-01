extends RefCounted
## Handcrafted Biome Camp Emblems, Summit Lighthouse Beacon & Opening Beach Frog Footprints.
## Zero extra draw calls: all geometry bakes cleanly into existing station/shore batches.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WOOD=Color("7b4a34")
const LACQUER=Color("59292b")
const RED=Color("d94532")
const VERMILION=Color("cf3e2c")
const BRASS=Color("c98e42")
const GOLD=Color("ffc859")
const INK=Color("263147")
const SLATE=Color("4c566b")
const PALE=Color("fff4cf")
const CREAM=Color("f7ecd2")

static func _fluted_shaft(m, a:Vector3, b:Vector3, ra:float, rb:float, base_col:Color, hi_col:Color, ribs:int=12):
	# Sculpted ribbed saguaro cactus shaft with alternating deep grooves & sunlit ridges
	var dir=(b-a).normalized()
	var ax=dir.cross(X if absf(dir.x)<0.8 else Z).normalized()
	var az=dir.cross(ax)
	var mid=a.lerp(b, 0.52)
	var rm=lerpf(ra, rb, 0.45)*1.05
	var cap=b+dir*(rb*0.65)
	for i in ribs:
		var t0=TAU*float(i)/ribs
		var t1=TAU*float(i+1)/ribs
		var w0=0.84 if i%2==1 else 1.04
		var w1=0.84 if (i+1)%2==1 else 1.04
		var d0=ax*cos(t0)+az*sin(t0)
		var d1=ax*cos(t1)+az*sin(t1)
		var s0=0.88+0.16*d0.dot(Vector3(0.65, 0.4, 0.4))
		var s1=0.88+0.16*d1.dot(Vector3(0.65, 0.4, 0.4))
		var c0=(base_col*0.76 if i%2==1 else base_col.lerp(hi_col, 0.42))*s0
		var c1=(base_col*0.76 if (i+1)%2==1 else base_col.lerp(hi_col, 0.42))*s1
		var p0=a+d0*(ra*w0); var p1=a+d1*(ra*w1)
		var m0=mid+d0*(rm*w0); var m1=mid+d1*(rm*w1)
		var q0=b+d0*(rb*w0); var q1=b+d1*(rb*w1)
		m.band(p0, p1, m1, m0, c0*0.84, c1)
		m.band(m0, m1, q1, q0, c0, c1*1.08)
		m.wash(q0, q1, cap, c0*1.06, c1*1.06, hi_col*1.12)

static func _cactus_bloom(m, top:Vector3, sc:float, c_out:Color, c_in:Color):
	# Layered cupped desert blossom crown + golden stamen dome
	for k in 6:
		var a=k*TAU/6.0+0.25
		var d=Vector3(cos(a), 0.0, sin(a))
		var side=d.cross(U)
		var pm=top+d*(0.085*sc)+U*(0.048*sc)
		var pt=top+d*(0.155*sc)+U*(0.036*sc)
		m.band(top-side*(0.025*sc), top+side*(0.025*sc), pm+side*(0.046*sc), pm-side*(0.046*sc), c_out*0.85, c_out)
		m.wash(pm-side*(0.046*sc), pm+side*(0.046*sc), pt, c_out, c_out, c_in)
		var ai=a+TAU/12.0
		var di=Vector3(cos(ai), 0.0, sin(ai))
		var sidei=di.cross(U)
		var it=top+di*(0.095*sc)+U*(0.082*sc)
		m.wash(top-sidei*(0.022*sc), top+sidei*(0.022*sc), it, c_in*0.92, c_in*0.92, PALE)
	m.stone(top+U*(0.042*sc), Vector3(0.046, 0.034, 0.046)*sc, GOLD, 6, 0.3, 0.94)

static func cactus(m, p:Vector3, h:float):
	var jade=Color("447c55")
	var herb=Color("85b557")
	var dry=Color("9e6b48")
	# Terracotta stone & desert pebble footing
	for k in 5:
		var a=k*1.25+0.4
		var q=p+Vector3(cos(a)*0.31, 0.04, sin(a)*0.29)
		m.stone(q, Vector3(0.14, 0.08, 0.12)*(0.8+0.3*(k%2)), dry.lerp(Color("c9956b"), 0.3*(k%2)), 6, a, 0.78)
	var high=p+U*(0.76*h)
	_fluted_shaft(m, p-U*0.04, high, 0.255, 0.21, jade, herb, 12)
	# Subtle golden areole spine tufts along main ridges
	for j in 6:
		var a=float(j)*1.047
		var ry=p.y+h*(0.18+0.1*j)
		var d=Vector3(cos(a), 0.0, sin(a))
		var q=Vector3(p.x, ry, p.z)+d*0.235
		m.tri(q-U*0.014, q+U*0.014, q+d*0.045+U*0.018, PALE)
	_cactus_bloom(m, high+U*0.13, 1.05, Color("f06543"), GOLD)
	# Two gracefully curved ribbed arms with cupped crown flowers
	for side in [-1, 1]:
		var root=p+U*(h*(0.31+side*0.085))
		var elbow=root+X*(side*0.44)+Z*(side*0.11)+U*0.10
		var shoulder=elbow+X*(side*0.12)+U*0.12
		var tip=shoulder+U*(0.36+0.14*side)
		_fluted_shaft(m, root-X*(side*0.06), elbow, 0.165, 0.14, jade, herb, 10)
		m.stone(elbow+U*0.04, Vector3(0.15, 0.145, 0.145), jade.lerp(herb, 0.25), 8, float(side), 0.86)
		_fluted_shaft(m, shoulder-U*0.06, tip, 0.145, 0.118, jade, herb, 10)
		_cactus_bloom(m, tip+U*0.08, 0.92, RED if side==1 else Color("f28b30"), GOLD if side==1 else PALE)

static func _crystal_prism(m, base:Vector3, axis:Vector3, r_base:float, r_mid:float, col_lo:Color, col_hi:Color, sides:int=6):
	var len_v=axis.length()
	var dir=axis/maxf(0.001, len_v)
	var ax=dir.cross(X if absf(dir.x)<0.8 else Z).normalized()
	var az=dir.cross(ax)
	var collar=base+dir*(len_v*0.74)
	var apex=base+axis
	for i in sides:
		var t0=TAU*float(i)/sides
		var t1=TAU*float(i+1)/sides
		var d0=ax*cos(t0)+az*sin(t0)
		var d1=ax*cos(t1)+az*sin(t1)
		var f=0.78+0.28*maxf(0.0, (d0+d1).normalized().dot(Vector3(0.55, 0.55, 0.45)))
		var c_b=col_lo*f
		var c_m=col_hi*f
		var c_t=col_hi.lerp(Color("f4ffff"), 0.55)
		m.band(base+d0*r_base, base+d1*r_base, collar+d1*r_mid, collar+d0*r_mid, c_b, c_m)
		m.wash(collar+d0*r_mid, collar+d1*r_mid, apex, c_m*1.06, c_m*1.12, c_t)

static func crystals(m, p:Vector3, h:float, lantern_cb:Callable):
	# Sculpted slate-quartz geode rock matrix base
	for k in 6:
		var a=k*1.047+0.3
		var q=p+Vector3(cos(a)*0.36, 0.08, sin(a)*0.34)
		m.stone(q, Vector3(0.24, 0.16, 0.21)*(0.8+0.3*(k%2)), Color("383454").lerp(Color("524d78"), 0.35*(k%2)), 6, a, 0.72)
	m.stone(p+U*0.10, Vector3(0.42, 0.20, 0.38), Color("2c2845"), 7, 0.2, 0.70)
	# Seven asymmetric translucent-look hexagonal prisms (main aquamarine spire + violet/rose clusters)
	var specs=[
		[Vector3(0.04, 0.05, -0.02), Vector3(0.09, h*0.86, -0.06), 0.26, 0.19, Color("1d85a8"), Color("72f0ff")],
		[Vector3(-0.24, 0.02, 0.14), Vector3(-0.26, h*0.64, 0.15), 0.21, 0.15, Color("5a38a8"), Color("b78aff")],
		[Vector3(0.25, 0.02, 0.18),  Vector3(0.29, h*0.56, 0.22),  0.18, 0.13, Color("9c438a"), Color("ffa8dc")],
		[Vector3(-0.14, 0.02, -0.25),Vector3(-0.22, h*0.50, -0.28),0.17, 0.12, Color("3c5eb8"), Color("94d8ff")],
		[Vector3(0.22, 0.0, -0.22),  Vector3(0.32, h*0.38, -0.24), 0.13, 0.09, Color("6842b5"), Color("ccadff")],
		[Vector3(-0.34, 0.0, -0.06), Vector3(-0.38, h*0.32, -0.04),0.12, 0.08, Color("248aa6"), Color("96f7ff")],
		[Vector3(0.02, 0.0, 0.32),   Vector3(0.04, h*0.30, 0.36),  0.11, 0.07, Color("a8529a"), Color("ffbee6")]
	]
	for idx in specs.size():
		var sp=specs[idx]
		var base=p+sp[0]
		_crystal_prism(m, base, sp[1], sp[2], sp[3], sp[4], sp[5], 6)
		if idx==0 and lantern_cb.is_valid():
			lantern_cb.call(base+sp[1]*0.78, Color("72f0ff"))

static func lantern_shrine(m, p:Vector3, h:float, lantern_cb:Callable):
	# Carved tiered blue-slate stone plinth
	m.pole(p-U*0.03, p+U*0.18, 0.32, 0.27, SLATE, 8, true, 0.78)
	m.pole(p+U*0.18, p+U*0.32, 0.24, 0.19, SLATE.lightened(0.14), 8, true, 0.85)
	# Lacquered timber post with brass collar rings
	var arch=p+U*h
	m.pole(p+U*0.28, arch, 0.105, 0.078, LACQUER, 8, false, 0.82)
	for ry in [0.34, 0.42, h-0.36, h-0.14]:
		m.pole(p+U*ry, p+U*(ry+0.055), 0.118, 0.118, BRASS, 8, true, 0.90)
	# Curved upturned pagoda crossbeam with gilded wing finials
	var bar=arch-U*0.20
	for side in [-1, 1]:
		var s=float(side)
		var b0=bar
		var b1=bar+X*(s*0.58)+U*0.02
		var b2=bar+X*(s*0.86)+U*0.15
		m.pole(b0, b1, 0.082, 0.068, INK, 6, false, 0.84)
		m.pole(b1, b2, 0.068, 0.032, VERMILION, 6, true, 0.90)
		m.stone(b2+X*(s*0.03)+U*0.02, Vector3(0.052, 0.052, 0.052), GOLD, 6, s, 0.94)
		# Curved eaves brace under beam
		m.pole(bar-U*0.26, bar+X*(s*0.32)-U*0.02, 0.036, 0.028, LACQUER, 5, false, 0.84)
	# Ornate tiered pavilion finial on top of post
	m.pole(arch-U*0.08, arch+U*0.04, 0.24, 0.16, INK, 8, false, 0.84)
	m.pole(arch+U*0.04, arch+U*0.22, 0.28, 0.05, VERMILION, 8, false, 0.88)
	m.pole(arch+U*0.22, arch+U*0.38, 0.055, 0.0, GOLD, 6, false, 0.96)
	# Twin octagonal palace silk lanterns with ribs, upturned roof caps & crimson tassels
	for side in [-1, 1]:
		var q=bar+X*(side*0.60)+U*0.02
		var head=q-U*(0.24+0.07*side)
		m.pole(q, head+U*0.06, 0.018, 0.018, BRASS, 5, false, 0.92)
		# Tiered pagoda lantern hood
		m.pole(head+U*0.05, head+U*0.14, 0.19, 0.07, VERMILION, 8, false, 0.88)
		m.pole(head, head+U*0.06, 0.25, 0.19, INK, 8, false, 0.84)
		# Glowing warm-parchment octagonal lantern belly
		m.pole(head-U*0.12, head, 0.185, 0.155, Color("ffbe4f"), 8, false, 0.96)
		m.pole(head-U*0.34, head-U*0.12, 0.205, 0.185, Color("fff6a8"), 8, false, 1.00)
		m.pole(head-U*0.48, head-U*0.34, 0.145, 0.205, Color("ff9f38"), 8, false, 0.94)
		# Four dark lacquered frame ribs hugging the lantern glass
		for k in 4:
			var a=k*PI*0.5+0.35
			var rd=Vector3(cos(a), 0.0, sin(a))*0.208
			m.pole(head-U*0.47+rd*0.72, head+rd*0.76, 0.014, 0.014, INK, 4, false, 0.84)
		# Brass base collar + crimson silk tassel
		m.pole(head-U*0.53, head-U*0.47, 0.13, 0.15, BRASS, 8, true, 0.90)
		m.pole(head-U*0.74, head-U*0.53, 0.032, 0.052, VERMILION, 6, false, 0.88)
		m.pole(head-U*0.79, head-U*0.73, 0.016, 0.034, GOLD, 6, false, 0.95)
		if lantern_cb.is_valid():
			lantern_cb.call(head-U*0.24, GOLD)

static func bell_shrine(m, p:Vector3, h:float):
	# Carved alpine stone pedestal
	m.pole(p-U*0.03, p+U*0.22, 0.34, 0.26, Color("8a7c8c"), 8, true, 0.82)
	m.pole(p+U*0.22, p+U*0.34, 0.23, 0.19, Color("b8a8b5"), 8, true, 0.88)
	# Vermilion shrine pillar with gilt bands & lotus finial spire
	var tip=p+U*h
	m.pole(p+U*0.30, tip, 0.145, 0.095, VERMILION, 8, false, 0.86)
	for ry in [0.42, 0.56, h-0.38]:
		m.pole(p+U*ry, p+U*(ry+0.065), 0.165, 0.165, BRASS, 8, true, 0.92)
	m.pole(tip-U*0.04, tip+U*0.14, 0.19, 0.08, GOLD, 8, false, 0.94)
	m.pole(tip+U*0.14, tip+U*0.42, 0.075, 0.0, PALE, 8, false, 0.98)
	# Arched crossbeam with upturned gilded tips
	for side in [-1, 1]:
		var s=float(side)
		var b0=tip-U*0.15
		var b1=b0+X*(s*0.54)+U*0.03
		var b2=b0+X*(s*0.76)+U*0.14
		m.pole(b0, b1, 0.072, 0.058, WOOD, 6, false, 0.86)
		m.pole(b1, b2, 0.058, 0.026, BRASS, 6, true, 0.94)
		# Cast-bronze alpine bell with flared skirt & waist relief ring
		var q=b1-U*0.04
		m.pole(q, q-U*0.12, 0.022, 0.022, BRASS, 5, false, 0.92)
		var bell=q-U*0.12
		m.pole(bell, bell-U*0.18, 0.078, 0.135, Color("b87d39"), 8, false, 0.86)
		m.pole(bell-U*0.18, bell-U*0.36, 0.135, 0.198, GOLD, 8, false, 0.92)
		m.pole(bell-U*0.36, bell-U*0.42, 0.215, 0.218, BRASS, 8, false, 0.90)
		m.stone(bell-U*0.44, Vector3.ONE*0.068, PALE, 6, s, 0.95)
		# Flowing 4-segment S-curved prayer ribbon with golden hem
		var prev=bell-U*0.49
		var rw=0.078
		for seg in 4:
			var t0=float(seg)/4.0
			var t1=float(seg+1)/4.0
			var next=bell-U*(0.49+1.16*t1)+Vector3(0.22*sin(t1*PI*1.3+s*0.5)+0.16*t1, 0.0, 0.14*t1+0.07*cos(t1*PI*2.0))
			var col_a=CREAM.lerp(PALE, t0)
			var col_b=PALE.lerp(Color("ffdba0"), t1)
			m.band(prev-X*rw, prev+X*rw, next+X*rw, next-X*rw, col_a, col_b)
			if seg==3:
				m.band(next-X*rw, next+X*rw, next+X*rw-U*0.07, next-X*rw-U*0.07, GOLD, VERMILION)
			prev=next

static func beacon(m, p:Vector3, h:float):
	# Handcrafted nautical-postal summit lighthouse
	# 1. Stepped octagonal stone masonry plinth + arched timber entry trim
	m.pole(p-U*0.08, p+U*(h*0.11), h*0.24, h*0.22, SLATE, 8, true, 0.80)
	m.pole(p+U*(h*0.11), p+U*(h*0.16), h*0.21, h*0.185, SLATE.lightened(0.16), 8, true, 0.86)
	m.box(p+Z*(h*0.185)+U*(h*0.08), Vector3(h*0.09, h*0.14, h*0.045), WOOD, 0.0)
	# 2. Tapered cream-and-vermilion striped lighthouse shaft
	m.pole(p+U*(h*0.15), p+U*(h*0.69), h*0.182, h*0.106, CREAM, 10, false, 0.88)
	for j in [1, 3, 5]:
		var ya=0.15+float(j)*0.085
		var yb=ya+0.085
		var ra=lerpf(h*0.185, h*0.109, (ya-0.15)/0.54)
		var rb=lerpf(h*0.185, h*0.109, (yb-0.15)/0.54)
		m.pole(p+U*(h*ya), p+U*(h*yb), ra, rb, VERMILION, 10, false, 0.88)
	# 3. Cantilevered gallery deck with iron brackets & railing ring
	var deck_y=h*0.69
	m.pole(p+U*(deck_y-h*0.03), p+U*(deck_y+h*0.025), h*0.125, h*0.195, INK, 10, true, 0.82)
	m.pole(p+U*(deck_y+h*0.025), p+U*(deck_y+h*0.042), h*0.198, h*0.198, BRASS, 10, false, 0.90)
	for k in 8:
		var a=k*TAU/8.0
		var d=Vector3(cos(a), 0.0, sin(a))
		var post_b=p+d*(h*0.182)+U*(deck_y+h*0.03)
		m.pole(post_b, post_b+U*(h*0.072), 0.024, 0.022, INK, 4, false, 0.84)
		var a_next=(k+1)*TAU/8.0
		var d_next=Vector3(cos(a_next), 0.0, sin(a_next))
		m.pole(post_b+U*(h*0.068), p+d_next*(h*0.182)+U*(deck_y+h*0.098), 0.018, 0.018, BRASS, 4, false, 0.92)
	# 4. Glowing golden Fresnel lantern room + 6 brass mullions
	m.pole(p+U*(deck_y+h*0.03), p+U*(h*0.87), h*0.112, h*0.112, Color("fff8a8"), 10, false, 1.00)
	for k in 6:
		var a=k*TAU/6.0
		var x=p+Vector3(cos(a), 0.0, sin(a))*(h*0.116)
		m.pole(x+U*(deck_y+h*0.03), x+U*(h*0.875), 0.032, 0.028, BRASS, 5, false, 0.90)
	# 5. Stepped cupola dome + gilded weathervane spire
	m.pole(p+U*(h*0.87), p+U*(h*0.915), h*0.158, h*0.128, VERMILION, 10, false, 0.88)
	m.pole(p+U*(h*0.915), p+U*(h*0.995), h*0.128, 0.0, Color("2e7d78"), 10, false, 0.90)
	m.pole(p+U*(h*0.99), p+U*(h*1.12), 0.036, 0.012, GOLD, 6, true, 0.96)
	m.stone(p+U*(h*1.04), Vector3(0.065, 0.065, 0.065), GOLD, 6, 0.0, 0.96)

static func frog_print(m, q:Vector3, yaw:float, sand_dark:Color, sand_rim:Color):
	# Cute 3-toed webbed 奶蛙 footprint pressed into the warm beach sand!
	var fwd=Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right=Vector3(cos(yaw), 0.0, -sin(yaw))
	# Subtle sunlit pushed-sand heel rim
	m.disk(q-fwd*0.018+U*0.004, 0.095, 0.115, sand_rim, 8, yaw)
	# Recessed soft rounded frog heel/palm pad
	m.disk(q+U*0.010, 0.066, 0.078, sand_dark, 8, yaw)
	# Three spread webbed frog toes + rounded toe-pads
	for t_cfg in [[-0.58, 0.105, 0.026], [0.0, 0.128, 0.030], [0.58, 0.105, 0.026]]:
		var ang:float=t_cfg[0]
		var reach:float=t_cfg[1]
		var pad_r:float=t_cfg[2]
		var td=(fwd*cos(ang)+right*sin(ang)).normalized()
		var side=td.cross(U)
		var base_t=q+td*0.042+U*0.011
		var tip_t=q+td*reach+U*0.011
		m.band(base_t-side*0.021, base_t+side*0.021, tip_t+side*0.016, tip_t-side*0.016, sand_dark, sand_dark*0.95)
		m.disk(tip_t, pad_r, pad_r*1.08, sand_dark*0.92, 6, yaw+ang)
	# Subtle webbing bridges between the 3 toes
	var tL=q+(fwd*cos(-0.58)+right*sin(-0.58))*0.078+U*0.010
	var tM=q+fwd*0.092+U*0.010
	var tR=q+(fwd*cos(0.58)+right*sin(0.58))*0.078+U*0.010
	m.tri(q+fwd*0.042+U*0.010, tL, tM, sand_dark.lerp(sand_rim, 0.28))
	m.tri(q+fwd*0.042+U*0.010, tM, tR, sand_dark.lerp(sand_rim, 0.28))
