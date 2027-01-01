extends RefCounted
## Handcrafted Campfire System: weathered stone hearth, glowing coal bed, charred split firewood,
## organic multi-tongue animated flame, and rising helical ember sparks (1 draw call per fire).
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

const FIRE_SHADER="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float phase=0.0;
uniform float wind=0.0;
varying float v_role;
varying float v_heat;
varying float v_spark_fade;

void vertex(){
	float role=COLOR.a;
	v_role=role;
	v_spark_fade=1.0;
	if(role>=0.74){
		// Rising ember spark mote: role encodes unique cycle offset in [0, 1)
		float seed_u=(role-0.74)*3.846;
		float life=fract(phase*0.58+seed_u);
		float rise=life*1.12;
		float ang=seed_u*18.85+life*6.4;
		float swirl=0.07+0.13*life;
		vec3 local=VERTEX;
		float sz=sin(life*3.14159)*(1.0-0.25*life);
		local*=max(0.05,sz);
		local.x+=cos(ang)*swirl+wind*life*life*0.26;
		local.z+=sin(ang)*swirl;
		local.y+=rise;
		VERTEX=local;
		v_spark_fade=sz;
		v_heat=1.0-life*0.45;
	}else{
		// Organic multi-tongue curved flame with rising turbulence & subtle wind sway
		float h=clamp(VERTEX.y/0.62,0.0,1.0);
		float ang=atan(VERTEX.z,abs(VERTEX.x)<0.00001?0.00001:VERTEX.x);
		float w1=sin(phase*8.6-VERTEX.y*12.5+ang*2.0+role*9.0);
		float w2=cos(phase*13.2-VERTEX.y*17.0-ang*3.0+role*5.0);
		float breathe=1.0+0.075*sin(phase*6.4+role*6.28)+0.04*cos(phase*11.8);
		VERTEX.y*=breathe;
		float sway=h*h;
		VERTEX.x+=(w1*0.046+w2*0.022)*sway+wind*sway*0.11;
		VERTEX.z+=(w2*0.042-w1*0.020)*sway;
		// Slight radial flicker at waist so flames lick organically
		float pinch=1.0+0.08*sin(phase*9.4-h*6.0+ang)*sin(h*3.14159);
		VERTEX.xz*=pinch;
		v_heat=clamp(1.0-h*0.45+0.12*sin(phase*10.5+ang),0.0,1.2);
	}
}

void fragment(){
	vec3 col=COLOR.rgb;
	if(v_role>=0.74){
		col*=0.95+0.45*v_spark_fade;
	}else{
		// Warm incandescent core lift so flames stay luminous & vivid against dark ash
		col=mix(col,col*vec3(1.18,1.08,0.92),0.38*clamp(v_heat,0.0,1.0));
	}
	ALBEDO=col;
}
"""

static func _fire_shader()->Shader:
	return preload("res://shader_depot.gd").take(FIRE_SHADER)

static func hearth_bed(m, center:Vector3, stone_base:Color, stone_hi:Color, wood_col:Color, ash_col:Color, seed_id:int=0):
	var f=RandomNumberGenerator.new()
	f.seed=seed_id*4099+88213
	# 1. Layered scorched earth apron, dark wood-ash bed & warm glowing ember core
	m.disk(center+U*0.011, 0.57, 0.53, ash_col.darkened(0.28), 14)
	m.disk(center+U*0.022, 0.42, 0.39, Color("312221"), 12)
	m.disk(center+U*0.032, 0.27, 0.25, Color("662617"), 10)
	m.disk(center+U*0.041, 0.16, 0.15, Color("c23c16"), 8)

	# 2. Natural irregular hand-stacked hearth stones (11 varied stones + warm fire-lit inner rims)
	var stone_n=11
	for i in stone_n:
		var a=i*TAU/stone_n+f.randf_range(-0.14, 0.14)
		var rad=f.randf_range(0.415, 0.475)
		var is_big=(i%2==0)
		var sx=f.randf_range(0.145, 0.195) if is_big else f.randf_range(0.105, 0.145)
		var sy=f.randf_range(0.088, 0.132) if is_big else f.randf_range(0.068, 0.102)
		var sz=f.randf_range(0.125, 0.175) if is_big else f.randf_range(0.095, 0.135)
		var dir=Vector3(cos(a), 0.0, sin(a))
		var q=center+dir*rad+U*(sy*0.44)
		var col=stone_base.lerp(stone_hi, f.randf_range(0.12, 0.78))
		if i%3==0: col=col.lerp(Color("a38068"), 0.24)
		m.stone(q, Vector3(sx, sy, sz), col, 7 if is_big else 6, a+f.randf_range(-0.5, 0.5), 0.74)
		# Small warm soot/ember-bounced chock stone tucked on inner rim
		if is_big:
			var inner=center+dir*(rad-0.11)+U*0.036
			m.stone(inner, Vector3(0.065, 0.044, 0.058), col.lerp(Color("8a3b22"), 0.42), 5, a+0.9, 0.78)

	# 3. Glowing charcoal & hot ember chunks nestled in the ash bed
	for k in 14:
		var a=k*2.39996+f.randf_range(-0.2, 0.2)
		var rad=f.randf_range(0.04, 0.255)
		var q=center+Vector3(cos(a)*rad, 0.048+f.randf_range(0.0, 0.025), sin(a)*rad)
		var hot=(k%3!=0) and rad<0.21
		var c=Color("ff5d1a").lerp(Color("ffb338"), f.randf()) if hot else Color("2b1e1f").lerp(Color("4a2822"), f.randf())
		var sz=Vector3(f.randf_range(0.035, 0.062), f.randf_range(0.024, 0.042), f.randf_range(0.032, 0.056))
		m.stone(q, sz, c, 5, a, 0.92 if hot else 0.72)

	# 4. Five crossed split firewood logs (raw bark + cream cut end outside, charred glowing tip inside)
	var bark_dark=wood_col.darkened(0.24)
	var cut_wood=Color("d79d62")
	var char_tip=Color("291b1a")
	var ember_tip=Color("b63d18")
	for j in 5:
		var a=j*TAU/5.0+0.38+f.randf_range(-0.18, 0.18)
		var d=Vector3(cos(a), 0.0, sin(a))
		var outer=center+d*f.randf_range(0.35, 0.41)+U*f.randf_range(0.075, 0.105)
		var mid_p=center+d*0.14+U*f.randf_range(0.115, 0.155)
		var core=center-d*0.07+U*f.randf_range(0.145, 0.205)
		var r0=f.randf_range(0.056, 0.072)
		var r1=r0*0.88
		var r2=r0*0.64
		# Outer raw bark log
		m.pole(outer, mid_p, r0, r1, wood_col if j%2==0 else bark_dark, 7, false, 0.78)
		# Fresh split wood cut face on outer end
		m.pole(outer+d*0.014, outer-d*0.004, r0*0.84, r0*0.92, cut_wood, 7, true, 0.92)
		# Inner charred & ember-rimmed log tip
		m.pole(mid_p, core, r1*0.96, r2, char_tip.lerp(ember_tip, 0.35 if j%2==0 else 0.15), 6, true, 0.84)
		# Glowing coal crack ring right at the burn line
		m.pole(mid_p+d*0.018, mid_p-d*0.022, r1*1.01, r1*0.98, Color("e6511c"), 6, false, 0.95)

	# 5. Thin kindling twigs tucked under the logs
	for k in 6:
		var a=k*1.047+0.25
		var d=Vector3(cos(a), 0.0, sin(a))
		var p0=center+d*0.33+U*0.052
		var p1=center+d*0.06+U*0.095+d.cross(U)*0.09
		m.pole(p0, p1, 0.021, 0.015, bark_dark.lerp(char_tip, 0.45), 5, false, 0.82)

static func _flame_tongue(m, base:Vector3, h:float, w:float, lean:Vector3, yaw:float, c_base:Color, c_mid:Color, c_tip:Color, role:float):
	# Build a 3-segment curved, tapered, crossed double-ribbon flame tongue (full volume from all angles)
	var ca=Color(c_base.r, c_base.g, c_base.b, role)
	var cm=Color(c_mid.r, c_mid.g, c_mid.b, role)
	var ct=Color(c_tip.r, c_tip.g, c_tip.b, role)
	for cross_i in 2:
		var ang=yaw+cross_i*PI*0.5
		var side=Vector3(cos(ang), 0.0, sin(ang))
		var p0=base
		var p1=base+U*(h*0.32)+lean*0.18+side*(w*0.12)
		var p2=base+U*(h*0.68)+lean*0.58-side*(w*0.10)
		var p3=base+U*h+lean
		var w0=w*0.68
		var w1=w*1.00
		var w2=w*0.54
		m.band(p0-side*w0, p0+side*w0, p1+side*w1, p1-side*w1, ca, cm)
		m.band(p1-side*w1, p1+side*w1, p2+side*w2, p2-side*w2, cm, ct)
		m.wash(p2-side*w2, p2+side*w2, p3, ct, ct, ct*1.08)

static func _spark(m, p:Vector3, sz:float, col:Color, role:float):
	var c=Color(col.r, col.g, col.b, role)
	var c_hi=Color(minf(1.0, col.r*1.15), minf(1.0, col.g*1.15), minf(1.0, col.b*1.15), role)
	# Tiny 3D vertical diamond ember spark (readable from any camera angle)
	var top=p+U*(sz*1.65)
	var bot=p-U*(sz*1.25)
	var e0=p+X*sz; var e1=p+Z*sz; var e2=p-X*sz; var e3=p-Z*sz
	m.wash(e0, e1, top, c, c, c_hi); m.wash(e1, e2, top, c, c, c_hi)
	m.wash(e2, e3, top, c, c, c_hi); m.wash(e3, e0, top, c, c, c_hi)
	m.wash(e1, e0, bot, c, c, c);    m.wash(e2, e1, bot, c, c, c)
	m.wash(e3, e2, bot, c, c, c);    m.wash(e0, e3, bot, c, c, c)

static func build_flame(parent:Node3D, pos:Vector3, seed_id:int=0, title:String="Ember") -> MeshInstance3D:
	var f=RandomNumberGenerator.new()
	f.seed=seed_id*7919+33191
	var m=Batch.new()
	# 1. Bright incandescent golden-white inner heart (rounded 5-sided core + licking tip)
	_flame_tongue(m, Vector3(0.0, 0.01, 0.0), 0.45, 0.145, Vector3(0.02, 0.0, -0.02), 0.3,
		Color("ffd24a"), Color("fff099"), Color("fffef0"), 0.12)
	_flame_tongue(m, Vector3(0.02, 0.02, -0.02), 0.54, 0.125, Vector3(-0.035, 0.0, 0.025), 1.35,
		Color("ffa624"), Color("ffe266"), Color("fffad4"), 0.22)
	_flame_tongue(m, Vector3(-0.02, 0.02, 0.02), 0.49, 0.115, Vector3(0.03, 0.0, 0.03), 2.35,
		Color("ff881c"), Color("ffd452"), Color("fff6ba"), 0.28)

	# 2. Six mid-layer warm orange-amber dancing tongues
	for i in 6:
		var a=i*TAU/6.0+f.randf_range(-0.22, 0.22)
		var rad=f.randf_range(0.065, 0.135)
		var base=Vector3(cos(a)*rad, 0.01, sin(a)*rad)
		var h=f.randf_range(0.38, 0.58)
		var w=f.randf_range(0.085, 0.125)
		var lean=Vector3(-cos(a)*0.07+f.randf_range(-0.04, 0.04), 0.0, -sin(a)*0.07+f.randf_range(-0.04, 0.04))
		var role=0.18+float(i)*0.07
		_flame_tongue(m, base, h, w, lean, a+0.5,
			Color("eb4714"), Color("ff9324"), Color("ffe875"), role)

	# 3. Five outer crimson-tangerine licking wisps around the charred wood
	for i in 5:
		var a=i*TAU/5.0+0.42+f.randf_range(-0.18, 0.18)
		var rad=f.randf_range(0.145, 0.205)
		var base=Vector3(cos(a)*rad, 0.0, sin(a)*rad)
		var h=f.randf_range(0.24, 0.37)
		var w=f.randf_range(0.062, 0.088)
		var lean=Vector3(-cos(a)*0.11, 0.0, -sin(a)*0.11)
		var role=0.35+float(i)*0.06
		_flame_tongue(m, base, h, w, lean, a,
			Color("c92d10"), Color("f5671c"), Color("ffbd3b"), role)

	# 4. Twenty-two rising glowing ember spark motes drifting up past the pot
	for k in 22:
		var a=k*2.39996
		var rad=f.randf_range(0.04, 0.22)
		var p=Vector3(cos(a)*rad, 0.16, sin(a)*rad)
		var sz=f.randf_range(0.017, 0.029)
		var role=0.745+float(k)/22.0*0.245
		var col=Color("fff29c") if k%3==0 else Color("ff9d2e")
		_spark(m, p, sz, col, role)

	var mat=ShaderMaterial.new()
	mat.shader=_fire_shader()
	var node=m.emit(parent, mat, title)
	node.position=pos
	node.extra_cull_margin=1.2
	node.set_meta("fire_mat", mat)
	return node
