extends RefCounted
## Oldpost Pack A+B Merged (00-10 + 11-class shared solve controls craftsmanship).
## Merges strictly into existing kit.base / kit.moving / kit.seal / kit.done batches (0 extra draw calls).
## Uses an independent local RNG; never mutates kit.rng, kit.offsets, kit.turns, or gameplay values.
## Never draws solved details while unsolved (all solved states live strictly inside kit.done).

const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO

const SALT_MUD=Color("6c685c")
const SALT_RIM=Color("cfc5ad")
const SHELL_IN=Color("f4d3ba")
const SHELL_DEEP=Color("9e4b49")
const FAULT_DARK=Color("38141d")
const FAULT_RIM=Color("683430")
const FAULT_ROCK=Color("584440")
const MOSS_DARK=Color("2f5146")
const RIB_TENSE=Color("6c2a6b")
const ICE_ROOT=Color("c5e4f5")
const ICE_CORE=Color("2e8eb8")
const ICE_FRAC=Color("9df2ff")
const ROPE_OLD=Color("8c6c46")
const LEAF_DRY=Color("b69357")
const TIDE_WET=Color("274f5c")
const TIDE_SHELL=Color("dfd6c1")
const SAND_CRUST=Color("bf7d38")
const SAND_LIP=Color("7b4422")
const THORN_DARK=Color("5c1f3f")
const THORN_WRAP=Color("755b3c")
const SULFUR_LIP=Color("d9b85c")
const VENT_CHAR=Color("3b2930")
const CERAMIC=Color("d4e2ea")
const SCORCH=Color("2a2930")
const BRASS_WORN=Color("b3883c")
const IRON_WORN=Color("42505c")
const LEATHER_OLD=Color("6e442c")

static func dress(kit, data, _ridge):
	var lrng=RandomNumberGenerator.new()
	lrng.seed=int(data.seed)^0x4F5041
	_dress_shared_control(kit, lrng)
	match int(kit.kind):
		0: _dress_shells(kit, lrng)
		1: _dress_fault(kit, lrng)
		2: _dress_toadstool(kit, lrng)
		3: _dress_ice(kit, lrng)
		4: _dress_moths(kit, lrng)
		5: _dress_wind(kit, lrng)
		6: _dress_tide(kit, lrng)
		7: _dress_sands(kit, lrng)
		8: _dress_brambles(kit, lrng)
		9: _dress_geyser(kit, lrng)
		10: _dress_rod(kit, lrng)

static func _dress_shared_control(kit, _lrng:RandomNumberGenerator):
	# 11-class shared solve control craft:
	# Neutral base cleat on kit.base; latched brass clasp on kit.seal (unsolved);
	# unlatched relaxed clasp + neatly coiled slack rope on kit.done (solved ONLY!).
	var at=kit.root
	var hub=at+U*0.54
	# Weathered iron collar & cleat lug on post base (neutral)
	kit.base.hoop(at+U*0.24, X, Z, 0.19, 0.035, IRON_WORN, 8)
	kit.base.box(at+U*0.33+X*0.17, Vector3(0.08, 0.10, 0.05), BRASS_WORN, 0.15)
	# Unsolved control (kit.seal): taut leather strap collar & brass latch pin
	kit.seal.hoop(U*0.04, X, Z, 0.135, 0.032, LEATHER_OLD, 8)
	kit.seal.box(Vector3(0.0, 0.18, 0.075), Vector3(0.09, 0.06, 0.05), BRASS_WORN, 0.0)
	# Solved control (kit.done ONLY): relaxed unlatched loop + coiled slack rope tucked neatly
	kit.done.hoop(-U*0.04, X, Z, 0.21, 0.042, ROPE_OLD, 9)
	kit.done.hoop(U*0.01, X, Z, 0.185, 0.036, ROPE_OLD*1.12, 9)
	kit.done.box(Vector3(0.11, 0.04, 0.08), Vector3(0.08, 0.045, 0.045), BRASS_WORN*0.9, 0.45)

# --- Pack A (00-05) preserved identically ---
static func _dress_shells(kit, lrng:RandomNumberGenerator):
	for i in mini(3, kit.offsets.size()):
		var size=[1.0, 0.71, 0.66][i]
		var p:Vector3=kit.offsets[i]
		var yaw:float=kit.turns[i]
		var basis=Basis(U, yaw)
		var foot_c=p+basis*(Z*0.39*size)
		for k in 6:
			var a=TAU*k/6.0+yaw+0.25
			var rad=(0.48+0.09*(k%2))*size
			var sp=kit.land(foot_c+Vector3(cos(a)*rad, 0.0, sin(a)*rad), 0.012)
			kit.base.stone(sp, Vector3(0.16, 0.055, 0.14)*size, SALT_MUD if k%2==0 else SALT_RIM, 5, a)
			if k%2==1:
				var chip=sp+U*0.032
				kit.base.tri(chip, chip+Vector3(cos(a)*0.09, 0.02, sin(a)*0.09)*size, chip+Vector3(-sin(a)*0.07, 0.01, cos(a)*0.07)*size, SHELL_IN)
		var lid=kit.moving[i]
		var prev_in=O; var prev_lip=O
		for j in 9:
			var t=-1.18+j*0.295
			var d=Vector3(sin(t)*0.58, 0.075, cos(t)*0.92)
			var inner=(d*0.76+U*0.055)*size
			var lip=(d*0.95-U*0.035)*size
			if j>0:
				lid.band(prev_in, inner, lip, prev_lip, SHELL_DEEP, SHELL_IN)
				lid.wash(U*0.04*size, prev_in, inner, SHELL_DEEP*0.85, SHELL_IN, SHELL_IN)
			prev_in=inner; prev_lip=lip
		lid.stone(Vector3(0.0, 0.13, 0.14)*size, Vector3(0.14, 0.06, 0.10)*size, SALT_RIM, 5, lrng.randf())

static func _dress_fault(kit, lrng:RandomNumberGenerator):
	var q=kit.a
	for i in 8:
		var t=(i+1)/8.0
		var nxt=kit.land(kit.a.lerp(kit.b, t)+kit.side*(0.11*sin(1.9*i)))
		var mid=(q+nxt)*0.5
		for sgn in [-1.0, 1.0]:
			var off=kit.side*sgn
			var outer=kit.land(mid+off*0.52, 0.02)
			var shelf=kit.land(mid+off*0.24, 0.11+0.04*sin(i*1.7))
			var inner=kit.land(mid+off*0.06, 0.02)
			kit.base.band(outer-kit.axis*0.18, outer+kit.axis*0.18, shelf+kit.axis*0.15, shelf-kit.axis*0.15, FAULT_ROCK, FAULT_RIM)
			kit.base.band(shelf-kit.axis*0.15, shelf+kit.axis*0.15, inner+kit.axis*0.14, inner-kit.axis*0.14, FAULT_RIM, FAULT_DARK)
			if i%2==0:
				var sc=kit.land(mid+off*0.36, 0.03)
				kit.base.stone(sc, Vector3(0.20, 0.09, 0.16), FAULT_DARK if sgn>0 else FAULT_RIM, 5, lrng.randf())
		q=nxt

static func _dress_toadstool(kit, lrng:RandomNumberGenerator):
	for k in 7:
		var a=TAU*k/7.0+0.15
		var p=kit.land(Vector3(cos(a)*0.34, 0.0, sin(a)*0.34), 0.02)
		kit.base.stone(p, Vector3(0.18, 0.09, 0.16), MOSS_DARK if k%2==0 else Color("4c7258"), 5, a)
	var sack=kit.moving[0]
	for k in 6:
		var a=TAU*k/6.0+0.22
		var d=Vector3(cos(a), 0.0, sin(a))
		var p0=d*0.26+U*0.32; var p1=d*0.66+U*0.76; var p2=d*0.34+U*1.26
		sack.pole(p0, p1, 0.032, 0.042, RIB_TENSE, 4, false)
		sack.pole(p1, p2, 0.042, 0.028, Color("8a3e87"), 4, false)
	sack.hoop(U*1.26, X, Z, 0.34, 0.055, MOSS_DARK, 8)
	lrng.randf()

static func _dress_ice(kit, lrng:RandomNumberGenerator):
	var tip=U*kit.ceiling
	for k in 6:
		var a=TAU*k/6.0+0.3
		var d=Vector3(cos(a), 0.0, sin(a))
		kit.base.crystal(tip+d*0.42+U*0.08, tip+d*0.18-U*(0.38+0.14*(k%2)), 0.16, ICE_ROOT, 5)
	kit.base.hoop(tip-U*0.06, X, Z, 0.62, 0.14, ICE_ROOT, 8)
	var icicle=kit.moving[0]
	icicle.hoop(-U*0.18, X, Z, 0.44, 0.10, ICE_CORE, 7)
	for k in 5:
		var a=TAU*k/5.0+lrng.randf_range(-0.15, 0.15)
		var d=Vector3(cos(a), 0.0, sin(a))
		icicle.crystal(d*0.24-U*0.12, d*0.08-U*(1.15+0.25*(k%2)), 0.11, ICE_FRAC if k%2==0 else ICE_CORE, 4)

static func _dress_moths(kit, lrng:RandomNumberGenerator):
	for k in 3:
		var swarm=kit.moving[k]
		for i in 4:
			var a=TAU*i/4.0+k*0.92
			var d=Vector3(cos(a), 0.0, sin(a))
			var across=d.cross(U)
			var pos=d*(1.05+0.35*i)+U*(0.55+0.32*k)
			for sgn in [-1.0, 1.0]:
				var s=across*sgn
				swarm.blade(pos-d*0.05, pos+s*0.24-d*0.16-U*0.06, d*0.08, Color("7b5f9e"))
				swarm.blade(pos+d*0.04, pos+s*0.31+d*0.12+U*0.11, d*0.09, Color("e6d4b5") if (i+k)%2==0 else Color("a9e5dc"))
	for j in 5:
		var a=TAU*j/5.0+lrng.randf()
		var p=kit.land(Vector3(cos(a)*0.82, 0.0, sin(a)*0.82), 0.02)
		kit.base.stone(p, Vector3(0.14, 0.05, 0.11), MOSS_DARK, 4, a)

static func _dress_wind(kit, lrng:RandomNumberGenerator):
	var mast_top=kit.a+U*1.58
	for sgn in [-1.0, 1.0]:
		var stake=kit.land(kit.a-kit.axis*0.62+kit.side*(0.52*sgn), 0.02)
		kit.base.pole(stake-U*0.06, stake+U*0.18, 0.045, 0.032, ROPE_OLD*0.75, 5)
		kit.base.pole(stake+U*0.14, mast_top-U*0.22, 0.022, 0.018, ROPE_OLD, 4, false)
	for i in 7:
		var u=float(i)/6.0
		var bp=kit.land(kit.a.lerp(kit.b, u)+kit.side*lrng.randf_range(-0.42, 0.42), 0.02)
		kit.base.leaf(bp, bp+kit.axis*0.34+U*0.14, kit.side*0.065, U*0.04, LEAF_DRY if i%2==0 else Color("8b9c67"))
	kit.moving[0].hoop(X*0.06, U, Z, 0.30, 0.04, ROPE_OLD, 8)
	for k in 4:
		var ang=TAU*k/4.0+0.35
		var rim_p=Vector3(1.52, cos(ang)*0.12, sin(ang)*0.12)
		kit.moving[0].blade(rim_p, rim_p+X*0.24+Vector3(0.0, sin(ang)*0.04, cos(ang)*0.04), U*0.03, LEAF_DRY)

# --- Pack B (06-10) ---
static func _dress_tide(kit, lrng:RandomNumberGenerator):
	# 06 回涌潮沟: wet tide-recession lines & crushed shell grit along both channel rims
	var facing=kit.side if kit.side.z>=0.0 else -kit.side
	for j in 10:
		var u=(j+0.5)/10.0
		var mid=kit.a.lerp(kit.b, u)
		for sgn in [-1.0, 1.0]:
			var bank=kit.land(mid+facing*(0.78*sgn), 0.03)
			var high_mark=kit.land(mid+facing*(0.96*sgn), 0.045)
			kit.base.band(bank-kit.axis*0.14, bank+kit.axis*0.14, high_mark+kit.axis*0.13, high_mark-kit.axis*0.13, TIDE_WET, SALT_MUD)
			if (j+int(sgn>0))%2==0:
				var sh=high_mark+U*0.025
				kit.base.stone(sh, Vector3(0.11, 0.04, 0.09), TIDE_SHELL, 4, lrng.randf())

static func _dress_sands(kit, lrng:RandomNumberGenerator):
	# 07 流沙: thin collapsing sand crust ledges & scalloped micro-slump notches around rim
	var n=14
	for i in n:
		var a0=TAU*i/n; var a1=TAU*(i+1)/n
		var d0=Vector3(cos(a0), 0.0, sin(a0)); var d1=Vector3(cos(a1), 0.0, sin(a1))
		var r_out=kit.radius*0.92; var r_in=kit.radius*(0.74 if i%3==0 else 0.80)
		var p0=kit.land(d0*r_out, 0.075); var p1=kit.land(d1*r_out, 0.075)
		var q0=kit.land(d0*r_in, 0.025); var q1=kit.land(d1*r_in, 0.025)
		kit.base.band(p0, p1, q1, q0, SAND_CRUST, SAND_LIP)
		if i%3==0:
			var crumb=kit.land(d0*(r_in-0.08), 0.03)
			kit.base.stone(crumb, Vector3(0.14, 0.055, 0.11), SAND_CRUST, 4, lrng.randf())

static func _dress_brambles(kit, lrng:RandomNumberGenerator):
	# 08 钩丝藤: backward curved barbs + taut coiled tension wraps on moving[0..3]
	for k in mini(4, kit.offsets.size()):
		var pod=kit.moving[k]
		var sgn=1.0 if k%2==0 else -1.0
		var d=kit.side*sgn
		# Taut basal wrap collar + backward-hooked thorns along coil
		pod.hoop(U*0.18, kit.axis, kit.side, 0.14, 0.035, THORN_WRAP, 7)
		for i in 5:
			var h=0.35+i*0.20
			var base_p=U*h-d*(0.14+0.06*sin(i*1.2))
			pod.crystal(base_p, base_p+d*0.19-U*0.13, 0.048, THORN_DARK, 4)
			if i%2==0:
				pod.pole(base_p-kit.axis*0.08, base_p+kit.axis*0.09+U*0.06, 0.024, 0.020, THORN_WRAP, 4, false)
	# Grounded gnarled root anchor stones
	for j in 5:
		var u=(j+0.5)/5.0
		var rp=kit.land(kit.a.lerp(kit.b, u)+kit.side*lrng.randf_range(-0.24, 0.24), 0.03)
		kit.base.stone(rp, Vector3(0.16, 0.08, 0.14), THORN_WRAP*0.85, 5, lrng.randf())

static func _dress_geyser(kit, lrng:RandomNumberGenerator):
	# 09 热气孔: terraced sulfur/mineral crystalline lip & stepped inner vent throat
	kit.base.hoop(U*0.10, X, Z, 0.56, 0.12, SULFUR_LIP, 10)
	kit.base.hoop(U*0.16, X, Z, 0.48, 0.08, VENT_CHAR, 10)
	for k in 8:
		var a=TAU*k/8.0+0.2
		var d=Vector3(cos(a), 0.0, sin(a))
		var p=kit.land(d*0.58, 0.05)
		kit.base.crystal(p, p+U*(0.16+0.07*(k%2))+d*0.08, 0.075, SULFUR_LIP if k%2==0 else Color("e8a346"), 4)
	# Scorched inner valve ring on moving[0]
	kit.moving[0].hoop(U*0.12, X, Z, 0.42, 0.06, VENT_CHAR, 10)
	lrng.randf()

static func _dress_rod(kit, lrng:RandomNumberGenerator):
	# 10 导电杆: bolted tripod grounding feet, ceramic insulator skirt rings & scorched stone base
	kit.base.disk(U*0.03, 0.68, 0.68, SCORCH, 10)
	for k in 3:
		var a=TAU*k/3.0+0.4
		var d=Vector3(cos(a), 0.0, sin(a))
		var foot=kit.land(d*0.58, 0.03)
		kit.base.pole(U*0.42+d*0.16, foot+U*0.04, 0.055, 0.045, IRON_WORN, 5)
		kit.base.box(foot+U*0.03, Vector3(0.22, 0.06, 0.18), IRON_WORN*0.85, a)
		kit.base.pole(foot+U*0.05, foot+U*0.10, 0.028, 0.025, BRASS_WORN, 5)
	# Stacked ceramic insulator skirts along shaft
	for i in 4:
		var h=U*(0.76+i*0.18)
		kit.base.hoop(h, X, Z, 0.255, 0.055, CERAMIC, 8)
		kit.base.hoop(h+U*0.035, X, Z, 0.21, 0.04, IRON_WORN, 8)
	lrng.randf()
